"""Bakes the out-of-focus copies used in front of the camera: tex/NAME_b.png, blurred and a quarter the size.
One small fetch replaces a seven-tap blur per pixel on the largest sprites on screen.  python3 source/art/softfg.py"""
import cv2,numpy as np,os
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','tex','')
for n in 'fg_fence barrels grave_a cart rubble fg_branch_a fg_branch_b fg_trunk shrub fern bush_a log fir_b rocks_a pillar chains table_set bookshelf fg_canopy_a fg_canopy_b'.split():
    a=cv2.imread(T+n+'.png',-1).astype(np.float32); al=a[...,3:]/255; p=a[...,:3]*al
    p=cv2.GaussianBlur(p,(0,0),7.0); q=cv2.GaussianBlur(al,(0,0),7.0); h,w=q.shape; s=(max(4,w//4),max(4,h//4)); p=cv2.resize(p,s,interpolation=cv2.INTER_AREA); q=cv2.resize(q,s,interpolation=cv2.INTER_AREA)
    c=p/np.maximum(q,1e-3)[...,None]; c[q<.004]=c[q>.05].mean(0); cv2.imwrite(T+n+'_b.png',np.dstack([c,q*255]).clip(0,255).astype(np.uint8)); print(n,s)
