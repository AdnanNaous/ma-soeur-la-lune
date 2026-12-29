#!/usr/bin/env python3
"""Compare paired real scene framebuffers and retain small reviewable evidence.

This is a coarse visual regression (dynamic world state may differ). The
independent actual authored sprite/normal gate performs strict local comparisons.
No claim about Android FPS or physical-device compatibility.
"""
import argparse,hashlib,json,pathlib,shutil
from PIL import Image,ImageChops,ImageStat
POINTS="900,2300,4500,6300,7430,12000:-484,21000:-4,23300:-4,28040:-4,31300:-474,36200:-4,39120:-160,42700:-4,46600:-4,53200:-4,54950:-740,56300:-1466,61200:-4,70400:-4,78200:-4".split(",")
def frames(root):
    result={}
    for p in root.rglob("at_*.png"):
        if p.name in result:
            raise ValueError(f"duplicate capture {p.name}")
        result[p.name]=p
    return result
def compare(a,b,out):
    aa,bb=frames(a),frames(b)
    expected={"at_"+p.replace(":","_")+".png" for p in POINTS}
    if set(aa)!=expected or set(bb)!=expected:
        raise ValueError(f"missing actual scene framebuffers: baseline={expected-set(aa)} compact={expected-set(bb)}")
    out.mkdir(parents=True,exist_ok=True)
    # Retain the original full-resolution captures for review, not just comparison thumbnails.
    # The originals remain available for debugging a visual failure.
    for side,images in (("baseline",aa),("compact",bb)):
        target=out/side
        target.mkdir(exist_ok=True)
        for name in sorted(expected):
            shutil.copyfile(images[name],target/name)
    rows=[]
    for name in sorted(expected):
        with Image.open(aa[name]) as x,Image.open(bb[name]) as y:
            if x.size!=y.size or min(x.size)<360:
                raise ValueError(f"real framebuffer dimensions mismatch {name}")
            p=x.convert("RGB").resize((320,180),Image.Resampling.LANCZOS)
            q=y.convert("RGB").resize((320,180),Image.Resampling.LANCZOS)
            # Dark gothic scenes may be very dark; reject only almost-flat/blank.
            for side,img in (("baseline",p),("compact",q)):
                stat=ImageStat.Stat(img)
                if max(stat.stddev)<2.0 or max(stat.extrema[j][1]-stat.extrema[j][0] for j in range(3))<16:
                    raise ValueError(f"blank {side} framebuffer {name}")
            diff=sum(ImageStat.Stat(ImageChops.difference(p,q)).mean)/(3*255)
            if diff>.14:raise ValueError(f"large full-scene visual difference {name} {diff:.3f}")
            pair=Image.new("RGB",(640,180));pair.paste(p,(0,0));pair.paste(q,(320,0));pair.save(out/(name.removesuffix(".png")+".jpg"),quality=92)
            rows.append({"frame":name,"mean_rgb_difference":diff,"resolution":list(x.size),
                         "baseline_sha256":hashlib.sha256(aa[name].read_bytes()).hexdigest(),
                         "compact_sha256":hashlib.sha256(bb[name].read_bytes()).hexdigest()})
    (out/"scene-comparison.json").write_text(json.dumps({"scene_pairs":len(rows),"checks":rows,"note":"Coarse real GL frames; left baseline/right compact; not physical Android tests."},indent=2)+"\n")
    print(f"SECOND_STAGE_REAL_SCENE_PAIRS={len(rows)} FAILURES=0")
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("baseline",type=pathlib.Path);p.add_argument("compact",type=pathlib.Path);p.add_argument("evidence",type=pathlib.Path);a=p.parse_args();compare(a.baseline,a.compact,a.evidence)
