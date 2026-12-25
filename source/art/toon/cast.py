"""The people of the game, as shapes. Every face is a hole with two lights in it; everything else is told by the body, the hair and the cloth."""
from core import *
LEN=Z['len']
IVORY=rgb('E4EAF0'); SLATE=rgb('5B7F9E'); ABYSS=rgb('1F344D'); RED=rgb('C4202B'); AMBER=rgb('F0A040'); VOID=A3(7,8,14)
SK=A3(.083,.096,.118)
def eyes_fn(kind='sad',size=1.0,open_=1.0,az0=.40,v0=.565,look=0.0):
    """two lights. sad: tall, the outer ends hang; angry: cut from above; slit: old and tired; round: a child"""
    def fn(u,v,N,c,x,y):
        az=np.where(u<.5,u,u-1)*2*np.pi; g=np.zeros(len(u),np.float32)
        if open_<=0: return c,g,None
        for s in(-1,1):
            a=(az-s*az0-look)*s; b=(v-v0)
            if kind=='sad': w,h,t=.125,.083,.10; b=b-a*t
            elif kind=='round': w,h,t=.150,.082,.04; b=b-a*t
            elif kind=='angry': w,h,t=.165,.060,-.26; b=b-a*t
            elif kind=='slit': w,h,t=.170,.030,.12; b=b-a*t
            elif kind=='hollow': w,h,t=.10,.050,.0
            elif kind=='crow': w,h,t=.12,.040,.30; b=b+.085-a*t
            w*=size; h*=size*max(open_,.10); r=np.abs(a/w)**2.2+np.abs(b/h)**2.0; e=r<1
            if kind=='angry': e&=(b>-h*.35-a*.10)
            g=np.maximum(g,e.astype(np.float32))
        return c,g,None
    return fn
def strand_fn(n=5,k=.55,w=.050,shine=None,a0=.10,a1=.88):
    """a few pen lines along each clump, and one hard gleam"""
    def fn(u,v,N,c,x,y):
        ph=(u*n)%1.0; t=np.clip((v-a0)/(a1-a0),0,1); wd=w*np.maximum(0,np.sin(np.pi*t))**.6*(1-.45*v); e=((np.abs(ph-.5)<wd)&(v>a0)&(v<a1)).astype(np.float32)*k
        if shine is not None: z=v+.022*np.abs(((u*n*2)%1)*2-1); q=(z>.235)&(z<.300)&(N@KEY>.35); c=c.copy(); c[q]=shine
        return c,None,e
    return fn
def cloth_fn(lines=(),k=.5):
    def fn(u,v,N,c,x,y):
        e=np.zeros(len(u),np.float32)
        for a,b in lines: e=np.maximum(e,((v>a)&(v<b)).astype(np.float32)*k)
        return c,None,e
    return fn
def fold_fn(n=9,seed=0,v0=.30,w=.0042,top=None,k=.92):
    """the pen follows the valleys of the cloth: long strokes rising from the hem, a few short ones falling from the waist"""
    R=np.random.RandomState(seed+31); U0=(np.arange(n)+R.uniform(-.28,.28,n))/n; V0=v0+R.uniform(-.12,.30,n); B=R.uniform(-.025,.025,n)
    def fn(u,v,N,c,x,y):
        e=np.zeros(len(u),np.float32)
        for a,b,s in zip(U0,V0,B):
            d=np.abs((u-a-s*(1-v)**2+.5)%1-.5); t=np.clip((v-b)/(1-b),0,1); e=np.maximum(e,((d<w*t**.8)&(v>b)).astype(np.float32)*k)
        if top:
            for a in U0+.5/n: d=np.abs((u-a+.5)%1-.5); t=np.clip(1-v/top,0,1); e=np.maximum(e,((d<w*.9*t)&(v<top)).astype(np.float32)*k)
        return c,None,e
    return fn
def hsv(c,k): return np.clip(np.asarray(c,float)*k,0,255)
class Fig:
    """one figure. parts(mo,i,par) gives the shapes of frame i"""
    head=1.50; leg=.86; sh=.88; hyaw=-30; neckup=.012; glow=A3(214,234,255); eye='sad'; esize=1.0
    def __init__(s): s.rnd=np.random.RandomState(4)
    def skull(s,mo,i,par,r=1.0,chin=.42,c=VOID):
        def f(X):
            t=np.clip(-X[...,2],0,1); X=X.copy(); X[...,0]*=1-chin*t**1.4; X[...,1]*=1-chin*.62*t**1.4; return X
        o=par.get('eyes',1.0); o=o[i%len(o)] if hasattr(o,'__len__') else o; k=par.get('eye',s.eye); return dict(g=ball(HC,SK*r,mo.at('Head',i),40,30,f),c=c,fn=eyes_fn(k,s.esize,o),fn_glow=s.glow,s0=(1,1,1),s1=(1,1,1),line=.4,crease=0)
    def neck(s,mo,i,r=.036,c=VOID): return dict(g=tube([ap(mo.at('spine_03',i),A3(0,.01,1.44)),mo.pos('neck_01',i),mo.pos('Head',i),ap(mo.at('Head',i),A3(0,-.01,1.61))],[r*1.25,r,r,r],12,10),c=c)
    def torso(s,mo,i,c,R=(.100,.086,.090,.108,.058),ell=.80,**k):
        P=[ap(mo.at('pelvis',i),A3(0,.02,.98)),ap(mo.at('spine_01',i),A3(0,.012,1.10)),ap(mo.at('spine_02',i),A3(0,.006,1.24)),ap(mo.at('spine_03',i),A3(0,.008,1.39)),ap(mo.at('spine_03',i),A3(0,.012,1.485))]
        return dict(g=tube(P,R,26,22,ell,side=mo.at('spine_02',i)[:3,0]),c=c,**k)
    def arm(s,mo,i,sd,c,r=(.036,.031,.027),end=1.0,**k):
        S,E,H=[mo.pos(b+'_'+sd,i) for b in('upperarm','lowerarm','hand')]; C=mo.pos('clavicle_'+sd,i); P=[S*.72+C*.28,S,(S+E)/2,E,(E+H)/2,E+(H-E)*end]; R=[r[0]*.9,r[0]*1.05,r[0],r[1],(r[1]+r[2])/2,r[2]]; return dict(g=tube(P,R,14,22),c=c,**k)
    def cuff(s,mo,i,sd,c,r=.036,a=.80,b=1.0,**k):
        E,H=[mo.pos(q+'_'+sd,i) for q in('lowerarm','hand')]; return dict(g=tube([E+(H-E)*a,E+(H-E)*b],[r*.92,r*1.12],16,6),c=c,**k)
    def hand(s,mo,i,sd,c,k=1.0,claw=0.0,cc=None):
        H=mo.pos('hand_'+sd,i); K={f:mo.pos(f+'_01_'+sd,i) for f in('index','middle','pinky')}; tip=mo.pos('middle_03_'+sd,i); th=mo.pos('thumb_02_'+sd,i); d=tip-K['middle']; G=[tube([H,(H+K['middle'])/2,K['middle']],[.021*k,.028*k,.022*k],12,7,.62,side=K['index']-K['pinky'])]
        for f in K:
            q=K[f]; L=1.45 if f!='pinky' else 1.15; G.append(tube([q,q+d*.55*L,q+d*1.1*L],[.0115*k,.0100*k,.0055*k],8,6))
        G.append(tube([H*.6+th*.4,th,th+(th-H)*.35],[.012*k,.0105*k,.006*k],8,6)); L=[dict(g=join(G),c=c,crease=0)]
        if claw:
            C=[lock(bez([mo_+0*d,mo_+d*.7*claw,mo_+d*1.3*claw+A3(0,0,-.05)*claw,mo_+d*1.7*claw+A3(0,0,-.13)*claw],9),.0095*k,.8,6) for mo_ in [K[f]+d*1.05*(1.45 if f!='pinky' else 1.15) for f in K]]
            L.append(dict(g=join(C),c=cc if cc is not None else IVORY,crease=0))
        return L
    def leg_(s,mo,i,sd,c,boot=None,r=(.060,.040,.028),br=.043,h=.30,cuffc=None,sole=True):
        T,K,A,B=[mo.pos(b+'_'+sd,i) for b in('thigh','calf','foot','ball')]; t=unit(B-A); toe=B+unit(B*A3(1,1,0)-A*A3(1,1,0))*.075; L=[dict(g=tube([T,(T+K)/2,K,(K+A)/2,A],[r[0],r[0]*.86,r[1],r[1]*.92,r[2]],16,20),c=c)]
        up=unit(K-A); hl=A-unit(B*A3(1,1,0)-A*A3(1,1,0))*.030; hl[2]=min(hl[2],A[2]); 
        fw=unit(B-A); fl=unit(np.cross(fw,np.cross(A3(0,0,1.),fw))+1e-6)
        if boot is not None:
            top=A+up*h; L.append(dict(g=join([tube([top,A+up*h*.55,A+up*.05,A+up*.0],[br*1.08,br,br*.80,br*.80],18,14),tube([A+up*.03-fw*.028,A*.55+B*.45+fl*.020,B+fl*.012,toe+fl*.004],[br*.80,br*.86,br*.80,br*.42],16,14,.80)]),c=boot))
            if cuffc is not None: L.append(dict(g=tube([top+up*.012,top-up*.035],[br*1.32,br*1.22],18,5),c=cuffc))
            L.append(dict(g=tube([A-fw*.030+up*.01,A-fw*.026-A3(0,0,1)*max(0,A[2]-.030)*0-up*.055],[.020,.017],10,4),c=hsv(boot,.5)))
        else: L.append(dict(g=tube([A,A*.5+B*.5+fl*.012,B,toe],[r[2],r[2]*1.02,r[2]*.86,r[2]*.40],12,12,.8),c=c))
        return L
    def legsup(s,mo,i,k=1.0):
        P=[];R=[]
        for sd in 'lr':
            h,q,an=[mo.pos(x+'_'+sd,i) for x in('thigh','calf','foot')]
            for a,b,ra,rb,m in((h,q,.074,.052,9),(q,q+(an-q)*.62,.050,.044,6)):
                for u in np.linspace(0,1,m): P.append(a*(1-u)+b*u); R.append((ra*(1-u)+rb*u)*k)
        return np.array(P),np.array(R)
    def armsup(s,mo,i,k=1.0,to=1.0,r=.046):
        P=[];R=[]
        for sd in 'lr':
            S,E,H=[mo.pos(b+'_'+sd,i) for b in('upperarm','lowerarm','hand')]
            for u in np.linspace(0,1,7): P.append(S*(1-u)+E*u); R.append(r*k)
            for u in np.linspace(0,1,6): 
                if u<=to: P.append(E*(1-u)+H*u); R.append(r*k*.9)
        return np.array(P),np.array(R)
    def skirt(s,mo,i,par,c,L=.60,r0=.090,flare=.42,folds=7,famp=.050,hem=None,gap=0,open_=0,pv=(0,.012,1.045),lag=2.2,seed=1,dragk=1.0,nu=84,nv=22,sup=True,**k):
        P=drape(mo.at('pelvis',i),lambda t: mo.at('pelvis',i-lag*t),A3(*pv),L,r0,flare,s.legsup(mo,i) if sup else (np.zeros((1,3))-9,np.zeros(1)),nu,nv,folds,famp,par.get('drag',0)*.30*dragk,seed,i/mo.n*par.get('wave',1),gap=gap,open_=open_,hem=hem); k.setdefault('fn',fold_fn(folds+3,seed,.34,top=.30)); return dict(g=sheet(P,not gap),c=c,**k)
    def cape(s,mo,i,par,c,L=.30,r0=.062,flare=.62,folds=8,famp=.045,hem=None,gap=0,pv=(0,.012,1.495),lag=2.0,seed=2,dragk=1.0,nu=84,nv=16,to=0.,ell=.80,arms=True,maxw=1.18,**k):
        P=drape(mo.at('spine_03',i),lambda t: mo.at('spine_03',i-lag*t),A3(*pv),L,r0,flare,s.armsup(mo,i,1.0,to) if arms else (np.zeros((1,3))-9,np.zeros(1)),nu,nv,folds,famp,par.get('drag',0)*.42*dragk,seed,i/mo.n*par.get('wave',1),ell=ell,Lr=.34,gap=gap,hem=hem,maxw=maxw); k.setdefault('fn',fold_fn(folds+1,seed,.40,.0040)); return dict(g=sheet(P,not gap),c=c,**k)
    def scarf(s,mo,i,c=RED,k=1.30,z=1.478,h=.120,seed=0):
        """one long cloth, twice around the neck: a soft roll with slanting folds"""
        M=mo.at('spine_03',i); Mh=mo.at('Head',i); nu,nv=64,26; a=np.linspace(0,2*np.pi,nu,endpoint=False); X=np.zeros((nv,nu,3))
        for j in range(nv):
            t=j/(nv-1); b=np.sin(np.pi*t); r=(.050+.062*b**.62)*k+.0085*np.sin(a*2+t*13+seed)*b+.0060*np.sin(a*3-t*17+1)*b; zz=z+(.055-t)*h*k*1.15+.013*np.cos(a)*(-1)+.010*np.sin(a*1+.8)
            X[j]=ap(M,np.stack([np.sin(a)*r,-np.cos(a)*r*.96-.004,zz],1))
        def fn(u,v,N,c_,x,y):
            e=np.zeros(len(u),np.float32)
            for q,sl,w in((.30,.16,.016),(.56,-.13,.018),(.76,.10,.013)): e=np.maximum(e,(np.abs(v-q-sl*np.sin(u*2*np.pi+q*9))<w*np.abs(np.sin(u*2*np.pi*1.5+q*5))).astype(np.float32)*.85)
            return c_,None,e
        return dict(g=sheet(X,True),c=c,fn=fn,s0=(.62,.50,.62),s1=(.36,.28,.40),back=-.045)
    def belt(s,mo,i,c,z=1.055,r=.094,h=.017,ell=.84):
        a=np.linspace(0,2*np.pi,40,endpoint=False); M=mo.at('pelvis',i); X=np.zeros((8,40,3))
        for j in range(8): t=j/7*np.pi*2; X[j]=ap(M,np.stack([np.sin(a)*(r+.008*np.cos(t)),-np.cos(a)*(r+.008*np.cos(t))*ell+.012,np.full(40,z+h*np.sin(t))],1))
        return dict(g=sheet(X,True),c=c)
    # hair ---------------------------------------------------------------
    def comb(s,L,mo,i,par,c,c2=None,n=3,shine=None,flat=.42,seg=10,name='hair',k=.55,line=1.0,R=.085):
        M=mo.at('Head',i); bd=(mo.pos('pelvis',i),mo.pos('neck_01',i),R); f=unit(ap(mo.at('pelvis',i),A3(0,1,0))-ap(mo.at('pelvis',i),A3(0,0,0))); f[2]=0; f=unit(f) if np.linalg.norm(f)>.3 else A3(0,1,0); hc=ap(M,HC); out=[]
        dr=par.get('drag',0); wv=par.get('wave',1); lg=par.get('lag',1.0)
        for q in L:
            P=follow(mo,i,q['P'],'Head',HC,q['lag']*lg,q['hang'],dr*.55*q['drag'],wv,q['ph'],q['amp']*par.get('amp',1.0),f,bd if q.get('body',1) and not par.get('lift') else None,SK*1.04,par.get('lift',0.)*(q['drag'] if q.get('body',1) else .12))
            out.append(dict(g=lock(P,q['w'],q.get('flat',flat),seg,center=hc),c=c,c2=c2 if c2 is not None else c,g0=.25,g1=1.0,fn=strand_fn(n,k,shine=shine),line=line*q.get('line',1.0),crease=0,s0=(.60,.66,.82),s1=(.36,.41,.58)))
        return out
def bez(P,n): return spline(P,n)
def scalp(az,el,r=1.06): return HC+A3(math.sin(az)*math.cos(el)*SK[0]*r,-math.cos(az)*math.cos(el)*SK[1]*r,math.sin(el)*SK[2]*r)
def hairdo(rnd,back=7,over=6,l0=.40,l1=.30,w=(.044,.056),front=True,bang=6,az0=.44,len_mid=.10,parting=.014,drag=1.0,n=16,flick=.05,bw=.030,bl=0.):
    """clumps, large first; every tip flicks outward. The head is scaled in the motion, so lengths here are short"""
    L=[]; add=lambda P,w,lag=2.2,hang=.85,dr=1.0,amp=.012,body=1,flat=.42,line=1.0: L.append(dict(P=bez(P,n),w=w,lag=lag,hang=hang,drag=dr*drag,amp=amp,ph=rnd.rand()*6.28,body=body,flat=flat,line=line))
    top=HC+A3(parting,-.004,SK[2]*1.07); U=rnd.uniform
    for k in range(back):
        az=math.pi*(.54+.92*k/max(1,back-1)); l=l0+len_mid*math.sin(math.pi*k/max(1,back-1))+U(-.04,.04); s=A3(math.sin(az),-math.cos(az),0); d=scalp(az,-.25,1.12); f=flick*U(.5,1.5); add([top+s*.012,scalp(az,.75,1.12),scalp(az,.15,1.17),d,d+s*.022+A3(0,.008,-l*.42),d+s*U(0,.03)+A3(U(-.012,.012),.016,-l*.80),d+s*f+A3(U(-.02,.02),.02,-l)],U(*w),U(2.4,3.8),.88,1.9)
    for k in range(over):
        az=math.pi*(az0+(2-2*az0)*k/max(1,over-1)); l=l1+len_mid*.7*math.sin(math.pi*k/max(1,over-1))+U(-.07,.05); s=A3(math.sin(az),-math.cos(az),0); d=scalp(az,-.40,1.17); f=flick*U(.8,1.9); add([top,scalp(az,.95,1.17),scalp(az,.35,1.23),d,d+s*.030+A3(0,.006,-l*.48),d+s*U(.0,.03)+A3(U(-.02,.02),.012,-l*.82),d+s*f+A3(U(-.02,.02),.012,-l)],U(w[0]*.8,w[1]*.88),U(1.8,3.0),.80,1.4)
    if front:
        for sx in(-1,1):   # two long locks before the ears frame the dark
            for k in range(2): az=sx*(1.22+.22*k); d=scalp(az,-.62,1.12); l=l1*(.95-.22*k); add([top+A3(sx*.008,-.012,0),scalp(az,.80,1.17),scalp(az,.10,1.21),d,d+A3(sx*.012,-.004,-l*.55),d+A3(sx*(-.004+.012*k),-.010,-l)],.028-.004*k,1.7,.80,.8,.010,0)
        for k in range(bang):   # the fringe: swept to one side, open in the middle
            t=k/(bang-1); az=-1.08+2.16*t; e=.16-.30*abs(az)**1.3+U(-.06,.06)-bl; q=az+(.16 if az>-.1 else -.12); add([top+A3(0,-.010,.004),scalp(az*.62,.95,1.20),scalp(az*.90,.55,1.25),scalp(q,e,1.21)],bw*U(.85,1.15),.9,.22,.45,.004,0,.40)
    return L
def cap_(mo,i,c,r=1.055,f=None): 
    def g(X): X=X.copy(); X[...,2]=np.maximum(X[...,2],-.35-.5*np.clip(X[...,1],0,1)+1.05*np.clip(-X[...,1]-.1,0,1)); return X
    return dict(g=ball(HC,SK*r,mo.at('Head',i),36,26,g),c=c,line=.4,crease=0,s0=(.55,.60,.78),s1=(.36,.41,.58))
def lantern_arm(x=-.20,y=-.27,z=1.13,w=1.0,swing=0.,cyc=1,bob=0.):
    def f(m,t):
        M=m[BI['spine_03']]@IREST[BI['spine_03']]; a=2*math.pi*cyc*t; T=ap(M,A3(x,y+swing*math.sin(a),z+bob*math.cos(2*a))); ik(m,'r',T,M[:3,:3]@A3(-.45,.75,-.85),w)
    return f
def mixarm(*fs):
    def f(m,t):
        for q in fs: q(m,t)
    return f
# ------------------------------------------------------------------ Margaux
class Margaux(Fig):
    out='coat'
    def __init__(s,out='coat'):
        super().__init__(); s.out=out; s.H=hairdo(np.random.RandomState(11),flick=.075)
    def parts(s,mo,i,par):
        P=[]; o=s.out; coat,ligh=rgb('27486A'),rgb('43668A')
        if o=='white': coat,ligh=rgb('C9CEDC'),rgb('E6E8EE')
        if o=='gown': coat,ligh=rgb('9FABC6'),rgb('BCC6DA')
        stock=A3(19,21,32); boot=rgb('5A3A30')
        for sd in 'lr': P+=s.leg_(mo,i,sd,stock if o!='gown' else A3(24,26,38),boot if o!='gown' else None,cuffc=rgb('7A5140') if o!='gown' else None,h=.25)
        saw=lambda k,a,p=1.0: (lambda ang: 1+a*(np.abs(((ang*k/(2*np.pi)+.25)%1)*2-1)**p))
        if o=='coat':
            P.append(s.skirt(mo,i,par,rgb('8E9CBC'),.47,.082,.44,9,.040,hem=saw(12,.055),seed=5,lag=1.6,back=.10,trim=[(.90,.925,rgb('5B6786'))]))
            P.append(s.skirt(mo,i,par,coat,.60,.094,.47,6,.062,gap=.34,open_=.42,hem=lambda a: .76+.36*((1-np.cos(a))/2)**1.5+.075*np.abs(np.sin(a*3)),c2=hsv(coat,.62),g0=.2,g1=1,trim=[(.945,.985,IVORY)]))
        elif o=='white':
            P.append(s.skirt(mo,i,par,ligh,.66,.086,.45,8,.055,hem=lambda a: .84+.20*((1-np.cos(a))/2)+.10*np.abs(np.sin(a*4.5+1))**.7,back=.06,c2=rgb('8791B4'),g0=.35,trim=[]))
            P.append(s.skirt(mo,i,par,coat,.40,.098,.52,7,.060,hem=lambda a: .80+.36*np.abs(np.sin(a*2.5+.6)),seed=7,c2=rgb('A7AEC8'),g0=.3))
        else: P.append(s.skirt(mo,i,par,ligh,.58,.092,.36,7,.050,hem=lambda a: 1+.03*np.sin(a*9),c2=rgb('7F8CB0'),g0=.35,trim=[(.93,.95,rgb('8C99BA'))]))
        P.append(s.torso(mo,i,coat)); P.append(s.neck(mo,i))
        for sd in 'lr':
            P.append(s.arm(mo,i,sd,coat,(.040,.034,.036) if o!='white' else (.034,.026,.022)))
            if o=='coat': P.append(s.cuff(mo,i,sd,RED,.040,.80,1.0))
            elif o=='gown': P.append(s.cuff(mo,i,sd,ligh,.050,.62,.98))
            P+=s.hand(mo,i,sd,A3(17,19,30))
        if o=='coat':
            P.append(s.belt(mo,i,rgb('4A3028'))); P.append(s.cape(mo,i,par,coat,.285,.060,.80,7,.050,hem=lambda a: .90+.16*((1-np.cos(a))/2)+.05*np.abs(np.sin(a*3.5)),c2=hsv(coat,.70),g0=.3,trim=[(.925,.975,IVORY)]))
        elif o=='white': P.append(s.cape(mo,i,par,ligh,.20,.058,.80,8,.040,hem=lambda a: .85+.25*np.abs(np.sin(a*4)),seed=8))
        else: P.append(s.cape(mo,i,par,ligh,.10,.056,.75,10,.030,seed=8))
        P.append(s.skull(mo,i,par)); P.append(cap_(mo,i,rgb('D3DBE8')))
        P+=s.comb(s.H,mo,i,par,rgb('DDE4EE'),rgb('A9B8D2'),line=.7)
        if o!='gown': P.append(s.scarf(mo,i))
        return P
CAST={'margaux':lambda: Margaux('coat'),'margaux_w':lambda: Margaux('white'),'margaux_g':lambda: Margaux('gown')}

# ------------------------------------------------------------------ the living
BONE=rgb('CFC8B8'); DARKH=A3(17,19,30)
def ragged(n,a,b=0.,seed=0,p=.8):
    R=np.random.RandomState(seed); A=R.uniform(.3,1,n); 
    def h(ang): q=ang*n/(2*np.pi); k=np.floor(q).astype(int)%n; f=q-np.floor(q); return 1-b+a*(A[k]*(1-np.abs(2*f-1))**p)
    return h
def tophat(mo,i,c,band,h=.30,r=.088,brim=.150,tilt=-9,z=.088,bent=.0):
    a=np.linspace(0,2*np.pi,48,endpoint=False); T=mo.at('Head',i)@np.array([[1,0,0,HC[0]],[0,1,0,HC[1]+.004],[0,0,1,HC[2]+z],[0,0,0,1.]])@rot('X',tilt); L=[]
    for R_,Z_ in (([.001,r*1.10,r*1.06,r*.96,r*1.02,.001],[h,h,h*.97,h*.45,.0,.0]),([r*.95,brim,brim*1.03,brim,r*.95],[.004,-.006,.004,.016,.018])):
        t=np.linspace(0,len(R_)-1,24 if len(R_)>5 else 14); rr=np.interp(t,np.arange(len(R_)),R_); zz=np.interp(t,np.arange(len(R_)),Z_); X=np.zeros((len(t),48,3))
        for k in range(len(t)): X[k]=ap(T,np.stack([np.sin(a)*rr[k]+bent*(zz[k]/h)**2*.3,-np.cos(a)*rr[k]*1.08+bent*(zz[k]/h)**2,np.full(48,zz[k])+(.022*np.cos(2*a)*(rr[k]/brim)**3 if len(R_)==5 else 0)],1))
        L.append(sheet(X,True))
    P=[dict(g=L[0],c=c),dict(g=L[1],c=c)]
    X=np.zeros((4,48,3))
    for k,z_ in enumerate((.02,.022,.062,.064)): X[k]=ap(T,np.stack([np.sin(a)*(r*1.045-z_*.1),-np.cos(a)*(r*1.045-z_*.1)*1.08,np.full(48,z_)],1))
    return P+[dict(g=sheet(X,True),c=band)]
class Watchman(Fig):
    """the man who counts the hours. Tall, narrow, a cape like a folded wing"""
    head=1.24; leg=1.03; sh=.92; eye='slit'; glow=AMBER; hyaw=-26
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(5),6,5,.20,.17,(.034,.044),bang=0,len_mid=.03)
    def parts(s,mo,i,par):
        c,l=rgb('262C40'),rgb('39425C'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(20,22,32),rgb('1D1E2A'),h=.30)
        P.append(s.skirt(mo,i,par,c,.80,.098,.24,6,.045,gap=.20,open_=.25,hem=lambda a: .92+.10*((1-np.cos(a))/2)+.03*np.abs(np.sin(a*3)),c2=hsv(c,.62),trim=[(.955,.985,rgb('A88B4E'))])); P.append(s.torso(mo,i,l,(.104,.096,.104,.122,.062))); P.append(s.neck(mo,i,.040))
        for sd in 'lr': P.append(s.arm(mo,i,sd,c,(.042,.036,.038))); P.append(s.cuff(mo,i,sd,rgb('A88B4E'),.041,.90,1.0)); P+=s.hand(mo,i,sd,DARKH,1.12)
        P.append(s.cape(mo,i,par,c,.60,.066,.44,8,.045,hem=lambda a: .86+.22*((1-np.cos(a))/2)+.04*np.abs(np.sin(a*4)),c2=hsv(c,.7),trim=[(.955,.98,rgb('A88B4E'))])); P.append(s.scarf(mo,i,rgb('4A5470'),1.15,1.49,.085)); P.append(s.skull(mo,i,par)); P+=s.comb(s.H,mo,i,par,rgb('B9C0CE'),rgb('7C86A0'),line=.7); P+=tophat(mo,i,rgb('222738'),rgb('8E2A2E'),.33,.090,.158); return P
class Bastien(Fig):
    """the innkeeper's boy who grew up: broad coat, crushed hat, a warm scarf"""
    head=1.40; leg=.92; sh=1.0; eye='round'; esize=.86; glow=rgb('FFD9A0'); hyaw=-30
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(8),6,6,.12,.12,(.038,.048),bang=5,len_mid=.03,flick=.07)
    def parts(s,mo,i,par):
        c=rgb('2F5A60'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(30,32,44),rgb('4E3428'),h=.27,br=.050,cuffc=rgb('6B4A38'))
        P.append(s.skirt(mo,i,par,c,.50,.118,.34,5,.040,gap=.26,open_=.3,hem=lambda a: 1+.05*np.sin(a*5),c2=hsv(c,.6),trim=[(.93,.975,rgb('C79A4A'))])); P.append(s.torso(mo,i,c,(.128,.120,.124,.136,.066))); P.append(s.neck(mo,i,.040)); P.append(s.belt(mo,i,rgb('4A3028'),1.05,.124,.020))
        for sd in 'lr': P.append(s.arm(mo,i,sd,c,(.052,.044,.046))); P.append(s.cuff(mo,i,sd,rgb('C79A4A'),.050,.84,1.0)); P+=s.hand(mo,i,sd,DARKH,1.2)
        P.append(s.cape(mo,i,par,hsv(c,.86),.17,.066,.80,6,.030,hem=lambda a: 1+.08*np.abs(np.sin(a*3)))); P.append(s.scarf(mo,i,rgb('C07A34'),1.40,1.48,.125)); P.append(s.skull(mo,i,par)); P.append(cap_(mo,i,rgb('4C372F'))); P+=s.comb(s.H,mo,i,par,rgb('6E4C3C'),rgb('4A3330'),line=.8); P+=tophat(mo,i,rgb('27474C'),rgb('C07A34'),.20,.092,.150,-14,.096,.05); return P
class Corbeau(Fig):
    """she trades in what the dead leave: feathers, a bone beak, a robe without feet"""
    head=1.34; leg=.95; sh=.95; eye='crow'; glow=rgb('E8E4C8'); hyaw=-24; esize=1.05
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(3),7,6,.30,.26,(.036,.046),bang=4,len_mid=.05,bl=-.05)
    def parts(s,mo,i,par):
        c=rgb('3B3252'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(20,20,30))
        P.append(s.skirt(mo,i,par,c,.90,.100,.36,8,.055,hem=ragged(17,.10,.02,4),c2=rgb('1B1828'),g0=.3,g1=.95)); P.append(s.torso(mo,i,c)); P.append(s.neck(mo,i,.038))
        for sd in 'lr': P.append(s.arm(mo,i,sd,c,(.040,.036,.050))); P+=s.hand(mo,i,sd,rgb('24212E'),1.1,.5,BONE)
        M=mo.at('spine_03',i); G=s.cape(mo,i,par,c,.40,.060,.66,1,.01,nu=40,nv=9)['g'][0].reshape(9,41,3)
        for row in range(6,-1,-1):   # rows of feathers, the lowest first
            F_=[]
            for k in range(0,40,2):
                kk=(k+(row%2))%40; a=G[row,kk]; b=G[min(row+2,8),kk]; d=b-a; o=a-ap(M,A3(0,0,1.3)); o[2]=0; o=unit(o); F_.append(lock(bez([a-d*.15+o*.006,a+d*.45+o*.026,a+d*.95+o*.020],8),.026,.30,6,center=ap(M,A3(0,0,1.35))))
            P.append(dict(g=join(F_),c=rgb('323A56') if row%2 else rgb('27304A'),fn=strand_fn(2,.6,.05),line=.8,crease=0))
        P.append(s.skull(mo,i,par)); P+=s.comb(s.H,mo,i,par,rgb('8E93A6'),rgb('565B74'),line=.7); H=mo.at('Head',i)
        bk=[A3(0,-.070,1.655),A3(0,-.130,1.650),A3(0,-.200,1.624),A3(0,-.262,1.570)]; P.append(dict(g=tube([ap(H,q) for q in bk],[.052,.040,.024,.004],18,18,.9),c=BONE,fn=cloth_fn(((.30,.312),(.42,.43)),.7),back=-.01))
        return P
class Elodie(Fig):
    """the little sister. Small, barefoot, almost only a dress and a ribbon"""
    head=1.62; leg=.80; sh=.80; eye='round'; esize=.95; glow=rgb('BFE4FF'); hyaw=-32; neckup=0.
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(21),7,6,.24,.20,(.044,.054),bang=6,len_mid=.05,flick=.06)
    def parts(s,mo,i,par):
        c=rgb('B9C7E2'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(24,27,42),None,(.046,.032,.023))
        P.append(s.skirt(mo,i,par,c,.50,.082,.52,8,.055,hem=lambda a: 1+.05*np.abs(np.sin(a*8)),c2=rgb('7E90C0'),g0=.35,trim=[(.90,.925,rgb('5F78AE'))])); P.append(s.torso(mo,i,c,(.088,.076,.078,.092,.050))); P.append(s.neck(mo,i,.030)); P.append(s.belt(mo,i,rgb('3E66B0'),1.055,.088,.020))
        for sd in 'lr': P.append(s.arm(mo,i,sd,c,(.044,.030,.022))); P+=s.hand(mo,i,sd,A3(24,27,42),.86)
        P.append(s.cape(mo,i,par,rgb('D3DCEE'),.12,.050,.85,9,.03,hem=lambda a: 1+.12*np.abs(np.sin(a*5)))); P.append(s.skull(mo,i,par)); P.append(cap_(mo,i,rgb('39405E'))); P+=s.comb(s.H,mo,i,par,rgb('434B6C'),rgb('1E2238'),line=.7)
        H=mo.at('Head',i); o=HC+A3(-.050,.020,.118)
        for sx in(-1,1): P.append(dict(g=lock(np.array([ap(H,o+A3(sx*.004,0,0)),ap(H,o+A3(sx*.030,-.004,.024)),ap(H,o+A3(sx*.060,0,.020)),ap(H,o+A3(sx*.072,.006,-.004)),ap(H,o+A3(sx*.050,.006,-.014))]),.026,.5,8),c=rgb('4A86E8'),back=-.02))
        P.append(dict(g=ball(o,.014,H,10,8),c=rgb('3A62B0'),back=-.03)); return P
# ------------------------------------------------------------------ the others
class Shade(Fig):
    """a mourner that never finished: a rag, a mane, two arms too long"""
    head=1.42; leg=.98; sh=1.02; eye='angry'; esize=1.05; glow=rgb('F4F2FF'); hyaw=-34; neckup=.05
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(14),8,7,.42,.36,(.030,.040),bang=6,len_mid=.10,flick=.03,bl=-.02,bw=.024)
    def parts(s,mo,i,par):
        c=rgb('343B54'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(20,21,32),None,(.044,.034,.024))
        P.append(s.skirt(mo,i,par,c,.76,.086,.30,8,.060,hem=ragged(13,.34,.20,3),c2=rgb('10121E'),g0=.25,g1=1)); P.append(s.torso(mo,i,rgb('2A3046'),(.082,.064,.088,.112,.050))); P.append(s.neck(mo,i,.032))
        for sd in 'lr': P.append(s.arm(mo,i,sd,A3(24,26,40),(.028,.024,.018))); P+=s.hand(mo,i,sd,A3(24,26,40),1.2,1.25,BONE)
        P.append(s.cape(mo,i,par,c,.44,.064,.52,7,.060,hem=ragged(11,.60,.34,8),c2=rgb('151828'),g0=.2,seed=6)); P.append(s.skull(mo,i,par,1.0,.55)); P+=s.comb(s.H,mo,i,par,rgb('3E4560'),rgb('171A28'),line=.7); return P
class Weeper(Fig):
    """she drowned in her Sunday dress; her hair is still wet"""
    head=1.36; leg=1.10; sh=.90; eye='hollow'; esize=1.1; glow=rgb('FF6A5C'); hyaw=-30; neckup=.09
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(17),9,8,.62,.54,(.028,.036),bang=7,len_mid=.10,flick=.015,bl=.10,bw=.022)
    def parts(s,mo,i,par):
        c=rgb('BFC4D2'); P=[]; bl=rgb('6E1620')
        def stain(u,v,N,c_,x,y):
            q=np.sin(u*31+v*5)*.5+np.sin(u*13-v*9+2)*.5; e=(v+.10*q>.80)|((np.abs(u-.92+.03*np.sin(v*17))<.05+.03*q)&(v>.05+.1*q)&(v<.9)); c_=c_.copy(); c_[e]=bl; _,_,ex=fold_fn(10,4,.30,top=.3)(u,v,N,c_,x,y); return c_,None,ex
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(26,27,38),None,(.044,.034,.024))
        P.append(s.skirt(mo,i,par,c,.86,.084,.30,9,.050,hem=ragged(19,.12,.05,5),c2=rgb('6E7594'),g0=.3,fn=stain)); P.append(s.torso(mo,i,c,(.086,.070,.082,.098,.048))); P.append(s.neck(mo,i,.030))
        for sd in 'lr': P.append(s.arm(mo,i,sd,A3(28,29,42),(.027,.023,.018))); P.append(s.cuff(mo,i,sd,c,.056,.10,.42)); P+=s.hand(mo,i,sd,bl,1.15,.8,A3(24,18,24))
        P.append(s.cape(mo,i,par,rgb('A9AFC2'),.20,.058,.70,8,.035,hem=ragged(12,.35,.1,2))); P.append(s.skull(mo,i,par,1.,.5)); P+=s.comb(s.H,mo,i,par,rgb('2C3146'),rgb('12141F'),line=.7); return P
class Crawler(Fig):
    """nobody remembers how many people it was"""
    head=1.34; leg=1.0; sh=1.0; eye='hollow'; esize=1.0; glow=rgb('F2F0FF'); hyaw=-30; neckup=.06
    def __init__(s): super().__init__(); s.H=hairdo(np.random.RandomState(19),6,5,.26,.22,(.028,.036),bang=5,len_mid=.05,flick=.03,bl=.02,bw=.022)
    def parts(s,mo,i,par):
        c=rgb('6A6E88'); d=rgb('2A2C40'); P=[]; up=A3(0,0,1.)
        for sd in 'lr': P+=s.leg_(mo,i,sd,d,None,(.040,.034,.022))
        P.append(s.torso(mo,i,c,(.084,.052,.090,.112,.046))); P.append(s.neck(mo,i,.030,c)); M=mo.at('spine_02',i); M3=mo.at('spine_03',i)
        for k in range(6):   # ribs
            z=1.18+.042*k; D=M if k<3 else M3; R=.100+.010*math.sin(k*.6); 
            for sx in(-1,1): P.append(dict(g=lock(np.array([ap(D,A3(sx*R*math.sin(a)*1.05,.012-R*.86*math.cos(a)*(-1 if False else 1)*-1*-1,z-.03*(a-1))) for a in np.linspace(2.9,.45,9)]),.0115,.8,6),c=BONE,back=-.004,crease=0))
        SP=[ap(mo.at(b,i),q) for b,q in(('pelvis',A3(0,.12,.95)),('pelvis',A3(0,.105,1.05)),('spine_01',A3(0,.095,1.13)),('spine_02',A3(0,.10,1.22)),('spine_03',A3(0,.112,1.34)),('spine_03',A3(0,.110,1.44)))]; Q=spline(SP,12); T=np.gradient(Q,axis=0); O=unit(ap(mo.at('spine_02',i),A3(0,1,0))-ap(mo.at('spine_02',i),A3(0,0,0)))
        for q,t in zip(Q,T): P.append(dict(g=lock(np.array([q-O*.03,q,q+O*.035+unit(t)*.01,q+O*.075+unit(t)*.03]),.018,.7,6),c=BONE,crease=0,line=.8))
        # a second pair of arms, walking half a step behind the first
        for sd,sx in(('l',1),('r',-1)):
            i2=i+mo.n*.5; S=ap(mo.at('spine_01',i),A3(sx*.085,.0,1.16)); E0=mo.pos('lowerarm_'+sd,i2)-mo.pos('upperarm_'+sd,i2); H0=mo.pos('hand_'+sd,i2)-mo.pos('upperarm_'+sd,i2); E=S+E0*.95+A3(sx*.05,0,.05); H=S+H0*.92; H[2]=max(.03,H[2]); dd=unit(H-E); P.append(dict(g=tube([S,(S+E)/2,E,(E+H)/2,H],[.026,.024,.021,.018,.015],12,18),c=d)); side=unit(np.cross(dd,up)+1e-5)
            P.append(dict(g=join([lock(bez([H-dd*.02,H+dd*.05+side*w_,H+dd*.10+side*w_*2.0+up*.01,H+dd*.16+side*w_*2.6-up*.03],8),.010,.8,6) for w_ in(-.028,-.010,.010,.028)]),c=d,crease=0))
        for sd in 'lr': P.append(s.arm(mo,i,sd,d,(.028,.024,.018))); P+=s.hand(mo,i,sd,d,1.25,1.1,BONE)
        P.append(s.skirt(mo,i,par,rgb('41465E'),.34,.080,.22,6,.05,hem=ragged(9,.6,.35,4),c2=rgb('171A28'),sup=True)); P.append(s.skull(mo,i,par,1.,.5)); P+=s.comb(s.H,mo,i,par,rgb('353B52'),rgb('141724'),line=.7); return P
class Keeper(Fig):
    """the one who kept her. Antlers like a winter tree, moss for a cloak, and under the crown nothing at all"""
    head=1.30; leg=1.12; sh=1.12; eye='angry'; esize=1.15; glow=rgb('FFF3D8'); hyaw=-34; neckup=.06
    def __init__(s):
        super().__init__(); s.H=hairdo(np.random.RandomState(23),10,8,.56,.44,(.028,.038),bang=0,len_mid=.10,flick=.02); R=np.random.RandomState(6); s.A=[]
        def br(p,d,l,w,k):
            Q=[p]; 
            for j in range(5): d=unit(d+R.normal(0,.10,3)+A3(0,.03,.10)); Q.append(Q[-1]+d*l/5)
            s.A.append((bez(Q,14),w))
            if k:
                for u,sg in((2,1),(3,-1),(4,1)): br(Q[u],unit(d+A3(sg*.75,R.uniform(-.7,.1),R.uniform(.1,.7))),l*R.uniform(.42,.60),w*.62,k-1)
        for sx in(-1,1): br(HC+A3(sx*.045,.004,.098),unit(A3(sx*.85,.10,.72)),.44,.021,2)
    def parts(s,mo,i,par):
        c=rgb('27313F'); moss=rgb('3D5646'); P=[]
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(18,20,28),None,(.060,.044,.034))
        P.append(s.skirt(mo,i,par,c,1.02,.116,.36,9,.075,hem=ragged(15,.24,.14,7),c2=rgb('0E121B'),g0=.2,g1=.95)); P.append(s.torso(mo,i,rgb('222B38'),(.108,.092,.118,.150,.066)))
        P.append(s.neck(mo,i,.042))
        for sd in 'lr': P.append(s.arm(mo,i,sd,A3(26,31,42),(.044,.036,.028))); P.append(s.cuff(mo,i,sd,c,.082,.28,.72)); P+=s.hand(mo,i,sd,A3(26,31,42),1.6,1.5,BONE)
        P.append(s.cape(mo,i,par,rgb('314538'),.72,.076,.52,9,.070,hem=ragged(13,.42,.24,9),c2=rgb('121A1A'),g0=.2,seed=12)); P.append(s.cape(mo,i,par,moss,.34,.074,.72,8,.055,hem=ragged(14,.50,.26,3),c2=rgb('24352E'),g0=.2,seed=4))
        H=mo.at('Head',i); P.append(s.skull(mo,i,par,1.05,.35)); hang=[]
        P+=s.comb(s.H,mo,i,par,rgb('48514F'),rgb('1A2022'),line=.8,R=.11)
        # a brow of bone, broken off above the dark
        def f(X): X=X.copy(); X[...,2]=np.maximum(X[...,2],.30+.42*np.abs(X[...,0])**1.5-.05*np.cos(X[...,0]*22)); return X
        P.append(dict(g=ball(HC,SK*1.16,H,44,26,f),c=BONE,fn=lambda u,v,N,c_,x,y:(c_,None,((np.abs(u-.03-.02*np.sin(v*40))<.006)&(v<.42)).astype(np.float32)*.9),crease=0,back=-.02))
        for q,w in s.A: P.append(dict(g=lock(ap(H,q),w*1.15,.85,9),c=BONE,c2=rgb('8A8474'),g0=.4,line=.9 if w>.012 else .7,crease=0))
        t=2*math.pi*i/mo.n   # small moons hang from the antlers
        for q,(L_,r) in zip([s.A[0][0][9],s.A[len(s.A)//2][0][10]],((.20,.040),(.15,.032))):
            a=ap(H,q); b=a+A3(.02*math.sin(t+q[0]*20),.02*math.cos(t),-L_*1.3); P.append(dict(g=tube([a,b],[.003,.003],6,4),c=BONE,line=.7)); P.append(dict(g=ball(b-A3(0,0,r),r),c=rgb('EFE6C8'),s0=(1,1,1),s1=(1,1,1),fn=lambda u,v,N,c_,x,y:(c_,np.ones(len(u),np.float32),None),fn_glow=rgb('FFF0C8')))
        return P
CAST.update(watchman=Watchman,bastien=Bastien,corbeau=Corbeau,elodie=Elodie,shade=Shade,weeper=Weeper,crawler=Crawler,keeper=Keeper)
