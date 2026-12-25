from chars import *
who=sys.argv[-1]; EXP=os.environ.get('EXP',''); GAZE={'margaux':-.22,'elodie':.20}.get(who,0)
def load_target(n,w,V):
    import os
    p=f'mh/tg/{n}.target'
    if n.startswith('caucasian'): p=f'mh/{n}.target'
    if not os.path.exists(p): print('no',n); return
    for l in open(p):
        if l[0]=='#' or not l.strip(): continue
        i,x,y,z=l.split(); V[int(i)]+=Vector((float(x),float(y),float(z)))*w
def mh_head(a,skinm,hair,iris,lip):
    V=[];F={};g=None
    for l in open('mh/base.obj'):
        if l.startswith('v '): V.append(Vector([float(x) for x in l.split()[1:4]]))
        elif l.startswith('g '): g=l.split()[1]
        elif l.startswith('f '): F.setdefault(g,[]).append([int(t.split('/')[0])-1 for t in l.split()[1:]])
    T=[('caucasian-female-young',1),('head-oval',.5),('chin-triangle',.45),('chin-width-decr',.35),('l-eye-scale-incr',.95),('r-eye-scale-incr',.95),('l-eye-height2-incr',.55),('r-eye-height2-incr',.55),('l-cheek-volume-decr',.25),('r-cheek-volume-decr',.25),('mouth-lowerlip-volume-incr',.5),('mouth-upperlip-volume-incr',.5),('nose-scale-horiz-decr',.55),('nose-volume-decr',.35),('mouth-scale-horiz-decr',.3)]
    LR=lambda k,w:[(k%'left',w),(k%'right',w)]
    T+={'':LR('eyebrows-%s-inner-up',.15),
     'sad':LR('eyebrows-%s-inner-up',1.0)+LR('eye-%s-slit',.35)+[('mouth-depression',.75),('mouth-pursing',.15)],
     'fear':LR('eyebrows-%s-inner-up',.9)+LR('eyebrows-%s-up',.7)+LR('eye-%s-opened-up',.9)+[('mouth-open',.42),('mouth-retraction',.45),('neck-platysma',.5)],
     'anger':LR('eyebrows-%s-down',1.1)+LR('eye-%s-slit',.45)+LR('nose-%s-elevation',.5)+[('mouth-compression',.6),('mouth-parling',.45)],
     'blink':LR('eyebrows-%s-inner-up',.15)+LR('eye-%s-closure',1.0)}[EXP if EXP!='MASK' else '']
    BROW={'':0,'sad':.0035,'fear':.006,'anger':-.0055,'blink':0}.get(EXP,0); BRI={'':0,'sad':.006,'fear':.004,'anger':-.006,'blink':0}.get(EXP,0)
    for n,w in T: load_target(n,w,V)
    body=F['body']; top=max(V[i].y for f in body for i in f); 
    # face region
    hv=set(i for f in body for i in f if V[i].y>top-2.75); eyeL=[V[i] for f in F['helper-l-eye'] for i in f]; cL=sum(eyeL,Vector())/len(eyeL); rE=max((v-cL).length for v in eyeL)
    S=.108; off=Vector((0,-.012,1.815-top*S))
    zc=sum((V[i].z for i in hv))/len(hv)
    def tr(v): return Vector((v.x*S,-(v.z-zc)*S,v.y*S))+off
    keep={};vv=[];ff=[]
    for f in body:
        if all(i in hv for i in f):
            q=[]
            for i in f:
                if i not in keep: keep[i]=len(vv); vv.append(tr(V[i]))
                q.append(keep[i])
            ff.append(tuple(q))
    o=mesh('face',vv,ff,skinm,True); md=o.modifiers.new('ss','SUBSURF'); md.levels=2; md.render_levels=2
    # vertex colour: lips + blush
    ys=[v.y for v in vv]; fy=min(ys); cl=tr(cL); print('eye',[round(x,4) for x in cl],'front',round(fy,4))
    # mouth centre: most protruding between eye and chin around x=0
    ca=o.data.color_attributes.new('c','FLOAT_COLOR','POINT'); mz=cl.z-.066
    cand=[v for v in vv if abs(v.x)<.004 and cl.z-.085<v.z<cl.z-.05]; 
    for i,v in enumerate(vv):
        d=((v.x/.0235)**2+((v.z-mz)/.0095)**2); lipf=max(0,min(1,(1.15-d)*2.2)) if v.y<fy+.055 else 0; bl=max(0,1-((abs(v.x)-.040)/.022)**2-((v.z-(cl.z-.030))/.018)**2)*.35 if v.y<fy+.09 else 0; nose=max(0,1-(v.x/.012)**2-((v.z-(cl.z-.036))/.012)**2)*.25; ca.data[i].color=(lipf,max(bl,nose),max(0,1-((abs(v.x)-abs(cl.x))/.024)**2-((v.z-cl.z)/.016)**2),1)
    n=skinm.node_tree.nodes; l=skinm.node_tree.links; b=n['Principled BSDF']; at=n.new('ShaderNodeAttribute'); at.attribute_name='c'; sp=n.new('ShaderNodeSeparateColor'); l.new(at.outputs[0],sp.inputs[0]); col=None; base=b.inputs['Base Color'].default_value[:]
    prev=n.new('ShaderNodeRGB'); prev.outputs[0].default_value=base; src=prev.outputs[0]
    for k,c in((1,(.80,.36,.34,1)),(2,(.30,.18,.22,1)),(0,lip)):
        m_=n.new('ShaderNodeMix'); m_.data_type='RGBA'; ml=n.new('ShaderNodeMath'); ml.operation='MULTIPLY'; ml.inputs[1].default_value={0:1.0,1:.8,2:.65}[k]; l.new(sp.outputs[k],ml.inputs[0]); l.new(ml.outputs[0],m_.inputs[0]); l.new(src,m_.inputs[6]); m_.inputs[7].default_value=c; src=m_.outputs[2]
    l.new(src,b.inputs['Base Color']); b.inputs['Subsurface Weight'].default_value=.18; b.inputs['Subsurface Radius'].default_value=(.02,.008,.005)
    # eyes
    for sx in(1,-1):
        c=Vector((sx*abs(cl.x),cl.y,cl.z)); r=rE*S*.985; gaze=Vector((GAZE,-1,.02)).normalized()
        em=bpy.data.materials.new('eye%d'%sx); em.use_nodes=True; n=em.node_tree.nodes; l=em.node_tree.links; b=n['Principled BSDF']; g=n.new('ShaderNodeTexCoord'); sb=n.new('ShaderNodeVectorMath'); sb.operation='SUBTRACT'; sb.inputs[1].default_value=c; l.new(g.outputs['Object'],sb.inputs[0]); nm=n.new('ShaderNodeVectorMath'); nm.operation='NORMALIZE'; l.new(sb.outputs[0],nm.inputs[0]); dt=n.new('ShaderNodeVectorMath'); dt.operation='DOT_PRODUCT'; dt.inputs[1].default_value=gaze; l.new(nm.outputs[0],dt.inputs[0]); ac=n.new('ShaderNodeMath'); ac.operation='ARCCOSINE'; l.new(dt.outputs['Value'],ac.inputs[0])
        cr=n.new('ShaderNodeValToRGB'); e=cr.color_ramp; e.elements[0].position=0; e.elements[0].color=(.004,.004,.008,1); e.elements[1].position=1; e.elements[1].color=(.72,.72,.78,1)
        for p,co in((.17,(.004,.004,.008,1)),(.20,tuple(x*1.5 for x in iris)+(1,)),(.42,tuple(iris)+(1,)),(.50,(.015,.02,.035,1)),(.54,(.62,.62,.68,1))): q=e.elements.new(p); q.color=co
        l.new(ac.outputs[0],cr.inputs[0]); l.new(cr.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.04; b.inputs['Emission Strength'].default_value=.16; l.new(cr.outputs[0],b.inputs['Emission Color'])
        blob('eb',c,(r,r,r),em,40)
        # lashes along the upper lid: sample helper geometry
    lk=flat('lash',(.012,.012,.02),.6)
    for grp in ('helper-l-eyelashes-1','helper-r-eyelashes-1','helper-l-eyelashes-2','helper-r-eyelashes-2'):
        k={};vv2=[];ff2=[]
        for f in F[grp]:
            q=[]
            for i in f:
                if i not in k: k[i]=len(vv2); vv2.append(tr(V[i]))
                q.append(k[i])
            ff2.append(tuple(q))
        # thin individual lashes from quad columns
        ro=min(vv2,key=lambda v:v.y)
        for f in ff2:
            p=[vv2[i] for i in f]; p.sort(key=lambda v:(v-Vector((math.copysign(abs(cl.x),v.x),cl.y,cl.z))).length)
            for t in(.25,.75): r0=p[0].lerp(p[1],t); r1=p[2].lerp(p[3],t); tube('la',[r0,r0.lerp(r1,.5)+Vector((0,-.0006,-.0004)),r1],lambda u:.00055*(1-u*.8),lk,5)
    # brows
    rnd=random.Random(3)
    for sx in(1,-1):
        for i in range(70):
            t=i/69; x=sx*(.013+.036*t); z=cl.z+.0215+BROW+BRI*(1-t)+.0045*math.sin(t*2.2)-.004*(1-t)*0+(-.0035 if t>.8 else 0)*(t-.8)*5+rnd.uniform(-.0018,.0018)*(1-t*.6); 
            # project on face
            y=min((v.y for v in vv if abs(v.x-x)<.007 and abs(v.z-z)<.007),default=fy)-.0008; tube('br',[Vector((x,y,z)),Vector((x+sx*.006,y+.0004+.002*t,z+.0022*(1-t*1.4)))],lambda u:.00062*(1-u*.7),flat('brow',tuple(h*.55 for h in hair),.7),4)
    return cl,fy
def strands(a,col,n,seed,L0,L1,part=.0,wave=.012,rad=.0021,front=True):
    hm=flat('hairP',col,.34,spec=.6); hm2=flat('hairP2',tuple(c*.62 for c in col),.4,spec=.5); rnd=random.Random(seed)
    for k in range(n):
        an=rnd.uniform(-.42,math.pi+.42); u=rnd.random()**.7; x0=part+math.cos(an)*.030*u*(1 if rnd.random()<.8 else -.5); y0=-.035+math.sin(an)*.055*u; top=Vector((x0,y0,1.823-.012*u)); cx,cy=math.cos(an),math.sin(an)
        sd=1 if cx>0 else -1
        R=.100+rnd.uniform(-.004,.010); p1=Vector((cx*R*.92,-.018+cy*.108,1.795)); p2=Vector((cx*(R+.014),-.012+cy*.120,1.68)); L=rnd.uniform(L0,L1); p3=Vector((cx*(R+.012)+rnd.uniform(-.02,.02),-.02+cy*.118+rnd.uniform(-.02,.01),1.80-L))
        if cy<-.05: p2.x=sd*max(abs(p2.x),.088); p3.x=sd*max(abs(p3.x),.080)
        ph=rnd.random()*6; q=[]
        for i in range(22):
            t=i/21; b=top*(1-t)**3+p1*3*(1-t)**2*t+p2*3*(1-t)*t*t+p3*t**3; w=wave*t*t; q.append(b+Vector((math.sin(t*9+ph)*w,math.cos(t*8+ph)*w*.6,0)))
        r=rad*rnd.uniform(.6,1.5); tube('hs',q,lambda t:r*(1-t**3*.9)*(.6+.4*min(1,t*6)),hm if rnd.random()<.7 else hm2,5)
def bangs(col,n,seed,side=1,low=1.70):
    hm=flat('hairP',col,.34,spec=.6); hm2=flat('hairP2',tuple(c*.62 for c in col),.4,spec=.5); rnd=random.Random(seed)
    for k in range(n):
        s=-1 if rnd.random()<.5 else 1; t0=rnd.random(); top=Vector((s*.012*t0,-.06-.03*rnd.random(),1.818)); ex=s*(.030+.062*t0); p1=Vector((ex*.45,-.128,1.808)); p2=Vector((ex*.95,-.146+abs(ex)*.35,1.765)); p3=Vector((ex*1.12+rnd.uniform(-.006,.006),-.128+abs(ex)*.62,low-.06*t0+rnd.uniform(-.02,.03)))
        q=[]; ph=rnd.random()*6
        for i in range(16): t=i/15; q.append(top*(1-t)**3+p1*3*(1-t)**2*t+p2*3*(1-t)*t*t+p3*t**3+Vector((math.sin(t*7+ph)*.003*t,0,0)))
        r=.0019*rnd.uniform(.6,1.5); tube('bg',q,lambda t:r*(1-t**2*.85),hm if rnd.random()<.75 else hm2,5)
def cut_head(m):
    import bmesh
    gi=m.vertex_groups['Head'].index; bad=set(v.index for v in m.data.vertices if any(g.group==gi and g.weight>.3 for g in v.groups)); bm=bmesh.new(); bm.from_mesh(m.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.verts[i] for i in bad],context='VERTS'); bm.to_mesh(m.data); bm.free()
def freeze():
    keep={b.name:b.matrix_basis.copy() for b in a.pose.bones}; a.animation_data.action=None
    for b in a.pose.bones:
        if b.name in('root','pelvis','spine_01','spine_02','spine_03','neck_01','Head') : b.matrix_basis=Matrix.Identity(4)
        else: b.matrix_basis=keep[b.name]
    bpy.context.view_layer.update()
s,m,a=setup(who); act={'margaux':'Idle_Loop','elodie':'Idle_Loop','watchman':'Idle_Loop','bastien':'Idle_Loop','corbeau':'Idle_Loop','weeper':'Idle_Loop'}[who]
if who in('margaux','elodie'):
    # keep rest pose head upright: use A_TPose-like idle with neutral head by clearing neck/head
    for o in list(bpy.data.objects):
        if o.name.startswith(('haircap','lock','eye','bow','rt')): bpy.data.objects.remove(o)
    cut_head(m); setact(a,act,0); freeze()
    skn=flat('fskin',(.80,.58,.52),.48,spec=.35)
    ob0=set(bpy.data.objects)
    if who=='margaux': cl,fy=mh_head(a,skn,(.60,.62,.68),(.16,.24,.34),(.50,.17,.18,1)); strands(a,(.62,.65,.74),900,3,.34,.62,.0); bangs((.62,.65,.74),190,5)
    else:
        cl,fy=mh_head(a,skn,(.05,.045,.05),(.20,.16,.12),(.55,.20,.20,1)); strands(a,(.030,.027,.034),800,4,.20,.30,.0,wave=.016); bangs((.030,.027,.034),230,8,low=1.715)
        rib=flat('ribbon',(.16,.34,.80),.35)
        for sx in(-1,1): blob('bw',(.095+sx*.030,.045,1.745+sx*.012),(.036,.012,.022),rib,16,rot=(0,sx*-24,0)); tube('rb',[Vector((.095,.045,1.74)),Vector((.105+sx*.02,.05,1.68)),Vector((.10+sx*.03,.045,1.60))],.007,rib,6)
    new=[o for o in bpy.data.objects if o not in ob0]; e=bpy.data.objects.new('hroot',None); bpy.context.collection.objects.link(e)
    pb=a.pose.bones['Head']; rest=a.data.bones['Head'].matrix_local; delta=pb.matrix@rest.inverted(); 
    for o in new: o.parent=e
    # follow bone position, half its rotation
    loc,rot,_=delta.decompose(); piv=Vector((0,0,1.57)); np_=delta@piv; q=mathutils.Quaternion().slerp(rot,.35); e.matrix_world=Matrix.Translation(np_)@q.to_matrix().to_4x4()@Matrix.Translation(-piv)
    e.parent=a; e.matrix_parent_inverse=Matrix.Identity(4)
    if who=='margaux':
        sc=fabric('pscarf','knitted_fleece',7,(.62,.035,.045),.95,1.0)
        for lay in range(3):
            R=[(0,.005,1.555-lay*.028+.012*math.cos(k*.9),.066+.018*lay+.012*math.sin(k/7*math.pi),.080+.014*lay+.012*math.sin(k/7*math.pi)) for k in range(1)]
            o=ring_mesh('psc%d'%lay,[(0,.0,1.560-lay*.030,.070+.020*lay,.084+.016*lay),(0,.0,1.548-lay*.030,.092+.020*lay,.104+.016*lay),(0,.0,1.520-lay*.030,.096+.020*lay,.108+.016*lay),(0,.0,1.505-lay*.030,.074+.020*lay,.088+.016*lay)],lambda *x:{'neck_01':.5,'spine_03':.5},sc,a,folds=.10,seed=lay)
else: setact(a,act,4 if who!='weeper' else 0); freeze()
for q in [o_ for o_ in bpy.data.objects if o_.name.startswith(('cape','bigcape','hood','scarf'))]: bpy.data.objects.remove(q)
face={'margaux':28,'elodie':-32,'watchman':-30,'bastien':-32,'corbeau':-36,'weeper':-4}[who]; a.rotation_euler=(0,0,math.radians(face))
def drape(name,mat,prof,folds=.05,seed=1,n=120,off=(0,0),gap=0):
    rnd=random.Random(seed); ph=[rnd.random()*6 for _ in range(5)]; v=[];f=[]; R=[]
    for i in range(len(prof)-1):
        for k in range(8): t=k/8; q=t*t*(3-2*t); R.append(tuple(a_+(b_-a_)*(t if j==0 else q) for j,(a_,b_) in enumerate(zip(prof[i],prof[i+1]))))
    R.append(prof[-1]); m_=len(R)
    for i,(z,rx,ry) in enumerate(R):
        u=i/(m_-1)
        for k in range(n):
            a_=2*math.pi*k/n; fo=folds*min(1,u*2.2)*(math.sin(a_*9+ph[0]+u*2.0)*.5+math.sin(a_*14+ph[1]-u*3)*.3+math.sin(a_*5+ph[2]+u*1.2)*.5); nn=mathutils.noise.noise(Vector((math.cos(a_)*2,math.sin(a_)*2,z*5+seed)))*.03
            v.append((off[0]+math.cos(a_)*rx*(1+fo+nn),off[1]+math.sin(a_)*ry*(1+fo+nn)-.004,z+math.sin(a_*7+ph[3])*.006*u))
    for i in range(m_-1):
        for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    o=mesh(name,v,f,mat,True); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.012; q=o.modifiers.new('ss','SUBSURF'); q.levels=1; q.render_levels=1; o.parent=a; return o
trim=flat('trim',(.62,.64,.72),.28,metal=.9)
if who=='margaux':
    ct=fabric('pcoat','poly_wool_herringbone',9,(.12,.15,.30),1.3,.3); drape('dr',ct,[(1.515,.085,.095),(1.475,.135,.115),(1.43,.215,.135),(1.33,.275,.165),(1.15,.295,.20),(.95,.31,.22)],.055,3)
    drape('hood',ct,[(1.535,.150,.135),(1.515,.172,.150),(1.475,.180,.150),(1.44,.165,.130)],.05,5,off=(0,.045))
    for sx in(-1,1): blob('cl',(sx*.045,-.135,1.425),(.018,.010,.018),trim,18)
    tube('chain',[Vector((-.045+.09*i/10,-.146,1.425-.018*math.sin(math.pi*i/10))) for i in range(11)],.0035,trim,6)
if who=='elodie':
    bl=fabric('pbl','rough_linen',9,(.80,.82,.90),1.1,.2); drape('col',bl,[(1.565,.060,.066),(1.53,.064,.070),(1.50,.080,.085),(1.45,.16,.12),(1.36,.21,.15)],.03,2)
    for i in range(5): blob('bt',(0,-.112-.012*i,1.50-.034*i),(.006,.004,.006),trim,12)
    sh=fabric('psh','knitted_fleece',8,(.16,.20,.32),1.1,.35); drape('sha',sh,[(1.462,.165,.125),(1.44,.225,.165),(1.36,.270,.205),(1.18,.295,.23),(.95,.31,.24)],.055,7,off=(0,-.005))
if who=='watchman':
    cp=fabric('pcp','poly_wool_herringbone',9,(.10,.105,.14),1.2,.2); drape('dr',cp,[(1.515,.10,.105),(1.47,.15,.125),(1.42,.225,.15),(1.32,.285,.185),(1.1,.31,.23),(.9,.32,.25)],.055,4)
    ws=fabric('pws','rough_linen',9,(.72,.74,.80),1.0,.2); 
    for j in range(2): drape('sc%d'%j,ws,[(1.565-j*.03,.066+.012*j,.076+.012*j),(1.548-j*.03,.098+.012*j,.108+.012*j),(1.515-j*.03,.100+.012*j,.110+.012*j),(1.50-j*.03,.074,.084)],.06,j+2)
if who=='bastien':
    cp=fabric('pcp','denim_fabric',7,(.12,.26,.28),1.2,.5); drape('dr',cp,[(1.51,.09,.10),(1.465,.14,.12),(1.415,.215,.14),(1.32,.262,.165),(1.1,.28,.20),(.9,.29,.22)],.03,6)
    kn=fabric('pkn','knitted_fleece',8,(.50,.28,.10),1.0,.9)
    for j in range(3): drape('sc%d'%j,kn,[(1.575-j*.030,.068+.016*j,.078+.014*j),(1.556-j*.030,.100+.016*j,.112+.014*j),(1.525-j*.030,.102+.016*j,.114+.014*j),(1.508-j*.030,.076+.01*j,.086+.01*j)],.07,j+4)
if who=='corbeau':
    for q in [o_ for o_ in bpy.data.objects if o_.name.startswith('haircap')]: bpy.data.objects.remove(q)
    strands(a,(.36,.37,.42),700,9,.30,.55,.0,wave=.02); bangs((.36,.37,.42),260,4,low=1.78); fe=bpy.data.materials['feather']; rnd=random.Random(4); drape('dr',fe,[(1.51,.085,.095),(1.46,.14,.12),(1.41,.22,.145),(1.28,.275,.18),(1.0,.30,.22)],.03,6)
    for row in range(16):
        z=1.50-row*.030; u=row/15; r=.10+.19*math.sin(min(1,u*1.5+.06)*math.pi/2); ry=r*.66+.03
        for k in range(46):
            an=2*math.pi*(k+.5*(row%2))/46+rnd.uniform(-.05,.05); p=Vector((math.cos(an)*r,math.sin(an)*ry,z)); n_=Vector((math.cos(an),math.sin(an)*1.3,.25)).normalized(); t_=Vector((-math.sin(an),math.cos(an),0)); L=rnd.uniform(.075,.12); d=(Vector((0,0,-1))+n_*.35+t_*rnd.uniform(-.2,.2)).normalized(); w=.017; vv=[];ff=[]
            for i in range(7): t=i/6; ww=w*math.sin(math.pi*min(1,t*.86+.10))**.7; c_=p+d*L*t+n_*(.012+.010*math.sin(t*2)); vv+=[c_-t_*ww-n_*.004,c_+n_*.002,c_+t_*ww-n_*.004]
            for i in range(6): ff+=[(i*3,i*3+1,i*3+4,i*3+3),(i*3+1,i*3+2,i*3+5,i*3+4)]
            o=mesh('fe',vv,ff,fe,True); o.parent=a
if who=='weeper':
    for q in [o_ for o_ in bpy.data.objects if o_.name.startswith(('haircap','lock','bs','eh','bt'))]: bpy.data.objects.remove(q)
    strands(a,(.012,.012,.016),1500,9,.55,.95,.0,wave=.018,rad=.0016); 
    rnd=random.Random(5); hm=flat('hairP',(.012,.012,.016),.3,spec=.6)
    for k in range(420):
        s_=-1 if rnd.random()<.5 else 1; e_=s_*(.050+.062*rnd.random()); P=[Vector((s_*.01*rnd.random(),-.05,1.825)),Vector((e_*.6,-.15,1.81)),Vector((e_*1.0,-.178,1.70)),Vector((e_*1.0+rnd.uniform(-.02,.02),-.165,1.45-rnd.random()*.15))]; ph=rnd.random()*6; q=[P[0]*(1-t)**3+P[1]*3*(1-t)**2*t+P[2]*3*(1-t)*t*t+P[3]*t**3+Vector((math.sin(t*9+ph)*.006*t,0,0)) for t in [i/17 for i in range(18)]]; tube('wh',q,lambda t:.0014*(1-t*.6),hm,4).parent=a
    dk=flat('void',(.001,.001,.002),1.0,spec=0)
    for sx in(-1,1): blob('vo',(sx*.036,-.150,1.692),(.027,.022,.021),dk,24,noise=.3,seed=sx+4).parent=a; blob('gl',(sx*.036,-.1735,1.692),(.0022,.0022,.0022),flat('pin',(1,1,1),.3,(1,.9,.85),14),10).parent=a
    blob('mo',(0,-.166,1.612),(.020,.014,.030),dk,20,noise=.4,seed=2).parent=a
for o in bpy.data.objects:
    if o.name.startswith(('hs','bg')) and o.parent is None: o.parent=a
if who in('margaux','elodie'):
    m.hide_render=True
    for q in bpy.data.objects:
        if q.name.startswith(('cuff','btn','buckle','belt','skirt','under')): q.hide_render=True
for mt_ in bpy.data.materials:   # fabric: visible weave, sheen, deeper bump
    if not mt_.use_nodes: continue
    b_=[x for x in mt_.node_tree.nodes if x.type=='BSDF_PRINCIPLED']
    if not b_: continue
    b_=b_[0]
    if mt_.name in('pcoat','pbl','psh','pcp','pws','pkn','psc','pscarf','hat','wcoat','bcoat'):
        b_.inputs['Sheen Weight'].default_value=.55; b_.inputs['Sheen Roughness'].default_value=.35; b_.inputs['Sheen Tint'].default_value=(.75,.80,1,1)
        for x in mt_.node_tree.nodes:
            if x.type=='BUMP': x.inputs['Strength'].default_value=1.0; x.inputs['Distance'].default_value=.012
            if x.type=='HUE_SAT': x.inputs['Value'].default_value*=1.9
            if x.type=='MAPPING': x.inputs['Scale'].default_value=(5.5,)*3 if mt_.name in('pcoat','pcp','hat') else (4.5,)*3
    if mt_.name=='fskin':
        nn=mt_.node_tree.nodes; ll=mt_.node_tree.links; b_.inputs['Roughness'].default_value=.36; b_.inputs['Coat Weight'].default_value=.55 if who=='margaux' else .30; b_.inputs['Coat Roughness'].default_value=.12; b_.inputs['Specular IOR Level'].default_value=.55
        tc=nn.new('ShaderNodeTexCoord'); n1=nn.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=420; n1.inputs['Detail'].default_value=3; ll.new(tc.outputs['Object'],n1.inputs[0]); bp=nn.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.10; bp.inputs['Distance'].default_value=.002; ll.new(n1.outputs[0],bp.inputs['Height']); ll.new(bp.outputs[0],b_.inputs['Normal'])
        if who=='margaux':  # water beads on the coat layer
            vo=nn.new('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value=95; ll.new(tc.outputs['Object'],vo.inputs[0]); mr=nn.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.0; mr.inputs[2].default_value=.30; mr.inputs[3].default_value=1; mr.inputs[4].default_value=0; ll.new(vo.outputs['Distance'],mr.inputs[0]); n2=nn.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=14; ll.new(tc.outputs['Object'],n2.inputs[0]); th=nn.new('ShaderNodeMath'); th.operation='GREATER_THAN'; th.inputs[1].default_value=.56; ll.new(n2.outputs[0],th.inputs[0]); mu=nn.new('ShaderNodeMath'); mu.operation='MULTIPLY'; ll.new(mr.outputs[0],mu.inputs[0]); ll.new(th.outputs[0],mu.inputs[1]); b2=nn.new('ShaderNodeBump'); b2.inputs['Strength'].default_value=.55; b2.inputs['Distance'].default_value=.004; ll.new(mu.outputs[0],b2.inputs['Height']); ll.new(b2.outputs[0],b_.inputs['Coat Normal'])
    if mt_.name.startswith('hairP'): b_.inputs['Roughness'].default_value=.24 if who in('margaux','weeper') else .32; b_.inputs['Specular IOR Level'].default_value=.8
    if mt_.name in('feather','porcelain'): b_.inputs['Coat Weight'].default_value=.6; b_.inputs['Coat Roughness'].default_value=.08
n=s.world.node_tree.nodes['Background']; n.inputs[0].default_value=(.20,.26,.42,1); n.inputs[1].default_value=.16
def area(loc,tgt,col,e,sz):
    l=bpy.data.lights.new('a','AREA'); l.color=col; l.energy=e; l.size=sz; o=bpy.data.objects.new('a',l); o.location=loc; d=Vector(tgt)-Vector(loc); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o)
T=(0,0,1.55); sgn=1 if face>0 else -1
area((sgn*1.3,1.1,2.3),T,(1,.10,.07),70,.4); area((-sgn*1.2,.9,2.0),T,(1,.14,.09),22,.6); area((sgn*.75,-1.5,2.05),T,(.62,.74,1.0),(8 if who in('margaux','elodie') else 11) if who!='weeper' else 6,.7); area((-sgn*.7,-1.0,.95),T,(1,.50,.20),6,.35); area((sgn*.25,-1.7,1.5),(0,0,1.45),(.45,.55,.85),3.0,1.6)
if who=='weeper': area((.1,-.9,1.05),T,(.80,.86,1),5,.25)
W_,H_=(900,1100) if who!='weeper' else (1280,720)
s.render.resolution_x=W_; s.render.resolution_y=H_; c=bpy.data.cameras.new('c'); c.lens=70; o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); s.camera=o; cz=1.575 if who in('margaux','elodie') else 1.56; dist=1.30
if who=='bastien': cz=1.66; dist=1.75
if who=='watchman': dist=1.52; cz=1.60
if who=='weeper': cz=1.655; dist=.86
dist=1.5 if who=='corbeau' else dist; hx=(a.matrix_world@a.pose.bones['Head'].head).x
o.location=(hx*.9,-dist,cz+.04); o.rotation_euler=(math.radians(89),0,0); s.cycles.samples=int(os.environ.get('SPP','48')); s.cycles.max_bounces=6; s.render.resolution_percentage=int(os.environ.get('PCT','100')); 
if EXP=='MASK':
    s.cycles.samples=6; s.cycles.use_denoising=False; bk=flat('mk0',(0,0,0),1,(0,0,0),0); wh=flat('mk1',(0,0,0),1,(1,1,1),1)
    for l_ in [q for q in bpy.data.objects if q.type=='LIGHT']: l_.hide_render=True
    s.world.node_tree.nodes['Background'].inputs[1].default_value=0; s.view_settings.view_transform='Raw'
    for q in bpy.data.objects:
        if q.type=='MESH': q.data.materials.clear(); q.data.materials.append(wh if q.name.startswith(('hs','bg')) else bk)
    s.render.resolution_percentage=60; render(W+f'out/po_{who}_h.png')
else: render(W+f'out/po_{who}'+(('_'+EXP) if EXP else '')+'.png')
print('PO',who,EXP)
