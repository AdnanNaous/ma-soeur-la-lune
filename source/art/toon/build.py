"""draws every frame of a figure and packs them into one sheet with a normal map: python build.py NAME...   (all: python build.py all)
writes tex/ch_NAME.png, tex/ch_NAME_n.png, data/ch_NAME.json in the game project"""
import sys,json,time; import multiprocessing as mp; from cast import *; from acts import ACTS,motion
PPM=216; OUT=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project')
def view_of(w): return View(250,3.7,3.2) if w=='keeper' else View(PPM,3.2,2.6)
_F={}
def one(a):
    w,an,i=a; cv2.setNumThreads(1)
    if w not in _F: _F.clear(); _F[w]=CAST[w]()
    if (w,an) not in _F: _F[w,an]=motion(_F[w],w,an)
    F=_F[w]; mo,par=_F[w,an]; V=view_of(w); B=raster(V,F.parts(mo,i,par)) if False else None; P=F.parts(mo,i,par); B=raster(V,P); c,n=page(V,B,P); ys,xs=np.where(c[...,3]>5); y0,y1,x0,x1=max(0,ys.min()-1),ys.max()+2,max(0,xs.min()-1),xs.max()+2
    b={}
    for k,bn,tail in(('neck','neck_01',0),('head','Head',1),('hand','hand_r',1),('handl','hand_l',1),('chest','spine_03',0),('pelvis','pelvis',0),('footl','foot_l',0),('footr','foot_r',0),('skull','Head',0)):
        M=mo.at(bn,i,False); p=M[:3,3]+(M[:3,1]*LEN[BI[bn]] if tail else 0); b[k]=[round(float(q),1) for q in V.px(p)]
    b['face']=[round(float(q),1) for q in V.px(ap(mo.at('Head',i),HC+A3(0,-.05,0)))]
    al=(c[...,3]>8).astype(np.uint8); cc=c.copy()   # colour runs a little past the edge, so filtering never picks up black
    for _ in range(3): bl=cv2.blur(cc[...,:3].astype(np.float32)*al[...,None],(3,3)); wt=cv2.blur(al.astype(np.float32),(3,3))[...,None]; nm=cv2.dilate(al,np.ones((3,3),np.uint8)); f=(nm==1)&(al==0); cc[f,:3]=(bl/np.maximum(wt,1e-4))[f].clip(0,255).astype(np.uint8); al=nm
    return an,i,cc[y0:y1,x0:x1],n[y0:y1,x0:x1],float(B['x0']+x0-V.ox),float(B['y0']+y0-V.oy),b
def build(w,pool):
    t0=time.time(); J=[(w,an,i) for an,q in ACTS[w].items() for i in range(len(q['f']))]; it=pool.map(one,J,chunksize=4); it.sort(key=lambda t:-t[2].shape[0]); area=sum((t[2].shape[0]+2)*(t[2].shape[1]+2) for t in it); W=min(8192,int(np.ceil(np.sqrt(area)*1.03/256)*256)); x=y=h=0; pos=[]
    for t in it:
        hh,ww=t[2].shape[:2]
        if x+ww+2>W: x=0; y+=h+2; h=0
        pos.append((x,y)); x+=ww+2; h=max(h,hh)
    H=(y+h+3)//4*4; A=np.zeros((H,W,4),np.uint8); N=np.zeros((H,W,3),np.uint8); N[:]=(128,128,255); fr={}; bo={}
    for t,(x,y) in zip(it,pos): hh,ww=t[2].shape[:2]; A[y:y+hh,x:x+ww]=t[2]; N[y:y+hh,x:x+ww]=t[3]; fr.setdefault(t[0],{})[t[1]]=[x,y,ww,hh,round(t[4],1),round(t[5],1)]; bo.setdefault(t[0],{})[t[1]]=t[6]
    cv2.imwrite(OUT+f'/tex/ch_{w}.png',A[...,[2,1,0,3]]); cv2.imwrite(OUT+f'/tex/ch_{w}_n.png',cv2.resize(N[...,::-1],(W//2,H//2),interpolation=cv2.INTER_AREA))
    json.dump(dict(ppm=view_of(w).ppm,anims={a:dict(f=[fr[a][i] for i in range(len(fr[a]))],b=[bo[a][i] for i in range(len(bo[a]))]) for a in ACTS[w]}),open(OUT+f'/data/ch_{w}.json','w'),separators=(',',':')); print(w,W,H,len(it),round(time.time()-t0),'s',flush=True)
if __name__=='__main__':
    L=list(CAST) if sys.argv[1:]==['all'] else sys.argv[1:]
    with mp.get_context("spawn").Pool(int(os.environ.get('NP',4))) as p:
        for w in L: build(w,p)
