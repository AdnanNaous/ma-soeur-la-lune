import cv2,numpy as np,sys
G='/home/claude/game/tex/'
for w in sys.argv[1:]:
    i=cv2.imread(f'out/po_{w}.png',-1).astype(np.float32)/255; c=i[...,:3]; a=i[...,3:]
    if w.endswith('_h'): m=cv2.GaussianBlur(cv2.resize((c*a).mean(2),(450,550)),(0,0),2.0); cv2.imwrite(G+f'po_{w}.png',np.clip(m*255,0,255).astype(np.uint8)); continue
    if w=='weeper':
        c=c*a+np.array([.010,.006,.010])*(1-a); a=np.ones_like(a); h,wd=c.shape[:2]; r=np.random.RandomState(4); m=np.zeros((h,wd),np.float32)
        for sx in(-1,1):
            for k in range(5):
                x=wd*(.5+sx*.118)+r.uniform(-34,34)*wd/1280; y=h*.52; L=r.uniform(.2,.5)*h; t0=r.uniform(4,9)*wd/1280
                for q in range(int(L)): x+=r.normal(0,.35); cv2.circle(m,(int(x),int(y+q)),max(1,int(t0*(1-.5*q/L))),1,-1)
        for k in range(150): cv2.circle(m,(int(wd*.5+r.normal(0,wd*.14)),int(h*.55+r.normal(0,h*.22))),int(abs(r.normal(0,5))*wd/1280)+1,1,-1)
        m=cv2.GaussianBlur(m,(0,0),1.0)[...,None]; lum=c.mean(2,keepdims=True); c=c*(1-m*.94)+m*(np.array([.022,.012,.26])*(.35+1.2*lum))
    p=c*a; q=cv2.resize(p,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA); br=np.clip(q-.62,0,1)*1.5; bl=cv2.GaussianBlur(br,(0,0),5)*.75+cv2.GaussianBlur(br,(0,0),16)*.7; bl=cv2.resize(bl,(p.shape[1],p.shape[0]),interpolation=cv2.INTER_CUBIC)
    c=c+bl; s=cv2.GaussianBlur(c,(0,0),1.3); c=c+(c-s)*.5; l=np.clip(c.mean(2),0,1); ls=cv2.bilateralFilter(l.astype(np.float32),9,.10,7); n=5.0; f=ls*n; b=(np.floor(f)+np.clip((f%1-.36)/.28,0,1))/n; c=c*(1-.55)+c*(b/np.maximum(ls,.02))[...,None]*.55
    g1=cv2.GaussianBlur(ls,(0,0),1.0); g2=cv2.GaussianBlur(ls,(0,0),2.6); ink=np.clip((g2-g1-.012)*22,0,1); ae=cv2.GaussianBlur(a[...,0],(0,0),2.2); oe=np.clip(1-np.abs(ae-.5)*2.6,0,1)*(a[...,0]>.4) if w!='weeper' else 0; c*=(1-.85*np.maximum(ink,oe))[...,None]
    yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]]; ht=np.clip((np.abs(((xx+yy)*.105)%1-.5)*2-.55)*2.4,0,1)*np.clip((.13-ls)/.08,0,1)*np.clip(ls/.03,0,1); c*=(1-.5*ht)[...,None]
    l=c.mean(2,keepdims=True); c=l+(c-l)*1.14; c=np.clip(c,0,1); c=c*c*(3-2*c)*.45+c*.55; c+=np.random.RandomState(1).normal(0,.010,c.shape[:2])[...,None]
    a2=np.clip(a+bl.max(2,keepdims=True)*.8*(1-a),0,1); 
    if w!='weeper': h=c.shape[0]; f=np.clip((h-np.arange(h))/ (h*.13),0,1)[:,None,None]; a2=a2*f
    cv2.imwrite(G+f'po_{w}.png',(np.clip(np.dstack([c,a2]),0,1)*255).astype(np.uint8)); print(w,c.shape)
