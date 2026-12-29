#!/usr/bin/env python3
"""Check authored frame coordinates against source PNG headers and matched normal maps.

Only reads the 24-byte PNG prefix. Never rewrites source art or estimates an APK
from PNG compression sizes. Use before considering any atlas quality pack.
"""
import argparse
import json
import pathlib
import struct

def png_size(path):
    with path.open("rb") as f:
        prefix = f.read(24)
    if len(prefix) != 24 or prefix[:8] != b"\x89PNG\r\n\x1a\n" or prefix[8:16] != b"\x00\x00\x00\rIHDR":
        raise ValueError(f"{path}: not a valid PNG header")
    w, h = struct.unpack(">II", prefix[16:])
    if w <= 0 or h <= 0:
        raise ValueError(f"{path}: invalid dimensions")
    return w, h

def audit(project):
    rows = []
    for path in sorted((project / "data").glob("ch_*.json")):
        data = json.loads(path.read_text())
        pages = int(data.get("pages", 1))
        if pages <= 0:
            raise ValueError(f"{path}: no atlas pages")
        dims = []
        normal_dims = []
        dimension_mismatches = []
        for i in range(pages):
            name = path.stem if i == 0 else f"{path.stem}_p{i}"
            color = project / "tex" / f"{name}.png"
            normal = project / "tex" / f"{name}_n.png"
            wh = png_size(color)
            nh = png_size(normal)
            if nh != wh and (nh[0]*2,nh[1]*2) != wh:
                raise ValueError(f"{name}: normal atlas must match colour size or be exact authored half-resolution")
            if nh != wh:
                # Existing authored normal atlases may have lower resolution.
                # Actor.gd uses CanvasTexture NORMAL_TEXTURE with normalized UV;
                # Sprite2D frame rectangles use colour atlas pixel coordinates.
                # Keep this visible in the report, do not silently resize either.
                dimension_mismatches.append({"page":i,"color":wh,"normal":nh,
                    "aspect_delta":abs(wh[0]/wh[1]-nh[0]/nh[1])})
            dims.append(wh)
            normal_dims.append(nh)
        frames = 0
        for anim, entry in data["anims"].items():
            for frame in entry["f"]:
                x,y,w,h = map(int, frame[:4])
                page = int(frame[6]) if len(frame) > 6 else 0
                if not 0 <= page < pages:
                    raise ValueError(f"{path} {anim}: invalid page {page}")
                aw, ah = dims[page]
                if min(x,y) < 0 or min(w,h) <= 0 or x+w > aw or y+h > ah:
                    raise ValueError(f"{path} {anim}: frame {frame} outside {dims[page]}")
                frames += 1
        rows.append({"atlas":path.stem,"pages":dims,"normal_pages":normal_dims,"normal_dimension_mismatches":dimension_mismatches,"frames":frames})
    if not rows:
        raise ValueError("No authored atlas metadata")
    return rows

if __name__ == "__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    p.add_argument("--output",type=pathlib.Path,required=True)
    ns=p.parse_args()
    rows=audit(ns.project)
    ns.output.write_text(json.dumps(rows,indent=2)+"\n")
    print(f"ATLAS_AUDIT atlases={len(rows)} frames={sum(r['frames'] for r in rows)} normal_dimension_mismatches={sum(len(r['normal_dimension_mismatches']) for r in rows)}")
