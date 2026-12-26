"""The pictures one sees on the way into a place: tex/load_<place>_0..n.webp. The same sets as the films, plus rooms, vaults and water under the village.
Every depth band is its own render (near and far clipping of the lens), so the layers can slide and nothing is ever seen twice.   job: {"shots":[],"places":["crypt",...],"shards":12,"spp":40}"""
from shots3 import *
WHERE={}
def place(*names):
    def f(c):
        for n in names: WHERE[n]=c
        return c
    return f
class Place(Shot):
    """at: camera, to: where it looks, cuts: distances where one layer ends and the next begins"""
    at=(0,-6,1.6); to=(0,4,1.8); lens=28; cuts=(5.,12.); fst=5.6; dur=1.; blo=.30; softk=.4; T0=0.; haze=.09; people_=False; focus=8.
    def __init__(s,S,name=''): s.pname=name; super().__init__(S)
    def camera(s,t): return Cam(s.at,s.to,s.lens,s.S.W,s.S.H)
    def layers(s,out):
        S=s.S; t=s.T0; cam=s.camera(t); s.step(t); S.lens(cam,s.focus,s.fst); L=[(b,a) for a,b in zip((None,)+tuple(s.cuts[::-1]),tuple(s.cuts[::-1])+(None,))]; cd=S.camo.data; R=[]
        for i,(lo,hi) in enumerate(L):      # far first
            cd.clip_start=lo or .05; cd.clip_end=hi or 400.; c,a,d=S.render(out+'_%d.exr'%i); s.solid=i==0; x=s.post(t,c,a,d); R.append(x)
        cd.clip_start=.05; cd.clip_end=400; return R
    def join(s,t,c,a,d,sky,fog,lights,amb=None,wind=(0,0,0),parts=None,sm=None,after=None):
        if getattr(s,'solid',True): return s.done(t,super().join(t,c,a,d,sky,fog,lights,amb,wind,parts,sm,after))
        cam=s.S.cam; G=air.fog_grid(cam,fog,lights,amb if amb is not None else s.amb,wind,sm if sm is not None else s.S.sm,far=s.far,gw=s.gw,z0=s.far0); k=np.maximum(a,1e-3)[...,None]; d=np.where(a>.02,d,0); m=(a>.02).astype(np.float32); b=cv2.GaussianBlur(d,(0,0),6); w=cv2.GaussianBlur(m,(0,0),6); d=np.where(a>.02,d,b/np.maximum(w,1e-3)).astype(np.float32); F,T=air.fog_at(G,np.maximum(d,.3)); x=(c*T[...,None]+F*a[...,None]); A=np.dstack([x,a]).astype(np.float32); A=air.soft(A,s.softk); x=A[...,:3]/np.maximum(A[...,3:],.02); g=air.bloom(A[...,:3],s.blo,haze=0.)-A[...,:3]; x=x+g; al=np.clip(A[...,3]+g.max(-1)*.8*(1-A[...,3]),0,1); y=air.deepred(air.film(x,s.expo,sat=s.sat,shadow=s.shadow)); return np.dstack([y,al])
def fill(x):
    """colour runs out past the edge, so nothing dark shows at the rim"""
    if x.shape[2]==3: return x
    a=x[...,3:]; c=x[...,:3]; w=np.clip(a*4,0,1); p=c*w; q=w.copy(); o=c.copy(); done=w[...,0]>.9
    for s_ in(2,6,18): b=cv2.GaussianBlur(p.astype(np.float32),(0,0),s_); z=cv2.GaussianBlur(q.astype(np.float32),(0,0),s_); f=b/np.maximum(z[...,None],1e-4); m=(~done)&(z>.01); o[m]=f[m]; done|=m
    return np.dstack([o,x[...,3]])
def farm(J,k,n,OUT):
    W,H=J.get('res',[2016,840]); L=J['places'][k::n]
    for p in L:
        t0=time.time(); s=WHERE[p](Scene(W,H,J.get('spp',32)),p); R=s.layers(OUT+'/tmp')
        for i,x in enumerate(R): y=(fill(x)*255+.5).clip(0,255).astype(np.uint8); y=y[...,::-1] if y.shape[2]==3 else y[...,[2,1,0,3]]; cv2.imwrite(f'{OUT}/load_{p}_{i}.webp',y,[cv2.IMWRITE_WEBP_QUALITY,88])
        print(p,len(R),'layers',round(time.time()-t0,1),'s',flush=True)
RED1=V(1.,.085,.040)
# ------------------------------------------------------------------ out of doors: the sets of the films without their people
@place('village')
class Village(Place,Fall):
    at=(.3,-4.2,1.75); to=(-.35,12,4.1); lens=26; cuts=(9.,19.); T0=1.; blood=4.6; focus=15.; expo=1.35
    camera=Place.camera
    def build(s,S): Fall.build(s,S)
@place('roof')
class Roofs(Village):
    at=(-2.2,-3.4,8.6); to=(1.2,12,9.9); lens=25; cuts=(13.,24.)
@place('start')
class Start(Village):
    at=(1.2,-9.,3.0); to=(2.1,12,8.2); lens=24; cuts=(14.,26.); T0=6.6
    def camera(s,t): return Place.camera(s,t) if getattr(s,'solid',None) is not None or t!=s.T0 else Place.camera(s,t)
@place('wood')
class Wood(Place,Key):
    at=(.0,-5.4,1.35); to=(.35,2,1.95); lens=25; cuts=(6.6,13.5); blood=5.4; focus=9.
    camera=Place.camera
    def build(s,S): s.alone=True; Key.build(s,S)
    def people(s,t): pass
@place('lake')
class LakeIn(Place,Rise):
    at=(.1,-6.4,1.7); to=(0,9.,1.5); lens=26; cuts=(6.3,15.); T0=1.5; blood=4.5; focus=12.
    camera=Place.camera
    def build(s,S): Rise.build(s,S)
@place('death')
class Death(Place,Ice):
    at=(.5,-5.6,-5.2); to=(.05,0,-2.5); lens=25; cuts=(4.6,); T0=17.5; focus=5.
    camera=Place.camera
    def build(s,S):
        Ice.build(s,S)
        for a,*_ in s.act.values(): a.clear()
        s.act={}; q=swimtail(V(.15,-.2,17.2),3.,V(.55,.05,.75),2.0,.15,60,1.4,1.3); o=mesh(q['g'][0]-V(0,0,20.),q['g'][1],surf('scarfd',dict(c=RED,kind='cloth',part='scarf'),3,'margaux'),q['g'][2],True,'scarf'); s.S.col=None; bpy.data.collections['cast'].objects.link(o)
    def post(s,t,c,a,d): return Ice.post(s,t,c,a,d)
@place('chapel')
class Churchyard(Place,Grave):
    """the angel, the children of stone, the church in the fog"""
    at=(.75,-6.6,1.45); to=(-.35,2.,2.05); lens=27; cuts=(7.4,13.); T0=5.; blood=4.7; focus=9.
    camera=Place.camera
    def build(s,S):
        Grave.build(s,S)
        for a,*_ in s.act.values(): a.clear()
        s.act={}; [setattr(o,'hide_render',True) for _,L in s.held for o in L]; s.held=[]
        K=town.Kit(); K['stone'].box((0,0,5.),(3.6,3.6,11.),None,.05,1); K['stone'].box((0,0,10.6),(4.,4.,.4),None,.05,2); K['slate'].add(np.array([(-2,-2,10.8),(2,-2,10.8),(2,2,10.8),(-2,2,10.8),(.15,0,19.)]),[(0,1,4,4),(1,2,4,4),(2,3,4,4),(3,0,4,4)]); K['stone'].box((3.6,6.,3.),(5.4,11.,7.),None,.05,4); K['slate'].add(np.array([(.7,.3,6.4),(6.5,.3,6.4),(3.6,.3,10.2),(.7,11.7,6.4),(6.5,11.7,6.4),(3.6,11.7,10.2)]),[(0,3,5,2),(1,2,5,4),(0,2,1,1),(3,4,5,5)]); K['dark'].box((0,-1.82,8.4),(1.1,.1,1.9)); K[town.glowpane('cold',(.55,.75,1.),.9)].box((3.6,.46,4.),(1.0,.05,2.6)); [put(m,(-9.5,21,-.4),14,1.05) for m in K.out()]
    def step(s,t): Grave.step(s,t)
# ------------------------------------------------------------------ rooms
class Room(Place):
    """a room with one window or none; walls, floor, beams. The moon comes in where there is a hole"""
    win=(1.7,1.75,1.0,1.5); W_=(-4.4,4.4); yb=3.2; hz=3.3; moon=unit(V(.95,.90,.75)); far=26.; amb=(.004,.006,.014); blood=0.; wallt='worn_mossy_plasterwall'; wtint=(.26,.28,.36); floort='wood_floor_worn'; ftint=(.30,.24,.22); fogk=.10; sun_=(12.,(.95,.42,.34)); shaft=V(.85,.22,.15)*.55; cuts=(4.2,6.9); focus=7.; lamps=(); at=(0,-5.2,1.55); to=(.1,3,1.45); lens=24; skyc=RED1; fillk=300
    def build(s,S):
        P=pbr; s.wall=P(s.wallt,.55,s.wtint,.45,.92,.8,key='rw'); s.wd=P('medieval_wood',.8,(.24,.19,.19),.6,.6,.8,key='rwd',wet=.1); s.fl=P(s.floort,.6,s.ftint,.5,.55,.8,key='rf',wet=.12); K=MB(); x0,x1=s.W_; y=s.yb
        if s.win:
            wx,wz,ww,wh=s.win
            for a,b,c,d in((x0,wx-ww/2,0,s.hz),(wx+ww/2,x1,0,s.hz),(wx-ww/2,wx+ww/2,0,wz-wh/2),(wx-ww/2,wx+ww/2,wz+wh/2,s.hz)): K.box(((a+b)/2,y+.08,(c+d)/2),(b-a,.16,d-c))
        else: K.box(((x0+x1)/2,y+.08,s.hz/2),(x1-x0,.16,s.hz))
        for x in(x0,x1): K.box((x+.1*np.sign(x),y/2-3.5,s.hz/2),(.2,y+9.,s.hz))
        K.box((0,y/2-3.5,s.hz+.1),(x1-x0+.4,y+9.,.2)); K.obj(s.wall,False); mesh(*plane(x0,x1,-9,y,0.),s.fl); B=MB(); R=np.random.RandomState(3)
        for i in range(6): B.box((0,y-.6-1.7*i,s.hz-.12),(x1-x0,.20,.24),Ry(R.normal(0,.6)),.01,i)
        for i in range(5): B.box((x0+(x1-x0)*(i+.5)/5,y-.03,s.hz/2),(.15,.10,s.hz),Ry(R.normal(0,.5)),.01,i+9)
        B.box((0,y-.05,.12),(x1-x0,.06,.24)); 
        if s.win:
            for sx in(-1,1): B.box((wx+sx*(ww/2+.05),y-.03,wz),(.12,.14,wh+.2))
            B.box((wx,y-.03,wz+wh/2+.06),(ww+.3,.15,.12)); B.box((wx,y-.08,wz-wh/2-.04),(ww+.36,.28,.07)); B.box((wx,y+.05,wz),(.04,.05,wh)); [B.box((wx,y+.05,wz-wh/2+wh*q),(ww,.05,.035)) for q in(.34,.67)]
        bevel(B.obj(s.wd,False),.008); s.lit=[]; s.furnish(S,R); S.world((.05,.07,.14),.5)
        if s.win: S.sun(s.moon,*s.sun_,1.2,'moon')
        S.area((-2.5,-5.,2.8),(0,1,1.),s.fillk,(.44,.57,1.),2.8); S.area((.4*s.W_[1],s.yb*.45,s.hz-.25),(0,s.yb*.45,0),s.fillk*.35,(.55,.62,1.),2.2); S.lens(s.camera(0),s.focus,s.fst); s.S.sm=[S.shade(s.moon,(0,.5,1.4),13.,24.,1024,blur=1.5,hard=20.,out=0.)] if s.win else []
    def furnish(s,S,R): pass
    def candle(s,S,p,h=.12,e=9.):
        e=e*1.9
        p=V(*p); m=MB(); m.tube([p,p+V(0,0,h*.6),p+V(.002,0,h)],[.024,.022,.015],10); m.obj(plain('wax',(.75,.66,.50),.4,sss=.6)); f=MB(); u=np.linspace(0,1,9); f.tube([p+V(.002*math.sin(v*5),0,h+.004+.055*v) for v in u],.009*np.sin(np.pi*(u*.86+.10))**.8+.0004,8); f.obj(plain('flameb',(1,.8,.5),.5,(1.,.55,.20),14.)); S.point(p+V(0,-.02,h+.06),e,(1.,.52,.20),.02); s.lit.append(p+V(0,0,h+.04))
    def lamp(s,S,p,e=16.,k=1.): e=e*2.; town.lantern(p,k,26); q=V(*p)+V(0,0,-.28*k); S.point(q+V(0,-.03,.0),e,(1.,.50,.18),.04); s.lit.append(q)
    def done(s,t,x): return air.seas(x,s.S.cam,s.mdir,3.2) if s.win and s.skyc is RED1 else x
    def dsky(s,cam): D=cam.rays(); return np.clip((s.yb-cam.C[1])/np.maximum(D[...,1],.05),.5,s.far).astype(np.float32)
    def post(s,t,c,a,d):
        cam=s.S.cam; m=unit(V(s.win[0]-.1,s.yb,s.win[1]+.15)-cam.C) if s.win else V(0,1,.2); s.mdir=m; red=s.skyc is RED1; sky=air.sky(cam,(.010,.014,.035),(.06,.06,.12),m,s.skyc,3.2,.40,.5,(.05,.05,.10),3.,.8,.6,moonk=1.3 if red else 2.)
        L=([air.light_moon(s.moon,s.shaft,.45,.5,0)] if s.win else [])+[air.light_point(p,V(1.,.48,.17)*.034,.02) for p in s.lit]; fog=[air.fog_row(s.fogk,0,9,.45,2.2,1.),air.fog_row(s.fogk*1.2,0,.35,.9,1.6,1.5)]
        def dust(im,cam_,dep,G):
            P,R=air.box_flow(900,(-3,-4,.2),(3,3,3),(.02,0,-.01),2.,3,.05,.06); wm=sum(.10/((P-q)**2).sum(1).clip(.05) for q in s.lit) if s.lit else 0*P[:,0]; air.motes(im,cam_,P,P,.0022*R.uniform(.6,1.6,900),(wm[:,None]*V(3.,1.6,.7)+.10*V(1.,1.2,1.6))*R.uniform(.3,1.4,(900,1)),dep,s.focus,s.fst,.6,.6)
        return s.join(t,c,a,d,sky,fog,L,s.amb,(1.,.4,.1),dust if getattr(s,'solid',True) else None)
def onfloor(a,x,y,rz,k=1.,i=0): L=model(a); return put(L[i%len(L)],(x,y,0),rz,k,cen=True)
@place('attic')
class Attic(Room):
    W_=(-3.3,3.3); yb=2.4; hz=2.8; win=(.85,1.55,1.05,1.35); at=(-.3,-4.4,1.5); to=(.15,2,1.25); lens=26; cuts=(4.0,)
    def furnish(s,S,R):
        put(model('GothicBed_01')[0],(-1.35,1.15,0),180,1.1); onfloor('painted_wooden_chair_01',1.9,1.5,-140,1.); onfloor('GothicCabinet_01',2.55,.6,-90,.9); s.candle(S,(.55,2.22,.86)); t=MB(); t.box((.55,2.2,.82),(.5,.3,.05)); t.obj(s.wd,False); fr=MB(); [fr.box((-1.3+x,s.yb-.03,1.95+z),q) for x,z,q in((0,.3,(.56,.05,.06)),(0,-.3,(.56,.05,.06)),(-.25,0,(.06,.05,.66)),(.25,0,(.06,.05,.66)))]; fr.obj(s.wd,False)
@place('home')
class Home(Room):
    W_=(-4.2,4.2); win=(1.55,1.75,1.1,1.5); cuts=(4.6,6.9)
    def furnish(s,S,R):
        onfloor('vintage_grandfather_clock_01',-1.15,2.75,0,1.05); onfloor('WoodenTable_01',.35,.9,8,1.); top=.78; [onfloor('painted_wooden_chair_01',x,y,r,1.) for x,y,r in((-.75,1.0,70),(1.55,.75,-110),(-2.9,-1.6,30))]; onfloor('GothicCabinet_01',3.6,1.1,-90,.95); s.candle(S,(.35,.95,top),.14,12.)
        for x in(.0,.75): c=MB(); c.tube([(x,.75,top),(x,.75,top+.075)],[.032,.040],12); c.obj(plain('cup',(.55,.58,.62),.35))
        B=MB(); [B.box((-3.1+.02*i,2.7-.0*i,.10+.19*i),(1.1,.30,.05)) or None for i in range(1)]; [B.box((-2.6-.24*i,2.45,.10+.20*i),(.30,1.0,.06)) for i in range(9)]; [B.tube([(-2.6-.24*i,1.98,.10+.20*i),(-2.6-.24*i,1.98,1.0+.20*i)],.022,6) for i in range(9)]; B.tube([(-2.5,1.98,1.0),(-4.6,1.98,2.75)],.04,8); B.obj(s.wd,False)
@place('inn')
class Inn(Room):
    W_=(-5.2,5.2); yb=4.2; hz=3.2; win=(2.6,1.7,1.0,1.2); at=(0,-5.4,1.55); to=(0,3,1.4); cuts=(4.8,7.6); wallt='damaged_plaster'
    def furnish(s,S,R):
        for i,(x,y) in enumerate(((-2.2,1.9),(1.2,2.3),(3.3,.4),(-1.0,-.6),(-3.6,-.9))): onfloor('WoodenTable_01',x,y,R.uniform(-14,14),.95); [onfloor('painted_wooden_chair_01',x+dx,y+R.uniform(-.2,.2),r+R.uniform(-15,15),1.) for dx,r in((-.95,80),(1.0,-100))]; s.candle(S,(x+R.uniform(-.2,.2),y,.745),.10,6.)
        [s.lamp(S,(x,y,2.72),12.) for x,y in((-1.4,2.9),(2.2,1.1))]; [town.Kit() for _ in()]; b=MB(); [b.tube([(x,y,2.72),(x,y,s.hz)],.006,5) for x,y in((-1.4,2.9),(2.2,1.1))]; b.box((-3.6,3.9,1.0),(2.4,.5,.10)); b.box((-3.6,4.0,1.7),(2.4,.3,.06)); b.obj(s.wd,False); br=model('wooden_barrels_01'); [put(br[i%len(br)],(-4.4+.75*i,3.5,0),40*i,.9,cen=True) for i in range(3)]
@place('redhouse')
class RedHouse(Room):
    W_=(-2.6,2.6); yb=9.; hz=3.7; win=(0,2.2,1.5,2.4); at=(0,-5.4,1.6); to=(0,6,1.75); lens=27; cuts=(5.2,9.2); wallt='quatrefoil_jacquard_fabric'; wtint=(.62,.10,.10); floort='wood_floor_worn'; ftint=(.30,.12,.10); moon=unit(V(.12,1,.42)); focus=9.
    def furnish(s,S,R):
        cm=pbr('rough_linen',2.2,(.42,.03,.04),1.,.85,.6,key='rcu',dist=.01); 
        for k,(x,y) in enumerate([(sx*2.42,y) for y in(-2.4,.6,3.6,6.6) for sx in(-1,1)]):
            u=np.linspace(0,1,50); v=np.linspace(0,1,24); U,W=np.meshgrid(u,v); X=x-np.sign(x)*(.05+.07*np.sin(U*34+k)+.10*W*np.sin(U*7+k)); Y=y+(U-.5)*(1.35-.55*np.exp(-((W-.62)/.13)**2)); Z=3.5-3.4*W; n=50; j,i=np.meshgrid(np.arange(23),np.arange(49),indexing='ij'); a=(j*n+i).ravel(); mesh(np.stack([X,Y,Z],-1).reshape(-1,3),np.stack([a,a+1,a+n+1,a+n],-1),cm)
        for y in(-1.,2.2,5.2): [s.candle(S,(sx*2.25,y,1.55),.13,8.) for sx in(-1,1)]; b=MB(); [b.box((sx*2.4,y,1.53),(.42,.16,.05)) for sx in(-1,1)]; b.obj(s.wd,False)
        onfloor('GothicCabinet_01',-1.95,7.6,90,.95); onfloor('painted_wooden_chair_01',1.6,4.3,-60,1.); [put(m,(0,3.0,2.45),0,1.) for m in model('Chandelier_01')]; s.lit.append(V(0,3.,2.6)); S.point((0,3.,2.5),20.,(1.,.5,.2),.15); mesh(*plane(-.8,.8,-9,8.6,.012),pbr('quatrefoil_jacquard_fabric',1.4,(.50,.05,.06),1.,.95,.4,key='carp'))
# ------------------------------------------------------------------ stone and water below
class Vault(Room):
    """two rows of pillars, round arches between them, the dark behind"""
    W_=(-4.2,4.2); yb=17.; hz=4.4; win=None; wallt='medieval_blocks_02'; wtint=(.30,.34,.42); floort='medieval_blocks_02'; ftint=(.24,.27,.34); at=(0,-5.2,1.6); to=(0,8,1.8); lens=26; cuts=(6.4,12.); fogk=.085; far=40.; water=None; span=2.0; pr=.34; focus=9.
    def build(s,S):
        Room.build(s,S); 
        if s.water is not None:
            t=newmat('pool'); g=t.n('ShaderNodeNewGeometry'); w=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':3.,'Detail':3.}); b=t.n('ShaderNodeBump',{'Strength':.12,'Distance':.03,'Height':w.outputs[0]}); e=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.004,.010,.014,1),'Roughness':.04,'Normal':b.outputs[0],'Specular IOR Level':.6}); t.n('ShaderNodeOutputMaterial',{'Surface':e.outputs[0]}); mesh(*plane(-9,9,-9,17,s.water),t.m)
        o=S.area((0,14.5,3.2),(0,4,1.2),420,(.42,.62,1.),3.2); o.visible_glossy=s.water is None
    def furnish(s,S,R):
        m=pbr('medieval_blocks_02',.7,(.34,.38,.46),.4,.8,1.2,moss=.2,key='pil',dist=.05); K=MB(); st=3.0
        for i in range(7):
            y=-2.6+st*i
            for sx in(-1,1):
                x=sx*s.span; K.tube([(x,y,-1.5),(x,y,.12)],[s.pr*1.35]*2,12); K.tube([(x,y,.10),(x,y,.24),(x,y,2.3),(x,y,2.42)],[s.pr*1.3,s.pr,s.pr*.93,s.pr*1.0],16,.05,i); K.tube([(x,y,2.40),(x,y,2.62)],[s.pr*1.05,s.pr*1.5],12); K.box((x,y,2.70),(s.pr*3.1,s.pr*3.1,.16),None,.02,i)
            a=np.linspace(0,np.pi,17); K.tube(np.stack([np.cos(a)*s.span,np.full(17,y),2.75+np.sin(a)*(s.hz-2.95)],1),.20,8,.06,i)
            for sx in(-1,1): 
                if i<6: K.tube(np.stack([np.full(17,sx*s.span),y+st/2-np.cos(a)*st/2,2.75+np.sin(a)*1.0],1),.16,8,.06,i+9)
        K.obj(m); s.more(S,R)
    def more(s,S,R): pass
@place('crypt')
class Crypt(Vault):
    def more(s,S,R):
        m=pbr('rock_boulder_cracked',.8,(.36,.40,.48),.35,.85,1.2,.0,key='sarc',dist=.05); K=MB()
        for i,y in enumerate((-1.1,1.9,4.9,7.9,10.9)):
            for sx in(-1,1): 
                x=sx*3.25; K.box((x,y,.38),(1.0,2.1,.76),None,.03,i); K.box((x+R.uniform(-.06,.06)*sx,y,.84),(1.15,2.25,.18),Rz(R.uniform(-5,5)),.03,i+7)
                if (i+sx)%3!=0: s.candle(S,(x+R.uniform(-.2,.2),y-.7,.93),R.uniform(.05,.13),4.5)
        bevel(K.obj(m,False),.03)
@place('cistern')
class Cistern(Vault):
    water=.10; ftint=(.10,.14,.18)
    def more(s,S,R):
        for x,y in((-.6,2.2),(1.0,6.6)): s.lamp(S,(x,y,2.35),16.); b=MB(); b.tube([(x,y,2.35),(x,y,4.3)],.010,5); b.obj(town.MATS['iron']())
        B=MB(); [B.box((3.4,5.+.0*i,.05+.18*i),(1.2,.34,.16),None,.02,i) or None for i in range(0)]; [B.box((-3.3,3.+.32*i,.02+.17*i),(1.3,.34,.20),None,.02,i) for i in range(12)]; B.obj(s.wall,False); d=MB(); [d.box((sx*4.05,y,1.25),(.12,.95,2.0)) for sx,y in((1,1.5),(1,7.5),(-1,9.))]; d.obj(plain('door',(.006,.007,.012),.9),False)
@place('road')
class Under_(Vault):
    span=1.35; pr=.26; W_=(-2.4,2.4); hz=3.5; at=(0,-5.,1.45); to=(0,8,1.35); wallt='mossy_rock'; wtint=(.26,.29,.33)
    def more(s,S,R):
        s.lamp(S,(.35,4.2,.55),14.); B=MB(); 
        for i in range(60): x=R.normal(0,.7); y=R.uniform(-3.5,14); B.box((x,y,.015+.02*R.uniform()),(.15,.21,.006),Rz(R.uniform(0,360))@Rx(R.normal(0,6)))
        B.obj(pbr('rough_linen',3.,(.62,.56,.44),.6,.9,.3,key='pages'),False)
@place('stair')
class Stairs(Vault):
    span=3.4; W_=(-5.4,5.4); hz=6.6; yb=13.; win=(0,4.7,1.7,2.4); at=(0,-6.4,1.7); to=(0,8,2.9); lens=25; cuts=(7.4,12.5); moon=unit(V(.10,1,.42)); fogk=.07
    def more(s,S,R):
        B=MB(); [B.box((0,2.2+.36*i,.09+.18*i),(3.6-.03*i,.42,.20),Rz(R.normal(0,.4)),.02,i) for i in range(18)]; [B.box((sx*(1.95-.015*i),2.2+.36*i,.50+.18*i),(.30,.40,.90),None,.02,i+20) for i in range(18) for sx in(-1,1)]; bevel(B.obj(pbr('medieval_blocks_02',.8,(.36,.38,.46),.4,.75,1.1,key='step',dist=.04),False),.015)
        for i in range(0,18,2): [s.candle(S,(sx*(1.95-.015*i),2.2+.36*i,.95+.18*i),R.uniform(.05,.14),5.) for sx in(-1,1)]
        cm=pbr('quatrefoil_jacquard_fabric',1.4,(.42,.05,.06),1.,.95,.4,key='carp'); C=MB(); [C.box((0,2.17+.36*i,.115+.18*i),(1.5,.44,.175)) for i in range(18)]; C.obj(cm,False)
@place('dark')
class Dark(Room):
    W_=(-9,9); yb=16.; hz=7.; win=None; fogk=.05; at=(0,-5.6,1.5); to=(0,8,1.6); lens=27; cuts=(7.5,12.5); wtint=(.02,.022,.03); ftint=(.05,.055,.07); floort='medieval_blocks_02'; wallt='damaged_plaster'
    def build(s,S):
        Room.build(s,S); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type=='MESH' and o.name.startswith('mb') and o.data.materials and o.data.materials[0]==s.wd]
        for i,(x,y,r,k) in enumerate(((0,8.5,0,1.),(-3.4,5.6,18,.95),(3.5,6.6,-16,.95),(-5.8,10.5,24,1.05),(6.1,11.5,-22,1.05),(-1.9,13,6,1.),(2.6,3.0,-30,.9))):
            K=MB(); op=i==0; Q=Rz(r); b=lambda c,d,R_=None: K.box(V(x,y,0)+Q@(V(*c)*k),V(*d)*k,Q if R_ is None else Q@R_,.006,i); [b((sx*.56,0,1.1),(.14,.18,2.2)) for sx in(-1,1)]; b((0,0,2.26),(1.30,.20,.15)); 
            if op: o=Rz(-62); c=V(-.48,0,1.08)+o@V(.47,0,0); b(c,(.94,.05,2.12),o)
            else: b((0,.02,1.08),(.96,.05,2.12)); b((.36,-.03,1.0),(.05,.06,.05))
            bevel(K.obj(pbr('medieval_wood',.8,(.26,.21,.21),.6,.6,.8,key='dd'),False),.006)
        q=mesh([(-.48,8.62,.02),(.48,8.62,.02),(.48,8.62,2.16),(-.48,8.62,2.16)],[(0,1,2,3)],plain('beyond',(1,.8,.6),.5,(1.,.56,.24),3.2)); S.point((0,8.2,1.2),70.,(1.,.55,.24),.2); s.lit=[V(0,8.3,.6),V(0,8.3,1.5)]
