#!/usr/bin/env python3
"""Reject compact preview pack if any Godot texture header cannot be streamed safely."""
import argparse,json,pathlib,re,struct
from stage_mobile_imports import SET_NAMES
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
        found=re.findall(r'(?m)^path\.(?:etc2|astc)="res://([^"]+)"$',imported)
        if len(found)!=1:
            raise ValueError(f"{name}: no unambiguous Android import path")
        with (project/found[0]).open("rb") as f:
            h=f.read(52)
        if len(h)!=52 or h[:4]!=b"GST2":
            raise ValueError(f"{name}: unsupported stream header")
        logical=struct.unpack_from("<II",h,8)
        mode=struct.unpack_from("<I",h,36)[0]
        real=struct.unpack_from("<HH",h,40)
        expected=tuple(entry["physical"])
        if logical!=expected or mode!=0 or real!=expected or tuple(n*2 for n in expected)!=tuple(entry["logical"]):
            raise ValueError(f"{name}: compact atlas stream mismatch {logical=} {real=} {mode=}")
    print(f"COMPACT_ATLAS_IMPORTS={len(rows)} validated")
    return len(rows)
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    verify(p.parse_args().project)
