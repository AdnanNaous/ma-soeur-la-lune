import cv2,numpy as np,json,glob,os,sys
def pack(who,maxw=4096):
    d=f'fr/{who}/'; M=json.load(open(d+'meta.json')); items=[]
    for an in M['meta']:
        for i in range(len(M['meta'][an])):
            c=cv2.imread(f'{d}{an}_{i:02d}_c.png',-1); n=cv2.imread(f'{d}{an}_{i:02d}_n.png',-1); a=c[...,3]; ys,xs=np.where(a>6); x0,x1,y0,y1=max(0,xs.min()-2),xs.max()+3,max(0,ys.min()-2),ys.max()+3
            F=0.60 if who=='keeper' else 1.0
            if F!=1: c=cv2.resize(c,None,fx=F,fy=F,interpolation=cv2.INTER_AREA); n=cv2.resize(n,None,fx=F,fy=F,interpolation=cv2.INTER_AREA); a=c[...,3]; ys,xs=np.where(a>6); x0,x1,y0,y1=max(0,xs.min()-2),xs.max()+3,max(0,ys.min()-2),ys.max()+3
            k=np.ones((3,3),np.uint8); al=(a>8).astype(np.uint8)
            def bleed(im):
                im=im.copy(); m=al.copy()
                for _ in range(3): b=cv2.blur((im[...,:3]*m[...,None]).astype(np.float32),(3,3)); w=cv2.blur(m.astype(np.float32),(3,3))[...,None]; nm=cv2.dilate(m,k); f=(nm==1)&(m==0); im[f,:3]=(b/np.maximum(w,1e-4))[f].clip(0,255).astype(np.uint8); m=nm
                return im
            c=bleed(c); n=bleed(n); lab=c[...,:3].astype(np.float32); g=cv2.GaussianBlur(lab,(0,0),1.2); c[...,:3]=np.clip(lab+(lab-g)*.6,0,255).astype(np.uint8); n[...,3]=255; n[al==0]=np.where(n[al==0]==0,[255,128,128,255],n[al==0]) if False else n[al==0]
            items.append((an,i,c[y0:y1,x0:x1],n[y0:y1,x0:x1],x0-M['ox']*F,y0-M['oy']*F))
    items.sort(key=lambda t:-t[2].shape[0]); area=sum((t[2].shape[0]+2)*(t[2].shape[1]+2) for t in items); W=min(maxw,max(1024,int(2**np.ceil(np.log2(np.sqrt(area)*1.0))))); x=y=h=0; pos=[]
    for t in items:
        hh,ww=t[2].shape[:2]
        if x+ww+2>W: x=0;y+=h+2;h=0
        pos.append((x,y)); x+=ww+2; h=max(h,hh)
    H=(y+h+3)//4*4; A=np.zeros((H,W,4),np.uint8); N=np.zeros((H,W,3),np.uint8); N[:]=(255,128,128); fr={}
    for t,(x,y) in zip(items,pos): hh,ww=t[2].shape[:2]; A[y:y+hh,x:x+ww]=t[2]; al=t[3][...,:3]; N[y:y+hh,x:x+ww]=np.where(al.sum(2,keepdims=True)>20,al,N[y:y+hh,x:x+ww]); fr.setdefault(t[0],{})[t[1]]=[x,y,ww,hh,round(t[4],1),round(t[5],1)]
    G='/home/claude/game/'; cv2.imwrite(G+f'tex/ch_{who}.png',A); cv2.imwrite(G+f'tex/ch_{who}_n.png',N)
    json.dump(dict(ppm=M['ppm']*F,anims={a:dict(f=[fr[a][i] for i in range(len(fr[a]))],b=[{q:[round(z*F,1) for z in v] for q,v in b.items()} for b in M['meta'][a]]) for a in fr}),open(G+f'data/ch_{who}.json','w'),separators=(',',':')); print(who,W,H,len(items))
for w in sys.argv[1:]: pack(w)
