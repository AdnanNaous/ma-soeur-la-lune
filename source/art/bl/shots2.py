"""The other films: the fall, the bed, under the ice, the embrace, the lights, the two crosses, the Keeper, the key picture."""
from shots import *
from drift import *
import town
def tint(o,name,e=None,c=None):
    """changes the light of a pane while the film runs"""
    n=[q for m in o.data.materials for q in m.node_tree.nodes if q.type=='EMISSION']
    for q in n:
        if c is not None: q.inputs['Color'].default_value=(*c,1)
def redwhite(u,r=V(1.,.085,.040),w=V(.92,.97,1.06)): return r*(1-u)+w*u
# ------------------------------------------------------------------ the fall
@film('s_fall',16.)
class Fall(Shot):
    """red moon that stands still over the roofs. Something small and cold comes down and goes in at the one lit window"""
    lens=33; fst=4.; moon=unit(V(.245,1,.325)); hit=13.8; cost=1.2; blood=4.6
    def build(s,S):
        def h(x,y): return .16*fbm(x,y,.45,4,4)+.05*fbm(x,y,2.4,6,3)+.35*np.clip((np.abs(x-.1*np.sin(y*.3))-2.2)/2.5,0,1)*np.clip((14-y)/5,0,1)
        s.h=h; gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y)))); terrain(h,-34,34,-9,60,360,380,snowmat(),py=1.3)
        A,pa=town.house(4.6,5.2,2.3,2.3,4.1,3,('g',),1,-1.15,(.035,.03)); B,pb=town.house(4.0,5.,2.2,2.5,4.7,8,(),-1,1.,(-.05,-.03)); C,pc=town.house(5.4,5.4,2.4,2.0,3.5,14,(),1,1.3,(.03,-.04)); D,pd=town.house(3.7,4.6,2.6,2.8,4.9,22,(),-1,-.9,(.06,.05))
        T=[A,B,C,D]; Ch=[pa,pb,pc,pd]; s.smoke=[]
        def house(k,x,y,rz,sc=1.):
            L=[put(m,(x,y,gz(x,y)-.12),rz,sc) for m in T[k]]; M=np.array(M4((x,y,gz(x,y)-.12),rz,sc)); 
            if k!=0 or (x,y)==s.hero: s.smoke.append((ap(M,Ch[k]['chim']),k+x))
            return L,M
        s.hero=(-1.9,12.6); L,M=house(0,*s.hero,9,1.); s.win=ap(M,pa['g']); s.pane=[o for o in L if any('glow' in (m.name if m else '') for m in o.data.materials)]
        for q in((1,-8.2,8.4,38,1.),(2,5.9,12.4,-24,1.),(3,9.6,6.4,-52,1.05),(3,-9.8,17.5,22,1.05),(1,2.6,20.5,-6,1.),(2,-5.2,22.5,10,1.1),(1,10.4,19.5,-24,1.1),(2,-13.5,25,20,1.15),(3,6.4,28.5,-10,1.1),(2,14.5,30,-20,1.2),(1,-.6,31,4,1.15),(3,-8.5,33,8,1.2),(2,-13.6,3.4,60,1.),(1,14.4,1.5,-66,1.)): house(*q)
        # the church
        K=town.Kit(); K['stone'].box((0,0,5.),(3.6,3.6,11.),None,.05,1); K['stone'].box((0,0,10.6),(4.,4.,.4),None,.05,2); K['slate'].add(np.array([(-2,-2,10.8),(2,-2,10.8),(2,2,10.8),(-2,2,10.8),(.15,0,19.)]),[(0,1,4,4),(1,2,4,4),(2,3,4,4),(3,0,4,4)]); K['iron'].tube([(.15,0,18.8),(.15,0,20.4)],.05,6); K['iron'].tube([(-.35,0,19.7),(.65,0,19.7)],.05,6); K['dark'].box((0,-1.82,8.6),(1.1,.1,1.9)); K['stone'].box((0,5.,3.),(5.,9.,6.),None,.05,4); [put(m,(4.4,40,-.3),-8,1.15) for m in K.out()]
        for x,y,H,r,l,sd in((-4.9,6.9,6.8,.20,.1,5),(8.0,14.5,8.,.24,-.1,12),(3.1,8.4,5.2,.14,-.12,31)): [setattr(o,'matrix_world',M4((x,y,gz(x,y)-.1),sd*20)) for o in tree(sd,H,r,l,4,1.)]
        town.picket(h,-4.8,-1.2,lambda x: 9.0+.12*x,26,3,.95); town.picket(h,2.4,7.8,lambda x: 8.6-.15*x,36,5,.95)
        W=town.Kit(); [W['stone'].box((math.cos(a)*.62,math.sin(a)*.62,.32),(.36,.24,.68),Rz(math.degrees(a)+90),.03,i) for i,a in enumerate(np.linspace(0,2*np.pi,12,endpoint=False))]; [W['wood'].tube([(sx*.62,0,.5),(sx*.60,0,1.75)],.06,6) for sx in(-1,1)]; W['wood'].tube([(-.75,0,1.45),(.75,0,1.45)],.05,6); town.roof(W,1.3,1.1,1.75,.55,.2,.04,5,3,.10); [put(m,(2.9,5.7,gz(2.9,5.7)-.1),24,.95) for m in W.out()]
        grass(S,h,-9,9,-6,9,9000,.22,3,snow=.8,dens=lambda x,y: np.clip(.05+1.9*fbm(x,y,.8,9,3),0,1)*(np.abs(x)>1.7)); grass(S,h,-5,5,-4.6,-2.2,1500,.5,5,lambda x,y: np.clip(.3+2.2*fbm(x,y,1.3,4,3),0,1)*(np.abs(x)>1.2),name='grass')
        S.world((.045,.065,.13),1.1,s.moon,(1.,.25,.15),1.); S.sun(unit(V(.42,1,.62)),1.9,(.58,.70,1.),1.6,'moon'); S.sun(unit(V(-.7,-.5,.8)),.40,(.45,.60,1.),12.); S.sun(unit(V(-.45,-1,.62)),.85,(.42,.55,1.),20.); s.star=S.point((0,0,50),0.,(.62,.80,1.),.06,'star'); s.wl=S.point(s.win+V(.05,-.55,-.1),46,(1.,.50,.18),.12,'win'); s.flash=S.point(s.win+V(.1,-.8,0),0,(.62,.80,1.),.2,'flash')
        s.bead=mesh(*core.ball((0,0,0),1.,None,16,12)[:2],plain('bead',(1,1,1),.5,(.80,.90,1.),9.)); S.lens(s.camera(0),16,s.fst); S.sm=[S.shade(unit(V(.30,1,.52)),(0,10,4),46,90,900)]
    def path(s,t):
        """keys on the screen (x, y, distance): out of the top beside the moon, over the roofs, across the front, in at the window"""
        t=min(max(t,3.6),s.hit); k=((3.6,.735,-.06,60.),(6.6,.665,.13,46.),(9.4,.625,.215,30.),(11.6,.575,.215,18.),(12.9,.525,.235,14.)); c=s.camera(s.hit); w=c.px(s.win+V(0,-.35,0)); k=k+((s.hit,w[0]/c.W,w[1]/c.H,float(np.linalg.norm(s.win+V(0,-.35,0)-c.C))),); T=[q[0] for q in k]; i=min(max(np.searchsorted(T,t)-1,0),len(k)-2); u=(t-T[i])/(T[i+1]-T[i]); g=lambda j: np.array(k[min(max(j,0),len(k)-1)][1:])*1.; L=lambda q: np.array([q[0],q[1],math.log(q[2])]); a,b,c_,d=[L(g(i+j)) for j in(-1,0,1,2)]; dt=T[i+1]-T[i]; m0=(c_-a)/max(T[i+1]-T[max(i-1,0)],1e-3)*dt; m1=(d-b)/max(T[min(i+2,len(k)-1)]-T[i],1e-3)*dt; q=b*(2*u**3-3*u*u+1)+m0*(u**3-2*u*u+u)+c_*(3*u*u-2*u**3)+m1*(u**3-u*u); cam=s.camera(t); v=cam.B[2]+cam.B[0]*(q[0]*2-1)*cam.tx+cam.B[1]*(1-q[1]*2)*cam.ty; return cam.C+unit(v)*math.exp(q[2])
    def where(s,t): return float(np.clip((t-3.6)/(s.hit-3.6),0,1))**1.75
    def camera(s,t): u=core.sst(0,1,t/13.5); return Cam((.9-1.1*u,-7.4+2.6*u,6.6-4.1*u),(2.7*(1-u)-1.05*u,12,8.8*(1-u)+4.75*u),s.lens+1*u,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,17.,s.fst); S.wind.blow(t,(-1,.2),.4); u=s.where(t); p=s.path(t); on=3.6<t<s.hit; s.p=p; s.bead.matrix_world=M4(p,0,.0035*np.linalg.norm(p-cam.C)+.02); s.bead.hide_render=not on; s.star.location=p-cam.B[2]*.0+V(0,-.15,.05); s.star.data.energy=(120+420*u) if on else 0.; k=smooth(s.hit-.02,s.hit+.05,t); d=math.exp(-max(0,t-s.hit)*2.6); s.k,s.d=k,d; fl=1+.06*math.sin(t*9)+.04*math.sin(t*15)
        s.wl.data.energy=46*fl*(1-k)+k*(40+12*math.sin(t*5.)); s.wl.data.color=(1.,.50,.18) if k<.5 else (.60,.80,1.); s.flash.data.energy=k*900*d
        for o in s.pane: tint(o,'',None,(1.,.50,.17) if k<.5 else tuple(np.array((.50,.74,1.05))*(1.1+2.4*d)))
    def lensonly(s,t): s.S.cam=s.camera(t); s.p=s.path(t); s.k=smooth(s.hit-.02,s.hit+.05,t); s.d=math.exp(-max(0,t-s.hit)*2.6)
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(-.25,.08,0)*t; sky=air.sky(cam,(.007,.011,.030),(.045,.055,.11),s.moon,V(1.,.085,.040),4.6,.15,.6,(.040,.052,.11),t,1.1,.35,drift=.003,moonk=1.25); on=3.6<t<s.hit; u=s.where(t); wc=V(1.,.48,.16)*.16*(1-s.k)+V(.45,.68,1.)*s.k*(.16+2.2*s.d)
        L=[air.light_moon(s.moon,V(.80,.10,.06)*.22,.95,.90,-1),air.light_moon(unit(V(.30,1,.52)),V(.11,.165,.31),.62,.45,0),air.light_point(s.win+V(0,-.45,0),wc,.10)]+([air.light_point(s.p,V(.55,.75,1.)*(.10+.30*u),.03)] if on else [])
        fog=[air.fog_row(.009,0,16,.35,10,12.),air.fog_row(.085,.0,1.3,.95,4.0,7.),air.fog_row(.030,0,4.5,.9,7,12.)]
        def smoke(im,cam_,dep,G):
            for q,(p,ph) in enumerate(s.smoke):
                if p[1]<5: continue
                n=46; a_=(np.arange(n)+(t*1.4+ph)%1)/n; P=p+np.stack([-1.9*a_**1.2+.22*np.sin(a_*9-t*.7+ph),.4*a_+.1*np.cos(a_*7+t*.6),3.4*a_**.8],1); r=(.10+.55*a_)*cam.W/(cam.tx*2)/np.linalg.norm(P-cam.C,axis=1); X=cam.px(P); f=np.minimum(a_*8,1)*(1-a_)**1.4; e=(np.pi*r*r)[:,None]*f[:,None]*V(.020,.027,.045)[None]; air._splat(im,np.concatenate([X[:,:2],X[:,:2],r[:,None],e],1),np.linalg.norm(P-cam.C,axis=1),dep.astype(np.float32),1.6)
        def trail(im,cam_,dep,G):
            if not 3.6<t<s.hit+1.2: return
            n=260; R=np.random.RandomState(4); q=R.uniform(0,1.5,n); tt=t-q; ok=(tt>3.6)&(tt<s.hit); P=np.array([s.path(x) for x in tt]); P=P+R.normal(0,1,(n,3))*(.03+.16*q[:,None])+V(-.25,0,-.35)*q[:,None]; f=(1-q/1.5)**1.6*(.4+R.uniform(0,1,n)); air.motes(im,cam_,P[ok],P[ok],np.full(n,.007+.0007*np.linalg.norm(s.p-cam_.C))[ok],(f[:,None]*V(2.4,3.2,4.4)[None]*1.6)[ok],dep,16,6.)
            if on: air.motes(im,cam_,s.p[None],s.p[None],np.array([.035+.0042*np.linalg.norm(s.p-cam_.C)]),V(26,32,40)[None],dep,16,6.)
            if t>=s.hit: r=t-s.hit; n=150; v=R.normal(0,1,(n,3))*V(1.,.5,1.)+V(0,-1.1,.5); P=s.win+V(0,-.1,0)+v*(1-math.exp(-r*3))*.7+V(0,0,-1.)*r*r; air.motes(im,cam_,P,P,np.full(n,.016),np.full((n,1),(1-r/1.2)**2)*V(5,7,9)[None],dep,16,6.)
        lit=(lambda P: V(.55,.75,1.)[None]*1.5/((P-s.p)**2).sum(1,keepdims=True).clip(.05)) if on else None
        fl=many(smoke,trail,snowfall(cam,t,2600,(-11,-6.8,0),(11,16,11),(-.35,.08,-.5),.006,(.75,.9,1.25),1,focus=16,lit=lit,fst=4.))
        return s.join(t,c,a,d,sky,fog,L,(.008,.012,.028),w,fl)
# ------------------------------------------------------------------ the bed
def musicbox():
    """a small dark box, lid open, a brass comb and a moon that turns"""
    K=town.Kit(); w=town.mat('wood'); b=K['wood']; b.box((0,0,.012),(.26,.18,.024)); [b.box((sx*.124,0,.06),(.012,.18,.10)) for sx in(-1,1)]; [b.box((0,sy*.084,.06),(.26,.012,.10)) for sy in(-1,1)]; L=town.Kit(); L['wood'].box((0,.0,.09),(.27,.014,.18)); lid=[put(m,(0,.095,.108),0,1.,-16) for m in L.out()]
    br=plain('brass',(.62,.42,.16),.28,metal=.95); K[br].tube([(-.09,.02,.055),(.06,.02,.055)],.024,14); 
    for k in range(11): K[br].box((-.085+k*.014,-.03,.058),(.009,.055,.004))
    K[plain('velvet',(.22,.02,.03),.95,sheen=.8)].box((0,0,.027),(.236,.156,.006)); k=[put(m) for m in K.out()]; q=MB(); a=np.linspace(-2.0,2.0,22); q.tube([(.034*math.cos(x),0,.052*0+.034*math.sin(x)) for x in a],[.001]+[.0085*math.sin(math.pi*(i+1)/22)**.7+.001 for i in range(20)]+[.001],8); q.tube([(0,0,-.075),(.0,0,-.034)],.0018,5); mo=q.obj(plain('moonb',(1.,.80,.45),.3,(1.,.66,.28),1.6)); return k+lid,mo
@film('s_bed',14.)
class Bed(Shot):
    """white moon through the window, dust in it. Two sisters, one bed, one small warm light"""
    lens=40; fst=2.; moon=unit(V(1.33,.70,.66)); amb=(.004,.007,.016); blo=.25; far=30.; cost=.6; every=4
    def build(s,S):
        P=town.pbr; wall=P('quatrefoil_jacquard_fabric',1.1,(.30,.38,.60),.35,.92,.5,key='wall'); wd=P('medieval_wood',.8,(.26,.20,.20),.6,.55,.7,key='bed',wet=.12); pl=P('wood_floor_worn',.6,(.34,.27,.26),.5,.6,.7,key='fl',wet=.1); lin_=P('rough_linen',1.6,(.62,.64,.74),.2,.85,.5,key='li',dist=.01)
        K=MB(); wx,wz,ww,wh=1.30,1.62,.92,1.18; yb=1.62; s.wc=V(wx,yb,wz)
        for x0,x1,z0,z1 in((-4,wx-ww/2,0,3.4),(wx+ww/2,4.2,0,3.4),(wx-ww/2,wx+ww/2,0,wz-wh/2),(wx-ww/2,wx+ww/2,wz+wh/2,3.4)): K.box(((x0+x1)/2,yb+.05,(z0+z1)/2),(x1-x0,.10,z1-z0))
        K.box((0,-1.6,3.05),(8.4,7.,.2)); K.box((3.6,-1.6,1.5),(.2,7,3.4)); K.box((-3.4,-1.6,1.5),(.2,7,3.4)); K.obj(wall,False); B=MB(); B.box((0,yb-.02,.42),(8,.05,.10)); B.box((0,yb-.03,.10),(8,.04,.22)); [B.box((-4+.42*i,yb-.015,.22),(.035,.04,.42)) for i in range(20)]
        for sx in(-1,1): B.box((wx+sx*(ww/2+.035),yb-.02,wz),(.09,.10,wh+.16))
        B.box((wx,yb-.02,wz+wh/2+.05),(ww+.24,.12,.11)); B.box((wx,yb-.07,wz-wh/2-.03),(ww+.30,.24,.06)); B.box((wx,yb+.05,wz),(.036,.05,wh)); B.box((wx,yb+.05,wz+.14),(ww,.05,.036)); 
        # the bed
        n=26; x=np.linspace(-1.06,1.06,n); top=.94+.25*np.cos(x/1.06*np.pi/2)**.8; F=np.stack([np.stack([x,0*x+1.22,0*x+.2],1),np.stack([x,0*x+1.22,top],1),np.stack([x,0*x+1.29,top],1),np.stack([x,0*x+1.29,0*x+.2],1)]); j,i=np.meshgrid(np.arange(3),np.arange(n-1),indexing='ij'); a=(j*n+i).ravel(); B.add(F.reshape(-1,3),np.stack([a,a+1,a+n+1,a+n],-1)); B.tube(np.stack([x,0*x+1.24,top+.01],1),.042,10); B.tube(np.stack([x*.86,0*x+1.215,top-.12],1),.014,8)
        for sx in(-1,1): B.tube([(sx*1.09,1.25,0),(sx*1.09,1.25,1.05)],[.055,.05],10); q=core.ball((sx*1.09,1.25,1.11),(.065,.065,.075),None,14,10); B.add(q[0],np.concatenate([q[1],q[1][:,2:]],1)); B.box((sx*1.02,.1,.42),(.06,2.4,.26))
        o=B.obj(wd,False); bevel(o,.006); mesh(*plane(-5,5,-4,2,0.),pl); s.lin_=lin_
        mt=MB(); mt.box((0,.05,.50),(2.0,2.4,.26)); bevel(mt.obj(lin_,True),.06,4)
        for sx in(-1,1): s.pillow((sx*.40,.98,.74),lin_,sx)
        # table, music box, candle, a picture, curtains
        t=MB(); t.box((1.45,.86,.62),(.62,.52,.04)); [t.box((1.45+a*.26,.86+b*.21,.31),(.05,.05,.62)) for a in(-1,1) for b in(-1,1)]; t.box((1.45,.86,.52),(.54,.44,.12)); bevel(t.obj(wd,False),.008); s.mb=V(1.36,.76,.642); L,s.cr=musicbox()
        for o in L: o.matrix_world=M4(s.mb,-24)@o.matrix_world
        cd=MB(); cd.tube([(1.63,.98,.64),(1.63,.98,.76),(1.633,.98,.78)],[.024,.022,.014],12); cd.obj(plain('wax',(.75,.66,.50),.4,sss=.6)); fl=MB(); u=np.linspace(0,1,9); fl.tube([(1.633+.002*math.sin(v*5),.98,.785+.052*v) for v in u],.009*np.sin(np.pi*(u*.86+.10))**.8+.0004,10); s.fl=fl.obj(plain('flameb',(1,.8,.5),.5,(1.,.55,.20),14.)); S.point((1.63,.98,.82),7.,(1.,.52,.20),.02,'candle'); S.point(s.mb+V(0,-.03,.15),4.0,(1.,.58,.24),.05,'box')
        fr=MB(); [fr.box((-.92+a,yb-.03,1.98+b),q) for a,b,q in((0,.27,(.50,.05,.06)),(0,-.27,(.50,.05,.06)),(-.22,0,(.06,.05,.60)),(.22,0,(.06,.05,.60)))]; bevel(fr.obj(P('medieval_wood',1.2,(.36,.26,.16),.7,.5,.7,key='fr'),False),.012); mesh([(-1.12,yb-.012,1.73),(-.72,yb-.012,1.73),(-.72,yb-.012,2.23),(-1.12,yb-.012,2.23)],[(0,1,2,3)],plain('pic',(.05,.07,.12),.5)); m=MB(); m.tube([(-.92+.085*math.cos(x_),yb-.02,2.0+.085*math.sin(x_)) for x_ in np.linspace(-2.1,2.1,18)],[.001]+[.02*math.sin(math.pi*(i+1)/18)**.7 for i in range(16)]+[.001],6); m.obj(plain('pm',(.55,.58,.66),.6))
        s.cur=[]
        for sx in(-1,1): s.cur.append((sx,mesh(*s.curtain(sx,0.),P('velour_velvet' if False else 'rough_linen',2.2,(.42,.10,.14),.9,.9,.6,key='cu',dist=.01),name='curtain')))
        s.nx,s.ny=110,96; bx=np.linspace(-1.20,1.20,s.nx); by=np.linspace(-1.45,.46,s.ny); s.BX,s.BY=np.meshgrid(bx,by); j,i=np.meshgrid(np.arange(s.ny-1),np.arange(s.nx-1),indexing='ij'); a=(j*s.nx+i).ravel(); s.bl=mesh(s.blanket(0.),np.stack([a,a+1,a+s.nx+1,a+s.nx],-1),P('knitted_fleece' if False else 'rough_linen',1.3,(.22,.31,.58),.6,.95,.9,key='bl',dist=.02),name='blanket'); sm=s.bl.modifiers.new('s','SOLIDIFY'); sm.thickness=.03; sm.offset=1; s.fold=mesh(*s.foldover(0.),lin_,name='fold')
        S.world((.05,.075,.15),.35); S.sun(s.moon,17.,(.80,.90,1.),1.0,'moon'); S.area((wx-.1,yb+.35,wz+.2),(0,.2,.8),26,(.62,.76,1.),1.1); S.area((-2.2,-2.0,2.7),(0,.6,.8),85,(.42,.55,1.),2.); S.only(S.area((1.5,.1,1.35),(0,.9,.95),9,(1.,.62,.34),.5)); S.only(S.area((.9,1.5,2.0),(0,.9,.95),26,(.78,.88,1.),.7))
        def lie(sx,z=.80):   # sx: which half of the bed; the two turn to each other
            return ry(-sx*24)@rz_(sx*7)@rx(-83)
        s.hold=V(.0,.33,.0)
        def girl(sx,who):
            def f(t):
                br=.5+.5*math.sin(t*2*math.pi/4.2+(0 if sx<0 else 1.1)); top=lambda x,y: float(s.height(np.array(x),np.array(y),t))
                def world(m):
                    sd='l' if sx<0 else 'r'; tp=top(.0,.20)+.035; tgt=V(sx*.115,.225,top(sx*.115,.2)+.045); ik(m,sd,tgt,V(sx*.35,.2,-.9),1); grip(m,sd,V(-sx*.01,.205+.018*sx,tp+(.022 if sx<0 else .050)),V(-sx*.7,.25*sx,-.75)); o='r' if sx<0 else 'l'; ik(m,o,V(sx*.52,.02,.70),V(sx*.9,.1,-.4),1)
                def fix(m):  # heads lie side by side on the pillow and touch
                    H=(m[BI['Head']]@core.IREST[BI['Head']]); c=ap(H,HC); return V(sx*.178,.93,.955+.004*br)-c
                return dict(L=[('Idle_Loop',0,1)],R=lie(sx),pitch=4,hyaw=0,roll=0,fix=fix,world=world)
            return f
        keep=lambda q: q.get('part') not in('skirt','leg','belt')
        def dress(sx):
            def d(P,mo,i,t):
                H=mo.at('Head',i); fl=lambda x,y: .80+.05*np.cos(np.clip((x-sx*.4)/.42,-1,1)*1.4)+0*y; out=[]
                for q in P:
                    if not keep(q): continue
                    if q.get('kind')=='hair': G0=np.stack([ap(H,l['P']) for l in s.act['m' if sx<0 else 'e'][0].fig.H]); G1=restrand(G0,V(sx*.35,.10,-.90),1.,0.,.25,sx+2.,H,floor=fl,curl=.5,start=.34); q['P']=np.where((q['body']>0)[:,None,None],G1,G0*.75+restrand(G0,V(sx*.8,.1,-.35),.55,0.,.3,sx+2.,H,floor=fl,curl=.4,start=.45)*.25)
                    out.append(q)
                return out
            return d
        s.cast('m','margaux_g',girl(-1,'m'),dict(eyes=.13,drag=0.,wave=0,amp=.0),110,.0017,deform=dress(-1)); s.cast('e','elodie',girl(1,'e'),dict(eyes=.13,drag=0.,wave=0,amp=.0),110,.0017,deform=dress(1))
        S.lens(s.camera(0),3.6,s.fst); s.people(0); s.step(0); S.sm=[S.shade(s.moon,(.6,.6,1.2),7.,14.,1024,blur=1.0,hard=30.,out=0.)]
    def pillow(s,p,m,sx):
        X=core.ball((0,0,0),1.,None,48,30)[0]; f=core.ball((0,0,0),1.,None,48,30)[1]; e=lambda q,k: np.sign(q)*np.abs(q)**k; x,y,z=e(X[:,0],.55),e(X[:,1],.55),X[:,2]; r=fbm(x*1.3+sx*3,y*1.3,1.6,5,3); dent=np.exp(-((x+sx*.35)**2/.22+(y)**2/.30)); v=np.stack([x*.42*(1+.05*r),y*.27*(1+.06*r),z*.105*(1+.5*r)*(1-.45*dent*(z>0))+.02*(z>0)*fbm(x*3,y*3,2.,sx+7,3)],1); o=mesh(v,f,m,name='pillow'); o.matrix_world=M4(p,sx*-5,1.,14)
    def height(s,x,y,t):
        b=.655+.030*fbm(x,y,1.6,3,4); 
        for sx in(-1,1):
            br=.5+.5*np.sin(t*2*np.pi/4.2+(0 if sx<0 else 1.1)); w=.215+.02*np.sin(y*5); c=sx*(.33+.07*np.clip((.4-y),0,2)); l=1.0 if sx<0 else .86; pr=.185*np.clip((y+1.28*l)/.28,0,1)**.6*(1-.28*np.clip(-(y+.05)/.9,0,1))+.012*br*np.exp(-((y-.28)/.22)**2); b=np.maximum(b,.655+pr*np.exp(-np.abs((x-c)/(w*1.12))**2.1)) 
        fo=.5*np.sin(x*9+y*2.2+1.5*np.sin(y*3))+.5*np.sin(x*17-y*3.+2*np.sin(y*2.1+x)); return b+.014*fo*np.clip(1.2-np.abs(x)/1.1,0,1)+.02*fbm(x*2,y*2,2.2,9,3)
    def blanket(s,t):
        x,y=s.BX,s.BY; ex=np.clip((np.abs(x)-.98)/.22,0,1); z=s.height(np.clip(x,-1.,1.),y,t); z=cv2.GaussianBlur(z.astype(np.float32),(0,0),1.4,borderType=cv2.BORDER_REPLICATE).astype(float); z=z-.42*ex**1.1; X=np.sign(x)*np.minimum(np.abs(x),1.02+.05*np.sin(y*11)*ex+.02*ex); return np.stack([X,y,z],-1).reshape(-1,3)
    def foldover(s,t):
        x=np.linspace(-1.05,1.05,90); y0=.46+.02*np.sin(x*7); prof=[(-.02,.004),(.0,.045),(-.05,.062),(-.13,.058),(-.21,.044),(-.215,.02)]; R=[]
        for dy,dz in prof: y=y0+dy+.012*np.sin(x*11+dy*20); z=s.height(np.clip(x,-1,1),np.minimum(y,.46),t); z=cv2.GaussianBlur(z.astype(np.float32).reshape(1,-1),(0,0),1.6).ravel(); R.append(np.stack([x,y,z+dz-.40*np.clip((np.abs(x)-.98)/.1,0,1)**1.2*.4],1))
        P=np.array(R); n=90; j,i=np.meshgrid(np.arange(len(prof)-1),np.arange(n-1),indexing='ij'); a=(j*n+i).ravel(); return P.reshape(-1,3),np.stack([a,a+1,a+n+1,a+n],-1)[:,::-1]
    def curtain(s,sx,t):
        n,m=60,30; u=np.linspace(0,1,n); v=np.linspace(0,1,m); U,W=np.meshgrid(u,v); w=.40+.10*np.sin(W*3)-.13*np.exp(-((W-.60)/.12)**2); x=s.wc[0]+sx*((.40 if sx>0 else .53)+U*w+.02*np.sin(t*.7+W*4)*W); y=s.wc[1]-.13+.035*np.sin(U*31+W*1.2+.4*np.sin(t*.8+W*3))-.03*W*np.sin(t*.6+U*3); z=2.46-1.75*W; j,i=np.meshgrid(np.arange(m-1),np.arange(n-1),indexing='ij'); a=(j*n+i).ravel(); return np.stack([x,y,z],-1).reshape(-1,3),np.stack([a,a+1,a+n+1,a+n],-1)
    def camera(s,t): u=core.sst(0,1,t/14.); return Cam((.40-.22*u,-2.06+.34*u,1.84-.05*u),(.50-.03*u,.80,1.05),s.lens-1+1.5*u,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; S.lens(s.camera(t),np.linalg.norm(V(0,.85,1.05)-s.camera(t).C),s.fst); vs=lambda o,v: (o.data.vertices.foreach_set('co',np.asarray(v,np.float32).ravel()),o.data.update()); vs(s.bl,s.blanket(t)); vs(s.fold,s.foldover(t)[0]); [vs(o,s.curtain(sx,t)[0]) for sx,o in s.cur]; f=1+.08*math.sin(t*11)+.05*math.sin(t*17); s.f=f; S.lamps['candle'].data.energy=7.*f; s.cr.matrix_world=M4(s.mb+V(.03,.0,.158),t*42)
    def dsky(s,cam): D=cam.rays(); return np.clip((1.62-cam.C[1])/np.maximum(D[...,1],.05),.5,s.far).astype(np.float32)
    def lensonly(s,t): s.S.cam=s.camera(t); s.f=1+.08*math.sin(t*11)+.05*math.sin(t*17)
    def post(s,t,c,a,d):
        cam=s.S.cam; m=unit(s.wc+V(-.06,0,-.16)-s.camera(7.).C); sky=air.sky(cam,(.012,.02,.05),(.09,.13,.24),m,(.92,.97,1.06),2.3,.45,.6,(.06,.085,.17),t,1.,.7,moonk=2.4); w=V(.05,.02,.015)*t
        L=[air.light_moon(s.moon,V(.62,.80,1.2)*1.0,.45,.55,0),air.light_point(V(1.63,.98,.82),V(1.,.48,.16)*.022*s.f,.01),air.light_point(s.mb+V(0,-.02,.14),V(1.,.55,.2)*.014,.01)]; fog=[air.fog_row(.12,0,9,.45,1.7,.8)]
        def dust(im,cam_,dep,G):
            P,R=air.box_flow(1500,(-1.8,-2.2,.3),(2.4,1.5,2.7),(.02,-.01,-.012),t,3,.05,.06); Sm,M=s.S.sm[0]; q=P@M[:2,:3].T+M[:2,3]; n=Sm.shape[0]; i=(q*n).astype(int).clip(0,n-1); lit=(Sm[i[:,1],i[:,0]]>P@M[2,:3]+M[2,3]).astype(float)*(q>0).all(1)*(q<1).all(1); wm=.02/((P-s.mb)**2).sum(1).clip(.02); col=lit[:,None]*V(2.4,3.0,4.)[None]+wm[:,None]*V(5.,2.6,1.)[None]; tw=.5+.5*np.sin(t*1.7+np.arange(1500)); air.motes(im,cam_,P,P,.0016*R.uniform(.6,1.6,1500),col*(.35+tw[:,None]),dep,3.4,s.fst,.6,.6)
        return s.join(t,c,a,d,sky,fog,L,s.amb,w,dust)
def rz_(a): return core.rot('Z',a)[:3,:3]
