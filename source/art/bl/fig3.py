"""The figures as soft bodies: the shapes of cast.py go into Blender, get skin, cloth and real hair, and are rendered in Cycles.
No black line anywhere. The edge is light: thin cloth lets it through, skin scatters it, hair catches it."""
import sys,os,math,numpy as np,cv2,time
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.environ.get('TOON',os.path.join(HERE,'toon')))
import core,cast,acts,more
from core import *
from cast import Fig,CAST,SK,HC,cap_,RED,BONE,IVORY,AMBER
import bpy
# ------------------------------------------------------------------ every shape learns what it is made of
def tag(name,kind):
    f=getattr(Fig,name)
    def g(s,*a,**k):
        r=f(s,*a,**k)
        for q in (r if isinstance(r,list) else [r]): q.setdefault('kind',kind(q) if callable(kind) else kind); q.setdefault('part',name)
        return r
    setattr(Fig,name,g)
lum=lambda c: float(np.asarray(c,float)@A3(.3,.55,.15))
for n in('skirt','cape','torso','cuff'): tag(n,'cloth')
def scarf(s,mo,i,c=RED,k=1.30,z=1.478,h=.120,seed=0):
    M=mo.at('spine_03',i); G=[]; n=150; t=np.linspace(0,1,n); a=t*2*np.pi*3.15+2.4+seed; R=.071*k*(1+.10*np.sin(t*7+1))+.012*np.sin(a*2+seed); q=k/1.3
    P=np.stack([np.sin(a)*R,-np.cos(a)*R*.98-.006,z+.052-.105*t*h/.12+.017*np.cos(a+t*4)*-1+.010*np.sin(a*2+1)],1); w=.043*q*(.55+.45*np.sin(np.pi*np.clip(t*1.02,0,1))**.5)*(1+.16*np.sin(t*23)); P=ap(M,P)
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); O=P-ap(M,A3(0,0,z)); O=O-T*(O*T).sum(1,keepdims=True); O/=np.linalg.norm(O,axis=1,keepdims=True); U=np.cross(T,O); b=np.linspace(0,2*np.pi,22,endpoint=False)
    f=1+.13*np.sin(b*5+a[:,None]*1.7)+.08*np.sin(b*9-a[:,None]*2.3); X=P[:,None]+(w[:,None]*f)[...,None]*(np.cos(b)[None,:,None]*U[:,None]*1.05+.62*np.sin(b)[None,:,None]*O[:,None]); v,fa,u=sheet(X,True); return dict(g=(v,fa,u[:,::-1].copy()),c=c,kind='cloth',part='scarf')
Fig.scarf=scarf
tag('belt','leather'); tag('arm',lambda q:'skin' if lum(q['c'])<46 else 'cloth'); tag('neck','void'); tag('skull','face')
_h=Fig.hand; _l=Fig.leg_
def hand(s,*a,**k):
    r=_h(s,*a,**k)
    for q in r: q['kind']='bone' if lum(q['c'])>120 or q is not r[0] else 'skin'; q['part']='hand'
    return r
def leg_(s,mo,i,sd,c,boot=None,*a,**k):
    r=_l(s,mo,i,sd,c,boot,*a,**k)
    for j,q in enumerate(r): q['kind']='leather' if j and boot is not None else 'skin'; q['part']='leg'
    return r
Fig.hand=hand; Fig.leg_=leg_
def comb(s,L,mo,i,par,c,c2=None,n=3,shine=None,flat=.42,seg=10,name='hair',k=.55,line=1.0,R=.085):
    M=mo.at('Head',i); bd=(mo.pos('pelvis',i),mo.pos('neck_01',i),R); f=unit(ap(mo.at('pelvis',i),A3(0,1,0))-ap(mo.at('pelvis',i),A3(0,0,0))); f[2]=0; f=unit(f) if np.linalg.norm(f)>.3 else A3(0,1,0); hc=ap(M,HC)
    dr=par.get('drag',0); wv=par.get('wave',1); lg=par.get('lag',1.0); P=[]
    for q in L: P.append(follow(mo,i,q['P'],'Head',HC,q['lag']*lg,q['hang'],dr*.55*q['drag'],wv,q['ph'],q['amp']*par.get('amp',1.0),f,bd if q.get('body',1) and not par.get('lift') else None,SK*1.04,par.get('lift',0.)*(q['drag'] if q.get('body',1) else .12)))
    return [dict(kind='hair',P=np.array(P),w=np.array([q['w'] for q in L]),flat=np.array([q.get('flat',flat) for q in L]),body=np.array([q.get('body',1) for q in L]),hc=hc,c=c,c2=c2 if c2 is not None else c)]
Fig.comb=comb
_dr=core.drape; LAST={}
def drape(M0,Mlag,pv,L,r0,flare,sup,nu=72,nv=20,*a,**k):
    P=_dr(M0,Mlag,pv,L,r0,flare,sup,nu,nv,*a,**k); LAST['g']=P; LAST['gap']=k.get('gap',0.); return P
cast.drape=drape
for n_ in('skirt','cape'):
    def mk(f):
        def g(s,mo,i,par,*a,**k):
            r=f(s,mo,i,par,*a,**k); r['grid']=LAST['g']; r['ggap']=LAST['gap']; M=mo.at('pelvis' if r['part']=='skirt' else 'spine_03',i); r['axis']=(M[:3,3].copy(),M[:3,:3].copy()); return r
        return g
    setattr(Fig,n_,mk(getattr(Fig,n_)))
def tuck(inn,out,eps=.050):
    """pushes the inner cloth under the outer one"""
    G=out['grid']; nv,nu=G.shape[:2]; R=out['axis'][1]; X,F,Z_=R[:,0],-R[:,1],R[:,2]; C=G.mean(1); gap=out['ggap']
    if gap: C=np.stack([(G[j].max(0)+G[j].min(0))/2 for j in range(nv)])
    lz=(G-C[:,None])@Z_*0+(G@Z_); la=(G-C[:,None])@X; lb=(G-C[:,None])@F; th=np.arctan2(la,lb)%(2*np.pi); rr=np.hypot(la,lb); NT_=180; tt=np.arange(NT_)*2*np.pi/NT_; RR=np.zeros((nv,NT_)); ZZ=np.zeros((nv,NT_))
    for j in range(nv): o=np.argsort(th[j]); RR[j]=np.interp(tt,th[j][o],rr[j][o],period=2*np.pi); ZZ[j]=np.interp(tt,th[j][o],lz[j][o],period=2*np.pi)
    V=inn['g'][0]; z=V@Z_; cz=C@Z_; o=np.argsort(cz); cc=np.stack([np.interp(z,cz[o],C[o,k]) for k in range(3)],1); d=V-cc; a,b=d@X,d@F; r=np.hypot(a,b); t=np.arctan2(a,b)%(2*np.pi); k=(t/(2*np.pi)*NT_).astype(int)%NT_; lim=np.full(len(V),9.)
    for kk in np.unique(k):
        m=k==kk; o=np.argsort(ZZ[:,kk]); zz=ZZ[o,kk]; lim[m]=np.where(z[m]<zz[0]-.02,9.,np.interp(z[m],zz,RR[o,kk]))
    if gap: e=np.minimum(t,2*np.pi-t); lim=np.where(e<gap*.9,9.,lim)
    n=np.where(r>lim-eps,np.maximum(lim-eps,.02),r); q=n/np.maximum(r,1e-6); inn['g']=(V+(X[None]*a[:,None]+F[None]*b[:,None])*(q-1)[:,None],inn['g'][1],inn['g'][2])
_cap=cast.cap_
def cap2(*a,**k): q=_cap(*a,**k); q['kind']='cap'; return q
cast.cap_=cap2; _th=cast.tophat
def th2(*a,**k):
    r=_th(*a,**k)
    for q in r: q['kind']='felt'
    return r
cast.tophat=th2
# ------------------------------------------------------------------ painted surfaces: colour with stains and marks, relief, light
def lin(c): c=np.asarray(c,float)/255; return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
_R=np.random.RandomState(5)
TK=1      # detail of the painted surfaces: 1 for the game, 3 for faces seen close
def noise(w,h,sx,sy,seed=0):
    """smooth noise that closes around the seam"""
    sx,sy=sx*TK,sy*TK
    R=np.random.RandomState(seed); kx,ky=max(1,int(sx/3)),max(1,int(sy/3)); W,H=max(8,w//kx),max(8,h//ky); a=R.randn(H,W).astype(np.float32); m=min(W,int(4*sx/kx)+2); a=np.concatenate([a[:,-m:],a,a[:,:m]],1); a=cv2.GaussianBlur(a,(0,0),sigmaX=max(sx/kx,.1),sigmaY=max(sy/ky,.1),borderType=cv2.BORDER_REFLECT)
    if kx>1 or ky>1: a=cv2.resize(a,((W+2*m)*kx,h),interpolation=cv2.INTER_CUBIC)[:,m*kx:]; a=cv2.resize(a[:,:W*kx],(w,h),interpolation=cv2.INTER_LINEAR)
    else: a=a[:,m:m+W]
    return (a-a.mean())/(a.std()+1e-6)
def glyphs(w,h,rows,k=1.0,seed=0,th=2):
    """small signs: moons in their phases, a door, a lantern, tally marks of nine"""
    im=np.zeros((h,w),np.uint8); R=np.random.RandomState(seed); k=k*TK; th=th*TK
    for v,n,s in rows:
        for j in range(n):
            x=int((j+.5)*w/n+R.uniform(-.1,.1)*w/n); y=int(v*h); r=int(s*k); t=j%9; c=255
            if t in(0,8): cv2.circle(im,(x,y),r,c,th,cv2.LINE_AA)
            elif t in(1,2,3): cv2.ellipse(im,(x,y),(r,r),0,-90,90,c,th,cv2.LINE_AA); cv2.ellipse(im,(x,y),(int(r*(.7-.3*t+.3)),r),0,-90,90,c,th,cv2.LINE_AA)
            elif t==4: cv2.circle(im,(x,y),r,c,-1,cv2.LINE_AA)
            elif t in(5,6,7): cv2.ellipse(im,(x,y),(r,r),0,90,270,c,th,cv2.LINE_AA); cv2.ellipse(im,(x,y),(int(r*(.3*(t-5)+.1)),r),0,90,270,c,th,cv2.LINE_AA)
    return cv2.GaussianBlur(im,(0,0),.8).astype(np.float32)/255
def scratches(w,h,n,seed=0,L=(.05,.22),th=1,slant=1.2):
    im=np.zeros((h,w),np.uint8); R=np.random.RandomState(seed); th=th*TK
    for _ in range(n):
        x,y=R.uniform(0,w),R.uniform(0,h); a=R.normal(slant,.5); l=R.uniform(*L)*h
        for q in range(R.randint(1,4)): cv2.line(im,(int(x+q*7),int(y+q*3)),(int(x+q*7+math.cos(a)*l),int(y+q*3+math.sin(a)*l)),int(R.uniform(110,255)),th,cv2.LINE_AA)
    return cv2.GaussianBlur(im,(0,0),.7).astype(np.float32)/255
def paint(p,k,who,W=1024,H=512):
    """RGBA colour, height, glow of one part over its (u,v)"""
    W,H=W*TK,H*TK; kind=p['kind']; v=np.linspace(0,1,H)[:,None]*np.ones((1,W)); u=np.ones((H,1))*np.linspace(0,1,W)[None]; c=lin(p['c'])[None,None]*np.ones((H,W,3)); a=np.ones((H,W)); hgt=np.zeros((H,W),np.float32); gl=np.zeros((H,W),np.float32); sd=k*7+sum(map(ord,who))
    if 'c2' in p: g=np.clip((v-p.get('g0',0))/max(1e-6,p.get('g1',1)-p.get('g0',0)),0,1)[...,None]; g=g*g*(3-2*g); c=c*(1-g)+lin(p['c2'])*g
    big=noise(W,H,90,60,sd); mid=noise(W,H,18,14,sd+1); fine=noise(W,H,2.2,2.2,sd+2)
    foe=who in('shade','weeper','crawler','keeper')
    if kind in('cloth','felt'):
        skirt=p.get('part') in('skirt','cape'); warp=noise(W,H,1.0,14,sd+3); weft=noise(W,H,14,1.0,sd+4); long_=noise(W,H,14,120,sd+5); cr=noise(W,H,30,9,sd+6)
        hgt+=.10*warp+.10*weft+(.55*long_ if skirt else .25*cr)+.35*np.abs(cr)*(.6 if skirt else 1.0)
        c*=(1+.20*big+.13*mid+.06*warp)[...,None].clip(.35,1.6); fade=np.clip(noise(W,H,70,40,sd+20)-.7,0,1)*.35; c=c*(1-fade[...,None])+(c.mean(-1,keepdims=True)*1.25)*fade[...,None]
        for A,B,q in p.get('trim',()):    # a worn ribbon, sewn on by hand
            e=np.clip(np.minimum((v-A)/.006,(B-v)/.006)+.5+mid*.3,0,1)*(.80+.10*fine).clip(0,1); c=c*(1-e[...,None])+lin(q)*e[...,None]*.85; hgt+=e*1.2
        if skirt:
            dirt=np.clip((v-.72)/.28+.30*mid+.2*big,0,1)**1.6*(.80 if foe else .66); c=c*(1-dirt[...,None])+lin((26,24,28))*dirt[...,None]
            fray=.985-(.055 if foe else .022)*np.abs(noise(W,H,5,1e-3+30,sd+8)); thr=noise(W,H,1.1,40,sd+9); a*=np.clip((fray+(.05 if foe else .018)*np.maximum(thr,0)-v)/.010,0,1)
            if foe:    # holes
                ho=noise(W,H,22,30,sd+10)+.9*(v-.75); a*=1-np.clip((ho-2.05)/.18,0,1)*(v>.25)
        if who in('margaux','margaux_w') and p.get('part')=='skirt' and p.get('gap'):
            g=glyphs(W,H,[(.865,18,9)],seed=sd); c=c*(1-.8*g[...,None])+lin((190,205,235))*.8*g[...,None]; gl+=g*.16; hgt+=g
        if who=='margaux' and p.get('part')=='cape': g=glyphs(W,H,[(.80,18,11)],seed=sd); c=c*(1-.7*g[...,None])+lin((190,205,235))*.7*g[...,None]; gl+=g*.14; hgt+=g
        if who=='weeper':
            q=np.sin(u*31+v*5)*.5+np.sin(u*13-v*9+2)*.5; e=np.clip((v+.10*q+.05*mid-.74)/.12,0,1)*.9; run=np.clip(noise(W,H,3,90,sd+11)-1.1,0,1)*np.clip((v-.05)/.2,0,1); e=np.maximum(e,run*.8); c=c*(1-e[...,None])+lin((92,14,22))*e[...,None]
        if who in('watchman','keeper') and p.get('part')=='cape': g=glyphs(W,H,[(.86,27,8)] if who=='watchman' else [(.55,18,12),(.72,24,9)],seed=sd); gl+=g*(.05 if who=='watchman' else .30); c=c*(1-.5*g[...,None])+lin((200,160,90))*.5*g[...,None]
    elif kind=='skin':
        if lum(p['c'])<60: c=c*0+lin((25,30,40))*(1+.0*u[...,None])
        c=c*(1+.22*big+.14*mid)[...,None].clip(.3,1.9); s=scratches(W,H,46 if foe else 16,sd,(.04,.20)); hgt+=.5*mid+.25*fine-1.6*s; c=c*(1-.55*s[...,None])+lin((150,150,170) if not foe else (150,70,72))*.55*s[...,None]
        if foe:
            wd=np.clip(noise(W,H,9,26,sd+12)-2.0,0,1); c=c*(1-wd[...,None])+lin((110,18,24))*wd[...,None]; hgt-=wd*2
        if who=='keeper': g=glyphs(W,H,[(.35,9,16),(.62,9,20)],seed=sd,th=3); gl+=g*.8
    elif kind=='leather':
        s=scratches(W,H,60,sd,(.03,.12)); c=(c*.55+lum(p['c'])/255*.06)*(1+.30*big+.20*mid)[...,None].clip(.3,1.8); c=c+lin((150,120,100))*.25*s[...,None]; hgt+=.5*mid-1.0*s+.2*fine
    elif kind=='bone':
        s=scratches(W,H,34,sd,(.05,.4),slant=1.55); st=np.clip(.4+.35*big+.25*mid,0,1); c=c*(1-.55*st[...,None])+lin((74,58,46))*.55*st[...,None]; c=c*(1-.7*s[...,None]); hgt+=.4*mid-1.6*s+.2*fine
    else: hgt+=.3*mid
    return np.concatenate([c.clip(0,1),a[...,None]],-1).astype(np.float32),hgt.astype(np.float32),gl.astype(np.float32)
def eyetex(kind,size,op,W=1536,H=768):
    """a lit eye: a hot rim, a darker iris that is deeper than the face, a wet point of light, and a halo that eats into the dark"""
    v=np.linspace(0,1,H)[:,None]*np.ones((1,W)); u=np.ones((H,1))*np.linspace(0,1,W)[None]; az=np.where(u<.5,u,u-1)*2*np.pi; core_=np.zeros((H,W)); halo=np.zeros((H,W)); disc_=np.zeros((H,W))
    if op<=0: return np.zeros((H,W,3),np.float32)
    for s in(-1,1):
        a=(az-s*.40)*s; b=v-.565
        w,h,t={'sad':(.125,.083,.10),'round':(.150,.082,.04),'angry':(.165,.060,-.26),'slit':(.170,.030,.12),'hollow':(.10,.050,0),'crow':(.12,.040,.30),'many':(.150,.060,-.26)}[kind]
        if kind=='crow': b=b+.085
        b=b-a*t; w*=size; h*=size*max(op,.10); r=np.sqrt(np.abs(a/w)**2.3+np.abs(b/h)**2.0); lid=np.clip((b+h*.35+a*.10)/.012,0,1) if kind in('angry','many') else 1.0
        disc=np.clip((1.0-r)/.16,0,1)*lid; ri=np.sqrt((a/(w*.52))**2+((b-.002)/(h*.62))**2); iris=np.clip((1-ri)/.35,0,1)
        shade=1.0-.80*iris+.62*np.exp(-((ri-.0)/.30)**2)*iris; fib=1+.10*np.sin(np.arctan2(b*3,a)*23+s)*iris; hl=np.exp(-(((a+w*.30)/(w*.17))**2+((b+h*.42)/(h*.17))**2))*(op>.5)
        disc_=np.maximum(disc_,disc); core_=np.maximum(core_,disc*shade*fib+hl*1.0*disc); halo+=np.exp(-np.maximum(r-1,0)*2.1)*.050*(.4+.6*op)
    if kind=='many':      # everybody the lake ever took is looking out of the same dark
        R=np.random.RandomState(9)
        for x,y,q in((-.62,.03,.42),(.66,.05,.36),(-.20,-.115,.34),(.26,-.125,.30),(-.48,-.10,.24),(.55,-.115,.26),(.02,-.19,.26),(-.30,-.21,.18),(.36,-.22,.20),(-.86,-.05,.22),(.90,-.06,.20),(.10,.115,.18),(-.08,.16,.13)):
            r=np.sqrt(((az-x)/(.105*q))**2+((v-.565-y)/(.074*q*max(op,.1)))**2); d=np.clip((1-r)/.3,0,1); disc_=np.maximum(disc_,d*.85); core_=np.maximum(core_,d*(.55+.45*np.exp(-(r/.4)**2))); halo+=np.exp(-np.maximum(r-1,0)*1.6)*.018*op
    return np.stack([core_,halo,disc_],-1).astype(np.float32)
# ------------------------------------------------------------------ Blender
def image(name,a,cs='Non-Color'):
    H,W=a.shape[:2]
    if a.ndim==2: a=np.stack([a]*3,-1)
    if a.shape[2]==3: a=np.concatenate([a,np.ones((H,W,1),np.float32)],-1)
    im=bpy.data.images.new(name,W,H,alpha=True,float_buffer=True); im.colorspace_settings.name='Non-Color'; im.alpha_mode='CHANNEL_PACKED'; im.pixels.foreach_set(np.ascontiguousarray(a[::-1],np.float32).ravel()); im.update(); im.pack() if False else None; return im
class NT:
    def __init__(s,m): s.m=m; s.t=m.node_tree; s.t.nodes.clear()
    def n(s,ty,inp={},**k):
        q=s.t.nodes.new(ty)
        for a,b in k.items(): setattr(q,a,b)
        for a,b in inp.items():
            i=q.inputs[a]
            if isinstance(b,bpy.types.NodeSocket): s.t.links.new(b,i)
            else: i.default_value=b
        return q
    def math(s,op,a,b=0.,c=None,clamp=False): q=s.t.nodes.new('ShaderNodeMath'); q.operation=op; q.use_clamp=clamp; L=[a,b]+([c] if c is not None else []); [s.t.links.new(x,q.inputs[j]) if isinstance(x,bpy.types.NodeSocket) else setattr(q.inputs[j],'default_value',x) for j,x in enumerate(L)]; return q.outputs[0]
def newmat(name): m=bpy.data.materials.new(name); m.use_nodes=True; return NT(m)
def aov(t,name,val): q=t.n('ShaderNodeOutputAOV'); q.aov_name=name; t.t.links.new(val,q.inputs['Value'])
def surf(name,p,k,who,fine=1.0):
    kind=p['kind']; t=newmat(name); col,hgt,gl=paint(p,k,who); im=t.n('ShaderNodeTexImage',image=image(name+'c',col)); ih=t.n('ShaderNodeTexImage',image=image(name+'h',np.stack([hgt*.12+.5,gl,gl*0],-1))); sp=t.n('ShaderNodeSeparateColor',{'Color':ih.outputs[0]})
    bp=t.n('ShaderNodeBump',{'Strength':{'cloth':.55,'felt':.35,'skin':.6,'leather':.6,'bone':.8}.get(kind,.4),'Distance':.012*fine,'Height':sp.outputs[0]})
    foe=who in('shade','weeper','crawler','keeper')
    P=dict(cloth=dict(r=.78,sss=.20,sheen=.55,coat=0.),felt=dict(r=.85,sss=.05,sheen=.5,coat=0.),skin=dict(r=.52,sss=.40,sheen=.12,coat=.10),leather=dict(r=.66,sss=.0,sheen=.10,coat=.0),bone=dict(r=.45,sss=.45,sheen=0.,coat=.15)).get(kind,dict(r=.6,sss=0.,sheen=0.,coat=0.))
    b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':im.outputs[0],'Roughness':P['r'],'Normal':bp.outputs[0],'Subsurface Weight':P['sss'],'Subsurface Radius':(.040,.038,.050) if kind=='skin' else (.05,.035,.045),'Subsurface Scale':.6,'Sheen Weight':P['sheen'],'Sheen Roughness':.45,'Sheen Tint':(.62,.74,1,1),'Coat Weight':P['coat'],'Coat Roughness':.25,'Specular IOR Level':.45})
    # thin cloth lets the light through; the turned-away edge gets thin and lets the night through
    lw=t.n('ShaderNodeLayerWeight',{'Blend':.5}); fac=lw.outputs['Facing']; sh=b.outputs[0]
    if kind=='cloth': tr=t.n('ShaderNodeBsdfTranslucent',{'Color':im.outputs[0]}); sh=t.n('ShaderNodeMixShader',{0:.28,1:sh,2:tr.outputs[0]}).outputs[0]
    g=t.math('MULTIPLY',sp.outputs[1],3.0); em=t.n('ShaderNodeEmission',{'Color':(.70,.82,1,1) if not foe else (1,.62,.28,1),'Strength':g}); sh=t.n('ShaderNodeAddShader',{0:sh,1:em.outputs[0]}).outputs[0]
    edge={'cloth':(.86,.99,.55),'skin':(.80,.99,.75),'felt':(.90,1.0,.4),'bone':(.9,1.,.3),'leather':(.9,1.,.3)}.get(kind,(.9,1.,.4))
    mr=t.n('ShaderNodeMapRange',{'Value':fac,'From Min':edge[0],'From Max':edge[1],'To Min':0.,'To Max':edge[2]}); al=t.math('MULTIPLY',im.outputs[1],t.math('SUBTRACT',1.0,mr.outputs[0])); tp=t.n('ShaderNodeBsdfTransparent'); mx=t.n('ShaderNodeMixShader',{0:al,1:tp.outputs[0],2:sh}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); aov(t,'glow',sp.outputs[1]); return t.m
def void(name,edge=(.62,1.0)):
    """the face: not black paint, an absence. It has no surface, and it frays at the rim"""
    t=newmat(name); d=t.n('ShaderNodeBsdfDiffuse',{'Color':(.0016,.0018,.0032,1)}); lw=t.n('ShaderNodeLayerWeight',{'Blend':.5}); mr=t.n('ShaderNodeMapRange',{'Value':lw.outputs['Facing'],'From Min':edge[0],'From Max':edge[1],'To Min':1.,'To Max':0.}); tp=t.n('ShaderNodeBsdfTransparent'); mx=t.n('ShaderNodeMixShader',{0:mr.outputs[0],1:tp.outputs[0],2:d.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); return t.m
def face(name,eye,size,glow,op,power=1.25):
    t=newmat(name); im=t.n('ShaderNodeTexImage',image=image(name+'e',eyetex(eye,size,op)),extension='EXTEND'); sp=t.n('ShaderNodeSeparateColor',{'Color':im.outputs[0]}); g=lin(glow); d=t.n('ShaderNodeBsdfDiffuse',{'Color':(.0016,.0018,.0032,1)})
    rp=t.n('ShaderNodeValToRGB',{0:sp.outputs[0]}); el=rp.color_ramp.elements; el[0].position=.0; el[0].color=(*(g*g*.10),1); el[1].position=1.; el[1].color=(*(g*.35+.65),1); q=el.new(.45); q.color=(*(g*.62),1); e=t.n('ShaderNodeEmission',{'Color':rp.outputs[0],'Strength':t.math('MULTIPLY',sp.outputs[2],power)}); h=t.n('ShaderNodeEmission',{'Color':(*g,1),'Strength':t.math('MULTIPLY',sp.outputs[1],1.0)}); s=t.n('ShaderNodeAddShader',{0:e.outputs[0],1:h.outputs[0]}); s=t.n('ShaderNodeAddShader',{0:s.outputs[0],1:d.outputs[0]})
    lw=t.n('ShaderNodeLayerWeight',{'Blend':.5}); mr=t.n('ShaderNodeMapRange',{'Value':lw.outputs['Facing'],'From Min':.80,'From Max':1.0,'To Min':1.,'To Max':0.}); al=t.math('MAXIMUM',mr.outputs[0],sp.outputs[2],clamp=True); tp=t.n('ShaderNodeBsdfTransparent'); mx=t.n('ShaderNodeMixShader',{0:al,1:tp.outputs[0],2:s.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); aov(t,'glow',t.math('MULTIPLY',sp.outputs[2],1.4)); return t.m
def ember(name,c):
    t=newmat(name); lw=t.n('ShaderNodeLayerWeight',{'Blend':.5}); e=t.n('ShaderNodeEmission',{'Color':(*lin(c),1),'Strength':3.0}); mr=t.n('ShaderNodeMapRange',{'Value':lw.outputs['Facing'],'From Min':.15,'From Max':.95,'To Min':1.,'To Max':0.}); tp=t.n('ShaderNodeBsdfTransparent'); mx=t.n('ShaderNodeMixShader',{0:mr.outputs[0],1:tp.outputs[0],2:e.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); aov(t,'glow',t.math('MULTIPLY',mr.outputs[0],1.0)); return t.m
def hairmat(name,c,c2,wet=0.):
    t=newmat(name); hi=t.n('ShaderNodeHairInfo'); a,b=lin(c),lin(c2); r=t.n('ShaderNodeValToRGB',{0:hi.outputs['Intercept']}); e=r.color_ramp.elements; e[0].position=.0; e[0].color=(*(a*.35),1); e[1].position=1.; e[1].color=(*b,1); q=e.new(.22); q.color=(*a,1); q=e.new(.62); q.color=(*(a*.55+b*.45),1)
    rn=t.n('ShaderNodeMapRange',{'Value':hi.outputs['Random'],'To Min':.55,'To Max':1.30}); cc=t.n('ShaderNodeVectorMath',{0:r.outputs[0]},operation='SCALE'); t.t.links.new(rn.outputs[0],cc.inputs['Scale'])
    h=t.n('ShaderNodeBsdfHairPrincipled',{'Color':cc.outputs[0],'Roughness':.34-.12*wet,'Radial Roughness':.55,'Random Roughness':.3,'Coat':.15+.5*wet}); d=t.n('ShaderNodeBsdfTranslucent',{'Color':cc.outputs[0]}); mx=t.n('ShaderNodeMixShader',{0:.35,1:h.outputs[0],2:d.outputs[0]})
    fade=t.n('ShaderNodeMapRange',{'Value':hi.outputs['Intercept'],'From Min':.55,'From Max':1.0,'To Min':1.,'To Max':.25}); tp=t.n('ShaderNodeBsdfTransparent'); m2=t.n('ShaderNodeMixShader',{0:fade.outputs[0],1:tp.outputs[0],2:mx.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':m2.outputs[0]}); aov(t,'hair',fade.outputs[0]); return t.m
# ------------------------------------------------------------------ hair: strands around the guides
def strands(p,per=90,npt=14,rad=.0015,seed=3,fly=.10,frizz=1.0):
    P=p['P']; G,n=P.shape[:2]; R=np.random.RandomState(seed); hc=p['hc']; tt=np.linspace(0,1,npt); idx=tt*(n-1); i0=np.minimum(idx.astype(int),n-2); f=(idx-i0)[None,:,None]; Q=P[:,i0]*(1-f)+P[:,i0+1]*f      # G,npt,3
    T=np.gradient(Q,axis=1); T/=np.maximum(np.linalg.norm(T,axis=2,keepdims=True),1e-9); N=Q-hc; N=N-T*(N*T).sum(2,keepdims=True); N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9); B=np.cross(T,N)
    g=np.repeat(np.arange(G),per); m=len(g); th=R.uniform(0,2*np.pi,m); rr=np.sqrt(R.uniform(0,1,m)); x=np.cos(th)*rr; y=np.sin(th)*rr; L=1-.34*R.uniform(0,1,m)**2.2; ph=R.uniform(0,6.28,(m,3)); am=R.uniform(.3,1.,m)*frizz; fl=R.uniform(0,1,m)<fly
    s=tt[None]*L[:,None]; k=s*(npt-1); k0=np.minimum(k.astype(int),npt-2); kf=(k-k0)[...,None]; pick=lambda X: X[g[:,None],k0]*(1-kf)+X[g[:,None],k0+1]*kf; C,NN,BB=pick(Q),pick(N),pick(B)
    nl=7; lx=R.uniform(-.72,.72,(G,nl)); ly=R.uniform(-.72,.72,(G,nl)); li=((lx[g]-x[:,None])**2+(ly[g]-y[:,None])**2).argmin(1); cx,cy=lx[g,li],ly[g,li]; cl=.74*np.clip((s-.10)/.75,0,1)**1.1*(1-.8*fl[:,None]); x_=x[:,None]*(1-cl)+cx[:,None]*cl; y_=y[:,None]*(1-cl)+cy[:,None]*cl; lp=R.uniform(0,6.28,(G,nl,2)); wa=.0125*np.clip((s-.25)/.6,0,1)*frizz; wx=np.sin(s*8.5+lp[g,li,0][:,None])*wa; wy=np.cos(s*7.1+lp[g,li,1][:,None])*wa*.7
    w=p['w'][g][:,None]*1.42*np.minimum(1,.35+s*2.4)*(1-.45*s**1.5); fa=np.maximum(p['flat'][g],.45)[:,None]
    # neighbours share some strands, so clumps melt into one head of hair
    g2=np.where(p['body'][g]>0,np.minimum(g+1,G-1),g); g2=np.where(p['body'][g2]==p['body'][g],g2,g); mixw=np.where(R.uniform(0,1,m)<.30,R.uniform(.15,.55,m),0.)[:,None,None]; C2=Q[g2[:,None],k0]*(1-kf)+Q[g2[:,None],k0+1]*kf; near=np.linalg.norm(C2-C,axis=2,keepdims=True)<.16; C=C*(1-mixw*near)+C2*mixw*near
    wob=(np.sin(s*9+ph[:,:1])*.5+np.sin(s*17+ph[:,1:2])*.28)*.0065*am[:,None]*s**.8*(1+2.2*fl[:,None]); wob2=np.sin(s*12+ph[:,2:3])*.0055*am[:,None]*s**.8*(1+2.2*fl[:,None]); sp=1+1.0*fl[:,None]*s
    X=C+BB*(x_*w*sp+wob+wx)[...,None]+NN*(y_*w*fa*sp+wob2+wy)[...,None]; r=rad*(1-.55*s/L[:,None]**1)*np.where(fl,.6,1.)[:,None]; return X,np.maximum(r,rad*.25)
def eyes_at(par,i):
    o=par.get('eyes',1.0)
    if not hasattr(o,'__len__'): return o
    k=int(i); f=i-k; return o[k%len(o)]*(1-f)+o[(k+1)%len(o)]*f
def shapes(fig,mo,i,par): q=dict(par); q['eyes']=eyes_at(par,i); return fig.parts(mo,i,q)
class Stage:
    """one Blender scene that is refilled for every drawing"""
    def __init__(s,who,samples=32,per=90,rad=.0015,threads=0):
        s.who=who; bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=sc=bpy.context.scene; sc.render.engine='CYCLES'; c=sc.cycles; c.samples=samples; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.use_denoising=True; c.denoising_input_passes='RGB_ALBEDO_NORMAL'; c.max_bounces=5; c.transparent_max_bounces=24; c.diffuse_bounces=2; c.glossy_bounces=2; c.transmission_bounces=2; c.caustics_reflective=False; c.caustics_refractive=False; c.pixel_filter_type='BLACKMAN_HARRIS'; c.filter_width=1.6
        if threads: sc.render.threads_mode='FIXED'; sc.render.threads=threads
        sc.render.film_transparent=True; sc.render.use_persistent_data=False; vl=sc.view_layers[0]; vl.use_pass_normal=True; a=vl.aovs.add(); a.name='glow'; a.type='VALUE'; a=vl.aovs.add(); a.name='hair'; a.type='VALUE'
        im=sc.render.image_settings
        if hasattr(im,'media_type'): im.media_type='MULTI_LAYER_IMAGE'
        im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'; sc.view_settings.view_transform='Raw' if 'Raw' in [e.identifier for e in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'Standard'
        s.per,s.rad=per,rad; s.mats={}; s.fig=CAST[who]() if who in CAST else None; s.obs=[]; s.cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); s.cam.data.type='ORTHO'; s.cam.data.clip_end=60; sc.collection.objects.link(s.cam); sc.camera=s.cam
    def light(s,view,key=1.55,rim=11.,amb=.25,fill=.28):
        w=bpy.data.worlds.new('w'); s.sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.66,.95,1); w.node_tree.nodes['Background'].inputs[1].default_value=amb; B=view.B
        def sun(d,e,col,ang):   # d in the picture: right, up, toward us
            q=bpy.data.lights.new('s','SUN'); q.energy=e; q.color=col; q.angle=math.radians(ang); o=bpy.data.objects.new('s',q); s.sc.collection.objects.link(o); v=unit(A3(*d))@B; import mathutils; o.rotation_euler=mathutils.Vector(v).to_track_quat('Z','Y').to_euler()
        sun((-.15,.80,.62),key,(.90,.95,1.0),50); sun((-.55,.75,-.62),rim,(.62,.76,1.0),14); sun((.85,.35,-.55),rim*.55,(.70,.78,1.0),20); sun((.2,-.5,.8),fill,(1.0,.80,.66),70)
    def camera(s,view,box=None):
        import mathutils
        B=view.B; M=np.eye(4); M[:3,0],M[:3,1],M[:3,2]=B[0],B[1],B[2]; cx=0.; cy=view.h/2-(view.h-view.oy/view.ppm); M[:3,3]=B[1]*cy+B[2]*20; s.cam.matrix_world=mathutils.Matrix(M.tolist()); s.cam.data.ortho_scale=max(view.w,view.h); s.sc.render.resolution_x=view.W*view.ss; s.sc.render.resolution_y=view.H*view.ss
        r=s.sc.render
        if box: r.use_border=True; r.use_crop_to_border=False; r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=box
    def clear(s):
        for o in s.obs:
            d=o.data; bpy.data.objects.remove(o)
            (bpy.data.meshes if isinstance(d,bpy.types.Mesh) else bpy.data.hair_curves).remove(d)
        s.obs=[]
    def mat(s,k,p,par,i):
        if p['kind']=='face':
            o=eyes_at(par,i); o=round(o*8)/8; e=par.get('eye',s.fig.eye); key=(k,e,o)
            if key not in s.mats: s.mats[key]=face('f%d_%s_%s'%(k,e,o),e,s.fig.esize,s.fig.glow,o)
            return s.mats[key]
        if k not in s.mats: s.mats[k]=void('v%d'%k) if p['kind']=='void' else ember('e%d'%k,p['c']) if p['kind']=='ember' else hairmat('h%d'%k,p['c'],p['c2'],1. if s.who in('weeper',) else 0.) if p['kind']=='hair' else surf('m%d'%k,p,k,s.who)
        return s.mats[k]
    def add(s,parts,par,i,fuzz=1.0):
        s.box=[]; sk=[p for p in parts if p.get('part')=='skirt']
        for a,b in zip(sk[:-1],sk[1:]): tuck(a,b)
        for k,p in enumerate(parts):
            if p.get('part')=='cuff' and s.who=='keeper': continue
            p.setdefault('kind','ember' if 'fn_glow' in p else 'bone' if lum(p['c'])>110 else 'cloth')
            if p['kind']=='cap': p=dict(p); p['kind']='void'; 
            if p['kind']=='hair':
                X,r=strands(p,s.per,rad=s.rad); m,n=X.shape[:2]; h=bpy.data.hair_curves.new('h'); h.add_curves([n]*m); h.attributes['position'].data.foreach_set('vector',X.astype(np.float32).ravel()); a=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT'); a.data.foreach_set('value',r.astype(np.float32).ravel()); h.materials.append(s.mat(k,p,par,i)); o=bpy.data.objects.new('h',h); s.box.append(X.reshape(-1,3))
            else:
                v,f,u=p['g']; v=np.asarray(v,float)
                if p['kind'] in('cloth','skin','leather') and 'grid' not in p:   # nothing in nature is a perfect tube
                    N=vnormals(v,f); q=u*2*np.pi; d=np.sin(q[:,0]*3+k)*np.sin(q[:,1]*2.3+k*1.7)+.6*np.sin(q[:,0]*5+q[:,1]*4+k*2.1)+.5*np.sin(q[:,1]*7+k); v=v+N*(d*(.0032 if p['kind']=='cloth' else .0018))[:,None]
                me=bpy.data.meshes.new('m'); me.vertices.add(len(v)); me.vertices.foreach_set('co',v.astype(np.float32).ravel()); nf=len(f); me.loops.add(nf*3); me.loops.foreach_set('vertex_index',f.astype(np.int32).ravel()); me.polygons.add(nf); me.polygons.foreach_set('loop_start',np.arange(0,nf*3,3,dtype=np.int32)); me.polygons.foreach_set('use_smooth',np.ones(nf,bool)); uv=me.uv_layers.new(name='UVMap'); w=u.copy(); w[:,1]=1-w[:,1]; uv.data.foreach_set('uv',w[f.ravel()].astype(np.float32).ravel()); me.update(); 
                nn=vnormals(v,f); getattr(s,'sub',0) or me.normals_split_custom_set_from_vertices(nn.astype(np.float32)); me.materials.append(s.mat(k,p,par,i)); o=bpy.data.objects.new('m',me); s.box.append(v)
                if getattr(s,'sub',0): q=o.modifiers.new('s','SUBSURF'); q.render_levels=q.levels=s.sub; q=o.modifiers.new('w','WEIGHTED_NORMAL') if False else None
            s.sc.collection.objects.link(o); s.obs.append(o)
        s.box=np.concatenate(s.box)
    def render(s,path): s.sc.render.filepath=path; bpy.ops.render.render(write_still=True)
def readexr(path):
    import OpenEXR
    with OpenEXR.File(path,separate_channels=True) as f: ch={(q.name() or '')+'|'+k:np.asarray(v.pixels,np.float32) for q in f.parts for k,v in q.channels.items()}
    g=lambda *e: next(ch[k] for k in ch if any(k.endswith(x) for x in e))
    global LASTHAIR
    try: LASTHAIR=g('hair.X','hair.V')
    except StopIteration: LASTHAIR=None
    rgba=np.stack([g('Combined.R'),g('Combined.G'),g('Combined.B'),g('Combined.A')],-1); n=np.stack([g('Normal.X'),g('Normal.Y'),g('Normal.Z')],-1); gl=g('glow.V','glow.X','glow.Value','glow'); return rgba,n,gl
srgb=lambda x: np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-8)**(1/2.4)-.055)

def kuwahara(im,r=2,q=8.):
    """a brush: every point takes the calmest of the quarters round it. Edges stay, small noise melts together"""
    im=im.astype(np.float32); g=im[...,:3].mean(-1); k=r+1; ks=(k,k); out=np.zeros_like(im); W=np.zeros(g.shape,np.float32)
    for ax,ay in((0,0),(r,0),(0,r),(r,r)):
        m=cv2.blur(im,ks,anchor=(ax,ay)); v=np.maximum(cv2.blur(g*g,ks,anchor=(ax,ay))-cv2.blur(g,ks,anchor=(ax,ay))**2,0); w=1/(1e-5+v)**(q/8); out+=m*w[...,None]; W+=w
    return out/W[...,None]
def finish(c,n,gl,view,scale):
    """linear picture -> soft drawing: colour (straight alpha) and normal sheet, at the size of the game"""
    a=c[...,3].clip(0,1); B=view.B; nn=n@B.T; nn[...,2]=np.maximum(nn[...,2],.0); nn/=np.maximum(np.linalg.norm(nn,axis=-1,keepdims=True),1e-6); nn=np.where(a[...,None]>.02,nn,0)
    rgb_=srgb(np.maximum(c[...,:3],0)); rgb_=rgb_/(1+np.maximum(rgb_-.86,0)*.9); k=kuwahara(np.dstack([rgb_,a]),2); e=np.clip(gl*2,0,1)[...,None]; q=np.dstack([rgb_,a]); q=k*.72*(1-e)+q*(.28*(1-e)+e)
    H,W=a.shape; w,h=int(round(W*scale)),int(round(H*scale)); sm=lambda A: cv2.resize(A.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA); pr=sm(q); al=pr[...,3].clip(0,1); col=pr[...,:3]/np.maximum(al,.02)[...,None]; ns=sm(cv2.GaussianBlur(nn.astype(np.float32),(0,0),1.1)); ns/=np.maximum(np.linalg.norm(ns,axis=-1,keepdims=True),1e-6); g=sm(gl)/np.maximum(al,.05)
    al8=(al*255).clip(0,255); col=(col*255).clip(0,255).astype(np.uint8)
    m=(al8>10).astype(np.uint8)      # colour runs past the edge, so filtering never picks up black
    for _ in range(4): b=cv2.blur(col.astype(np.float32)*m[...,None],(3,3)); t=cv2.blur(m.astype(np.float32),(3,3))[...,None]; nm=cv2.dilate(m,np.ones((3,3),np.uint8)); f=(nm==1)&(m==0); col[f]=(b/np.maximum(t,1e-4))[f].clip(0,255).astype(np.uint8); m=nm
    N=np.dstack([ns[...,0]*127.5+127.5,ns[...,1]*127.5+127.5,255*(1-np.clip(g*1.3,0,1))]).clip(0,255).astype(np.uint8); return np.dstack([col,al8.astype(np.uint8)]),N
def bones(mo,i,V,F=None):
    b={}
    if F is not None and getattr(F,'J',None):
        for k,q in F.J.items(): b[k]=[round(float(z),1) for z in V.px(q)]
        for k,bn in(('sh','upperarm_r'),('shl','upperarm_l')): b[k]=[round(float(z),1) for z in V.px(mo.at(bn,i,False)[:3,3])]
    for k,bn,tail in(('neck','neck_01',0),('head','Head',1),('hand','hand_r',1),('handl','hand_l',1),('chest','spine_03',0),('pelvis','pelvis',0),('footl','foot_l',0),('footr','foot_r',0),('skull','Head',0)):
        M=mo.at(bn,i,False); p=M[:3,3]+(M[:3,1]*cast.LEN[BI[bn]] if tail else 0); b[k]=[round(float(q),1) for q in V.px(p)]
    b['face']=[round(float(q),1) for q in V.px(ap(mo.at('Head',i),HC+A3(0,-.05,0)))]; return b
