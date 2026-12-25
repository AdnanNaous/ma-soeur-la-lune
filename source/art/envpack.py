import cv2,numpy as np,json,glob,os
G='/home/claude/game/'; M={}
for j in sorted(glob.glob('env/*.json')):
    n=os.path.basename(j)[:-5]; m=json.load(open(j)); c=cv2.imread(f'env/{n}_c.png',-1); nn=cv2.imread(f'env/{n}_n.png',-1); strip=n.startswith('g_') or n=='wallcrypt'
    al=(c[...,3]>8).astype(np.uint8); k=np.ones((3,3),np.uint8)
    def bleed(im):
        im=im.copy(); q=al.copy()
        for _ in range(6): b=cv2.blur((im[...,:3]*q[...,None]).astype(np.float32),(3,3)); w=cv2.blur(q.astype(np.float32),(3,3))[...,None]; d=cv2.dilate(q,k); f=(d==1)&(q==0); im[f,:3]=(b/np.maximum(w,1e-4))[f].clip(0,255).astype(np.uint8); q=d
        return im
    c=bleed(c); f=c[...,:3].astype(np.float32); g=cv2.GaussianBlur(f,(0,0),1.4,borderType=cv2.BORDER_REFLECT); c[...,:3]=np.clip(f+(f-g)*.45,0,255).astype(np.uint8)
    nb=bleed(nn)[...,:3]; nb[nn[...,3]<4]=(255,128,128)
    cv2.imwrite(G+f'tex/{n}.png',c); cv2.imwrite(G+f'tex/{n}_n.png',nb)
    e=cv2.imread(f'env/{n}_e.png',-1) if os.path.exists(f'env/{n}_e.png') else None
    if e is not None:
        ef=e[...,:3].astype(np.float32)*(e[...,3:]/255.); h,w=ef.shape[:2]; s=cv2.resize(ef,(w//4,h//4),interpolation=cv2.INTER_AREA); bl=cv2.GaussianBlur(s,(0,0),max(2,m['ppm']*.10/4))*.55+cv2.GaussianBlur(s,(0,0),max(4,m['ppm']*.32/4))*.75; bl=cv2.resize(bl,(w,h),interpolation=cv2.INTER_CUBIC); o=np.clip(ef+bl,0,255).astype(np.uint8); edge=np.minimum.outer(np.minimum(np.arange(h),np.arange(h)[::-1]),np.full(w,1e9)); ed=np.minimum(edge,np.minimum(np.arange(w),np.arange(w)[::-1])[None]); o=(o*np.clip(ed/24.,0,1)[...,None]).astype(np.uint8); cv2.imwrite(G+f'tex/{n}_e.png',o)
    M[n]=m
json.dump(M,open(G+'data/env.json','w')); print(len(M),' '.join(M))
