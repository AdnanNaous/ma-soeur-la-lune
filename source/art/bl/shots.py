"""The films of the game. Every shot is one real place with real light: figures, ground, trees and houses stand in the same scene, and the fog lies between them.
python shots.py NAME [t ...] [w=640 spp=16 out=DIR]   stills for looking;   farm(J,k,n,OUT) renders a share of the frames on the build machines."""
from set3 import *
import resource
import town
SHOTS={}
def film(name,dur):
    def f(c): c.name=name; c.dur=dur; SHOTS[name]=c; return c
    return f
smooth=lambda a,b,x: float(core.sst(a,b,x))
loop=lambda c,t,k=30.,ph=0.: (c,(t*k+ph)%(len(clip(c))-1))
class Shot:
    every=2; cost=1.; fps=24; lens=50; fst=2.8; amb=(.03,.045,.09); expo=1.; blo=.22; gw=320; far=110.; haze=.07; softk=.35; sat=1.; shadow=(.000,.0006,.0022); far0=.6
    def __init__(s,S): s.S=S; s.act={}; s.ev=s.fps; s.build(S)
    def cast(s,n,who,fn,par=None,per=100,rad=.0024,lagk=1.7,deform=None,extra=None): a=Actor(who,per,rad); s.act[n]=(a,Take(a.fig,fn,s.dur+1,24),par or {},lagk,deform,extra)
    def people(s,t):
        for n,(a,mo,par,lagk,deform,extra) in s.act.items():
            i=t*24; p=dict(drag=.03,wave=round((s.dur+1)*.45),lag=lagk); p.update(par(t) if callable(par) else par); a.show(mo,i,p,(lambda P: deform(P,mo,i,t)) if deform else None,extra(mo,i,t) if extra else ())
    def step(s,t): pass
    def post(s,t,c,a,d): raise NotImplementedError
    def beauty(s,t,path=None): s.people(t); s.step(t); return s.S.render((path or '/tmp/f')+'_%d.exr'%os.getpid())
    blood=0.      # radius of a red moon in the picture
    def done(s,t,x):
        if not s.blood: return x
        d=s.moon(t) if callable(getattr(s,'moon',None)) else s.moon; return air.seas(x,s.S.cam,d,s.blood,1-s.white(t) if hasattr(s,'white') else 1.)
    def still(s,t,path=None): return s.done(t,s.post(t,*s.beauty(t,path)))
    def lensonly(s,t): s.S.cam=s.camera(t)      # what post() needs to know for a moment between two pictures
    # the usual way from the picture to the film: sky behind, fog between, light round the lights
    def join(s,t,c,a,d,sky,fog,lights,amb=None,wind=(0,0,0),parts=None,sm=None,after=None):
        cam=s.S.cam; G=air.fog_grid(cam,fog,lights,amb if amb is not None else s.amb,wind,sm if sm is not None else s.S.sm,far=s.far,gw=s.gw,z0=s.far0); ds=s.dsky(cam) if hasattr(s,'dsky') else np.full(d.shape,s.far,np.float32); d=np.where(a<.02,ds,d).astype(np.float32); F,T=air.fog_at(G,d); Fs,Ts=air.fog_at(G,ds); A=a[...,None]; T=T[...,None]; Ts=Ts[...,None]; x=c*T+F*A+(1-A)*(sky*Ts**.45+Fs)
        if parts: 
            dep=np.where(a>.4,d,s.far*3); im=np.zeros_like(x,np.float64); parts(im,cam,dep,G); x=x+im.astype(np.float32)
        if after: x=after(x)
        x=air.soft(x.astype(np.float32),s.softk); x=air.bloom(x,s.blo,haze=s.haze); return air.deepred(air.film(x,s.expo,sat=s.sat,shadow=s.shadow))
def fogcol(G,cam,P):
    """how much light there is at points in the air (for snow and dust)"""
    q=cam.px(P); z=np.linalg.norm(P-cam.C,axis=1); return q,z
def snowfall(cam,t,n,lo,hi,vel,size,col,seed=1,shut=1/110.,sway=.12,focus=8.,fst=2.8,lit=None,blurk=1.):
    def f(im,cam_,dep,G):
        P,R=air.box_flow(n,lo,hi,vel,t,seed,sway); P1,_=air.box_flow(n,lo,hi,vel,t+shut,seed,sway); e=np.linalg.norm(P1-P,axis=1)<.5; sz=size*R.uniform(.5,1.5,n); c=np.asarray(col,float)[None]*R.uniform(.5,1.4,(n,1)); 
        if lit: c=c+lit(P)
        air.motes(im,cam_,P[e],P1[e],sz[e],c[e],dep,focus,fst,blurk)
    return f
def many(*F): return lambda *a: [f(*a) for f in F] and None
def lamp_on(p,col,r=.5): return lambda P: np.asarray(col,float)[None]/((P-np.asarray(p))**2).sum(1,keepdims=True).clip(r*r)
# ------------------------------------------------------------------ the frozen lake, used by several shots
def lake(S,shore=1.6,moon=V(.10,1,.16),patch=.5,seed=0,relief=.30,edge=None,reeds=True,x=(-26,26),fir_n=70,far_y=46.,front=-9.,bankmat=None,holes=(),gap=(0,0),deco=None):
    """bank of snow in front, ice behind it, a wood in the fog on the other side"""
    ed=edge or (lambda x: shore+.9*fbm(x,x*0+3.1,.35,seed+1,3)*2+.25*np.sin(x*1.3+seed))
    def h(x,y):
        e=ed(x); u=np.clip((e-y)/2.2,0,1); b=-.42+.42*u*u*(3-2*u); return b+relief*u**.7*(fbm(x,y,.5,seed,4)*.9+.10*fbm(x,y,2.6,seed+5,3))
    S.h0=h
    if deco: h=deco(h)
    S.h=h; S.edge=ed; terrain(h,x[0],x[1],front,shore+4,420,330,bankmat or snowmat(),py=1.25); ice=mesh(*plane(-70,70,shore-3,90,-.30),icemat(patch,seed=seed)); 
    R=np.random.RandomState(seed+9); L=[fir(k+1,8.5+k,link=False,dense=.55) for k in range(3)]; S.firs=L
    for i in range(fir_n):
        u=R.uniform(-1,1); y=far_y+R.uniform(0,16)+6*u*u; k=R.uniform(.7,1.55)*(1-.55*math.exp(-((u*44-gap[0])/max(gap[1],.01))**2) if gap[1] else 1); 
        for me in L[i%3]: put(me,(u*44,y,-.5+1.2*abs(u)),R.uniform(0,360),k)
    fb=terrain(lambda X,Y: -.55+1.4*np.clip((Y-far_y+4)/8,0,1)+.5*fbm(X,Y,.3,seed+3),-75,75,far_y-7,far_y+30,120,40,snowmat())
    if reeds:
        D=lambda x,y: np.clip(1.2-np.abs(y-ed(x)+.35)/.75,0,1)*np.clip(.15+1.6*fbm(x,y,.55,seed+7,3)+.25,0,1); P=scatter(h,x[0]*.6,x[1]*.6,shore-3,shore+2.5,26000,seed+2,D); X,r,hh,ph=tuft(P,1.0,.0042,seed+3,8,.32); o=curves(X,r,blade('reed',(.055,.046,.036),(.21,.18,.14),.55)); S.wind.add(o,X,hh,ph,.55)
    return h
def plane(x0,x1,y0,y1,z,nx=2,ny=2):
    x=np.linspace(x0,x1,nx); y=np.linspace(y0,y1,ny); X,Y=np.meshgrid(x,y); j,i=np.meshgrid(np.arange(ny-1),np.arange(nx-1),indexing='ij'); a=(j*nx+i).ravel(); return np.stack([X,Y,np.full_like(X,z)],-1).reshape(-1,3),np.stack([a,a+1,a+nx+1,a+nx],-1)
def grass(S,h,x0,x1,y0,y1,n,hgt=.22,seed=1,dens=None,snow=.75,r=.0030,col=((.045,.045,.035),(.17,.16,.12)),lean=.5,wind=.6,name='grass'):
    P=scatter(h,x0,x1,y0,y1,n,seed,dens or (lambda x,y: np.clip(.1+1.9*fbm(x,y,.9,seed+7,3)+.2,0,1))); X,r_,hh,ph=tuft(P,hgt,r,seed,7,lean); o=curves(X,r_,blade(name,*col,snow)); S.wind.add(o,X,hh,ph,wind); return o
def tail(mo,i,t,side=.05,L=.75,w=.055,wind=V(1,.2,0),k=1.,bone='spine_03',off=V(.05,.06,1.46),amp=.10,freq=1.1,n=26,hang=.6,ph=0.,c=RED,z=0.,over=0.):
    """the loose end of the scarf: hangs, and the wind takes it"""
    M=mo.at(bone,i); p=ap(M,off); u=np.linspace(0,1,n); d=unit(np.asarray(wind,float)); q=np.zeros((n,3)); g=.7+.3*math.sin(t*1.3+ph)+.15*math.sin(t*3.7+ph); a=np.clip(k*g,0,2.2); drop=1/(1+a*a*.9); S_=unit(V(-d[1],d[0],0))
    P=p+np.outer(u*L*a/math.sqrt(1+a*a),d)+np.outer(-u*L*math.sqrt(max(0,1-min(.98,a*a/(1+a*a))))*(.55+.45*u),V(0,0,1)); w1=np.sin(u*7-t*freq*6.28+ph)*amp*u*min(1,a+.25); P=P+np.outer(w1,V(0,0,1))+np.outer(np.cos(u*5.2-t*freq*5+ph)*amp*.8*u*min(1,a+.2),S_)+V(0,0,z)
    if over: bk=unit(M[:3,:3]@V(0,1,0)*V(1,1,0)); P=P+np.outer(over*np.minimum(1,u*3.2)**.6,bk)
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); tw=.8*np.sin(u*4-t*2.1+ph)+.5*u; A=np.cross(T,V(0,0,1)); A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),.05); B=np.cross(T,A); X=[]
    for s_ in np.linspace(-1,1,9): X.append(P+(A*np.sin(tw)[:,None]+B*np.cos(tw)[:,None])*(s_*w*(1+.25*u+.12*np.sin(u*19)))[:,None]+(A*np.cos(tw)[:,None]-B*np.sin(tw)[:,None])*(.012*np.cos(s_*5+u*6))[:,None])
    X=np.stack(X,1); X2=np.concatenate([X,(X+(A*np.cos(tw)[:,None]-B*np.sin(tw)[:,None])[:,None]*.007)[:,::-1]],1); v,f,uv=core.sheet(X2,True); return dict(g=(v,f,uv[:,::-1].copy()),c=c,kind='cloth',part='scarf')
def hand_to(mo_at,who): pass
WHITE=(1.,1.,1.04); COLD=(.60,.74,1.0); RED_=(1.,.13,.07); WARM=(1.,.52,.20)
# ------------------------------------------------------------------ the quarrel
@film('s_quarrel',15.5)
class Quarrel(Shot):
    """white moon over the ice. She holds the letter; the elder one reaches out; paper flies; she turns away and runs into the fog"""
    moon=unit(V(.030,1,.150)); lens=46; fst=2.2; expo=1.0
    def build(s,S):
        h=lake(S,2.3,s.moon,.45,3,gap=(1.4,8.)); s.h=h; S.world((.05,.075,.15),1.,s.moon,(.75,.85,1.),2.6)
        S.sun(unit(V(.12,1,.42)),2.3,(.72,.84,1.),1.6,'moon'); S.only(S.sun(unit(V(.30,1,.62)),9.,(.74,.86,1.),5.)); S.only(S.sun(unit(V(-.9,.75,.45)),3.6,(.62,.76,1.),8.)); S.area((-5,-6,4.2),(0,0,1),130,(.50,.64,1.),3.5); S.only(S.area((-2.2,-5.6,2.6),(0,0,1.1),75,(.72,.80,1.),2.5))
        T=tree(5,8.6,.27,.16,4,1.1); [setattr(o,'matrix_world',M4((-4.1,2.9,float(h(np.array(-4.1),np.array(2.9)))-.1),35)) for o in T]; T=tree(12,8.,.22,-.22,4,1.1); [setattr(o,'location',(5.6,6.6,-.4)) for o in T]; [setattr(o,'location',(-9.,12.,-.4)) for o in tree(8,9.5,.3,.05,4)]
        for x,y,k,i in((-7.4,7.5,.62,0),(-6.1,9.6,.8,1),(8.6,11.,.9,2),(7.2,9.2,.5,0),(-12,17,1.1,2),(12.5,18,1.2,1),(-3.4,30,1.,0),(6,33,1.1,1)):
            for me in S.firs[i]: put(me,(x,y,-.45),x*77%360,k)
        for i,(x,y,k) in enumerate(((-2.2,1.3,.55),(2.9,1.9,.7),(3.5,1.55,.4),(-5.2,.2,.9),(4.6,-.9,.5))): r=model('rock_moss_set_02'); put(r[i%len(r)],(x,y,float(h(np.array(x),np.array(y)))-.08),i*70,k,cen=True)
        grass(S,h,-8,8,-5.4,2.2,42000,.27,2); grass(S,h,-3.4,3.4,-4.6,-2.9,3400,.50,5,lambda x,y: np.clip(.25+2.2*fbm(x,y,1.3,4,3),0,1)*(np.abs(x)>.7),name='grass'); grass(S,h,-1.7,1.9,-.75,.8,2600,.24,6,lambda x,y: np.exp(-((np.abs(x)-.85)**2+(y+.1)**2)/.12))
        gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y))))
        def reach(m,t):   # the hand that wants to hold her
            a=key(t,(2.9,0),(4.6,1),(7.0,1),(7.5,.55),(9.4,.55),(10.6,1),(14,.8)); M=m[BI['spine_03']]@core.IREST[BI['spine_03']]
            if a>.01: ik(m,'l',ap(M,A3(.10,-.50+.05*(1-a),1.34+.02*math.sin(t*2.1))),M[:3,:3]@A3(.6,.35,-.6),a)
            b=key(t,(6.9,0),(7.4,1),(9.2,.2),(10.4,0)); 
            if b>.01: ik(m,'r',ap(M,A3(-.14,-.26,1.40)),M[:3,:3]@A3(-.7,.2,-.4),b)
        def big(t):
            st=key(t,(3.2,0),(4.2,1),(5.0,0)); st2=key(t,(10.4,0),(11.2,1),(12.4,1),(13.,0)); w=max(st,st2); x=key(t,(3.2,-.92),(5.0,-.74),(7.0,-.74),(7.7,-.84),(10.4,-.84),(13,-.30)); yw=key(t,(0,52),(10.2,50),(12,84),(15,96)); 
            return dict(L=[(*loop('Idle_Loop',t,22),1-w),(*loop('Walk_Loop',t,24),w)],at=(x,-.05,gz(x,-.05)-.05),yaw=yw,lean=key(t,(0,2),(3,2),(4.6,9),(7,9),(7.5,-6),(9,2),(11,8),(15,7)),pitch=key(t,(0,-4),(3,-6),(6.8,-10),(7.4,-16),(9.5,-6),(15,-8)),hyaw=key(t,(0,-6),(10,-8),(15,0)),mods=lambda m: reach(m,t))
        def letter(m,t):
            M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; a=key(t,(6.6,1),(7.05,1),(7.5,0)); b=key(t,(6.6,0),(6.95,1),(7.3,1),(8.2,0)); sh=.006*math.sin(t*31)*key(t,(4,0),(6,1),(7,1)); o=.055+.32*b
            w=max(a,b); up=.04*b
            if w>.01: ik(m,'r',ap(M,A3(-o,-.30-.12*b,1.24+up+sh)),M[:3,:3]@A3(-.8,.3,-.55),w); ik(m,'l',ap(M,A3(o,-.30-.12*b,1.24+up-sh)),M[:3,:3]@A3(.8,.3,-.55),w)
            f=key(t,(8.1,0),(8.9,1),(10.3,1),(10.9,0))      # hands before the face
            if f>.01: ik(m,'r',ap(M,A3(-.050,-.20,1.55)),M[:3,:3]@A3(-.8,-.1,-.6),f); ik(m,'l',ap(M,A3(.050,-.205,1.53)),M[:3,:3]@A3(.8,-.1,-.6),f)
        def small(t):
            x=key(t,(0,.80),(6.9,.80),(7.4,.90),(8.4,.98),(9.4,1.02)); y=-.02; yw=float(key(t,(7.9,-54),(8.9,18),(10.0,30),(10.9,172))); run=smooth(10.1,10.9,t); st=max(0,1-abs(t-8.4)/.65); 
            if t>10.1: u=t-10.1; q=1.15*u*u/(1+.42*u); x+=.20*q; y+=.98*q; pass
            cry=key(t,(8.2,0),(9.4,1),(10.2,1),(10.8,0)); z=gz(x,y) if y<2.6 else -.30; z=max(z,-.30)
            return dict(L=[(*loop('Idle_Loop',t,26,9),(1-run)*(1-st)),(*loop('Walk_Loop',t,30),(1-run)*st),(*loop('Jog_Fwd_Loop',t,27),run)],at=(x,y,z-.05),yaw=yw,lean=key(t,(0,0),(5,4),(6.8,6),(7.05,-9),(7.7,8),(9.2,17),(10.2,15),(11,13)),pitch=key(t,(0,14),(2.2,8),(3.2,-8),(6.6,-4),(7.05,-14),(8.2,4),(9.0,16),(10.2,12),(11,0)),hyaw=key(t,(0,8),(8,6),(9,0)),mods=lambda m: letter(m,t))
        gust=lambda t: .35+.75*key(t,(6.8,0),(7.4,1),(10,.6),(15,.35)); s.gust=gust
        s.cast('m','margaux',big,lambda t: dict(drag=.10+.16*gust(t),eyes=.18 if (t%4.3)<.12 else 1.,amp=1.5),extra=lambda mo,i,t:[tail(mo,i,t,k=gust(t)*1.25,wind=V(-.92,.40,.05),L=.95,off=V(.05,.105,1.485),over=.13),tail(mo,i,t,k=gust(t)*1.05,wind=V(-.92,.40,0),L=.66,ph=1.7,off=V(.00,.11,1.475),over=.12)])
        s.cast('e','elodie',small,lambda t: dict(drag=.08+.15*gust(t),eyes=.1 if (t%3.1)<.12 else key(t,(6.8,1),(8.6,.55),(9.4,.3)),amp=1.4))
        s.sheet=None; R=np.random.RandomState(3); s.bits=[]; mt=paper()
        for k in range(26): a=R.uniform(.018,.045,2); v=np.array([[-1,-1,0],[1,-.8,.0],[.9,1,0],[-.85,.8,0]])*np.array([a[0]*1.2,a[1]*1.5,1])+R.uniform(-.006,.006,(4,3))*V(1,1,0); G=grid4(v,5,.010*R.uniform(-1,1)); s.bits.append((mesh(*G,mt,name='bit',uv=np.stack([G[0][:,0]*8+R.uniform(),G[0][:,1]*8+R.uniform()],1)),R.uniform(-1,1,12),R.uniform(0,1)))
        G=grid4(np.array([[-.085,-.12,0],[.085,-.12,0],[.085,.12,0],[-.085,.12,0]]),9,.016); s.page=mesh(*G,mt,name='page',uv=(G[0][:,:2]/.24+.5))
        S.lens(s.camera(0),7.4,s.fst); s.people(0); S.sm=[S.shade(unit(V(.10,1,.30)),(0,4,3),34,70,768)]
    def camera(s,t): u=core.sst(0,1,t/16.); return Cam((-.40+.46*u,-6.35+1.05*u,.98+.10*u),(.0+.10*u,0,1.13+.04*u),s.lens,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; cam=s.camera(t); foc=np.linalg.norm(V(0,0,1.1)-cam.C); S.lens(cam,foc,s.fst); S.wind.blow(t,(-1,.35),.55+.6*s.gust(t)); a,mo=s.act['e'][:2]; i=t*24; H=(mo.pos('hand_r',i)+mo.pos('hand_l',i))/2; Hr,Hl=mo.pos('middle_01_r',i),mo.pos('middle_01_l',i); f=-mo.at('spine_03',i,False)[:3,:3]@V(0,0,0); Rf=mo.at('spine_03',i)[:3,:3]; fw=unit(Rf@V(0,-1,0)); 
        hide=t>7.0; s.page.hide_render=hide
        if not hide: x=unit(Hl-Hr); up=unit(V(0,0,1)*.80-fw*.55); y=unit(up-x*(up@x)); z=np.cross(x,y); M=np.eye(4); M[:3,0],M[:3,1],M[:3,2]=x,y,z; M[:3,3]=(Hr+Hl)/2+y*.085+fw*.02; s.page.matrix_world=mathutils.Matrix(M.tolist())
        i7=7.0*24; src=(mo.pos('middle_01_r',i7)+mo.pos('middle_01_l',i7))/2
        for k,(o,r,w) in enumerate(s.bits):
            u=t-7.0-.05*w; o.hide_render=u<=0
            if u<=0: continue
            v=V(-.55+.8*r[0],-.35+.55*r[1],1.15+.55*r[2]); air_=1.6; wv=V(-1.25-.5*r[3],.35+.3*r[4],-.42-.18*r[5]); p=src+V(r[6]*.05,r[7]*.05,.04)+(v-wv)*(1-math.exp(-air_*u))/air_+wv*u+V(math.sin(u*4.1+r[8]*6)*.10,math.cos(u*3.3+r[9]*6)*.10,math.sin(u*5.2+r[10]*6)*.05)*min(1,u); g=max(float(s.h(np.array(p[0]),np.array(p[1]))),-.30)+.012; land=p[2]<g; p[2]=max(p[2],g); e=mathutils.Euler((r[8]*3+u*(4+3*r[9]),r[10]*3+u*(3+3*r[11]),r[0]*3+u*2)) if not land else mathutils.Euler((r[8]*.3,r[9]*.3,r[0]*3)); o.matrix_world=mathutils.Matrix.Translation(p)@e.to_matrix().to_4x4()
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(-.35,.10,-.02)*t; sky=air.sky(cam,(.010,.017,.045),(.075,.105,.19),s.moon,(.92,.97,1.06),4.4,.50,.75,(.06,.085,.17),t,1.,.2,moonk=2.1)
        L=[air.light_moon(s.moon,V(.50,.64,.95)*.50,.92,.80,0),air.light_moon(unit(V(.1,1,.3)),V(.10,.15,.27),.72,.45,0)]
        fog=[air.fog_row(.011,0,12,.35,9,9.),air.fog_row(.075,-.35,.70,.95,3.2,5.),air.fog_row(.022,-.3,3.0,.85,7,11.)]
        fl=many(snowfall(cam,t,2600,(-7,-6.6,-.4),(7,9,5),(-.75,.15,-.55),.0045,(1.3,1.55,1.9),1,focus=6.),snowfall(cam,t,160,(-3,-6.9,-.4),(3,-3,3),(-.75,.15,-.55),.0045,(.22,.27,.36),2,focus=6.,blurk=.7))
        return s.join(t,c,a,d,sky,fog,L,(.007,.012,.028),w,fl)
def grid4(q,n,bow):
    u=np.linspace(0,1,n); U,W=np.meshgrid(u,u); P=(q[0]*(1-U)[...,None]+q[1]*U[...,None])*(1-W)[...,None]+(q[3]*(1-U)[...,None]+q[2]*U[...,None])*W[...,None]; P[...,2]+=bow*np.sin(U*np.pi*1.2+.3)+bow*.6*np.sin(W*np.pi*1.7); j,i=np.meshgrid(np.arange(n-1),np.arange(n-1),indexing='ij'); a=(j*n+i).ravel(); return P.reshape(-1,3),np.stack([a,a+1,a+n+1,a+n],-1)
def paper():
    """a letter: brown at the edge, thin enough for the moon"""
    im=np.ones((256,256,4),np.float32); im[...,:3]=lin((214,204,184)); R=np.random.RandomState(2)
    for j in range(22,240,17):
        x=22
        while x<232: w=R.randint(6,26); cv2.line(im,(x,j+R.randint(-1,2)),(min(234,x+w),j+R.randint(-1,2)),(.02,.025,.06,1),2,cv2.LINE_AA); x+=w+R.randint(5,9)
    n=noise(256,256,30,30,4)[...,None]; im[...,:3]*=(1+.10*n).clip(.6,1.2); t=newmat('paper'); g=t.n('ShaderNodeTexCoord'); i=t.n('ShaderNodeTexImage',{'Vector':g.outputs['UV']},image=image('paper_c',im)); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':i.outputs[0],'Roughness':.8}); r=t.n('ShaderNodeBsdfTranslucent',{'Color':i.outputs[0]}); m=t.n('ShaderNodeMixShader',{0:.45,1:b.outputs[0],2:r.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':m.outputs[0]}); return t.m
# ------------------------------------------------------------------ the funeral
@film('s_grave',15.5)
class Grave(Shot):
    """nine rings of the bell. Everybody looks down. The scarf moves on the cross. At the end they all look up at us"""
    moon=unit(V(-.016,1,.205)); lens=40; fst=2.6; amb=(.012,.019,.042); blood=4.7
    ring=[(-1.78,.95,'watchman',58,0),(-1.32,1.75,'corbeau',34,2),(2.14,1.55,'watchman',-42,4),(2.25,.62,'bastien',-66,6),(-2.55,.05,'bastien',84,1),(2.65,-.05,'watchman',-88,5)]
    near=[(-1.95,-3.10,'watchman',152,3),(2.02,-2.75,'watchman',-150,7)]
    def build(s,S):
        def h(x,y): r=np.hypot(x,(y-.15)*1.0); hill=.55*np.exp(-(x*x+(y-.6)**2)/16.)-.05*np.abs(x)*.2; m=.17*np.exp(-((x/.42)**2+((y+.45)/.78)**2)**1.6); return hill+m+.10*fbm(x,y,.7,5,4)+.05*fbm(x,y,2.6,8,3)
        s.ax,s.ay=0.,2.05; h0=h; s.kids=((-3.55,3.9,20,.95),(3.75,4.6,-16,1.),(-1.75,7.2,8,1.05),(5.6,8.4,-20,.95),(-6.2,8.8,18,1.)); R=np.random.RandomState(8); s.old=[]
        for i in range(44):
            x=R.uniform(-13,13); y=R.uniform(2.9,20) if i>9 else R.uniform(-1.2,3)
            if abs(x)<3.0 and y<5.4 or abs(x)<1.3 and y<10 or any((x-a)**2+(y-b)**2<1.6 for a,b,*_ in s.kids) or any((x-a)**2+(y-b)**2<.9 for a,b,*_ in s.old): continue
            s.old.append((x,y,i,R.uniform(-22,22),R.uniform(.78,1.12),R.uniform(-5,5),R.uniform(-6,6)))
        h=town.drift(h0,[(s.ax,s.ay,.52,.16)]+[(x,y+.05,.33*k,.15) for x,y,_,k in s.kids]+[(x,y,.30,.13) for x,y,*_ in s.old]); s.h=h; gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y)))); g0=lambda x,y: float(h0(np.array(float(x)),np.array(float(y)))); s.gz=gz; terrain(h,-24,24,-9,40,520,430,snowmat(),py=1.4)
        md=lambda x,y: ((x/.46)**2+((y+.40)/.80)**2)+.30*fbm(x,y,2.6,3,3); terrain(lambda x,y: h(x,y)+.05-.16*np.clip(md(x,y)-.35,0,1.2)+.035*fbm(x,y,9.,4,3)*np.clip(1.4-md(x,y),0,1),-.85,.85,-1.6,.75,150,190,pbr('forrest_ground_01',2.4,(.34,.27,.26),.55,.95,1.2,.30,9.,dist=.03))
        R=np.random.RandomState(5); cl=MB()
        for k in range(70): x,y=R.normal(0,.33),R.normal(-.42,.45); u=R.uniform(.012,.05); q=core.ball((x,y,gz(x,y)+.03),(u,u*R.uniform(.7,1.2),u*.7),None,8,6); cl.add(q[0]+R.normal(0,u*.18,q[0].shape),np.concatenate([q[1],q[1][:,2:]],1))
        cl.obj(pbr('forrest_ground_01',2.4,(.30,.24,.24),.55,.95,1.2,.12,9.,dist=.03)); sp=town.Kit(); sp['wood'].tube([(0,0,-.1),(.02,0,1.15)],.017,8); sp['wood'].box((.022,0,1.16),(.15,.03,.03)); sp['iron'].box((0,0,.05),(.20,.02,.30),None,.004); [setattr(o,'matrix_world',M4((-.62,-.25,gz(-.62,-.25)),20,1.,-9,-13)) for o in sp.out(link=True)]
        M,red=town.setangel(h0,s.ax,s.ay,0,.94,'weep','AUBERT',.13); s.scw=ap(M,red[0][0]),red[0][1],red[0][2]; s.neck=ap(M,red[1][0][:18].mean(0)); [town.setangel(h0,x,y,rz,k,'pray','',.12,(-1.2 if x<0 else 1.6)) for x,y,rz,k in s.kids]
        for x,y,i,rz,k,rx,ry in s.old: [put(me,(x,y,g0(x,y)-.10),rz,k,rx,ry) for me in town.oldstone(i,i%7)]
        for j,(x,y,H,r,l,sd) in enumerate(((-6.2,5.6,9.5,.33,.14,21),(6.6,6.6,9.,.30,-.18,33),(-10.5,12,10.,.3,.05,8),(11.2,13.5,10.,.3,-.04,14),(3.9,15,8.,.22,.1,27))): [setattr(o,'location',(x,y,gz(x,y)-.1)) for o in tree(sd,H,r,l,4,1.1)]
        F=[fir(k+1,8.5+k,link=False,dense=.5) for k in range(3)]
        for i in range(46):
            x=R.uniform(-34,34); y=R.uniform(24,44); k=R.uniform(.7,1.35)*(1-.60*math.exp(-(x/9.)**2))
            for me in F[i%3]: put(me,(x,y,-.6),R.uniform(0,360),k)
        town.picket(h,-16,-2.1,lambda x: 7.6+.03*x*x*.3,90,1); town.picket(h,2.1,16,lambda x: 7.6+.03*x*x*.3,90,2)
        grass(S,h,-9,9,-6.5,9,15000,.24,2,snow=.6); grass(S,h,-4.5,4.5,-6.6,-4.2,2400,.5,5,lambda x,y: np.clip(.25+2.2*fbm(x,y,1.3,4,3),0,1)*(np.abs(x)>.5),name='grass')
        S.world((.045,.065,.125),1.,s.moon,(1.,.25,.15),1.2); S.sun(unit(V(-.22,1,.48)),2.0,(.60,.72,1.),2.2,'moon'); S.sun(unit(V(.05,1,.24)),.55,(1.,.22,.13),5.,'red'); S.area((-5,-7,5.),(0,0,1),100,(.50,.64,1.),4.); S.only(S.sun(unit(V(-.3,1,.65)),7.,(.62,.74,1.),5.)); S.only(S.sun(unit(V(.8,.8,.3)),2.2,(1.,.36,.24),6.)); S.only(S.area((-2.6,-3.2,3.4),(0,2.,2.),92,(.62,.74,1.),1.6)); S.only(S.point((.1,.2,.75),16,(1.,.50,.18),.25))
        s.lamps=[]
        for (x,y,sx) in((-.86,-.10,1),(.92,.22,-1)): z=gz(x,y); town.lantern((x,y,z+.41),1.,30,rz=20*sx); s.lamps.append(V(x,y,z+.12))
        def mourner(i,x,y,who,yaw,ph,nearby=False):
            hold=who!='corbeau' and i in(0,3,5)
            def mods(m,t,hold=hold):
                M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; b=.006*math.sin(t*1.7+ph)
                if hold: ik(m,'r',ap(M,A3(-.20,-.24,1.06+b)),M[:3,:3]@A3(-.6,.6,-.4),1); ik(m,'l',ap(M,A3(-.02,-.20,1.04+b)),M[:3,:3]@A3(.8,.4,-.5),1)
                else: ik(m,'r',ap(M,A3(-.045,-.205,1.05+b)),M[:3,:3]@A3(-.8,.45,-.4),1); ik(m,'l',ap(M,A3(.045,-.215,1.07+b)),M[:3,:3]@A3(.8,.45,-.4),1)
            up=lambda t: key(t,(8.7+.22*i,0),(10.6+.22*i,1)); q=0. if nearby else 1.
            tg=math.degrees(math.atan2(.1-x,5.6+y)) # where we are
            def f(t): 
                u=up(t)*q; dy=((tg-yaw+180)%360)-180; return dict(L=[('Idle_Loop',(12+2.5*math.sin(t*1.25+ph))%60,1)],at=(x,y,gz(x,y)-.05),yaw=yaw,lean=3+.6*math.sin(t*1.25+ph)-1.5*u,pitch=30-34*u,hyaw=dy*.62*u,twist=dy*.22*u,side=.3*math.sin(t*.5+ph),mods=lambda m: mods(m,t))
            return f,up
        for i,(x,y,w,yaw,ph) in enumerate(s.ring+s.near):
            f,up=mourner(i,x,y,w,yaw,ph,i>=len(s.ring)); a=Actor(w,80); a.fig.esize*=1.0; s.act['p%d'%i]=(a,Take(a.fig,f,s.dur+1,24),(lambda t,up=up,i=i: dict(drag=.05,eyes=(.42+.58*up(t))*(0. if i>=len(s.ring) else 1.) if not (4.2+i*.3<t<4.4+i*.3) else .05,amp=.7)),1.5,None,None)
        s.held=[]
        for i in(0,3,5): L=town.lantern((0,0,0),.92,26); s.held.append((i,L))
        def child(m,t): M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; j=.008*math.sin(t*9)*max(0,math.sin(t*1.1)); ik(m,'r',ap(M,A3(-.045,-.19,1.47+j)),M[:3,:3]@A3(-.8,-.1,-.6),1); ik(m,'l',ap(M,A3(.045,-.195,1.45+j)),M[:3,:3]@A3(.8,-.1,-.6),1)
        ex,ey=1.36,1.75; s.ep=(ex,ey); s.cast('e','elodie',lambda t: dict(L=[(*loop('Idle_Loop',t,24),1)],at=(ex,ey,gz(ex,ey)-.04),yaw=-24,lean=9+1.6*math.sin(t*3.1)*max(0,math.sin(t*1.1)),pitch=16-10*key(t,(7.2,0),(8.6,1)),hyaw=3,mods=lambda m: child(m,t)),lambda t: dict(drag=.07,eyes=key(t,(6.6,.25),(8.0,.8)),amp=1.2))
        s.bone=Actor('margaux',10); m0=Take(s.bone.fig,lambda t: dict(L=[('Idle_Loop',0,1)]),1,24); s.m0=m0
        S.lens(s.camera(0),5.5,s.fst); s.people(0); s.step(0); S.sm=[S.shade(unit(V(.02,1,.34)),(0,3,3),30,70,768)]
    def camera(s,t): u=core.sst(0,1,t/15.); v=core.sst(8.,13.5,t); return Cam((.55-.42*u,-6.9+1.2*u+.4*v,1.22+.06*u),(.04,.9,1.66+.06*u+.06*v),s.lens+2.5*v,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; cam=s.camera(t); f=np.linalg.norm(V(0,1.4,1.4)-cam.C); S.lens(cam,f,s.fst); S.wind.blow(t,(-1,.2),.5); i=t*24; fl=1+.10*math.sin(t*11)+.07*math.sin(t*17.3+1); s.fl=fl; s.hl=[]
        for k,(j,L) in enumerate(s.held):
            mo=s.act['p%d'%j][1]; p=mo.pos('middle_01_r',i)+V(0,0,-.03); sw=2.5*math.sin(t*1.5+k); 
            for o in L: o.matrix_world=M4(p,30*k,1.,sw,sw*.6)
            s.hl.append(p+V(0,0,-.27))
        # the red scarf round the cross
        if hasattr(s,'sc'): 
            for o in s.sc: d=o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
        w=V(-1,-.22,.05); g=.50+.22*math.sin(t*.9)+.22*key(t,(8.5,0),(10,1)); P=[ribbon(s.neck,t,1.05,.068,w,g),ribbon(s.neck+V(.03,.01,-.02),t,.74,.058,w,g*.8,2.1)]
        s.sc=[mesh(*q['g'][:2],None,q['g'][2],True,'scarf') for q in P]
        if not hasattr(s,'smat'): s.smat=surf('scarfm',dict(c=RED,kind='cloth',part='scarf'),3,'margaux')
        for o in s.sc: o.data.materials.append(s.smat)
        if not hasattr(s,'wound'): s.wound=mesh(s.scw[0],s.scw[1],s.smat,s.scw[2],True,'wound')
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(-.22,.06,-.01)*t; sky=air.sky(cam,(.008,.012,.032),(.050,.060,.115),s.moon,V(1.,.085,.040),4.7,.20,.55,(.036,.048,.10),t,.8,.55,drift=.003,moonk=1.25)
        L=[air.light_moon(s.moon,V(.80,.10,.06)*.24,.95,.90,0),air.light_moon(unit(V(-.2,1,.4)),V(.085,.13,.25),.70,.45,0)]+[air.light_point(p,V(1.,.46,.15)*.055*s.fl,.02) for p in s.lamps+s.hl]
        fog=[air.fog_row(.011,0,14,.35,9,9.),air.fog_row(.085,.1,.70,.95,3.0,4.),air.fog_row(.022,0,3.0,.85,7,10.)]
        lit=lambda P: sum(V(1.,.46,.15)*.35/((P-p)**2).sum(1,keepdims=True).clip(.06) for p in s.lamps+s.hl)
        fl=many(snowfall(cam,t,1900,(-7,-6.2,0),(7,9,5),(-.30,.05,-.42),.0045,(.75,.9,1.2),1,focus=5.8,lit=lit),snowfall(cam,t,300,(-3,-6.5,0),(3,-3,3),(-.30,.05,-.42),.0045,(.22,.27,.4),2,focus=5.8,blurk=.8))
        return s.join(t,c,a,d,sky,fog,L,(.007,.011,.026),w,fl)
def ribbon(p,t,L,w,wind,k,ph=0.,n=30):
    """a free end of cloth from a fixed point"""
    class F: 
        def at(s,b,i): return np.eye(4)
    return tail(F(),0,t,L=L,w=w,wind=wind,k=k,off=p,ph=ph,n=n)
def knot(p,t,r=.105,turns=2.2):
    """the scarf wound round the beam and tied"""
    n=90; u=np.linspace(0,1,n); a=u*2*np.pi*turns; P=np.stack([p[0]+(.16-.32*u)*.55+np.sin(a)*.012,p[1]+np.cos(a)*r*.86,p[2]+np.sin(a)*r*1.05],1); k=np.linspace(0,2*np.pi,18,endpoint=False); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); O=P-np.array([1,0,0])*(P[:,:1])-np.array([0,p[1],p[2]]); O/=np.linalg.norm(O,axis=1,keepdims=True); U=np.cross(T,O); q=1+.14*np.sin(k*5+a[:,None]*1.7); X=P[:,None]+(q*.052)[...,None]*np.cos(k)[None,:,None]*U[:,None]+(q*.022)[...,None]*np.sin(k)[None,:,None]*O[:,None]; v,f,uv=core.sheet(X,True); return dict(g=(v,f,uv[:,::-1].copy()))
# ------------------------------------------------------------------ running
def save(p,x,q=95): cv2.imwrite(p,(x[...,::-1]*255+.5).clip(0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,q])
def farm(J,k,n,OUT):
    """J: shots, res, fps, spp; or test: {"name":[t,...]}"""
    import shots3,shots4
    W,H=J.get('res',[1280,720]); fps=J.get('fps',24); todo=[]
    if 'places' in J: import places; return places.farm(J,k,n,OUT)
    if 'test' in J: todo=[(a,t,None) for a,T in J['test'].items() for t in T]
    else:
        return reel(J,k,n,OUT)
    if J.get('w'): n=min(n,len(todo))
    # frames that follow each other go to the same machine
    me=todo[k::n] if 'test' in J else todo[len(todo)*k//n:len(todo)*(k+1)//n]; cur=None; sh=None
    for a,t,i in me:
        t0=time.time()
        if a!=cur: sh=SHOTS[a](Scene(W,H,J.get('spp',48))); cur=a; print(a,'set',round(time.time()-t0,1),'s',flush=True); t0=time.time()
        x=sh.still(t,OUT+'/tmp'); print('render',round(sh.S.tr,1),flush=True); mem=resource.getrusage(resource.RUSAGE_SELF).ru_maxrss/1048576; nm=f'{OUT}/{a}.{i:04d}.jpg' if i is not None else f'{OUT}/{a}.t{t:05.2f}.jpg'; save(nm,x,96); print(nm,round(time.time()-t0,1),'s',round(mem,1),'GB',flush=True)
def halfway(A,B,u=.5):
    """the picture between two pictures: every point is carried along its own path (forward and backward), then both are laid together"""
    def g(q): c,a,d=q; x=np.maximum(c+(1-a[...,None])*.12,0); x=x.max(-1); return (255*(x/(x+.18))).clip(0,255).astype(np.uint8)
    f=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); f.setFinestScale(0); ga,gb=g(A),g(B); F=f.calc(ga,gb,None); G=f.calc(gb,ga,None); H,W=ga.shape; Y,X=np.mgrid[0:H,0:W].astype(np.float32)
    w=lambda q,V_,k: [cv2.remap(z,X-V_[...,0]*k,Y-V_[...,1]*k,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE) for z in q]
    a=w(A,F,u); b=w(B,G,1-u); e=np.abs(a[0]-b[0]).max(-1); e=cv2.GaussianBlur(e,(0,0),2); k=np.full((H,W),1-u,np.float32); return [a[j]*(k[...,None] if a[j].ndim==3 else k)+b[j]*((1-k)[...,None] if a[j].ndim==3 else 1-k) for j in range(3)]
def reel(J,k,n,OUT):
    """whole films: Blender draws every second picture, the one between is carried over; fog, snow and light are calculated for every single one"""
    W,H=J.get('res',[1280,720]); fps=24; todo=[]
    for a in J['shots']: st=J.get('step',SHOTS[a].every); N=int(round(SHOTS[a].dur*fps))//st*st; r=J.get('range',{}).get(a,[0,N]); todo+=[(a,i) for i in range(r[0],r[1],st)]
    w=[SHOTS[a].cost for a,_ in todo]; c=np.cumsum(w)/sum(w); me=[q for q,v in zip(todo,c) if k<=(v-1e-9)*n<k+1]; cur=None; last=None
    for z,(a,i) in enumerate(me):
        t0=time.time(); st=J.get('step',SHOTS[a].every)
        if a!=cur: sh=SHOTS[a](Scene(W,H,J.get('spp',24))); cur=a; last=None; print(a,'set',round(time.time()-t0,1),'s',flush=True); t0=time.time()
        A=last if last is not None else sh.beauty(i/fps,OUT+'/tmp'); sh.lensonly(i/fps); save(f'{OUT}/{a}.{i:04d}.jpg',sh.done(i/fps,sh.post(i/fps,*A)),97)
        if st>1:
            B=sh.beauty((i+st)/fps,OUT+'/tmp')
            for j in range(1,st): q=halfway(A,B,j/st); sh.lensonly((i+j)/fps); save(f'{OUT}/{a}.{i+j:04d}.jpg',sh.done((i+j)/fps,sh.post((i+j)/fps,*q)),97)
            last=B if z+1<len(me) and me[z+1]==(a,i+st) else None
        print(a,i,round(time.time()-t0,1),'s, render',round(sh.S.tr,1),'GB',round(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss/1048576,1),flush=True)
def main():
    A=[a for a in sys.argv[1:] if '=' not in a]; K=dict(a.split('=') for a in sys.argv[1:] if '=' in a); w=int(K.get('w',640)); out=K.get('out','/tmp'); t0=time.time(); sh=SHOTS[A[0]](Scene(w,int(w*9/16),int(K.get('spp',16)),threads=int(K.get('th',2)))); print('set',round(time.time()-t0,1),flush=True)
    for t in A[1:] or ['0']: t0=time.time(); x=sh.still(float(t),out+'/tmp'); p=f'{out}/{A[0]}_{float(t):05.2f}.jpg'; save(p,x); print(p,round(time.time()-t0,1),'s',round(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss/1048576,2),'GB',flush=True)
if __name__=="__main__": import shots,shots3,shots4; shots.main()
