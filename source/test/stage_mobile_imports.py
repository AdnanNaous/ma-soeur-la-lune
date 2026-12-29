#!/usr/bin/env python3
"""Conservative Android preview import staging; never touches source PNG or atlas coords."""
import argparse
import json
import pathlib
import re
import struct
from audit_texture_atlases import png_size, audit

# All are distant parallax sheets, audited against World.bgs/Stage.forest.
# Do NOT broaden to shared trees, props, ground, puzzles, actors or atlas pages.
BACKGROUND = {"mount", "conif_a", "conif_b", "roofs"}
LIMIT = 1024
NORMAL_LIMIT = 512
# Compact only these large non-player atlases. Every other atlas is unchanged.
NPC = {"ch_keeper", "ch_shade", "ch_watchman", "ch_weeper"}
# Explicit second-stage, after real authored sprite and normal framebuffer proof.
# These are world sprite sheets only: portraits, cinematic art and player remain.
SMALL_NPC = {"ch_bastien", "ch_corbeau", "ch_crawler", "ch_elodie"}
DECOR_NORMALS = {"wallcrypt", "iwall", "mill", "fg_canopy_a", "fg_canopy_b",
                 "fg_branch_a", "fg_branch_b", "spire_a", "spire_b", "arch_street",
                 "archway", "fg_trunk", "rootsv", "rocks_b", "battle", "tent", "laundry_pole"}
def limit_import(p, bound):
    sidecar=p.with_suffix(p.suffix+".import")
    text=sidecar.read_text()
    if text.count("process/size_limit=")!=1 or 'importer="texture"' not in text:
        raise ValueError(f"Unexpected import format {sidecar}")
    current=int(re.search(r"(?m)^process/size_limit=(\d+)$",text).group(1))
    target=min(current,bound) if current else bound
    sidecar.write_text(re.sub(r"(?m)^process/size_limit=\d+$",f"process/size_limit={target}",text))
    return target

def stage(project, compact_npcs=False, compact_small_npcs=False):
    if compact_small_npcs and not compact_npcs:
        raise ValueError("Second-stage atlas reduction requires existing compact gate")
    sizes = {}
    for name in sorted(BACKGROUND):
        png = project/"tex"/f"{name}.png"
        original = png_size(png)
        if max(original) <= LIMIT:
            continue
        for infix, bound in (("",LIMIT),("_n",NORMAL_LIMIT)):
            p=project/"tex"/f"{name}{infix}.png"
            if not p.exists():
                if infix: continue
                raise ValueError(f"Missing background {p}")
            limit_import(p,bound)
        sizes[name]=list(original)
    out=project/"data/mobile_background_sizes.json"
    out.write_text(json.dumps(sizes,indent=2)+"\n")
    stage_webp(project)
    normal_limits=stage_environment_maps(project,compact_small_npcs)
    if compact_small_npcs:
        second={name:limit for name,limit in normal_limits.items()
                if pathlib.Path(name).stem.removesuffix("_n") in DECOR_NORMALS}
        (project/"data/mobile_second_normals.json").write_text(json.dumps(second,indent=2)+"\n")
    if compact_npcs:
        manifest=stage_npcs(project,compact_small_npcs)
        manifest.update(stage_set3(project))
        (project/"data/mobile_compact_atlases.json").write_text(json.dumps(manifest,indent=2)+"\n")
    return sizes

def stage_webp(project):
    # Authored loading/menu/still illustrations already use WebP. Preserve
    # original pixel dimensions/alpha and source files; disk-compress decoded
    # art losslessly without a large VRAM-mipmap representation in the APK.
    count=0
    for png in sorted((project/"tex").glob("*.webp")):
        sidecar=png.with_suffix(".webp.import")
        text=sidecar.read_text()
        for key,value in (("compress/mode","0"),("mipmaps/generate","false"),("detect_3d/compress_to","0")):
            if text.count(key+"=")!=1:
                raise ValueError(f"Unexpected import format {sidecar}: {key}")
            text=re.sub(r"(?m)^"+re.escape(key)+r"=.*$",key+"="+value,text)
        if 'importer="texture"' not in text:
            raise ValueError(f"Unexpected importer {sidecar}")
        sidecar.write_text(text)
        count += 1
    print(f"WEBP_PREVIEW_IMPORTS={count} (lossless, no mipmaps, original dimensions)")
    return count

# Exact authored environment map names; no characters, puzzle masks or models.
ENV_NORMALS = {"chapel", "fir_a", "fir_b", "fir_c", "g_crypt", "g_forest", "g_ice",
               "g_lake", "g_snow", "g_village", "g_wild", "g_yard",
               "house_a", "house_b", "house_c", "tree_a", "tree_b", "tree_c", "tree_d", "tree_e"}
PBR = {"castle_wall_slates", "dark_paneled_wood", "medieval_blocks_05",
       "monastery_stone_floor", "velour_velvet"}
SET3 = {"attic":"c866716d","castle":"826fa37a","crypt":"fe43ebfc","house":"c85cb453",
        "inn":"e5f94af1","mill":"72a986d1","under":"f3eeeac1"}
SET_NAMES = {f"{room}_{kind}_{tag}.webp": (2048 if kind=="a" else 4096)
             for room,tag in SET3.items() for kind in ("a","c","w")}

def stage_environment_maps(project,additional=False):
    result={}
    for name in sorted(ENV_NORMALS | (DECOR_NORMALS if additional else set())):
        png=project/"tex"/f"{name}_n.png"
        if png.exists() and max(png_size(png))>1024:
            result["tex/"+png.name]=limit_import(png,1024)
    for name in sorted(PBR):
        for kind,limit in (("n",1024),("r",1024),("d",2048)):
            jpg=project/"tex3"/f"{name}_{kind}.jpg"
            if jpg.exists():
                result["tex3/"+jpg.name]=limit_import(jpg,limit)
    print("ENVIRONMENT_MAP_LIMITS="+json.dumps(result,sort_keys=True))
    return result

def webp_size(path):
    # Lightweight RIFF parser; read only metadata, never decode production art.
    with path.open("rb") as f:
        h=f.read(12)
        if len(h)!=12 or h[:4]!=b"RIFF" or h[8:]!=b"WEBP":
            raise ValueError(f"{path}: invalid WebP RIFF header")
        while True:
            header=f.read(8)
            if len(header)!=8: break
            kind=header[:4]; n=struct.unpack("<I",header[4:])[0]
            payload=f.read(min(n,10))
            if kind==b"VP8X" and len(payload)>=10:
                return (1+int.from_bytes(payload[4:7],"little"),1+int.from_bytes(payload[7:10],"little"))
            if kind==b"VP8L" and len(payload)>=5 and payload[0]==0x2f:
                x=int.from_bytes(payload[1:5],"little")
                return (1+(x&0x3fff),1+((x>>14)&0x3fff))
            if kind==b"VP8 " and len(payload)>=10 and payload[3:6]==b"\x9d\x01\x2a":
                return (int.from_bytes(payload[6:8],"little")&0x3fff,int.from_bytes(payload[8:10],"little")&0x3fff)
            f.seek(n-len(payload)+(n&1),1)
    raise ValueError(f"{path}: missing WebP size header")

def stage_set3(project):
    # Set3 uses normalized UV and checks only the logical colour atlas width.
    # Preserve all original files, mesh metadata, collision and shaders.
    manifest={}
    for name,size in sorted(SET_NAMES.items()):
        path=project/"set"/name
        if webp_size(path)!=(size,size):
            raise ValueError(f"{name}: unexpected authored Set3 size")
        physical=size//2
        if limit_import(path,physical)!=physical:
            raise ValueError(f"{name}: existing size limit conflicts with exact half")
        manifest["res://set/"+name]={"logical":[size,size],"physical":[physical,physical]}
    return manifest

def stage_npcs(project,small=False):
    rows = audit(project)
    manifest = {}
    for row in rows:
        name=row["atlas"]
        if name not in NPC and not (small and name in SMALL_NPC):
            continue
        for idx, wh in enumerate(row["pages"]):
            # Leave pages already in the common<=4096 size window untouched.
            if max(wh) <= 4096 and not (small and name in SMALL_NPC):
                continue
            page=name if idx==0 else f"{name}_p{idx}"
            for suffix, logical in (("",wh),("_n",row["normal_pages"][idx])):
                if any(n % 2 for n in logical):
                    raise ValueError(f"{page}{suffix}: odd dimensions cannot preserve exact 2:1 reduction")
                physical=tuple(n//2 for n in logical)
                png=project/"tex"/f"{page}{suffix}.png"
                if limit_import(png,max(physical)) != max(physical):
                    raise ValueError(f"{page}{suffix}: existing lower limit unexpectedly changes layout")
                manifest[page+suffix]={"logical":list(logical),"physical":list(physical)}
    if not manifest:
        raise ValueError("No large NPC atlas pages eligible for compact preview")
    (project/"data/mobile_compact_atlases.json").write_text(json.dumps(manifest,indent=2)+"\n")
    return manifest

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    p.add_argument("--compact-npcs",action="store_true",help="Preview only, after actual framebuffer proof passes")
    p.add_argument("--compact-small-npcs",action="store_true",help="Second stage only, after actual authored sprite/normal framebuffer gate")
    ns=p.parse_args()
    print(json.dumps(stage(ns.project,ns.compact_npcs,ns.compact_small_npcs)))
