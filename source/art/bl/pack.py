"""python pack.py DIR NAME...   joins rendered drawings into tex/ch_NAME.png, _n.png and data/ch_NAME.json"""
import sys,json,glob,os,cv2,numpy as np
D=sys.argv[1]; OUT=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project'); SUB=int(os.environ.get('SUB',2)); R=[r for f in glob.glob(D+'/**/meta_*.json',recursive=True) for r in json.load(open(f))]; F={os.path.basename(f):f for f in glob.glob(D+'/**/*.png',recursive=True)}
Q=9          # empty border: the light round the edge is drawn by the game and needs room
def pad(im,n=0): return cv2.copyMakeBorder(im,Q,Q,Q,Q,cv2.BORDER_REPLICATE) if n else np.dstack([cv2.copyMakeBorder(im[...,:3],Q,Q,Q,Q,cv2.BORDER_REPLICATE),cv2.copyMakeBorder(im[...,3],Q,Q,Q,Q,cv2.BORDER_CONSTANT,value=0)])
for w in sys.argv[2:]:
    it=[(a,i,x-Q,y-Q,b,pad(cv2.imread(F[f'{w}.{a}.{i:03d}.png'],-1)),pad(cv2.imread(F[f'{w}.{a}.{i:03d}.n.png']),1)) for ww,a,i,x,y,b in R if ww==w]; it.sort(key=lambda t:-t[5].shape[0]); area=sum((t[5].shape[0]+2)*(t[5].shape[1]+2) for t in it); W=min(8192,int(np.ceil(np.sqrt(area)*1.02/256)*256)); x=y=h=0; pos=[]
    PG=[[]]; x=y=h=0        # a page is never larger than 8192: some phones cannot hold more
    for t in it:
        hh,ww=t[5].shape[:2]
        if x+ww+2>W: x=0; y+=h+2; h=0
        if y+hh+2>8192: PG.append([]); x=y=h=0
        PG[-1].append((t,x,y)); x+=ww+2; h=max(h,hh)
    fr={}; bo={}
    for pg,L in enumerate(PG):
        H=(max(y+t[5].shape[0] for t,x,y in L)+3)//4*4; A=np.zeros((H,W,4),np.uint8); N=np.zeros((H,W,3),np.uint8); N[:]=(255,128,128)
        for t,x,y in L: hh,ww=t[5].shape[:2]; A[y:y+hh,x:x+ww]=t[5]; N[y:y+hh,x:x+ww]=t[6]; fr.setdefault(t[0],{})[t[1]]=[x,y,ww,hh,round(t[2],1),round(t[3],1)]+([pg] if pg else []); bo.setdefault(t[0],{})[t[1]]=t[4]
        nm=w+(f'_p{pg}' if pg else ''); cv2.imwrite(f'{OUT}/tex/ch_{nm}.png',A); cv2.imwrite(f'{OUT}/tex/ch_{nm}_n.png',cv2.resize(N,(W//2,H//2),interpolation=cv2.INTER_AREA)); print(nm,W,H)
    for a in fr: assert sorted(fr[a])==list(range(len(fr[a]))),(w,a,'missing frames',len(fr[a]))
    ppm={'keeper':190}.get(w,180)
    json.dump(dict(ppm=ppm,sub=SUB,pages=len(PG),anims={a:dict(f=[fr[a][i] for i in range(len(fr[a]))],b=[bo[a][i] for i in range(0,len(bo[a]),SUB)]) for a in fr}),open(f'{OUT}/data/ch_{w}.json','w'),separators=(',',':')); print(w,len(it),{a:len(fr[a]) for a in fr})
