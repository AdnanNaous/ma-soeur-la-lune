from rlib import *
import json
PPM=150
HIDE=None
HD=dict(weeper=(.2,1.3),crawler=None,margaux=(.62,1.20),watchman=(.35,1.0),bastien=(.55,9),corbeau=(.2,1.1),elodie=(.25,1.2),shade=(.3,1.2),keeper=None)
def vg(o,name): return o.vertex_groups.get(name) or o.vertex_groups.new(name=name)
def fabric(name,tex,scale,tint,val=1,sat=.6,moss=0): return pbr(tex,scale,tint,val,sat,1.0,name=name)
def ring_mesh(name,rings,weights,mat,arm,n=28,close=False,thick=0.012,folds=0,seed=0,smooth=True):
    """rings: list of (cx,cy,z,rx,ry); weights: fn(t,ang,x,y,z)->{bone:w}"""
    v=[];f=[];R=len(rings); rnd=random.Random(seed); ph=[rnd.random()*6 for _ in range(4)]
    for i,(cx,cy,z,rx,ry) in enumerate(rings):
        t=i/(R-1)
        for k in range(n):
            a=2*math.pi*k/n
            w=1+folds*t*(math.sin(a*7+ph[0])*.6+math.sin(a*11+ph[1])*.4)
            v.append((cx+math.cos(a)*rx*w,cy+math.sin(a)*ry*w,z+folds*.25*t*math.sin(a*5+ph[2])*.3))
    for i in range(R-1):
        for k in range(n):
            a=i*n+k;b=i*n+(k+1)%n; f.append((a,b,b+n,a+n))
    o=mesh(name,v,f,mat,smooth)
    for i in range(R):
        for k in range(n):
            idx=i*n+k; ws=weights(i/(R-1),2*math.pi*k/n,*v[idx]); s=sum(ws.values())
            for b,w in ws.items():
                if w>0: vg(o,b).add([idx],w/s,'REPLACE')
    if thick:
        m=o.modifiers.new('s','SOLIDIFY'); m.thickness=thick
    m=o.modifiers.new('a','ARMATURE'); m.object=arm
    m=o.modifiers.new('ss','SUBSURF'); m.levels=1; m.render_levels=1
    o.parent=arm; return o
def weld(o,d=.0012):
    import bmesh
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=d); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for f in bm.faces: f.smooth=True
    for _ in range(2): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.4,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    bm.to_mesh(o.data); bm.free(); return o
def rigid(o,bone,arm):
    vg(o,bone).add(list(range(len(o.data.vertices))),1,'REPLACE')
    m=o.modifiers.new('a','ARMATURE'); m.object=arm; o.parent=arm; return o
def blob(name,c,r,mat,seg=20,sq=None,rot=None,noise=0,seed=0):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=seg//2+2,radius=1)
    rnd=random.Random(seed)
    for v in bm.verts:
        p=v.co.copy()
        if sq: p=sq(p)
        if noise: p*=1+noise*mathutils.noise.noise(p*2.3+Vector((seed,0,0)))
        p=Vector((p.x*r[0],p.y*r[1],p.z*r[2]))
        if rot: p.rotate(mathutils.Euler([math.radians(a) for a in rot]))
        v.co=p+Vector(c)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); me.materials.append(mat)
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); return o
def tube(name,pts,rad,mat,n=8):
    """tapered tube along points"""
    v=[];f=[]; P=[Vector(p) for p in pts]; up=Vector((0,0,1))
    for i,p in enumerate(P):
        d=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); s=d.cross(up); s=s.normalized() if s.length>1e-3 else Vector((1,0,0)); u=s.cross(d)
        r=rad(i/(len(P)-1)) if callable(rad) else rad
        for k in range(n):
            a=2*math.pi*k/n; v.append(p+s*math.cos(a)*r+u*math.sin(a)*r)
    for i in range(len(P)-1):
        for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    f.append(tuple(range(n))[::-1]); f.append(tuple(range((len(P)-1)*n,len(P)*n)))
    return mesh(name,v,f,mat,True)
def load_body():
    bpy.ops.import_scene.gltf(filepath='q/Mannequin_F.glb')
    for n in ['Icosphere']: 
        if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n])
    m=bpy.data.objects['Mannequin_F']; a=bpy.data.objects['Armature']
    for ac in list(bpy.data.actions): bpy.data.actions.remove(ac)
    for f in ['UAL1_Standard','UAL2_Standard']:
        before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'q/{f}.glb')
        for o in [o for o in bpy.data.objects if o not in before]: bpy.data.objects.remove(o)
    for ac in bpy.data.actions: ac.use_fake_user=True
    return m,a
def regions(m,a,mats):
    """assign materials per dominant bone. mats: fn(bone,co)->material"""
    names=[g.name for g in m.vertex_groups]; dom=[]
    for v in m.data.vertices:
        g=max(v.groups,key=lambda g:g.weight) if v.groups else None; dom.append(names[g.group] if g else 'pelvis')
    m.data.materials.clear(); idx={}
    for p in m.data.polygons:
        c=sum((m.data.vertices[i].co for i in p.vertices),Vector())/len(p.vertices)
        b=max(set(dom[i] for i in p.vertices),key=[dom[i] for i in p.vertices].count); mt=mats(b,c)
        if mt.name not in idx: idx[mt.name]=len(idx); m.data.materials.append(mt)
        p.material_index=idx[mt.name]; p.use_smooth=True
    # hide body faces covered by garments
    import bmesh
    if HIDE:
        bm=bmesh.new(); bm.from_mesh(m.data); bm.verts.ensure_lookup_table(); kill=[]
        for f in bm.faces:
            c=f.calc_center_median(); b=dom[f.verts[0].index]
            if b in('pelvis','thigh_l','thigh_r') and c.z>HIDE[0]: kill.append(f)
            elif b in('spine_03','spine_02') and c.z>HIDE[1]: kill.append(f)
        bmesh.ops.delete(bm,geom=kill,context='FACES_ONLY'); bm.to_mesh(m.data); bm.free()
def skirt(arm,mat,z0,z1,r0,r1,front=0,folds=.06,seed=1,ellip=.8,name='skirt',rings=9,follow=.9):
    R=[]
    for i in range(rings):
        t=i/(rings-1); r=r0+(r1-r0)*(t**.62); R.append((0,.03+t*.02,z0+(z1-z0)*t,r,r*(ellip+.12*(1-t))))
    def w(t,ang,x,y,z):
        s=max(0,min(1,.5+x/(.16)))      # +x = left
        k=min(1,t*1.25)*follow; d={'pelvis':1-k*.92}
        low=max(0,min(1,(.56-z)/.18))
        d['thigh_l']=k*s*(1-low*.55); d['thigh_r']=k*(1-s)*(1-low*.55)
        d['calf_l']=k*s*low*.55; d['calf_r']=k*(1-s)*low*.55
        return d
    return ring_mesh(name,R,w,mat,arm,n=36,folds=folds,seed=seed,thick=.014)
def capelet(arm,mat,z0=1.50,z1=1.12,r0=.075,r1=.27,folds=.05,seed=3,ell=.72,name='cape',armw=.55,rings=8):
    R=[]
    for i in range(rings):
        t=i/(rings-1); r=r0+(r1-r0)*(math.sin(t*math.pi/2)**.8); R.append((0,-.005,z0+(z1-z0)*(t**1.35),r,max(.085,r*ell,.165*min(1,t*2.4))))
    def w(t,ang,x,y,z):
        k=max(0,min(1,(abs(x)-.10)/.14))*armw*min(1,t*1.6)
        d={'spine_03':(1-k)*(1-.35*t),'spine_02':(1-k)*.35*t}
        if t<.12: d['neck_01']=.8
        d['upperarm_l' if x>0 else 'upperarm_r']=k
        return d
    return ring_mesh(name,R,w,mat,arm,n=36,folds=folds,seed=seed,thick=.014)
def skin(): 
    m=flat('skin',(.72,.60,.58),.55); return m
HAIR=(.60,.64,.74)
def hair_cap(arm,m,mat,front=.02,vol=1.10,name='haircap',low=1.60):
    """shell from head verts"""
    gi=m.vertex_groups['Head'].index; vs=[v for v in m.data.vertices if any(g.group==gi and g.weight>.5 for g in v.groups)]
    c=Vector((0,-.03,1.69)); keep={}
    def ok(p): 
        q=p-c; hl=.055+.02*math.sin(p.x*40)     # hairline
        return (p.z>low and p.y>-.045) or (p.z>1.735+abs(p.x)*-.35 and p.y>-.2)
    V=[];
    for v in vs:
        if ok(v.co):
            q=v.co-c; n=q.normalized(); keep[v.index]=len(V); V.append(c+q*vol+Vector((0,.01,.012)))
    F=[tuple(keep[i] for i in p.vertices) for p in m.data.polygons if all(i in keep for i in p.vertices)]
    o=weld(mesh(name,V,F,mat,True)); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.02; md.offset=0; md=o.modifiers.new('ss','SUBSURF'); md.levels=1; md.render_levels=1; return rigid(o,'Head',arm)
def lock(arm,pts,r,mat,bone='Head',i=[0]):
    i[0]+=1; o=tube(f'lock{i[0]}',pts,lambda t:r*(1-t)**.6*(.55+.9*math.sin(min(1,t*2.2)*math.pi/2))+.0015,mat,7); m=o.modifiers.new('ss','SUBSURF'); m.levels=1;m.render_levels=1; return rigid(o,bone,arm)
def eyes(arm,col=(.05,.07,.12),glow=None,y=-.142,z=1.688,dx=.034,s=(.017,.012,.012)):
    mt=flat('eye'+str(col),col,.2,glow,3) if glow else flat('eye'+str(col),col,.15)
    for sx in (-1,1): rigid(blob('eye',(sx*dx,y,z),s,mt,12),'Head',arm)
def mask(arm,m,mat,holes=True,name='mask',yo=.018):
    gi=m.vertex_groups['Head'].index; keep={};V=[]; c=Vector((0,-.02,1.68))
    for v in m.data.vertices:
        if any(g.group==gi and g.weight>.5 for g in v.groups):
            p=v.co
            if p.y<-.055 and 1.575<p.z<1.79:
                keep[v.index]=len(V); V.append(p+Vector((p.x*.10,-yo,0)))
    F=[tuple(keep[i] for i in p.vertices) for p in m.data.polygons if all(i in keep for i in p.vertices)]
    o=weld(mesh(name,V,F,mat,True)); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.014; md=o.modifiers.new('ss','SUBSURF'); md.levels=1; md.render_levels=1; rigid(o,'Head',arm)
    if holes:
        k=flat('hole',(.004,.004,.008),.9)
        for sx in (-1,1): rigid(blob('eh',(sx*.036,-.158,1.693),(.021,.014,.0105),k,14,rot=(0,sx*14,0)),'Head',arm)
def lathe(name,prof,mat,arm,bone,c=(0,0,0),n=32,tilt=0):
    v=[];f=[]
    for r,z in prof:
        for k in range(n):
            a=2*math.pi*k/n; p=Vector((math.cos(a)*r,math.sin(a)*r*1.12,z)); p.rotate(mathutils.Euler((math.radians(tilt),0,0))); v.append(p+Vector(c))
    for i in range(len(prof)-1):
        for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    o=mesh(name,v,f,mat,True); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.008; return rigid(o,bone,arm)
def belt(arm,z,r,mat,bone='pelvis',h=.045,ell=.8,name='belt'):
    R=[(0,.015,z+h/2,r*.985,r*ell*.985),(0,.015,z+h/2*.6,r*1.03,r*ell*1.03),(0,.015,z-h/2*.6,r*1.03,r*ell*1.03),(0,.015,z-h/2,r*.985,r*ell*.985)]
    return ring_mesh(name,R,lambda *a:{bone:1},mat,arm,thick=.01)
def cuff(arm,bone,p0,p1,r,mat,name='cuff'):
    P0=Vector(p0);P1=Vector(p1); o=tube(name,[P0.lerp(P1,t/4) for t in range(5)],lambda t:r*(1+.12*math.sin(t*math.pi)),mat,14); return rigid(o,bone,arm)
# -------------------------------------------------------------------
def margaux(m,a):
    coat=fabric('coat','poly_wool_herringbone',7,(.20,.25,.46),1.25,.25); dress=fabric('dress','velour_velvet',6,(.13,.16,.34),1.3,.2)
    boot=fabric('boot','brown_leather',5,(.42,.34,.34),.8,.5); leg=flat('leg',(.055,.06,.10),.8); sk=skin(); hr=flat('hair',HAIR,.38,spec=.6)
    trim=flat('trim',(.52,.56,.66),.4,metal=.6)
    def mt(b,c):
        if b in('Head','neck_01') or b.startswith(('hand','index','middle','ring','pinky','thumb')): return sk
        if b.startswith(('foot','ball','calf')): return boot if c.z<.42 else leg
        if b.startswith('thigh'): return leg
        return coat
    regions(m,a,mt)
    skirt(a,coat,1.06,.50,.135,.30,folds=.075); skirt(a,dress,1.0,.42,.12,.25,folds=.09,seed=5,name='under')
    capelet(a,coat,1.475,1.10,.07,.255); 
    # hood resting on back + collar
    hd=blob('hood',(0,.085,1.475),(.135,.10,.085),coat,noise=.25,rot=(-28,0,0)); rigid(hd,'spine_03',a)
    belt(a,1.045,.132,boot); rigid(blob('buckle',(0,-.105,1.045),(.02,.012,.024),trim),'pelvis',a)
    for sx,s in((1,'l'),(-1,'r')):
        cuff(a,'calf_'+s,(sx*.089,.012,.43),(sx*.089,.006,.36),.073,boot); cuff(a,'lowerarm_'+s,(sx*.56,.066,1.441),(sx*.63,.066,1.441),.045,coat)
    for i in range(4): rigid(blob('btn',(0,-.128+.006*i,1.34-.07*i),(.009,.006,.009),trim,8),'spine_02' if i>1 else 'spine_03',a)
    hair_cap(a,m,hr,vol=1.12); eyes(a)
    # bangs & side locks
    L=[((-.02,-.10,1.80),(-.055,-.155,1.765),(-.075,-.150,1.70),(-.082,-.135,1.63)),((.02,-.10,1.80),(.05,-.158,1.77),(.072,-.153,1.715),(.085,-.135,1.64)),
       ((0,-.11,1.80),(-.02,-.163,1.77),(-.03,-.164,1.735),(-.045,-.158,1.70)),((-.05,-.06,1.79),(-.092,-.09,1.73),(-.102,-.08,1.64),(-.10,-.075,1.54)),((.05,-.06,1.79),(.092,-.09,1.73),(.102,-.08,1.64),(.10,-.075,1.54)),
       ((-.05,.03,1.78),(-.10,.03,1.70),(-.10,.045,1.60),(-.085,.05,1.48)),((.05,.03,1.78),(.10,.03,1.70),(.10,.045,1.60),(.085,.05,1.48)),
       ((0,.08,1.77),(-.03,.12,1.70),(-.03,.125,1.60),(-.02,.13,1.46)),((.02,.08,1.77),(.05,.115,1.70),(.05,.12,1.60),(.04,.125,1.46))]
    for p in L:
        q=[]
        P=[Vector(x) for x in p]
        for i in range(13):
            t=i/12; u=1-t; q.append(P[0]*u**3+P[1]*3*u*u*t+P[2]*3*u*t*t+P[3]*t**3)
        lock(a,q,.026,hr)
    rnd=random.Random(3)
    for k in range(20):
        an=math.pi*(-.15+1.3*k/19); x=math.cos(an); y=math.sin(an); P=[Vector((x*.02,.0+y*.02,1.825)),Vector((x*.098,-.015+y*.105,1.80)),Vector((x*.112,-.01+y*.118,1.70)),Vector((x*.10+rnd.uniform(-.012,.012),.0+y*.115,1.60-rnd.random()*.08))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/12 for i in range(13)]],.021,hr)
def watchman(m,a):
    coat=fabric('wcoat','poly_wool_herringbone',7,(.15,.16,.22),1.1,.2); cape=fabric('wcape','velour_velvet',5,(.12,.13,.20),1.2,.2); boot=fabric('boot','brown_leather',5,(.3,.28,.3),.7,.4)
    por=flat('porcelain',(.80,.83,.88),.22,spec=.7); wh=flat('scarfw',(.62,.64,.68),.8); hatm=fabric('hat','poly_wool_herringbone',9,(.10,.11,.15),1,.2); brass=flat('brass',(.55,.38,.14),.3,metal=.9); glove=flat('glove',(.05,.05,.07),.6)
    def mt(b,c):
        if b=='Head': return flat('dark',(.02,.02,.03),.8)
        if b.startswith(('hand','index','middle','ring','pinky','thumb')): return glove
        if b.startswith(('foot','ball')) or (b.startswith('calf') and c.z<.4): return boot
        return coat
    regions(m,a,mt); skirt(a,coat,1.05,.26,.14,.33,folds=.05); capelet(a,cape,1.50,.82,.08,.33,folds=.06,name='bigcape',armw=.45); mask(a,m,por)
    rigid(blob('sc',(0,-.02,1.515),(.095,.10,.05),wh,noise=.3),'neck_01',a)
    lathe('hat',[(.0,.17),(.085,.17),(.10,.15),(.103,.03),(.115,.012),(.20,-.004),(.212,.0),(.20,.006)],hatm,a,'Head',(0,-.02,1.765),tilt=6)
    hw=flat('whair',(.7,.72,.76),.6)
    for sx in(-1,1):
        for k in range(4):
            y=-.03+k*.03; P=[Vector((sx*.085,y,1.76)),Vector((sx*.115,y,1.70)),Vector((sx*.11,y+.01,1.63)),Vector((sx*(.12+.01*k),y,1.57))]
            lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/10 for i in range(11)]],.018,hw)
def bastien(m,a):
    coat=fabric('bcoat','denim_fabric',5,(.20,.40,.42),1.0,.5); scarf=fabric('bsc','knitted_fleece',6,(.62,.42,.18),.9,.8); boot=fabric('boot','brown_leather',5,(.45,.34,.28),.8,.6)
    por=flat('porcelain',(.80,.83,.88),.22,spec=.7); hatm=fabric('hat','poly_wool_herringbone',9,(.14,.20,.24),1,.3); leg=flat('leg',(.07,.07,.09),.8); sk=skin()
    def mt(b,c):
        if b=='Head': return flat('dhair',(.05,.035,.03),.6)
        if b.startswith(('hand','index','middle','ring','pinky','thumb')): return sk
        if b.startswith(('foot','ball')) or (b.startswith('calf') and c.z<.38): return boot
        if b.startswith(('thigh','calf')): return leg
        return coat
    regions(m,a,mt); skirt(a,coat,1.07,.42,.14,.27,folds=.05); mask(a,m,por); belt(a,1.03,.135,boot)
    R=[(0,.0,1.55,.075,.085),(0,.0,1.53,.105,.115),(0,.0,1.49,.115,.125),(0,.005,1.46,.09,.10)]; ring_mesh('scarf',R,lambda *x:{'neck_01':.5,'spine_03':.5},scarf,a,folds=.05)
    lathe('tophat',[(0,.30),(.098,.305),(.105,.28),(.088,.15),(.094,.03),(.105,.008),(.175,-.006),(.182,0),(.172,.006)],hatm,a,'Head',(.01,-.015,1.77),tilt=8)
    band=flat('band',(.55,.38,.14),.5); lathe('hband',[(.0915,.075),(.0925,.10),(.0915,.075)],band,a,'Head',(.01,-.015,1.77),tilt=8)
    tear=flat('tear',(.10,.22,.42),.3); rigid(blob('tr',(.037,-.166,1.655),(.006,.006,.016),tear,10),'Head',a)
    for k in range(5):
        x=-.07+k*.035; P=[Vector((x*1.1,.05,1.75)),Vector((x*1.5,.11,1.70)),Vector((x*1.6,.11,1.62)),Vector((x*1.7,.12,1.56))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/10 for i in range(11)]],.022,flat('dhair',(.05,.035,.03),.6))
def corbeau(m,a):
    fea=flat('feather',(.028,.032,.055),.32,spec=.8); robe=fabric('robe','rough_linen',4,(.26,.20,.30),.8,.4); por=flat('porcelain',(.80,.83,.88),.22,spec=.7); sk=skin(); gh=flat('ghair',(.42,.43,.48),.6); sil=flat('trim',(.6,.63,.7),.3,metal=.8)
    def mt(b,c):
        if b in('Head','neck_01') or b.startswith(('hand','index','middle','ring','pinky','thumb')): return sk
        return robe
    regions(m,a,mt); skirt(a,robe,1.05,.05,.14,.38,folds=.07); capelet(a,fea,1.52,1.0,.08,.32,folds=.08,armw=.5)
    rnd=random.Random(4)
    for row in range(7):
        z=1.46-row*.075; r=.12+.20*math.sin((row+1)/7*1.5)
        for k in range(22):
            an=2*math.pi*(k+.5*(row%2))/22+rnd.uniform(-.06,.06); x=math.cos(an)*r; y=.025+math.sin(an)*r*.74
            d=Vector((math.cos(an)*.05,math.sin(an)*.04,-.13-rnd.random()*.04)); s=Vector((-math.sin(an),math.cos(an),0))*.030; p=Vector((x,y,z)); n=Vector((math.cos(an),math.sin(an),0))*.012
            o=mesh('f',[p-s*.4,p+s*.4,p+d*.55+s+n,p+d+n*2,p+d*.55-s+n],[(0,1,2,3,4)],fea,True); side='upperarm_l' if x>0 else 'upperarm_r'; kk=max(0,min(1,(abs(x)-.12)/.14))*.5
            vg(o,'spine_03').add(range(5),1-kk,'REPLACE'); vg(o,side).add(range(5),kk,'REPLACE'); md=o.modifiers.new('a','ARMATURE'); md.object=a; o.parent=a
    # beak half-mask
    mask(a,m,por,yo=.014); 
    bk=tube('beak',[Vector((0,-.145,1.665)),Vector((0,-.21,1.655)),Vector((0,-.265,1.625)),Vector((0,-.295,1.575))],lambda t:.036*(1-t)**.8+.002,por,12); rigid(bk,'Head',a)
    hair_cap(a,m,gh,vol=1.10)
    for sx in(-1,1):
        q=[Vector((sx*(.09+.012*math.sin(i*.9)),-.05-.004*i,1.70-.035*i)) for i in range(15)]; o=tube('braid',q,lambda t:.018*(1+.25*math.sin(t*40))*(1-.4*t),gh,8); rigid(o,'neck_01',a); rigid(blob('bell',q[-1],(.014,.014,.016),sil,10),'neck_01',a)
def elodie(m,a):
    dr=fabric('edress','rough_linen',4,(.86,.90,1.0),1.5,.15); sh=fabric('eshawl','knitted_fleece',5,(.36,.42,.60),.9,.3); hr=flat('ehair',(.030,.030,.045),.35,spec=.6); sk=skin(); rib=flat('ribbon',(.25,.45,.85),.4); boot=flat('boot2',(.10,.09,.11),.6)
    def mt(b,c):
        if b in('Head','neck_01') or b.startswith(('hand','index','middle','ring','pinky','thumb')): return sk
        if b.startswith(('foot','ball')): return boot
        return dr
    regions(m,a,mt); skirt(a,dr,1.07,.14,.13,.33,folds=.08); capelet(a,sh,1.49,1.10,.075,.27); belt(a,1.05,.125,rib)
    hair_cap(a,m,hr,vol=1.12); eyes(a)
    rnd=random.Random(2)
    for k in range(16):
        an=math.pi*(-.08+1.16*k/15); x=math.cos(an)*.092; y=-.01+math.sin(an)*.10; L=.17+rnd.random()*.05
        P=[Vector((x*.6,y*.6,1.79)),Vector((x*1.15,y*1.12,1.74)),Vector((x*1.22,y*1.2,1.66)),Vector((x*(1.05+rnd.random()*.3),y*1.1,1.76-L-.06))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/10 for i in range(11)]],.026,hr)
    for sx in(-1,1):
        P=[Vector((sx*.01,-.11,1.80)),Vector((sx*.05,-.158,1.77)),Vector((sx*.078,-.15,1.71)),Vector((sx*.088,-.13,1.65))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/10 for i in range(11)]],.024,hr)
    for sx in(-1,1): rigid(blob('bow',(sx*.04,.125,1.70),(.045,.012,.026),rib,12,rot=(0,sx*-20,0)),'Head',a); rigid(tube('rt',[Vector((sx*.01,.13,1.69)),Vector((sx*.03,.15,1.62)),Vector((sx*.035,.14,1.54))],.009,rib,6),'Head',a)
def shade(m,a):
    bk=flat('blk',(.012,.013,.022),.75); por=flat('porcelain',(.80,.83,.88),.25,spec=.6)
    regions(m,a,lambda b,c:bk); skirt(a,bk,1.05,.15,.13,.27,folds=.16,seed=8); capelet(a,bk,1.5,1.08,.08,.22,folds=.2,seed=9); mask(a,m,por)
    cr=flat('crack',(.02,.02,.03),.9)
    q=[(0.0,-.170,1.785),(.012,-.176,1.74),(-.004,-.178,1.70),(.010,-.176,1.66),(.0,-.168,1.62)]; rigid(tube('ck',q,.0028,cr,5),'Head',a); blood_mask(a,2,6)
    # tendrils of hair
    rnd=random.Random(5)
    for k in range(18):
        an=2*math.pi*k/18; x=math.cos(an)*.07; y=math.sin(an)*.075-.01
        if y<-.05: continue
        L=.35+rnd.random()*.35; P=[Vector((x,y,1.78)),Vector((x*1.6,y*1.6,1.72)),Vector((x*1.6,y*1.6,1.55)),Vector((x*2+rnd.uniform(-.05,.05),y*1.9,1.75-L))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/12 for i in range(13)]],.022,bk)
def blood_mat(): return flat('blood',(.20,.004,.006),.18,spec=.9)
def blood_mask(a,seed=1,n=7):
    b=blood_mat(); rnd=random.Random(seed)
    for sx in(-1,1):
        for k in range(3):
            x=sx*(.030+.008*k+rnd.uniform(-.004,.004)); L=rnd.uniform(.05,.115); q=[Vector((x+rnd.uniform(-.004,.004)*i*.3,-.165+.0045*i+(.0 if i<4 else .003*(i-4)),1.685-L*i/7)) for i in range(8)]
            rigid(tube('bt',q,lambda t:.0052*(1-t*.55),b,6),'Head',a)
    for k in range(n): rigid(blob('bs',(rnd.uniform(-.06,.06),-.158+rnd.uniform(0,.01),rnd.uniform(1.61,1.77)),(rnd.uniform(.004,.013),.004,rnd.uniform(.004,.012)),b,8),'Head',a)
def bloody_cloth(name,tex,scale,tint,val,sat,amount):
    m=fabric(name,tex,scale,tint,val,sat); n=m.node_tree.nodes; l=m.node_tree.links; p=n['Principled BSDF']; src=p.inputs['Base Color'].links[0].from_socket
    tc=n.new('ShaderNodeTexCoord'); ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=3.1; ns.inputs['Detail'].default_value=9; l.new(tc.outputs['Object'],ns.inputs[0]); cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.62-amount; cr.color_ramp.elements[1].position=.67-amount; l.new(ns.outputs[0],cr.inputs[0])
    mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; l.new(cr.outputs[0],mx.inputs[0]); l.new(src,mx.inputs[6]); mx.inputs[7].default_value=(.17,.006,.008,1); l.new(mx.outputs[2],p.inputs['Base Color']); return m
def weeper(m,a):
    dr=bloody_cloth('wdress','rough_linen',4,(.86,.84,.86),1.35,.2,.10); hr=flat('ehair',(.018,.018,.026),.3,spec=.7); por=flat('porcelain',(.80,.83,.88),.22,spec=.7); sk=flat('dskin',(.42,.42,.46),.5); bl=blood_mat()
    def mt(b,c):
        if b.startswith(('hand','index','middle','ring','pinky','thumb')): return bl
        if b in('Head','neck_01') or b.startswith('lowerarm'): return sk
        return dr
    regions(m,a,mt); skirt(a,dr,1.07,.02,.13,.36,folds=.13,seed=4); capelet(a,dr,1.48,1.22,.07,.22,folds=.1); mask(a,m,por); blood_mask(a,3,10); hair_cap(a,m,hr,vol=1.12)
    rnd=random.Random(8)
    for k in range(34):
        an=math.pi*(-.20+1.40*k/33); x=math.cos(an)*.094; y=-.012+math.sin(an)*.102; L=.55+rnd.random()*.35
        P=[Vector((x*.4,y*.4,1.81)),Vector((x*1.2,y*1.2,1.77)),Vector((x*1.3,y*1.3,1.55)),Vector((x*1.35+rnd.uniform(-.04,.04),y*1.35+rnd.uniform(-.02,.03),1.77-L))]
        lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/12 for i in range(13)]],.020,hr)
    for sx in(-1,1):
        for k in range(3):
            P=[Vector((sx*.02,-.10,1.82)),Vector((sx*(.05+.012*k),-.165,1.77)),Vector((sx*(.075+.01*k),-.165,1.62)),Vector((sx*(.075+.02*k),-.15,1.32-.05*k))]
            lock(a,[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3 for t in [i/12 for i in range(13)]],.016,hr)
def crawler(m,a):
    sk=bloody_cloth('cskin','rock_boulder_cracked',3,(.62,.58,.60),1.0,.3,.08); bl=blood_mat(); por=flat('porcelain',(.80,.83,.88),.22,spec=.7); rag=fabric('rag','rough_linen',4,(.20,.18,.22),.8,.4)
    def mt(b,c):
        if b.startswith(('hand','index','middle','ring','pinky','thumb','foot','ball')): return bl
        return sk
    regions(m,a,mt); skirt(a,rag,1.05,.62,.125,.20,folds=.2,seed=3); mask(a,m,por); blood_mask(a,6,12)
    # spine ridge + long claws
    for i in range(9): rigid(blob('sp',(0,.085+.01*math.sin(i),1.05+i*.05),(.013,.030,.020),sk,8),'spine_03' if i>4 else 'spine_02',a)
    for s_ in('l','r'):
        sx=1 if s_=='l' else -1
        for j,b in enumerate(['index','middle','ring','pinky']): p=Vector((sx*.75,.02+.03*j,1.44)); rigid(tube('cl',[p,p+Vector((sx*.06,-.0,.008)),p+Vector((sx*.12,0,-.02))],lambda t:.009*(1-t)+.0015,bl,6),b+'_03_'+s_,a)
def keeper(m,a):
    bark=fabric('kbark','bark_willow_02',2.2,(.30,.36,.42),1.0,.5,moss=.25); bone=fabric('kbone','rock_boulder_cracked',3,(.95,.95,.92),1.7,.15); dk=flat('blk',(.012,.013,.022),.75); moss=fabric('kmoss','mossy_rock',2,(.25,.42,.36),.9,.7)
    orb=flat('orb',(.8,.9,1),.3,(.55,.78,1),9); am=flat('amb',(.9,.5,.1),.3,(1,.5,.12),7)
    regions(m,a,lambda b,c:bark if not b.startswith('spine') else dk)
    rnd=random.Random(6)
    skirt(a,bark,1.12,.0,.13,.40,folds=.16,seed=8); capelet(a,moss,1.52,.95,.09,.34,folds=.14,seed=4,armw=.5)
    # roots robe
    for k in range(34):
        an=2*math.pi*k/34; r0=.14; r1=.36+rnd.random()*.12; pts=[]
        for i in range(14):
            t=i/13; r=r0+(r1-r0)*t**1.2; w=math.sin(t*9+k)*.03*t; pts.append(Vector((math.cos(an+w*2)*r,.03+math.sin(an+w*2)*r*.8,1.15-1.12*t)))
        o=tube('root',pts,lambda t:.020*(1-t*.6),bark,7); 
        for i,v in enumerate(o.data.vertices):
            t=max(0,min(1,(1.15-v.co.z)/1.12)); s_=max(0,min(1,.5+v.co.x/.3)); vg(o,'pelvis').add([i],1-t*.5,'REPLACE'); vg(o,'thigh_l').add([i],t*.5*s_,'REPLACE'); vg(o,'thigh_r').add([i],t*.5*(1-s_),'REPLACE')
        md=o.modifiers.new('a','ARMATURE'); md.object=a; o.parent=a
    # ribs + orb
    for k in range(6):
        z=1.40-k*.055
        for sx in(-1,1):
            pts=[Vector((sx*math.sin(u)*.135,.02-math.cos(u)*.165,z-.03*math.sin(u))) for u in [0.12+i*.25 for i in range(9)]]; rigid(tube('rib',pts,.011,bone,7),'spine_03',a)
    rigid(blob('orb',(0,-.09,1.27),(.062,.062,.062),orb,20),'spine_03',a)
    # deer skull
    rigid(blob('sk1',(0,-.02,1.72),(.085,.11,.085),bone,22,noise=.1),'Head',a)
    rigid(tube('sk2',[Vector((0,-.05,1.71)),Vector((0,-.15,1.675)),Vector((0,-.25,1.625)),Vector((0,-.33,1.58))],lambda t:.072*(1-t*.55),bone,14),'Head',a)
    rigid(tube('jaw',[Vector((0,-.03,1.64)),Vector((0,-.13,1.60)),Vector((0,-.25,1.55))],lambda t:.045*(1-t*.6),bone,10),'Head',a)
    for sx in(-1,1):
        rigid(blob('sock',(sx*.062,-.095,1.725),(.028,.034,.028),dk,14),'Head',a); rigid(blob('kg',(sx*.075,-.105,1.725),(.010,.012,.010),orb,10),'Head',a); rigid(blob('nose',(sx*.018,-.325,1.60),(.012,.03,.012),dk,8),'Head',a)
        # antlers
        def ant(p,d,L,r,depth):
            pts=[p.copy()]; q=p.copy(); dd=d.normalized()
            for i in range(9):
                dd=(dd+Vector((rnd.uniform(-.13,.13),rnd.uniform(-.13,.13),.13))).normalized(); q=q+dd*L/9; pts.append(q.copy())
                if depth>0 and i in(2,4,6): ant(q,(dd+Vector((sx*rnd.uniform(.0,.8),rnd.uniform(-1.1,.4),.5))),L*.45,r*.6,depth-1)
            rigid(tube('ant',pts,lambda t:r*(1-t*.8),bone,7),'Head',a); return pts
        P=ant(Vector((sx*.05,.02,1.78)),Vector((sx*.9,.15,.6)),.75,.022,2)
        lp=P[6]; rigid(tube('str',[lp,lp+Vector((0,0,-.16))],.003,dk,5),'Head',a); rigid(blob('lan',lp+Vector((0,0,-.19)),(.028,.028,.036),am,10),'Head',a)
    # claws
    for s_ in('l','r'):
        sx=1 if s_=='l' else -1
        for j,b in enumerate(['index','middle','ring','pinky']):
            y=.02+.03*j; p=Vector((sx*.75,y+.0,1.44)); rigid(tube('cl',[p,p+Vector((sx*.10,-.01,.012)),p+Vector((sx*.22,-.0,-.03))],lambda t:.013*(1-t)+.002,bark,6),b+'_03_'+s_,a)
BUILD=dict(weeper=weeper,crawler=crawler,keeper=keeper,margaux=margaux,watchman=watchman,bastien=bastien,corbeau=corbeau,elodie=elodie,shade=shade)
def setup(who):
    global HIDE
    HIDE=HD[who]; s=reset(); m,a=load_body(); a.animation_data_clear(); BUILD[who](m,a); a.rotation_mode='XYZ'; return s,m,a
ARM_R=['clavicle_r','upperarm_r','lowerarm_r','hand_r']+[f'{x}_0{i}_r' for x in('index','middle','ring','pinky','thumb') for i in(1,2,3)]
ARM_L=[b[:-1]+'l' for b in ARM_R]
def fcs(act):
    try: return act.fcurves
    except Exception: return act.layers[0].strips[0].channelbags[0].fcurves
def lantern_layer(a,name,arm,src='Idle_Lantern_Loop'):
    """copy of action where one arm holds the lantern pose"""
    k=name+'__lan'
    if k in bpy.data.actions: return k
    setact(a,src,20); bpy.context.view_layer.update(); pose={b:a.pose.bones[b].matrix_basis.copy() for b in arm}
    act=bpy.data.actions[name].copy(); act.name=k; F=fcs(act)
    for fc in list(F):
        if any('"%s"'%b in fc.data_path for b in arm): F.remove(fc)
    a['lanpose']=1; bpy.context.scene['_p']=1; LP[k]=pose; return k
LP={}
def setact(a,name,f):
    act=bpy.data.actions[name]; a.animation_data_create(); a.animation_data.action=act
    if act.slots: a.animation_data.action_slot=act.slots[0]
    bpy.context.scene.frame_set(int(f),subframe=f-int(f))
    if name in LP:
        for b,mx in LP[name].items(): a.pose.bones[b].matrix_basis=mx
        bpy.context.view_layer.update()
