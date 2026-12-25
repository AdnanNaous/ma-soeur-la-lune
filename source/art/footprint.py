"""Writes where each prop touches the ground into data/env.json (fl, fr: left/right edge of the base, fb: lowest pixel; all in pixels from the origin).
python3 source/art/footprint.py"""
import json,os
import numpy as np
from PIL import Image
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','')
M=json.load(open(P+'data/env.json'))
for n,m in M.items():
    a=np.array(Image.open(P+f'tex/{n}.png').convert('RGBA'))[...,3]>110
    ys=np.where(a.sum(1)>2)[0]
    if len(ys)==0: continue
    yb=int(ys[-1]); band=a[max(0,yb-max(4,int(a.shape[0]*.05))):yb+1]; xs=np.where(band.any(0))[0]
    m['fl']=round(float(xs[0]-m['ox']),1); m['fr']=round(float(xs[-1]-m['ox']),1); m['fb']=round(float(yb-m['oy']),1); m['ft']=round(float(ys[0]-m['oy']),1)
json.dump(M,open(P+'data/env.json','w')); print(len(M))
