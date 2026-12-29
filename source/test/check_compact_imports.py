#!/usr/bin/env python3
"""Reject compact preview pack if any Godot texture header cannot be streamed safely."""
import argparse,json,pathlib,re,struct
from stage_mobile_imports import SET_NAMES

# Godot 4.6 Image.Format values, not Android GPU enum values. Both shader
# UVs and the authored Sprite2D frame coordinates use the original logical
# size. GPU compression may align the backing image to its block footprint.
# https://docs.godotengine.org/en/4.6/classes/class_image.html#enum-image-format
FORMAT_BLOCKS = {**{n:4 for n in range(25,34)}, 35:4, 36:4, 37:8, 38:8}
EIGHT_BYTE_BLOCKS = {25,26,27,30,32}

def chain_bytes(real, mips, fmt):
    # Same block footprints and mip progression as Stream.level_bytes and
    # Stream.chain_bytes; the file's 52-byte GST2 header is not payload.
    w,h=real
    block=FORMAT_BLOCKS[fmt]
    size=8 if fmt in EIGHT_BYTE_BLOCKS else 16
    total=0
    for _ in range(mips+1):
        total+=((w+block-1)//block)*((h+block-1)//block)*size
        w=max(4,w>>1)
        h=max(4,h>>1)
    return total

def check_header(name, h, entry, codec, payload_bytes=None):
    if len(h)!=52 or h[:4]!=b"GST2":
        raise ValueError(f"{name}: unsupported stream header")
    logical=struct.unpack_from("<II",h,8)
    mode=struct.unpack_from("<I",h,36)[0]
    real=struct.unpack_from("<HH",h,40)
    mips,fmt=struct.unpack_from("<II",h,44)
    expected=tuple(entry["physical"])
    block=FORMAT_BLOCKS.get(fmt)
    format_ok=(codec=="etc2" and 25<=fmt<=33) or (codec=="astc" and 35<=fmt<=38)
    if len(expected)!=2 or any(not isinstance(n,int) or isinstance(n,bool) or n<=0 for n in expected):
        raise ValueError(f"{name}: invalid compact manifest physical dimensions")
    padded=tuple(((n+block-1)//block)*block for n in expected) if block else ()
    if (logical!=expected or mode!=0 or not format_ok or real not in (expected,padded)
        or tuple(n*2 for n in expected)!=tuple(entry["logical"])):
        raise ValueError(f"{name}: compact atlas stream mismatch {logical=} {real=} {mode=} {fmt=} {codec=}")
    if mips>max(real).bit_length()-1:
        raise ValueError(f"{name}: invalid mip count {mips}")
    wanted=chain_bytes(real,mips,fmt)
    if payload_bytes is not None and payload_bytes!=wanted:
        raise ValueError(f"{name}: compact mip chain mismatch actual={payload_bytes} expected={wanted}")
    return logical, real, fmt
def verify(project):
    path=project/"data/mobile_compact_atlases.json"
    if not path.exists():
        print("COMPACT_ATLAS_IMPORTS=0 (unmodified NPC baseline)")
        return 0
    rows=json.loads(path.read_text())
    for name,entry in rows.items():
        if name.startswith("res://set/"):
            leaf=name.removeprefix("res://set/")
            if leaf not in SET_NAMES:
                raise ValueError(f"{name}: unknown Set3 atlas in compact manifest")
            imported=(project/"set"/(leaf+".import")).read_text()
            if tuple(entry["logical"])!=(SET_NAMES[leaf],)*2:
                raise ValueError(f"{name}: Set3 logical dimensions mismatch")
        else:
            if name.startswith("ch_margaux") or not re.fullmatch(r"ch_(keeper|shade|watchman|weeper)(?:_p[0-9]+)?(?:_n)?",name):
                raise ValueError(f"{name}: player or invalid atlas in compact manifest")
            imported=(project/"tex"/f"{name}.png.import").read_text()
        found=re.findall(r'(?m)^path\.(etc2|astc)="res://([^"]+)"$',imported)
        if len(found)!=1:
            raise ValueError(f"{name}: no unambiguous Android import path")
        codec, relpath=found[0]
        with (project/relpath).open("rb") as f:
            h=f.read(52)
        check_header(name,h,entry,codec,(project/relpath).stat().st_size-52)
    print(f"COMPACT_ATLAS_IMPORTS={len(rows)} validated")
    return len(rows)
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    verify(p.parse_args().project)
