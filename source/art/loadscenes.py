"""The loading scenes: one composition for every place, baked from the game's own pictures into a few light layers.
usage: python loadscenes.py [place ...] [--prev DIR]     writes project/tex/ls_<place>_<n>.webp and project/data/loadscenes.json
A layer is a 2400x1000 stage (blurred ones are stored at half size). Loader.gd stacks them, puts moving fog between them and
adds what lives: snow, drops, a lamp on its chain, somebody at a window. After new layers: import, then --set, then import again."""
import os,sys,json,re,glob
import numpy as np, cv2
from numba import njit,prange
HERE=os.path.dirname(os.path.abspath(__file__)); PR=os.path.join(HERE,'..','..','project'); T=os.path.join(PR,'tex')
W,H=2400,1000
RNG=np.random.default_rng(9)
BLOOD=(.95,.23,.15)
_c={}
def rd(n):
    if n not in _c:
        i=cv2.imread(f'{T}/{n}.png',cv2.IMREAD_UNCHANGED)
        if i is None: raise SystemExit('no '+n)
        i=i.astype(np.float32)/(65535. if i.dtype==np.uint16 else 255.)
        if i.ndim==2: i=np.dstack([i]*3)
        i=i[...,[2,1,0]+([3] if i.shape[2]==4 else [])]
        _c[n]=i
    return _c[n]
def has(n): return os.path.exists(f'{T}/{n}.png')
@njit(parallel=True,cache=True)
def kuwa(a,r):
    # brush: every point takes the calmest of its four neighbourhoods. Alpha rides along (premultiplied)
    h,w,c=a.shape; o=np.empty_like(a)
    for y in prange(h):
        for x in range(w):
            best=1e9; m0=m1=m2=m3=0.0
            for q in range(4):
                sx=-r if q%2==0 else 0; sy=-r if q<2 else 0; n=0; s0=s1=s2=s3=0.0; l1=l2=0.0
                for j in range(sy,sy+r+1):
                    yy=min(max(y+j,0),h-1)
                    for i in range(sx,sx+r+1):
                        xx=min(max(x+i,0),w-1); p=a[yy,xx]; s0+=p[0]; s1+=p[1]; s2+=p[2]; s3+=p[3]; l=p[0]*.3+p[1]*.6+p[2]*.1+p[3]*.25; l1+=l; l2+=l*l; n+=1
                v=l2/n-(l1/n)**2
                if v<best: best=v; m0=s0/n; m1=s1/n; m2=s2/n; m3=s3/n
            o[y,x,0]=m0; o[y,x,1]=m1; o[y,x,2]=m2; o[y,x,3]=m3
    return o
def noise(w,h,s,seed=0):
    r=np.random.default_rng(seed); o=np.zeros((h,w),np.float32); a=1.
    for k in range(5):
        g=r.random((max(2,int(h/s)+2),max(2,int(w/s)+2))).astype(np.float32); o+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); a*=.55; s=max(2,s/2.1)
    o-=o.min(); return o/o.max()
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Sc:
    def __init__(s,n,fog,amb=(.30,.375,.54),key=(.60,.69,.98),kd=(.5,.75),paint=2):
        s.n=n; s.fogc=np.array(fog,np.float32); s.amb=np.array(amb,np.float32); s.key=np.array(key,np.float32); s.kd=np.array([kd[0],kd[1],.42],np.float32); s.kd/=np.linalg.norm(s.kd)
        s.L=[]; s.lights=[]; s.meta={"lights":[],"swing":[],"gone":[],"layers":[]}; s.paint=paint
    def layer(s,par,blur=0.,half=False,fog=0.,mist=None,sway=0.,wet=0.,paint=None):
        """par: how much it moves. mist: [strength,y,h] fog drawn in front of this layer when the game runs"""
        s.L.append(dict(a=np.zeros((H,W,4),np.float32),par=par,blur=blur,half=half or blur>3,fog=fog,paint=s.paint if paint is None else paint))
        s.meta["layers"].append({"par":par,"mist":mist or [],"sway":sway,"wet":wet}); return s
    @property
    def a(s): return s.L[-1]['a']
    def over(s,img,x,y):
        """premultiplied img onto the current layer at x,y"""
        h,w=img.shape[:2]; x=int(round(x)); y=int(round(y)); x0,y0=max(0,x),max(0,y); x1,y1=min(W,x+w),min(H,y+h)
        if x1<=x0 or y1<=y0: return
        q=img[y0-y:y1-y,x0-x:x1-x]; d=s.a[y0:y1,x0:x1]; d*=1-q[...,3:4]; d+=q
    def light(s,x,y,r,c,i=1.): s.lights.append((x,y,r,np.array(c,np.float32)*i)); return s
    def dark(s): s.lights=[]; return s
    def sp(s,n,x,y,h,flip=False,fog=None,br=1.,rot=0.,em=1.,crop=None,tint=None,al=1.,nk=1.,hang=False,sq=1.,pane=None,emt=None):
        """a picture of the game, lit again: x,y where it stands (or hangs), h its height on the stage"""
        d=rd(n); a=d[...,3:4] if d.shape[2]==4 else np.ones(d.shape[:2]+(1,),np.float32); rgb=d[...,:3]
        nm=rd(n+'_n')[...,:3] if has(n+'_n') else None; e=rd(n+'_e')[...,:3] if has(n+'_e') and em>0 else None
        ys=np.where(a[...,0].max(1)>.15)[0]; xs=np.where(a[...,0].max(0)>.15)[0]; y0,y1,x0,x1=ys[0],ys[-1]+1,xs[0],xs[-1]+1
        if crop: cw,ch=x1-x0,y1-y0; x0,x1,y0,y1=x0+int(cw*crop[0]),x0+int(cw*crop[2]),y0+int(ch*crop[1]),y0+int(ch*crop[3])
        k=h/(y1-y0); sz=(max(2,int((x1-x0)*k*sq)),max(2,int(h))); it=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC
        R=lambda i: cv2.resize(i[y0:y1,x0:x1],sz,interpolation=it).reshape(sz[1],sz[0],-1)
        al_=np.clip(R(a),0,1); rg=np.clip(R(rgb*a)/np.maximum(al_,1e-3),0,1); N=R(nm)*2-1 if nm is not None else None; E=np.clip(R(e),0,4) if e is not None else None
        if pane is not None:   # the glass of a window lets the night in
            g=R(rd(n+'_e')[...,:3]).max(-1,keepdims=True); bars=1-ss(-.03,.015,cv2.GaussianBlur(rg[...,2]-rg[...,0],(0,0),.8))[...,None]; al_=al_*(1-ss(.10,.22,g)*(1-pane)*(1-bars*.92)); E=None
        if flip:
            al_,rg=al_[:,::-1],rg[:,::-1]
            if N is not None: N=N[:,::-1].copy(); N[...,0]*=-1
            if E is not None: E=E[:,::-1]
        rg=rg**1.05
        h_,w_=al_.shape[:2]; px=x-w_/2; py=y if hang else y-h_
        if N is None: N=np.dstack([np.zeros((h_,w_)),np.zeros((h_,w_)),np.ones((h_,w_))]).astype(np.float32)
        nz=np.sqrt(np.clip(1-(N[...,:2]**2).sum(-1,keepdims=True),0,1)); rn=np.concatenate([N[...,:2]*1.35,nz],-1); rn/=np.linalg.norm(rn,axis=-1,keepdims=True)+1e-6
        nl=np.clip((rn*s.kd).sum(-1,keepdims=True),0,1)**1.25; cav=ss(.30,.97,nz); up=rn[...,1:2]*.5+.5
        col=rg*(s.amb*(.26+.86*up)*(.46+.6*cav)+s.key*nl*.95*nk)
        yy,xx=np.mgrid[0:h_,0:w_].astype(np.float32)
        for (lx,ly,r,c) in s.lights:
            dx=lx-(xx+px); dy=(yy+py)-ly; D=np.sqrt(dx*dx+dy*dy+(r*.12)**2); f=np.clip(1-D/r,0,1)**2; g=np.clip((rn[...,0]*dx+rn[...,1]*dy+rn[...,2]*r*.35)/D,0,1.4)
            col=col+rg*c*(f*g*2.2)[...,None]
        # moonlight along the edge
        ed=al_[...,0]; sh=np.roll(ed,(3,int(-3*np.sign(s.kd[0]))),(0,1)); col=col+s.key*(np.clip(ed-cv2.GaussianBlur(sh,(0,0),1.6),0,1)*.30*nk)[...,None]
        if tint is not None: col=col*np.array(tint,np.float32)
        col=col*br; f=s.L[-1]['fog'] if fog is None else fog; col=col*(1-f)+s.fogc*f
        if E is not None: col=col+E*em*(1-f*.6)*(np.array(emt,np.float32) if emt is not None else 1.)
        im=np.concatenate([col*al_,al_],-1)*al; im=im.astype(np.float32)
        if rot:
            m=cv2.getRotationMatrix2D((w_/2,0 if hang else h_),rot,1); D=int(abs(np.sin(np.radians(rot)))*max(h_,w_))+4; m[:,2]+=D; im=cv2.warpAffine(im,m,(w_+2*D,h_+2*D)); px-=D; py-=D
        s.over(im,px,py); return s
    def tile(s,n,x0,x1,y,h,**k):
        d=rd(n); c=k.get('crop',(0,0,1,1)); w=h*d.shape[1]*(c[2]-c[0])/(d.shape[0]*(c[3]-c[1]))*.985; x=x0+w/2
        while x-w/2<x1: s.sp(n,x,y,h,**k); x+=w
        return s
    def rect(s,x0,y0,x1,y1,c,a=1.,soft=0.):
        """a plain area with soft borders; c and a may be functions of (u,v)"""
        m=int(soft*2.5)+1; w,h=int(x1-x0)+2*m,int(y1-y0)+2*m; v,u=np.mgrid[0:h,0:w].astype(np.float32); u=(u-m)/max(1,w-2*m); v=(v-m)/max(1,h-2*m)
        A=((u>=0)&(u<=1)&(v>=0)&(v<=1)).astype(np.float32)
        if soft: A=cv2.GaussianBlur(A,(0,0),soft)
        A=A*(a(u,v) if callable(a) else a); C=c(u,v) if callable(c) else np.ones((h,w,1),np.float32)*np.array(c,np.float32); s.over(np.concatenate([C*A[...,None],A[...,None]],-1).astype(np.float32),x0-m,y0-m); return s
    def sky(s,top,mid,low,hz=.8,clouds=.35,stars=1.,seed=1):
        v=np.linspace(0,1,H,dtype=np.float32)[:,None,None]/hz; t,m,l=[np.array(q,np.float32) for q in (top,mid,low)]
        c=np.where(v<.5,t+(m-t)*ss(0,.5,v),m+(l-m)*ss(.5,1,v)); c=np.repeat(c,W,1); n=noise(W,H,420,seed); n2=noise(W,H,150,seed+5)
        cl=ss(.42,.86,n*.65+n2*.35)[...,None]*clouds; c=c*(1-cl)+(c*1.7+np.array(l)*.35)*cl
        if stars:
            r=np.random.default_rng(seed+3); st=np.zeros((H,W),np.float32)
            for i in range(520): st[int(r.random()**1.4*H*.72),int(r.random()*W)]=r.random()**3*.9+.08
            st=cv2.GaussianBlur(st,(0,0),.9)*3; c=c+(st*(1-cl[...,0]))[...,None]*np.array([.80,.88,1.0])*stars
        s.a[...,:3]=c; s.a[...,3]=1; return s
    def moon(s,x,y,r,red=1.,glow=1.):
        """always red: this is one of the nine nights"""
        s.meta["moon"]=[x,y,r,len(s.L)-1]; m=rd('moon'); a=m[...,3:4]; im=np.concatenate([m[...,:3]*np.array([1.02,.92,.86])*a,a],-1); im=cv2.resize(im,(int(2*r*1.13),)*2,interpolation=cv2.INTER_AREA)
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32); D=np.sqrt((xx-x)**2+(yy-y)**2)/r
        g=(np.exp(-(D/1.42)**2)*.36+np.exp(-(D/2.7)**2)*.085)[...,None]*np.array(BLOOD)*glow; s.a[...,:3]+=g*np.maximum(s.a[...,3:4],0); s.over(im,x-im.shape[1]/2,y-im.shape[0]/2)
        n=ss(.50,.82,noise(W,H,260,31))*ss(1.6,.6,D)*.62; s.a[...,:3]=s.a[...,:3]*(1-n[...,None])+np.array([.10,.035,.050])*n[...,None]; return s
    def glow(s,x,y,r,c,a=.5,ry=None):
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32); g=np.exp(-(((xx-x)/r)**2+((yy-y)/(ry or r))**2)*2.6)*a; s.a[...,:3]+=g[...,None]*np.array(c,np.float32); s.a[...,3]=np.maximum(s.a[...,3],g*max(c)); return s
    def ridge(s,y,h,seed=1,br=1.,far=.7):
        """mountains: slopes with snow in the moonlight that go down into haze, never a flat cut-out. far: how much haze is before them"""
        xs=np.arange(W,dtype=np.float32); f=lambda sc,sd: noise(W,64,sc,sd)[20]
        n=1-np.abs(f(760,seed)*2-1)*.9; n=n*.62+(1-np.abs(f(300,seed+1)*2-1))*.27+f(90,seed+2)*.09+f(26,seed+3)*.035; n=(n-n.min())/(n.max()-n.min()); top=y-h*(.22+.78*n)
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32); d=yy-top[None]; A=ss(-1.2,2.2,d); v=np.clip(d/(h*1.05),0,1.4)
        # gullies run down the slopes: noise stretched along the fall, leaning away from every summit
        lean=np.gradient(cv2.GaussianBlur(top[None],(0,0),40)[0])[None]*-1.1; g=noise(W+800,H,150,seed+4); g2=noise(W+800,H,46,seed+5); mx=(xx+400+d*lean*.9).astype(np.float32); my=(yy*.42).astype(np.float32)
        a=cv2.remap(g,mx,my,cv2.INTER_LINEAR)*.68+cv2.remap(g2,mx,my,cv2.INTER_LINEAR)*.32; a=cv2.GaussianBlur(a,(0,0),1.2); sh=cv2.Sobel(a,cv2.CV_32F,1,0,ksize=5)*np.sign(s.kd[0]+1e-6); sh=np.clip(sh*.55+.42+lean*np.sign(s.kd[0]+1e-6)*-.30,0,1)
        snow=ss(.40,.80,sh)*(1-ss(.10,.95,v))*(.6+.6*a); rim=np.exp(-np.clip(d,0,99)/5.)*.35
        rock=s.fogc*.40+s.key*(.035+.04*sh[...,None]); c=rock+(s.key*np.array([.80,.92,1.1]))*((snow*.30+rim*.16)*br)[...,None]; hz=np.clip(far+(1-far)*ss(.15,1.05,v),0,1)[...,None]; c=c*(1-hz)+s.fogc*(.92+.25*v[...,None])*hz
        s.over(np.concatenate([c*A[...,None],A[...,None]],-1).astype(np.float32),0,0); return s
    def rays(s,x,y,r,a=.20,c=(.62,.60,.86)):
        """moonlight that fans out between the things in front of it, cold away from the disc"""
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32); an=np.arctan2(yy-y,xx-x); D=np.hypot(xx-x,yy-y); g=np.random.default_rng(int(x)).random(4096).astype(np.float32)
        q=lambda n: np.interp((an/(2*np.pi)+.5)*n,np.arange(n+1),np.append(g[:n],g[0])).astype(np.float32)
        f=ss(.46,.95,q(23)*.5+q(61)*.3+q(139)*.2)*np.exp(-D/(r*3.1))*ss(r*.8,r*1.5,D)*a*(.55+.8*noise(W,H,380,61)); f=cv2.GaussianBlur(f,(0,0),3); near=np.exp(-D/(r*1.3))[...,None]
        s.a[...,:3]+=f[...,None]*(np.array(c)*(1-near)+np.array([1.,.32,.24])*near); s.a[...,3]=np.maximum(s.a[...,3],np.clip(f,0,1)); return s
    def hole(s,x0,y0,x1,y1,soft=5):
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32); s.a[:]*=1-ss(soft,-soft,np.maximum(np.abs(xx-(x0+x1)/2)-(x1-x0)/2,np.abs(yy-(y0+y1)/2)-(y1-y0)/2))[...,None]; return s
    def window(s,x,y,h,pane=.12,**k):
        """a real window: a hole in the wall, and thin glass in it"""
        s.hole(x-.26*h,y-.80*h,x+.26*h,y-.09*h); return s.sp('iwindow',x,y,h,pane=pane,em=0,**k)
    def shaft(s,x0,y0,x1,y1,w0,w1,c,a=.3,soft=26):
        """a beam of light from x0,y0 to x1,y1"""
        P=np.array([[x0-w0,y0],[x0+w0,y0],[x1+w1,y1],[x1-w1,y1]],np.float32); m=np.zeros((H,W),np.float32); cv2.fillPoly(m,[P.astype(np.int32)],1.); m=cv2.GaussianBlur(m,(0,0),soft)
        yy=np.mgrid[0:H,0:W][0].astype(np.float32); u=np.clip((yy-y0)/(y1-y0+1e-3),0,1); g=m*a*(1-ss(.35,1.,u)*.85)*(.7+.5*noise(W,H,300,77)); s.a[...,:3]+=g[...,None]*np.array(c,np.float32); s.a[...,3]=np.maximum(s.a[...,3],np.clip(g*max(c),0,1)); return s
    def earth(s,y,c=(.012,.016,.030),amp=26,seed=3,top=(.10,.14,.24),a=1.,snow=0.):
        """a dark uneven ground from y down, with a little light on its back"""
        n=noise(W,64,520,seed)[10]*amp+noise(W,64,90,seed+1)[10]*amp*.25; yy=np.mgrid[0:H,0:W][0].astype(np.float32); d=yy-(y-n[None,:]); A=ss(-1.5,2.5,d)*a
        l=np.exp(-np.clip(d,0,999)/(26+snow*60))*(.55+.8*noise(W,H,60,seed+2)); C=np.array(c)[None,None]+l[...,None]*np.array(top)*(1+snow); C=C*(.75+.5*noise(W,H,34,seed+4))[...,None]; s.over(np.concatenate([C*A[...,None],A[...,None]],-1).astype(np.float32),0,0); return s
    def mirror(s,y,k=.55,tint=(.6,.72,1.),blur=5,src=None,fade=.9):
        """what is above y, seen again in still water"""
        for l in s.L[src:] if src is not None else s.L[-1:]:
            a=l['a']; h=min(H-int(y),int(y)); q=a[int(y)-h:int(y)][::-1].copy(); q=cv2.GaussianBlur(q,(0,0),blur,sigmaY=blur*2.2); v=np.linspace(1,1-fade,h,dtype=np.float32)[:,None,None]; q[...,:3]*=np.array(tint,np.float32)*k; q*=v
            d=a[int(y):int(y)+h]; d*=1-q[...,3:4]; d+=q
        return s
    def fig(s,ch,an,fr,x,y,h,flip=False,c=(.010,.013,.026),eyes=0.,a=1.,rim=.25,crop=None,melt=0.):
        """somebody, as a dark shape"""
        J=json.load(open(f'{PR}/data/ch_{ch}.json')); f=J['anims'][an]['f']; f=[int(round(v)) for v in f[fr%len(f)][:4]]; im=rd('ch_'+ch); g=im.shape[0]/rd('ch_'+ch+'_n').shape[0]; im=im[f[1]:f[1]+f[3],f[0]:f[0]+f[2]]; nm=rd('ch_'+ch+'_n')[int(f[1]/g):int((f[1]+f[3])/g),int(f[0]/g):int((f[0]+f[2])/g),:3]; nm=cv2.resize(nm,(f[2],f[3]),interpolation=cv2.INTER_LINEAR)   # the relief is kept at half size
        if crop: y0,y1=int(im.shape[0]*crop[0]),int(im.shape[0]*crop[1]); im=im[y0:y1]; nm=nm[y0:y1]
        k=h/im.shape[0]; sz=(max(2,int(im.shape[1]*k)),int(h)); R=lambda i: cv2.resize(i,sz,interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC)
        A=np.clip(R(im[...,3:]).reshape(sz[1],sz[0],1),0,1); alb=np.clip(R(im[...,:3]*im[...,3:])/np.maximum(A,.02),0,1); nm=R(nm*im[...,3:])/np.maximum(A,.02)
        if flip: A,alb,nm=A[:,::-1],alb[:,::-1],nm[:,::-1].copy(); nm[...,0]=1-nm[...,0]
        # the blue of the normal map tells what shines by itself. The rest is nearly black, and the night only touches its edges
        shine=ss(.25,.85,1-nm[...,2:3])*(A>.5); xy=(nm[...,:2]*2-1)*(1-shine); z=np.sqrt(np.clip(1-(xy**2).sum(-1,keepdims=True),0,1)); L=s.kd/np.linalg.norm(s.kd)
        nl=np.clip((xy*L[:2]).sum(-1,keepdims=True)*1.15+z*L[2]*.25,0,1)**2.2; edge=np.clip(1-z,0,1)**1.5
        C=np.array(c)+alb*(.030+s.key*nl*rim*1.5+s.amb*edge*rim*.35)*(1-shine)+shine*alb*eyes*1.6
        C=C.astype(np.float32); Q=np.concatenate([C*A,A],-1).astype(np.float32)*a
        if melt: Q=Q*ss(1.,1-melt,np.linspace(0,1,Q.shape[0],dtype=np.float32))[:,None,None]
        return Q,(x-sz[0]/2,y-sz[1])
    def put(s,q): s.over(q[0],*q[1]); return s
    # ---- things that live: they are pictures of their own
    def extra(s,kind,q,**k):
        im,(x,y)=q; n=f'ls_{s.n}_{kind}{len(s.meta[kind])}'; save(im,n); s.meta[kind].append(dict(tex=n,x=round(float(x),1),y=round(float(y),1),w=im.shape[1],h=im.shape[0],l=len(s.L)-1,**k)); return s
    def cutout(s,n,x,y,h,**k):
        """the same as sp, but handed back as a loose picture"""
        keep=s.L; s.L=[dict(a=np.zeros((H,W,4),np.float32),fog=keep[-1]['fog'])]; s.sp(n,x,y,h,**k); a=s.a; s.L=keep; ys=np.where(a[...,3].max(1)>.01)[0]; xs=np.where(a[...,3].max(0)>.01)[0]; y0,y1,x0,x1=ys[0],ys[-1]+1,xs[0],xs[-1]+1; return a[y0:y1,x0:x1],(x0,y0)
    def lamp(s,x,y,r,c,a=.5,fl=.12): s.meta["lights"].append([x,y,r,list(c),a,fl,len(s.L)-1]); return s
def straight(a):
    """premultiplied light to an ordinary picture: light that is brighter than its shape becomes shape"""
    A=np.clip(np.maximum(a[...,3],a[...,:3].max(-1)),0,1); c=a[...,:3]/np.maximum(A,1e-4)[...,None]; return np.concatenate([np.clip(c,0,1),A[...,None]],-1)
def grade(a):
    """the look of the game: soft shoulder, blue shadows"""
    c=a[...,:3]*1.32; m=c.max(-1,keepdims=True); k=np.where(m>.55,(.55+(1-np.exp(-(m-.55)*1.35))*.45)/np.maximum(m,1e-4),1.); c=c*k; l=(c*np.array([.25,.6,.15])).sum(-1,keepdims=True); c=c*(np.array([.90,.98,1.10])*(1-ss(0,.45,l))+ss(0,.45,l)); return np.concatenate([np.clip(c,0,4),a[...,3:]],-1)
def save(im,n,q=93):
    i=straight(grade(im)); b=(np.clip(i,0,1)*255+.5).astype(np.uint8)[...,[2,1,0,3]]
    # colour under the empty parts, so no dark seam appears when it is scaled
    m=b[...,3]>8
    if m.any() and not m.all():
        bl=cv2.GaussianBlur((b[...,:3]*(b[...,3:]/255.)).astype(np.float32),(0,0),9); w=cv2.GaussianBlur((b[...,3]/255.).astype(np.float32),(0,0),9); f=(bl/np.maximum(w,1e-3)[...,None]).clip(0,255); b[...,:3]=np.where(m[...,None],b[...,:3],f.astype(np.uint8))
    cv2.imwrite(f'{T}/{n}.webp',b if b[...,3].min()<255 else b[...,:3],[cv2.IMWRITE_WEBP_QUALITY,q])
def done(s,prev):
    comp=np.zeros((H,W,3),np.float32); out=[]
    for i,l in enumerate(s.L):
        a=l['a']
        if l['paint']: a=kuwa(a,l['paint'])
        if l['blur']: a=cv2.GaussianBlur(a,(0,0),l['blur'],borderType=cv2.BORDER_REPLICATE)
        n=f'ls_{s.n}_{i}'
        # what shines spreads a little
        b=np.clip(a[...,:3]-.62,0,9); 
        if b.max()>0: a=a.copy(); a[...,:3]+=cv2.GaussianBlur(b,(0,0),16)*.8+cv2.GaussianBlur(b,(0,0),46)*.7
        im=cv2.resize(a,(W//2,H//2),interpolation=cv2.INTER_AREA) if l['half'] else a; save(im,n); s.meta["layers"][i]["tex"]=n
        g=straight(grade(a)); comp=comp*(1-g[...,3:])+g[...,:3]*g[...,3:]
        m=s.meta["layers"][i]["mist"]
        if m and prev:
            yy=np.mgrid[0:H,0:W][0].astype(np.float32); f=(np.exp(-((yy-m[1])/m[2])**2)*m[0]*(.45+.75*noise(W,H,300,i)))[...,None]; f=np.clip(f,0,1); comp=comp*(1-f)+s.fogc*1.25*f
    J=json.load(open(f'{PR}/data/loadscenes.json')) if os.path.exists(f'{PR}/data/loadscenes.json') else {}
    s.meta["fog"]=[round(float(x),4) for x in s.fogc]; J[s.n]=s.meta; json.dump(J,open(f'{PR}/data/loadscenes.json','w'),separators=(',',':'))
    if prev:
        for k in ('gone','swing'):
            for e in s.meta[k]:
                q=cv2.imread(f'{T}/{e["tex"]}.webp',-1).astype(np.float32)/255; x,y=int(e['x']),int(e['y']); x0,y0=max(0,x),max(0,y); x1,y1=min(W,x+q.shape[1]),min(H,y+q.shape[0]); q=q[y0-y:y1-y,x0-x:x1-x]; d=comp[y0:y1,x0:x1]; al=q[...,3:] if q.shape[2]==4 else 1; comp[y0:y1,x0:x1]=d*(1-al)+q[...,[2,1,0]]*al
        for (x,y,r,c,a,fl,li) in s.meta['lights']:
            yy,xx=np.mgrid[0:H,0:W].astype(np.float32); comp+=(np.exp(-(((xx-x)**2+(yy-y)**2)/r**2)*3)*a)[...,None]*np.array(c)
        cv2.imwrite(f'{prev}/{s.n}.png',(np.clip(comp,0,1)*255).astype(np.uint8)[...,::-1])
    print(s.n,len(s.L),'layers')
def settings():
    """import settings: compressed for the graphics chip, with mip levels"""
    for f in sorted(glob.glob(T+'/ls_*.webp.import')+glob.glob(T+'/load_*.webp.import')):
        if 'ls_girl' in f: continue
        s=o=open(f).read()
        for k,v in {'compress/mode':'2','compress/high_quality':'true','mipmaps/generate':'true','compress/normal_map':'2','detect_3d/compress_to':'0','process/fix_alpha_border':'false','process/size_limit':'0'}.items(): s=re.sub(re.escape(k)+r'=.*',f'{k}={v}',s)
        if s!=o: open(f,'w').write(s); print('set',os.path.basename(f))
PL={}
def place(f): PL[f.__name__]=f; return f
exec(open(os.path.join(HERE,'loadplaces.py')).read())
if __name__=='__main__':
    A=sys.argv[1:]; prev=None
    if '--set' in A: settings(); sys.exit()
    if 'girl' in A: girl(); sys.exit()
    if '--prev' in A: i=A.index('--prev'); prev=A[i+1]; del A[i:i+2]
    for n in A or PL: done(PL[n](),prev); _c.clear()   # one place at a time: the pictures are large
