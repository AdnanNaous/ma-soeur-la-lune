"""the faces in the conversations: the same figures, seen close. python portrait3.py [names]   (writes tex/po_*.png)
moonlight from behind on one side, the lantern from below on the other, and in the middle a hole with two lights"""
from cast import *; from acts import ACTS,motion; import sys,time
OUT=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project')+'/tex/'
W,H=1350,1650
def noise(h,w,s,seed,stretch=1.0): R=np.random.RandomState(seed); n=cv2.resize(R.randn(int(h/s)+3,int(w/s/stretch)+3).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC); return n
def fbm(h,w,s,seed): return sum(noise(h,w,s/2**k,seed+k)*.5**k for k in range(4))
SETS={ # file, figure, mood -> (eye kind, open, size, head pitch, head yaw, tilt)
 'margaux':('margaux','idle',dict(__=('sad',1.0,1.0,-6,-22),sad=('sad',.62,1.0,6,-14),fear=('round',1.12,.86,-10,-30),anger=('angry',1.05,1.06,2,-28),blink=('sad',.10,1.0,-6,-22)),0),
 'margauxw':('margaux_w','idle',dict(__=('sad',1.0,1.0,-6,-22),sad=('sad',.62,1.0,6,-14),fear=('round',1.12,.86,-10,-30),anger=('angry',1.05,1.06,2,-28),blink=('sad',.10,1.0,-6,-22)),0),
 'elodie':('elodie','idle',dict(__=('round',1.0,1.0,-8,-24),sad=('sad',.70,1.0,6,-16),fear=('round',1.15,.85,-12,-32),blink=('round',.10,1.0,-8,-24)),0),
 'watchman':('watchman','talk',dict(__=('slit',1.0,1.15,-2,-22)),1),'bastien':('bastien','talk',dict(__=('round',.92,1.0,-4,-26)),1),'corbeau':('corbeau','idle',dict(__=('crow',1.0,1.15,2,-10)),1),'keeper':('keeper','idle',dict(__=('angry',1.0,1.15,-26,-26)),1),'weeper':('weeper','idle',dict(),0)}
FR=dict(margaux=(.84,1.395),margauxw=(.84,1.395),elodie=(.82,1.32),watchman=(1.12,1.66),bastien=(1.02,1.47),corbeau=(.90,1.42),keeper=(1.60,1.92),weeper=(1.0,1.6))
def finer(F,who):
    R=np.random.RandomState
    if who.startswith('margaux'): F.H=hairdo(R(11),13,12,.42,.33,(.026,.040),bang=9,flick=.075,bw=.023,n=26); 
    if who=='elodie': F.H=hairdo(R(21),12,10,.25,.21,(.026,.038),bang=9,len_mid=.05,flick=.06,bw=.024,n=26)
    if who=='watchman': F.H=hairdo(R(5),11,9,.20,.18,(.020,.030),bang=0,len_mid=.03,n=26)
    if who=='bastien': F.H=hairdo(R(8),11,10,.12,.13,(.024,.034),bang=8,len_mid=.03,flick=.07,bw=.022,n=26)
    if who=='corbeau': F.H=hairdo(R(3),12,10,.30,.27,(.022,.032),bang=6,len_mid=.05,bl=-.05,n=26)
    if who=='keeper': F.H=hairdo(R(23),16,12,.56,.44,(.018,.028),bang=0,len_mid=.10,flick=.03,n=26)
def shoot(name,mood,q,flip,frame=4,clip=None,view=46,fade=True,smoke=True,par2=None,fr=None,warm=1.0,mods=None,lan=True,dim=1.0,elev=3,extra=None,size=None):
    global W,H
    W,H=size or (1350,1650)
    who,an,_,_=SETS[name]; kind,op,sz,pitch,yaw=q; F=CAST[who](); F.eye=kind; F.esize*=sz; finer(F,name); s=dict(ACTS[who][an]); 
    mo=Motion(clip or s['c'],s['f'] if clip is None else [frame]*8,True,F.leg,F.head,yaw,pitch,3,None if name not in('margaux','margauxw') or not lan else lantern_arm(-.30,-.20,.92,1),F.sh,mods,neck=F.neckup); par=dict(s['par']); par['eyes']=op; par['drag']=.24; par.update(par2 or {})
    h,cz=fr or FR[name]; ppm=H/h; V=View(ppm,W/ppm,h,0,view,elev,2); V.oy=(cz+h/2)*ppm; V.ground=0; V.H=H; V.W=W
    P=F.parts(mo,4,par)+(extra(mo) if extra else []); hd=mo.pos('Head',4)*.4+ap(mo.at('Head',4),HC)*.6; V.ox=W*.5-(hd@V.B[0])*ppm*.75
    B=raster(V,P); c,n=page(V,B,P,line=max(1.6,ppm/216*.62)); x0,y0=B['x0'],B['y0']; C=np.zeros((H,W,4),np.float32); N=np.zeros((H,W,3),np.float32); N[...,2]=1; hh=min(c.shape[0],H-y0); ww=min(c.shape[1],W-x0); C[y0:y0+hh,x0:x0+ww]=c[:hh,:ww]; N[y0:y0+hh,x0:x0+ww]=n[:hh,:ww]/127.5-1
    ids=cv2.resize(B['id'].astype(np.float32),(B['id'].shape[1]//2,B['id'].shape[0]//2),interpolation=cv2.INTER_NEAREST).astype(int); ID=np.zeros((H,W),int); ID[y0:y0+hh,x0:x0+ww]=ids[:hh,:ww]
    a=C[...,3]/255; im=C[...,:3]/255; gl=np.clip(1-(N[...,2]*.5+.5),0,1)*(a>.5); nx,ny=N[...,0],N[...,1]; lum=im.mean(2); ink=(lum<.07); yy,xx=np.mgrid[0:H,0:W].astype(np.float32); yy/=H; xx/=W
    # where the pieces are
    hair=np.zeros((H,W),np.float32); face=np.zeros((H,W),bool)
    for k,p in enumerate(P):
        if p.get('fn') and 'strand' in p['fn'].__qualname__ and name!='corbeau' or (name=='corbeau' and p.get('g0')==.25): hair[ID==k+1]=1
        if p.get('fn_glow') is not None and tuple(np.round(p['c']))==tuple(VOID): face|=(ID==k+1)
    print('face',int(face.sum()),'hair',int(hair.sum()))
    # the night: everything sinks toward blue-black, more at the hem
    br=fbm(H,W,170,3); st=noise(H,W,9,5,.12)*.5+noise(H,W,4,6,.10)*.35; im=im*(1+.055*st[...,None]+.05*br[...,None]); g_=im.mean(2,keepdims=True); im=np.where((im[...,:1]>im[...,2:]*1.35),im,g_+(im-g_)*.72)*np.array([.68,.71,.83])
    # moon from behind: a hard cold edge on her back side, soft inside it
    d=cv2.distanceTransform((a>.5).astype(np.uint8),cv2.DIST_L2,5); ml=np.clip(-nx*.95+ny*.62,0,1); band=np.clip((ml-.46)/.05,0,1); rim=band*(~ink)*(.28+.72*np.exp(-d/70)); im+=rim[...,None]*np.array([.42,.58,.86])*(.22+.80*lum[...,None])
    top=np.clip((ny-.62)/.06,0,1)*(~ink); im+=top[...,None]*np.array([.20,.27,.40])*(.10+.5*lum[...,None])
    # the lantern from below, warm, in two hard steps with a soft end
    lx,ly=.80,1.02; r=np.sqrt(((xx-lx)*W/H)**2+(yy-ly)**2); wl=np.clip(nx*.75-ny*.45+.18,0,1); w2=(np.clip((wl-.40)/.05,0,1)*.6+np.clip((wl-.70)/.05,0,1)*.4)*np.exp(-(r/.46)**2)*(~ink)*warm; im+=w2[...,None]*np.array([1.0,.50,.20])*(.16+1.15*lum[...,None])
    # the void in the face: not a flat black, something slowly turns in it
    f=cv2.GaussianBlur(face.astype(np.float32),(0,0),2); sw=np.clip(fbm(H,W,120,9)*.5+.5,0,1); vd=np.stack([.010+.020*sw,.012+.026*sw,.026+.050*sw],-1); fe=np.clip(1-cv2.distanceTransform(face.astype(np.uint8),cv2.DIST_L2,5)/46,0,1)*(nx<-.1); vd=vd+fe[...,None]*np.array([.05,.075,.13])*.5; g3=gl[...,None]; im=im*(1-f[...,None]*(1-g3))+vd*f[...,None]*(1-g3)
    # eyes: a light with a middle, and what it does to the dark around it
    gc=np.asarray(F.glow)/255; ew=cv2.GaussianBlur(gl.astype(np.float32),(0,0),7); core=np.clip((ew-.55)/.4,0,1); im=im*(1-g3)+g3*(gc*.92+core[...,None]*(1-gc*.92)); 
    halo=cv2.GaussianBlur(gl.astype(np.float32),(0,0),26)*1.1+cv2.GaussianBlur(gl.astype(np.float32),(0,0),85)*1.6; im+=halo[...,None]*gc*(1-g3)*.55
    if mood=='sad':   # one line of light runs down
        ys,xs=np.where(cv2.erode(gl.astype(np.float32),np.ones((5,5)))>.6)
        if len(xs):
            q_=xs<(xs.min()+xs.max())/2; ys,xs=ys[q_],xs[q_]
            m=np.zeros((H,W),np.float32); cx=xs.mean()+xs.std()*.4; cy=ys.max()-10; pts=[(cx+6*math.sin(k*.5),cy+k*13) for k in range(15)]
            for k in range(14): cv2.line(m,tuple(int(v) for v in pts[k]),tuple(int(v) for v in pts[k+1]),1.0,int(7-3.5*k/14)+1,cv2.LINE_AA)
            cv2.circle(m,(int(pts[-1][0]),int(pts[-1][1])),9,1.0,-1,cv2.LINE_AA); im+=(m*.8+cv2.GaussianBlur(m,(0,0),16)*1.3)[...,None]*gc*f[...,None]
    if mood=='anger': im*=np.array([1.10,.93,.93])
    if mood=='fear': im*=np.array([.88,.95,1.07])
    # the dark leaks out around the head
    fy,fx=np.where(face); cx,cy=(fx.mean(),fy.mean()) if len(fx) else (W/2,H*.35); dd=np.sqrt(((xx*W-cx)/300)**2+((yy*H-cy)/380)**2); sm=np.clip(1.70-dd+fbm(H,W,380,21)*.30,0,1)**1.4*.86; sm=cv2.GaussianBlur(sm.astype(np.float32),(0,0),5)*(1 if smoke else 0)
    al=np.maximum(a,sm*(1-a)*.85); im=np.where((a>.02)[...,None],im*a[...,None]/np.maximum(al,.02)[...,None]+np.array([.010,.012,.026])*(1-a[...,None]/np.maximum(al,.02)[...,None]),np.array([.012,.014,.030]))
    lk=np.clip(fbm(H,W,260,33)*.5,0,1)*np.clip(1-np.abs(dd-1.0)/.55,0,1)*(1-a); im+=lk[...,None]*np.array([.05,.065,.11])
    # below it dissolves like smoke
    if fade: fd=np.clip((1.0-yy)/.20+fbm(H,W,240,40)*.16*np.clip((yy-.68)/.2,0,1),0,1)
    if fade: al=al*np.where(yy>.66,np.clip(fd,0,1)**1.2,1); im*=(1-.55*np.clip((yy-.60)/.40,0,1))[...,None]
    im*=dim
    im=im+np.random.RandomState(1).normal(0,.012,(H,W))[...,None]; im=np.clip(im,0,1); im=im*im*(3-2*im)*.40+im*.60
    o=np.dstack([im,al]).clip(0,1); 
    if flip: o=o[:,::-1]; hair=hair[:,::-1]
    return (o*255).astype(np.uint8),(cv2.GaussianBlur(cv2.resize(hair,(450,550),interpolation=cv2.INTER_AREA),(0,0),2)*255).astype(np.uint8)
if __name__=='__main__':
    for nm in (sys.argv[1:] or [k for k in SETS if k!='weeper']):
        for mood,q in SETS[nm][2].items():
            t=time.time(); o,h=shoot(nm,mood,q,SETS[nm][3]); cv2.imwrite(OUT+f"po_{nm}{'' if mood=='__' else '_'+mood}.png",o[...,[2,1,0,3]]); print(nm,mood,round(time.time()-t,1),flush=True)
            if mood=='__' and nm in('margaux','elodie'): cv2.imwrite(OUT+f'po_{nm}_h.png',h)
