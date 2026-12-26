"""Under the ice, the embrace, the two lights, the two crosses, the Keeper, the key picture."""
from shots2 import *
# ------------------------------------------------------------------ water and ice from below
def icebelow(name='icebelow'):
    """lake ice with the sky on the other side: light comes through it, cracks shine, snow lying on top makes it dark"""
    t=newmat(name); g=t.n('ShaderNodeNewGeometry'); P=g.outputs['Position']; n=t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':.9,'Detail':6.,'Roughness':.6}); n2=t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':4.5,'Detail':5.}); ds=t.n('ShaderNodeVectorMath',{0:n.outputs[1],1:(.9,.9,.9)},operation='MULTIPLY'); P2=t.n('ShaderNodeVectorMath',{0:P,1:ds.outputs[0]},operation='ADD').outputs[0]; cr=None
    for sc,wd,k in((.45,.006,1.),(1.5,.007,.5)): v=t.n('ShaderNodeTexVoronoi',{'Vector':P2,'Scale':sc},feature='DISTANCE_TO_EDGE'); q=t.n('ShaderNodeMapRange',{'Value':v.outputs[0],'From Min':0.,'From Max':wd,'To Min':k,'To Max':0.},clamp=True).outputs[0]; cr=q if cr is None else t.math('MAXIMUM',cr,q)
    th=t.n('ShaderNodeMapRange',{'Value':n.outputs[0],'From Min':.35,'From Max':.68,'To Min':.10,'To Max':1.}).outputs[0]; k=t.math('ADD',t.math('MULTIPLY',th,.60),t.math('MULTIPLY',cr,.30)); c=t.n('ShaderNodeVectorMath',{0:(.060,.150,.235)},operation='SCALE'); t.t.links.new(k,c.inputs['Scale']); bp=t.n('ShaderNodeBump',{'Strength':.55,'Distance':.05,'Height':t.math('ADD',n2.outputs[0],t.math('MULTIPLY',cr,-.5))}); tr=t.n('ShaderNodeBsdfTranslucent',{'Color':c.outputs[0],'Normal':bp.outputs[0]}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.02,.05,.08,1),'Roughness':.22,'Normal':bp.outputs[0],'Specular IOR Level':.6}); m=t.n('ShaderNodeMixShader',{0:.72,1:b.outputs[0],2:tr.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':m.outputs[0]}); return t.m
def ceiling(R0=.95,seed=4,ext=16.,z=0.,amp=.22):
    """the ice from below, with a broken hole at the origin"""
    na,nr=220,110; a=np.linspace(0,2*np.pi,na,endpoint=False); rs=np.random.RandomState(seed); e=R0*(1+.16*np.sin(a*3+1)+.10*np.sin(a*5+2.2)+.07*np.sin(a*11+.4)); k=np.floor(a/(2*np.pi)*13); e*=1+.16*(rs.uniform(-1,1,13)[k.astype(int)%13]); u=np.linspace(0,1,nr)**1.9; r=e[None]*(1-u[:,None])+ext*u[:,None]; X=r*np.cos(a); Y=r*np.sin(a); d=r-e[None]; Z=z-amp*(.55+.9*fbm(X,Y,.8,seed,4))*np.clip(d/.5,0,1)**.5-.05*fbm(X,Y,3.5,seed+3,3); up=np.stack([X[0]*1.02,Y[0]*1.02,np.full(na,z+.24)],-1); V_=np.concatenate([up[None],np.stack([X,Y,Z],-1)]); nr+=1; j,i=np.meshgrid(np.arange(nr-1),np.arange(na),indexing='ij'); q=j*na+i; w=j*na+(i+1)%na; f=np.stack([q,w,w+na,q+na],-1).reshape(-1,4); return mesh(V_.reshape(-1,3),f,icebelow(),name='ceiling')
def floe(p,s,rot,seed,m): 
    R=np.random.RandomState(seed); n=R.randint(5,8); a=np.sort(R.uniform(0,6.28,n)); P=np.stack([np.cos(a),np.sin(a)],1)*s*R.uniform(.6,1.,(n,1)); h=.11; v=np.concatenate([np.c_[P,np.full(n,-h/2)],np.c_[P*.94,np.full(n,h/2)],[[0,0,-h/2-.02]],[[0,0,h/2]]]); i=np.arange(n); k=(i+1)%n; f=np.concatenate([np.stack([i,k,k+n],1),np.stack([i,k+n,i+n],1),np.stack([k,i,np.full(n,2*n)],1),np.stack([i+n,k+n,np.full(n,2*n+1)],1)]); o=mesh(v,f,m,smooth=False,name='floe'); o.matrix_world=mathutils.Matrix.Translation(p)@mathutils.Euler(rot).to_matrix().to_4x4(); return o
def bubbles(t,src,n,life,rise,spread,size,col,seed=0,start=None,stop=None):
    """air on its way up: born at src(time), wobbling, faster when bigger"""
    def f(im,cam_,dep,G):
        R=np.random.RandomState(seed); q=R.uniform(0,life,n); age=(t+q)%life; b=t-age; ok=np.ones(n,bool)
        if start is not None: ok&=b>=start
        if stop is not None: ok&=b<=stop
        if not ok.any(): return
        sz=size*R.uniform(.35,1.6,n)**1.5; P=np.array([src(x) for x in b]); v=rise*(.6+22*sz); ph=R.uniform(0,6.28,(n,2)); P=P+R.normal(0,1,(n,3))*spread*(1-np.exp(-age*2.2))[:,None]; P[:,2]+=v*age; P[:,:2]+=.05*np.sin(age[:,None]*5.+ph)*np.minimum(1,age)[:,None]; ok&=(P[:,2]<-.12)|(np.hypot(P[:,0],P[:,1])<.8)
        fo=np.minimum(1,(life-age)/.6)*np.minimum(1,age*6); C=np.asarray(col,float)[None]*fo[:,None]*R.uniform(.5,1.4,(n,1)); X0=cam_.px(P); pr=sz/np.maximum(X0[:,2],.05)/cam_.tx*.5*cam_.W
        air.motes(im,cam_,P[ok],P[ok],sz[ok]*.95,C[ok]*.10,dep,4.,8.,1.,.5); hi=P+cam_.B[1]*sz[:,None]*.45-cam_.B[0]*sz[:,None]*.3; air.motes(im,cam_,hi[ok],hi[ok],sz[ok]*.30,C[ok]*2.2,dep,4.,8.,1.,.5)
    return f
class Under(Shot):
    """what all the pictures under water share: weeds, hanging dust, light from the hole"""
    amb=(.0035,.009,.017); blo=.30; far=26.; haze=.10; softk=.45; sat=1.02; shadow=(.0,.0012,.0032); far0=.4
    hole=(0.,0.)
    def base(s,S,R0=1.,seed=4,z=0.,floes=True,shadec=(0,0,-2.2)):
        ceiling(R0,seed,16.,z); m=town.MATS['rock'] and pbr('snow_field_aerial',.6,(.42,.60,.78),.4,.3,.5,key='fl')
        s.fl=[floe((math.cos(a)*r,math.sin(a)*r,z-.04+.05*math.sin(k*3)),q,(rx_*.25,ry_*.25,a),k,m) for k,(a,r,q,rx_,ry_) in enumerate(((.5,.62,.20,.7,.2),(2.4,.70,.24,-.5,.6),(3.7,.55,.15,.9,-.4),(5.2,.74,.21,.3,.9),(1.4,.80,.13,1.2,.3)))] if floes else []
        S.world((.02,.05,.085),1.); s.top=S.sun(V(.10,.12,1),8.,(1,1,1),2.5,'top'); s.sidel=S.only(S.sun(unit(V(.75,.7,.55)),5.5,(.45,.72,1.),12.,'side')); s.front=S.only(S.area((-2.4,-4.4,shadec[2]+.4),(0,0,shadec[2]),120,(.40,.64,.95),3.,'front'))
    top_z=0.
    def dsky(s,cam): D=cam.rays(); return np.clip((s.top_z-cam.C[2])/np.maximum(D[...,2],.02),.5,s.far).astype(np.float32)
    def shafts(s,S,c=(0,0,-2.2),size=9.): S.sm=[S.shade(unit(V(.10,.12,1)),c,size,14.,900,hide=[o for a,*_ in s.act.values() for o in a.obs],blur=5.,hard=5.,least=.018,out=.02)]
    def air_(s,t,cam,L,parts,sky,c,a,d,den=1.,after=None):
        w=V(.05,.03,.07)*t; fog=[air.fog_row(.105*den,0,900,.42,1.9),air.fog_row(.09*den,-30,900,.9,.75,2.)]; return s.join(t,c,a,d,sky,fog,L,s.amb,w,parts,after=after)
    def dust(s,cam,t,lo,hi,col,n=1500,sm=True,size=.0030,focus=4.):
        def f(im,cam_,dep,G):
            P,R=air.box_flow(n,lo,hi,(.012,.01,-.016),t,5,.07,.07); P1,_=air.box_flow(n,lo,hi,(.012,.01,-.016),t+.01,5,.07,.07); k=np.full(n,.12)
            if sm and s.S.sm: Sm,M=s.S.sm[0]; q=P@M[:2,:3].T+M[:2,3]; m=Sm.shape[0]; i=(q*m).astype(int).clip(0,m-1); k=k+.88*(Sm[i[:,1],i[:,0]]>P@M[2,:3]+M[2,3])
            air.motes(im,cam_,P,P,size*R.uniform(.5,1.7,n),np.asarray(col,float)[None]*(k*R.uniform(.4,1.5,n))[:,None],dep,focus,2.8,.8,.55)
        return f
    def hsky(s,cam,t,col,k=1.,rad=5.,off=(.0,.0),wob=1.):
        """the night above the hole, seen through moving water"""
        m=unit(V(s.hole[0]+off[0],s.hole[1]+off[1],.2)-cam.C); q=air.sky(cam,(.02,.035,.07),(.03,.05,.09),m,col,rad,.75,.3,(.05,.07,.12),t,0.,.3,moonk=2.4*k); H,W=cam.H,cam.W; Y,X=np.mgrid[0:H,0:W].astype(np.float32); k_=W/1280; dx=(6*np.sin(Y/(17*k_)+t*2.1)+4*np.sin(Y/(41*k_)-t*1.3+X/(60*k_)))*k_*wob; dy=(5*np.sin(X/(21*k_)-t*1.8)+4*np.sin(X/(47*k_)+t*1.1+Y/(50*k_)))*k_*wob; return cv2.remap(q,X+dx.astype(np.float32),Y+dy.astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
def weeds(S,x0,x1,y0,y1,z,n,h,seed=3): 
    R=np.random.RandomState(seed); P=np.stack([R.uniform(x0,x1,n),R.uniform(y0,y1,n),np.full(n,z)],1); X,r,hh,ph=tuft(P,h,.016,seed,14,.25,.3); o=curves(X,r,blade('weed',(.010,.020,.018),(.03,.07,.055),0.,.5)); return (o,X,hh,ph,r)
def sway(w,t,k=1.):
    o,X,h,ph,_=w; u=np.linspace(0,1,X.shape[1]); Y=X.copy(); Y[...,0]+=(.26*np.sin(t*.55+ph[:,None]*.25-u*2.6+X[:,:1,0]*.5)*u**1.4*h[:,None])*k; Y[...,1]+=(.16*np.sin(t*.42+ph[:,None]*.3-u*2.1)*u**1.4*h[:,None])*k; move(o,Y)
# ------------------------------------------------------------------ the truth
@film('s_ice',19.5)
class Ice(Under):
    """from below. White light in the hole. She comes down, finds her, pushes her up; and stays"""
    lens=30; fst=5.6; red=12.6; cost=.9
    def build(s,S):
        s.base(S,1.25,4,shadec=(0,0,-2.)); s.w=weeds(S,-6,6,1.2,6,-7.0,260,2.6)
        ez=lambda t: float(key(t,(0,-1.15),(3.0,-2.15),(6.2,-2.45),(9.0,-1.05),(9.9,-.05),(10.6,.75)))+20.; ex=lambda t: float(key(t,(0,.18),(4,.26),(6.2,.12),(9.,.0))); s.ez=ez
        def small(t):
            up=smooth(6.4,8.4,t); st=1-smooth(2.6,4.6,t)
            def mods(m): 
                M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; w=.05*math.sin(t*5.2)*st
                ik(m,'l',ap(M,A3(.30+.05*math.sin(t*3.1),-.12,1.62+w+.15*up)),M[:3,:3]@A3(.7,.4,-.2),.9); ik(m,'r',ap(M,A3(-.27,-.16,1.55-w+.24*up)),M[:3,:3]@A3(-.7,.4,-.2),.9)
            return dict(L=[(*loop('Swim_Idle_Loop',t,22+20*st),1)],at=(ex(t),.06,ez(t)-.0),about=(0,0,1.0),R=Rz(-28+14*math.sin(t*.4))@ry(8*math.sin(t*.7)-10*(1-up)*smooth(3,6,t))@rx(10*math.sin(t*.55)+6),pitch=key(t,(0,-24),(3.4,10),(6.0,14),(7.4,-20)),hyaw=-6,mods=mods,lean=0)
        def big(t):
            z=float(key(t,(3.1,.9),(3.55,-.2),(4.8,-1.9),(6.2,-3.30),(9.0,-1.98),(9.7,-1.72),(11.2,-1.95),(14.5,-2.9),(19.5,-5.05)))+20.; d=1-smooth(4.6,5.9,t); psh=smooth(5.7,6.5,t); y=float(key(t,(3.1,.15),(5,.02),(9.7,.0),(19.5,-1.15))); 
            def world(m):
                e=max(0.,min(psh,1-smooth(9.5,10.1,t)))
                for sd,sx in(('l',1),('r',-1)):
                    P0=m[BI['spine_03'],:3,3]; tgt=V(ex(t)+sx*.10,-.02,ez(t)+.42); alone=P0+V(sx*(.13+.10*smooth(13,17,t)),-.10-.08*smooth(12,18,t),.56-.10*smooth(14,19,t)+.03*math.sin(t*.9+sx)); dive=P0+(m[BI['spine_03'],:3,:3]@V(sx*.12,.62,-.10)); q=tgt*e+(1-e)*(dive*d+alone*(1-d)); ik(m,sd,q,V(sx*.8,.5,-.3),.97)
            tilt=float(key(t,(3.1,162),(4.6,150),(6.0,8),(9,4),(12,-8),(19.5,-24)))
            return dict(L=[(*loop('Swim_Fwd_Loop',t,30),d),(*loop('Swim_Idle_Loop',t,26*(1-.55*smooth(10,14,t))),1-d)],at=(float(key(t,(3.1,-.12),(6,.05),(12,.0),(19.5,.16))),y,z),about=(0,0,1.0),R=Rz(24+18*smooth(10,19,t))@rx(tilt)@ry(5*math.sin(t*.5)),pitch=key(t,(3,-10),(6,-26),(10,-34),(16,-30),(19,-20)),hyaw=6,world=world)
        vel=lambda t,f: (V(*f(t+.10)['at'])-V(*f(t-.10)['at']))/.2
        s.cast('e','elodie',small,lambda t: dict(eyes=.9 if t<3.2 else key(t,(3.2,.5),(6.2,.25),(7.6,.8)),drag=0.,wave=0),90,.0026,deform=water(lambda t: V(.15,.1,.85)-vel(t,small)*1.3,1.,.5,.16,seed=1.)); s.cast('m','margaux',big,lambda t: dict(eyes=key(t,(15.5,1.),(18.,.25)) if t%5.1>.13 else .1,drag=0.,wave=0),90,.0026,deform=water(lambda t: V(.1,.05,.75)-vel(t,big)*1.1,1.,.5,.17,seed=3.),extra=lambda mo,i,t:[swimtail(ap(mo.at('spine_03',i),V(.05,.10,1.47)),t,V(.12,.05,.8)-vel(t,big)*1.4,1.55,.060,44,.5),swimtail(ap(mo.at('spine_03',i),V(-.04,.11,1.46)),t+3,V(-.1,.1,.7)-vel(t,big)*1.4,1.05,.052,34,2.)])
        s.big,s.small=big,small; 
        for a,*_ in s.act.values(): a.off=(0,0,-20.)
        S.lens(s.camera(0),4.5,s.fst); s.people(0); s.shafts(S); s.step(0)
    def camera(s,t): u=core.sst(0,1,t/19.5); v=core.sst(10.,19.5,t); return Cam((.75-.35*u,-4.9-.35*u+.2*v,-4.05-.55*u-1.35*v),(.06,0,-1.35-.35*u-1.35*v),s.lens,s.S.W,s.S.H)
    def col(s,t): return smooth(s.red-1.2,s.red+1.4,t)
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,np.linalg.norm(V(0,0,-1.6)-cam.C),s.fst); sway(s.w,t); u=s.col(t); c=redwhite(1-u,V(1.,.13,.08),V(.78,.92,1.)); s.top.data.color=tuple(c); s.top.data.energy=8.*(1-.35*u); s.sidel.data.color=tuple(V(.45,.72,1.)*(1-u)+V(.85,.30,.26)*u); s.sidel.data.energy=8.*(1-.25*u)
        for k,o in enumerate(s.fl): o.location.z=-.04+.03*math.sin(t*.9+k*2)+(.10*math.exp(-abs(t-3.5)*2)); 
        s.lensonly(t)
    def post(s,t,c,a,d):
        cam=s.S.cam; u=s.col(t); hc=redwhite(1-u,V(1.,.075,.035),V(.85,.96,1.05)); k=1+.6*math.exp(-max(0,t-3.4)*1.2)*(t>3.35); sky=s.hsky(cam,t,hc,1.15,6.2,(.05,.18)); lc=V(.50,.80,1.)*(1-u)+V(1.,.14,.09)*u*.85
        L=[air.light_moon(unit(V(.10,.12,1)),lc*.80*k,.35,.45,0),air.light_point(V(0,0,-.25),lc*.16*k,.6),air.light_moon(V(0,0,1),V(.010,.026,.046),0,.3,-1)]; hd=lambda x: V(*s.small(x)['at'])+V(0,0,1.45-20.); hb=lambda x: V(*s.big(x)['at'])+V(0,0,1.2-20.)
        parts=many(s.dust(cam,t,(-4,-4.4,-6.5),(4,3.5,0),lc*2.6),bubbles(t,hd,260,3.2,.9,.10,.011,lc*3.2+.2,1,0.,9.6),bubbles(t,lambda x: V(0,.1,min(-.2,s.big(x)['at'][2]-19.)),900,2.6,.8,.34,.016,lc*3.6+.2,2,3.3,4.5),bubbles(t,hb,170,3.6,.8,.09,.010,lc*3.+.2,3,4.6,15.5),bubbles(t,lambda x:V(math.sin(x*3)*2.2,1.2,-6.),60,6.,.7,1.2,.008,lc*1.5,4))
        return s.air_(t,cam,L,parts,sky,c,a,d,.54)
# ------------------------------------------------------------------ the embrace
@film('s_two',22.)
class Two(Under):
    """far down. She has found her. Foreheads together, one hand in the other, a small warmth between them. The red above goes white"""
    lens=40; fst=2.8; cost=.9; far=24.; Z=20.; every=3
    def build(s,S):
        Z=s.Z; s.hole=(.15,1.6); s.base(S,1.15,9,z=Z+4.6,floes=False,shadec=(0,0,Z+1.3)); 
        for o in list(S.sc.collection.objects):
            if o.name.startswith('ceiling'): o.location=(s.hole[0],s.hole[1],0)
        s.w=weeds(S,-6,6,-1.0,6,Z-2.6,420,2.5,5); T=tree(17,7.5,.20,.5,4,1.1); [setattr(o,'matrix_world',M4((3.6,4.4,Z-2.8),40,1.,0,24)) for o in T]
        s.top_z=Z+4.6; s.warm=S.point((0,-.12,Z+1.2),2.2,(1.,.55,.24),.05,'warm'); s.front.location=(-2.6,-3.4,Z+1.9); s.front.rotation_euler=mathutils.Vector(np.asarray(s.front.location)-V(0,0,Z+1.3)).to_track_quat('Z','Y').to_euler(); s.front.data.energy=80
        dr=lambda t: 7*math.sin(t*.28)+5; sk=lambda t: -.010*t+.05*math.sin(t*.45)
        def mk(sx,yaw):
            def f(t):
                W=Rz(dr(t)); near='r' if sx<0 else 'l'; far_='l' if sx<0 else 'r'
                def world(m):
                    H=V(0,0,Z+sk(t)); c=m[BI['spine_03'],:3,3]; h=s.hands(t); q=h+W@V(sx*.105,(-.012 if sx<0 else .012),-.012+.02*(sx>0)); ik(m,near,q,W@V(sx*.35,-.35,-.85),1.); grip(m,near,h+W@V(-sx*.02,.0,.0),W@V(-sx*.25,(.55 if sx<0 else -.55),-.70))
                    o=c+W@V(-sx*.47,.17,-.05 if sx<0 else .06); ik(m,far_,o,W@V(sx*.1,.9,-.25),1.); grip(m,far_,o+W@V(-sx*.10,-.02,0),W@V(-sx*.5,-.6,-.15))
                d=dict(L=[(*loop('Swim_Idle_Loop',t,15,0 if sx<0 else 37),1)],at=(sx*.24,0,Z),R=W@Rz(yaw)@rx(1+1.5*math.sin(t*.5+sx)),lean=3,pitch=15+1.5*math.sin(t*.4),hyaw=(-7 if sx<0 else 7),world=world)
                if sx<0: d['fix']=lambda m: W@V(-.012,0,0)+V(0,0,Z+1.55+sk(t))-ap(m[BI['Head']]@core.IREST[BI['Head']],HC+SK*V(0,-.98,.30))
                else: d['fix']=lambda m: W@V(.012,0,0)+V(0,0,Z+1.55+sk(t))-ap(m[BI['Head']]@core.IREST[BI['Head']],HC+SK*V(0,-.98,.30))
                return d
            return f
        s.sk=sk; s.dr=dr; eye=lambda ph: (lambda t: dict(eyes=.14+.20*max(0,math.sin(t*.55+ph))**3*(t>6),drag=0.,wave=0))
        fl=lambda sx: (lambda t: V(sx*.36,.30,.80)+.10*V(math.sin(t*.4),0,0)); s.cast('m','margaux',mk(-1,74),eye(.4),130,.0018,deform=water(fl(-1),1.,.42,.075,seed=1.,open_=.08),extra=lambda mo,i,t:[swimtail(ap(mo.at('spine_03',i),V(.05,.11,1.47)),t,V(-.75,.35,.45),1.35,.062,46,.7),swimtail(ap(mo.at('spine_03',i),V(-.03,.12,1.46)),t+2,V(-.55,.3,.75),.95,.052,34,2.4)]); s.cast('e','elodie',mk(1,-74),eye(1.0),130,.0018,deform=water(fl(1),1.,.42,.075,seed=5.,open_=.08))
        S.lens(s.camera(0),4.,s.fst); s.people(0); s.shafts(S,(0,.5,Z+1.),10.); s.step(0)
    def hands(s,t): return V(0,0,s.Z+s.sk(t))+Rz(s.dr(t))@V(.0,-.17,1.13+.008*math.sin(t*.9))
    def camera(s,t): u=core.sst(0,1,t/19.); Z=s.Z; return Cam((-.35+.45*u,-4.35+2.15*u,Z+.92+.24*u),(.0,0,Z+1.16+.14*u),s.lens+4*u,s.S.W,s.S.H)
    def col(s,t): return smooth(13.6,17.6,t)
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,np.linalg.norm(V(0,-.1,s.Z+1.4)-cam.C),s.fst); sway(s.w,t); u=s.col(t); s.top.data.color=tuple(redwhite(u,V(1.,.16,.10),V(.80,.93,1.))); s.top.data.energy=5.+4*u; s.sidel.data.color=tuple(V(.80,.40,.40)*(1-u)+V(.62,.82,1.)*u); s.sidel.data.energy=5.+2.*u; p=s.hands(t); s.warm.location=p+V(0,-.10,.06); s.warm.data.energy=(2.0+.9*smooth(6,14,t))*(1+.06*math.sin(t*2.1)); s.lensonly(t)
    def post(s,t,c,a,d):
        cam=s.S.cam; u=s.col(t); lc=V(1.,.13,.085)*.9*(1-u)+V(.62,.86,1.05)*u; sky=s.hsky(cam,t,redwhite(u),1.,3.,(0,0)); p=s.hands(t); Z=s.Z
        L=[air.light_moon(unit(V(.10,.12,1)),lc*(.30+.14*u),.30,.45,0),air.light_moon(V(0,0,1),V(.008,.020,.036),0,.3,-1),air.light_point(p+V(0,-.02,.05),V(1.,.50,.20)*(.020+.012*smooth(6,14,t)),.045)]
        gl=lambda P: V(1.,.5,.2)[None]*.10/((P-p)**2).sum(1,keepdims=True).clip(.03)
        def warm(im,cam_,dep,G):
            n=64; R=np.random.RandomState(8); q=R.uniform(0,5.,n); age=(t+q)%5.; P=p+R.normal(0,1,(n,3))*(.02+.10*age[:,None])+V(0,0,.13)*age[:,None]+.04*np.sin(age[:,None]*1.7+R.uniform(0,6,(n,3))); f=np.minimum(1,age*2)*(1-age/5)**1.2*smooth(3,9,t); air.motes(im,cam_,P,P,np.full(n,.0019),V(9.,4.4,1.5)[None]*f[:,None],dep,3.,2.8,.7,.6)
        parts=many(s.dust(cam,t,(-3.4,-3.6,Z-1.2),(3.4,3.5,Z+4.2),lc*2.2+V(.1,.2,.35),1900,size=.0026,focus=3.4),warm,bubbles(t,lambda x: V(.0,.1,Z+1.6),26,7.,.35,.10,.006,lc*2.4+.25,3),bubbles(t,lambda x:V(math.sin(x*3.)*2.4,1.6,Z-2.),70,8.,.5,1.1,.007,lc*1.3+.1,4))
        return s.air_(t,cam,L,parts,sky,c,a,d,.70)
# ------------------------------------------------------------------ the lights
def openwater(S,p,r,seed=2):
    """a hole in the ice: black water, a ring of broken plates"""
    n=60; a=np.linspace(0,2*np.pi,n,endpoint=False); q=r*(1+.13*np.sin(a*3+seed)+.09*np.sin(a*7+1)); v=np.concatenate([[[p[0],p[1],-.296]],np.stack([p[0]+q*np.cos(a),p[1]+q*np.sin(a),np.full(n,-.296)],1)]); i=np.arange(n); t=newmat('water'); g=t.n('ShaderNodeNewGeometry'); w=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':5.,'Detail':3.}); b=t.n('ShaderNodeBump',{'Strength':.25,'Distance':.03,'Height':w.outputs[0]}); e=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.002,.005,.010,1),'Roughness':.03,'Normal':b.outputs[0],'Specular IOR Level':.6,'Emission Color':(.55,.78,1.,1),'Emission Strength':0.}); t.n('ShaderNodeOutputMaterial',{'Surface':e.outputs[0]}); mesh(v,np.stack([np.zeros(n,int),i+1,(i+1)%n+1],1),t.m,name='water'); m=pbr('snow_field_aerial',.9,(.55,.70,.88),.4,.35,.6,.55,6.,key='plate2'); R=np.random.RandomState(seed)
    for k in range(26): x=R.uniform(0,6.28); rr=r*R.uniform(.88,1.30); floe((p[0]+math.cos(x)*rr,p[1]+math.sin(x)*rr,-.29+R.uniform(-.02,.03)),r*R.uniform(.10,.24),(R.normal(0,.10),R.normal(0,.10),x),k+seed*50,m)
    return e
@film('s_rise',20.)
class Rise(Shot):
    """the lake in the ninth night. The red leaves the moon, it is white, it moves; two lights go up where one came down"""
    lens=30; fst=5.6; m0=V(-.02,1,.178); cost=1.; every=3; blood=4.5
    def build(s,S):
        h=lake(S,1.2,s.m0,.42,3,far_y=52.,gap=(-1.,9.)); s.h=h; s.hp=V(.15,7.6,-.3); s.water=openwater(S,s.hp,1.6)
        for x,y,H,r,l,sd,rz in((-5.0,1.7,8.8,.27,.12,5,20),(5.9,3.6,8.,.24,-.16,12,0),(-10.,9.,9.,.3,.05,8,0),(10.5,12,9.,.26,-.08,14,60)): [setattr(o,'matrix_world',M4((x,y,float(h(np.array(x),np.array(y))) if y<2.5 else -.4),rz)) for o in tree(sd,H,r,l,4,1.1)]
        for x,y,k,i in((-8.4,6.5,.62,0),(-12.,15,.9,1),(9.6,9.,.8,2),(14,17,1.1,0),(-4.4,33,.8,1),(7.,36,.9,2)): [put(me,(x,y,-.45),x*77%360,k) for me in S.firs[i]]
        for i,(x,y,k) in enumerate(((-2.6,.6,.6),(2.4,.7,.5),(3.2,.2,.8),(-3.6,-.6,.7))): r=model('rock_moss_set_02'); put(r[i%len(r)],(x,y,float(h(np.array(x),np.array(y)))-.08),i*70,k,cen=True)
        gz=float(h(np.array(-1.15),np.array(.15))); [o for o in town.lantern((-1.15,.15,gz+.40),1.,14)]; s.lt=V(-1.15,.15,gz+.12)
        grass(S,h,-8,8,-4.5,1.6,26000,.27,2); grass(S,h,-3.4,3.4,-3.6,-1.9,2600,.45,5,lambda x,y: np.clip(.25+2.2*fbm(x,y,1.3,4,3),0,1)*(np.abs(x)>.6),name='grass')
        S.world((.045,.065,.13),1.,s.m0,(1.,.3,.2),1.6); s.key=S.sun(unit(V(.02,1,.42)),2.2,(.62,.74,1.),1.6,'moon'); s.red_=S.sun(unit(V(-.02,1,.24)),.6,(1.,.22,.12),5.,'red'); S.area((-5,-6,4.2),(0,0,1),70,(.50,.64,1.),3.5); s.a=S.point(s.hp,0.,(.62,.80,1.),.05,'a'); s.b=S.point(s.hp,0.,(1.,.66,.36),.05,'b'); s.g=S.point(s.hp+V(0,0,-.0),0.,(.7,.85,1.),.4,'g')
        S.lens(s.camera(0),9.,s.fst); S.sm=[S.shade(unit(V(-.02,1,.34)),(0,6,3),38,76,800)]; s.step(0)
    def camera(s,t): u=core.sst(0,1,t/19.); v=core.sst(9,20,t); return Cam((.10-.10*u,-5.6+1.1*u,1.75+.95*u),(0,9.,1.45+.75*u+1.6*v),s.lens-1.*v,s.S.W,s.S.H)
    def moon(s,t): k=max(0,t-8.6); k=k*k/(1+.55*k)*.0105; return unit(s.m0+V(1.0,0,.42)*k)
    def white(s,t): return smooth(4.0,8.2,t)
    def soul(s,t,j):
        u=np.clip((t-8.8-.35*j)/10.2,0,1); e=u*u*(3-2*u)*.55+.45*u**2.2; a=e*11.5+math.pi*j; r=.46*(1-e)+.16; far_=s.hp+V(-.2,17.,23.); p=s.hp*(1-e)+far_*e; p=p+V(math.cos(a)*r*(1+4.*e),math.sin(a)*r,-.55*(1-min(1,u*14))); return p,u
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,10.,s.fst); S.wind.blow(t,(-1,.25),.45+.3*smooth(4,9,t)); w=s.white(t); s.red_.data.energy=.6*(1-w); s.key.data.color=tuple(V(.60,.70,1.)*(1-w)+V(.80,.90,1.)*w); s.key.data.energy=1.7+.7*w; S.wm.inputs['Color'].default_value=(*redwhite(w,V(1.,.25,.15),V(.75,.85,1.)),1)
        for j,l in enumerate((s.a,s.b)): p,u=s.soul(t,j); l.location=p; l.data.energy=(0 if u<=0 else 210*min(1,u*16)*(1+.08*math.sin(t*7+j)))
        gl=smooth(6.8,9.,t)*(1-smooth(11.5,15,t)); s.g.location=s.hp+V(0,0,.25); s.g.data.energy=70*gl; s.water.inputs['Emission Strength'].default_value=1.1*gl; s.gl=gl
    def lensonly(s,t): s.S.cam=s.camera(t); s.gl=smooth(6.8,9.,t)*(1-smooth(11.5,15,t))
    def post(s,t,c,a,d):
        cam=s.S.cam; w=s.white(t); m=s.moon(t); mc=redwhite(w); sky=air.sky(cam,(.007,.012,.032),(.05,.065,.13),m,mc,4.5,.22+.30*w,.65,(.045,.06,.13),t+max(0,t-8.6)*6,1.1,.6,drift=.004,moonk=1.25+.85*w); wd=V(-.25,.10,0)*t; Q=[s.soul(t,j) for j in(0,1)]; cs=(V(.55,.78,1.05),V(1.05,.62,.28))
        L=[air.light_moon(m,(V(.80,.10,.06)*.22*(1-w)+V(.50,.64,.95)*.42*w),.94,.86,0),air.light_moon(unit(V(-.02,1,.34)),V(.085,.13,.25)*(1+.4*w),.70,.45,0),air.light_point(s.lt,V(1.,.46,.15)*.035,.02),air.light_point(s.hp+V(0,0,.15),V(.5,.75,1.)*.55*s.gl,.35)]+[air.light_point(p,cs[j]*.22*min(1,u*16),.03) for j,(p,u) in enumerate(Q) if u>0]
        fog=[air.fog_row(.009,0,14,.35,9,9.),air.fog_row(.070,-.35,.75,.95,3.4,5.),air.fog_row(.017,-.3,3.2,.85,7,11.)]
        def souls(im,cam_,dep,G):
            for j in(0,1):
                n=1100; R=np.random.RandomState(4+j); q=R.uniform(0,1,n)**1.5*2.8; T=t-q; ok=T>8.8+.35*j; P=np.array([s.soul(x,j)[0] for x in T])+R.normal(0,1,(n,3))*(.015+.09*q[:,None])-V(0,0,.12)*q[:,None]; f=(1-q/2.8)**1.6*R.uniform(.2,1.3,n); z=np.linalg.norm(P-cam_.C,axis=1); air.motes(im,cam_,P[ok],P[ok],(.006+.00055*z)[ok],(cs[j][None]*f[:,None]*4.2)[ok],dep,12,8.); p,u=s.soul(t,j)
                if u>0: z=np.linalg.norm(p-cam_.C); air.motes(im,cam_,p[None],p[None],np.array([.022+.0030*z]),cs[j][None]*34*min(1,u*16),dep,12,8.)
            n=int(240*1); R=np.random.RandomState(9); q=R.uniform(0,4.,n); age=(t+q)%4.; P=s.hp+np.stack([R.normal(0,.55,n),R.normal(0,.5,n),age*R.uniform(.12,.5,n)],1); air.motes(im,cam_,P,P,np.full(n,.010),V(1.6,2.4,3.2)[None]*(s.gl*np.minimum(1,age*2)*(1-age/4))[:,None],dep,12,8.)
        lit=lambda P: sum(cs[j][None]*1.6*min(1,u*16)/((P-p)**2).sum(1,keepdims=True).clip(.06) for j,(p,u) in enumerate(Q))+V(1.,.46,.15)[None]*.35/((P-s.lt)**2).sum(1,keepdims=True).clip(.06)
        fl=many(souls,snowfall(cam,t,2200,(-9,-5,-.4),(9,13,7),(-.35,.10,-.42),.0048,(.8,.95,1.25),1,focus=10,lit=lit,fst=5.))
        return s.join(t,c,a,d,sky,fog,L,(.008,.012,.028),wd,fl)
# ------------------------------------------------------------------ the last picture
@film('s_last',22.)
class Last(Shot):
    """two stone children with wings, side by side at the lake in the morning mist. White moon. The scarf on one, the ribbon on the other. Made to go round: the last two seconds melt into the first"""
    lens=40; fst=2.8; moon=unit(V(-.045,1,.165)); T=20.; cost=1.; expo=1.; every=3
    def build(s,S):
        s.C=((-.62,.16,13,1.00),(.62,.06,-15,.84)); h=lake(S,2.0,s.moon,.42,3,far_y=48.,gap=(-2.,9.),deco=lambda h: town.drift(h,[(x,y+.05,.33*k,.13) for x,y,_,k in s.C])); s.h=h; gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y)))); s.top=[]; s.wound=[]
        for x,y,rz,k in s.C: M,red=town.setangel(S.h0,x,y,rz,k,'pray','MARGAUX' if x<0 else 'ÉLODIE',.12,(-1. if x<0 else 1.2)); s.wound.append((ap(M,red[0][0]),red[0][1],red[0][2])); s.top.append(ap(M,red[1][0][:18].mean(0)))
        for x,y,H,r,l,sd,rz in((-4.6,2.4,8.4,.26,.14,5,30),(5.7,5.6,8.,.23,-.18,12,0),(-9.5,11,9.,.3,.05,8,0)): [setattr(o,'matrix_world',M4((x,y,gz(x,y)-.1 if y<4 else -.4),rz)) for o in tree(sd,H,r,l,4,1.1)]
        for x,y,k,i in((-7.6,8.,.6,0),(8.8,10.,.85,2),(-13,17,1.,1),(12.5,18,1.1,0),(-5,32,.8,1),(6.5,34,.9,2)): [put(me,(x,y,-.45),x*77%360,k) for me in S.firs[i]]
        for i,(x,y,k) in enumerate(((-2.4,.9,.5),(2.5,1.3,.6),(3.1,.8,.35),(-1.55,-.35,.22),(1.5,-.3,.20))): r=model('rock_moss_set_02'); put(r[i%len(r)],(x,y,gz(x,y)-.06),i*70,k,cen=True)
        z=gz(.02,-.42); town.lantern((.02,-.42,z+.385),1.,20,rz=18); s.lt=V(.02,-.42,z+.10); S.point(s.lt+V(0,-.02,.03),1.6,(1.,.52,.20),.03,'lamp')
        grass(S,h,-7,7,-4.4,2.0,38000,.26,2,snow=.65); grass(S,h,-1.4,1.5,-.5,.9,2200,.24,6,lambda x,y: np.exp(-((np.abs(x)-.64)**2+(y-.2)**2)/.10),snow=.6); grass(S,h,-3,3,-3.7,-2.2,2200,.46,5,lambda x,y: np.clip(.25+2.2*fbm(x,y,1.3,4,3),0,1)*(np.abs(x)>.7),name='grass')
        S.world((.075,.090,.15),1.1,s.moon,(.85,.92,1.),2.2); S.sun(unit(V(.02,1,.44)),2.4,(.80,.88,1.),1.8,'moon'); S.sun(unit(V(.75,.8,.18)),.55,(1.,.66,.46),14.,'dawn'); S.area((-4,-5.6,3.6),(0,0,1),75,(.55,.68,1.),3.5); S.only(S.area((-1.6,-3.6,2.4),(0,.2,1.),46,(.74,.82,1.),1.4)); S.only(S.sun(unit(V(.5,1,.7)),3.2,(.86,.92,1.),6.)); S.only(S.point((.02,-.55,.45),5.,(1.,.52,.20),.2))
        s.m=surf('scarfm',dict(c=RED,kind='cloth',part='scarf'),3,'margaux'); s.m2=surf('ribm',dict(c=(74,134,232),kind='cloth',part='scarf'),4,'margaux'); s.sc=[]; v,f,u=s.wound[0]; mesh(v,f,s.m,u,True,'wound'); v,f,u=s.wound[1]; c=v.mean(0); mesh(c+V(0,0,.015)+(v-c)*V(.90,.90,.34),f,s.m2,u,True,'bow'); S.lens(s.camera(0),5.,s.fst); s.step(0); S.sm=[S.shade(unit(V(-.045,1,.32)),(0,5,3),34,72,768)]
    def camera(s,t): a=2*math.pi*t/s.T; return Cam((.10+.16*math.sin(a),-4.9+.10*math.cos(a),1.02+.03*math.sin(a)),(.02+.04*math.sin(a),0,1.10),s.lens,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,np.linalg.norm(V(0,.2,1.)-cam.C),s.fst); S.wind.blow(t,(-1,.2),.34)
        for o in s.sc: d=o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
        a,b=s.top; g=.42+.16*math.sin(t*2*math.pi/10); w=V(-1,-.12,.04); P=[(ribbon(a,t,.82,.056,w,g),0),(ribbon(a+V(.02,.01,-.02),t,.58,.048,w,g*.85,2.1),0),(ribbon(b,t,.40,.024,w,g*1.1,1.),1),(ribbon(b+V(.015,0,-.01),t,.33,.022,w,g*.95,3.),1)]; s.sc=[mesh(*q['g'][:2],s.m2 if k else s.m,q['g'][2],True,'scarf') for q,k in P]
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(-.16,.05,.004)*t; sky=air.sky(cam,(.018,.028,.065),(.17,.17,.23),s.moon,(.95,.97,1.02),4.0,.42,.60,(.10,.12,.20),t,.55,.9,drift=.002,moonk=1.9)
        L=[air.light_moon(s.moon,V(.60,.68,.90)*.40,.90,.80,0),air.light_moon(unit(V(-.045,1,.32)),V(.12,.16,.26),.70,.45,0),air.light_moon(unit(V(.75,.8,.10)),V(.20,.12,.09),.85,.55,-1),air.light_point(s.lt,V(1.,.46,.15)*.026*(1+.06*math.sin(t*2*math.pi*1.6)),.02)]
        fog=[air.fog_row(.010,0,14,.35,9,8.),air.fog_row(.13,-.32,.42,.95,2.8,3.),air.fog_row(.026,-.3,2.4,.85,7,8.)]
        fl=snowfall(cam,t,700,(-6,-4.6,-.3),(6,8,4),(-.14,.03,-.20),.0042,(.9,1.,1.2),1,focus=5.,sway=.2)
        return s.join(t,c,a,d,sky,fog,L,(.012,.016,.030),w,fl)
# ------------------------------------------------------------------ the Keeper
class KeeperShot(Shot):
    blood=7.
    moon=unit(V(.02,1,.17)); amb=(.006,.008,.018)
    def ground(s,S,gap=(0,12.)):
        s.h=lake(S,-7.5,s.moon,.36,6,reeds=False,far_y=50.,gap=gap,front=-14.); R=np.random.RandomState(3); m=pbr('snow_field_aerial',.9,(.55,.70,.88),.4,.35,.6,.55,6.,key='plate2')
        for k in range(46): a=R.uniform(0,6.28); r=R.uniform(1.5,4.2); floe((math.cos(a)*r,1.0+math.sin(a)*r*.9,-.27+R.uniform(-.02,.08)),R.uniform(.12,.55),(R.normal(0,.22),R.normal(0,.22),a),k,m)
        for x,y,H,r,l,sd in((-7.,5.5,9.5,.32,.18,21),(7.4,6.5,9.,.30,-.2,33),(-12,14,10,.3,.05,8),(12.5,13,10,.3,-.04,14)): [setattr(o,'location',(x,y,-.4)) for o in tree(sd,H,r,l,4,1.1)]
        S.world((.035,.05,.10),1.,s.moon,(1.,.22,.12),2.4); S.sun(unit(V(-.25,1,.5)),1.7,(.55,.68,1.),2.,'moon'); S.sun(unit(V(.03,1,.26)),.9,(1.,.18,.10),4.,'red'); S.only(S.sun(unit(V(-.7,.9,.55)),6.5,(.60,.74,1.),5.)); S.only(S.sun(unit(V(.8,.8,.3)),3.6,(1.,.28,.18),6.)); S.area((-3.5,-6,3.),(0,0,1.2),70,(.45,.60,1.),3.)
    def dark(s,t,c,a,d,fog=1.,extra=None,moonr=7.):
        cam=s.S.cam; w=V(-.4,.1,.02)*t; sky=air.sky(cam,(.005,.008,.022),(.035,.030,.060),s.moon,V(1.,.085,.040),moonr,.15,.6,(.028,.03,.07),t,.6,.4,drift=.006,moonk=1.25); L=[air.light_moon(s.moon,V(.90,.08,.04)*.20,.94,.86,0),air.light_moon(unit(V(.02,1,.32)),V(.055,.075,.16),.70,.45,0)]; F=[air.fog_row(.012*fog,0,14,.35,9,7.),air.fog_row(.11*fog,-.35,.8,.95,3.,3.),air.fog_row(.022*fog,-.3,3.,.9,6,7.)]; fl=snowfall(cam,t,1700,(-7,-7,-.3),(7,8,6),(-.9,.2,-.5),.005,(.8,.85,1.1),1,focus=6.); return s.join(t,c,a,d,sky,F,L,s.amb,w,many(fl,extra) if extra else fl)
def armsonly(P,mo,i,t): return [q for q in P if q.get('part') in('arm','hand') or q.get('kind')=='skin' and q.get('part')!='leg']
@film('keeper2',6.)
class Keeper2(KeeperShot):
    """he kneels, he breaks open, and out of the dark behind him come more arms"""
    lens=42; fst=2.8
    def build(s,S):
        s.ground(S)
        def f(t):
            k=1-smooth(2.7,3.7,t); j=.012*math.sin(t*37)*smooth(1.3,2.5,t)*(1-smooth(3.2,3.6,t)); w=smooth(2.6,3.8,t)
            def world(m):
                c=m[BI['spine_03'],:3,3]
                for sd,sx in(('l',1),('r',-1)): g=V(sx*.40,-.72,-.18); o=c+V(sx*(.95+.05*math.sin(t*3)),-.15,.42+.05*math.sin(t*2.2+sx)); ik(m,sd,g*(1-w)+o*w+V(0,0,.55*math.sin(math.pi*w)),V(sx*.8,.4,.3),1.)
            return dict(L=[('Fixing_Kneeling',60+2*math.sin(t*2),k),(*loop('Zombie_Idle_Loop',t,20),1-k)],at=(j,0,-.30),yaw=-8,lean=float(key(t,(0,10),(1.4,16),(2.6,27),(3.5,-20),(4.4,-9),(6,-6))),pitch=key(t,(0,2),(2.6,16),(3.5,-34),(4.6,-24),(6,-22)),hyaw=4+j*300,world=world)
        s.cast('k','keeper',f,lambda t: dict(eyes=key(t,(0,.35),(2.4,.12),(3.1,1.),(6,1.)),drag=.10+.5*smooth(2.9,3.4,t)*(1-smooth(3.6,5,t)),wave=2),100,.0024)
        for n,(sx,z,y,st,yaw) in enumerate(((1,.42,.34,3.1,22),(-1,.62,.42,3.4,-26),(1,.95,.55,3.8,38),(-1,1.02,.60,4.1,-40))):
            def g(t,sx=sx,z=z,y=y,st=st,yaw=yaw):
                w=smooth(st,st+1.1,t)
                def world(m):
                    c=m[BI['spine_03'],:3,3]
                    for sd in 'lr': q=1 if sd=='l' else -1; ik(m,sd,c+V(q*(.12+.95*w),-.05-.25*w,-.35+(.55+.18*q*sx)*w+.05*math.sin(t*2.6+q+st)),V(q*.7,.6,.5),1.)
                return dict(L=[(*loop('Zombie_Idle_Loop',t,18,sx*7+10),1)],at=(sx*.10,y+.8*(1-w),-.30+z*w-.55*(1-w)),yaw=yaw,lean=6,world=world)
            s.cast('x%d'%n,'keeper',g,dict(eyes=0.,drag=0.),10,.002,deform=armsonly)
        S.lens(s.camera(0),6.,s.fst); s.people(0); s.step(0); S.sm=[S.shade(unit(V(.02,1,.32)),(0,3,3),32,70,768)]
    def camera(s,t): u=core.sst(0,1,t/6.); v=core.sst(2.6,3.6,t); return Cam((-.5+.3*u,-6.6+.5*u,.62+.1*v),(0,0,.78+.55*v),s.lens,s.S.W,s.S.H)
    def step(s,t): cam=s.camera(t); s.S.lens(cam,np.linalg.norm(V(0,0,1.2)-cam.C),s.fst)
    def post(s,t,c,a,d):
        def burst(im,cam_,dep,G):
            r=t-3.0
            if not 0<r<2.6: return
            n=420; R=np.random.RandomState(6); v=R.normal(0,1,(n,3))*V(1.6,.9,1.2)+V(0,-.3,1.4); P=V(0,0,1.05)+v*(1-math.exp(-r*2.2))/1.6+V(-.5,0,-.55)*r*r*.5; air.motes(im,cam_,P,P,.010*R.uniform(.4,1.6,n),V(2.2,.55,.35)[None]*((1-r/2.6)**1.5*R.uniform(.3,1.4,n))[:,None],dep,6.,2.8)
        return s.dark(t,c,a,d,1.,burst)
@film('keeper3',6.)
class Keeper3(KeeperShot):
    """he stands up, and goes on standing up"""
    lens=27; fst=4.; blood=8.; moon=unit(V(.05,1,.42))
    def build(s,S):
        s.ground(S)
        def big(t): return 1.15+1.0*smooth(.4,4.6,t)
        s.big=big
        def f(t):
            g=smooth(.3,3.6,t)
            def world(m):
                c=m[BI['spine_03'],:3,3]
                for sd,sx in(('l',1),('r',-1)): ik(m,sd,c+V(sx*(.40+.52*g),-.45-.10*g,-.62+.55*g+.04*math.sin(t*2+sx)),V(sx*.8,.5,-.2),1.)
            return dict(L=[('Crouch_Idle_Loop',(t*12)%60,1-g),(*loop('Zombie_Idle_Loop',t,16),g)],at=(0,0,-.30/big(t)),yaw=-6,lean=float(key(t,(0,38),(3.6,-4),(4.8,10),(6,16))),pitch=key(t,(0,-10),(3.2,-26),(5,8),(6,14)),hyaw=0,world=world)
        s.cast('k','keeper',f,lambda t: dict(eyes=key(t,(0,.2),(1.6,.6),(3.6,1.)),drag=.10,wave=2),100,.0024)
        for n,(sx,z,y,st,yaw) in enumerate(((1,.40,.30,1.2,20),(-1,.62,.36,1.7,-24),(1,.92,.5,2.3,36))):
            def g(t,sx=sx,z=z,y=y,st=st,yaw=yaw):
                w=smooth(st,st+2.,t)
                def world(m):
                    c=m[BI['spine_03'],:3,3]
                    for sd in 'lr': q=1 if sd=='l' else -1; ik(m,sd,c+V(q*(.25+.85*w),-.10-.30*w,-.4+(.45+.22*q*sx)*w+.05*math.sin(t*2.2+q+st)),V(q*.7,.6,.4),1.)
                return dict(L=[(*loop('Zombie_Idle_Loop',t,18,sx*7+10),1)],at=(sx*.08,y,-.45+z*w),yaw=yaw,lean=8,world=world)
            s.cast('x%d'%n,'keeper',g,dict(eyes=0.,drag=0.),10,.002,deform=armsonly)
        S.lens(s.camera(0),6.,s.fst); s.people(0); s.step(0); S.sm=[S.shade(unit(V(.05,1,.46)),(0,3,4),34,72,768)]
    def people(s,t):
        super().people(t); k=s.big(t)       # he grows
        for a,*_ in s.act.values():
            for o in a.obs: o.matrix_world=mathutils.Matrix.Scale(k,4)
    def camera(s,t): u=core.sst(0,1,t/6.); return Cam((-.35+.25*u,-4.9+.3*u,.22),(0,0,1.05+1.35*u),s.lens,s.S.W,s.S.H)
    def step(s,t): cam=s.camera(t); s.S.lens(cam,np.linalg.norm(V(0,0,2.)-cam.C),s.fst)
    def post(s,t,c,a,d): return s.dark(t,c,a,d,.9,None,8.)
# ------------------------------------------------------------------ the key picture
@film('key',1.)
class Key(Shot):
    """Margaux in the wood with her lantern, red moon, room for the letters on the left"""
    lens=30; fst=2.8; moon=unit(V(.235,1,.180)); gw=480; blood=5.4; amb=(.004,.007,.018)
    def build(s,S):
        def h(x,y): return .16*fbm(x,y,.5,6,4)+.05*fbm(x,y,2.6,8,3)+.30*np.clip((np.abs(x-1.3-.25*np.sin(y*.5))-1.4)/3,0,1)
        h=town.drift(h,[(3.98,2.4,.35,.15),(-2.2,3.4,.32,.10),(-3.6,4.6,.36,.10)]); s.h=h; gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y)))); terrain(h,-30,30,-8,46,480,420,pbr('forrest_ground_01',.45,(.34,.36,.44),.45,.95,1.4,.34,1.6,dist=.08),py=1.4)
        for x,y,H,r,l,sd,rz in((-5.6,1.4,11,.50,.10,5,20),(5.9,2.6,11.,.46,-.08,12,10),(-3.6,7.,10.5,.34,.06,8,0),(7.6,8.5,11,.40,-.05,14,60),(7.4,15,10.,.30,.04,27,0),(-8.4,10,11,.42,.05,33,0),(-1.6,18,10,.28,-.05,21,40),(10.8,15,11,.4,-.04,40,0),(-12.5,17,11,.4,.02,41,0),(5.4,24,11,.35,.0,43,0),(.4,27,11,.33,.02,44,0),(-6.5,25,11,.36,.0,45,0)): [setattr(o,'matrix_world',M4((x,y,gz(x,y)-.15),rz)) for o in tree(sd,H,r,l,4,1.05)]
        F=[fir(k+1,9+k,link=False,dense=.6) for k in range(3)]; R=np.random.RandomState(4)
        for i in range(48):
            x=R.uniform(-30,32); y=R.uniform(20,44); k=R.uniform(.7,1.4)*(1-.35*math.exp(-((x-y*.225)/5.)**2)); [put(me,(x,y,-.4),R.uniform(0,360),k) for me in F[i%3]]
        for x,y,k,i in((-9.5,4.5,.8,0),(9.8,5.5,.75,2),(-6.8,14,1.,1)): [put(me,(x,y,gz(x,y)-.1),x*50%360,k) for me in F[i]]
        rk=model('rock_moss_set_02'); [put(rk[i%len(rk)],(x,y,gz(x,y)-.10),i*63,k,cen=True) for i,(x,y,k) in enumerate(((-1.2,1.2,.7),(5.4,1.9,.9),(-2.8,-.8,.6),(5.2,.2,.7),(-.2,4.2,.8),(2.9,5.,.6),(-4.2,2.8,1.)))]; [ [put(me,(x,y,gz(x,y)-.06),rz,1.) for me in town.stone(k,i)] for i,(x,y,k,rz) in enumerate(((-2.2,3.4,0,14),(-3.6,4.6,2,8)))]; town.setangel(h,3.98,2.35,-26,1.06,'pray','',.13,1.2); S.only(S.area((2.0,-2.4,2.6),(3.98,2.35,1.2),70,(.66,.78,1.),1.4))
        grass(S,h,-10,10,-4.8,10,60000,.34,2,snow=.35,lean=.6); grass(S,h,-6,6,-4.4,-2.2,6500,.66,5,lambda x,y: np.clip(.3+2.2*fbm(x,y,1.1,4,3),0,1)*(np.abs(x-1.1)>.8),name='grass',snow=.3)
        S.world((.040,.055,.12),1.,s.moon,(1.,.25,.15),1.); S.sun(unit(V(.34,1,.50)),2.2,(.55,.68,1.),1.8,'moon'); S.sun(unit(V(.22,1,.26)),.5,(1.,.2,.1),4.); S.only(S.sun(unit(V(.5,1,.7)),7.,(.66,.80,1.),5.)); S.only(S.sun(unit(V(-.9,.7,.4)),2.6,(.62,.76,1.),8.)); S.area((-5,-6,4.5),(0,0,1),70,(.48,.62,1.),4.)
        if getattr(s,'alone',False): s.lt=V(1.4,.7,.6); S.lens(s.camera(0),6.,s.fst); S.sm=[S.shade(unit(V(.30,1,.66)),(1,6,4),40,80,1024,blur=2.)]; return
        x0,y0=1.40,.95
        def f(t): 
            def mods(m): M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; ik(m,'r',ap(M,A3(-.20,-.42,1.30)),M[:3,:3]@A3(-.6,.7,-.5),1)
            return dict(L=[('Walk_Loop',9,.6),('Idle_Loop',10,.4)],at=(x0,y0,gz(x0,y0)-.05),yaw=-44,lean=5,pitch=-8,hyaw=-6,mods=mods)
        s.cast('m','margaux',f,dict(drag=.30,wave=1,amp=1.4),150,.0017,extra=lambda mo,i,t:[tail(mo,i,t,k=1.35,wind=V(1.,.35,.10),L=1.15,off=V(.05,.105,1.485),over=.13),tail(mo,i,t,k=1.1,wind=V(1.,.4,0),L=.8,ph=1.7,off=V(.0,.11,1.475),over=.12)])
        ex,ey=3.42,5.0      # the little one walks behind her with a lantern of her own
        def g(t):
            def mods(m): M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; ik(m,'r',ap(M,A3(-.20,-.36,1.24)),M[:3,:3]@A3(-.6,.7,-.5),1)
            return dict(L=[('Walk_Loop',25,.6),('Idle_Loop',20,.4)],at=(ex,ey,gz(ex,ey)-.06),yaw=-38,lean=5,pitch=-4,hyaw=-4,mods=mods)
        s.cast('e','elodie',g,dict(drag=.22,wave=1,amp=1.2),90,.0026); S.lens(s.camera(0),6.,s.fst); s.people(0); q=s.act['e'][1].pos('middle_01_r',0)+V(0,0,-.03); town.lantern(q,.95,30); s.lt2=q+V(0,0,-.26); S.point(s.lt2+V(-.02,-.05,0),10.,(1.,.50,.18),.04,'lamp2'); mo=s.act['m'][1]; p=mo.pos('middle_01_r',0)+V(0,0,-.03); town.lantern(p,1.05,30); s.lt=p+V(0,0,-.28); S.point(s.lt+V(-.02,-.05,0),9.,(1.,.50,.18),.04,'lamp'); S.sm=[S.shade(unit(V(.30,1,.66)),(1,6,4),40,80,1024,blur=2.)]
    def camera(s,t): return Cam((.05,-6.2,1.25),(-.02,2,1.60),s.lens,s.S.W,s.S.H)
    def step(s,t): cam=s.camera(t); s.S.lens(cam,np.linalg.norm(V(1.40,.95,1.2)-cam.C),s.fst); s.S.wind.blow(3.,(1,.2),.6)
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(3.,1,.2); sky=air.sky(cam,(.006,.010,.028),(.045,.050,.10),s.moon,V(1.,.085,.040),5.4,.17,.55,(.034,.044,.10),5.,1.1,.45,moonk=1.3); L=[air.light_moon(s.moon,V(.85,.08,.04)*.20,.94,.88,0),air.light_moon(unit(V(.26,1,.42)),V(.15,.21,.42),.88,.62,0),air.light_point(s.lt,V(1.,.46,.15)*.070,.02)]+([air.light_point(s.lt2,V(1.,.46,.15)*.060,.02)] if hasattr(s,'lt2') else []); fog=[air.fog_row(.008,0,16,.35,9,8.),air.fog_row(.070,.0,.8,.95,3.4,3.5),air.fog_row(.016,0,4.,.9,7,8.)]
        lit=lambda P: V(1.,.46,.15)[None]*.8/((P-s.lt)**2).sum(1,keepdims=True).clip(.06)
        return s.join(t,c,a,d,sky,fog,L,s.amb,w,snowfall(cam,t,1500,(-8,-4.8,0),(8,10,6),(.4,.05,-.42),.0046,(.6,.75,1.05),1,focus=6.,lit=lit))
# ------------------------------------------------------------------ behind the title
@film('title',26.)
class Title(Shot):
    """she stands at the lake with her lantern and does not go. Red moon with all its seas, fog, the wind, a stone angel. The left third stays quiet for the words. Goes round: the last two seconds melt into the first"""
    lens=36; fst=3.2; moon=unit(V(.165,1,.150)); T=24.; every=3; blood=5.0; amb=(.005,.008,.020); cost=1.
    def build(s,S):
        s.pa=(2.38,1.0,-20,.80); h=lake(S,2.6,s.moon,.40,5,far_y=50.,gap=(8.,10.),deco=lambda h: town.drift(h,[(s.pa[0],s.pa[1],.44,.16)])); s.h=h; gz=lambda x,y: float(h(np.array(float(x)),np.array(float(y)))); s.gz=gz
        M,red=town.setangel(S.h0,*s.pa[:4],'weep','AUBERT',.14,1.); 
        for x,y,H,r,l,sd,rz in((-3.9,1.6,9.2,.34,.12,5,25),(5.6,3.2,8.6,.27,-.16,12,0),(-7.2,6.5,9.5,.32,.06,8,0),(-10.5,12.,10.,.34,.04,33,0),(9.6,11,9.,.28,-.08,14,60)): [setattr(o,'matrix_world',M4((x,y,(gz(x,y) if y<4 else -.4)-.12),rz)) for o in tree(sd,H,r,l,4,1.1)]
        for x,y,k,i in((-5.6,8.,.8,0),(-8.6,14.,1.,1),(10.6,9.,.85,2),(14,17,1.1,0),(-12,22,1.1,2),(-4.2,30,.9,1)): [put(me,(x,y,-.45),x*77%360,k) for me in S.firs[i]]
        for i,(x,y,k) in enumerate(((-1.9,1.5,.7),(4.3,1.2,.6),(-3.0,-.4,.6),(4.4,-.2,.5))): r=model('rock_moss_set_02'); put(r[i%len(r)],(x,y,gz(x,y)-.10),i*70,k,cen=True)
        grass(S,h,-8,8,-5.2,2.6,52000,.28,2,snow=.7); grass(S,h,.2,1.8,.4,1.7,1500,.22,6,lambda x,y: np.exp(-((x-1.02)**2+(y-.95)**2)/.16)); grass(S,h,-3.6,3.8,-4.5,-2.8,3600,.52,5,lambda x,y: np.clip(.25+2.2*fbm(x,y,1.3,4,3),0,1),name='grass')
        S.world((.040,.058,.12),1.,s.moon,(1.,.20,.12),1.8); S.sun(unit(V(.22,1,.42)),2.1,(.58,.70,1.),1.8,'moon'); S.sun(unit(V(.165,1,.21)),.55,(1.,.18,.09),4.,'red'); S.only(S.sun(unit(V(.45,1,.55)),6.5,(.66,.80,1.),5.)); S.only(S.sun(unit(V(-.8,.8,.35)),2.2,(1.,.34,.22),7.)); S.only(S.area((.4,-3.6,2.9),(2.3,1.,1.7),30,(.60,.72,1.),1.6)); S.area((-5,-6,4.2),(0,0,1),70,(.48,.62,1.),3.5)
        w=2*math.pi/s.T; s.w=w; x0,y0=1.02,.95
        def f(t):
            def mods(m): M=m[BI['spine_03']]@core.IREST[BI['spine_03']]; ik(m,'r',ap(M,A3(-.47,-.13,1.10+.006*math.sin(6*w*t))),M[:3,:3]@A3(-.7,.6,-.5),1)
            return dict(L=[('Idle_Loop',(15+3*math.sin(6*w*t))%60,1)],at=(x0,y0,gz(x0,y0)-.07),yaw=196,lean=2+.6*math.sin(6*w*t),side=.4*math.sin(w*2*t),pitch=-8+2*math.sin(w*t),hyaw=6*math.sin(w*t),mods=mods)
        g=lambda t: .62+.16*math.sin(w*3*t)+.10*math.sin(w*7*t+1); s.g=g
        s.cast('m','margaux',f,lambda t: dict(drag=.05+.07*g(t),wave=round((s.dur+1)*24/(s.T*24)*10),amp=1.3),110,.0021,extra=lambda mo,i,t:[tail(mo,i,t,k=g(t)*1.15,wind=V(-1.,.10,.05),L=.98,off=V(.05,.105,1.485),over=.13,freq=10/s.T*2.),tail(mo,i,t,k=g(t),wind=V(-1.,.10,0),L=.68,ph=1.7,off=V(.0,.11,1.475),over=.12,freq=10/s.T*2.)])
        s.la=town.lantern((0,0,0),.95,24); s.lp=S.point((0,0,0),9.,(1.,.50,.18),.04,'lamp'); dk=plain('blackwater',(.004,.005,.008),.06,spec=.9); s.dr=[mesh(*core.ball((0,0,0),(.0065,.0065,.012),None,10,8)[:2],dk,name='drop') for _ in range(9)]; pd=core.ball((0,0,0),(.22,.16,.006),None,24,6); mesh(np.asarray(pd[0])*(1+.25*np.sin(np.arctan2(pd[0][:,1:2],pd[0][:,:1])*3))+V(x0-.02,y0-.04,gz(x0,y0)+.004),pd[1],dk,name='pool'); s.p0=(x0,y0)
        S.lens(s.camera(0),6.,s.fst); s.people(0); s.step(0); S.sm=[S.shade(unit(V(.165,1,.36)),(1,4,3),34,72,900)]
    def camera(s,t): a=2*math.pi*t/s.T; return Cam((.10+.22*math.sin(a),-5.15+.14*math.cos(a),1.24+.04*math.sin(a+1)),(.18+.05*math.sin(a),2,1.42),s.lens,s.S.W,s.S.H)
    def step(s,t):
        S=s.S; cam=s.camera(t); S.lens(cam,np.linalg.norm(V(1.02,.95,1.1)-cam.C),s.fst); S.wind.blow(t,(-1,.15),.42+.12*s.g(t)); mo=s.act['m'][1]; i=t*24; p=mo.pos('middle_01_r',i)+V(0,0,-.03); [setattr(o,'matrix_world',M4(p,20,1.,2*math.sin(s.w*5*t),1.5*math.sin(s.w*4*t))) for o in s.la]; s.lt=p+V(0,0,-.255); s.lp.location=s.lt+V(0,.03,0); s.lp.data.energy=24*(1+.05*math.sin(s.w*40*t)+.04*math.sin(s.w*61*t))
        R=np.random.RandomState(2); z0=s.gz(*s.p0)
        for k,o in enumerate(s.dr):      # black water that will not leave her
            u=(t/ (s.T/11)+k/9)%1; a=R.uniform(0,6.28); q=V(s.p0[0]+.22*math.cos(a),s.p0[1]+.16*math.sin(a),0); fall=u*1.2*(s.T/11); z=z0+.50-4.6*fall*fall*.5 if fall<.46 else -9; o.location=(q[0],q[1],z)
    def lensonly(s,t): s.S.cam=s.camera(t)
    def post(s,t,c,a,d):
        cam=s.S.cam; w=V(-.22,.05,.004)*t; sky=air.sky(cam,(.006,.010,.027),(.040,.050,.105),s.moon,V(1.,.085,.040),5.0,.20,.60,(.036,.047,.10),t,.9,.45,drift=.002,moonk=1.25)
        L=[air.light_moon(s.moon,V(.80,.09,.05)*.22,.94,.88,0),air.light_moon(unit(V(.165,1,.36)),V(.13,.185,.36),.78,.52,0),air.light_point(s.lt,V(1.,.46,.15)*.075,.02)]
        fog=[air.fog_row(.011,0,14,.35,9,8.),air.fog_row(.085,-.34,.70,.95,3.2,3.5),air.fog_row(.022,-.3,3.2,.88,7,8.)]; lit=lambda P: V(1.,.46,.15)[None]*.45/((P-s.lt)**2).sum(1,keepdims=True).clip(.06)
        return s.join(t,c,a,d,sky,fog,L,s.amb,w,snowfall(cam,t,1500,(-7,-4.8,-.3),(7,9,5),(-.30,.05,-.34),.0044,(.7,.85,1.15),1,focus=6.,lit=lit))
