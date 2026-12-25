"""what came later: the Keeper with four arms, longer limbs for the dead, blended movements"""
import core,cast,acts
from cast import *; from acts import ACTS,W,Q,KN,rng
core.Z=dict(core.Z); Z=core.Z
def key(t,*K):
    """soft interpolation through (time, value) points"""
    if t<=K[0][0]: return np.asarray(K[0][1],float)
    for (a,p),(b,q) in zip(K[:-1],K[1:]):
        if t<=b: u=(t-a)/(b-a); u=u*u*(3-2*u); return np.asarray(p,float)*(1-u)+np.asarray(q,float)*u
    return np.asarray(K[-1][1],float)
def blend(name,n,*C):
    """a new clip: C = (clip, frame or function of t, weight function of t)"""
    out=np.zeros((n,)+Z['A_Idle_Loop'].shape[1:])
    for i in range(n):
        t=i/max(1,n-1); w=np.array([c[2](t) for c in C]); w=w/w.sum()
        for (c,f,_),k in zip(C,w): X=Z['A_'+c]; g=(f(t) if callable(f) else f)%(len(X)-1); a=int(g); out[i]+=k*(X[a]*(1-(g-a))+X[min(a+1,len(X)-1)]*(g-a))
    for i in range(n):     # keep every joint a clean rotation
        for b in range(out.shape[1]): U,_,V=np.linalg.svd(out[i,b,:3,:3]); out[i,b,:3,:3]=U@V
    Z['A_'+name]=out; return name
def longer(k,sides='lr'):
    def f(m,t):
        q=k(t) if callable(k) else k
        for sd in sides:
            S=m[BI['upperarm_'+sd],:3,3].copy()
            for b in ARM(sd):
                if b.startswith('clavicle'): continue
                m[BI[b],:3,3]=S+(m[BI[b],:3,3]-S)*q
    return f
def hands(l=None,r=None,pole=(.45,.75,-.85),w=1.0):
    """upper pair: l and r give a place in the world for every moment"""
    def f(m,t):
        for sd,g,sx in(('l',l,1),('r',r,-1)):
            if g is None: continue
            ik(m,sd,g(t),A3(pole[0]*sx,pole[1],pole[2]),w(t) if callable(w) else w)
            for b in ARM(sd):     # fingers lie flat on what they touch
                if any(q in b for q in('hand','middle','thumb','index','pinky')) and m[BI[b],2,3]<.045: m[BI[b],2,3]=.030+.015*math.exp((m[BI[b],2,3]-.045)*6)
    return f
def turn(deg):
    def f(m,t):
        q=deg(t) if callable(deg) else deg; R=np.eye(4); R[:3,:3]=rot('Z',q)[:3,:3]; m[:]=R@m
    return f
mix=mixarm; sn=lambda t,k=1,p=0.: math.sin(2*math.pi*(k*t+p))
sym=lambda f: (lambda t: f(t)*A3(-1,1,1))
# lower pair at rest: it feels the air by itself, never in time with the rest
def feel(sx,p): return lambda t: A3(sx*(.34+.05*sn(t,1,p)),-.46+.07*sn(t,2,p+.2),1.10+.09*sn(t,1,p+.45))
REST=(feel(1,.1),feel(-1,.37))
blend('KStand',2,('Zombie_Idle_Loop',lambda t:0,lambda t:1.))
low=lambda f: (lambda t: f(t))
IDW=('Zombie_Idle_Loop',lambda t:8*t)
blend('KSlam',28,(IDW[0],IDW[1],lambda t: 1-float(key(t,(.20,0),(.36,.85),(.50,.55),(.66,1.),(1,.9)))+1e-3),('Crouch_Idle_Loop',lambda t:10*t,lambda t: float(key(t,(.20,0),(.36,.85),(.50,.55),(.66,1.),(1,.9)))))
blend('KSweep',28,(IDW[0],IDW[1],lambda t: 1.001-float(key(t,(0,0),(.25,.7),(.45,1),(1,.85)))),('Crouch_Idle_Loop',lambda t:10*t,lambda t: float(key(t,(0,0),(.25,.7),(.45,1),(1,.85)))))
blend('KVanish',12,(IDW[0],0,lambda t: 1.001-t),('Crouch_Idle_Loop',5,lambda t:t))
blend('KAppear',14,(IDW[0],0,lambda t: float(key(t,(.25,0),(.75,1)))+1e-3),('Crouch_Idle_Loop',5,lambda t: 1.001-float(key(t,(.25,0),(.75,1)))))
blend('KKneel',12,('Fixing_Kneeling',lambda t: 60+3*math.sin(2*math.pi*t*11/12),lambda t:1.))
def K(c,f,loop=0,arm=1.0,up=None,lo=REST,tn=None,**k):
    L=[longer(arm)] if arm!=1.0 else []
    if up: L.append(hands(up[0],up[1]))
    if tn is not None: L.append(turn(tn))
    return dict(c=c,f=f,loop=loop,mods=mix(*L) if L else None,low=lo,ltn=tn,**k)
raiseu=lambda sx: (lambda t: key(t,(0,(sx*.42,-.30,1.05)),(.22,(sx*.34,.10,2.55)),(.29,(sx*.34,.06,2.60)),(.36,(sx*.22,-1.02,.07)),(.62,(sx*.24,-.98,.07)),(1,(sx*.30,-.86,.08))))
raisel=lambda sx: (lambda t: key(t,(0,(sx*.36,-.42,1.10)),(.36,(sx*.52,.02,1.55)),(.55,(sx*.46,-.05,1.95)),(.66,(sx*.16,-1.34,.06)),(1,(sx*.18,-1.22,.07))))
swu=lambda t: key(t,(0,(-.45,-.30,1.0)),(.26,(-.62,.92,.42)),(.36,(-.86,.10,.10)),(.45,(-.55,-1.02,.07)),(.60,(.12,-1.30,.10)),(1,(.06,-1.06,.08)))
swl=lambda t: key(t,(0,(-.36,-.42,1.1)),(.30,(-.52,.80,.30)),(.42,(-.70,-.06,.08)),(.51,(-.46,-1.16,.06)),(.66,(.10,-1.24,.08)),(1,(.02,-1.0,.08)))
fu=lambda sx: (lambda t: A3(sx*(.82+.05*sn(t,1,.1*sx)),.02+.04*sn(t,1,.3),2.38+.06*sn(t,1,.25+.2*sx)))
fl=lambda sx: (lambda t: A3(sx*(.92+.05*sn(t,1,.4+.1*sx)),-.16,1.62+.07*sn(t,1,.6+.2*sx)))
ACTS['keeper']=dict(
 idle=K('Zombie_Idle_Loop',rng(0,32,20,1),1,1.18,par=dict(drag=.05,wave=1),pitch=-22),
 walk=K('Zombie_Walk_Fwd_Loop',rng(0,32,26,1),1,1.18,par=dict(drag=.2,wave=1),pitch=-24),
 attack=K('Zombie_Scratch',rng(0,43,28),0,1.22,par=dict(drag=.25),pitch=-16),
 attack2=K('OverhandThrow',rng(0,24,20),0,1.22,par=dict(drag=.35),pitch=-10),
 reach=K('Zombie_Idle_Loop',rng(0,6,16),0,lambda t: float(key(t,(.35,1.18),(.55,1.95),(1,1.90))),up=(None,lambda t: key(t,(0,(-.40,-.30,1.05)),(.36,(-.46,.42,1.55)),(.55,(-.16,-1.9,1.22)),(1,(-.16,-1.9,1.16)))),par=dict(drag=.3),lean=lambda t: float(key(t,(0,0),(.36,-10),(.55,26),(1,22))),pitch=-14),
 cast=K('Zombie_Idle_Loop',rng(0,32,18,1),1,1.18,up=(lambda t:A3(.86,-.34,1.86+.05*sn(t)),lambda t:A3(-.86,-.34,1.86+.05*sn(t,1,.2))),lo=(lambda t:A3(.74,-.58,1.22+.05*sn(t,1,.4)),lambda t:A3(-.74,-.58,1.22+.05*sn(t,1,.6))),par=dict(drag=.05,wave=1),lean=-12,pitch=-30),
 hit=K('Hit_Chest',rng(0,8,9),0,1.18,lo=(lambda t:key(t,(0,(.3,-.4,1.1)),(.4,(.80,-.30,1.45)),(1,(.6,-.35,1.2))),lambda t:key(t,(0,(-.3,-.4,1.1)),(.4,(-.80,-.30,1.45)),(1,(-.6,-.35,1.2)))),par=dict(drag=-.15,eyes=.35)),
 death=K('Death01',rng(0,58,28),0,1.12,lo=None,par=dict(drag=.05,eyes=[1]*12+[.8,.6,.4,.3,.2]+[.1]*11)),
 slam=K('KSlam',rng(0,27,28),0,1.25,up=(raiseu(1),raiseu(-1)),lo=(raisel(1),raisel(-1)),par=dict(drag=.35),lean=lambda t: float(key(t,(0,0),(.24,-16),(.36,30),(.52,14),(.66,38),(1,30))),pitch=-14),
 sweep=K('KSweep',rng(0,27,28),0,1.30,up=(lambda t: key(t,(0,(.45,-.3,1.)),(.4,(.62,.35,1.25)),(1,(.55,-.2,.9))),swu),lo=(REST[0],swl),par=dict(drag=.55),lean=lambda t: float(key(t,(0,0),(.28,18),(.45,34),(1,28))),pitch=-16),
 four=K('Zombie_Idle_Loop',rng(0,32,16,1),1,1.28,up=(fu(1),fu(-1)),lo=(fl(1),fl(-1)),tn=-42,par=dict(drag=.06,wave=1),lean=-6,pitch=-20,hyaw=-6),
 vanish=K('KVanish',rng(0,11,12),0,1.12,up=(lambda t:key(t,(0,(.4,-.3,1.05)),(.7,(-.22,-.22,1.05)),(1,(-.20,-.12,.72))),lambda t:key(t,(0,(-.4,-.3,1.05)),(.7,(.22,-.26,1.0)),(1,(.20,-.16,.66)))),lo=(lambda t:key(t,(0,(.34,-.46,1.1)),(1,(-.12,-.24,.55))),lambda t:key(t,(0,(-.34,-.46,1.1)),(1,(.12,-.28,.50)))),par=dict(drag=.0,eyes=[1]*5+[.8,.6,.45,.3,.2,.1,.1]),lean=lambda t:46*t*t,pitch=-20),
 appear=K('KAppear',rng(0,13,14),0,1.2,up=(lambda t:key(t,(0,(-.2,-.12,.7)),(.32,(.70,.10,2.1)),(.6,(.85,-.1,1.7)),(1,(.44,-.3,1.05))),lambda t:key(t,(0,(.2,-.16,.66)),(.26,(-.80,.05,1.9)),(.55,(-.80,-.1,2.1)),(1,(-.44,-.3,1.05)))),lo=(lambda t:key(t,(0,(-.12,-.24,.55)),(.45,(.9,-.2,1.2)),(1,(.34,-.46,1.1))),lambda t:key(t,(0,(.12,-.28,.5)),(.38,(-.9,-.2,1.0)),(1,(-.34,-.46,1.1)))),par=dict(drag=.1,eyes=[.1]*8+[.3,.7,1,1,1,1]),lean=lambda t: float(key(t,(0,46),(.5,30),(.85,-8),(1,0))),pitch=lambda t: float(key(t,(0,-60),(.62,-58),(.86,10),(1,-22)))),
 kneel=K('KKneel',rng(0,11,12,1),1,1.15,up=(lambda t:A3(.34,-.72,.05),lambda t:A3(-.34,-.66,.05)),lo=(lambda t:A3(.46,-.40+.02*sn(t),.34),lambda t:A3(-.46,-.36,.30+.03*sn(t,1,.3))),par=dict(drag=.02,wave=1,eyes=.6),lean=lambda t:22+2*sn(t),pitch=-34))
_kp=Keeper.parts; _ki=Keeper.__init__
def chain(S,T,pole,l1,l2):
    d=T-S; D=min(max(np.linalg.norm(d),.10),(l1+l2)*.99); d=unit(d); a=math.acos(np.clip((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1)); p=pole-d*(pole@d); p=unit(p); return S+d*math.cos(a)*l1+p*math.sin(a)*l1,S+d*D
def lower(s,mo,i,L,tn):
    """the second pair: grown out of the ribs, thinner, one joint too many"""
    P=[]; J={}; t=(i/mo.n) if mo.loop else i/max(1,mo.n-1); R=rot('Z',tn)[:3,:3] if tn is not None else np.eye(3); m2=mo.at('spine_02',i)
    for k,sx in enumerate((1,-1)):
        S=ap(m2,A3(sx*.115,.01,1.235)); T=(R@L[k](t)) if L else ap(m2,A3(sx*.42,-.30,.95+.05*sx)); T[2]=max(T[2],.045); E,H=chain(S,T,(R if L else m2[:3,:3])@A3(sx*.75,.55,-.75),.43,.47); d=unit(H-E); sd=unit(np.cross(d,A3(0,0,1.))+1e-5); up=np.cross(sd,d); c=A3(28,31,42)
        P.append(dict(g=tube([S-(E-S)*.05,S*.5+E*.5+A3(0,0,.012),E,E*.5+H*.5-up*.010,H],[.046,.031,.034,.022,.019],14,24),c=c,kind='skin')); P.append(dict(g=join([ball(E,.036,None,14,10),ball(H,.026,None,12,8)]),c=BONE,kind='bone'))
        G=[];C=[]
        for a_,l_ in((-.034,.9),(-.012,1.12),(.012,1.06),(.034,.86)):
            q=bez([H,H+d*.055+sd*a_*.9,H+d*.115*l_+sd*a_*1.9+up*.012,H+d*.185*l_+sd*a_*2.4-up*.018],10); G.append(tube(q,[.013,.0125,.010,.008],8,10)); C.append(lock(bez([q[-2],q[-1],q[-1]+(q[-1]-q[-3])*1.3-up*.02,q[-1]+(q[-1]-q[-3])*2.4-up*.055],9),.0085,.8,6))
        G.append(tube(bez([H,H+d*.03-sd*.03-up*.02,H+d*.08-sd*.035-up*.05],8),[.012,.010,.006],8,8)); g_,c_=join(G),join(C); [np.maximum(q[0][:,2],.012,out=q[0][:,2]) for q in(g_,c_)]; P.append(dict(g=g_,c=c,kind='skin')); P.append(dict(g=c_,c=BONE,kind='bone')); J['handl2' if sx>0 else 'hand2']=H; J['shl2' if sx>0 else 'sh2']=S
    return P,J
def parts(s,mo,i,par):
    P=_kp(s,mo,i,par); q=getattr(mo,'q',{}); M=mo.at('spine_02',i); M3=mo.at('spine_03',i); R=[]
    for k in range(7):    # the cloak has rotted open: ribs, and a small light that is not his
        z=1.16+.044*k; D=M if k<3 else M3; r_=.128+.016*math.sin(k*.55)
        for sx in(-1,1): R.append(lock(np.array([ap(D,A3(sx*r_*math.sin(a)*1.05,.012-r_*.92*math.cos(a),z-.034*(a-1))) for a in np.linspace(2.9,.34,10)]),.0125,.8,6))
    P.append(dict(g=join(R),c=BONE,kind='bone',back=-.03)); P.append(dict(g=ball(ap(M3,A3(0,-.045,1.33)),(.040,.034,.052)),c=rgb('FFC878'),kind='ember',back=-.02)); L,s.J=lower(s,mo,i,q.get('low'),q.get('ltn')); return P+L
Keeper.parts=parts; Keeper.eye='many'
# the dead reach further than they should
for w,k in(('shade',1.16),('weeper',1.12),('crawler',1.08)):
    for a,q in ACTS[w].items():
        if a not in('knock','getup'): q['mods']=mix(q['mods'],longer(k)) if q.get('mods') else longer(k)
_mo=acts.motion
def motion(F,who,an): mo,par=_mo(F,who,an); mo.q=ACTS[who][an]; return mo,par
acts.motion=motion
