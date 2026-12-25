from rlib import *
from mathutils import noise
import json
def V(*a): return Vector(a)
class MB:
    """mesh builder"""
    def __init__(s): s.v=[];s.f=[]
    def tube(s,pts,rad,n=10,flare=None):
        b=len(s.v); P=pts; ref=V(0,1,0)
        for i,p in enumerate(P):
            d=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); u=d.cross(ref); u=u.normalized() if u.length>.05 else d.cross(V(1,0,0)).normalized(); w=d.cross(u); r=rad(i/(len(P)-1))
            for k in range(n):
                a=2*math.pi*k/n; rr=r*(1+.16*noise.noise(p*1.3+V(math.cos(a),math.sin(a),0)*1.4)+(.05*math.sin(a*5+p.z*1.5) if n>9 else 0)); s.v.append(p+u*math.cos(a)*rr+w*math.sin(a)*rr)
        for i in range(len(P)-1):
            for k in range(n): s.f.append((b+i*n+k,b+i*n+(k+1)%n,b+(i+1)*n+(k+1)%n,b+(i+1)*n+k))
        s.f.append(tuple(range(b+(len(P)-1)*n,b+len(P)*n)))
    def obj(s,name,mat): return mesh(name,s.v,s.f,mat,True)
def curve_walk(rnd,p,d,L,steps,wander,grav=0,twist=0):
    pts=[p.copy()]; q=p.copy(); d=d.normalized(); sd=rnd.random()*100
    for i in range(steps):
        t=i/steps; n=V(noise.noise(V(sd,t*3.1,0)),noise.noise(V(sd,t*3.1,9))*.7,noise.noise(V(sd,t*3.1,18))*.8); d=(d+n*wander+V(0,0,grav)).normalized(); q=q+d*L/steps; pts.append(q.copy())
    return pts
def tree(seed,H=9,R=.42,lean=0,mat=None,depth=4,spread=1.0,at=V(0,0,0),roots=9):
    rnd=random.Random(seed); m=MB()
    def branch(p,d,L,r,dep):
        st=max(6,int(L*3.2)) if dep>1 else 6; pts=curve_walk(rnd,p,d,L,st,.42 if dep<depth else .20,grav=.03 if dep>1 else -.02); m.tube(pts,lambda t:r*(1-t*.78)+.004,[0,4,5,7,9,16][min(5,dep+1)])
        if dep<=0: return
        k=[0,4,5,5,6,7][min(5,dep)]
        for i in range(k):
            t=.32+.66*(i+rnd.random()*.6)/k; idx=min(len(pts)-2,int(t*(len(pts)-1))); dd=(pts[idx+1]-pts[idx]).normalized(); a=rnd.uniform(-1,1); side=1 if (i%2==0) else -1
            nd=(dd*.55+V(side*rnd.uniform(.5,1.1)*spread,rnd.uniform(-.55,.55),rnd.uniform(-.05,.65))).normalized(); branch(pts[idx],nd,L*rnd.uniform(.42,.66),r*(1-t*.78)*rnd.uniform(.5,.7),dep-1)
    pts=curve_walk(rnd,at,V(lean,0,1),H*.62,22,.16); m.tube(pts,lambda t:R*(1+1.5*math.exp(-t*13))*(1-.45*t),18)
    # crown forks
    top=pts[-1]; dd=(pts[-1]-pts[-3]).normalized()
    for i,s in enumerate((-1,1,-.25)): branch(top-dd*.1,(dd+V(s*.75*spread,rnd.uniform(-.3,.3),.25)).normalized(),H*.42,R*.42,depth-1)
    for i in range(5):
        t=.42+.11*i; idx=int(t*(len(pts)-1)); s=-1 if i%2 else 1; branch(pts[idx],V(s*spread,rnd.uniform(-.4,.4),rnd.uniform(.15,.6)),H*rnd.uniform(.26,.40),R*.34,depth-1)
    for i in range(roots):
        a=2*math.pi*(i+rnd.random()*.5)/roots; p=at+V(math.cos(a)*R*.7,math.sin(a)*R*.7,R*1.3); rp=[p]; q=p.copy(); d=V(math.cos(a),math.sin(a),-.55)
        for k in range(10): d=(d+V(rnd.uniform(-.25,.25),rnd.uniform(-.25,.25),-.06 if q.z>.05 else .10)).normalized(); q=q+d*R*.62; rp.append(q.copy())
        m.tube(rp,lambda t:R*.42*(1-t)**.8+.01,9)
    # hollow eye knots
    return m.obj('tree%d'%seed,mat)
def M(k):
    return dict(bark=lambda:pbr('bark_willow_02',.55,(.62,.70,.85),.95,.55,1.6,moss=.10),bark2=lambda:pbr('jolcham_oak_bark_01',.6,(.58,.66,.86),1.0,.5,1.6,moss=.15),stone=lambda:pbr('medieval_blocks_02',.42,(.78,.84,1.0),.95,.45,1.4,moss=.12),stone2=lambda:pbr('castle_wall_slates',.45,(.72,.80,1.0),.95,.4,1.4,moss=.15),plaster=lambda:pbr('worn_mossy_plasterwall',.35,(.80,.84,1.0),.95,.45,1.0),wood=lambda:pbr('medieval_wood',.55,(.60,.58,.66),.8,.5,1.3),planks=lambda:pbr('weathered_planks',.6,(.62,.66,.78),.8,.4,1.3),slate=lambda:pbr('roof_slates_02',.42,(.60,.70,1.0),.95,.5,1.8,moss=-.05),slate2=lambda:pbr('roof_slates_03',.42,(.62,.72,1.0),.9,.5,1.8,moss=-.05),rock=lambda:pbr('mossy_rock',.4,(.72,.80,.95),.9,.6,1.4,moss=-.25),dirt=lambda:pbr('forrest_ground_01',.3125,(.62,.68,.80),1.0,.55,1.5,moss=-.38),cobble=lambda:pbr('cobblestone_floor_08',.3125,(.68,.75,.95),.95,.4,1.8,moss=-.45),brick=lambda:pbr('mossy_brick',.3125,(.70,.76,.95),.85,.45,1.5,moss=.0),snow=lambda:pbr('snow_field_aerial',.3125,(.80,.88,1.0),.85,.5,1.2),iron=lambda:flat('iron',(.05,.055,.07),.45,metal=.8),brass=lambda:flat('brass',(.55,.38,.14),.3,metal=.9),bronze=lambda:flat('bronze',(.22,.24,.20),.38,metal=.85),glow=lambda:flat('E_win',(.9,.5,.2),.5,(1.0,.50,.16),2.4),glowc=lambda:flat('E_cold',(.6,.8,1),.5,(.55,.78,1.0),3.0),dark=lambda:flat('dark',(.01,.01,.018),.9))[k]()
def tint_import(v=.75,s=.55,t=(.72,.82,1.0)):
    """cool + darken imported polyhaven materials"""
    for m in bpy.data.materials:
        if not m.use_nodes or m.get('tinted'): continue
        b=[x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED']
        if not b or not b[0].inputs['Base Color'].is_linked or m.name.startswith(('kb','E_')): continue
        src=b[0].inputs['Base Color'].links[0].from_node
        if src.type not in('TEX_IMAGE',): continue
        n=m.node_tree.nodes; l=m.node_tree.links; so=b[0].inputs['Base Color'].links[0].from_socket
        h=n.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=s; h.inputs['Value'].default_value=v; x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; x.inputs[7].default_value=(*t,1)
        l.new(so,h.inputs['Color']); l.new(h.outputs[0],x.inputs[6]); l.new(x.outputs[2],b[0].inputs['Base Color']); m['tinted']=1
def lights():
    sun((48,0,-42),(.93,.96,1.0),2.6,.12); sun((62,0,140),(.78,.88,1.0),1.8,.2)
    n=bpy.context.scene.world.node_tree.nodes['Background']; n.inputs[0].default_value=(.60,.68,.86,1); n.inputs[1].default_value=.75
META={}
def shot(name,c,w,h,ppm,elev=9,yaw=0,samples=18,kuwa=True):
    """c = world centre (x,y,z) of view. writes _c,_n and optional _e. origin meta = pixel of world (0,0,0)"""
    tint_import(); lights(); s=bpy.context.scene; co=cam(c,w,h,ppm,elev,yaw); bpy.context.view_layer.update()
    from bpy_extras.object_utils import world_to_camera_view as wc
    o=wc(s,co,V(0,0,0)); META[name]=dict(w=int(w*ppm),h=int(h*ppm),ox=round(o.x*w*ppm,1),oy=round((1-o.y)*h*ppm,1),ppm=ppm)
    em=[m for m in bpy.data.materials if m.name.startswith('E_')]; st={}
    for m in em: b=m.node_tree.nodes['Principled BSDF']; st[m.name]=b.inputs['Emission Strength'].default_value; b.inputs['Emission Strength'].default_value=0
    s.cycles.samples=samples; p=W+'env/'+name; render(p+'_c.png')
    if em:
        for m in em: m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=st[m.name]
        L=[o for o in bpy.data.objects if o.type=='LIGHT']
        for l in L: l.hide_render=True
        w_=s.world.node_tree.nodes['Background']; e0=w_.inputs[1].default_value; w_.inputs[1].default_value=0; s.cycles.samples=16; render(p+'_e.png'); w_.inputs[1].default_value=e0
    patch_normals(); s.cycles.use_denoising=False; s.cycles.samples=5; s.view_settings.view_transform='Raw'; s.cycles.max_bounces=0; render(p+'_n.png')
    json.dump(META[name],open(p+'.json','w')); print('SHOT',name,META[name],flush=True)
REG={}
def asset(f): REG[f.__name__]=f; return f
# ---------------- trees
def _tree(name,seed,H,R,lean,spread,w,h,mat='bark',depth=4,ppm=112):
    tree(seed,H,R,lean,M(mat),depth,spread); shot(name,(lean*H*.25,0,h/2-.5),w,h,ppm,elev=4)
@asset
def tree_a(): _tree('tree_a',11,10.5,.50,.10,1.0,11,12.5)
@asset
def tree_b(): _tree('tree_b',23,12,.62,-.12,1.15,13,14)
@asset
def tree_c(): _tree('tree_c',37,8,.36,.28,1.2,10,10,'bark2')
@asset
def tree_d(): _tree('tree_d',52,13,.44,0,.72,9.5,15,'bark2')
@asset
def tree_e(): _tree('tree_e',77,9,.85,-.05,1.35,14,11.5,'bark',4)
# ---------------- ground strips (periodic P)
P=12.8
def strip(name,mat,seed,front=-1.15,back=2.3,amp=.10,H=4.4,scatter=None,facem=None,top=.95):
    rnd=random.Random(seed); nx=int(P*12); xs=[-P+3*P*i/(nx*3) for i in range(nx*3+1)]
    prof=[]   # (y,z,isface)
    for i in range(14): prof.append((back+(front+.18-back)*i/13,0,0))
    for i in range(5): a=i/4*math.pi/2; prof.append((front+.18-math.sin(a)*.18,-(1-math.cos(a))*.18,.4))
    for i in range(16): prof.append((front+.0-.02*i,-.18-(i+1)*.24,1))
    def nz(x,b,k): a=2*math.pi*x/P; return noise.noise(V(math.cos(a)*2.0*k,math.sin(a)*2.0*k,b))
    v=[];f=[];n=len(prof)
    for x in xs:
        for j,(y,z,fc) in enumerate(prof):
            u=nz(x,y*.9+seed,1)*amp+nz(x,y*2+seed+9,3)*amp*.4; w=nz(x,z*1.1+seed+20,2.2)*.34+nz(x,z*2.6+seed+31,5)*.12
            zz=z+(u*(1-fc)*min(1,abs(y+.1)/.5+.25)); yy=y-(w*fc if fc>0 else 0); v.append((x,yy,zz))
    for i in range(len(xs)-1):
        for j in range(n-1): a=i*n+j; f.append((a,a+1,a+n+1,a+n))
    o=mesh(name,v,f,mat,True)
    if facem:
        o.data.materials.append(facem)
        for p_ in o.data.polygons:
            if p_.center.z<-.22: p_.material_index=1
    if scatter: scatter(rnd)
    ob=[x for x in bpy.data.objects if x.get('sc')]
    for x in ob:
        for dx in(-P,P):
            c=x.copy(); c.location.x+=dx; c['sc']=0; bpy.context.collection.objects.link(c)
    shot(name,(0,0,(top-(H-top))/2),P,H,160,elev=10,samples=22)
def put(src,loc,s,rot=0,tilt=0,sq=1):
    c=src.copy(); c.location=loc; c.rotation_mode='XYZ'; c.rotation_euler=(math.radians(tilt),0,math.radians(rot)); c.scale=(s,s,s*sq); c['sc']=1; bpy.context.collection.objects.link(c); return c
_lib={}
def lib(a):
    """meshes of asset with transforms applied, hidden away"""
    e=gltf(a); bpy.context.view_layer.update(); out=[]
    for nme in e['meshes']:
        o=bpy.data.objects[nme]; me=o.data.copy(); me.transform(o.matrix_world.to_3x3().to_4x4()); zs=[v.co.z for v in me.vertices]; xs=[v.co.x for v in me.vertices]; ys=[v.co.y for v in me.vertices]; me.transform(Matrix.Translation((-(min(xs)+max(xs))/2,-(min(ys)+max(ys))/2,-min(zs)))); n=bpy.data.objects.new(nme+'_L',me); out.append(n)
    for o in [e]+list(e.children_recursive): bpy.data.objects.remove(o)
    return out
def roots_lib(n=4):
    out=[]
    for k in range(n):
        rnd=random.Random(50+k); m=MB()
        for i in range(5): m.tube(curve_walk(rnd,V(rnd.uniform(-.35,.35),0,0),V(rnd.uniform(-.9,.9),0,-1),rnd.uniform(.7,1.7),14,.55),lambda t,r=rnd.uniform(.025,.075):r*(1-t*.92)+.003,8)
        o=m.obj('rl',M('bark')); me=o.data; bpy.data.objects.remove(o); out.append(bpy.data.objects.new('rl%d'%k,me))
    return out
def sc_forest(rnd):
    r1=lib('rock_moss_set_02'); fe=lib('fern_02'); g=lib('grass_medium_02'); g1=lib('grass_medium_01'); pr=roots_lib(); br=lib('dry_branches_medium_01')
    for i in range(16): put(rnd.choice(r1),(rnd.uniform(-6.4,6.4),rnd.choice([rnd.uniform(1.0,2.2),rnd.uniform(-1.3,-1.0)]),-.12),rnd.uniform(.16,.5),rnd.random()*360)
    for i in range(26): put(rnd.choice(r1),(rnd.uniform(-6.4,6.4),-1.25-rnd.random()*.2,rnd.uniform(-3.0,-.5)),rnd.uniform(.25,.75),rnd.random()*360,rnd.uniform(-40,40))
    for i in range(17): put(rnd.choice(pr),(rnd.uniform(-6.4,6.4),-1.2,rnd.uniform(-1.0,.02)),rnd.uniform(.8,1.5),0,12)
    for i in range(420): put(rnd.choice(g+g1),(rnd.uniform(-6.4,6.4),rnd.uniform(-1.1,2.2),-.02),rnd.uniform(.7,1.35),rnd.random()*360)
    for i in range(20): put(rnd.choice(fe),(rnd.uniform(-6.4,6.4),rnd.choice([rnd.uniform(.9,2.1),-1.05]),-.03),rnd.uniform(.6,1.1),rnd.random()*360)
    for i in range(8): put(rnd.choice(br),(rnd.uniform(-6.4,6.4),rnd.uniform(-.8,1.5),.0),rnd.uniform(.6,1),rnd.random()*360)
@asset
def g_forest(): strip('g_forest',M('dirt'),3,scatter=sc_forest)
@asset
def g_village():
    def sc(rnd):
        g=lib('grass_medium_02'); r=lib('rock_moss_set_02')
        for i in range(60): put(rnd.choice(g),(rnd.uniform(-6.4,6.4),rnd.choice([rnd.uniform(1.5,2.2),rnd.uniform(-1.1,-.9)]),-.02),rnd.uniform(.5,1.0),rnd.random()*360)
        for i in range(18): put(rnd.choice(r),(rnd.uniform(-6.4,6.4),-1.3,rnd.uniform(-3,-.6)),rnd.uniform(.25,.6),rnd.random()*360,rnd.uniform(-40,40))
    strip('g_village',M('cobble'),5,amp=.05,scatter=sc,facem=pbr('stone_wall_04',.3125,(.68,.75,.95),.85,.45,1.5,moss=.15))
@asset
def g_crypt():
    def sc(rnd):
        r=lib('rock_moss_set_02'); pr=roots_lib()
        for i in range(14): put(rnd.choice(r),(rnd.uniform(-6.4,6.4),rnd.uniform(1.2,2.2),-.1),rnd.uniform(.12,.4),rnd.random()*360)
        for i in range(17): put(rnd.choice(pr),(rnd.uniform(-6.4,6.4),-1.22,rnd.uniform(-.9,0)),rnd.uniform(.8,1.4),0,10)
    strip('g_crypt',pbr('monastery_stone_floor',.3125,(.66,.72,.95),.8,.4,1.5,moss=-.5),8,amp=.04,scatter=sc,facem=M('brick'))
@asset
def g_lake():
    def sc(rnd):
        r=lib('rock_moss_set_02'); ic=flat('ice',(.42,.58,.80),.12,spec=.9)
        for i in range(14): put(rnd.choice(r),(rnd.uniform(-6.4,6.4),rnd.choice([1.9,-1.3]),rnd.choice([-.2,-1.2])),rnd.uniform(.2,.6),rnd.random()*360)
        for i in range(46):
            x=rnd.uniform(-6.4,6.4); L=rnd.uniform(.3,1.5); o=mesh('ic',[(-.07,0,0),(.07,0,0),(0,.08,0),(0,.02,-L)],[(0,1,2),(0,3,1),(1,3,2),(2,3,0)],ic); o.location=(x,-1.18-rnd.random()*.1,-.12); s_=rnd.uniform(.6,1.6); o.scale=(s_,s_,1); o['sc']=1
    strip('g_lake',M('snow'),12,amp=.13,scatter=sc,facem=pbr('rock_boulder_cracked',.3125,(.60,.72,1.0),.9,.35,1.5,moss=-.4))
# ------------ platforms
def slab(name,L,mat,seed,th=.55,dep=1.1,extra=None,w=None,h=1.8):
    rnd=random.Random(seed); n=int(L*14); v=[];f=[]; m=22
    for i in range(n+1):
        t=i/n; x=(t-.5)*L; e=min(1,min(t,1-t)*L/.35)**.5
        for k in range(m):
            a=2*math.pi*k/m; y=math.cos(a)*dep/2*(.75+.25*e); z=math.sin(a); z=(z*.10 if z>0 else z*th*(.55+.45*e)*(1+.5*noise.noise(V(x*1.1,seed,0)))); q=V(x,y,z-.10); q+=V(0,1,1)*.0; nn=noise.noise(q*2.2+V(seed,0,0))*.10+noise.noise(q*5+V(seed,0,0))*.04; v.append(q+V(nn*.6,nn,nn if z<=0 else nn*.35))
    for i in range(n):
        for k in range(m): f.append((i*m+k,(i+1)*m+k,(i+1)*m+(k+1)%m,i*m+(k+1)%m))
    f.append(tuple(range(m))); f.append(tuple(range(n*m,(n+1)*m))[::-1]); mesh(name,v,f,mat,True)
    if extra: extra(rnd,L,dep)
    shot(name,(0,0,-.25),(w or L+.8),h,150,elev=10)
def ex_moss(rnd,L,dep):
    g=lib('grass_medium_02'); r=lib('rock_moss_set_02'); pr=roots_lib()
    for i in range(int(L*9)): put(rnd.choice(g),(rnd.uniform(-L/2,L/2)*.94,rnd.uniform(-dep/2,dep/2)*.9,-.03),rnd.uniform(.4,.85),rnd.random()*360)
    for i in range(int(L*2)): put(rnd.choice(r),(rnd.uniform(-L/2,L/2)*.8,-dep*.3,-.55-rnd.random()*.2),rnd.uniform(.15,.35),rnd.random()*360,180)
    for i in range(int(L)): put(rnd.choice(pr),(rnd.uniform(-L/2,L/2)*.7,-dep*.30,-.25),rnd.uniform(.4,.7),0,5)
@asset
def p_stone(): slab('p_stone',3.0,M('rock'),4,extra=ex_moss)
@asset
def p_stone_s(): slab('p_stone_s',1.8,M('rock'),9,th=.45,extra=ex_moss)
@asset
def p_brick(): 
    rnd=random.Random(2); 
    for i in range(9): box(((i-4)*.335,0,-.13+rnd.uniform(-.01,.01)),(.325,1.0,.26),M('stone2'),(0,rnd.uniform(-1.5,1.5),0),.03)
    for i in range(6): box(((i-2.5)*.36+rnd.uniform(-.05,.05),.02,-.37-rnd.random()*.04),(.34,.9,.24),M('stone2'),(0,rnd.uniform(-3,3),0),.03)
    for i in range(3): box(((i-1)*.4,.05,-.60),(.36,.8,.22),M('stone2'),(0,rnd.uniform(-5,5),0),.03)
    shot('p_brick',(0,0,-.25),3.4,1.8,150,elev=10)
@asset
def p_wood():
    rnd=random.Random(7)
    for i in range(13): box(((i-6)*.235,0,-.04+rnd.uniform(-.008,.008)),(.215,1.0+rnd.uniform(-.08,.1),.06),M('planks'),(rnd.uniform(-1,1),rnd.uniform(-1.5,1.5),rnd.uniform(-1.5,1.5)),.008)
    for y in(-.35,.35): box((0,y,-.13),(3.0,.10,.12),M('wood'))
    for x in(-1.35,1.35):
        for y in(-.4,.4): box((x,y,-.45),(.09,.09,.9),M('wood'),(0,rnd.uniform(-4,4),0))
    shot('p_wood',(0,0,-.3),3.6,1.8,150,elev=10)
@asset
def p_branch():
    m=MB(); rnd=random.Random(3); pts=[V(-1.9+3.8*i/18,.0,-.16+.10*math.sin(i*.35)) for i in range(19)]; m.tube(pts,lambda t:.19*(1-.35*abs(t-.3)),14)
    for i in range(9): t=rnd.random(); p=pts[int(t*18)]; m.tube(curve_walk(rnd,p,V(rnd.uniform(-1,1),-.3,rnd.uniform(-1,.1)),rnd.uniform(.4,.9),8,.4),lambda t:.04*(1-t)+.004,6)
    m.obj('br',M('bark')); g=lib('grass_medium_02')
    for i in range(16): put(rnd.choice(g),(rnd.uniform(-1.6,1.6),rnd.uniform(-.1,.1),-.02),rnd.uniform(.3,.6),rnd.random()*360)
    shot('p_branch',(0,0,-.3),4.4,1.8,150,elev=10)
# ------------- buildings
def window(x,y,z,w,h,mat,arch=False,yaw=0,lit=True,mull=True):
    g=M('glow') if lit else M('dark'); box((x,y+.02,z),(w,.05,h),g,bevel=0); fr=M('wood')
    for sx in(-1,1): box((x+sx*(w/2+.05),y-.03,z),(.10,.14,h+.2),fr)
    for sz in(-1,1): box((x,y-.04,z+sz*(h/2+.05)),(w+.28,.17,.10),fr)
    if mull: box((x,y-.02,z),(.045,.07,h),fr); box((x,y-.02,z+h*.08),(w,.07,.045),fr)
def gable_roof(w,d,z,h,over,mat,sag=.12,th=.14,ridge=None):
    n=14; v=[];f=[]
    for side in(-1,1):
        b=len(v)
        for i in range(n+1):
            for j in range(9):
                t=j/8; y=(-d/2-over)+(d+2*over)*i/n; x=side*(w/2+over)*(1-t); s=-math.sin(t*math.pi)*sag-math.sin(i/n*math.pi)*sag*.8*t; fl=.10*(1-t)**3; zz=z-over*h/(w/2)+(h+over*h/(w/2))*t+s+fl; v.append((x,y,zz))
        for i in range(n):
            for j in range(8): a=b+i*9+j; q=(a,a+1,a+10,a+9); f.append(q if side<0 else q[::-1])
    o=mesh('roof',v,f,mat); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=th; m.offset=1
    return o
def house(name,w,d,h1,h2,rh,seed,wx,yaw,vw,vh,chim=1,slate='slate',dormer=False):
    """gable faces camera"""
    rnd=random.Random(seed); y0=-d/2; pl=M('plaster'); st=M('stone'); wd=M('wood')
    box((0,0,.4),(w+.12,d+.12,.9),st,bevel=.04); box((0,0,.8+h1/2),(w,d,h1),pl); W2=w+.5; z1=.8+h1; box((0,0,z1+h2/2),(W2,d+.4,h2),pl); zt=z1+h2
    # gable wall
    mesh('gab',[(-W2/2,y0-.2,zt),(W2/2,y0-.2,zt),(0,y0-.2,zt+rh),(-W2/2,d/2+.2,zt),(W2/2,d/2+.2,zt),(0,d/2+.2,zt+rh)],[(0,1,2),(4,3,5)],pl); gable_roof(W2,d+.4,zt,rh,.42,M(slate))
    yb=y0-.24
    for z in(z1+.05,zt-.02): box((0,yb,z),(W2+.1,.14,.18),wd)
    for i in range(5): x=-W2/2+.1+(W2-.2)*i/4; box((x,yb,z1+h2/2),(.14,.12,h2),wd)
    for sx in(-1,1): box((sx*W2*.375,yb,z1+h2/2),(.12,.10,h2*1.12),wd,(0,sx*24,0))
    for i in range(7): box((-W2/2+W2*(i+.5)/7,y0-.12,z1-.08),(.13,.35,.13),wd)
    for sx in(-1,1): 
        L=math.hypot(W2/2,rh); box((sx*W2/4,yb-.25,zt+rh/2-.05),(.14,.10,L*1.06),wd,(0,-sx*math.degrees(math.atan2(W2/2,rh)),0))
    box((0,yb,zt+rh*.42),(W2*.56,.10,.13),wd); box((0,yb,zt+rh*.5),(.13,.10,rh*.9),wd) if rh>2.6 else None
    # door & windows
    dx=wx; box((dx,y0-.02,1.35),(1.0,.12,2.1),M('planks')); 
    for sx in(-1,1): box((dx+sx*.58,y0-.05,1.4),(.15,.2,2.3),wd)
    box((dx,y0-.08,2.52),(1.45,.28,.17),wd); box((dx,y0-.35,.22),(1.5,.8,.24),st); rigidk=blobm((dx+.36,y0-.11,1.3),.045,M('brass'))
    window(-dx*1.05,y0-.02,1.95,.85,1.05,None,lit=True)
    for sx in(-1,1): window(sx*W2*.20,yb+.02,z1+h2*.53,.62,1.0,None,lit=(sx*seed)%2==0 or sx>0)
    window(0,yb+.03,zt+rh*.26,.55,.75,None,lit=seed%2==0)
    if chim: box((chim*W2*.28,.4,zt+rh*.78),(.75,.75,rh*.75),st,(0,chim*2,0),.05); box((chim*W2*.28,.4,zt+rh*1.165),(.92,.92,.16),st)
    # lantern by door
    e=bpy.data.objects.new('e',None)
    shot(name,(0,0,vh/2-.55),vw,vh,120,elev=7,yaw=yaw,samples=22)
def blobm(c,r,mat):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=14,v_segments=8,radius=r); me=bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); me.materials.append(mat); o=bpy.data.objects.new('b',me); o.location=c; bpy.context.collection.objects.link(o); return o
@asset
def house_a(): house('house_a',4.4,5,2.5,2.4,4.2,2,-1.1,-14,8.2,11.5,1)
@asset
def house_b(): house('house_b',5.6,5,2.5,2.2,3.4,5,1.4,12,9.2,10.4,-1,'slate2')
@asset
def house_c(): house('house_c',3.8,4.4,2.6,3.0,5.0,7,.75,-10,7.6,13,1,'slate2')
def arch_pts(w,h,n=14):
    """pointed arch outline from left base up to right base"""
    r=w*1.0; pts=[(-w/2,0),(-w/2,h)]
    for i in range(1,n): a=i/n*math.acos(.5); pts.append((-w/2+r-math.cos(a)*r,h+math.sin(a)*r))
    pts.append((0,h+r*math.sin(math.acos(.5)))); L=pts+[(-x,z) for x,z in pts[::-1][1:]]; return L
def arch_fill(w,h,y,z0,mat,x=0):
    A=arch_pts(w,h); return mesh('af',[(x+a,y,z0+b) for a,b in A],[tuple(range(len(A)))],mat)
def arch_frame(w,h,y,z0,mat,t=.16,dep=.3,x=0):
    A=arch_pts(w,h); m=MB(); m.tube([V(x+a,y,z0+b) for a,b in A],lambda u:t,8); return m.obj('afr',mat)
@asset
def chapel():
    st=M('stone'); w,d=7,8; y0=-d/2
    box((0,0,3.2),(w,d,6.4),st,bevel=.05); mesh('g',[(-w/2,y0,6.4),(w/2,y0,6.4),(0,y0,11)],[(0,1,2)],st); gable_roof(w,d-.5,6.4,4.6,.25,M('slate'),sag=.3)
    for sx in(-1,1):
        for zz,s in((1.6,1.0),(4.2,.75)): box((sx*(w/2+.1),y0-.15,zz),(1.0*s,1.3*s,3.4),st,bevel=.06)
        box((sx*(w/2+.1),y0-.1,6.2),(.55,.7,.9),st); mesh('pin',[(sx*(w/2+.1)-.3,y0-.4,6.6),(sx*(w/2+.1)+.3,y0-.4,6.6),(sx*(w/2+.1)+.3,y0+.2,6.6),(sx*(w/2+.1)-.3,y0+.2,6.6),(sx*(w/2+.1),y0-.1,8.6)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],st)
    # portal
    for i in range(4): arch_frame(2.0+i*.42,2.1+i*.10,y0-.10-i*.10,0,st,.13)
    arch_fill(1.95,2.1,y0-.03,0,M('dark')); 
    # rose window
    for r,t in((1.25,.12),(1.05,.05),(.35,.05)):
        m=MB(); m.tube([V(math.cos(a)*r,y0-.06,7.0+math.sin(a)*r) for a in [2*math.pi*i/40 for i in range(41)]],lambda u:t,8); m.obj('ro',st)
    for i in range(8): a=2*math.pi*i/8; m=MB(); m.tube([V(math.cos(a)*.35,y0-.05,7+math.sin(a)*.35),V(math.cos(a)*1.05,y0-.05,7+math.sin(a)*1.05)],lambda u:.045,6); m.obj('sp',st)
    gl=M('glowc'); mesh('rg',[(math.cos(2*math.pi*i/40)*1.2,y0-.01,7+math.sin(2*math.pi*i/40)*1.2) for i in range(40)],[tuple(range(40))],gl)
    for sx in(-1,1): arch_frame(.6,1.5,y0-.05,3.3,st,.09,x=sx*2.3); arch_fill(.6,1.5,y0-.02,3.3,gl,sx*2.3)
    # tower
    tx=-w/2-1.6; box((tx,.0,6.2),(2.9,2.9,12.4),st,bevel=.06); 
    for z in(4.2,8.2,12.4): box((tx,0,z),(3.2,3.2,.28),st,bevel=.05)
    arch_fill(1.3,1.6,-1.47,9.0,M('dark'),tx); arch_frame(1.3,1.6,-1.5,9.0,st,.13,x=tx); arch_frame(.5,1.3,-1.5,5.2,st,.08,x=tx); arch_fill(.5,1.3,-1.47,5.2,gl,tx)
    b=lathe2([(0,.62),(.12,.6),(.2,.5),(.24,.25),(.34,.05),(.42,0)],M('bronze')); b.location=(tx,-1.1,9.6); b.scale=(1.3,1.0,1.5)
    v=[(tx-1.7,-1.7,12.5),(tx+1.7,-1.7,12.5),(tx+1.7,1.7,12.5),(tx-1.7,1.7,12.5),(tx+.25,.1,18.2)]; mesh('sp',v,[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],M('slate')); m=MB(); m.tube([V(tx+.25,.1,18),V(tx+.3,.1,19.3)],lambda u:.05,6); m.tube([V(tx-.05,.1,18.9),V(tx+.6,.1,18.95)],lambda u:.045,6); m.obj('cr',M('iron'))
    rnd=random.Random(1); r=lib('rock_moss_set_02')
    for i in range(16): put(rnd.choice(r),(rnd.uniform(-7,5),y0-.7-rnd.random(),-.1),rnd.uniform(.2,.6),rnd.random()*360)
    shot('chapel',(-1.6,0,9.1),14,20,80,elev=6,yaw=-9,samples=22)
def lathe2(prof,mat,n=32,c=(0,0,0)):
    v=[(math.cos(2*math.pi*k/n)*r+c[0],math.sin(2*math.pi*k/n)*r+c[1],z+c[2]) for r,z in prof for k in range(n)]; f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(prof)-1) for k in range(n)]; o=mesh('la',v,f,mat,True); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.03; return o
@asset
def mill():
    st=M('stone2'); w,d=6.4,6; y0=-d/2; box((0,0,2.6),(w,d,5.2),st,bevel=.05); box((0,0,6.6),(w+.5,d+.4,2.8),M('planks'),bevel=.02); mesh('g',[(-w/2-.25,y0-.2,8),(w/2+.25,y0-.2,8),(0,y0-.2,12.2)],[(0,1,2)],M('planks')); gable_roof(w+.5,d+.4,8,4.2,.45,M('slate2'),sag=.35)
    wd=M('wood')
    for x in(-3.3,-1.1,1.1,3.3): box((x,y0-.26,6.6),(.2,.16,2.9),wd)
    for z in(5.25,7.98): box((0,y0-.28,z),(w+.8,.2,.24),wd)
    for sx in(-1,1): box((sx*2.2,y0-.27,6.6),(.16,.14,3.2),wd,(0,sx*37,0))
    window(-1.9,y0-.02,2.9,.8,1.2,None,lit=False); window(0,y0-.22,9.3,.7,.9,None,lit=False)
    window(1.9,y0-.24,6.7,.7,1.0,None,lit=False)
    box((3.4,y0-1.2,3.0),(.35,2.4,.35),wd)
    rnd=random.Random(1); r=lib('rock_moss_set_02')
    for i in range(14): put(rnd.choice(r),(rnd.uniform(-4,4),y0-.7-rnd.random(),-.1),rnd.uniform(.2,.6),rnd.random()*360)
    shot('mill',(0,0,6.0),9.4,13.4,110,elev=6,yaw=10,samples=22)
@asset
def wheel():
    wd=M('wood'); pl=M('planks'); R=2.5
    for y in(-.45,.45):
        for r,t in((R,.09),(R*.72,.07)): m=MB(); m.tube([V(math.cos(a)*r,y,math.sin(a)*r) for a in [2*math.pi*i/48 for i in range(49)]],lambda u:t,8); m.obj('r',wd)
        for i in range(8): a=2*math.pi*i/8+.1; box((math.cos(a)*R/2,y,math.sin(a)*R/2),(R,.12,.14),wd,(0,-math.degrees(a),0))
    for i in range(16):
        if i in(3,9): continue
        a=2*math.pi*i/16; box((math.cos(a)*R*.88,0,math.sin(a)*R*.88),(R*.34,.95,.05),pl,(0,-math.degrees(a)+18,0))
    m=MB(); m.tube([V(0,-.7,0),V(0,.7,0)],lambda u:.2,14); m.obj('ax',M('iron')); shot('wheel',(0,0,0),5.8,5.8,110,elev=0,yaw=0)
@asset
def lamppost():
    e=gltf('street_lamp_01'); g=blobm((0,0,3.55),.09,flat('E_lamp',(1,.6,.25),.5,(1,.58,.22),14)); shot('lamppost',(0,0,2.0),1.6,4.4,150,elev=5,yaw=20)
@asset
def well():
    st=M('stone2'); wd=M('wood')
    for r in range(4):
        for i in range(14): a=2*math.pi*(i+.5*(r%2))/14; box((math.cos(a)*.95,math.sin(a)*.95,.12+r*.24),(.24,.40,.22),st,(0,0,math.degrees(a)),.03)
    lathe2([(.78,.98),(.77,.2)],M('dark'))
    for sx in(-1,1): box((sx*1.0,0,1.5),(.14,.14,2.4),wd)
    m=MB(); m.tube([V(-1.1,0,2.1),V(1.1,0,2.1)],lambda u:.08,10); m.obj('b',wd); gable_roof(1.6,2.6,2.6,.8,.15,M('slate'),sag=.03,th=.07); bk=lib('wooden_bucket_01'); put(bk[0],(0,0,1.35),1.0); m=MB(); m.tube([V(0,0,2.1),V(0,0,1.7)],lambda u:.018,6); m.obj('r',wd); shot('well',(0,0,1.7),3.4,4.2,130,elev=12)
@asset
def gate():
    st=M('stone')
    for sx in(-1,1):
        for k in range(8): box((sx*2.0,0,.25+k*.48),(.95,.95,.46),st,(0,0,random.Random(k+sx).uniform(-1.5,1.5)),.03)
        box((sx*2.0,0,4.1),(1.2,1.2,.24),st,bevel=.04); m=MB(); m.tube([V(sx*2.0+math.cos(a)*.38,0,4.75+math.sin(a)*.38) for a in [math.radians(-230+i*280/20) for i in range(21)]],lambda u:.11*math.sin(max(.04,min(.96,u))*math.pi)+.01,9); m.obj('mo',flat('E_moon',(.75,.82,.95),.4,(.5,.7,1),1.2))
    shot('gate',(0,0,2.5),5.6,5.8,120,elev=6)
@asset
def gate_door():
    e=gltf('large_iron_gate',1.12); shot('gate_door',(0,0,1.7),3.6,3.8,120,elev=4)
@asset
def bigdoor():
    st=M('stone2'); e=gltf('large_castle_door',1.15); 
    for sx in(-1,1): box((sx*1.55,.1,1.9),(.8,.9,3.8),st,bevel=.05)
    for i in range(7): a=math.radians(180-i*30); box((math.cos(a)*1.45,.1,3.55+math.sin(a)*.62),(.62,.9,.5),st,(0,90-math.degrees(a),0),.04)
    shot('bigdoor',(0,0,2.2),4.4,5.0,130,elev=6)
@asset
def statue():
    e=gltf('gothic_statue',1.25); box((0,0,-.45),(1.9,1.9,.9),M('stone'),bevel=.05); shot('statue',(0,0,.9),3.0,3.4,140,elev=7,yaw=25)
def grave(name,kind,seed):
    st=pbr('rock_boulder_cracked',.7,(.62,.70,.88),.9,.35,1.4,moss=.05); rnd=random.Random(seed)
    if kind==0: 
        A=arch_pts(.8,.75); v=[(a,-.09,b) for a,b in A]+[(a,.09,b) for a,b in A]; n=len(A); o=mesh('g',v,[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,(i+1)%n,(i+1)%n+n,i+n)[::-1] for i in range(n)],st); m=o.modifiers.new('b','BEVEL'); m.width=.025; m.segments=2
        o.rotation_euler=(math.radians(-5),math.radians(4),0)
    if kind==1:
        box((0,0,.9),(.20,.18,1.8),st,(0,-5,0),.03); box((-.03,0,1.25),(.9,.17,.19),st,(0,-5,0),.03)
        m=MB(); m.tube([V(math.cos(a)*.27-.06,0,1.27+math.sin(a)*.27) for a in [2*math.pi*i/24 for i in range(25)]],lambda u:.05,8); m.obj('c',st); box((0,0,.12),(.7,.5,.25),st)
    if kind==2:
        box((0,0,.5),(1.0,.22,1.0),st,(-4,-7,0),.04); lathe=box((0,0,.08),(1.3,.6,.2),st)
    g=lib('grass_medium_02')
    for i in range(16): put(rnd.choice(g),(rnd.uniform(-.6,.6),rnd.uniform(-.35,.35),-.02),rnd.uniform(.5,1.1),rnd.random()*360)
    shot(name,(0,0,.85),1.9,2.3,150,elev=9,yaw=-12)
@asset
def grave_a(): grave('grave_a',0,1)
@asset
def grave_b(): grave('grave_b',1,2)
@asset
def grave_c(): grave('grave_c',2,3)
def stand(name,phase,ticks=3):
    """standing stone with a glowing moon phase. phase 0..7"""
    st=pbr('rock_boulder_cracked',.55,(.60,.68,.88),.9,.35,1.5,moss=.2); v=[];f=[];n=20
    for i in range(16):
        t=i/15; r=.62*(1-.35*t**2)
        for k in range(n): a=2*math.pi*k/n; q=V(math.cos(a)*r,math.sin(a)*r*.42,t*2.7); q+=V(1,.6,0)*noise.noise(q*1.3+V(phase,3,0))*.16; v.append(q)
    for i in range(15):
        for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    f.append(tuple(range(15*n,16*n))); mesh('st',v,f,st,True)
    ge=flat('E_ph',(.7,.85,1),.4,(.55,.78,1),4); R=.27; y=-.40; z0=1.75
    m=MB(); m.tube([V(math.cos(a)*(R+.06),y,z0+math.sin(a)*(R+.06)) for a in [2*math.pi*i/40 for i in range(41)]],lambda u:.016,6); m.obj('rg',ge)
    L=moonshape(phase,R); mesh('ph',[(x,y+.02,z0+z) for x,z in L],[tuple(range(len(L)))],ge) if L else None
    for i in range(ticks): xx=(i-(ticks-1)/2)*.17; m=MB(); m.tube([V(xx,y-.03,1.30),V(xx,y-.05,1.06)],lambda u:.02,6); m.obj('t',ge)
    g=lib('grass_medium_02'); rnd=random.Random(phase)
    for i in range(20): put(rnd.choice(g),(rnd.uniform(-.8,.8),rnd.uniform(-.5,.2),-.02),rnd.uniform(.6,1.2),rnd.random()*360)
    shot(name,(0,0,1.35),2.2,3.4,150,elev=5)
def moonshape(ph,R,n=24):
    """lit polygon for phase 0 new .. 4 full .. 7; lit right side while waxing"""
    if ph==0: return None
    if ph==4: return [(math.cos(2*math.pi*i/48)*R,math.sin(2*math.pi*i/48)*R) for i in range(48)]
    k=math.cos(ph/8*2*math.pi); s=1 if ph<4 else -1
    out=[(s*math.cos(a)*R,math.sin(a)*R) for a in [-math.pi/2+math.pi*i/n for i in range(n+1)]]; inn=[(s*k*math.cos(a)*R,math.sin(a)*R) for a in [math.pi/2-math.pi*i/n for i in range(1,n)]]; return out+inn
@asset
def stone_1(): stand('stone_1',1,1)
@asset
def stone_4(): stand('stone_4',4,2)
@asset
def stone_6(): stand('stone_6',6,3)
@asset
def shrine():
    st=M('stone2'); box((0,0,.15),(1.7,1.3,.3),st,bevel=.04); box((0,0,.42),(1.25,1.0,.26),st,bevel=.04); box((0,0,1.0),(.5,.5,1.0),st,bevel=.05); box((0,0,1.55),(.85,.8,.16),st,bevel=.04)
    for sx in(-1,1):
        for sy in(-1,1): box((sx*.3,sy*.28,1.95),(.10,.10,.7),st)
    v=[(-.55,-.5,2.3),(.55,-.5,2.3),(.55,.5,2.3),(-.55,.5,2.3),(0,0,3.0)]; mesh('r',v,[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)],M('slate')); l=lib('wooden_lantern_01')
    m=MB(); m.tube([V(math.cos(a)*.18,0,3.2+math.sin(a)*.18) for a in [math.radians(-230+i*280/20) for i in range(21)]],lambda u:.05*math.sin(max(.04,min(.96,u))*math.pi)+.006,8); m.obj('mo',M('brass'))
    blobm((0,-.05,1.88),.13,flat('E_flame',(1,.6,.25),.5,(1,.55,.2),10)); shot('shrine',(0,0,1.7),2.4,3.9,150,elev=8,yaw=18)
def flower(name,op):
    pe=flat('petal',(.62,.74,.98),.45,spec=.5); gr=flat('stem',(.06,.16,.15),.6); m=MB(); m.tube([V(.05*math.sin(i*.4),0,i*.09) for i in range(12)],lambda t:.05*(1-.3*t),9); m.obj('st',gr); top=V(.05*math.sin(4.4),0,1.0)
    for ring,(n,L,a0,wd) in enumerate([(9,1.35,82,.30),(8,1.0,62,.26),(6,.62,38,.18)] if op else [(7,.62,14,.20),(5,.6,6,.16)]):
        for i in range(n):
            a=2*math.pi*(i+.5*ring)/n; v=[];f=[]; K=9
            for j in range(K+1):
                t=j/K; el=math.radians(a0*(t**.7)); r=0;z=0
                r=L*t*math.sin(el*.92+.05); z=L*t*math.cos(el)*.8+ (.10*math.sin(t*math.pi) if op else 0); w=wd*math.sin(math.pi*min(1,t*.93+.05))**.7
                for q in(-1,-.5,0,.5,1): c=w*q; cup=(.10 if op else .22)*q*q*w*2; v.append(V(math.cos(a)*(r-cup)-math.sin(a)*c,math.sin(a)*(r-cup)+math.cos(a)*c,z+cup*.5)+top)
            for j in range(K):
                for q in range(4): x=j*5+q; f.append((x,x+1,x+6,x+5))
            o=mesh('p',v,f,pe,True); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.012
    if op:
        for i in range(14): a=2*math.pi*i/14; blobm(top+V(math.cos(a)*.14,math.sin(a)*.14,.36+.04*(i%3)),.03,flat('E_st',(.8,.9,1),.4,(.6,.82,1),7))
        blobm(top+V(0,0,.24),.13,flat('E_core',(.8,.9,1),.4,(.55,.78,1),4))
    else: blobm(top+V(0,0,.30),.07,flat('E_core',(.8,.9,1),.4,(.55,.78,1),1.5))
    for i in range(7): a=2*math.pi*i/7; o=mesh('l',[V(0,0,0),V(math.cos(a)*.4-math.sin(a)*.1,math.sin(a)*.4+math.cos(a)*.1,.22),V(math.cos(a)*.75,math.sin(a)*.75,.1),V(math.cos(a)*.4+math.sin(a)*.1,math.sin(a)*.4-math.cos(a)*.1,.22)],[(0,1,2,3)],gr)
    shot(name,(0,0,.85),3.0,2.2,150,elev=14)
@asset
def flower_open(): flower('flower_open',True)
@asset
def flower_bud(): flower('flower_bud',False)
@asset
def mirror():
    e=gltf('ornate_mirror_01',2.0,(0,0,0)); shot('mirror',(0,0,-.078),1.4,1.66,150,elev=0,yaw=0)
@asset
def mirror_base():
    st=M('stone2'); lathe2([(.0,.0),(.55,.0),(.55,.12),(.42,.2),(.22,.3),(.18,.9),(.24,1.0),(.34,1.06),(.34,1.14),(0,1.14)],st); shot('mirror_base',(0,0,.55),1.5,1.4,160,elev=8)
@asset
def bell():
    lathe2([(0,.95),(.16,.94),(.27,.86),(.31,.62),(.36,.34),(.47,.12),(.56,.0),(.52,.0),(.44,.12)],M('bronze'),44); m=MB()
    for z in(.18,.70): m.tube([V(math.cos(a)*(.445 if z<.3 else .305),math.sin(a)*(.445 if z<.3 else .305),z) for a in [2*math.pi*i/44 for i in range(45)]],lambda u:.014,6)
    m.tube([V(math.cos(a)*.10,0,1.0+math.sin(a)*.10) for a in [2*math.pi*i/20 for i in range(21)]],lambda u:.03,8); m.obj('r',M('brass')); blobm((0,0,-.03),.09,M('iron')); shot('bell',(0,0,.5),1.4,1.5,170,elev=3)
@asset
def bellframe():
    wd=M('wood'); st=M('stone2'); 
    for sx in(-1,1): box((sx*1.0,0,1.7),(.22,.26,3.4),wd,(0,sx*2,0)); box((sx*1.0,0,.15),(.55,.6,.35),st); box((sx*.72,0,2.95),(.12,.14,.9),wd,(0,sx*42,0))
    box((0,0,3.42),(2.7,.28,.26),wd); shot('bellframe',(0,0,1.8),3.2,4.2,130,elev=6)
@asset
def rocks_a():
    r=lib('rock_moss_set_01'); rnd=random.Random(3); put(r[3],(-.6,.4,-.2),.95,40); put(r[0],(.9,.3,-.2),.62,120); put(r[4],(.2,-.6,-.15),.42,200); g=lib('fern_02')
    for i in range(6): put(rnd.choice(g),(rnd.uniform(-1.8,1.8),rnd.uniform(-1.2,-.4),-.03),rnd.uniform(.6,1),rnd.random()*360)
    shot('rocks_a',(0,0,.75),4.6,2.6,130,elev=8)
@asset
def rocks_b():
    r=lib('namaqualand_cliff_01'); put(r[0],(0,.5,-.6),.62,15); shot('rocks_b',(0,0,1.2),6.0,4.0,120,elev=8)
@asset
def fern(): 
    g=lib('fern_02'); rnd=random.Random(3)
    for i in range(7): put(rnd.choice(g),(rnd.uniform(-.45,.45),rnd.uniform(-.2,.2),0),rnd.uniform(.8,1.3),rnd.random()*360)
    shot('fern',(0,0,.35),2.2,1.1,170,elev=10)
@asset
def grass():
    g=lib('grass_medium_02')+lib('grass_medium_01'); rnd=random.Random(5)
    for i in range(70): put(rnd.choice(g),(rnd.uniform(-.8,.8),rnd.uniform(-.15,.15),0),rnd.uniform(.9,1.8),rnd.random()*360)
    shot('grass',(0,0,.32),2.2,.9,190,elev=6)
@asset
def shrub():
    g=lib('shrub_02'); put(g[0],(-.4,0,0),1.0,20); put(g[2],(.6,.2,0),.8,70); shot('shrub',(0,0,.85),3.0,2.1,140,elev=6)
@asset
def log(): 
    r=lib('dead_tree_trunk_02'); put(r[0],(0,0,-.08),1.0,8); g=lib('fern_02'); rnd=random.Random(3)
    for i in range(8): put(rnd.choice(g),(rnd.uniform(-2,2),-.6,-.03),rnd.uniform(.5,.9),rnd.random()*360)
    shot('log',(0,0,.5),5.0,1.9,130,elev=9)
@asset
def stump(): r=lib('tree_stump_01'); put(r[0],(0,0,0),1.1,30); shot('stump',(0,0,.3),2.2,1.2,140,elev=9)
@asset
def rootsv():
    m=MB(); rnd=random.Random(9)
    for i in range(26): m.tube(curve_walk(rnd,V(rnd.uniform(-2.2,2.2),rnd.uniform(-.4,.4),0),V(rnd.uniform(-.25,.25),0,-1),rnd.uniform(1.2,4.4),20,.24,grav=-.05),lambda t,r=rnd.uniform(.03,.11):r*(1-t*.9)+.004,8)
    m.obj('rv',M('bark2')); shot('rootsv',(0,0,-2.2),6.0,4.8,110,elev=0)
@asset
def pillar():
    st=M('stone2'); lathe2([(.75,0),(.75,.35),(.62,.42),(.5,.5),(.42,.6),(.40,4.6),(.48,4.75),(.62,4.9),(.62,5.0),(.8,5.1),(.8,5.4),(0,5.4)],st); shot('pillar',(0,0,2.7),2.2,5.8,130,elev=5)
@asset
def archway():
    st=M('stone2'); arch_frame(3.4,2.6,0,0,st,.30); arch_frame(4.0,2.7,.25,0,st,.30); 
    for sx in(-1,1): box((sx*2.1,.1,.25),(1.1,1.1,.5),st,bevel=.05)
    shot('archway',(0,0,3.2),6.0,7.0,110,elev=5)
@asset
def wallcrypt():
    st=pbr('medieval_blocks_05',.3125,(.60,.68,.92),.75,.4,1.6,moss=.0); box((0,.5,0),(38.4,1,6.8),st,bevel=0)
    for dx in(-P,0,P):
        for x in(-3.2,3.2): arch_fill(1.5,1.6,-.02,-2.6,M('dark'),x+dx); arch_frame(1.5,1.6,-.02,-2.6,st,.14,x=x+dx)
    shot('wallcrypt',(0,0,0),P,6.4,120,elev=0)
@asset
def fence():
    wd=M('planks'); rnd=random.Random(4)
    for i in range(8): box((-1.75+i*.5,0,.6+rnd.uniform(-.06,.06)),(.13,.05,1.3),wd,(0,rnd.uniform(-7,7),0),.01)
    for z in(.4,.95): box((0,.05,z),(4.0,.05,.10),wd,(0,rnd.uniform(-2,2),0),.01)
    shot('fence',(0,0,.65),4.4,1.6,140,elev=7)
@asset
def ribbonfence():
    pass
@asset
def crate(): 
    wd=M('planks'); fr=M('wood')
    box((0,0,.6),(1.15,1.0,1.15),wd,bevel=.01)
    for sx in(-1,1):
        box((sx*.55,-.52,.6),(.14,.08,1.24),fr); box((0,-.53,.6+sx*.55),(1.24,.08,.14),fr)
    box((0,-.52,.6),(.12,.06,1.45),fr,(0,45,0)); shot('crate',(0,0,.6),1.7,1.6,160,elev=9)
@asset
def barrels():
    b=lib('wooden_barrels_01'); put(b[0],(-.4,0,0),1.1); put(b[1],(.45,.15,0),1.1,50); shot('barrels',(0,0,.55),2.2,1.5,150,elev=9)
@asset
def tent():
    fa=pbr('quatrefoil_jacquard_fabric',.8,(.40,.30,.62),.8,.6,1.0); wd=M('wood'); v=[];f=[];n=40
    for i in range(12):
        t=i/11; r=2.2*(1-t)**.75+.12
        for k in range(n): a=2*math.pi*k/n; rr=r*(1+.05*math.cos(a*10)*(1-t)); v.append((math.cos(a)*rr,math.sin(a)*rr*.8,t*3.6-.10*math.sin(t*3.1)))
    for i in range(11):
        for k in range(n):
            a=2*math.pi*(k+.5)/n
            if i<7 and abs(a-1.5*math.pi)<.30*(1-i/8): continue
            f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    o=mesh('t',v,f,fa,True); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.03; m=MB(); m.tube([V(0,0,3.3),V(.05,0,4.3)],lambda u:.05,8); m.obj('p',wd); blobm((0,.2,.9),.16,flat('E_t',(1,.6,.25),.5,(1,.45,.2),18))
    for i in range(5): blobm((-1.2+.6*i,-1.75+.2*abs(i-2),1.55-.05*abs(i-2)),.05,flat('E_c',(.6,.8,1),.5,(.5,.75,1),6))
    box((0,.3,.35),(1.2,.7,.7),wd); shot('tent',(0,0,2.0),5.2,5.0,130,elev=7)
@asset
def altar():
    st=M('stone2'); box((0,0,.15),(3.2,1.6,.3),st,bevel=.04); box((0,.1,.75),(2.2,1.0,.95),st,bevel=.05); box((0,.1,1.28),(2.6,1.2,.16),st,bevel=.04)
    c=lib('brass_candleholders')
    for x,k in((-1,2),(.95,2),(-.55,0),(.55,1)): put(c[k],(x,0,1.36),.9 if k==2 else 1.3,30)
    for x in(-1.0,.95): blobm((x,0,2.2),.05,flat('E_fl',(1,.6,.25),.5,(1,.55,.2),12))
    shot('altar',(0,0,1.15),3.8,2.7,140,elev=9)
@asset
def cross():
    wd=M('wood'); box((0,0,1.0),(.16,.12,2.0),wd,(0,3,0)); box((.02,-.02,1.45),(1.0,.10,.15),wd,(0,-4,0)); box((.02,-.09,1.45),(.62,.03,.2),flat('plate',(.45,.47,.52),.4,metal=.6),(0,-4,0)); shot('cross',(0,0,1.0),1.6,2.4,160,elev=6)
@asset
def boat():
    pl=M('planks'); v=[];f=[];n=20
    for i in range(n+1):
        t=i/n*2-1; w=.62*(1-abs(t)**2.6); zb=.10+.28*abs(t)**3
        for k in range(9): a=math.pi*k/8; v.append((t*2.1,-math.cos(a)*w,.62+.22*abs(t)**2-math.sin(a)*(.62+.22*abs(t)**2-zb)))
    for i in range(n):
        for k in range(8): a=i*9+k; f.append((a,a+1,a+10,a+9))
    o=mesh('b',v,f,pl); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.05
    for x in(-.8,.3): box((x,0,.52),(.28,1.1,.05),pl)
    shot('boat',(0,0,.45),4.6,1.4,140,elev=12,yaw=-14)
@asset
def pier(): 
    r=lib('modular_wooden_pier'); put(r[2],(0,0,-3.6),1,90); shot('pier',(0,0,-1.6),4.2,4.8,130,elev=9)
def conif(name,a,pick,s,w,h,rot=0,ppm=120):
    l=lib(a); print(a,[ (o.name,[round(x,1) for x in o.dimensions]) for o in l]); put(l[pick%len(l)],(0,0,-.05),s,rot); shot(name,(0,0,h/2-.3),w,h,ppm,elev=3,samples=16)
@asset
def fir_a(): conif('fir_a','fir_sapling_medium',0,2.6,6.5,11.5)
@asset
def fir_b(): conif('fir_b','fir_sapling_medium',1,2.8,6.5,11.5,70)
@asset
def fir_c(): conif('fir_c','fir_sapling_medium',2,3.0,6.5,11.5,140)
@asset
def bush_a(): conif('bush_a','searsia_lucida',0,1.0,4.5,3.4,0,130)
@asset
def lantern(): e=gltf('wooden_lantern_01',1.0); blobm((0,0,.13),.032,flat('E_la',(1,.6,.25),.5,(1,.55,.2),16)); shot('lantern',(0,0,.27),.36,.6,420,elev=4,yaw=24)
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:]
    PR=['g_forest','g_village','house_a','fir_a','gate','lamppost','shrine','well','g_crypt','g_lake','stone_1','flower_open','flower_bud']
    for n in (PR+[k for k in REG if k not in PR] if a==['all'] else a):
        if n=='ribbonfence': continue
        if a==['all'] and os.path.exists(W+f'env/{n}.json'): continue
        try:
            reset(); _lib.clear(); REG[n]()
        except Exception as e:
            import traceback; print('FAIL',n,traceback.format_exc()[-500:],flush=True)
