"""stone angels and the staircase. python angel.py OUT weep|kneel|stairs     parts(kind) can be used in any scene (kind 'stone', see stone())"""
import sys,os; from fig3 import *; import fig3
from cast import hairdo,scalp,tophat
from core import *
G0=rgb('8F939C')
def box(c,s,b=.02,n=6,wob=0.,seed=0):
    """a block with worn edges"""
    c=np.asarray(c,float); s=np.asarray(s,float)/2; V=[];F=[];U=[];o=0; R=np.random.RandomState(seed)
    t=np.sort(np.concatenate([np.linspace(-1,1,n*2+1),[-.96,.96]])); A,B=np.meshgrid(t,t)
    for ax in range(3):
        for sg in(-1,1):
            P=np.zeros(A.shape+(3,)); P[...,ax]=sg; P[...,(ax+1)%3]=A; P[...,(ax+2)%3]=B*sg; Q=P*s; k=np.clip(np.abs(P)*s-(s-b),0,None); inner=np.sign(P)*(np.abs(P)*s-k); d=k/np.maximum(np.linalg.norm(k,axis=-1,keepdims=True),1e-9); Q=np.where((k>0).sum(-1,keepdims=True)>1,inner+np.sign(P)*d*b,Q)
            if wob: Q=Q+wob*np.sin(Q[...,[1,2,0]]*31+seed)*np.sin(Q[...,[2,0,1]]*17+seed*2)
            v,f,u=sheet(Q+c); V.append(v); F.append(f+o); U.append(u); o+=len(v)
    return np.concatenate(V),np.concatenate(F),np.concatenate(U)
def wing(root,sx,up,fold,size=1.0,seed=0,R=None):
    """three rows of feathers hang from a bent arm. fold 0: open, 1: closed along the back"""
    Rn=np.random.RandomState(seed); O=np.asarray(root,float); a=lerp(1.0,.30,fold); arm=np.array([O,O+A3(sx*.20*a,.16,.22)*size,O+A3(sx*.44*a,.24,.40+.10*up)*size,O+A3(sx*.66*a,.27,.34+.16*up)*size,O+A3(sx*.80*a,.27,.14+.20*up)*size]); C=spline(arm,40); L=[tube(arm,[.05*size,.060*size,.052*size,.040*size,.018*size],12,30,.8)]
    for row,(n,l,w,dy) in enumerate(((13,1.02,.070,.035),(12,.66,.062,.0),(11,.36,.052,-.032))):
        for k in range(n):
            t=(k+.6)/n; p=C[int(t*39)]+A3(0,dy*size,-.01); ln=l*size*(.55+.55*math.sin(math.pi*min(1,.25+t*.62)))*(1+Rn.uniform(-.05,.05)); d=unit(A3(sx*(.10+.42*t)*a+sx*.03,.05+.03*row,-1.0)); q=[p,p+d*ln*.35+A3(0,.02,0),p+d*ln*.72+A3(sx*.02,.012,0),p+d*ln+A3(sx*.05*t,-.01,.02*t)]; L.append(lock(bez_(q,12),w*size*(1.1-.25*t),.22,8,center=p+A3(0,-.5,0)))
    return L
def bez_(P,n): return spline(np.asarray(P,float),n)
class Stone(cast.Fig):
    head=1.22; leg=1.0; sh=.94; eye='sad'; hyaw=-6
def parts(kind='weep',base=True,snow=False,scarf=False):
    """weep: tall, the hands before the face. kneel: a smaller one, on one knee. pray: a child, hands folded"""
    F=Stone(); h0={'weep':.86,'kneel':.52,'pray':.60}[kind]; k={'weep':1.0,'kneel':1.0,'pray':.72}[kind]
    def mods(m,t):
        c=m[BI['spine_03'],:3,3]; hd=m[BI['Head'],:3,3]+A3(0,-.02,.10)
        if kind=='pray' or kind=='kneel': ik(m,'l',c+A3(.030,-.27,-.02),A3(.8,.4,-.7)); ik(m,'r',c+A3(-.030,-.27,-.02),A3(-.8,.4,-.7))
        else: ik(m,'l',hd+A3(.055,-.150,-.075),A3(.9,-.1,-.8)); ik(m,'r',hd+A3(-.055,-.150,-.055),A3(-.9,-.1,-.8))
    mo=Motion({'weep':'Idle_Loop','kneel':'Fixing_Kneeling','pray':'Idle_Loop'}[kind],[60 if kind=='kneel' else 4]*3,False,1.0,F.head,F.hyaw,{'weep':-34,'kneel':-26,'pray':-26}[kind]*-1,{'weep':7,'kneel':4,'pray':5}[kind],None,F.sh,mods); par=dict(drag=.0,wave=0,lag=.0,eyes=0.); P=[]
    S=lambda g,**q: P.append(dict(g=g,kind='stone',c=G0,**q))
    for sd in 'lr':
        for q in F.leg_(mo,1,sd,G0): S(q['g'])
    for q in (F.skirt(mo,1,par,G0,.98 if kind!='kneel' else .80,.100,.34,11,.075,hem=lambda a:1+.03*np.sin(a*7),nu=132,nv=34),F.skirt(mo,1,par,G0,.52,.112,.30,9,.050,hem=lambda a:.80+.30*np.abs(np.sin(a*2.5+.4)),seed=9,nu=120,nv=24)): S(q['g'])
    S(F.torso(mo,1,G0,(.104,.090,.104,.122,.062))['g']); S(F.neck(mo,1,.042)['g'])
    for sd in 'lr':
        S(F.arm(mo,1,sd,G0,(.050,.044,.040))['g']); S(F.cuff(mo,1,sd,G0,.070,.30,.92)['g'])
        for q in F.hand(mo,1,sd,G0,1.15): S(q['g'])
    S(F.cape(mo,1,par,G0,.26,.066,.70,8,.045,nu=110,nv=20)['g']); S(F.skull(mo,1,par,1.02)['g']); S(_cap(mo,1,G0)['g'] if False else ball(HC,SK*1.06,mo.at('Head',1),36,26,lambda X:np.where(X[...,1:2]<-.55,X*A3(1,.92,1),X)))
    F.H=hairdo(np.random.RandomState(31),11,9,.34,.28,(.036,.046),bang=5,len_mid=.05,flick=.03)
    M=mo.at('Head',1); hc=ap(M,HC); bd=(mo.pos('pelvis',1),mo.pos('neck_01',1),.10)
    S(join([lock(follow(mo,1,q['P'],'Head',HC,0,q['hang'],0,0,q['ph'],0,A3(0,1,0),bd if q.get('body',1) else None,SK*1.05),q['w'],.5,9,center=hc) for q in F.H]))
    B=mo.at('spine_03',1); r=[ap(B,A3(sx*.075,.105,1.40)) for sx in(1,-1)]; W=[]
    for sx,o in zip((1,-1),r): W+=wing(o,sx,.55 if kind=='weep' else .2,.52 if kind=='weep' else .72,1.18 if kind=='weep' else .92,seed=4+sx)
    S(join(W))
    if scarf:     # her scarf, wound round the stone neck, one end hanging down to the plinth
        S(F.scarf(mo,1,k=1.42)['g'],red=1); q=ap(B,A3(.11,-.17,1.40)); T_=spline([q,q+A3(.05,-.05,-.18),q+A3(.02,-.03,-.42),q+A3(.09,-.07,-.70),q+A3(.05,-.04,-.95)],40); S(tube(T_,np.interp(np.linspace(0,1,40),[0,.2,.8,1],[.050,.064,.074,.060]),18,None,.22,side=A3(1,.2,0)),red=1)
    z0=min(p['g'][0][:,2].min() for p in P)
    for p in P: v,f,u=p['g']; p['g']=((v-A3(0,0,z0))*k+A3(0,0,h0),f,u)
    if base:
        if kind=='weep': S(box((0,.02,.11),(1.02,1.02,.22),.025,wob=.006,seed=1)); S(box((0,.02,.46),(.78,.78,.50),.018,wob=.005,seed=2)); S(box((0,.02,.77),(.92,.92,.12),.030,wob=.005,seed=3)); S(box((0,.02,.845),(.74,.74,.05),.02,wob=.004,seed=4)); S(box((0,-.385,.47),(.54,.03,.30),.010,wob=.002,seed=5),plate=1)
        else: w=.92 if kind=='kneel' else .62; S(box((0,.05,.10),(w*1.16,w*1.16,.20),.025,wob=.006,seed=1)); S(box((0,.05,(h0-.20)/2+.20),(w,w,h0-.20+.02),.020,wob=.006,seed=2)); S(box((0,.05-w/2-.008,(h0+.16)/2),(w*.66,.03,h0*.42),.010,wob=.002,seed=5),plate=1)
    return P,mo
def stone(name='stone',snow=0.,moss=.8,plate=None):
    """old limestone: veins, pits, black rain, moss where water stands, snow on what looks up"""
    t=newmat(name); tc=t.n('ShaderNodeTexCoord'); ge=t.n('ShaderNodeNewGeometry'); P=tc.outputs['Object']
    def nz(s,d=6,r=.6,dist=0.): return t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':s,'Detail':d,'Roughness':r,'Distortion':dist}).outputs[0]
    big,mid,fine=nz(2.2,5),nz(9,7,.65,.4),nz(60,4,.7); vor=t.n('ShaderNodeTexVoronoi',{'Vector':P,'Scale':5.5},feature='DISTANCE_TO_EDGE').outputs[0]; crack=t.math('LESS_THAN',t.math('ADD',vor,t.math('MULTIPLY',t.math('SUBTRACT',mid,.5),.10)),.0065)
    ramp=t.n('ShaderNodeValToRGB',{0:t.math('ADD',t.math('MULTIPLY',mid,.6),t.math('MULTIPLY',big,.4))}); e=ramp.color_ramp.elements; e[0].position=.30; e[0].color=(.060,.066,.080,1); e[1].position=.72; e[1].color=(.36,.375,.41,1); q=e.new(.5); q.color=(.17,.18,.205,1)
    ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.10},samples=6); dirt=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.35,'From Max':.95,'To Min':.22,'To Max':1.0}).outputs[0]
    N=t.n('ShaderNodeSeparateXYZ',{0:ge.outputs['Normal']}).outputs[2]
    mp=t.n('ShaderNodeMapping',{'Vector':P,'Scale':(26,26,1.6)}); st=t.n('ShaderNodeTexNoise',{'Vector':mp.outputs[0],'Scale':1.0,'Detail':4}).outputs[0]; streak=t.n('ShaderNodeMapRange',{'Value':st,'From Min':.52,'From Max':.72,'To Min':1.,'To Max':.42}).outputs[0]
    v=t.math('MULTIPLY',dirt,streak); v=t.math('MULTIPLY',v,t.math('SUBTRACT',1.0,t.math('MULTIPLY',crack,.75)))
    c=t.n('ShaderNodeVectorMath',{0:ramp.outputs[0]},operation='SCALE'); t.t.links.new(v,c.inputs['Scale'])
    mk=t.math('MULTIPLY',t.n('ShaderNodeMapRange',{'Value':t.math('ADD',N,t.math('MULTIPLY',t.math('SUBTRACT',mid,.5),2.2)),'From Min':.25,'From Max':1.0}).outputs[0],moss,clamp=True); m=t.n('ShaderNodeMix',{0:mk,'A':c.outputs[0],'B':(.050,.075,.038,1)},data_type='RGBA'); col=[o for o in m.outputs if o.type=='RGBA'][0]
    if snow:
        sk=t.n('ShaderNodeMapRange',{'Value':t.math('ADD',N,t.math('MULTIPLY',t.math('SUBTRACT',mid,.5),.7)),'From Min':.62,'From Max':.80}).outputs[0]; m2=t.n('ShaderNodeMix',{0:t.math('MULTIPLY',sk,snow),'A':col,'B':(.62,.68,.80,1)},data_type='RGBA'); col=[o for o in m2.outputs if o.type=='RGBA'][0]
    h=t.math('ADD',t.math('MULTIPLY',mid,.6),t.math('MULTIPLY',fine,.25)); h=t.math('SUBTRACT',h,t.math('MULTIPLY',crack,.5)); bp=t.n('ShaderNodeBump',{'Strength':.75,'Distance':.018,'Height':h}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':.86,'Normal':bp.outputs[0],'Specular IOR Level':.25}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); return t.m
for _s in ('ShaderNodeMix',): pass
def text(s,txt,p,size,rot=(math.pi/2,0,0),mat=None,depth=.004):
    c=bpy.data.curves.new('t','FONT'); c.body=txt; c.size=size; c.extrude=depth; c.align_x='CENTER'; c.align_y='CENTER'; o=bpy.data.objects.new('t',c); o.location=p; o.rotation_euler=rot; s.sc.collection.objects.link(o)
    if mat: c.materials.append(mat)
    return o
def add(s,P,mat):
    for p in P: s.mats.setdefault('stone',mat)
    old=s.mat; s.mat=lambda k,p,par,i: mat; s.who='stone'; s.add(P,{},0); s.mat=old
def shot(out,name,build,W,H,ppm,ox,oy,yaw,elev,spp=64,lights=dict(key=2.6,rim=3.2,amb=.55,fill=.9),ss=1.0):
    """one prop with the size, foot and scale the game expects"""
    S=Stage('stone',spp); V=View(int(ppm*ss),W/ppm,H/ppm,0,yaw,elev,1); V.ox=ox*ss; V.oy=oy*ss; build(S,V); import mathutils
    B=V.B; M=np.eye(4); M[:3,0],M[:3,1],M[:3,2]=B[0],B[1],B[2]; w,h=int(W*ss),int(H*ss); cx=(w/2-V.ox)/V.ppm; cy=(V.oy-h/2)/V.ppm; M[:3,3]=B[0]*cx+B[1]*cy+B[2]*20; S.cam.matrix_world=mathutils.Matrix(M.tolist()); S.cam.data.ortho_scale=max(w,h)/V.ppm; S.sc.render.resolution_x=w; S.sc.render.resolution_y=h; S.light(V,**lights)
    p=f'{out}/{name}.exr'; S.render(p); c,n,g=readexr(p); os.remove(p); col,nr=finish(c,n,g,V,1/ss); cv2.imwrite(f'{out}/{name}.png',col[...,[2,1,0,3]]); cv2.imwrite(f'{out}/{name}_n.png',nr[...,::-1]); print(name,col.shape,flush=True)
def red():
    t=newmat('red'); tc=t.n('ShaderNodeTexCoord'); a=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':70,'Detail':3}).outputs[0]; w=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':5,'Detail':4}).outputs[0]; r=t.n('ShaderNodeValToRGB',{0:w}); e=r.color_ramp.elements; e[0].position=.35; e[0].color=(*lin((86,12,20)),1); e[1].position=.7; e[1].color=(*lin((176,30,40)),1); bp=t.n('ShaderNodeBump',{'Strength':.5,'Distance':.004,'Height':a}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':r.outputs[0],'Roughness':.9,'Normal':bp.outputs[0],'Sheen Weight':.15}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); return t.m
def b_angel(kind,snow,txt,scarf=False):
    def f(S,V):
        m=stone('st',snow); P,mo=parts(kind,scarf=scarf); add(S,[p for p in P if not p.get('red')],m)
        if scarf: add(S,[p for p in P if p.get('red')],red())
        if 1: pass
        z={'weep':.47,'kneel':.34,'pray':.38}[kind]; y={'weep':-.402,'kneel':.05-.46-.026,'pray':.05-.31-.026}[kind]
        d=newmat('letters'); d.n('ShaderNodeOutputMaterial',{'Surface':d.n('ShaderNodeBsdfDiffuse',{'Color':(.012,.013,.016,1)}).outputs[0]}); text(S,txt,(0,y,z),.105 if kind=='weep' else .085,mat=d.m)
    return f
# ------------------------------------------------------------------ the staircase: two pictures, what lies behind her and the rail in front of her
def wood(name,c0,c1,grain=(26,2.2,26),rough=.62,rot_=None):
    t=newmat(name); tc=t.n('ShaderNodeTexCoord'); mp=t.n('ShaderNodeMapping',{'Vector':tc.outputs['Object'],'Scale':grain}); 
    if rot_: mp0=t.n('ShaderNodeMapping',{'Vector':tc.outputs['Object'],'Rotation':rot_}); t.t.links.new(mp0.outputs[0],mp.inputs['Vector'])
    a=t.n('ShaderNodeTexNoise',{'Vector':mp.outputs[0],'Scale':1.0,'Detail':7,'Roughness':.62,'Distortion':.7}).outputs[0]; big=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':2.6,'Detail':4}).outputs[0]; r=t.n('ShaderNodeValToRGB',{0:t.math('ADD',t.math('MULTIPLY',a,.72),t.math('MULTIPLY',big,.28))}); e=r.color_ramp.elements; e[0].position=.34; e[0].color=(*lin(c0),1); e[1].position=.68; e[1].color=(*lin(c1),1)
    ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.09},samples=6); d=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.3,'From Max':.95,'To Min':.28,'To Max':1.}).outputs[0]; c=t.n('ShaderNodeVectorMath',{0:r.outputs[0]},operation='SCALE'); t.t.links.new(d,c.inputs['Scale']); bp=t.n('ShaderNodeBump',{'Strength':.45,'Distance':.006,'Height':a}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':c.outputs[0],'Roughness':rough,'Normal':bp.outputs[0],'Specular IOR Level':.4}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); return t.m
def carpet(name):
    t=newmat(name); tc=t.n('ShaderNodeTexCoord'); a=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':90,'Detail':3}).outputs[0]; w=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':3.2,'Detail':5}).outputs[0]; y=t.n('ShaderNodeSeparateXYZ',{0:tc.outputs['Object']}).outputs[1]; ed=t.math('GREATER_THAN',t.math('ABSOLUTE',y),.255); ed2=t.math('LESS_THAN',t.math('ABSOLUTE',y),.285)
    r=t.n('ShaderNodeValToRGB',{0:w}); e=r.color_ramp.elements; e[0].position=.36; e[0].color=(*lin((30,8,11)),1); e[1].position=.70; e[1].color=(*lin((92,20,26)),1); m=t.n('ShaderNodeMix',{0:t.math('MULTIPLY',ed,ed2),'A':r.outputs[0],'B':(*lin((150,118,66)),1)},data_type='RGBA'); col=[o for o in m.outputs if o.type=='RGBA'][0]
    ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.12},samples=6); d=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.3,'From Max':.95,'To Min':.25,'To Max':1.}).outputs[0]; c=t.n('ShaderNodeVectorMath',{0:col},operation='SCALE'); t.t.links.new(d,c.inputs['Scale']); bp=t.n('ShaderNodeBump',{'Strength':.6,'Distance':.004,'Height':a}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':c.outputs[0],'Roughness':1.0,'Normal':bp.outputs[0],'Sheen Weight':.06,'Specular IOR Level':.05}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); return t.m
def turned(x,y,z0,z1,r=.021):
    p=[1.5,1.5,.8,1.25,.75,.95,1.45,1.2,.8,.75,1.25,.8,1.4,1.4]; return tube([[x,y,z] for z in np.linspace(z0,z1,len(p))],[r*q for q in p],12,44)
YAW,ELEV,WD=0.,0.,1.16      # seen straight from the side, so its foot stands level on the floor; the depth is a slant (SX,SZ)
SX,SZ=.36,.30
def b_stairs(front):
    def f(S,V):
        c,s=math.cos(math.radians(YAW)),math.sin(math.radians(YAW)); se,ce=math.sin(math.radians(ELEV)),math.cos(math.radians(ELEV)); X=4.5/c; Z=(4.7-X*se*s)/ce; n=18; run,rise=X/n,Z/n; an=math.atan2(rise,run); L=math.hypot(X,Z); o=-rise*.5
        slope=(0,an,0); wY=wood('wy',(38,24,20),(104,66,48)); wZ=wood('wz',(30,19,17),(82,52,40),(24,24,2.0)); wS=wood('ws',(34,21,18),(96,60,45),(2.0,24,24),.5,slope); br=wood('br',(120,86,34),(190,150,76),(6,6,6),.35); cp=carpet('cp')
        def put(g,m): v=g[0].copy(); v[:,0]-=SX*v[:,1]; v[:,2]+=SZ*v[:,1]; add(S,[dict(g=(v,g[1],g[2]),kind='stone',c=G0)],m)
        ys=-WD/2+.045; yf=WD/2-.045
        def rail(y,full):
            G=[]
            for i in range(n):
                zt=(i+1)*rise+o
                for q in(.27,.77): x=(i+q)*run; G.append(turned(x,y,zt,x*rise/run+.90))
            put(join(G),wZ); a=A3(-.02,y,.90-.02); b=A3(X-.04,y,Z+.90-.02); P=[lerp(a,b,t) for t in np.linspace(0,1,12)]; put(tube(P,[.040]*12,16,40,1.25,side=A3(0,1,0)),wS)
            for x,z,h in((-.10,o-.02,1.12),(X+.06,Z+o,1.22)): put(box((x,y,z+h/2),(.105,.105,h),.012,wob=.001),wZ); put(box((x,y,z+h+.012),(.135,.135,.028),.008),wZ); put(ball((x,y,z+h+.075),(.056,.056,.060)),br)
        if front: rail(ys,True); return
        T=[];R=[];C=[];B=[]
        for i in range(n):
            x0=i*run; zt=(i+1)*rise+o; T.append(box((x0+run/2-.014,0,zt-.021),(run+.052,WD+.05,.042),.012,wob=.0015,seed=i)); R.append(box((x0+.010,0,zt-.042-(rise-.042)/2),(.020,WD-.03,rise-.040),.004)); C.append(box((x0+run/2-.016,0,zt+.004),(run+.058,.62,.012),.005)); C.append(box((x0-.004,0,zt-.05-(rise-.05)/2),(.012,.62,rise-.052),.004))
            h=max(.02,zt-.05+.3); B.append(box((x0+run/2,-WD/2+.012,h/2-.3),(run+.002,.024,h),.004,wob=.0008,seed=i+40))
        put(join(T),wY); put(join(R),wY); put(join(C),cp); put(join(B),wZ)
        def beam(p,q,w,h,y,m): d=A3(*q)-A3(*p); l=np.linalg.norm(d); a=math.atan2(d[2],d[0]); g=box((0,0,0),(l,w,h),.010,wob=.001); Rm=np.array([[math.cos(a),0,-math.sin(a)],[0,1,0],[math.sin(a),0,math.cos(a)]]); v=g[0]@Rm.T+(A3(*p)+A3(*q))/2+A3(0,y,0); put((v,g[1],g[2]),m)
        beam((-.05,0,-.02+o),(X,0,Z-.05+o),.060,.24,-WD/2-.006,wS); beam((.30,0,.03),(X+.08,0,.03),.05,.12,-WD/2-.004,wY)
        for k in range(1,6): x=X*k/5.; zt=x*rise/run-.16; put(box((x,-WD/2-.006,zt/2),(.085,.050,zt),.008),wZ)
        for k in range(1,5): x0,x1=X*k/5.+.10,X*(k+1)/5.-.10; h=x0*rise/run-.42; put(box(((x0+x1)/2,-WD/2-.004,h/2+.12),(x1-x0,.036,h),.016,wob=.001),wZ)
        rail(yf,True)
    return f
if __name__=='__main__':
    out=sys.argv[1]; ss=float(os.environ.get('SS',1.25)); spp=int(os.environ.get('SPP',64)); LG=dict(key=3.0,rim=2.6,amb=.65,fill=1.4)
    J=dict(cross=lambda:shot(out,'cross',b_angel('weep',.8,'AUBERT',True),660,1010,256,330,950,24,6,spp,ss=ss),grave_b=lambda:shot(out,'grave_b',b_angel('pray',.0,'·'),456,600,240,228,525,30,6,spp,ss=ss),grave_d=lambda:shot(out,'grave_d',b_angel('weep',.0,'·'),620,960,240,310,900,-30,6,spp,ss=ss),
        istairs=lambda:shot(out,'istairs',b_stairs(False),1420,1500,224,190,1410,YAW,ELEV,spp,LG,ss=ss),istairs_f=lambda:shot(out,'istairs_f',b_stairs(True),1420,1500,224,190,1410,YAW,ELEV,spp,LG,ss=ss))
    for k in sys.argv[2:]: J[k]()
