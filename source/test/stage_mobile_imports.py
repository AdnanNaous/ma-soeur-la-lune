#!/usr/bin/env python3
"""Conservative Android preview import staging; never touches source PNG or atlas coords."""
import argparse
import json
import pathlib
import re
from audit_texture_atlases import png_size

# All are distant parallax sheets, audited against World.bgs/Stage.forest.
# Do NOT broaden to shared trees, props, ground, puzzles, actors or atlas pages.
BACKGROUND = {"mount", "conif_a", "conif_b", "roofs"}
LIMIT = 1024
NORMAL_LIMIT = 512
def stage(project):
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
            sidecar=p.with_suffix(".png.import")
            text=sidecar.read_text()
            if text.count("process/size_limit=")!=1 or 'importer="texture"' not in text:
                raise ValueError(f"Unexpected import format {sidecar}")
            current=int(re.search(r"(?m)^process/size_limit=(\d+)$",text).group(1))
            target=min(current,bound) if current else bound
            sidecar.write_text(re.sub(r"(?m)^process/size_limit=\d+$",f"process/size_limit={target}",text))
        sizes[name]=list(original)
    out=project/"data/mobile_background_sizes.json"
    out.write_text(json.dumps(sizes,indent=2)+"\n")
    return sizes

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    ns=p.parse_args()
    print(json.dumps(stage(ns.project)))
