import cv2,numpy as np
p='/home/claude/work/env/mirror_c.png'; a=cv2.imread(p,-1).astype(np.float32); h,w=a.shape[:2]; print(a.shape, a[h//2,w//2])
g=a[h//2,w//2,:3]; d=np.abs(a[...,:3]-g).sum(2); m=((d<34)&(a[...,3]>200)).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); n,l,st,_=cv2.connectedComponentsWithStats(m); k=l[h//2,w//2]; m=(l==k).astype(np.float32); print('glass px',m.sum())
y,x=np.mgrid[0:h,0:w].astype(np.float32); u=x/w; v=y/h; rng=np.random.RandomState(4)
def ns(s): return cv2.resize(rng.rand(s,s).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
f=ns(5)*.5+ns(13)*.3+ns(40)*.2
b=.16+.20*(1-v)+.55*np.exp(-((u*1.1+v*.8-.78+.03*(f-.5))/.055)**2)+.28*np.exp(-((u*1.1+v*.8-1.02)/.02)**2)   # dark silvering, two raking reflections
b*=.55+.75*f; ed=cv2.GaussianBlur(m,(0,0),14); b*=.35+.65*np.clip((ed-.5)*2,0,1)
foxing=np.clip((ns(28)-.72)*4,0,1)*np.clip(1.5-ed*1.2,0,1); b*=1-.7*foxing
c=np.stack([b*1.16,b*1.0,b*.90],2)*255*.80
cr=np.zeros((h,w),np.float32); P=np.array([w*.60,h*.40])
for i in range(7):
    q=P.copy(); an=rng.rand()*6.28
    for s in range(26): an+=rng.randn()*.16; r=q+np.array([np.cos(an),np.sin(an)])*9; cv2.line(cr,tuple(int(z) for z in q),tuple(int(z) for z in r),1.0,1,cv2.LINE_AA); q=r
c=c*(1-.6*cv2.GaussianBlur(cr,(0,0),1.2)[...,None])+cr[...,None]*120
ms=cv2.GaussianBlur(m,(0,0),.8)[...,None]; a[...,:3]=a[...,:3]*(1-ms)+np.clip(c,0,255)*ms; cv2.imwrite(p,a.clip(0,255).astype(np.uint8))
