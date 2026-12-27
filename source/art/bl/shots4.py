"""The teaser for people who do not know the game: ten seconds, no story given away. She stands at the lake. The world stops. One thing goes on moving.
job.json: {"shots":["tease"],"res":[1920,1080],"spp":40,"step":1,"shards":18,"n":1}   put together by ../tease.py"""
from shots3 import *
import angel as A_
# ------------------------------------------------------------------ time runs, slows down between 3.0 and 4.2 s, and stands still
_T=np.arange(0,14,1/240.); _r=1-core.sst(3.0,4.2,_T); _tau=np.concatenate([[0],np.cumsum(_r)[:-1]/240.])
tau=lambda t: float(np.interp(t,_T,_tau))
lampk=lambda t: float(np.interp(t,(3.3,3.55,3.65,3.85,3.95,4.15,4.5),(1,.55,.85,.35,.55,.12,0)))
@film('tease',7.5)
class Tease(Title):
    every=1; fst=2.8; expo=1.; cost=1.
    glow=()
    def cast(s,n,who,fn,par=None,per=100,rad=.0024,lagk=1.7,deform=None,extra=None):
        p=par; Title.cast(s,n,who,lambda t: fn(tau(t)),(lambda t: p(tau(t))) if callable(p) else p,per,rad,lagk,deform,(lambda mo,i,t: extra(mo,i,tau(t))) if extra else None)
    def build(s,S):
        old=town.setangel
        def mine(h,x,y,rz=0.,k=1.,kind='weep',txt='AUBERT',sink=.12,tilt=0.):
            P,mo=A_.parts(kind); st=A_.stone('st_tease',.8); hd=P[-9:-6]; rest=P[:-9]+P[-6:]; M=M4((x,y,float(h(np.array(float(x)),np.array(float(y))))-sink),rz,k,0,tilt); H=mo.at('Head',1); O=[]
            for nm,L in(('angel',rest),('ahead',hd)):
                v,f,u=core.join([p['g'] for p in L]); me=mesh(v,f,st,u,True,nm,link=False); me.normals_split_custom_set_from_vertices(vnormals(np.asarray(v,float),f).astype(np.float32)); o=bpy.data.objects.new(nm,me); o.matrix_world=M; bpy.context.scene.collection.objects.link(o); bpy.data.collections['cast'].objects.link(o); O.append(o)
            b=P[-8]['g'][0]; c0=(b.min(0)+b.max(0))/2; q=ap(H,core.ball(A_.HC,A_.SK*1.06,None,36,26)[0]); off=c0-(q.min(0)+q.max(0))/2; piv=mo.pos('neck_01',1)+off+V(0,0,.06); s.hd=(O[1],np.array(M),piv); s.eyes=[]
            em=bpy.data.materials.new('aeye'); em.use_nodes=True; nt=em.node_tree; nt.nodes.clear(); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(1.,.62,.50,1); e.inputs[1].default_value=0; nt.links.new(e.outputs[0],nt.nodes.new('ShaderNodeOutputMaterial').inputs[0]); s.em=e
            for sx in(-1,1): g=core.ball(A_.HC+V(sx*.036,-A_.SK[1]*1.045 if hasattr(A_.SK,'__len__') else -.105,-.004),(.0085,.0045,.0060),None,14,10); o=mesh(ap(H,g[0])+off,g[1],em,name='aeye'); s.eyes.append(o)
            return np.array(M),[]
        town.setangel=mine
        try: Title.build(s,S)
        finally: town.setangel=old
        for o in bpy.context.scene.objects:      # the tree on the right stands further off: nothing crosses the moon or the wings
            l=o.matrix_world.translation
            if abs(l.x-5.6)<.02 and abs(l.y-3.2)<.02: o.matrix_world=M4((7.1,4.2,l.z),205)
        s.glow=[]
        for o in s.la:
            for ms in o.material_slots:
                if ms.material and ms.material.use_nodes:
                    for nd in ms.material.node_tree.nodes:
                        for nm in('Strength','Emission Strength'):
                            if nm in nd.inputs and nd.type in('EMISSION','BSDF_PRINCIPLED') and not nd.inputs[nm].is_linked: s.glow.append((nd.inputs[nm],nd.inputs[nm].default_value))
    def camera(s,t):
        f=lambda x: float(core.sst(-1.5,8.4,x)); u=(f(t)-f(0))/(1-f(0)); v=float(core.sst(3.6,8.6,t)); return Cam((.30+.62*u,-6.3+3.15*u+.55*v,1.10+.25*u+.30*v),(1.28+.38*u+.14*v,1.,1.30+.18*u+.44*v),40+7*v,s.S.W,s.S.H)
    def gloom(s,t): return 1-.42*float(core.sst(3.6,5.2,t))
    def turn(s,t): return float(core.sst(4.7,5.9,t)),float(core.sst(5.2,7.15,t))
    def step(s,t):
        q=tau(t); S=s.S; cam=s.camera(t); S.lens(cam,np.linalg.norm(V(1.5,.95,1.3)-cam.C),s.fst); S.wind.blow(q,(-1,.15),.42+.12*s.g(q)); mo=s.act['m'][1]; p=mo.pos('middle_01_r',t*24)+V(0,0,-.03); k=lampk(t)
        [setattr(o,'matrix_world',M4(p,20,1.,2*math.sin(s.w*5*q),1.5*math.sin(s.w*4*q))) for o in s.la]; s.lt=p+V(0,0,-.255); s.lp.location=s.lt+V(0,.03,0); s.lp.data.energy=24*k*(1+.05*math.sin(s.w*40*t)+.04*math.sin(s.w*61*t))
        for i,v in s.glow: i.default_value=v*max(k,.0005)
        for o in s.dr: o.location=(0,0,-9)
        a,b=s.turn(t); o,M,pv=s.hd; R=np.eye(4); R[:3,:3]=Rz(-62*b)@core.rot('X',-30*a)[:3,:3]; T0=np.eye(4); T0[:3,3]=pv; T1=np.eye(4); T1[:3,3]=-pv; X=mathutils.Matrix((M@T0@R@T1).tolist()); o.matrix_world=X
        for e in s.eyes: e.matrix_world=X
        s.em.inputs[1].default_value=2.2*float(core.sst(6.2,7.0,t))
    def post(s,t,c,a,d):
        q=tau(t); k=lampk(t); cam=s.S.cam; w=V(-.22,.05,.004)*q; sky=air.sky(cam,(.006,.010,.027),(.040,.050,.105),s.moon,V(1.,.085,.040),5.0,.20,.60,(.036,.047,.10),q,.9,.45,drift=.002,moonk=1.25)
        L=[air.light_moon(s.moon,V(.80,.09,.05)*.22,.94,.88,0),air.light_moon(unit(V(.165,1,.36)),V(.13,.185,.36),.78,.52,0),air.light_point(s.lt,V(1.,.46,.15)*(.075*k+1e-5),.02)]
        fog=[air.fog_row(.011,0,14,.35,9,8.),air.fog_row(.085,-.34,.70,.95,3.2,3.5),air.fog_row(.022,-.3,3.2,.88,7,8.)]; lit=lambda P: V(1.,.46,.15)[None]*.45*k/((P-s.lt)**2).sum(1,keepdims=True).clip(.06)
        fl=many(snowfall(cam,q,1500,(-7,-4.8,-.3),(7,9,5),(-.30,.05,-.34),.0044,(.7,.85,1.15),1,focus=6.,lit=lit),snowfall(cam,q,260,(-2.5,-3.2,.0),(4.5,1.2,3),(-.30,.05,-.34),.0040,(.55,.66,.90),7,focus=4.,lit=lit))
        s.expo=s.gloom(t); return s.join(t,c,a,d,sky,fog,L,s.amb,w,fl)
