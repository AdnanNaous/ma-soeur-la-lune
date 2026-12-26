"""The air of the films: fog with depth, moonlight that is cut into shafts by trees and people, sky, moon, glow, snow, dust, bubbles.
Everything here is calculated from the depth of the Blender picture (numba), so it has no noise and never flickers, and every wisp lies in front of or behind the real things."""
import numpy as np, math, cv2, os
from numba import njit, prange
HERE=os.path.dirname(os.path.abspath(__file__)); V=lambda *a: np.array(a,float)
unit=lambda v: np.asarray(v,float)/max(np.linalg.norm(v),1e-9)
def _tile3(n=64,seed=1,oct=((4,1.),(8,.55),(16,.30),(32,.16))):
    """smooth noise that repeats without a seam, 0..1"""
    R=np.random.RandomState(seed); out=np.zeros((n,n,n),np.float32)
    k=np.fft.fftfreq(n)*n; K=np.sqrt(k[:,None,None]**2+k[None,:,None]**2+k[None,None,:]**2)
    F=np.fft.fftn(R.randn(n,n,n))
    for f,a in oct: q=np.fft.ifftn(F*np.exp(-((K-f*.5)/(f*.25))**2)).real; out+=(a*q/q.std()).astype(np.float32)
    out=(out-out.mean())/out.std(); return (1/(1+np.exp(-out*1.5))).astype(np.float32)
N3=_tile3()
@njit(fastmath=True,inline='always')
def n3(N,x,y,z):
    n=N.shape[0]; x=x*n; y=y*n; z=z*n; fx=math.floor(x); fy=math.floor(y); fz=math.floor(z); u=x-fx; v=y-fy; w=z-fz; i=int(fx)%n; j=int(fy)%n; k=int(fz)%n; i1=(i+1)%n; j1=(j+1)%n; k1=(k+1)%n
    a=(N[i,j,k]*(1-u)+N[i1,j,k]*u)*(1-v)+(N[i,j1,k]*(1-u)+N[i1,j1,k]*u)*v; b=(N[i,j,k1]*(1-u)+N[i1,j,k1]*u)*(1-v)+(N[i,j1,k1]*(1-u)+N[i1,j1,k1]*u)*v; return a*(1-w)+b*w
@njit(parallel=True,fastmath=True,cache=True)
def _march(C,B,tx,ty,W,H,Z,N,fog,wind,amb,L,SM,SB,out,tr):
    """camera grid of fog: light gathered and light left at every depth. fog rows: density, floor, height, patchiness, size, reach-in"""
    nd=len(Z); nl=L.shape[0]; nf=fog.shape[0]
    for y in prange(H):
        for x in range(W):
            sx=(2*(x+.5)/W-1)*tx; sy=(1-2*(y+.5)/H)*ty; dx=B[0,0]*sx+B[1,0]*sy+B[2,0]; dy=B[0,1]*sx+B[1,1]*sy+B[2,1]; dz=B[0,2]*sx+B[1,2]*sy+B[2,2]; l=math.sqrt(dx*dx+dy*dy+dz*dz); dx/=l; dy/=l; dz/=l
            T=1.0; r=g=b=0.0; pz=0.0
            for k in range(nd):
                z=.5*(Z[k]+pz); ds=Z[k]-pz; pz=Z[k]; px=C[0]+dx*z; py=C[1]+dy*z; q=C[2]+dz*z; s=0.0
                for f in range(nf):
                    e=q-fog[f,1]; e=1.0 if e<0 else math.exp(-e/fog[f,2]); d=fog[f,0]*e
                    if d<1e-6: continue
                    if fog[f,5]>0: d*=min(1.0,z/fog[f,5])
                    sc=1.0/fog[f,4]; w=f*.37; nn=n3(N,px*sc+wind[0]*sc+w,py*sc+wind[1]*sc,q*sc*1.7+wind[2]*sc); 
                    if ds<fog[f,4]: nn=nn*.72+.28*n3(N,px*sc*2.7+wind[0]*sc*3.6,py*sc*2.7,q*sc*4.1+wind[2]*sc*4+w)
                    a=fog[f,3]; d*=max(0.0,1-a+a*2*nn); s+=d
                t=math.exp(-s*ds); ir=amb[0]; ig=amb[1]; ib=amb[2]
                for m in range(nl):
                    ty_=L[m,0]
                    if ty_==1:      # the moon
                        c=dx*L[m,1]+dy*L[m,2]+dz*L[m,3]; gg=L[m,8]; ph=((1-gg)*(1-gg)/max(1e-4,(1+gg*gg-2*gg*c)))**1.5*L[m,7]+(1-L[m,7]); vis=1.0
                    else:
                        ex=L[m,1]-px; ey=L[m,2]-py; ez=L[m,3]-q; d2=ex*ex+ey*ey+ez*ez; ph=1.0/(d2+L[m,7]); vis=1.0
                        if L[m,8]>0:   # a lamp with a direction
                            dd=math.sqrt(d2)+1e-6; c=-(ex*L[m,9]+ey*L[m,10]+ez*L[m,11])/dd; c=(c-L[m,8])/(L[m,12]-L[m,8]); c=0.0 if c<0 else (1.0 if c>1 else c); ph*=c*c*(3-2*c)
                    si=int(L[m,13])
                    if si>=0 and ph>1e-5:
                        M=SB[si]; u=px*M[0,0]+py*M[0,1]+q*M[0,2]+M[0,3]; v=px*M[1,0]+py*M[1,1]+q*M[1,2]+M[1,3]; w_=px*M[2,0]+py*M[2,1]+q*M[2,2]+M[2,3]
                        n=SM.shape[1]; uu=u*n-.5; vv=v*n-.5
                        if uu>=0 and vv>=0 and uu<n-1.001 and vv<n-1.001:
                            i=int(uu); j=int(vv); fu=uu-i; fv=vv-j; h=0.0
                            for (jj,ii,ww) in ((j,i,(1-fu)*(1-fv)),(j,i+1,fu*(1-fv)),(j+1,i,(1-fu)*fv),(j+1,i+1,fu*fv)): 
                                o=(SM[si,jj,ii]-w_)*M[3,0]+1.0; h+=ww*(0.0 if o<0 else (1.0 if o>1 else o))
                            vis=h*(1-M[3,2])+M[3,2]
                        else: vis=M[3,1]
                    e=ph*vis; ir+=L[m,4]*e; ig+=L[m,5]*e; ib+=L[m,6]*e
                a=T*(1-t); r+=a*ir; g+=a*ig; b+=a*ib; T*=t; out[k,y,x,0]=r; out[k,y,x,1]=g; out[k,y,x,2]=b; tr[k,y,x]=T
@njit(parallel=True,fastmath=True,cache=True)
def _look(out,tr,D,Z0,lz,S,T):
    nd,h,w=tr.shape; H,W=D.shape
    for y in prange(H):
        fy=(y+.5)*h/H-.5; j=int(math.floor(fy)); v=fy-j; j0=min(max(j,0),h-1); j1=min(max(j+1,0),h-1)
        for x in range(W):
            fx=(x+.5)*w/W-.5; i=int(math.floor(fx)); u=fx-i; i0=min(max(i,0),w-1); i1=min(max(i+1,0),w-1); d=D[y,x]
            if d<=Z0: k0=-1; k1=0; q=d/Z0
            else: f=math.log(d/Z0)/lz; k0=int(f); q=f-k0; k1=k0+1
            if k1>nd-1: k1=nd-1; k0=nd-1
            a00=(1-u)*(1-v); a10=u*(1-v); a01=(1-u)*v; a11=u*v
            for c in range(4):
                va=0.0; vb=0.0
                if c<3:
                    if k0>=0: va=out[k0,j0,i0,c]*a00+out[k0,j0,i1,c]*a10+out[k0,j1,i0,c]*a01+out[k0,j1,i1,c]*a11
                    vb=out[k1,j0,i0,c]*a00+out[k1,j0,i1,c]*a10+out[k1,j1,i0,c]*a01+out[k1,j1,i1,c]*a11; S[y,x,c]=va*(1-q)+vb*q
                else:
                    va=1.0
                    if k0>=0: va=tr[k0,j0,i0]*a00+tr[k0,j0,i1]*a10+tr[k0,j1,i0]*a01+tr[k0,j1,i1]*a11
                    vb=tr[k1,j0,i0]*a00+tr[k1,j0,i1]*a10+tr[k1,j1,i0]*a01+tr[k1,j1,i1]*a11; T[y,x]=va*(1-q)+vb*q
class Cam:
    """what the lens sees: position, axes (right, up, forward), half angles"""
    def __init__(s,pos,at,lens=50,W=1280,H=720,roll=0.):
        s.C=np.asarray(pos,float); f=unit(np.asarray(at,float)-s.C); r=unit(np.cross(f,V(0,0,1))); u=np.cross(r,f)
        if roll: a=math.radians(roll); r,u=r*math.cos(a)+u*math.sin(a),u*math.cos(a)-r*math.sin(a)
        s.B=np.stack([r,u,f]); s.lens=lens; s.tx=18./lens; s.ty=s.tx*H/W; s.W,s.H=W,H
    def px(s,P):
        q=(np.asarray(P,float)-s.C)@s.B.T; z=np.maximum(q[...,2],1e-4); return np.stack([(q[...,0]/z/s.tx*.5+.5)*s.W,(.5-q[...,1]/z/s.ty*.5)*s.H,q[...,2]],-1)
    def rays(s,W=None,H=None):
        W,H=W or s.W,H or s.H; x=(2*(np.arange(W)+.5)/W-1)*s.tx; y=(1-2*(np.arange(H)+.5)/H)*s.ty; X,Y=np.meshgrid(x,y); D=X[...,None]*s.B[0]+Y[...,None]*s.B[1]+s.B[2]; return (D/np.linalg.norm(D,axis=-1,keepdims=True)).astype(np.float32)
def light_moon(d,col,mix=.75,g=.72,sm=-1): r=np.zeros(14); r[0]=1; r[1:4]=unit(d); r[4:7]=col; r[7]=mix; r[8]=g; r[13]=sm; return r
def light_point(p,col,soft=.05,sm=-1): r=np.zeros(14); r[1:4]=p; r[4:7]=col; r[7]=soft; r[13]=sm; return r
def light_spot(p,to,col,a0=20,a1=12,soft=.3,sm=-1): r=np.zeros(14); r[1:4]=p; r[4:7]=col; r[7]=soft; r[8]=math.cos(math.radians(a0)); r[9:12]=unit(np.asarray(to,float)-np.asarray(p,float)); r[12]=math.cos(math.radians(a1)); r[13]=sm; return r
def fog_row(density,floor=0.,height=3.,patch=.6,size=6.,near=0.): return [density,floor,height,patch,size,near]
def fog_grid(cam,fog,lights,amb,wind=(0,0,0),sm=None,far=90.,gw=320,nd=72,z0=.6):
    gh=int(round(gw*cam.H/cam.W)); lz=math.log(far/z0)/(nd-1); Z=z0*np.exp(np.arange(nd)*lz); out=np.zeros((nd,gh,gw,3),np.float32); tr=np.zeros((nd,gh,gw),np.float32)
    SM=np.stack([q[0] for q in sm]).astype(np.float32) if sm else np.zeros((1,2,2),np.float32); SB=np.stack([q[1] for q in sm]) if sm else np.zeros((1,4,4))
    _march(cam.C,cam.B,cam.tx,cam.ty,gw,gh,Z,N3,np.asarray(fog,float),np.asarray(wind,float),np.asarray(amb,float),np.asarray(lights,float).reshape(-1,14),SM,SB,out,tr); return dict(o=out,t=tr,z0=z0,lz=lz,far=far)
def fog_at(G,D):
    S=np.zeros((*D.shape,3),np.float32); T=np.zeros(D.shape,np.float32); _look(G['o'],G['t'],np.minimum(D,G['far']).astype(np.float32),G['z0'],G['lz'],S,T); return S,T
# ------------------------------------------------------------------ sky
MOON=None
def moon_disc(cam,d,rad,col,rot=0.,soft=1.5,limb=.55):
    """the disc itself: colour and cover. rad in degrees"""
    global MOON
    if MOON is None: MOON=cv2.imread(HERE+'/set/moon.jpg',0).astype(np.float32)/255
    d=unit(d); D=cam.rays(); c=D@d.astype(np.float32); up=cam.B[1]-d*(cam.B[1]@d); up=unit(up); rt=np.cross(d,up)*1.0; k=1/math.sin(math.radians(rad)); a=math.radians(rot); u=(D@rt.astype(np.float32))*k; v=(D@up.astype(np.float32))*k; u,v=u*math.cos(a)-v*math.sin(a),u*math.sin(a)+v*math.cos(a); r=np.sqrt(u*u+v*v); n=MOON.shape[0]
    im=cv2.remap(cv2.GaussianBlur(MOON,(0,0),1.2),((u*.985+1)*.5*(n-1)).astype(np.float32),((1-v*.985)*.5*(n-1)).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); pr=cam.W*math.tan(math.radians(rad))/cam.tx/2; al=np.clip((1-r)*pr/soft+.5,0,1)*(c>0); t=.42+.70*im; t*=1-limb*np.clip(r,0,1)**4*.6; return (np.asarray(col,np.float32)*t[...,None]).astype(np.float32),al.astype(np.float32),r
def stars(cam,n=2600,seed=3,k=1.0,t=0.,zmin=.02):
    R=np.random.RandomState(seed); im=np.zeros((cam.H,cam.W),np.float32); a=R.uniform(0,2*np.pi,n*4); z=R.uniform(zmin,1,n*4); q=np.sqrt(1-z*z); P=np.stack([np.cos(a)*q,np.sin(a)*q,z],1); m=R.pareto(2.2,n*4)*.10+.03; ph=R.uniform(0,6.28,n*4); p=cam.px(cam.C+P*1000); e=(p[:,2]>0)&(p[:,0]>1)&(p[:,0]<cam.W-2)&(p[:,1]>1)&(p[:,1]<cam.H-2); s=cam.W/1280
    for (x,y,_),b,f in zip(p[e],np.minimum(m[e],1.6),ph[e]): i,j=int(x),int(y); u,v=x-i,y-j; b=b*(1+.35*math.sin(t*2.1+f))*k*s*s; im[j,i]+=b*(1-u)*(1-v); im[j,i+1]+=b*u*(1-v); im[j+1,i]+=b*(1-u)*v; im[j+1,i+1]+=b*u*v
    return cv2.GaussianBlur(im,(0,0),.75*s)*3.0+cv2.GaussianBlur(im,(0,0),2.2*s)*2.5
def sky(cam,top,low,moon=None,mcol=(1,1,1),mrad=4.,glow=.5,cloud=.5,ccol=(.2,.25,.4),t=0.,star=1.0,seed=0.,moonk=1.6,drift=.004,haze=.0,cells=1.0):
    D=cam.rays(); h=np.clip(D[...,2],0,1)[...,None]; top,low=np.asarray(top,np.float32),np.asarray(low,np.float32); s=low+(top-low)*(1-np.exp(-h*5.5)); 
    z=np.maximum(D[...,2],.0)+.16; u=D[...,0]/z*.16*cells; v=D[...,1]/z*.16*cells; n=N3.shape[0]
    f=lambda k,w,dx: cv2.remap(np.pad(N3[:,:,int(w)%n],((0,1),(0,1)),mode='wrap'),(((u*k+dx+seed)%1)*n).astype(np.float32),(((v*k+seed*1.7)%1)*n).astype(np.float32),cv2.INTER_LINEAR)
    c=.52*f(.45,3,t*drift)+.28*f(1.1,17,t*drift*1.7)+.13*f(2.7,40,t*drift*2.2)+.07*f(6.1,51,t*drift*3); c=np.clip((c-.50)/.26,0,1); c=c*c*(3-2*c)*cloud
    st=stars(cam,k=star,t=t) if star>0 else 0
    if star>0: s=s+(st*(1-np.clip(c*1.4,0,1)))[...,None]*np.float32((.80,.90,1.10))
    if moon is not None:
        m=unit(moon).astype(np.float32); mc=np.asarray(mcol,np.float32); a=np.degrees(np.arccos(np.clip(D@m,-1,1))); im,al,r=moon_disc(cam,moon,mrad,mc*moonk); s=s*(1-al[...,None])+im*al[...,None]
        near=np.exp(-np.maximum(a-mrad,0)/(mrad*1.5)); s=s+(glow*(.60*np.exp(-np.maximum(a-mrad,0)/(mrad*.55))+.28*near+.12*np.exp(-a/22.))*(1-al*.82))[...,None]*mc
        lit=c*(.18+1.9*near); edge=np.clip(c*(1-c)*4,0,1); s=s*(1-(c*(.55+.25*al))[...,None])+(np.asarray(ccol,np.float32)*(c*.55)[...,None]+mc*(lit*.30*(.45+.9*edge))[...,None])
    else: s=s*(1-.6*c[...,None])+np.asarray(ccol,np.float32)*c[...,None]
    return s.astype(np.float32)
# ------------------------------------------------------------------ small things in the air
@njit(fastmath=True,cache=True)
def _splat(im,X,D,dep,soft):
    """discs of light with the size of their blur; each is hidden by what stands in front of it. X: x,y,x2,y2,radius,r,g,b"""
    H,W=dep.shape
    for q in range(X.shape[0]):
        x0,y0,x1,y1,R,r,g,b=X[q]; m=R*1.35+1.5; xa=max(0,int(min(x0,x1)-m)); xb=min(W-1,int(max(x0,x1)+m)+1); ya=max(0,int(min(y0,y1)-m)); yb=min(H-1,int(max(y0,y1)+m)+1); dx=x1-x0; dy=y1-y0; l2=dx*dx+dy*dy; n=1.0/(3.1416*R*R+2*R*math.sqrt(l2)+1e-6)
        for y in range(ya,yb+1):
            for x in range(xa,xb+1):
                u=0.0 if l2<1e-6 else min(1.0,max(0.0,((x-x0)*dx+(y-y0)*dy)/l2)); d=math.sqrt((x-x0-u*dx)**2+(y-y0-u*dy)**2); a=(R-d)/(soft+R*.55)+.5
                if a<=0: continue
                if a>1: a=1.0
                o=(dep[y,x]-D[q])/(.06*D[q])+.5; 
                if o<=0: continue
                if o<1: a*=o
                a*=n; im[y,x,0]+=r*a; im[y,x,1]+=g*a; im[y,x,2]+=b*a
def motes(im,cam,P0,P1,size,col,dep,focus=8.,fst=2.8,blurk=1.0,minr=.55):
    """P0,P1: where each one is while the shutter opens and closes; size in metres; col [n,3] light"""
    a=cam.px(P0); b=cam.px(P1); z=a[:,2]; ok=(z>.25)&(a[:,0]>-60)&(a[:,0]<cam.W+60)&(a[:,1]>-60)&(a[:,1]<cam.H+60); f=cam.lens/1000; coc=np.abs(z-focus)/np.maximum(z,.05)*f*f/(fst*max(focus-f,.1))/.036*cam.W*.5*blurk; pr=size/np.maximum(z,.05)/cam.tx*.5*cam.W; mx=.0075*cam.W; coc=mx*(1-np.exp(-coc/mx)); R=np.sqrt(np.maximum(pr,0)**2+coc**2+minr**2); e=(np.pi*np.maximum(pr,.05)**2)[:,None]*np.asarray(col); X=np.concatenate([a[:,:2],b[:,:2],R[:,None],e],1)[ok]; _splat(im,X.astype(np.float64),np.linalg.norm(P0-cam.C,axis=1)[ok].astype(np.float64),dep.astype(np.float32),1.6); return im
def box_flow(n,lo,hi,vel,t,seed=0,sway=.15,freq=.5):
    """points that drift through a box for ever"""
    R=np.random.RandomState(seed); lo,hi=np.asarray(lo,float),np.asarray(hi,float); p=R.uniform(0,1,(n,3)); ph=R.uniform(0,6.28,(n,3)); k=R.uniform(.55,1.35,(n,1)); q=lo+((p+np.asarray(vel,float)*k*t/(hi-lo))%1)*(hi-lo); return q+sway*np.sin(ph+t*freq*6.28*R.uniform(.5,1.4,(n,3)))*np.array([1,1,.35]),R
# ------------------------------------------------------------------ the lens
def bloom(c,k=.22,thr=.75,sc=1.0,tint=(1.,1.,1.),haze=.06):
    h=np.maximum(c-thr,0); h=h/(1+h*.25); W=c.shape[1]; out=np.zeros_like(c); w=0; q=h; a=c; hz=np.zeros_like(c)
    for i,(s,m) in enumerate(((2.0,.9),(5,.8),(12,.65),(28,.5),(64,.35))):
        s=s*W/1280*sc; f=max(1,int(s/3)); z=cv2.resize(h,(c.shape[1]//f,c.shape[0]//f),interpolation=cv2.INTER_AREA) if f>1 else h; z=cv2.GaussianBlur(z,(0,0),s/f); out+=cv2.resize(z,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_LINEAR)*m; w+=m
    f=8; z=cv2.resize(c,(c.shape[1]//f,c.shape[0]//f),interpolation=cv2.INTER_AREA); z=cv2.GaussianBlur(np.minimum(z,3.),(0,0),30*W/1280*sc/f); hz=cv2.resize(z,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_LINEAR)
    return c*(1-haze)+hz*haze+out/w*k*3.2*np.asarray(tint,np.float32)
def srgb(x): x=np.maximum(x,0); return np.where(x<=.0031308,x*12.92,1.055*np.power(np.maximum(x,1e-8),1/2.4)-.055)
def film(c,expo=1.,toe=.0,sat=1.,shadow=(0,0,0)):
    """soft shoulder, colours keep their hue"""
    c=np.maximum(c*expo,0); m=c.max(-1,keepdims=True); k=np.where(m>.55,(.55+(1-np.exp(-(m-.55)*1.15))*.45)/np.maximum(m,1e-4),1.); c=c*k; over=np.clip((m-1.2)/6.,0,.55); c=c*(1-over)+c.max(-1,keepdims=True)*over; l=c@np.float32((.25,.62,.13)); c=l[...,None]+(c-l[...,None])*sat; return srgb(np.maximum(c,0)+np.asarray(shadow,np.float32)*np.exp(-l[...,None]*9))
def deepred(x,k=.55):
    """fog makes a red moon pink. Give it its blood back; lamps and skin of light stay as they are"""
    m=x[...,1:].max(-1); r=np.maximum(x[...,0],1e-3); d=np.clip((r-m)/r*1.9-.22,0,1)*np.clip(1-np.maximum(x[...,1]-x[...,2],0)/r*3.2,0,1)*np.clip(r*2.2-.25,0,1); y=x.copy(); y[...,1:]*=(1-k*d)[...,None]; y[...,0]*=1-.05*d; return y
def seas(x,cam,d,rad,k=1.):
    """a finished picture: gives the red moon its seas, craters and dark rim back. Only where the picture is really moon-red, so nothing in front of it changes"""
    im,al,r=moon_disc(cam,d,rad,(1.,1.,1.),limb=0.); t=(im[...,0]-.42)/.70; t=t/max(float(np.percentile(t[al>.5],96)) if (al>.5).any() else 1.,.2); m=x[...,1:].max(-1); e=np.clip((x[...,0]-m)/np.maximum(x[...,0],1e-3)*2.6-.75,0,1)*np.clip(x[...,0]*3.4-1.5,0,1)*al*k; g=(.42+.62*np.clip(t,0,1.1)**1.15)*(1-.40*np.clip(r,0,1)**3.2); y=x.copy(); y[...,0]*=1-e*(1-g**.80); y[...,1:]*=(1-e*(1-g*.86))[...,None]; return y
def soft(c,k=.35,s=1.3):
    """a lens that forgives: the sharp picture with its own blur laid over it"""
    s=s*c.shape[1]/1280; return c*(1-k)+cv2.GaussianBlur(c,(0,0),s)*k
