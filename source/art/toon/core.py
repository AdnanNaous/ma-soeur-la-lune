"""A small toon renderer. Skeleton motion in, inked drawings out.
Shapes are built anew in every frame from the joints (numpy), rasterised with a depth buffer (numba),
then shaded in hard steps and inked like a printed page (OpenCV). No body model, no lights: only shapes, tones and lines.
Motion: Quaternius Universal Animation Library 1 and 2 (CC0), written to skel.npz by skel.py."""
import numpy as np, math, cv2, os
from numba import njit
HERE=os.path.dirname(os.path.abspath(__file__))
Z=np.load(os.environ.get('SKEL',os.path.join(HERE,'skel.npz')) if os.path.exists(os.path.join(HERE,'skel.npz')) else '/home/claude/work/skel.npz')
BONES=[str(b) for b in Z['bones']]; BI={b:i for i,b in enumerate(BONES)}; REST=Z['rest'].astype(np.float64); IREST=np.linalg.inv(REST)
A3=lambda *a: np.array(a,float)
def lerp(a,b,t): return a+(b-a)*t
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def rot(ax,deg):
    a=math.radians(deg); c,s=math.cos(a),math.sin(a); M=np.eye(4)
    if ax=='X': M[1:3,1:3]=[[c,-s],[s,c]]
    elif ax=='Y': M[0,0]=c;M[0,2]=s;M[2,0]=-s;M[2,2]=c
    else: M[0:2,0:2]=[[c,-s],[s,c]]
    return M
def unit(v): return v/max(np.linalg.norm(v),1e-9)
def ap(M,p): return np.asarray(p)@M[:3,:3].T+M[:3,3]
UP=['spine_01','spine_02','spine_03','neck_01','Head']+[b for b in BONES if any(k in b for k in('clavicle','arm','hand','middle','thumb','index','pinky'))]
LEGS=[b for b in BONES if any(k in b for k in('thigh','calf','foot','ball'))]
ARM=lambda s:[b for b in BONES if b.endswith('_'+s) and any(k in b for k in('arm','hand','middle','thumb','index','pinky'))]
HC=A3(0,-.022,1.690)      # middle of the skull at rest
# ------------------------------------------------------------------ motion
class Motion:
    """every joint in every drawn frame of one movement, already bent to the proportions and the acting of this figure"""
    def __init__(s,act,fs,loop,leg=.86,head=1.45,hyaw=18,pitch=0,lean=0,lan=None,sh=.88,mods=None,arms=1.0,neck=0,floor=None):
        X=Z['A_'+act].astype(np.float64); n=len(fs); s.n=n; s.loop=loop; M=np.zeros((n,len(BONES),4,4))
        for i,f in enumerate(fs):
            f=min(max(f,0),len(X)-1); k=int(f); u=f-k; M[i]=X[k]*(1-u)+X[min(k+1,len(X)-1)]*u
        H=HC
        for i in range(n):
            m=M[i]; pz=m[BI['pelvis'],2,3]; d=np.array([0,0,-pz*(1-leg)])
            for b in LEGS: m[BI[b],2,3]*=leg
            for b in ['pelvis']+UP: m[BI[b],:3,3]+=d
            # narrow shoulders
            c=m[BI['spine_03']]; ax=c[:3,0]; o=c[:3,3]
            for sd in 'lr':
                q=m[BI['upperarm_'+sd],:3,3]-o; off=-ax*(q@ax)*(1-sh)
                for b in ARM(sd): m[BI[b],:3,3]+=off
            L=lean(i/n) if callable(lean) else lean
            if L:   # the whole upper body bends forward at the hips
                p=m[BI['pelvis'],:3,3].copy(); R=rot('X',L); T=np.eye(4); T[:3,3]=p; T2=np.eye(4); T2[:3,3]=-p; Q=T@R@T2
                for b in UP: m[BI[b]]=Q@m[BI[b]]
                hb=m[BI['Head'],:3,3].copy(); T[:3,3]=hb; T2[:3,3]=-hb; m[BI['Head']]=T@rot('X',-L*.72)@T2@m[BI['Head']]
            if neck: m[BI['Head'],:3,3]+=unit(m[BI['Head'],:3,3]-m[BI['neck_01'],:3,3])*neck
            if lan: lan(m,i/n)
            if mods: mods(m,i/n)
            if floor is not None: m[:,2,3]+=floor-m[:,2,3].min()
            P=pitch(i/n) if callable(pitch) else pitch; Yw=hyaw(i/n) if callable(hyaw) else hyaw
            hm=m[BI['Head']]; m[BI['Head']]=hm@rot('X',P)@rot('Y',Yw)@np.diag([head,head,head,1.])
        s.M=M; s.D=M@IREST[None]
    def at(s,b,i,D=True):
        X=(s.D if D else s.M)[:,BI[b]]
        if s.loop: i=i%s.n; k=int(i); return X[k]*(1-(i-k))+X[(k+1)%s.n]*(i-k)
        i=max(0,min(s.n-1,i)); k=int(i); return X[k]*(1-(i-k))+X[min(k+1,s.n-1)]*(i-k)
    def pos(s,b,i): return s.at(b,i,False)[:3,3]
def ik(m,sd,target,pole,w=1.0,hand=None):
    """puts a hand somewhere; the elbow follows"""
    S,E,H=[m[BI[b+'_'+sd],:3,3].copy() for b in('upperarm','lowerarm','hand')]; l1=np.linalg.norm(E-S); l2=np.linalg.norm(H-E); T=H*(1-w)+np.asarray(target)*w
    d=T-S; D=min(max(np.linalg.norm(d),.12),(l1+l2)*.985); d=unit(d); a=math.acos(np.clip((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1)); p=np.asarray(pole,float); p=p*w+unit(E-S)*(1-w)*1.0; p=p-d*(p@d); p=unit(p); E2=S+d*math.cos(a)*l1+p*math.sin(a)*l1; H2=S+d*D
    m[BI['lowerarm_'+sd],:3,3]=E2; dv=H2-H; q=unit(H2-E2); old=unit(H-E); v=np.cross(old,q); c=old@q; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); R=np.eye(3)+K+K@K/(1+c+1e-6)
    for b in ARM(sd):
        if any(k in b for k in('hand','middle','thumb','index','pinky')): m[BI[b],:3,3]=H2+R@(m[BI[b],:3,3]-H); m[BI[b],:3,:3]=R@m[BI[b],:3,:3]
def upright(M,pv):
    f=M[:3,:3]@A3(0,-1,0); f[2]=0; n=np.linalg.norm(f); f=f/n if n>.2 else A3(0,-1,0); R=np.stack([np.cross(-f,A3(0,0,1)),-f,A3(0,0,1)],1); X=np.eye(4); X[:3,:3]=R; X[:3,3]=ap(M,pv)-R@np.asarray(pv); return X
# ------------------------------------------------------------------ shapes. A shape is (vertices, faces, uv)
def grid_faces(nu,nv,wrap,off=0):
    i=np.arange(nu if wrap else nu-1); j=np.arange(nv-1); J,I=np.meshgrid(j,i,indexing='ij'); a=J*nu+I; b=J*nu+(I+1)%nu; c=(J+1)*nu+(I+1)%nu; d=(J+1)*nu+I
    return np.concatenate([np.stack([a,b,c],-1).reshape(-1,3),np.stack([a,c,d],-1).reshape(-1,3)])+off
def sheet(P,wrap=False):
    """P[nv,nu,3]"""
    nv,nu=P.shape[:2]
    if wrap: P=np.concatenate([P,P[:,:1]],1); nu+=1
    U,V=np.meshgrid(np.linspace(0,1,nu),np.linspace(0,1,nv)); return P.reshape(-1,3),grid_faces(nu,nv,False),np.stack([U,V],-1).reshape(-1,2)
def spline(P,n):
    P=np.asarray(P,float); m=len(P); t=np.linspace(0,m-1.0001,n); i=t.astype(int); u=(t-i)[:,None]; a=P[np.maximum(i-1,0)]; b=P[i]; c=P[i+1]; d=P[np.minimum(i+2,m-1)]
    return .5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)
def tube(P,R,seg=16,n=None,ell=1.0,side=None,cap=True):
    """a limb: a bent, tapered tube. ell: flatness along the second axis"""
    P=np.asarray(P,float); R=np.asarray(R,float)
    if n: t=np.linspace(0,len(P)-1,n); R=np.interp(t,np.arange(len(R)),R); P=spline(P,n)
    T=np.gradient(P,axis=0); T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9); s=np.tile(np.asarray(side if side is not None else (1.,.02,.03)),(len(P),1)); s=s-T*(s*T).sum(1,keepdims=True); s/=np.maximum(np.linalg.norm(s,axis=1,keepdims=True),1e-9); q=np.cross(T,s)
    if cap:   # round ends
        P=np.concatenate([P[:1]-T[:1]*R[0]*.6,P,P[-1:]+T[-1:]*R[-1]*.6]); R=np.concatenate([[R[0]*.05],R,[R[-1]*.05]]); s=np.concatenate([s[:1],s,s[-1:]]); q=np.concatenate([q[:1],q,q[-1:]])
    a=np.linspace(0,2*np.pi,seg,endpoint=False); X=P[:,None]+R[:,None,None]*(np.cos(a)[None,:,None]*s[:,None]+ell*np.sin(a)[None,:,None]*q[:,None]); return sheet(X,True)
def ball(c,r,M=None,nu=28,nv=18,f=None):
    th=np.linspace(0,np.pi,nv); ph=np.linspace(0,2*np.pi,nu,endpoint=False); X=np.zeros((nv,nu,3)); X[...,0]=np.sin(th)[:,None]*np.sin(ph); X[...,1]=-np.sin(th)[:,None]*np.cos(ph); X[...,2]=np.cos(th)[:,None]
    if f is not None: X=f(X)
    X=X*np.asarray(r)+np.asarray(c)
    if M is not None: X=ap(M,X)
    return sheet(X,True)
def join(L):
    V=[];F=[];U=[];n=0
    for v,f,u in L: V.append(v); F.append(f+n); U.append(u); n+=len(v)
    return np.concatenate(V),np.concatenate(F),np.concatenate(U)
def lock(P,w,flat=.45,seg=8,tip=1.0,center=None):
    """a clump of hair, a claw, a feather, a horn: thick in the first third, ending in a point"""
    n=len(P); t=np.linspace(0,1,n); r=w*np.minimum(1,.42+t*2.6)*(1-t**2.1)**.9+.0004; T=np.gradient(P,axis=0); T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9)
    N=(P-center) if center is not None else np.tile(A3(.3,-1,.2),(n,1)); N=N-T*(N*T).sum(1,keepdims=True); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); B=np.cross(T,N); a=np.linspace(0,2*np.pi,seg,endpoint=False)
    X=P[:,None]+r[:,None,None]*(np.cos(a)[None,:,None]*B[:,None]+flat*np.sin(a)[None,:,None]*N[:,None]); return sheet(X,True)
# ------------------------------------------------------------------ things that move late: hair, ribbons, cloth
def follow(mo,i,P,bone,pivot,lag=2.0,hang=.8,drag=0.0,wave=0,ph=0.,amp=.012,back=A3(0,1,0),body=None,skull=None,lift=0.):
    n=len(P); t=np.linspace(0,1,n); out=np.zeros((n,3)); tt=np.clip((t-.14)/.86,0,1)
    for j in range(n):
        ii=i-lag*tt[j]**1.2; M=mo.at(bone,ii); h=hang*float(sst(.12,.75,t[j])); p=ap(M,P[j])*(1-h)+ap(upright(M,pivot),P[j])*h
        if lift: p=p+A3(math.sin(ph*2.3)*.30,math.cos(ph*2.3)*.30,1.0)*lift*tt[j]**1.25+A3(math.sin(ph+t[j]*5),0,0)*.03*tt[j]
        out[j]=p+back*drag*tt[j]**1.5+A3(0,0,abs(drag)*.34)*tt[j]**2+A3(math.sin(ph*1.7),math.cos(ph),.35*math.sin(ph+1))*amp*tt[j]*math.sin(2*math.pi*(wave*i/mo.n)-t[j]*4.2+ph)
    if skull is not None:
        M=mo.at('Head',i); I=np.linalg.inv(M); q=out@I[:3,:3].T+I[:3,3]-HC; m=np.sqrt(((q/skull)**2).sum(1)); lim=1.03+.10*t; k=np.where((m<lim)&(q[:,2]>-.115),lim/np.maximum(m,.2),1.0)[:,None]; out=ap(M,q*k+HC)
    if body is not None:
        c0,c1,R=body; ax=c1-c0; L=ax@ax
        for j in range(n):
            u=max(-.1,min(1.05,((out[j]-c0)@ax)/L)); c=c0+ax*u; d=out[j]-c; m=np.linalg.norm(d); rr=float(np.interp(u,[-.1,0,.35,.62,.86,1,1.05],[1.17,1.1,1.2,1.5,1.4,.9,.6]))*R
            if m<rr and t[j]>.1: d=d+back*rr*1.5*(1-m/rr+.15); out[j]=c+d/max(np.linalg.norm(d),1e-6)*rr
    out[:,2]=np.maximum(out[:,2],.012); return out
def drape(M0,Mlag,pv,L,r0,flare,sup,nu=72,nv=20,folds=7,famp=.05,drag=0.,seed=0,wave=0.,ell=.84,Lr=.575,gap=0.,open_=0.,low=.012,hem=None,maxw=1.18,wild=.012,back=None,shy=1.0,bias=0.):
    """cloth hanging from a ring at pv: pushed out by whatever is under it, swinging late. sup: (points, radii)"""
    R=M0[:3,:3]; P0=ap(M0,pv); dn=-R[:,2]; X=unit(R[:,0]); Fw=-unit(R[:,1]); up=max(0.,-dn[2]); dn=dn*(1-.55*up)+A3(0,0,-1)*.55*up; dn=unit(dn); Fw=unit(Fw-dn*(Fw@dn)); X=unit(np.cross(Fw,-dn))*np.sign(np.cross(Fw,-dn)@X)
    ang=np.linspace(gap,2*np.pi-gap,nu) if gap else np.arange(nu)*2*np.pi/nu; dx,dy=np.sin(ang),np.cos(ang); out=np.zeros((nv,nu,3)); rs=np.random.RandomState(seed); p1,p2,p3=rs.rand(3)*6.28
    S,SR=sup; rel=S-P0; dl=rel@dn; ox=rel@X; oy=rel@Fw; bk=R@A3(0,1,0) if back is None else back; bk=bk.copy(); bk[2]=0; bk=unit(bk)
    hm=np.ones(nu) if hem is None else hem(ang)
    for j in range(nv):
        t=j/(nv-1); d=L*t; T=d/Lr; e=lerp(ell,min(1,ell+.10),t); bs=(r0+flare*(T**.80)*Lr)*np.sqrt(dx**2+(dy*e)**2)
        s=np.outer(ox,dx)+np.outer(oy,dy)+(SR+.018)[:,None]; near=np.clip(1-np.maximum(0,np.abs(dl-d)-SR*.95)/.045,0,1); under=np.clip((d-dl)/.02,0,1)*np.maximum(0,1-.55*np.clip(d-dl,0,1)/L); w=np.maximum(near,under)[:,None]
        su=(np.maximum(s,0)*w).max(0) if len(S) else np.zeros(nu); kk=.030; q=np.clip((su-bs)/kk,-8,8); r=np.where(su-bs>8*kk,su,bs+kk*np.log1p(np.exp(q))); lim=bs*maxw+.075+.36*np.maximum(0,dy)**.7; r=np.where(r>lim*.8,lim*(1-.2*np.exp(-(r-lim*.8)/(lim*.2))),r)
        if not gap: r=(r+np.roll(r,1)+np.roll(r,-1)+np.roll(r,2)+np.roll(r,-2))/5
        sl=np.clip(bs/np.maximum(r,1e-4),.25,1); f=np.sin(ang*folds+p1+T*.7)*.68+np.sin(ang*round(folds*1.62)+p2-T*1.1)*.32; f=np.sign(f)*np.abs(f)**.7; r=r+famp*(T**.75)*f*sl*(bs/.25)+wild*T*np.sin(ang*2-2*np.pi*wave+T*3.2+p3)
        if open_: r=r*(1+open_*t*np.exp(-((np.minimum(ang,2*np.pi-ang)-gap)/.35)**2))
        sh=(ap(Mlag(t*L/Lr),pv)-P0)*min(1,T*1.15)*.75*shy
        D=np.minimum(d*hm,1e9); c=P0[None]+np.outer(D,dn)+sh+(bk*drag*T**1.7)[None]*hm[:,None]**1.5
        out[j]=c+np.outer(r*dx,X)+np.outer(r*dy,Fw)
    lie=1-float(sst(.22,.55,R[2,2]))      # lying down: a blanket, not a tent
    if lie>0:
        top=(S[:,2]+SR).max()+.05 if len(S) and S[:,2].max()>-5 else P0[2]+.12
        z=out[...,2]; zz=np.where(z>top,top+.03*np.tanh((z-top)/.12),z); out[...,2]=z*(1-lie)+zz*lie
    out[...,2]=np.maximum(out[...,2],low); return out
# ------------------------------------------------------------------ rasteriser
@njit(cache=True,fastmath=True)
def _ras(P,F,N,U,pid,zb,ib,nb,ub):
    H,W=zb.shape
    for k in range(F.shape[0]):
        a,b,c=F[k,0],F[k,1],F[k,2]; x0,y0=P[a,0],P[a,1]; x1,y1=P[b,0],P[b,1]; x2,y2=P[c,0],P[c,1]; ar=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(ar)<1e-9: continue
        xa=max(0,int(math.floor(min(x0,x1,x2)))); xb=min(W-1,int(math.ceil(max(x0,x1,x2)))); ya=max(0,int(math.floor(min(y0,y1,y2)))); yb=min(H-1,int(math.ceil(max(y0,y1,y2)))); ia=1.0/ar
        for y in range(ya,yb+1):
            py=y+.5
            for x in range(xa,xb+1):
                px=x+.5; w0=((x1-px)*(y2-py)-(x2-px)*(y1-py))*ia; w1=((x2-px)*(y0-py)-(x0-px)*(y2-py))*ia; w2=1.0-w0-w1
                if w0<-1e-5 or w1<-1e-5 or w2<-1e-5: continue
                z=w0*P[a,2]+w1*P[b,2]+w2*P[c,2]
                if z<zb[y,x]:
                    zb[y,x]=z; ib[y,x]=pid[k]; nx=w0*N[a,0]+w1*N[b,0]+w2*N[c,0]; ny=w0*N[a,1]+w1*N[b,1]+w2*N[c,1]; nz=w0*N[a,2]+w1*N[b,2]+w2*N[c,2]
                    if nz<0: nx=-nx; ny=-ny; nz=-nz
                    l=math.sqrt(nx*nx+ny*ny+nz*nz)+1e-9; nb[y,x,0]=nx/l; nb[y,x,1]=ny/l; nb[y,x,2]=nz/l; ub[y,x,0]=w0*U[a,0]+w1*U[b,0]+w2*U[c,0]; ub[y,x,1]=w0*U[a,1]+w1*U[b,1]+w2*U[c,1]
def vnormals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
    for k in range(3): N[:,0]+=np.bincount(F[:,k],n[:,0],len(V)); N[:,1]+=np.bincount(F[:,k],n[:,1],len(V)); N[:,2]+=np.bincount(F[:,k],n[:,2],len(V))
    # a wrapped sheet has its seam twice: give both copies the same normal
    key=np.round(V*2e4).astype(np.int64); key=key[:,0]*73856093^key[:,1]*19349663^key[:,2]*83492791; _,inv=np.unique(key,return_inverse=True); inv=inv.reshape(-1); S=np.stack([np.bincount(inv,N[:,k]) for k in range(3)],1); N=S[inv]
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
class View:
    def __init__(s,ppm=240,w=2.84,h=2.40,ground=.18,yaw=60,elev=5,ss=3):
        s.ppm,s.w,s.h,s.ss=ppm,w,h,ss; s.W,s.H=int(w*ppm),int(h*ppm); s.ox=w*ppm/2; s.oy=(h-ground)*ppm; e=math.radians(elev); y=math.radians(yaw); Rz=np.array([[math.cos(y),-math.sin(y),0],[math.sin(y),math.cos(y),0],[0,0,1]])
        s.B=np.stack([A3(1,0,0),A3(0,math.sin(e),math.cos(e)),A3(0,-math.cos(e),math.sin(e))])@Rz     # right, up, toward us
    def px(s,p): q=np.asarray(p)@s.B.T; return np.stack([q[...,0]*s.ppm,-q[...,1]*s.ppm],-1)
def raster(view,parts):
    ss=view.ss; V=[];F=[];U=[];I=[];D=[];n=0
    for k,p in enumerate(parts):
        v,f,u=p['g']; V.append(v); F.append(f+n); U.append(u); I.append(np.full(len(f),k+1,np.int16)); D.append(np.full(len(v),p.get('back',0.),float)); n+=len(v)
    N=np.concatenate([vnormals(v,p['g'][1]) for v,p in zip(V,parts)])@view.B.T; V=np.concatenate(V); F=np.concatenate(F); U=np.concatenate(U); I=np.concatenate(I); q=V@view.B.T
    P=np.stack([(q[:,0]*view.ppm+view.ox)*ss,(view.oy-q[:,1]*view.ppm)*ss,-q[:,2]+np.concatenate(D)],1); m=10*ss
    x0=int(max(0,P[:,0].min()-m))//ss*ss; x1=int(min(view.W*ss,P[:,0].max()+m)); y0=int(max(0,P[:,1].min()-m))//ss*ss; y1=int(min(view.H*ss,P[:,1].max()+m)); w=(x1-x0+ss-1)//ss*ss; h=(y1-y0+ss-1)//ss*ss; P[:,0]-=x0; P[:,1]-=y0
    zb=np.full((h,w),1e9,np.float32); ib=np.zeros((h,w),np.int16); nb=np.zeros((h,w,3),np.float32); ub=np.zeros((h,w,2),np.float32); _ras(P.astype(np.float32),F.astype(np.int64),N.astype(np.float32),U.astype(np.float32),I,zb,ib,nb,ub); return dict(z=zb,id=ib,n=nb,uv=ub,x0=x0//ss,y0=y0//ss)
# ------------------------------------------------------------------ the page: tones, then ink
def _grain(n=2600):
    R=np.random.RandomState(3); a=cv2.GaussianBlur(R.randn(n,n).astype(np.float32),(0,0),sigmaX=2.0,sigmaY=26); b=cv2.GaussianBlur(R.randn(n,n).astype(np.float32),(0,0),40); return (a/a.std()*.035+b/b.std()*.040).clip(-.14,.14)
GRAIN=_grain()
INK=A3(9,10,18)
def rgb(h): return A3(*[int(h[i:i+2],16) for i in(0,2,4)])
KEY=unit(A3(-.30,.74,.60))         # from above and a little behind her: the front and the underside fall into shade
def page(view,B,parts,seed=0,line=1.0):
    """returns colour RGBA and normal (RG normal, B 255, 0 where it shines by itself)"""
    ss=view.ss; id_=B['id']; n=B['n']; uv=B['uv']; z=B['z']; h,w=id_.shape; col=np.zeros((h,w,3),np.float32); glow=np.zeros((h,w),np.float32); lk=np.ones(len(parts)+1,np.float32); cr=np.ones(len(parts)+1,np.float32); extra=np.zeros((h,w),np.float32); grp=np.zeros(len(parts)+1,np.int16)
    yy,xx=np.mgrid[0:h,0:w]
    for k,p in enumerate(parts):
        m=id_==k+1; grp[k+1]=p.get('grp',k+1); lk[k+1]=p.get('line',1.0); cr[k+1]=p.get('crease',1.0)
        if not m.any(): continue
        N=n[m]; u,v=uv[m,0],uv[m,1]; c=np.tile(np.asarray(p['c'],np.float32),(len(u),1))
        if 'c2' in p: g=np.clip((v-p.get('g0',0))/max(1e-6,p.get('g1',1)-p.get('g0',0)),0,1)[:,None]; c=c*(1-g)+np.asarray(p['c2'],np.float32)*g
        for a,b,q in p.get('trim',()): e=(v>a)&(v<b); c[e]=q
        if 'fn' in p: c,gl,ex=p['fn'](u,v,N,c,xx[m]/ss+B['x0'],yy[m]/ss+B['y0']); 
        else: gl=ex=None
        d=N@KEY; t0=p.get('t0',.18); t1=p.get('t1',-.30); s0=np.asarray(p.get('s0',(.50,.53,.68))); s1=np.asarray(p.get('s1',(.27,.29,.44)))
        c=np.where((d>t0)[:,None],c,np.where((d>t1)[:,None],c*s0,c*s1))
        if p.get('spec'): a,b,k2=p['spec']; hh=N@unit(A3(-.25,.62,.9)); e=hh>a; c[e]=c[e]*(1-k2)+np.asarray(b)*k2
        if gl is not None: c[gl>.5]=p['fn_glow']; glow[m]=gl
        if ex is not None: extra[m]=ex
        col[m]=c
    mask=(id_>0).astype(np.uint8); G=grp[id_]
    def shifted(A,dx,dy): return np.roll(np.roll(A,dy,0),dx,1)
    LK0=np.where(mask>0,lk[id_],0); sil2=np.zeros((h,w),np.uint8); sil=np.zeros((h,w),np.uint8); inn=np.zeros((h,w),np.uint8); cre=np.zeros((h,w),np.uint8)
    for dx,dy in((1,0),(0,1)):
        g2=shifted(G,dx,dy); z2=shifted(z,dx,dy); n2=shifted(n,dx,dy); m2=shifted(mask,dx,dy); both=(mask&m2)>0; sil|=((mask!=m2)&((LK0>.25)|(shifted(LK0,dx,dy)>.25))).astype(np.uint8); sil2|=(mask!=m2).astype(np.uint8)
        inn|=(both&((G!=g2)|(np.abs(z-z2)>.026))).astype(np.uint8); cre|=(both&(G==g2)&((n*n2).sum(2)<.80)).astype(np.uint8)
    for A in (sil,sil2,inn,cre): A[0]=0; A[:,0]=0
    E=lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1)); f=ss*line
    # the pen presses harder underneath and lets go at the top
    lo=cv2.GaussianBlur(np.where(mask>0,n[...,1],0).astype(np.float32),(0,0),6*ss); wb=cv2.GaussianBlur(mask.astype(np.float32),(0,0),6*ss); lo=lo/np.maximum(wb,.05)
    thin=cv2.dilate(sil,E(max(1,round(.85*f)))); thick=cv2.dilate(sil,E(max(1,round(1.65*f)))); fine=(cv2.erode(np.where(mask>0,LK0,9).astype(np.float32),E(max(1,round(1.2*f))))<.75); out=np.maximum(np.where(fine,0,np.where(lo<.10,thick,thin)),cv2.dilate(sil2,E(1)))
    LK=lk[id_]; I1=cv2.dilate(((inn>0)&(LK>.55)).astype(np.uint8),E(max(1,round(.62*f)))); I2=cv2.dilate((inn>0).astype(np.uint8),E(max(1,round(.34*f)))); C=cv2.dilate(((cre>0)&(cr[id_]>.5)).astype(np.uint8),E(max(1,round(.30*f))))
    ink=np.maximum(np.maximum(out,I1),np.maximum(I2,C)).astype(np.float32); ink=np.maximum(ink,extra*(mask>0)); ink=np.where(glow>.5,0,ink)
    # a little of the brush stays visible
    gr=GRAIN[(B['y0']*ss+np.arange(h))%GRAIN.shape[0]][:,(B['x0']*ss+np.arange(w))%GRAIN.shape[1]]; col=col*(1+gr[...,None]*(glow<.5)[...,None])
    al=np.maximum(mask,out).astype(np.float32); col=np.where(mask[...,None]>0,col,INK); col=col*(1-ink[...,None])+INK*ink[...,None]
    N8=np.where(mask[...,None]>0,n,0.0)
    # normals reach out under the outline
    if True: b=cv2.blur(N8.astype(np.float32),(2*ss*2+1,)*2); bw=cv2.blur(mask.astype(np.float32),(2*ss*2+1,)*2)[...,None]; N8=np.where(mask[...,None]>0,N8,b/np.maximum(bw,.05))
    W,H=w//ss,h//ss; sm=lambda A: cv2.resize(A.astype(np.float32),(W,H),interpolation=cv2.INTER_AREA); a=sm(al); c=sm(col*al[...,None])/np.maximum(a,1e-3)[...,None]; nn=sm(N8*al[...,None])/np.maximum(a,1e-3)[...,None]; nn/=np.maximum(np.linalg.norm(nn,axis=2,keepdims=True),1e-6); g=sm(glow)
    return np.dstack([c,a*255]).clip(0,255).astype(np.uint8),np.dstack([nn[...,0]*127.5+127.5,nn[...,1]*127.5+127.5,255*(1-np.clip(g*1.6,0,1))]).clip(0,255).astype(np.uint8)
