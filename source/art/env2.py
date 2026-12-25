import env
from env import *
R2={}
def asset(f): R2[f.__name__]=f; return f
def glow(name,col,e,base=None): return flat('E_'+name,base or tuple(min(1,c+.05) for c in col),.4,col,e)
RED=(1.0,.13,.07); CAN=(1,.50,.17); COLD=(.55,.78,1.0)
def flame(p,s=1.0): o=blobm(p,.022*s,glow('flame',CAN,15)); o.scale=(1,1,2.0); return o
def wd(): return M('wood')
_box=box
def box(c,s,mat,rot=(0,0,0),bevel=0.02,name='b'):
    '''grain follows the long side'''
    h=s[0]>1.4*s[2] and s[0]>1.2*s[1]; v=s[2]>1.4*s[0]; k=mat.name
    if h and k.startswith('medieval_wood'): mat=pbr('medieval_wood_rot',.55,(.60,.58,.66),.8,.5,1.3,name='mw_rot')
    if h and k.startswith('weathered_planks'): mat=pbr('weathered_planks_rot',.6,(.62,.66,.78),.8,.4,1.3,name='wp_rot')
    if v and k=='dkw': mat=pbr('dark_wood_rot',.625,(.62,.52,.52),.75,.7,1.4,name='dkw_rot')
    return _box(c,s,mat,rot,bevel,name)
def rb(rnd,c,s,mat,rot=(0,0,0),bevel=.02):
    '''box with a random texture offset so repeated blocks do not look identical'''
    o=box(c,s,mat,rot,bevel); d=V(rnd.uniform(-3,3),rnd.uniform(-3,3),rnd.uniform(-3,3)); o.data.transform(Matrix.Translation(d)); o.location=o.location-o.rotation_euler.to_matrix()@d; return o
def dkw(): return pbr('dark_wood',.625,(.62,.52,.52),.75,.7,1.4,name='dkw')
def panel(): return pbr('dark_paneled_wood',.625,(.60,.50,.50),.70,.7,1.2,name='panel')
def cloth_blood(name,tex,sc,tint,val,sat,amt,seed=0,foc=None):
    m=pbr(tex,sc,tint,val,sat,1.0,name=name); n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; src=b.inputs['Base Color'].links[0].from_socket
    tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Location'].default_value=(seed,seed*.7,0); l.new(tc.outputs['Object'],mp.inputs[0]); ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=2.4; ns.inputs['Detail'].default_value=9; l.new(mp.outputs[0],ns.inputs[0]); cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.62-amt; cr.color_ramp.elements[1].position=.68-amt; l.new(ns.outputs[0],cr.inputs[0])
    if foc:
        vm=n.new('ShaderNodeVectorMath'); vm.operation='MULTIPLY_ADD'; vm.inputs[1].default_value=(1/foc[2],1/foc[2],0); vm.inputs[2].default_value=(-foc[0]/foc[2],-foc[1]/foc[2],0); l.new(tc.outputs['Object'],vm.inputs[0]); ln=n.new('ShaderNodeVectorMath'); ln.operation='LENGTH'; l.new(vm.outputs[0],ln.inputs[0])
        mr=n.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=0; mr.inputs['From Max'].default_value=1; mr.inputs['To Min'].default_value=.30; mr.inputs['To Max'].default_value=0; l.new(ln.outputs['Value'],mr.inputs[0]); ad=n.new('ShaderNodeMath'); ad.operation='ADD'; l.new(ns.outputs[0],ad.inputs[0]); l.new(mr.outputs[0],ad.inputs[1]); l.new(ad.outputs[0],cr.inputs[0])
    x=n.new('ShaderNodeMix'); x.data_type='RGBA'; l.new(cr.outputs[0],x.inputs[0]); l.new(src,x.inputs[6]); x.inputs[7].default_value=(.16,.006,.008,1); l.new(x.outputs[2],b.inputs['Base Color']); return m
def retint(o,v,sat,t):
    '''private darker copy of the imported materials (tint_import then skips them)'''
    for i,m in enumerate(o.data.materials):
        k=m.name+'_rt%g'%v
        if k not in bpy.data.materials: q=m.copy(); q.name=k; tint_one(q,v,sat,t)
        o.data.materials[i]=bpy.data.materials[k]
    return o
def tint_one(m,v,s_,t):
    b=[x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED']
    if not b or not b[0].inputs['Base Color'].is_linked: return
    n=m.node_tree.nodes; l=m.node_tree.links; so=b[0].inputs['Base Color'].links[0].from_socket
    h=n.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=s_; h.inputs['Value'].default_value=v; x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; x.inputs[7].default_value=(*t,1)
    l.new(so,h.inputs['Color']); l.new(h.outputs[0],x.inputs[6]); l.new(x.outputs[2],b[0].inputs['Base Color']); m['tinted']=1
def mulimg(m,name,w,h):
    '''multiply base colour by an image stretched over x in [-w/2,w/2], z in [0,h] (world space)'''
    n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; src=b.inputs['Base Color'].links[0].from_socket
    g=n.new('ShaderNodeNewGeometry'); sp=n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Position'],sp.inputs[0]); cb=n.new('ShaderNodeCombineXYZ')
    for i,(a,k,o) in enumerate(((0,1/w,.5),(2,1/h,0))): q=n.new('ShaderNodeMath'); q.operation='MULTIPLY_ADD'; q.inputs[1].default_value=k; q.inputs[2].default_value=o; l.new(sp.outputs[a],q.inputs[0]); l.new(q.outputs[0],cb.inputs[i])
    t=n.new('ShaderNodeTexImage'); t.image=img(name,'Non-Color'); l.new(cb.outputs[0],t.inputs[0]); x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; l.new(src,x.inputs[6]); l.new(t.outputs[0],x.inputs[7]); l.new(x.outputs[2],b.inputs['Base Color']); return m
def rep(f,n,step): 
    for i in range(n): f(-P/2+step*(i+.5))
# ---------------- interior
@asset
def iwall():
    dam=pbr('quatrefoil_jacquard_fabric',.625,(.66,.27,.31),.80,.72,.5,name='dam'); mulimg(dam,'env2_paper_d',P,4.9); pl=pbr('damaged_plaster',.3125,(.50,.47,.52),.62,.4,1.2,name='plA'); bk=flat('pback',(.16,.12,.11),.95)
    box((0,.5,2.45),(P*3,1,4.9),dam,bevel=0)
    def edge(a,cx,k): 
        c,s_=math.cos(a),math.sin(a); return 1+.38*noise.noise(V(c*1.3,s_*1.3,cx+k*.02))+.20*noise.noise(V(c*4,s_*4,cx+3))+.10*noise.noise(V(c*13,s_*13,cx+5))+k*.05*(1+noise.noise(V(c*9,s_*9,cx+7+k)))
    for cx,cz,r,sx,sz in((-4.7,3.75,.55,1.25,.75),(-1.3,1.75,.38,.8,1.5),(1.7,3.95,.62,1.5,.7),(4.9,2.3,.46,.75,1.5),(5.5,4.1,.30,1.2,.8)):
        for dx in(-P,0,P):
            for k,yy,mt in((1,-.010,bk),(0,-.016,pl)): n=160; mesh('pt',[(cx+dx+math.cos(a)*r*sx*edge(a,cx,k),yy,cz+math.sin(a)*r*sz*edge(a,cx,k)) for a in [2*math.pi*q/n for q in range(n)]],[tuple(range(n))],mt)
    w=dkw(); pn=panel()
    for i in range(-2,14*1):
        pass
    for k in range(3):
        o=(k-1)*P; box((o,-.03,.55),(P,.10,1.1),w,bevel=0); box((o,-.10,1.13),(P,.16,.10),w,bevel=0); box((o,-.10,.09),(P,.12,.18),w,bevel=0); box((o,-.12,4.78),(P,.24,.24),w,bevel=0); box((o,-.09,4.56),(P,.10,.08),w,bevel=0)
        for i in range(4):
            x=o-P/2+3.2*(i+.5)-1.6; box((x,-.11,2.45),(.22,.20,4.9),w,bevel=.02); box((x,-.14,4.38),(.40,.26,.16),w,bevel=.02)
            for s in(-1,1): box((x+s*.32,-.13,4.28),(.10,.14,.62),w,(0,s*45,0),.01)
            for j in range(4): xx=x+.1+.36+.74*j; box((xx+.0,-.085,.60),(.58,.05,.72),pn,bevel=.03); box((xx,-.105,.60),(.42,.05,.54),pn,bevel=.03)
    shot('iwall',(0,0,2.45),P,4.9,130,elev=0,samples=18)
@asset
def ibeam():
    fls=[pbr('wood_floor_worn',.625,(.62*q,.54*q,.56*q),.75,.6,1.4,name='flb%d'%i) for i,q in enumerate((.62,.74,.86))]; w=dkw(); w2=wd(); rnd=random.Random(3); T=[(rnd.uniform(-.006,.006),rnd.uniform(-.03,.03)) for _ in range(64)]
    for k in(-1,0,1):
        for i in range(64): z,y=T[i]; box((k*P-P/2+.2*(i+.5),.25,-.03+z),(.192,2.5,.06),fls[(i*7+i//3)%3],bevel=.006)
        box((k*P,-.72,-.18),(P,.22,.24),w,bevel=0); box((k*P,-.62,-.44),(P,.22,.20),w,bevel=0); box((k*P,.3,-.52),(P,2,.05),w2,bevel=0)
        for i in range(16): x=k*P-P/2+.8*(i+.5); box((x,-.80,-.19),(.17,.18,.20),w2,(0,rnd.uniform(-1,1)*0,0),.02)
        for i in range(8): x=k*P-P/2+1.6*(i+.5); box((x,-.76,-.44),(.09,.08,.14),M('iron'),bevel=.01)
    shot('ibeam',(0,0,-.17),P,1.0,150,elev=10,samples=18)
def flamesat(o_,n=1): pass
@asset
def iwindow():
    w=dkw(); g=glow('redpane',(1.0,.075,.045),.62,(.20,.02,.02)); box((0,.05,1.2),(1.3,.04,2.2),g,bevel=0)
    for sx in(-1,1): box((sx*.70,-.04,1.2),(.12,.18,2.5),w)
    for z in(-.0,2.4): box((0,-.05,z),(1.62,.24,.13),w)
    box((0,-.10,-.06),(1.8,.36,.08),w); box((0,-.0,1.2),(.07,.09,2.3),w)
    for z in(.6,1.2,1.75): box((0,.0,z),(1.35,.07,.045),w)
    for sx in(-1,1): box((sx*.33,.01,1.2),(.03,.05,2.3),w)
    vel=cloth_blood('curt','velour_velvet',.9,(.42,.10,.13),.9,.8,-.08)
    for sx in(-1,1):
        v=[];f=[];nx,nz=40,16
        for j in range(nz+1):
            t=j/nz; gather=1-.45*math.exp(-((t-.62)/.16)**2)
            for i in range(nx+1): u=i/nx; x=sx*(.92-u*.50*gather); v.append((x,-.20+math.sin(u*26)*.035*(.6+.6*t)+.02*math.sin(u*9),2.62-2.62*t))
        for j in range(nz):
            for i in range(nx): a=j*(nx+1)+i; f.append((a,a+1,a+nx+2,a+nx+1))
        mesh('cu',v,f,vel,True)
    m=MB(); m.tube([V(-1.05,-.2,2.64),V(1.05,-.2,2.64)],lambda u:.028,10); m.obj('rod',M('brass')); 
    for sx in(-1,1): blobm((sx*1.07,-.2,2.64),.05,M('brass'))
    shot('iwindow',(0,0,1.28),2.4,3.0,150,elev=3,samples=20)
@asset
def bed():
    b=lib('GothicBed_01')[0]; put(b,(0,0,0),1.25,90); sh=cloth_blood('sheet','rough_linen',.9,(.72,.72,.78),1.0,.2,.05,1.3); v=[];f=[];nx,ny=70,46; LX,LY=2.28,1.62; h=.80
    for i in range(nx+1):
        for j in range(ny+1):
            x=-LX/2+LX*i/nx+.03; y=-LY/2-.25+(LY+.3)*j/ny; e=max(0,(-LY/2+.10)-y)/.35; z=h+.05*noise.noise(V(x*2.1,y*2.1,2))+.025*noise.noise(V(x*6,y*6,4))-.55*min(1,e)**1.2; z+=.10*math.exp(-((y-.05)/.28)**2)*(1 if -.75<x<.8 else .2); v.append((x,y if e==0 else -LY/2+.06-.03*math.sin(x*22),z))
    for i in range(nx):
        for j in range(ny): a=i*(ny+1)+j; f.append((a,a+1,a+ny+2,a+ny+1))
    mesh('sheet',v,f,sh,True); 
    v=[];f=[];N=48;M_=24
    for i in range(M_+1):
        for j in range(N):
            ph=-math.pi/2+math.pi*i/M_; th=2*math.pi*j/N; e=lambda q,p:math.copysign(abs(q)**p,q); x=e(math.cos(th),.45)*e(math.cos(ph),.8); y=e(math.sin(th),.45)*e(math.cos(ph),.8); z=math.sin(ph); q=noise.noise(V(x*2.4,y*2.4,z*2+3))*.10+noise.noise(V(x*7,y*7,z))*.03
            v.append((x*.25*(1+q),y*.46*(1+q),z*.115*(1+q*3-.35*math.exp(-(x*x+y*y)*4)*(z>0))))
    for i in range(M_):
        for j in range(N): f.append((i*N+j,i*N+(j+1)%N,(i+1)*N+(j+1)%N,(i+1)*N+j))
    pil=mesh('pil',v,f,pbr('rough_linen',1.4,(.66,.66,.72),1.0,.2,1.0,name='pilm'),True); pil.location=(-.84,-.12,.97); pil.rotation_euler=(0,math.radians(-16),math.radians(4))
    shot('bed',(0,0,.95),3.2,2.5,140,elev=9,yaw=8,samples=20)
@asset
def clock():
    for o in lib('vintage_grandfather_clock_01')[:1]: put(o,(0,0,0),1.05,0)
    shot('clock',(0,0,1.15),1.2,2.6,150,elev=5,yaw=14,samples=20)
@asset
def cabinet():
    e=gltf('GothicCabinet_01',1.0); shot('cabinet',(0,0,1.22),2.4,2.8,140,elev=6,yaw=12,samples=20)
@asset
def bookshelf():
    b=retint(lib('wooden_bookshelf_worn')[0],.27,.7,(.95,.80,.78)); put(b,(0,0,0),1.12); bk=lib('book_encyclopedia_set_01'); rnd=random.Random(2)
    cov=[m for m in bpy.data.materials if m.name.startswith('book_encyclopedia_set_01_cover')][0]; cs=[]
    for i,t in enumerate([(.50,.12,.12),(.16,.24,.22),(.34,.22,.13),(.14,.16,.28),(.24,.22,.22),(.42,.33,.18)]): q=cov.copy(); q.name='cov%d'%i; tint_one(q,1.1,.5,t); cs.append(q)
    global SH
    box((0,.16,1.2),(1.30,.02,2.2),M('dark'),bevel=0)
    for z in SHZ:
        x=-.58
        while x<.56:
            if rnd.random()<.16: x+=rnd.uniform(.05,.22); continue
            o=rnd.choice(bk); s=rnd.uniform(.92,1.16); th=o.dimensions.x if o.dimensions.x>0 else .04; c=put(o,(x+.03,-.06,z),s,0,0); c.data=c.data.copy(); c.data.materials[0]=rnd.choice(cs); c.rotation_euler[1]=math.radians(rnd.choice([0,0,0,0,0,rnd.uniform(4,9)])); x+=.042*s+.012
    shot('bookshelf',(0,0,1.15),2.0,2.7,150,elev=6,yaw=-8,samples=20)
SHZ=[1.12*z+.002 for z in(.108,.392,.672,.96,1.277,1.663)]
@asset
def table_set():
    t=lib('WoodenTable_01')[0]; k=.80/.55; c=put(t,(0,0,0),1.0); c.scale=(1.05,1.15,k); ch=retint(lib('painted_wooden_chair_01')[0],.13,.5,(1.0,.80,.74)); put(ch,(-1.28,.05,0),1.08,90); q=put(ch,(1.35,.1,.20),1.08,-100); q.rotation_euler=(math.radians(0),math.radians(78),math.radians(-90)); q.location=(1.55,-.2,.24)
    g=lib('brass_goblets'); put(g[0],(-.45,-.05,.80),1); d=put(g[1],(.25,-.12,.86),1); d.rotation_euler=(math.radians(90),0,math.radians(60)); put(g[2],(.62,.12,.80),1); s=lib('wooden_candlestick')[0]; put(s,(-.02,.05,.80),1.3); 
    wx=lathe2([(0,.0),(.028,.0),(.026,.13),(0,.135)],flat('wax',(.75,.70,.60),.5),16,(-.02,.05,.80+.26)); flame((-.02,.05,1.235),1.2)
    pl=lathe2([(0,.0),(.09,.0),(.13,.02)],flat('plt',(.55,.57,.62),.3,metal=.5),24,(-.72,-.02,.805)); 
    b=flat('bl',(.13,.004,.006),.1,spec=.9); rnd=random.Random(3)
    for i in range(14): o=blobm((.30+rnd.gauss(0,.10),-.12+rnd.gauss(0,.05),.803),rnd.uniform(.02,.06),b); o.scale=(1,1,.05)
    shot('table_set',(.1,0,.75),4.0,1.9,150,elev=10,samples=20)
@asset
def fireplace():
    st=M('stone2'); s2=M('stone'); box((0,.55,2.35),(2.0,.7,4.7),st,bevel=.03); 
    for sx in(-1,1):
        for k in range(5): box((sx*.95,.10,.17+.30*k),(.42,.62,.29),s2,(0,0,random.Random(k+sx).uniform(-1.5,1.5)),.025)
        box((sx*.95,.02,1.55),(.50,.74,.14),s2,bevel=.03)
    box((0,.02,1.74),(2.5,.80,.24),s2,bevel=.04); box((0,-.03,1.92),(2.75,.92,.11),s2,bevel=.03); box((0,-.25,.04),(2.6,1.1,.10),s2,bevel=.02)
    box((0,.185,.80),(1.52,.02,1.6),M('dark'),bevel=0)
    m=MB(); rnd=random.Random(4)
    for i in range(6): a=rnd.uniform(-.25,.25); m.tube([V(-.5+rnd.uniform(-.1,.1),.02+i*.02-.1,.14+.07*(i//2)),V(.5+rnd.uniform(-.1,.1),.05+a*.2,.16+.07*(i//2)+a*.3)],lambda t:.055,9)
    m.obj('lg',M('bark')); em=glow('ember',(1,.24,.05),9)
    for i in range(60): blobm((rnd.uniform(-.55,.55),rnd.uniform(-.18,.12),.10+rnd.random()*.14),rnd.uniform(.012,.04),em)
    for i in range(7): o=blobm((-.36+.12*i,-.02,.34+.10*math.sin(i*1.9)),.05,glow('fire',(1,.40,.09),7)); o.scale=(.8,.6,2.4+math.sin(i*2.3))
    c=lib('brass_candleholders'); put(c[1],(-.85,-.05,1.97),1.1); q=lib('mantel_clock_01'); put(q[0],(.1,-.05,1.97),1.6); put(c[0],(.9,-.05,1.97),1.1)
    shot('fireplace',(0,0,2.30),3.2,5.0,130,elev=6,samples=20)
@asset
def chandelier():
    o=lib('Chandelier_01')[0]; s=1.9; H=o.data; zs=[v.co.z for v in H.vertices]; top=max(zs); put(o,(0,0,-top*s),s)
    import bmesh
    bm=bmesh.new(); bm.from_mesh(H); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index==1],context='FACES')
    # drop the electric sockets / shade rings above the cups
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if math.hypot(v.co.x,v.co.y)>.19 and v.co.z>.225],context='VERTS'); bm.to_mesh(H)
    wx=flat('wax',(.75,.70,.60),.5); rnd=random.Random(3)
    for x,y in((.265,.14),(.26,-.155),(-.255,.16),(-.265,-.14),(.01,.30),(0,-.30)):
        h=rnd.uniform(.13,.21); z=(.205-top)*s; lathe2([(0,0),(.030,0),(.034,.02),(.026,.05),(.025,h),(.018,h+.004),(0,h-.004)],wx,14,(x*s,y*s,z)); flame((x*s,y*s,z+h+.045),1.25)
    shot('chandelier',(0,0,-top*s/2+.02),2.0,top*s+.5,150,elev=4,samples=20)
@asset
def desk():
    w=dkw(); w2=wd(); box((0,0,.80),(1.7,.78,.07),w,bevel=.015)
    for sx in(-1,1):
        box((sx*.60,.0,.42),(.42,.66,.72),w2,bevel=.01)
        for k in range(3): box((sx*.60,-.345,.20+.22*k),(.36,.03,.19),w,bevel=.01); blobm((sx*.60,-.37,.20+.22*k),.018,M('brass'))
    pa=flat('paper',(.52,.48,.40),.9); rnd=random.Random(5)
    for i in range(9): box((rnd.uniform(-.55,.35),rnd.uniform(-.25,.2),.838+.002*i),(.21,.29,.002),pa,(0,0,rnd.uniform(-40,40)),0)
    box((-.35,-.42,.70),(.20,.003,.27),pa,(8,4,0),0)
    br=M('brass'); box((.42,-.05,.885),(.24,.17,.10),dkw(),bevel=.01); box((.42,.045,.99),(.24,.012,.16),dkw(),(-12,0,0),.006); m=MB(); m.tube([V(.33,-.05,.945),V(.51,-.05,.945)],lambda u:.022,14); m.obj('cy',br); box((.42,-.138,.885),(.05,.008,.03),br,bevel=.004)
    s=lib('wooden_candlestick')[0]; put(s,(-.68,.10,.835),1.15); lathe2([(0,0),(.026,0),(.024,.10),(0,.105)],flat('wax',(.75,.70,.60),.5),16,(-.68,.10,.835+.23)); flame((-.68,.10,1.215),1.2)
    b=[retint(q,.30,.6,(.9,.62,.55)) for q in lib('book_encyclopedia_set_01')]
    for i in range(3): c=put(b[i],(.72,.12,.85+.045*i),1.1); c.rotation_euler=(0,math.radians(90),math.radians(80+12*i))
    shot('desk',(0,0,.68),2.2,1.7,155,elev=10,yaw=-6,samples=20)
def pmoon(name,ph,ticks):
    L=lib('fancy_picture_frame_02'); L.sort(key=lambda o:-len(o.data.polygons)); fr=L[0]; s=1.30; c=put(fr,(0,0,0),s); dk=flat('paintbg',(.022,.024,.040),.45); H=.77*s
    box((0,-.008,H/2),(.56,.02,.70),dk,bevel=0); ge=glow('ph',COLD,1.25,(.62,.76,.95)); R_=.135; z0=H/2+.06; y=-.045
    # faint painted hills/trees
    m=MB(); rnd=random.Random(ph)
    for i in range(9): x=-.24+.06*i; m.tube([V(x,-.022,H/2-.33),V(x+rnd.uniform(-.02,.02),-.022,H/2-.33+rnd.uniform(.08,.22))],lambda t:.008*(1-t)+.001,5)
    m.obj('tr',flat('ptree',(.004,.004,.008),.9))
    m=MB(); m.tube([V(math.cos(a)*(R_+.028),y,z0+math.sin(a)*(R_+.028)) for a in [2*math.pi*i/44 for i in range(45)]],lambda u:.006,6); m.obj('rg',ge); Q=moonshape(ph,R_); mesh('ph',[(x,y,z0+z) for x,z in Q],[tuple(range(len(Q)))],ge)
    for i in range(ticks): x=(i-(ticks-1)/2)*.075; m=MB(); m.tube([V(x,y,z0-R_-.075),V(x,y,z0-R_-.165)],lambda u:.009,6); m.obj('tk',ge)
    shot(name,(0,0,H/2),1.2,1.3,180,elev=0,samples=24)
@asset
def portrait_moon_1(): pmoon('portrait_moon_1',1,1)
@asset
def portrait_moon_2(): pmoon('portrait_moon_2',4,2)
@asset
def portrait_moon_3(): pmoon('portrait_moon_3',6,3)
@asset
def istairs():
    W_,H_=4.5,4.7; n=22; r=W_/n; h=H_/n; w=dkw(); t=pbr('dark_wood',.625,(.95,.80,.76),1.0,.7,1.4,name='trd'); pn=panel(); D=1.3
    rq=random.Random(9)
    for i in range(n): rb(rq,((i+.5)*r-.02,0,(i+1)*h-.022),(r+.05,D+.08,.044),t,bevel=.008); box((i*r+.012,0,(i+.5)*h),(.022,D,h),w,bevel=0)
    y=-D/2+.02; dv=pbr('dark_wood_rot',.625,(.40,.34,.35),.60,.6,1.3,name='dkb'); DR=.46
    mesh('side',[(0,y,0),(W_,y,0),(W_,y,H_-.05)],[(0,1,2)],dv)
    saw=[(0,0)]
    for k in range(n): saw+=[(k*r,(k+1)*h-.03),((k+1)*r,(k+1)*h-.03)]
    ang=math.atan2(H_,W_); low=[(W_,H_-DR),(DR*W_/H_,0)]; Q=saw+low; st=mesh('string',[(x,y-.035,z) for x,z in Q]+[(x,y+.02,z) for x,z in Q],[tuple(range(len(Q)))[::-1]]+[(a,(a+1)%len(Q),len(Q)+(a+1)%len(Q),len(Q)+a) for a in range(len(Q))],w)
    xa,xb=DR*W_/H_+.12,W_-.1; za,zb=xa*H_/W_-DR,xb*H_/W_-DR; L=math.hypot(xb-xa,zb-za); box(((xa+xb)/2,y-.05,(za+zb)/2+.03),(L,.06,.075),w,(0,-math.degrees(ang),0),.012)
    for k in range(1,5):
        x=W_*k/5+.12; top=x/W_*H_-DR
        if k<5: box((x,y-.03,top/2),(.085,.05,top),w,bevel=.01)
        x1=x+W_/5-.12 if k<4 else W_-.12; x0=x+.10; zt=x0/W_*H_-DR-.10
        if zt>.45: box(((x0+x1)/2,y-.012,(zt+.24)/2),(x1-x0-.08,.03,zt-.24),pn,bevel=.02)
    box((W_/2,y-.045,.07),(W_-.02,.06,.14),w,bevel=.008); box((W_-.05,y-.05,H_/2-.05),(.12,.07,H_-.1),w,bevel=.01)
    yb=D/2-.06
    for i in range(0,n): m=MB(); x=(i+.5)*r; m.tube([V(x,yb,(i+1)*h),V(x,yb,(i+1)*h+.25),V(x,yb,(i+1)*h+.5),V(x,yb,(i+1)*h+.86)],lambda u:.020+.010*math.sin(u*math.pi*3)**2,8); m.obj('bal',w)
    m=MB(); m.tube([V(.0,yb,h+.86),V(W_,yb,H_+.90)],lambda u:.045,10); m.obj('rail',w); box((.03,yb,.62),(.13,.13,1.24),w); blobm((.03,yb,1.30),.085,M('brass')); box((W_+.02,yb,H_+.45),(.12,.12,1.0),w); blobm((W_+.02,yb,H_+1.0),.08,M('brass'))
    shot('istairs',(W_/2,0,H_/2+.55),5.1,6.2,140,elev=5,samples=20)
@asset
def cellar_door():
    st=M('stone2'); e=gltf('large_castle_door',1.0)
    for sx in(-1,1):
<<<<<<< HEAD
        for k in range(7): box((sx*1.32,.05,.20+k*.40),(.62+.10*(k%2),.8,.385),st,(0,0,random.Random(k+sx*3).uniform(-1,1)),.03)
    for i in range(9): a=math.radians(180-i*22.5); box((math.cos(a)*1.28,.05,2.92+math.sin(a)*.62),(.50,.8,.50),st,(0,90-math.degrees(a),0),.035)
    box((0,.45,1.65),(2.5,.05,3.3),M("dark"),bevel=0); box((0,-.40,.05),(3.1,.7,.12),st,bevel=.03)
    br=M('brass'); y=-.17; z0=1.55; ge=glow('lock',COLD,3.6,(.7,.85,1)); lathe=blobm((0,y+.03,z0),.36,flat('lk',(.05,.05,.07),.4,metal=.8)); lathe.scale=(1,.14,1)
=======
        for k in range(6): rb(random.Random(k*7+sx+50),(sx*1.32,.05,.20+k*.40),(.62+.10*(k%2),.8,.385),st,(0,0,random.Random(k+sx*3).uniform(-1,1)),.03)
    nv=11; zc=2.40; el=lambda a,A,B:(math.cos(a)*A,zc+math.sin(a)*B); rv=random.Random(4)
    for i in range(nv):
        a0=math.pi*(i+.03)/nv; a1=math.pi*(i+.97)/nv; key=i==nv//2; ou=(1.68+.05*(i%2),1.18+.05*(i%2)) if not key else (1.75,1.38); q=[el(a0,1.0,.60),el(a1,1.0,.60),el(a1,*ou),el(a0,*ou)]; ys=(-.36-.05*key-rv.random()*.03,.42)
        o=mesh('vs',[(x,y_,z) for y_ in ys for x,z in q],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],st); mo=o.modifiers.new('b','BEVEL'); mo.width=.028; mo.segments=2
    q=[(-1.2,0),(1.2,0)]+[el(math.pi*i/20,1.2,.8) for i in range(21)]; mesh('bk',[(x,.44,z) for x,z in q],[tuple(range(len(q)))],M('dark')); box((0,-.40,.05),(3.1,.7,.12),st,bevel=.03)
    br=M('brass'); y=-.17; z0=1.55; ge=glow('lock',(.30,.62,1.0),.95,(.35,.6,.9)); lathe=blobm((0,y+.03,z0),.36,flat('lk',(.05,.05,.07),.4,metal=.8)); lathe.scale=(1,.14,1)
>>>>>>> origin/main
    for R_,ph,an in((.33,1,20),(.235,4,150),(.14,6,-80)):
        m=MB(); m.tube([V(math.cos(a)*R_,y-.02,z0+math.sin(a)*R_) for a in [2*math.pi*i/50 for i in range(51)]],lambda u:.030,9); m.obj('rn',br)
        for q in range(8): a=math.radians(an+45*q); S=moonshape((ph+q)%8 or 4,.026); mesh('ms',[(math.cos(a)*R_+x,y-.056,z0+math.sin(a)*R_+z) for x,z in S],[tuple(range(len(S)))],ge)
    blobm((0,y-.04,z0),.055,ge); shot('cellar_door',(0,0,1.86),3.7,4.1,140,elev=5,samples=22)
# ---------------- exterior
@asset
def balcony():
    w=wd(); pl=M('planks'); rnd=random.Random(2)
    for i in range(14): box((-1.49+.2292*i,.05,-.03),(.215,1.35,.06),pl,(0,rnd.uniform(-1,1),0),.008)
    for y in(-.55,.65): box((0,y,-.13),(3.2,.12,.14),w)
    for x in(-1.35,1.35): box((x,.05,-.13),(.12,1.3,.14),w); box((x,-.50,-.52),(.12,.12,.9),w,(0,(-1 if x>0 else 1)*0,0)); m=MB(); m.tube([V(x,-.5,-.95),V(x*.80,-.5,-.45),V(x*.52,-.5,-.18)],lambda u:.05,8); m.obj('bk',w)
    yb=.66
    for x in(-1.55,0,1.55): box((x,yb,.55),(.12,.12,1.15),w); blobm((x,yb,1.17),.07,w)
    for z in(.16,1.02): box((0,yb,z),(3.15,.09,.09),w)
    for i in range(18): x=-1.42+.167*i; m=MB(); m.tube([V(x,yb,.2+.8*k/8) for k in range(9)],lambda u:.022+.016*abs(math.sin(u*math.pi*2)),8); m.obj('b',w)
    shot('balcony',(0,0,.1),3.8,2.7,145,elev=9,samples=20)
def bigbranch(name,seed,L,R_,d0,w,h,cx):
    rnd=random.Random(seed); m=MB()
    def br(p,d,L_,r,dep,g):
        pts=curve_walk(rnd,p,d,L_,max(7,int(L_*4)),.34,grav=g); m.tube(pts,lambda t:r*(1-t*.80)+.004,[5,6,7,10,14][min(4,dep)])
        if dep<=0: return
        k=[0,5,6,6,6][min(4,dep)]
        for i in range(k):
            t=.22+.74*(i+rnd.random()*.7)/k; ix=min(len(pts)-2,int(t*(len(pts)-1))); dd=(pts[ix+1]-pts[ix]).normalized(); s=1 if i%2 else -1; nd=(dd*.8+V(dd.z*s*.9,rnd.uniform(-.5,.5),-dd.x*s*.9)*rnd.uniform(.5,1)+V(0,0,-.25)).normalized(); br(pts[ix],nd,L_*rnd.uniform(.34,.58),r*(1-t*.8)*rnd.uniform(.45,.66),dep-1,-.03)
    br(V(-.2*L if d0[0]>0 else .2*L,0,.55),V(*d0),L,R_,4,-.012); br(V(.05*L if d0[0]>0 else -.05*L,.3,.5),V(d0[0]*.4,.1,-.9),L*.55,R_*.55,3,-.02)
    m.obj('b',M('bark')); shot(name,(cx,0,-h/2+.02),w,h,120,elev=0,samples=16)
@asset
def fg_branch_a(): bigbranch('fg_branch_a',5,6.0,.20,(1,0,-.38),9.6,4.3,2.6)
@asset
def fg_branch_b(): bigbranch('fg_branch_b',14,5.0,.16,(-1,0,-.62),8.6,4.2,-2.7)
@asset
def fg_trunk():
    m=MB(); rnd=random.Random(8); pts=[V(.18*math.sin(i*.33)+.02*i,0,-.3+i*.42) for i in range(29)]; m.tube(pts,lambda t:.78*(1+.55*math.exp(-t*16))*(1-.10*t),26)
    rad=lambda t:.78*(1+.55*math.exp(-t*16))*(1-.10*t)
    for i in range(12):   # ropey ridges + vines hugging the bark
        a0=2*math.pi*i/12+.2; tw=rnd.uniform(-.5,.5); q=[]
        for k in range(0,29 if i%3 else 20): t=k/28; a=a0+tw*t+.10*math.sin(k*.7+i); R0=rad(t)*(1.0 if i%3 else 1.02); q.append(pts[k]+V(math.cos(a)*R0,math.sin(a)*R0,0))
        m.tube(q,lambda t,g=(.10 if i%3 else .045):g*(1-t*.5),8)
    for k in range(7): a=2*math.pi*k/7+.3; m.tube([pts[1]+V(math.cos(a)*.6,math.sin(a)*.6,.55),V(math.cos(a)*1.05,math.sin(a)*1.0,.12),V(math.cos(a)*1.55,math.sin(a)*1.4,-.12)],lambda t:.24*(1-t*.75),9)
    for z,s in((6.3,1),(8.6,-1)):
        k=int((z+.3)/.42); L_=curve_walk(rnd,pts[k]+V(s*.3,-.35,0),V(s,-.25,.55),2.1,12,.35); m.tube(L_,lambda t:.21*(1-t*.80)+.01,10)
        for q in(5,8,10): m.tube(curve_walk(rnd,L_[q],V(s*.6,-.1,rnd.uniform(-.6,.9)),.9,8,.4),lambda t:.055*(1-t*.85)+.004,6)
    m.obj('t',M('bark2')); shot('fg_trunk',(.2,0,5.4),3.4,11.0,100,elev=2,samples=16)
@asset
def fg_fence():
    ir=flat('irn',(.055,.055,.07),.5,metal=.7); rnd=random.Random(6); m=MB(); sp=[]
    for i in range(26):
        x=-2.45+.196*i
        if i in(9,10,17): continue
        ln=rnd.uniform(-2,2) if i not in(8,11,18) else rnd.choice([-1,1])*rnd.uniform(9,16); a=math.radians(ln); H=1.62 if i%2 else 1.45; t=V(x+math.sin(a)*H,0,math.cos(a)*H); m.tube([V(x,0,-.05),t],lambda u:.017,8); m.tube([t,t+V(0,0,.05),t+V(0,0,.10),t+V(0,0,.19)],lambda u:[.018,.042,.034,.002][min(3,int(u*3+.01))],8)
    for z in(.22,1.22): 
        m.tube([V(-2.5,0,z),V(-.72,0,z-.02)],lambda u:.022,8); m.tube([V(-.62,0,z-.14 if z>1 else z),V(.80,0,z)],lambda u:.022,8); m.tube([V(1.02,0,z),V(2.5,0,z)],lambda u:.022,8)
    m.obj('f',ir)
    for x in(-2.5,2.5): box((x,0,.95),(.42,.42,1.9),M('stone2'),(0,1.5 if x>0 else -2.5,0),.04); box((x,0,1.95),(.56,.56,.14),M('stone2'),bevel=.03)
    g=lib('grass_medium_02')
    for i in range(50): put(rnd.choice(g),(rnd.uniform(-2.6,2.6),rnd.uniform(-.25,.2),-.03),rnd.uniform(.7,1.5),rnd.random()*360)
    shot('fg_fence',(0,0,.95),5.8,2.5,130,elev=5,samples=16)
def cwheel(c,R_,n=10,y=0):
    w=wd(); m=MB(); m.tube([V(c[0]+math.cos(a)*R_,c[1],c[2]+math.sin(a)*R_) for a in [2*math.pi*i/44 for i in range(45)]],lambda u:.045,8); m.obj('rm',w); m=MB(); m.tube([V(c[0]+math.cos(a)*(R_+.035),c[1],c[2]+math.sin(a)*(R_+.035)) for a in [2*math.pi*i/44 for i in range(45)]],lambda u:.018,6); m.obj('tyre',M('iron'))
    for i in range(n): a=2*math.pi*i/n+.1; box((c[0]+math.cos(a)*R_/2,c[1],c[2]+math.sin(a)*R_/2),(R_,.045,.055),w,(0,-math.degrees(a),0),.008)
    q=blobm(c,.10,w); q.scale=(1,1.4,1)
@asset
def cart():
    w=wd(); pl=M('planks'); rnd=random.Random(3)
    for k in range(5): box((0,-.50+.25*k,.95),(2.6,.235,.05),pl,(0,rnd.uniform(-.6,.6),0),.008)
    for s in(-1,1):
        for z in(1.12,1.34,1.56): box((0,s*.62,z),(2.6+rnd.uniform(-.1,.1),.04,.15),pl,(s*-8,rnd.uniform(-1.5,1.5),0),.008)
        for x in(-1.2,-.4,.4,1.2): box((x,s*.66,1.30),(.07,.07,.80),w,(s*-8,0,0),.01)
        box((-1.95,s*.42,.80),(2.0,.08,.10),w,(0,-13,0),.01); box((0,s*.42,.88),(2.6,.08,.10),w,bevel=.01)
    box((1.32,0,1.25),(.05,1.2,.6),pl,bevel=.01); box((.25,0,.62),(.10,1.7,.10),w,bevel=.01); box((.25,0,.76),(.14,.9,.22),w,bevel=.01)
    cwheel((.25,-.82,.62),.60); cwheel((.25,.82,.62),.60); box((-1.15,0,.44),(.09,.09,.90),w,(0,6,0),.01)
    hay=flat('hay',(.24,.19,.10),.95); m=MB()
    for i in range(420): x=rnd.uniform(-1.2,1.2); y=rnd.uniform(-.5,.45); p=V(x,y,1.0+.42*(1-(x/1.3)**2)*rnd.random()); m.tube([p,p+V(rnd.uniform(-.25,.25),rnd.uniform(-.15,.15),rnd.uniform(-.02,.14))],lambda t:.007,3)
    m.obj('h',hay); shot('cart',(-.72,0,.85),5.0,2.1,140,elev=9,yaw=-10,samples=18)
@asset
def stairs_stone():
    st=M('stone2'); tr=pbr('mossy_rock',.7,(.74,.80,.95),.95,.5,1.2,moss=-.15); rnd=random.Random(3); yF=-.62
    for i in range(5):
        x0=.48*i; z1=.18*(i+1)
        for k in range(2): rb(rnd,(x0+.24+.01,-.31+.60*k,z1-.045),(.53,.60,.09),tr,(0,rnd.uniform(-.4,.4),rnd.uniform(-1,1)),.022)
        x=x0+.02; z=z1-.09-.045
        if i: box(((x0+2.4)/2+.02,0,z1-.09-.05),(2.4-x0-.03,1.14,.10),st,bevel=.012)
        else: box((1.21,0,.045),(2.38,1.14,.09),st,bevel=.012)
    for i in range(5):   # individual side blocks
        x=.48*i+.03; z=.18*i+.045
        while x<2.36: L_=min(rnd.uniform(.30,.52),2.39-x); rb(rnd,(x+L_/2,yF+.09,z),(L_-.014,.10,.168 if i else .09),st,(0,0,rnd.uniform(-1.2,1.2)),.016); x+=L_
    g=lib('grass_medium_02')
    for i in range(12): j=rnd.randrange(5); put(rnd.choice(g),(.48*j+.02,rnd.uniform(-.5,.5),.18*j),rnd.uniform(.3,.55),rnd.random()*360)
    shot('stairs_stone',(1.25,0,.42),3.0,1.5,150,elev=9,samples=18)
@asset
def arch_street():
    st=M('stone2'); A=arch_pts(3.3,2.5,16); A=[p for p in A]; W_,H_=6.0,6.6; c=(0,2.2); out=[]
    for x,z in A:
        dx,dz=x-c[0],z-c[1]
        if z<=0.001: out.append((math.copysign(W_/2,x),0)); continue
        t=min((W_/2)/abs(dx) if abs(dx)>1e-6 else 1e9,(H_-c[1])/dz if dz>1e-6 else 1e9); out.append((c[0]+dx*t,c[1]+dz*t))
    n=len(A); D=.55; v=[(x,-D,z) for x,z in A]+[(x,-D,z) for x,z in out]+[(x,D+1.2,z) for x,z in A]; f=[(i,i+1,n+i+1,n+i) for i in range(n-1)]+[(i+1,i,2*n+i,2*n+i+1) for i in range(n-1)]; mesh('wa',v,f,st)
    # corners fill + top
    for sx in(-1,1): mesh('cf',[(sx*W_/2,-D,H_),(sx*W_/2,-D,c[1]+.0),(0,-D,H_)],[(0,1,2)] if sx<0 else [(0,2,1)],st).location.y=.004
    arch_frame(3.3,2.5,-D-.06,0,st,.17); arch_frame(3.75,2.55,-D-.02,0,st,.10)
    for x in(-3,3): box((x-math.copysign(.45,x),-D-.18,1.3),(.95,.5,2.6),st,bevel=.05); box((x-math.copysign(.45,x),-D-.14,2.7),(1.1,.6,.2),st,bevel=.04)
    box((0,-.05,H_+.08),(6.4,1.4,.22),st,bevel=.04); box((0,-D-.05,5.6),(6.1,.2,.16),st,bevel=.03)
    for i in range(6): box((-2.55+1.02*i,-.2,H_+.5),(.62,.8,.7),st,(0,0,0),.04)
    ge=glow('lam',CAN,11); m=MB(); m.tube([V(0,-D-.1,4.75),V(0,-D-.5,4.80),V(0,-D-.55,4.55)],lambda u:.022,7); m.obj('hk',M('iron')); l=lib('wooden_lantern_01')[0]; q=put(l,(0,-D-.55,4.05),1.25); blobm((0,-D-.55,4.25),.06,ge)
    rnd=random.Random(2); r=lib('rock_moss_set_02')
    for i in range(10): s=rnd.choice([-1,1]); put(rnd.choice(r),(s*rnd.uniform(1.9,3.1),-D-.5,-.08),rnd.uniform(.15,.35),rnd.random()*360)
    shot('arch_street',(0,0,3.55),6.9,7.9,110,elev=6,samples=18)
@asset
def laundry_pole():
    w=wd(); m=MB()
    for x in(-2.4,2.4): m.tube([V(x,0,-.1),V(x+.03,0,1.4),V(x+(.08 if x<0 else -.10),0,2.85)],lambda t:.06*(1-.2*t),9); m.tube([V(x-.45,0,2.62),V(x+.45,0,2.66)],lambda t:.04,8)
    m.obj('p',w); rp=flat('rope',(.30,.26,.20),.95)
    for y,sg in((-.0,.34),(.02,.46)): m=MB(); m.tube([V(-2.75 if y==0 else -1.95,y,2.66)]+[V((-2.75 if y==0 else -1.95)+(4.7 if y==0 else 4.0)*i/20,y,2.66-sg*4*(i/20)*(1-i/20)) for i in range(1,21)],lambda t:.011,6); m.obj('r',rp)
    r=lib('rock_moss_set_02'); 
    for x in(-2.4,2.4): put(r[1],(x+.1,-.1,-.08),.25,30); put(r[3],(x-.15,-.05,-.06),.18,90)
    shot('laundry_pole',(0,0,1.45),6.0,3.3,130,elev=5,samples=16)
@asset
def corpse_sheet():
    '''real cloth simulation over a simple mannequin of spheres (nothing of it is visible)'''
    sh=cloth_blood('sheetb','rough_linen',1.1,(.60,.60,.66),1.0,.2,-.02,3.1,foc=(-.36,-.10,.42)); col=[]
    def ball(c,r): o=blobm(c,1,M('dark')); o.scale=r; o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=.012; o.collision.cloth_friction=25; col.append(o)
    ball((-.80,0,.125),(.125,.10,.12)); ball((-.42,0,.13),(.24,.22,.135)); ball((-.10,0,.115),(.24,.18,.115))
    for s,kn in((-1,.10),(1,.30)):
        P_=[V(.08,s*.09,.10),V(.44,s*.12,kn),V(.82,s*.11,.07)]
        for a,b in((0,1),(1,2)):
            for q in range(5): p=P_[a].lerp(P_[b],q/5); ball(p,(.10,.08,.08))
        ball((.90,s*.11,.13),(.05,.05,.13))
        for q in range(5): ball((-.55+.14*q,s*(.27+.02*q),.055),(.09,.05,.05))
    g=box((0,0,-.05),(6,6,.1),M('dark'),bevel=0); g.modifiers.new('c','COLLISION'); g.collision.thickness_outer=.01; g.collision.cloth_friction=30; col.append(g)
    nx,ny=150,84; LX,LY=2.30,1.30; v=[(-LX/2+LX*i/nx+.03,-LY/2+LY*j/ny,.40+.02*noise.noise(V(i*.05,j*.05,1))) for i in range(nx+1) for j in range(ny+1)]; f=[(a,a+ny+1,a+ny+2,a+1) for i in range(nx) for j in range(ny) for a in [i*(ny+1)+j]]
    c=mesh('cl',v,f,sh,True); m=c.modifiers.new('cl','CLOTH'); q=m.settings; q.quality=6; q.mass=.3; q.tension_stiffness=12; q.compression_stiffness=12; q.bending_stiffness=.25; q.air_damping=1.5; m.collision_settings.distance_min=.008; m.collision_settings.collision_quality=3
    s=bpy.context.scene; s.frame_end=70
    for fr in range(1,56): s.frame_set(fr)
    ev=c.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=bpy.data.meshes.new_from_object(ev); o=bpy.data.objects.new('sheet',me); bpy.context.collection.objects.link(o)
    for x in col+[c]: bpy.data.objects.remove(x)
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); zs=[p.co.z for p in me.vertices]; print('CLOTH z',min(zs),max(zs))
    sm=o.modifiers.new('so','SOLIDIFY'); sm.thickness=.006
    b=flat('bl',(.075,.003,.004),.12,spec=.8); n=60; mesh('pool',[(-.35+math.cos(a)*.62*(1+.30*noise.noise(V(math.cos(a)*1.7,math.sin(a)*1.7,2))),-.52+math.sin(a)*.30*(1+.4*noise.noise(V(math.cos(a)*2,math.sin(a)*2,5))),.004) for a in [2*math.pi*k/n for k in range(n)]],[tuple(range(n))],b)
    shot('corpse_sheet',(0,-.1,.16),2.8,1.1,155,elev=16,samples=20)
@asset
def sign_inn():
    ir=M('iron'); w=dkw(); br=M('brass'); m=MB(); m.tube([V(0,0,0),V(1.5,0,0)],lambda t:.024,8); m.tube([V(.02,0,-.55),V(.35,0,-.42),V(.62,0,-.02)],lambda t:.018,8); m.tube([V(1.5+.10*math.sin(a)*(1-a/9),0,.10-.10*math.cos(a)*(1-a/9)) for a in [i*.4 for i in range(17)]],lambda t:.016,7)
    for x in(.62,1.28): m.tube([V(x,0,0),V(x,0,-.16)],lambda t:.010,6)
    m.obj('i',ir); box((0,0,-.25),(.05,.12,.85),ir,bevel=.01)
    o=lathe2([(0,-.03),(.48,-.03),(.50,.0),(.48,.03),(0,.03)],w,40); o.rotation_euler=(math.radians(90),0,0); o.location=(.95,0,-.66); m=MB(); m.tube([V(.95+math.cos(a)*.49,-.02,-.66+math.sin(a)*.49) for a in [2*math.pi*i/50 for i in range(51)]],lambda t:.022,7); m.obj('rm',ir)
    S=[(math.cos(a)*.34,math.sin(a)*.34) for a in [math.radians(-125+250*i/40) for i in range(41)]]; a0=math.radians(125); cx=-.17; r2=math.hypot(S[-1][0]-cx,S[-1][1]); t0=math.atan2(S[-1][1],S[-1][0]-cx); I=[(cx+math.cos(t)*r2,math.sin(t)*r2) for t in [t0-2*t0*i/30 for i in range(1,30)]]; mesh('cr',[(.95-x,-.05,-.66+z) for x,z in S+I],[tuple(range(len(S+I)))],flat('mo',(.80,.66,.36),.25,metal=.9))
    shot('sign_inn',(.78,0,-.52),2.2,1.7,160,elev=3,samples=20)
@asset
def rubble():
    r=lib('rock_moss_set_02'); st=M('stone2'); rnd=random.Random(5)
    for i in range(16): x=max(-1.05,min(1.05,rnd.gauss(0,.65))); put(rnd.choice(r),(x,rnd.uniform(-.4,.4),-.08),rnd.uniform(.18,.42)*(1.2-abs(x)*.3),rnd.random()*360)
    for i in range(20): x=max(-1.2,min(1.2,rnd.gauss(0,.7))); box((x,rnd.uniform(-.55,.4),.08+max(0,.45-abs(x)*.4)*rnd.random()),(rnd.uniform(.2,.38),.2,.16),st,(rnd.uniform(-40,40),rnd.uniform(-40,40),rnd.uniform(0,180)),.025)
    for a in(24,-38): box((rnd.uniform(-.4,.4),-.1,.55),(1.9,.13,.13),wd(),(0,a,10),.015)
    shot('rubble',(0,0,.5),3.6,1.6,140,elev=9,samples=18)
@asset
def chains():
    ir=flat('irn',(.10,.095,.10),.42,metal=.85); m=MB(); rnd=random.Random(2)
    for x,L in((-.34,2.45),(-.02,1.75),(.33,2.15)):
        n=int(L/.105)
        for i in range(n):
            z=-.05-.105*i; a=(i%2)*math.pi/2+.25; xx=x+.02*math.sin(i*.2)
            m.tube([V(xx+math.cos(t)*.034*math.cos(a),math.cos(t)*.034*math.sin(a),z+math.sin(t)*.068) for t in [2*math.pi*k/14 for k in range(15)]],lambda u:.0115,6)
        z=-.05-.105*n; m.tube([V(x,0,z+.04),V(x+.02,0,z-.10),V(x+.10,-.02,z-.17),V(x+.15,-.02,z-.08),V(x+.145,-.02,z-.02)],lambda t:.017*(1-t*.75),8)
    m.obj('c',ir); shot('chains',(.03,0,-1.32),1.4,2.75,150,elev=0,samples=20)
def gobo():
    import cv2,numpy as np
    N=1024; acc=np.zeros((N,N),np.float32); r=np.random.RandomState(7); T=[cv2.imread(f'env/tree_{c}_c.png',-1)[...,3].astype(np.float32)/255 for c in 'abcde']
    def stamp(a,x,y): 
        h,w=a.shape; ys=(np.arange(h)+y)%N; xs=(np.arange(w)+x)%N; tmp=np.zeros((N,N),np.float32)
        for y0 in range(0,h,N):
            for x0 in range(0,w,N): s=a[y0:y0+N,x0:x0+N]; g=np.ix_(ys[y0:y0+N],xs[x0:x0+N]); tmp[g]=np.maximum(tmp[g],s)
        np.maximum(acc,tmp,out=acc)
    for i in range(40):
        a=T[i%5]; h=int(a.shape[0]*.80); a=a[:h]; k=r.uniform(.45,.95); ang=r.uniform(0,360); hh,ww=a.shape; D=int(math.hypot(hh,ww)*k)+4; M_=cv2.getRotationMatrix2D((ww/2,hh/2),ang,k); M_[0,2]+=D/2-ww/2; M_[1,2]+=D/2-hh/2; b=cv2.warpAffine(a,M_,(D,D),flags=cv2.INTER_AREA); stamp(b,r.randint(N),r.randint(N))
        if (acc>.35).mean()>.36: break
    a=np.tile(acc,(3,3)); a=cv2.GaussianBlur(np.clip(a*1.5,0,1),(0,0),2.2)[N:2*N,N:2*N]; soft=cv2.GaussianBlur(np.tile(acc,(3,3)),(0,0),9)[N:2*N,N:2*N]; a=np.clip(a*.85+soft*.35,0,1); cv2.imwrite('/home/claude/game/tex/gobo.png',(a*255).astype(np.uint8)); print('GOBO',i,(a>.5).mean())
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:]
    for n in (list(R2) if a==['all'] else a):
        if n=='gobo': gobo(); continue
        if a==['all'] and os.path.exists(W+f'env/{n}.json'): continue
        try: reset(); R2[n]()
        except Exception: import traceback; print('FAIL',n,traceback.format_exc()[-700:],flush=True)
