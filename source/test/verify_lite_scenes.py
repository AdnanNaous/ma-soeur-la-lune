#!/usr/bin/env python3
"""Require actual rendered, resident scene frames at both requested settings."""
import hashlib,json,pathlib,re,sys,shutil
from PIL import Image,ImageChops,ImageStat
POINTS={
 'low':"900,2300,4500,4940,5040,6300,7430,12000:-484,21000:-4,23300:-4,28040:-4,31300:-474,36200:-4,39120:-160,42700:-4,46600:-4,53200:-4,54950:-740,56300:-1466,61200:-4,70400:-4,78200:-4".split(','),
 'high':"4940,5040,12000:-484,36200:-4,61200:-4".split(',')
}
def verify(mode,d):
    expected={'at_'+p.replace(':','_') for p in POINTS[mode]}
    quality=1 if mode=='low' else 4
    logs=(d/'areas.log').read_text()
    assert not re.search(r'SCENE_PROOF_FAIL|Lite texture manifest mismatch|SCRIPT ERROR|missing art',logs)
    rows=re.findall(r'^SCENE_PROOF (at_[^ ]+) zone=(\S+) quality='+str(quality)+r' room=ready stream=ready width=(\d+) height=(\d+) draws=(\d+)$',logs,re.M)
    assert len(rows)==len(expected) and {x[0] for x in rows}==expected
    shots=re.findall(r'^SHOT (at_[^ ]+) draws=(\d+)',logs,re.M)
    assert len(shots)==len(expected) and {x[0] for x in shots}==expected
    images={}
    for p in d.rglob('at_*.png'):
        assert p.stem not in images
        images[p.stem]=p
    assert set(images)==expected
    for n,zone,w,h,draws in rows:
        assert zone and int(w)>=640 and int(h)>=360 and int(draws)>0 and int(dict(shots)[n])==int(draws)
        with Image.open(images[n]) as im:
            assert im.size==(int(w),int(h));im.verify()
    print('LITE_SCENE_FRAMES',mode,len(expected),'FAILURES=0')
    return images
def compare(mode,full,lite,out):
    a,b=verify(mode,full),verify(mode,lite);out.mkdir(parents=True,exist_ok=True)
    checks=[];limit=.06 if mode=='low' else .10
    for k in sorted(a):
        with Image.open(a[k]) as x,Image.open(b[k]) as y:
            p=x.convert('RGB').resize((320,180),Image.Resampling.LANCZOS);q=y.convert('RGB').resize((320,180),Image.Resampling.LANCZOS)
            for s in (p,q):
                st=ImageStat.Stat(s)
                assert max(st.stddev)>=2 and max(v[1]-v[0] for v in st.extrema)>=16,'blank framebuffer '+k
            d=sum(ImageStat.Stat(ImageChops.difference(p,q)).mean)/(3*255)
            assert d<=limit,(k,d,limit)
            pair=Image.new('RGB',(640,180));pair.paste(p,(0,0));pair.paste(q,(320,0));pair.save(out/(k+'.jpg'),quality=92)
            checks.append({'scene':k,'mean_rgb_difference':d,'full_sha256':hashlib.sha256(a[k].read_bytes()).hexdigest(),'lite_sha256':hashlib.sha256(b[k].read_bytes()).hexdigest()})
    (out/'comparison.json').write_text(json.dumps({'mode':mode,'scene_pairs':len(checks),'max_difference':max(x['mean_rgb_difference'] for x in checks),'checks':checks},indent=2)+'\n')
    print('LITE_REAL_SCENE_PAIRS',mode,len(checks),'FAILURES=0')
if __name__=='__main__':
    mode=sys.argv[1]
    if len(sys.argv)==3: verify(mode,pathlib.Path(sys.argv[2]))
    else: compare(mode,*map(pathlib.Path,sys.argv[2:]))
