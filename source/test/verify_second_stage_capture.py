#!/usr/bin/env python3
"""Gate exact real GL scene evidence; runtime must report room/stream ready."""
import pathlib,re,sys
from PIL import Image
from compare_second_stage_scenes import POINTS,frames

def validate(root):
    expected = {"at_"+p.replace(":","_") for p in POINTS}
    log = (root/"areas.log").read_text()
    shots = re.findall(r"^SHOT (at_[^ ]+) draws=(\d+)",log,re.M)
    proof = re.findall(r"^SCENE_PROOF (at_[^ ]+) zone=(\S+) quality=4 room=ready stream=ready width=(\d+) height=(\d+) draws=(\d+)$",log,re.M)
    if len(shots)!=len(expected) or {a for a,_ in shots}!=expected or any(int(n)<=0 for _,n in shots):
        raise ValueError("missing, duplicate, or invalid real draw reports")
    if len(proof)!=len(expected) or {a for a,*_ in proof}!=expected:
        raise ValueError("missing, duplicate, or invalid scene readiness reports")
    actual=frames(root)
    if set(actual)!={x+".png" for x in expected}:
        raise ValueError("missing or extra screenshot")
    for name,zone,w,h,draws in proof:
        if not zone or int(w)<640 or int(h)<360 or int(draws)<=0 or int(dict(shots)[name])!=int(draws):
            raise ValueError("invalid actual scene readiness report "+name)
        with Image.open(actual[name+".png"]) as image:
            if image.size!=(int(w),int(h)):
                raise ValueError("screenshot dimensions disagree with renderer "+name)
            image.verify()
    print(f"SECOND_STAGE_CAPTURED_REAL_FRAMES={len(expected)} FAILURES=0")

if __name__=="__main__":
    validate(pathlib.Path(sys.argv[1]))
