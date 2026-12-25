"""New set pieces: hanging canopies, bear trap, thorn barrier, Bastien's portrait.  python env3.py -- all"""
import env,env2
from env2 import *
R3={}
def asset(f): R3[f.__name__]=f; return f
def leafmat(): return flat('leafm',(.035,.045,.050),.8)
def canopy(name,seed,w,h):
    """boughs growing in from above the frame, with ragged clumps of dead leaves"""
    rnd=random.Random(seed); m=MB(); lv=[];lf=[]
    def leaf(p,s):
        a=rnd.random()*6.28; b=rnd.uniform(-.9,.9); d=V(math.cos(a),b*.6,math.sin(a)-.5).normalized(); u=d.cross(V(0,1,.2)).normalized(); k=len(lv)
        lv.extend([p,p+d*s*.5+u*s*.24,p+d*s,p+d*s*.5-u*s*.24]); lf.append((k,k+1,k+2,k+3))
    def br(p,d,L,r,dep):
        pts=curve_walk(rnd,p,d,L,max(7,int(L*4)),.36,grav=-.035); m.tube(pts,lambda t:r*(1-t*.82)+.004,[5,6,8,12][min(3,dep)])
        if dep<=1:
            for i,q in enumerate(pts[2:]):
                for _ in range(rnd.randint(2,5)): leaf(q+V(rnd.gauss(0,.10),rnd.gauss(0,.1),rnd.gauss(-.04,.10)),rnd.uniform(.10,.24))
        if dep<=0: return
        for i in range(6):
            t=.18+.78*(i+rnd.random()*.7)/6; ix=min(len(pts)-2,int(t*(len(pts)-1))); dd=(pts[ix+1]-pts[ix]).normalized(); s=1 if i%2 else -1
            br(pts[ix],(dd*.8+V(dd.z*s,rnd.uniform(-.5,.5),-dd.x*s)*rnd.uniform(.5,1)+V(0,0,-.2)).normalized(),L*rnd.uniform(.36,.6),r*(1-t*.8)*rnd.uniform(.45,.66),dep-1)
    n=5
    for i in range(n):
        x=-w*.36+w*.72*i/(n-1)+rnd.uniform(-.4,.4); s=rnd.choice([-1,1]); br(V(x,0,.7),V(s*rnd.uniform(.5,1.1),0,-.55),h*rnd.uniform(.62,.95),.12,3)
    m.obj('b',M('bark')); mesh('lv',lv,lf,leafmat()); shot(name,(0,0,-h*.80+.02),w*1.5,h*1.6,80,elev=0,samples=14)
@asset
def fg_canopy_a(): canopy('fg_canopy_a',3,11,4.6)
@asset
def fg_canopy_b(): canopy('fg_canopy_b',19,9,4.0)
def trap(name,op):
    ir=flat('irt',(.13,.11,.10),.45,metal=.85); rs=flat('rust',(.17,.07,.035),.8); m=MB()
    m.tube([V(math.cos(a)*.12,math.sin(a)*.12,.03) for a in [2*math.pi*i/20 for i in range(21)]],lambda t:.022,7); box((0,0,.03),(1.15,.07,.03),ir,bevel=.005); blobm((0,0,.045),.085,rs).scale=(1,1,.3)
    for s in(-1,1):
        ang=math.radians(14 if op else 82); R_=.44
        P_=[]
        for i in range(15): t=math.pi*i/14; u=math.sin(t)*R_; y=math.cos(t)*R_*.72; P_.append(V(s*(u*math.cos(ang)+.02),y,.05+u*math.sin(ang)))
        m.tube(P_,lambda t:.024,8)
        for i in range(1,14):
            p=P_[i]; d=V(-s*math.sin(ang),0,math.cos(ang)) if op else V(-s*.95,0,.10); m.tube([p,p+d*.13],lambda t:.022*(1-t)+.001,6)
    for i in range(9): m.tube([V(.58+.07*i,.02*math.sin(i),.03),V(.64+.07*i,-.02*math.sin(i),.03)],lambda t:.014,5)
    m.obj('tr',ir); 
    if not op:
        b=flat('bl',(.16,.006,.008),.12,spec=.9)
        for i in range(8): blobm((random.uniform(-.1,.1),-.2,.2+.03*i),.018,b)
    shot(name,(.2,0,.24),1.9,.8,170,elev=12,samples=20)
@asset
def trap_open(): trap('trap_open',True)
@asset
def trap_shut(): trap('trap_shut',False)
@asset
def thorns():
    rnd=random.Random(12); m=MB()
    for k in range(15):
        x=rnd.uniform(-.55,.55); pts=curve_walk(rnd,V(x,rnd.uniform(-.2,.2),-.1),V(rnd.uniform(-.3,.3),0,1),rnd.uniform(2.6,5.2),30,.55,grav=.10); r=rnd.uniform(.035,.085); m.tube(pts,lambda t:r*(1-t*.8)+.004,8)
        for i in range(2,len(pts)-1):
            for _ in range(2): d=V(rnd.uniform(-1,1),rnd.uniform(-1,.3),rnd.uniform(-.3,.8)).normalized(); m.tube([pts[i],pts[i]+d*rnd.uniform(.10,.22)],lambda t:.017*(1-t)+.001,5)
    m.obj('th',flat('thm',(.085,.030,.036),.5,spec=.5)); shot('thorns',(0,0,2.3),2.6,5.0,120,elev=2,samples=18)
@asset
def ifloor():
    """boards that really recede: back edge meets the wall, front edge is a cut beam"""
    fl=pbr('dark_wood',.42,(.60,.46,.36),1.25,.75,1.0,name='flr'); w=dkw(); [q.inputs['Rotation'].__setattr__('default_value',(0,0,math.pi/2)) for q in fl.node_tree.nodes if q.type=='MAPPING']; rnd=random.Random(9); D0,D1=1.45,-1.45; n=9; bw=(D0-D1)/n
    for k in(-1,0,1):
        r2=random.Random(4)
        for i in range(n):
            x=0
            while x<P-.01:
                L=min(P-x,r2.uniform(1.6,3.4)); L=P-x if P-x-L<.8 else L; box((k*P-P/2+x+L/2,D0-bw*(i+.5),-.03+r2.uniform(-.007,.007)),(L-.008,bw-.012,.06),fl,(r2.uniform(-.5,.5),0,0),.006); x+=L
        box((k*P,D1-.05,-.15),(P,.12,.30),w,bevel=.012); box((k*P,D1+.1,-.40),(P,.1,.22),wd(),bevel=0)
        for i in range(8): box((k*P-P/2+1.6*(i+.5),D1-.10,-.16),(.16,.10,.22),wd(),bevel=.015)
    shot('ifloor',(0,0,-.10),P,1.15,150,elev=14,samples=18)
@asset
def post():
    """one length of scaffold timber; stacked to reach the ground"""
    w=wd(); box((0,0,1.7),(.17,.17,3.42),w,(0,.6,0),.018); box((.0,-.10,.55),(.23,.05,.10),M('iron'),bevel=.008); box((.02,-.10,2.75),(.23,.05,.10),M('iron'),bevel=.008); m=MB(); m.tube([V(-.10,-.11,1.2+.02*i) if i%2 else V(.10,-.11,1.21+.02*i) for i in range(9)],lambda t:.013,5); m.obj('rp',flat('rope',(.30,.26,.20),.95)); shot('post',(0,0,1.7),.6,3.42,150,elev=0,samples=16)
def bastien():
    """half-length portrait in the manner of portrait.py, built from primitives"""
    s=bpy.context.scene; n=s.world.node_tree.nodes['Background']; n.inputs[0].default_value=(.20,.26,.42,1); n.inputs[1].default_value=.16; rnd=random.Random(2)
    por=flat('porc',(.80,.83,.88),.20,spec=.7); por.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value=.6
    coat=pbr('denim_fabric',5,(.12,.26,.28),1.9,.5,name='pc'); hat=pbr('poly_wool_herringbone',6,(.14,.22,.24),1.7,.3,name='ph'); kn=pbr('knitted_fleece',4.5,(.50,.26,.09),1.7,.9,name='pk'); sk=flat('sk',(.46,.33,.28),.5); dk=flat('void',(.002,.002,.003),1,spec=0); hr=flat('hair',(.105,.060,.034),.35,spec=.6)
    def ring(name,prof,mat,fold=.0,seed=0,off=(0,0),N=140):
        ph=[random.Random(seed+i).random()*6 for i in range(4)]; R_=[]
        for i in range(len(prof)-1):
            for k in range(8): t=k/8; q=t*t*(3-2*t); R_.append([a+(b-a)*q for a,b in zip(prof[i],prof[i+1])])
        R_.append(prof[-1]); v=[];f=[]
        for i,(z,rx,ry) in enumerate(R_):
            u=i/(len(R_)-1)
            for k in range(N): a=2*math.pi*k/N; fo=1+fold*min(1,u*2.2)*(math.sin(a*9+ph[0]+u*2)*.5+math.sin(a*14+ph[1]-u*3)*.3+math.sin(a*5+ph[2])*.5); v.append((off[0]+math.cos(a)*rx*fo,off[1]+math.sin(a)*ry*fo,z))
        for i in range(len(R_)-1):
            for k in range(N): f.append((i*N+k,i*N+(k+1)%N,(i+1)*N+(k+1)%N,(i+1)*N+k))
        o=mesh(name,v,f,mat,True); o.modifiers.new('s','SOLIDIFY').thickness=.010; o.parent=E0; return o
    E0=bpy.data.objects.new('E0',None); bpy.context.collection.objects.link(E0)
    def bl(p,sc,mat,rot=(0,0,0)): o=blobm(p,1,mat); o.scale=sc; o.rotation_euler=[math.radians(a) for a in rot]; o.parent=E0; return o
    bl((0,.015,1.665),(.088,.100,.118),sk); ring('co',[(1.51,.09,.10),(1.465,.15,.12),(1.415,.225,.14),(1.32,.272,.165),(1.1,.29,.20),(.85,.30,.22)],coat,.035,6)
    for sx in(-1,1):   # turned-up collar
        o=box((sx*.085,-.080,1.475),(.13,.014,.13),coat,(-16,sx*18,sx*-38),.004); o.parent=E0
    for j in range(3): ring('sc%d'%j,[(1.578-j*.030,.066+.016*j,.076+.014*j),(1.558-j*.030,.102+.016*j,.114+.014*j),(1.526-j*.030,.104+.016*j,.116+.014*j),(1.508-j*.030,.076+.01*j,.086+.01*j)],kn,.07,j+4)
    for i,x in enumerate((.055,.085)): o=box((x,-.175-.006*i,1.36),(.062,.020,.27),kn,(4,2+3*i,-6),.008); o.parent=E0
    # mask: half ellipsoid with cut eyes, one crack
    v=[];f=[];NU,NV=90,90
    def eye(x,z):
        for sx in(-1,1):
            dx=(x-sx*.034)/.0195; dz=(z-1.685-sx*0)/.0105
            if dx*dx+dz*dz<1: return True
        return False
    idx={}
    for i in range(NV+1):
        for k in range(NU+1):
            x=-.078+.156*k/NU; z=1.560+.205*i/NV; q=1-(x/.079)**2-((z-1.665)/.107)**2
            if q<=0 or eye(x,z): continue
            nose=.024*math.exp(-(x/.011)**2-((z-1.655)/.026)**2)+.008*math.exp(-(x/.022)**2-((z-1.612)/.007)**2)+.006*math.exp(-((abs(x)-.040)/.016)**2-((z-1.645)/.018)**2); idx[i,k]=len(v); v.append((x,-.052-.066*q**.5-nose,z))
    for i in range(NV):
        for k in range(NU):
            c=[(i,k),(i,k+1),(i+1,k+1),(i+1,k)]
            if all(p in idx for p in c): f.append(tuple(idx[p] for p in c))
    o=mesh('mask',v,f,por,True); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.005; o.parent=E0
    for sx in(-1,1): bl((sx*.034,-.092,1.685),(.024,.014,.016),dk); bl((sx*.034+.004,-.1055,1.684),(.0026,.0015,.0026),flat('pin',(1,.8,.5),.3,(1,.62,.30),9))
    m=MB()
    for sx in(-1,1): m.tube([V(sx*.014,-.128,1.603),V(sx*.004,-.1305,1.601)],lambda t:.0018,5)
    cr=[V(-.046,-.099,1.742),V(-.040,-.107,1.725),V(-.047,-.106,1.712),V(-.036,-.112,1.700)]; m.tube(cr,lambda t:.0016,5); o=m.obj('ln',dk); o.parent=E0
    m=MB()
    for i in range(420):
        s_=rnd.choice([-1,1]); y0=rnd.uniform(-.055,.10); p=V(s_*rnd.uniform(.066,.092),y0,1.755); q=[p+V(s_*(.012*math.sin(t*2.2)+.018*t),.012*t+math.sin(t*6+i)*.004,-t*rnd.uniform(.12,.135)) for t in [k/9 for k in range(10)]]; m.tube(q,lambda t:.0022*(1-t*.7),5)
    o=m.obj('hr',hr); o.parent=E0
    ring('brim',[(1.762,.092,.106),(1.756,.150,.166),(1.760,.166,.182)],hat); ring('crown',[(1.755,.094,.108),(1.80,.092,.105),(1.90,.097,.110),(1.965,.104,.116),(1.968,.05,.06),(1.968,.001,.001)],hat); ring('band',[(1.768,.0975,.1115),(1.800,.0965,.1100)],flat('bnd',(.30,.13,.04),.5))
    # a lamplighter's brass match tin on the hat band
    o=box((.066,-.092,1.786),(.026,.008,.030),flat('br',(.55,.38,.14),.28,metal=.9),(0,6,36),.003); o.parent=E0
    E0.rotation_euler=(0,0,math.radians(-26)); T=(0,0,1.62)
    def area(loc,col,e,sz):
        l=bpy.data.lights.new('a','AREA'); l.color=col; l.energy=e; l.size=sz; o=bpy.data.objects.new('a',l); o.location=loc; o.rotation_euler=(V(*T)-V(*loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o)
    area((-1.3,1.1,2.3),(1,.10,.07),70,.4); area((1.2,.9,2.0),(1,.14,.09),22,.6); area((-.75,-1.5,2.05),(.62,.74,1),11,.7); area((.7,-1.0,.95),(1,.5,.2),7,.35); area((-.25,-1.7,1.5),(.45,.55,.85),3,1.6)
    s.render.resolution_x,s.render.resolution_y=900,1100; c=bpy.data.cameras.new('c'); c.lens=70; o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); s.camera=o; o.location=(0,-1.62,1.67); o.rotation_euler=(math.radians(89),0,0); s.cycles.samples=48; s.cycles.max_bounces=6; render(W+'out/po_bastien.png'); print('SHOT bastien')
R3['po_bastien']=bastien
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:]
    for n in(list(R3) if a==['all'] else a):
        try: reset(); env._lib.clear(); R3[n]()
        except Exception: import traceback; print('FAIL',n,traceback.format_exc()[-900:],flush=True)
