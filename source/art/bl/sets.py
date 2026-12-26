"""rooms as real sets. The room is built in metres (x along the street, y up, z toward us; she walks on z=0), lit and baked in Cycles, and goes to the game as one mesh with its light painted on (Set3.gd).
python sets.py view NAME out.png [camx camy]     a look through the camera of the game
python sets.py bake NAME GROUP out/              one group: geometry + picture"""
import sys,os,math,json,time,contextlib; from angel import *; import angel; import mathutils,mathutils.bvhtree,bmesh
PH=os.environ.get('PH','/home/claude/work/ph'); T3=os.environ.get('TEX3','/home/user/ma-soeur-la-lune/project/tex3'); TX=os.environ.get('TEX','/home/user/ma-soeur-la-lune/project/tex')
Q=np.array([[1,0,0],[0,0,-1],[0,1,0.]])      # game (x,y,z) -> Blender (x,-z,y)
G=lambda v: np.asarray(v,float)@np.array([[1,0,0],[0,0,1],[0,-1,0.]])
def fetch(name):
    """a model from Poly Haven (CC0), if it is not here yet"""
    import urllib.request
    d=f'{PH}/{name}'
    if os.path.exists(f'{d}/{name}.gltf'): return
    get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'asset-fetch/1.0'}),timeout=60).read()
    for k in range(5):
        try:
            q=json.loads(get(f'https://api.polyhaven.com/files/{name}'))['gltf']['1k']['gltf']
            for f,v in q['include'].items(): os.makedirs(os.path.dirname(f'{d}/{f}'),exist_ok=True); open(f'{d}/{f}','wb').write(get(v['url']))
            open(f'{d}/{name}.gltf','wb').write(get(q['url'])); print('fetched',name,flush=True); return
        except Exception as e: print('fetch',name,e,flush=True); time.sleep(5*(k+1))
    raise SystemExit('no model '+name)
class Set:
    def __init__(s,spp=48):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=sc=bpy.context.scene; sc.render.engine='CYCLES'; c=sc.cycles; c.samples=spp; c.use_denoising=True; c.max_bounces=5; c.diffuse_bounces=4; c.glossy_bounces=1; c.sample_clamp_indirect=3.; c.caustics_reflective=False; c.caustics_refractive=False; sc.view_settings.view_transform='Standard'; s.M={}; s.items=[]; s.cur=None; s.part=None
        w=bpy.data.worlds.new('w'); sc.world=w; w.cycles_visibility.glossy=False; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.14,.26,1); w.node_tree.nodes['Background'].inputs[1].default_value=.42
    # ---------------- items: what belongs together, is photographed together (setkit.py)
    @contextlib.contextmanager
    def it(s,name,shell=False,game='back',**k):
        old=s.cur
        k.setdefault('part',s.part)
        if old is None: s.cur=dict(name=name,obs=[],shell=shell,game=game,**k); s.items.append(s.cur)
        try: yield s.cur
        finally: s.cur=old
    def own(s,o,g=None,name=''):
        if s.cur is not None and g!='front': s.cur['obs'].append(o)
        else: s.items.append(dict(name=name or o.data.name,obs=[o],shell=False,game=g if g=='front' else 'back',part=s.part))
        return o
    def link(s,o,g=None): s.sc.collection.objects.link(o); return s.own(o,g)
    def mesh(s,g,m,grp=None,smooth=True):
        v,f,u=g; me=bpy.data.meshes.new('m'); v=G(v); me.from_pydata(v.tolist(),[],[tuple(int(i) for i in q[::-1]) for q in f] if False else f.tolist()); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',u[f.ravel()].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth',np.full(len(f),smooth)); me.materials.append(m); o=bpy.data.objects.new('m',me); return s.link(o,grp)
    def box(s,x0,x1,y0,y1,z0,z1,m,b=.008,wob=0.,seed=0,grp=None): return s.mesh(box(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),(x1-x0,y1-y0,z1-z0),min(b,abs(x1-x0)*.3,abs(y1-y0)*.3,abs(z1-z0)*.3),3,wob,seed),m,grp,False)
    def slab(s,x0,x1,y0,y1,z0,z1,m,grp=None):       # big plain faces, few triangles
        P=np.array([[x,y,z] for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)],float); F=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]; me=bpy.data.meshes.new('s'); me.from_pydata(G(P).tolist(),[],F); me.uv_layers.new(name='UVMap'); me.materials.append(m); return s.link(bpy.data.objects.new('s',me),grp)
    def lamp(s,p,e,col,size=.12,kind='POINT',rot=None,sy=None,g=None):
        cold=col[2]>col[0] if g is None else g=='cold'; e*=(7. if cold else 2.6); e=max(e,1e-4); l=bpy.data.lights.new('cold' if cold else 'warm',kind); l.energy=e; l.color=col
        if kind=='AREA': l.size=size; l.shape='RECTANGLE'; l.size_y=sy or size
        else: l.shadow_soft_size=size
        o=bpy.data.objects.new('l',l); o.location=G([p])[0]
        if rot is not None: d=mathutils.Vector(G([rot])[0]); o.rotation_euler=(-d).to_track_quat('Z','Y').to_euler()
        s.sc.collection.objects.link(o); return o
    # ---------------- models from Poly Haven (CC0)
    def ph(s,name,x,y,z,h=None,ry=0.,k=1.0,tris=9000,grp=None,dark=1.0):
        fetch(name); before=set(bpy.data.objects); p=f'{PH}/{name}/{name}.gltf'; bpy.ops.import_scene.gltf(filepath=p); new=[o for o in bpy.data.objects if o not in before]; ms=[o for o in new if o.type=='MESH']; dg=bpy.context.evaluated_depsgraph_get(); dg.update()
        R=mathutils.Matrix.Rotation(math.radians(ry),4,'Z'); lo=np.array([1e9]*3); hi=-lo
        for o in ms: c=np.array([list(o.matrix_world@mathutils.Vector(q)) for q in o.bound_box]); lo=np.minimum(lo,c.min(0)); hi=np.maximum(hi,c.max(0))
        k=k if h is None else h/(hi[2]-lo[2]); mid=(lo+hi)/2; T=mathutils.Matrix.Translation(G([[x,y,z]])[0])@R@mathutils.Matrix.Scale(k,4)@mathutils.Matrix.Translation((-mid[0],-mid[1],-lo[2])); n=sum(len(o.data.polygons) for o in ms)
        for o in ms:
            mw=T@o.matrix_world; o.parent=None; o.matrix_world=mw
            if n>tris: d=o.modifiers.new('d','DECIMATE'); d.ratio=max(.02,tris/n)
            for m in o.data.materials:
                if m and dark!=1.0 and m.use_nodes:
                    for nd in m.node_tree.nodes:
                        if nd.type=='BSDF_PRINCIPLED' and nd.inputs['Base Color'].links: l=nd.inputs['Base Color'].links[0]; q=m.node_tree.nodes.new('ShaderNodeVectorMath'); q.operation='SCALE'; q.inputs['Scale'].default_value=dark; m.node_tree.links.new(l.from_socket,q.inputs[0]); m.node_tree.links.new(q.outputs[0],nd.inputs['Base Color'])
        for o in new:
            if o.type!='MESH': bpy.data.objects.remove(o)
        with s.it(name,game=grp or 'back'): [s.own(o) for o in ms]
        return ms,(hi-lo)*k
    # ---------------- materials
    def tile(s,n,sc=1.0,tint=(1,1,1),rough=1.0,name=None,grime=.6,bump=1.0):
        key=name or f'{n}{sc}{tint}'
        if key in s.M: return s.M[key]
        t=newmat(key); tc=t.n('ShaderNodeTexCoord'); mp=t.n('ShaderNodeMapping',{'Vector':tc.outputs['Object'],'Scale':(sc,sc,sc)}); 
        def im(k,cs): i=bpy.data.images.load(f'{T3}/{n}_{k}.jpg',check_existing=True); i.colorspace_settings.name=cs; return t.n('ShaderNodeTexImage',{'Vector':mp.outputs[0]},image=i,projection='BOX',projection_blend=.12)
        d,nr=im('d','sRGB'),im('n','Non-Color'); c=t.n('ShaderNodeMix',{0:1.,'A':d.outputs[0],'B':(*tint,1)},data_type='RGBA',blend_type='MULTIPLY'); col=[o for o in c.outputs if o.type=='RGBA'][0]
        big=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':.9,'Detail':6,'Roughness':.65}).outputs[0]; g=t.n('ShaderNodeMapRange',{'Value':big,'From Min':.35,'From Max':.68,'To Min':1.-grime,'To Max':1.08}).outputs[0]; ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.45},samples=5); a=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.25,'From Max':1.,'To Min':.45,'To Max':1.}).outputs[0]
        v=t.n('ShaderNodeVectorMath',{0:col},operation='SCALE'); t.t.links.new(t.math('MULTIPLY',g,a),v.inputs['Scale']); nm=t.n('ShaderNodeBump',{'Strength':.5*bump,'Distance':.03,'Height':d.outputs[0]}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':v.outputs[0],'Roughness':rough*.85,'Normal':nm.outputs[0],'Specular IOR Level':.3}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); s.M[key]=t.m; return t.m
    def wood(s,name,c0,c1,grain): 
        if name not in s.M: s.M[name]=angel.wood(name,c0,c1,grain)
        return s.M[name]
    def glow(s,name,col,e):
        if name not in s.M: t=newmat(name); t.n('ShaderNodeOutputMaterial',{'Surface':t.n('ShaderNodeEmission',{'Color':(*col,1),'Strength':e}).outputs[0]}); s.M[name]=t.m
        return s.M[name]
    def paper(s,name,c0,c1,sc=2.2):
        """old wallpaper: a damask that has faded, water that came down behind it"""
        if name in s.M: return s.M[name]
        t=newmat(name); tc=t.n('ShaderNodeTexCoord'); X=t.n('ShaderNodeSeparateXYZ',{0:tc.outputs['Object']}); u,v=X.outputs[0],X.outputs[2]
        def wv(a,f,p=0.): return t.math('SINE',t.math('ADD',t.math('MULTIPLY',a,f*2*math.pi),p))
        # leaves standing in rows, every second row shifted
        k=t.math('MULTIPLY',wv(u,sc),wv(v,sc*.62)); k2=t.math('MULTIPLY',wv(u,sc*3,1.2),wv(v,sc*1.9,.4)); q=t.math('ADD',t.math('ABSOLUTE',k),t.math('MULTIPLY',k2,.32)); pat=t.n('ShaderNodeMapRange',{'Value':q,'From Min':.42,'From Max':.50}).outputs[0]
        st=t.n('ShaderNodeMapping',{'Vector':tc.outputs['Object'],'Scale':(7,7,.55)}); run=t.n('ShaderNodeTexNoise',{'Vector':st.outputs[0],'Scale':1,'Detail':5}).outputs[0]; big=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':1.1,'Detail':6,'Roughness':.7}).outputs[0]
        c=t.n('ShaderNodeMix',{0:t.math('MULTIPLY',pat,t.n('ShaderNodeMapRange',{'Value':big,'From Min':.35,'From Max':.6,'To Min':.15,'To Max':.85}).outputs[0]),'A':(*lin(c0),1),'B':(*lin(c1),1)},data_type='RGBA'); col=[o for o in c.outputs if o.type=='RGBA'][0]
        ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.6},samples=5); a=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.3,'From Max':1.,'To Min':.35,'To Max':1.}).outputs[0]; g=t.math('MULTIPLY',t.n('ShaderNodeMapRange',{'Value':run,'From Min':.50,'From Max':.72,'To Min':1.,'To Max':.50}).outputs[0],a); g=t.math('MULTIPLY',g,t.n('ShaderNodeMapRange',{'Value':big,'From Min':.3,'From Max':.7,'To Min':.62,'To Max':1.1}).outputs[0]); s_=t.n('ShaderNodeVectorMath',{0:col},operation='SCALE'); t.t.links.new(g,s_.inputs['Scale'])
        bp=t.n('ShaderNodeBump',{'Strength':.25,'Distance':.01,'Height':t.math('ADD',big,t.math('MULTIPLY',pat,.2))}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':s_.outputs[0],'Roughness':.9,'Normal':bp.outputs[0],'Specular IOR Level':.15}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); s.M[name]=t.m; return t.m
    def cloth(s,name,c0,c1):
        if name in s.M: return s.M[name]
        t=newmat(name); tc=t.n('ShaderNodeTexCoord'); n=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':3,'Detail':6}).outputs[0]; f=t.n('ShaderNodeTexNoise',{'Vector':tc.outputs['Object'],'Scale':80,'Detail':2}).outputs[0]; r=t.n('ShaderNodeValToRGB',{0:n}); e=r.color_ramp.elements; e[0].position=.33; e[0].color=(*lin(c0),1); e[1].position=.7; e[1].color=(*lin(c1),1); bp=t.n('ShaderNodeBump',{'Strength':.3,'Distance':.004,'Height':f}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':r.outputs[0],'Roughness':.95,'Normal':bp.outputs[0],'Sheen Weight':.1}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); s.M[name]=t.m; return t.m
    def pic(s,name,em=.0):
        if 'p_'+name in s.M: return s.M['p_'+name]
        t=newmat('p_'+name); i=bpy.data.images.load(next(q for q in(f'{TX}/{name}.png',os.path.join(os.path.dirname(os.path.abspath(__file__)),name+'.png')) if os.path.exists(q)),check_existing=True); im=t.n('ShaderNodeTexImage',{'Vector':t.n('ShaderNodeUVMap',uv_map='UVMap').outputs[0]},image=i); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':im.outputs[0],'Roughness':.7,'Emission Color':im.outputs[0],'Emission Strength':em}); mx=t.n('ShaderNodeMixShader',{0:im.outputs[1],1:t.n('ShaderNodeBsdfTransparent').outputs[0],2:b.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); s.M['p_'+name]=t.m; return t.m
    # ---------------- pieces of a house
    def planks(s,x0,x1,y,z0,z1,m,wd=.16,t=.035,seed=0,grp=None):
        R=np.random.RandomState(seed); z=z0; L=[]
        while z<z1-.01:
            x=x0+R.uniform(-1.5,0); w_=min(wd*R.uniform(.9,1.1),z1-z)
            while x<x1:
                l=R.uniform(1.6,3.2); a,b=max(x,x0),min(x+l,x1)
                if b-a>.05: dy=R.uniform(-.004,.004); L.append(box(((a+b)/2,y-t/2+dy,z+w_/2),(b-a-.006,t,w_-.007),.005,1,0.,0))
                x+=l
            z+=w_
        o=s.mesh(join(L),m,grp,False); o['pic']=1; q=s.mesh(sheet(np.array([[[x0,y,z0],[x1,y,z0]],[[x0,y,z1],[x1,y,z1]]],float)),m,grp,False); q['game']=1
        if q.data.polygons[0].normal.z<0: q.data.flip_normals()
        return o
    def curtain(s,x,y1,y0,w_,z,m,seed=0,tie=.0,grp=None):
        n,k=60,26; u=np.linspace(0,1,n); P=np.zeros((k,n,3)); R=np.random.RandomState(seed); p=R.uniform(0,6.28,4)
        for j in range(k):
            t=j/(k-1); pinch=1-tie*math.exp(-((t-.62)/.16)**2); amp=.045+.05*t; P[j,:,0]=x+(u-.5)*w_*pinch+(.02*np.sin(t*3+p[0])); P[j,:,1]=lerp(y1,y0,t)+.012*np.sin(u*31+p[1])*t; P[j,:,2]=z+amp*np.sin(u*w_*34+p[2]+.5*math.sin(t*4))+.02*np.sin(u*11+t*5+p[3])
        o=s.mesh(sheet(P),m,grp); q=o.modifiers.new('t','SOLIDIFY'); q.thickness=.012; return o
    def window(s,cx,y0,w_,h,zw,deep=.42,curt=None,moon=1.0,frame=None):
        """a hole in the wall with depth: reveal, sill, sashes, night behind the glass"""
        old=s.cur; fr=frame or s.wood('wf',(26,17,15),(74,48,38),(24,24,2)); st=s.tile('medieval_blocks_05',.6,(.55,.56,.60)); x0,x1=cx-w_/2,cx+w_/2; zb=zw-deep
        s.slab(x0-.02,x1+.02,y0-.02,y0+h+.02,zb-.03,zb-.02,s.glow('night',(.10,.17,.38),.55*moon))
        for a in ((x0-.02,x0,y0,y0+h),(x1,x1+.02,y0,y0+h),(x0,x1,y0+h,y0+h+.02),(x0,x1,y0-.02,y0)): s.slab(a[0],a[1],a[2],a[3],zb,zw,st)
        s.box(x0-.10,x1+.10,y0-.09,y0-.01,zw-.10,zw+.16,fr,.012); 
        for a in ((x0-.09,x0+.02,y0-.02,y0+h+.10),(x1-.02,x1+.09,y0-.02,y0+h+.10),(x0-.12,x1+.12,y0+h,y0+h+.12)): s.box(a[0],a[1],a[2],a[3],zw-.02,zw+.06,fr,.010)
        zf=zb+.12; s.cur=None
        with s.it('sash'):
            for i in range(3): x=lerp(x0,x1,i/2); s.box(x-.022,x+.022,y0,y0+h,zf-.02,zf+.03,fr,.005)
            for i in range(5): y=lerp(y0,y0+h,i/4); s.box(x0,x1,y-.018,y+.018,zf-.02,zf+.03,fr,.005)
        s.lamp((cx,y0+h*.55,zb+.02),26*moon*w_*h,(.42,.58,1.0),w_*.9,'AREA',(0,-.55,1),h*.9)
        if s.cur is not None: s.cur=None
        if curt:
          with s.it('curtains',part='cloth'): s.curtain(x0-.10,y0+h+.22,y0-.95 if y0>.9 else .03,.50,zw+.17,curt,1,.45); s.curtain(x1+.10,y0+h+.22,y0-.95 if y0>.9 else .03,.50,zw+.17,curt,2,.45); s.mesh(tube([[x0-.42,y0+h+.25,zw+.17],[x1+.42,y0+h+.25,zw+.17]],[.016,.016],10,6),s.glowless('brass'))
        s.cur=old
    def glowless(s,n):
        if n not in s.M: t=newmat(n); t.n('ShaderNodeOutputMaterial',{'Surface':t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.26,.17,.07,1),'Roughness':.4,'Metallic':.6}).outputs[0]}); s.M[n]=t.m
        return s.M[n]
    def candle(s,x,y,z,h=.18,e=5.0):
      with s.it('candle'): s.mesh(tube([[x,y,z],[x,y+h,z]],[.016,.014],10,5),s.cloth('wax',(150,140,116),(196,186,160))); s.mesh(ball((x,y+h+.030,z),(.010,.026,.010),None,10,8),s.glow('fl',(1.,.55,.18),26.)); s.lamp((x,y+h+.07,z),e,(1.,.56,.24),.03)
    def stairs(s,xf,xt,y0,y1,zc,wd,wY,wZ,wS,br,cp,n=19):
        """from the foot (xf) to the head (xt). The near rail goes to the front picture"""
        d=np.sign(xt-xf); X=abs(xt-xf); H=y1-y0; run,rise=X/n,H/n; za,zb=zc-wd/2,zc+wd/2; o=-rise*.35; T=[];R=[];C=[];B=[]; old=s.cur; s.cur=None; fl=s.it('flight'); fl.__enter__()
        px=lambda u: xf+d*u
        bx=lambda u0,u1,a,b,c,e,bv=.01,sd=0: box(((px(u0)+px(u1))/2,(a+b)/2,(c+e)/2),(abs(u1-u0),b-a,e-c),bv,1,0,sd)
        for i in range(n):
            u=i*run; y=y0+(i+1)*rise+o; T.append(bx(u-.035,u+run+.01,y-.042,y,za-.02,zb+.03,.012)); R.append(bx(u,u+.02,y-rise,y-.042,za,zb,.003)); C.append(bx(u-.042,u+run,y,y+.011,zc-.31,zc+.31,.004)); C.append(bx(u-.012,u,y-rise+.01,y-.03,zc-.31,zc+.31,.003)); hh=max(y0+.02,y-.05); B.append(bx(u,u+run+.001,y0,hh,zb-.03,zb-.005,.003,i))
        s.mesh(join(T),wY,None,False); s.mesh(join(R),wY,None,False); s.mesh(join(C),cp,None,False); s.mesh(join(B),wZ,None,False)
        def beam(u0,a,u1,b,w_,h,z,m,g=None): L=math.hypot(u1-u0,b-a); an=math.atan2(b-a,(u1-u0)*d); q=box((0,0,0),(L,h,w_),.010,2); M=np.array([[math.cos(an),-math.sin(an),0],[math.sin(an),math.cos(an),0],[0,0,1]]); s.mesh((q[0]@M.T+A3((px(u0)+px(u1))/2,(a+b)/2,z),q[1],q[2]),m,g,False)
        beam(-.06,y0+o,X,y1+o,.07,.26,zb+.01,wS); s.box(min(xf,xt),max(xf,xt),y0,y0+.14,zb-.01,zb+.04,wY)
        for k in range(1,6):
            u=X*k/5.; yy=y0+u*H/X-.18; s.box(px(u)-.045,px(u)+.045,y0,yy,zb-.02,zb+.035,wZ)
            if k<5: u0,u1=u+.11,X*(k+1)/5.-.11; h=u0*H/X-.44; a,b=sorted((px(u0),px(u1))); s.box(a,b,y0+.22,y0+.16+h,zb-.02,zb+.022,wZ,.016)
        fl.__exit__(None,None,None)
        for z,g in((za+.03,None),(zb-.045,'front')):
          with s.it('rail',game=g or 'back'):
            L=[]
            for i in range(n):
                y=y0+(i+1)*rise+o
                for q in(.22,.72): u=(i+q)*run; L.append(turnedY(px(u),z,y,y0+u*H/X+.90))
            s.mesh(join(L),wZ); s.mesh(tube([[px(u),y0+u*H/X+.91,z] for u in np.linspace(-.02,X-.03,12)],[.036]*12,14,30,1.2,side=A3(0,0,1)),wS)
            for u,y,h in((-.09,y0,1.10),(X+.05,y1,1.12)): s.box(px(u)-.055,px(u)+.055,y,y+h,z-.055,z+.055,wZ,.012); s.box(px(u)-.07,px(u)+.07,y+h,y+h+.03,z-.07,z+.07,wZ,.008); s.mesh(ball((px(u),y+h+.085,z),(.058,.062,.058),None,18,12),br)
def turnedY(x,z,y0,y1,r=.020): p=[1.5,1.5,.8,1.25,.75,.95,1.45,1.2,.8,.75,1.25,.8,1.4,1.4]; return tube([[x,y,z] for y in np.linspace(y0,y1,len(p))],[r*q for q in p],8,26,side=A3(0,0,1))
def fireplace(s,cx,zw,big=1.0):
  with s.it('hearth'):
    st=s.tile('medieval_blocks_05',.75,(.78,.76,.76),name='fst'); mb=s.wood('mant',(30,19,16),(86,55,42),(2,24,24)); w_,h,d=1.15*big,1.02,.62; x0,x1=cx-w_/2,cx+w_/2; so=s.tile('medieval_blocks_05',.9,(.10,.09,.10),name='soot')
    s.box(x0-.34,x0,0,h+.30,zw,zw+d,st,.02,.004,1); s.box(x1,x1+.34,0,h+.30,zw,zw+d,st,.02,.004,2); s.box(x0-.36,x1+.36,h,h+.34,zw,zw+d+.03,st,.02,.004,3); s.box(x0-.46,x1+.46,h+.34,h+.44,zw,zw+d+.16,mb,.014)
    s.box(x0-.22,x1+.22,h+.44,4.40,zw,zw+d*.72,st,.02,.004,4); s.slab(x0,x1,0,h,zw+.02,zw+.04,so); s.box(x0-.30,x1+.30,-.02,.05,zw,zw+d+.42,st,.015,.003,5)
    wd=s.wood('log',(16,10,8),(60,38,26),(2,20,20)); R=np.random.RandomState(4)
    for i in range(6): a=R.uniform(-.5,.5); s.mesh(tube([[cx-.32*math.cos(a)+R.uniform(-.1,.1),.12+.055*(i//2),zw+.24+R.uniform(-.06,.10)],[cx+.32*math.cos(a),.12+.055*(i//2)+R.uniform(-.02,.05),zw+.24+.3*math.sin(a)]],[.045,.038],9,8),wd)
    s.mesh(join([ball((cx+R.uniform(-.3,.3),.09+R.uniform(0,.05),zw+.26+R.uniform(-.1,.1)),R.uniform(.02,.05),None,8,6) for _ in range(34)]),s.glow('coal',(1.,.22,.04),9.))
    for i in range(7):
        x=cx+R.uniform(-.24,.24); hh=R.uniform(.16,.42); P=[[x+.03*math.sin(q*5+i),.14+hh*q,zw+.26+.03*math.cos(q*4+i)] for q in np.linspace(0,1,7)]; s.mesh(tube(P,[.045,.055,.05,.04,.03,.016,.003],8,14,.5),s.glow('flame',(1.,.42,.10),7.))['lit']=1
    s.lamp((cx,.38,zw+.42),95*big,(1.,.45,.16),.22); return h+.44,zw+d*.5
def books(s,cx,z,ys=(.05,.38,.68,1.02,1.37,1.79),w_=1.02,seed=3):
    R=np.random.RandomState(seed); C=[((34,20,18),(84,44,36)),((20,26,34),(56,70,86)),((26,32,24),(72,82,58)),((40,32,22),(110,88,58)),((26,18,28),(70,50,74))]
    for k,y in enumerate(ys):
        L=[[] for _ in C]; x=cx-w_/2+R.uniform(0,.05)
        while x<cx+w_/2-.05:
            t=R.uniform(.018,.05); h=R.uniform(.17,.275); lean=R.uniform(-.02,.02) if R.rand()<.8 else R.uniform(.10,.2)
            if R.rand()<.14: x+=R.uniform(.03,.14); continue
            q=box((0,h/2,0),(t,h,R.uniform(.15,.2)),.004,2,.001,int(R.randint(99))); c_,s_=math.cos(lean),math.sin(lean); M=np.array([[c_,s_,0],[-s_,c_,0],[0,0,1]]); L[R.randint(len(C))].append((q[0]@M.T+A3(x+t/2,y,z+R.uniform(-.02,.03)),q[1],q[2])); x+=t+abs(lean)*h*.6+.002
        with s.it('books'):
            for i,q in enumerate(L):
                if q: s.mesh(join(q),s.cloth('bk%d'%i,*C[i]),None,False)
# ------------------------------------------------------------------ Maison Aubert. x 0..20 is 27000..29000 in the world
def house(s):
    ZW=-3.6; ZF=1.5; DP=s.tile('dark_paneled_wood',.55,(.82,.74,.72)); wY=s.wood('wy',(38,24,20),(104,66,48),(24,24,2.2)); wX=s.wood('wx',(36,24,20),(98,64,48),(2.0,24,24)); wZ=s.wood('wz',(30,19,17),(82,52,40),(24,24,2.0)); wS=s.wood('ws',(34,21,18),(96,60,45),(3.0,24,8.0)); br=s.glowless('brass'); cp=angel.carpet('cp'); 
    pa=s.paper('green',(44,54,52),(78,86,74)); pb=s.paper('rose',(66,44,50),(104,72,72),1.9); pl=s.tile('castle_wall_slates',.5,(.60,.60,.66)); red=s.cloth('red',(44,7,12),(112,20,28)); grey=s.cloth('grey',(70,74,90),(140,146,164)); lin_=s.cloth('linen',(120,122,132),(196,198,206))
    def wall(x0,x1,y0,y1,holes,m,wain=1.15):
        xs=sorted({x0,x1,*[h[0] for h in holes],*[h[1] for h in holes]})
        for a,b in zip(xs[:-1],xs[1:]):
            h=[q for q in holes if q[0]<=a+1e-6 and q[1]>=b-1e-6]
            if h: s.slab(a,b,y0,h[0][2],ZW-.45,ZW,m); s.slab(a,b,h[0][3],y1,ZW-.45,ZW,m)
            else: s.slab(a,b,y0,y1,ZW-.45,ZW,m)
        for a,b in zip(xs[:-1],xs[1:]):
            h=[q for q in holes if q[0]<=a+1e-6 and q[1]>=b-1e-6]; top=min(y0+wain,h[0][2]-.08) if h else y0+wain
            if top>y0+.2: s.slab(a,b,y0,top,ZW,ZW+.035,DP); s.box(a,b,top,top+.05,ZW,ZW+.075,wX,.012)
            s.box(a,b,y0,y0+.16,ZW,ZW+.06,wX,.012)
        s.box(x0,x1,y1-.16,y1,ZW,ZW+.12,wX,.02)
    W1=(3.45,4.55,1.0,3.35); W2=(6.90,7.90,4.70+1.0,4.70+3.1); D1=(.55,1.65,0,2.35); D2=(.60,1.60,4.70,4.70+2.2)
    sh=s.it('shell',shell=True); sh.__enter__()
    wall(0,20,0,4.40,[W1],pa); wall(0,14,4.70,9.30,[W2],pb); wall(14,20,4.40,9.30,[(15.9,17.9,5.2,7.9)],pa,.0)
    s.slab(-.4,0,-.4,9.6,ZW-.4,ZF,pl); s.slab(20,20.4,-.4,9.6,ZW-.4,ZF,pl)
    s.planks(0,20,0,ZW,ZF,wX,.17,seed=1); s.slab(0,20,-.45,-.04,ZW,ZF-.02,wX); s.slab(-.4,20.4,-3.2,-.45,ZW,ZF-.10,s.tile('medieval_blocks_05',.42,(.34,.35,.40),name='found'))
    s.planks(0,14.05,4.70,ZW,.95,wX,.17,seed=2); s.slab(0,14.0,4.36,4.40,ZW,.95,wX)
    for i in range(12): x=.35+i*1.21; s.box(x-.07,x+.07,4.40,4.665,ZW,.93,wZ,.012,.002,i)
    s.box(0,14.08,4.36,4.69,.93,1.02,wX,.014); s.box(13.98,14.10,4.36,4.69,ZW,1.0,wX,.014)
    s.slab(0,20,9.30,9.55,ZW,.95,wX)
    for i in range(17): x=.35+i*1.21; s.box(x-.08,x+.08,9.06,9.30,ZW,.93,wZ,.012,.002,i+20)
    for x in (.12,5.35,10.05,13.9,19.88): s.box(x-.11,x+.11,0,4.40,ZW,ZW+.16,wZ,.016,.003,int(x*7)); s.box(x-.11,x+.11,4.70,9.3,ZW,ZW+.16,wZ,.016,.003,int(x*9))
    s.window((W1[0]+W1[1])/2,W1[2],W1[1]-W1[0],W1[3]-W1[2],ZW,curt=red); s.window((W2[0]+W2[1])/2,W2[2],W2[1]-W2[0],W2[3]-W2[2],ZW,curt=grey,moon=.8)
    # a room behind the upper wall, where somebody may stand
    s.slab(15.9,17.9,5.18,7.92,ZW-2.0,ZW-1.95,s.paper('back',(30,28,36),(52,48,56))); s.slab(15.86,15.9,5.2,7.9,ZW-2,ZW,pl); s.slab(17.9,17.94,5.2,7.9,ZW-2,ZW,pl); s.slab(15.9,17.9,5.16,5.2,ZW-2,ZW,wX); s.slab(15.9,17.9,7.9,7.94,ZW-2,ZW,wX); s.lamp((16.5,7.2,ZW-1.0),10,(1.,.55,.25),.1);  s.box(15.7,18.1,5.05,5.2,ZW-.05,ZW+.2,wX)
    sh.__exit__(None,None,None)
    with s.it('curtains',part='cloth'): s.curtain(15.95,8.1,5.0,.55,ZW+.14,red,5,.3); s.curtain(17.85,8.1,5.0,.55,ZW+.14,red,6,.3)
    s.stairs(18.5,14.0,0,4.70,-.45,1.15,wY,wZ,wS,br,cp)
    # the lower room
    def door(cx,y,w_=1.02,h=2.2):
        s.box(cx-w_/2-.12,cx-w_/2,y,y+h+.12,ZW,ZW+.12,wZ,.012); s.box(cx+w_/2,cx+w_/2+.12,y,y+h+.12,ZW,ZW+.12,wZ,.012); s.box(cx-w_/2-.16,cx+w_/2+.16,y+h,y+h+.16,ZW,ZW+.16,wX,.014); L=[box((cx-w_/2+(i+.5)*w_/5,y+h/2,ZW+.03),(w_/5-.008,h-.02,.05),.006,1,0,i) for i in range(5)]; s.mesh(join(L),wZ,None,False)
        for yy in(.35,1.55): s.box(cx-w_/2+.03,cx+w_/2-.03,y+yy,y+yy+.07,ZW+.05,ZW+.075,s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron'),.006)
        s.mesh(ball((cx+w_/2-.13,y+1.02,ZW+.10),.035,None,14,10),br)
    with s.it('door'): door(1.10,0)
    with s.it('door'): door(1.10,4.70)
    s.ph('wooden_bookshelf_worn',2.35,0,ZW+.32,h=2.25,dark=.9); books(s,2.35,ZW+.36); s.lamp((2.3,2.6,-1.2),5,(.45,.56,.95),.6); s.ph('vintage_grandfather_clock_01',5.90,0,ZW+.34,h=2.35,dark=.85)
    with s.it('rug'): s.planks(6.2,9.4,.012,-2.9,-.75,cp if False else s.cloth('rug',(40,12,18),(96,30,34)),.6,.012,seed=9)
    s.part='table'; s.ph('WoodenTable_01',7.75,0,-1.75,h=.80,k=1.,dark=.8); s.ph('painted_wooden_chair_01',6.70,0,-1.65,h=1.02,ry=80,dark=.55); s.ph('painted_wooden_chair_01',8.85,0,-1.9,h=1.02,ry=-105,dark=.55); s.ph('painted_wooden_chair_01',7.9,0,-2.65,h=1.02,ry=8,dark=.5)
    s.ph('brass_candleholders',7.75,.80,-1.75,h=.34); s.lamp((7.75,1.28,-1.7),22,(1.,.56,.24),.05); s.ph('book_encyclopedia_set_01',7.2,.80,-1.6,h=.20,ry=20); s.ph('brass_goblets',8.25,.80,-1.85,h=.15); s.part=None
    with s.it('chandelier',part='chand'): s.ph('Chandelier_01',7.60,2.62,-1.6,h=1.30); s.mesh(tube([[7.60,3.85,-1.6],[7.60,4.40,-1.6]],[.012,.012],8,5),br)
    s.lamp((7.60,2.95,-1.6),46,(1.,.58,.27),.30)
    top,zz=fireplace(s,10.40,ZW); s.ph('mantel_clock_01',10.40,top,zz,h=.34); s.candle(9.86,top,zz,.20,4); s.candle(10.96,top,zz,.14,4)
    def frame(n,cx,cy,h,z=ZW+.03,part=None):
      with s.it('picture',part=part):
        f,sz=s.ph('fancy_picture_frame_02',cx,cy-h/2,z,h=h,tris=5000); w_=h*.80; P=np.array([[[cx-w_*.40,cy+h*.40,z+.05],[cx+w_*.40,cy+h*.40,z+.05]],[[cx-w_*.40,cy-h*.40,z+.05],[cx+w_*.40,cy-h*.40,z+.05]]]); 
        q=sheet(P); q=(q[0],q[1],np.array([[.10,.90],[.90,.90],[.10,.10],[.90,.10]])); s.mesh(q,s.pic(n,.35),None,False)
    frame('portrait_moon_1',8.95,2.35,1.05,part='pic1'); frame('portrait_moon_2',5.6,4.70+1.95,1.10,part='pic2')
    # the cellar door: an arch of stone, planks, three rings of brass
    ar=s.it('cellar door'); ar.__enter__()
    st=s.tile('medieval_blocks_05',.75,(.70,.69,.72),name='arch'); cx=12.90; R_=.98
    for i in range(11): a=math.pi*(i+.5)/11; q=box((0,0,0),(.30,.36,.34),.02,1,.004,i); M=np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]]); s.mesh((q[0]@M.T+A3(cx+math.cos(a)*(R_+.13),1.55+math.sin(a)*(R_+.13),ZW+.12),q[1],q[2]),st,None,False)
    for i in range(5):
        for sx in(-1,1): s.box(cx+sx*(R_+.13)-.17,cx+sx*(R_+.13)+.17,i*.31,(i+1)*.31-.006,ZW-.04,ZW+.29,st,.02,.004,i*3+sx)
    L=[]
    for i in range(7): x=cx-R_+(i+.5)*2*R_/7; h=1.55+math.sqrt(max(.02,R_*R_-(x-cx)**2)); L.append(box((x,h/2,ZW+.02),(2*R_/7-.008,h,.06),.006,1,0,i))
    s.mesh(join(L),wZ,None,False)
    for r in(.20,.33,.46): a=np.linspace(0,2*np.pi,60); s.mesh(tube(np.stack([cx+np.cos(a)*r,1.42+np.sin(a)*r,np.full(60,ZW+.075)],1),[.018]*60,8),br)
    ar.__exit__(None,None,None)
    s.ph('wooden_barrels_01',19.25,0,-2.7,h=.95,dark=.7); s.ph('wooden_bucket_01',18.95,0,-1.5,h=.36,dark=.7)
    # her sister's room
    U=4.70; s.ph('GothicCabinet_01',3.40,U,ZW+.36,h=2.1,dark=.8); s.ph('GothicBed_01',10.40,U,-2.15,h=2.0,ry=90,dark=.85,tris=14000); s.ph('WoodenTable_01',13.0,U,-2.7,h=.78,dark=.75); s.ph('painted_wooden_chair_01',12.55,U,-1.75,h=1.0,ry=170,dark=.5); s.ph('wooden_candlestick',13.25,U+.78,-2.7,h=.26); s.lamp((13.25,U+1.18,-2.65),20,(1.,.56,.24),.04); s.ph('book_encyclopedia_set_01',12.75,U+.78,-2.8,h=.18,ry=-14); s.ph('ornate_mirror_01',8.75,U+1.0,ZW+.08,h=1.35,dark=.7)
    with s.it('rug'): s.planks(8.6,12.0,U+.012,-2.7,-.5,s.cloth('rug2',(34,34,54),(84,84,112)),.6,.012,seed=3)
    s.lamp((4.0,U+3.6,-1.5),9,(.45,.56,.95),.8); s.lamp((16.8,6.4,-1.0),12,(.45,.56,.95),1.2)
def plaster(s,name,c0,c1,dirt=(30,24,20)):
    """lime on an old wall: smoke under the ceiling, damp from below, cracks"""
    if name in s.M: return s.M[name]
    t=newmat(name); tc=t.n('ShaderNodeTexCoord'); O=tc.outputs['Object']; nz=lambda sc,d=6,r=.6,dist=0.: t.n('ShaderNodeTexNoise',{'Vector':O,'Scale':sc,'Detail':d,'Roughness':r,'Distortion':dist}).outputs[0]
    big,mid,fine=nz(.8,6,.65),nz(3.2,7,.65),nz(24,4); r=t.n('ShaderNodeValToRGB',{0:t.math('ADD',t.math('MULTIPLY',big,.55),t.math('MULTIPLY',mid,.45))}); e=r.color_ramp.elements; e[0].position=.36; e[0].color=(*lin(c0),1); e[1].position=.62; e[1].color=(*lin(c1),1)
    st=t.n('ShaderNodeMapping',{'Vector':O,'Scale':(3.2,3.2,.7)}); run=t.n('ShaderNodeTexNoise',{'Vector':st.outputs[0],'Scale':1,'Detail':6,'Distortion':.6}).outputs[0]; cr=nz(1.7,9,.55,1.2); crack=t.n('ShaderNodeMapRange',{'Value':t.math('ABSOLUTE',t.math('SUBTRACT',cr,.5)),'From Min':.0,'From Max':.006,'To Min':.30,'To Max':1.}).outputs[0]
    ao=t.n('ShaderNodeAmbientOcclusion',{'Distance':.7},samples=5); a=t.n('ShaderNodeMapRange',{'Value':ao.outputs['AO'],'From Min':.3,'From Max':1.,'To Min':.30,'To Max':1.}).outputs[0]
    g=t.math('MULTIPLY',t.math('MULTIPLY',t.n('ShaderNodeMapRange',{'Value':run,'From Min':.56,'From Max':.76,'To Min':1.,'To Max':.60}).outputs[0],a),crack); m=t.n('ShaderNodeMix',{0:g,'A':(*lin(dirt),1),'B':r.outputs[0]},data_type='RGBA'); col=[o for o in m.outputs if o.type=='RGBA'][0]
    bp=t.n('ShaderNodeBump',{'Strength':.45,'Distance':.02,'Height':t.math('ADD',t.math('MULTIPLY',mid,1.),t.math('MULTIPLY',fine,.25))}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':.95,'Normal':bp.outputs[0],'Specular IOR Level':.12}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); s.M[name]=t.m; return t.m
def wall_(s,ZW,x0,x1,y0,y1,holes,m,wain=None,rail=None,wm=1.15,top=True):
    xs=sorted({x0,x1,*[h[0] for h in holes],*[h[1] for h in holes]}); H=lambda a,b: [q for q in holes if q[0]<=a+1e-6 and q[1]>=b-1e-6]
    for a,b in zip(xs[:-1],xs[1:]):
        h=H(a,b)
        if h: s.slab(a,b,y0,h[0][2],ZW-.45,ZW,m); s.slab(a,b,h[0][3],y1,ZW-.45,ZW,m)
        else: s.slab(a,b,y0,y1,ZW-.45,ZW,m)
        if wain:
            t=min(y0+wm,h[0][2]-.08) if h else y0+wm
            if t>y0+.2: s.slab(a,b,y0,t,ZW,ZW+.035,wain); s.box(a,b,t,t+.05,ZW,ZW+.075,rail,.012)
        if rail: s.box(a,b,y0,y0+.16,ZW,ZW+.06,rail,.012)
    if rail and top: s.box(x0,x1,y1-.16,y1,ZW,ZW+.12,rail,.02)
def door_(s,cx,y,ZW,wZ,wX,br,w_=1.02,h=2.2):
    with s.it('door'):
        s.box(cx-w_/2-.12,cx-w_/2,y,y+h+.12,ZW,ZW+.12,wZ,.012); s.box(cx+w_/2,cx+w_/2+.12,y,y+h+.12,ZW,ZW+.12,wZ,.012); s.box(cx-w_/2-.16,cx+w_/2+.16,y+h,y+h+.16,ZW,ZW+.16,wX,.014); s.mesh(join([box((cx-w_/2+(i+.5)*w_/5,y+h/2,ZW+.03),(w_/5-.008,h-.02,.05),.006,1,0,i) for i in range(5)]),wZ,None,False)
        for yy in(.35,1.55): s.box(cx-w_/2+.03,cx+w_/2-.03,y+yy,y+yy+.07,ZW+.05,ZW+.075,s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron'),.006)
        s.mesh(ball((cx+w_/2-.13,y+1.02,ZW+.10),.035,None,14,10),br)
def bottles(s,x0,x1,y,z,seed=0,n=9):
    R=np.random.RandomState(seed); C=[((14,24,18),(30,52,36)),((30,20,10),(74,48,22)),((22,26,34),(58,70,84))]; L=[[] for _ in C]; x=x0+.04
    while x<x1-.03:
        if R.rand()<.22: x+=R.uniform(.06,.16); continue
        r,h=R.uniform(.030,.045),R.uniform(.20,.32); P=[[x,y+h*q,z+R.uniform(-.03,.03)*0] for q in(0,.02,.58,.70,.78,1.)]; L[R.randint(3)].append(tube(P,[r*.9,r,r,r*.45,r*.33,r*.36],10,14)); x+=2*r+R.uniform(.008,.03)
    with s.it('bottles'):
        for i,q in enumerate(L):
            if q: s.mesh(join(q),s.cloth('bot%d'%i,*C[i]))
# ------------------------------------------------------------------ L'Auberge du Croissant. x 0..20 is 30000..32000 in the world
def inn(s):
    ZW=-3.6; ZF=1.5; U=4.70; wY=s.wood('wy',(30,22,20),(82,58,46),(24,24,2.2)); wX=s.wood('wx',(26,20,18),(74,52,42),(2.0,24,24)); wZ=s.wood('wz',(20,15,14),(58,41,34),(24,24,2.0)); wS=s.wood('ws',(28,20,18),(80,55,44),(3.0,24,8.0)); br=s.glowless('brass'); cp=s.cloth('runner',(26,30,26),(64,70,56)); red=s.cloth('red',(44,7,12),(104,20,28)); green=s.cloth('dgreen',(16,30,24),(44,70,54))
    pa=plaster(s,'lime',(128,116,98),(188,176,150)); pb=plaster(s,'lime2',(98,102,110),(156,160,162)); pl=s.tile('castle_wall_slates',.5,(.56,.56,.62)); DP=s.tile('dark_paneled_wood',.55,(.62,.55,.52)); W1=(14.95,15.95,1.05,3.2); W2=(16.7,17.7,U+1.0,U+3.0); N=(2.2,4.2,5.2,7.9)
    with s.it('shell',shell=True):
        wall_(s,ZW,0,20,0,4.40,[W1],pa,DP,wX,1.0); wall_(s,ZW,6,20,U,9.30,[W2],pb,None,wX); wall_(s,ZW,0,6,4.40,9.30,[N],pa,None,wX)
        s.slab(-.4,0,-.4,9.6,ZW-.4,ZF,pl); s.slab(20,20.4,-.4,9.6,ZW-.4,ZF,pl); s.planks(0,20,0,ZW,ZF,wX,.24,seed=11); s.slab(0,20,-.45,-.04,ZW,ZF-.02,wX); s.slab(-.4,20.4,-3.2,-.45,ZW,ZF-.10,s.tile('medieval_blocks_05',.42,(.34,.35,.40),name='found')); s.planks(5.95,20,U,ZW,.95,wX,.24,seed=12); s.slab(6,20,4.36,4.40,ZW,.95,wX)
        for i in range(12): x=6.3+i*1.21; s.box(x-.08,x+.08,4.38,4.665,ZW,.93,wZ,.016,.005,i)
        s.box(5.92,20,4.36,4.69,.93,1.02,wX,.014); s.box(5.90,6.02,4.36,4.69,ZW,1.0,wX,.014); s.slab(0,20,9.30,9.55,ZW,.95,wX)
        for i in range(17): x=.35+i*1.21; s.box(x-.09,x+.09,9.04,9.30,ZW,.93,wZ,.016,.005,i+20)
        # the timber frame shows in the lime
        for x in (.12,6.0,8.9,11.35,16.55,19.88): s.box(x-.12,x+.12,0,4.40,ZW,ZW+.15,wZ,.02,.006,int(x*7))
        for x in (.12,6.0,9.3,12.0,14.6,19.88): s.box(x-.12,x+.12,U,9.3,ZW,ZW+.15,wZ,.02,.006,int(x*9))
        for a,b,c,d in((6.1,2.2,8.8,4.2),(16.7,4.2,19.7,2.2),(6.1,U+4.4,9.2,U+2.4),(12.1,U+2.3,14.5,U+4.4),(.3,4.6,2.0,6.6)):
            L=math.hypot(c-a,d-b); an=math.atan2(d-b,c-a); q=box((0,0,0),(L,.17,.10),.014,3,.004,3); M=np.array([[math.cos(an),-math.sin(an),0],[math.sin(an),math.cos(an),0],[0,0,1]]); s.mesh((q[0]@M.T+A3((a+c)/2,(b+d)/2,ZW+.05),q[1],q[2]),wZ,None,False)
        for y in(U+2.35,): s.box(6,20,y-.07,y+.07,ZW,ZW+.09,wZ,.014,.004,4)
        s.window((W1[0]+W1[1])/2,W1[2],1.0,W1[3]-W1[2],ZW,curt=green); s.window((W2[0]+W2[1])/2,W2[2],1.0,W2[3]-W2[2],ZW,curt=red,moon=.8)
        s.slab(N[0],N[1],5.18,7.92,ZW-2.0,ZW-1.95,plaster(s,'backl',(40,38,40),(70,66,62))); s.slab(N[0]-.04,N[0],5.2,7.9,ZW-2,ZW,pl); s.slab(N[1],N[1]+.04,5.2,7.9,ZW-2,ZW,pl); s.slab(N[0],N[1],5.16,5.2,ZW-2,ZW,wX); s.slab(N[0],N[1],7.9,7.94,ZW-2,ZW,wX); s.box(N[0]-.2,N[1]+.2,5.05,5.2,ZW-.05,ZW+.2,wX)
    s.lamp((3.0,7.3,ZW-1.0),8,(1.,.55,.25),.1)
    with s.it('curtains',part='cloth'): s.curtain(N[0]+.05,8.1,5.0,.55,ZW+.14,green,5,.3); s.curtain(N[1]-.05,8.1,5.0,.55,ZW+.14,green,6,.3)
    s.stairs(1.5,6.0,0,U,-.45,1.15,wY,wZ,wS,br,cp); door_(s,10.0,0,ZW,wZ,wX,br,1.15,2.3); door_(s,18.8,U,ZW,wZ,wX,br)
    for cx,sd in((7.6,0),(16.4,1)):
        s.ph('WoodenTable_01',cx,0,-1.75,h=.80,dark=.55); s.ph('painted_wooden_chair_01',cx-1.15,0,-1.7,h=1.0,ry=84+sd*9,dark=.34); s.ph('painted_wooden_chair_01',cx+1.1,0,-1.95,h=1.0,ry=-100,dark=.34); s.ph('brass_goblets',cx-.42,.80,-1.65,h=.15,ry=40*sd); s.ph('wooden_candlestick',cx+.1,.80,-1.8,h=.26); s.lamp((cx+.1,1.22,-1.75),17,(1.,.56,.24),.05)
    s.lamp((11.35,2.6,-1.5),6,(.45,.56,.95),.8); s.ph('Chandelier_01',12.2,2.75,-1.6,h=1.2,ry=20); s.lamp((12.2,3.05,-1.6),30,(1.,.58,.27),.30); s.mesh(tube([[12.2,3.9,-1.6],[12.2,4.4,-1.6]],[.012,.012],8,5),br)
    top,zz=fireplace(s,13.30,ZW,.92); s.candle(12.85,top,zz,.16,4); s.ph('mantel_clock_01',13.55,top,zz,h=.30)
    # the bar
    s.ph('wooden_bookshelf_worn',18.55,0,ZW+.32,h=2.25,dark=.7)
    for k,y in enumerate((.72,1.04,1.39,1.80)): bottles(s,18.08,19.02,y,ZW+.36,k+3)
    with s.it('bar'):
        s.box(17.35,19.95,0,1.02,-2.25,-2.12,wZ,.012); s.box(17.35,17.47,0,1.02,-2.7,-2.12,wZ,.012); s.box(17.22,20,1.02,1.09,-2.78,-1.98,wX,.02)
        for i in range(5): x=17.6+i*.5; s.box(x,x+.4,.16,.88,-2.13,-2.09,wZ,.02)
    bottles(s,17.5,18.0,1.09,-2.45,9); s.ph('brass_goblets',19.3,1.09,-2.35,h=.14)
    s.ph('wooden_barrels_01',.95,0,-2.75,h=1.0,dark=.6); s.ph('wooden_barrels_01',5.2,0,-3.0,h=.95,ry=70,dark=.6)
    # upstairs: the bed nobody has made
    s.ph('GothicBed_01',10.80,U,-2.15,h=1.9,ry=90,dark=.7,tris=14000); s.ph('GothicCabinet_01',13.30,U,ZW+.36,h=2.1,dark=.65); s.ph('painted_wooden_chair_01',8.2,U,-2.9,h=1.0,ry=25,dark=.34); s.lamp((13.0,U+2.6,-2.6),16,(1.,.56,.24),.05); s.candle(13.05,U+2.1,ZW+.40,.20,3)
    with s.it('picture',part='pic3'):
        f,sz=s.ph('fancy_picture_frame_02',15.6,U+1.95-.55,ZW+.03,h=1.10,tris=5000); w_=.88; cy=U+1.95; P=np.array([[[15.6-w_*.40,cy+.44,ZW+.08],[15.6+w_*.40,cy+.44,ZW+.08]],[[15.6-w_*.40,cy-.44,ZW+.08],[15.6+w_*.40,cy-.44,ZW+.08]]]); q=sheet(P); s.mesh((q[0],q[1],np.array([[.10,.90],[.90,.90],[.10,.10],[.90,.10]])),s.pic('portrait_moon_3',.35),None,False)
    s.lamp((7.5,U+3.4,-1.5),8,(.45,.56,.95),.8); s.lamp((3.2,6.4,-1.0),12,(.45,.56,.95),1.2)
# ------------------------------------------------------------------ her room under the roof. x 0..15 is 42000..43500 in the world
def attic(s):
    ZW=-3.6; ZF=1.4; YW=3.0; YT=4.75; ZT=1.0; wY=s.wood('wy',(28,22,22),(78,58,50),(24,24,2.2)); wX=s.wood('wx',(28,22,22),(82,62,52),(2.0,24,24)); wZ=s.wood('wz',(24,19,19),(70,52,44),(24,24,2.0)); br=s.glowless('brass'); DP=s.tile('dark_paneled_wood',.55,(.70,.66,.70))
    pa=s.paper('blue',(46,54,72),(82,92,108),2.0); pl=s.tile('castle_wall_slates',.5,(.50,.52,.60)); gr=s.cloth('veil',(86,92,112),(158,164,184)); lin_=s.cloth('linen',(110,114,128),(184,188,200)); W=(8.95,10.25,.95,2.75); D=13.45
    k=(YT-YW)/(ZT-ZW); roof=lambda z: YW+(z-ZW)*k
    with s.it('shell',shell=True):
        wall_(s,ZW,0,15,0,YW+.02,[W],pa,DP,wX,.85,top=False); s.box(0,15,YW-.12,YW+.10,ZW-.02,ZW+.16,wX,.02,.004,2)
        for x0,x1 in((-.4,0),(15,15.4)): s.slab(x0,x1,-.4,5.4,ZW-.4,ZF,pl)
        s.planks(0,15,0,ZW,ZF,wX,.21,seed=21); s.slab(0,15,-.45,-.04,ZW,ZF-.02,wX); s.slab(-.4,15.4,-3.2,-.45,ZW,ZF-.10,s.tile('medieval_blocks_05',.42,(.34,.35,.40),name='found'))
        # boards of the roof, and the rafters that carry them
        n=17; R=np.random.RandomState(5)
        for i in range(n):
            z0,z1=ZW+(ZT-ZW)*i/n,ZW+(ZT-ZW)*(i+1)/n-.006; y0,y1=roof(z0)+.10,roof(z1)+.10; x=0.
            while x<15:
                l=min(R.uniform(2.4,4.6),15-x); P=np.array([[[x+.004,y0,z0],[x+l-.004,y0,z0]],[[x+.004,y1,z1],[x+l-.004,y1,z1]]]); q=s.mesh(sheet(P),wX,None,False); x+=l
                if q.data.polygons[0].normal.z>0: q.data.flip_normals()
        P=np.array([[[-.3,roof(ZW-.3)+.16,ZW-.3],[15.3,roof(ZW-.3)+.16,ZW-.3]],[[-.3,YT+.16,ZT],[15.3,YT+.16,ZT]]]); q=s.mesh(sheet(P),wX,None,False); q['pic']=1
        L=math.hypot(YT-YW,ZT-ZW); an=math.atan2(YT-YW,ZT-ZW)
        for i in range(14):
            x=.12+i*1.135; q=box((0,0,0),(.13,.17,L+.1),.014,3,.004,i); c_,s_=math.cos(an),math.sin(an); M=np.array([[1,0,0],[0,c_,s_],[0,-s_,c_]]); s.mesh((q[0]@M.T+A3(x,(YW+YT)/2-.02,(ZW+ZT)/2),q[1],q[2]),wZ,None,False)
        s.box(0,15,YT-.08,YT+.16,ZT-.10,ZT+.12,wX,.02,.004,7)
        for x in(3.0,8.1,11.0): s.box(x-.10,x+.10,0,YW,ZW,ZW+.13,wZ,.016,.004,int(x*3))
        s.window((W[0]+W[1])/2,W[2],W[1]-W[0],W[3]-W[2],ZW,deep=.55,curt=gr,moon=2.6)
        # the board over the head where the rain comes in is black
    with s.it('door'):
        s.box(D-.68,D-.55,0,2.24,ZW,ZW+.13,wZ,.012); s.box(D+.55,D+.68,0,2.24,ZW,ZW+.13,wZ,.012); s.box(D-.74,D+.74,2.12,2.30,ZW,ZW+.17,wX,.014); s.mesh(join([box((D-.55+(i+.5)*1.1/5,1.06,ZW+.03),(1.1/5-.008,2.12,.05),.006,1,0,i) for i in range(5)]),wZ,None,False); s.mesh(ball((D-.42,1.0,ZW+.10),.035,None,14,10),br); ir=s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron')
    with s.it('boards'):
        for y,a,l in((.62,.10,1.62),(1.22,-.13,1.70),(1.78,.05,1.58)):
            q=box((0,0,0),(l,.19,.035),.006,3,.006,int(y*9)); c_,s_=math.cos(a),math.sin(a); M=np.array([[c_,-s_,0],[s_,c_,0],[0,0,1]]); s.mesh((q[0]@M.T+A3(D,y,ZW+.19),q[1],q[2]),wY,None,False)
            for dx in(-l*.45,-l*.38,l*.38,l*.45): p=M@A3(dx,.03,.02)+A3(D,y,ZW+.19); s.mesh(ball(p,(.012,.012,.012),None,8,6),ir)
    b,sz=s.ph('GothicBed_01',4.30,0,-.62,h=1.85,ry=90,dark=.95,tris=16000); print('BED',np.round(sz,2)); s.ph('GothicCabinet_01',1.55,0,ZW+.38,h=2.15,dark=.85); s.ph('WoodenTable_01',7.05,0,-1.25,h=.74,dark=.85); s.ph('painted_wooden_chair_01',7.95,0,-1.5,h=.98,ry=-62,dark=.6); s.ph('ornate_mirror_01',11.75,.55,ZW+.10,h=1.75,dark=.9); s.ph('wooden_bucket_01',5.95,0,-2.6,h=.34,dark=.8); s.ph('wooden_bucket_01',2.65,0,-.9,h=.30,ry=50,dark=.7)
    s.ph('book_encyclopedia_set_01',7.45,.74,-1.45,h=.18,ry=-20); s.ph('mantel_clock_01',1.45,2.15,ZW+.40,h=.32)
    # the black water: it has come through the roof all night
    with s.it('wet'):
        if 'wet' not in s.M: t=newmat('wet'); t.n('ShaderNodeOutputMaterial',{'Surface':t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.004,.005,.008,1),'Roughness':.08,'Specular IOR Level':.6}).outputs[0]}); s.M['wet']=t.m
        for cx,cz,r,sd in((5.95,-2.5,.55,1),(3.4,.15,.62,2),(9.4,-2.9,.40,3)):
            q=np.random.RandomState(sd).uniform(0,6.28,4); a=np.linspace(0,2*np.pi,48,endpoint=False); rr=r*(1+.22*np.sin(2*a+q[0])+.14*np.sin(3*a+q[1])+.08*np.sin(5*a+q[2])); V=np.concatenate([[[cx,.006,cz]],np.stack([cx+rr*np.cos(a),np.full(48,.006),cz-rr*.62*np.sin(a)],1)]); me=bpy.data.meshes.new('w'); me.from_pydata(G(V).tolist(),[],[(0,i+1,(i+1)%48+1) for i in range(48)]); me.uv_layers.new(name='UVMap'); me.materials.append(s.M['wet']); o=s.link(bpy.data.objects.new('w',me))
            if o.data.polygons[0].normal.z<0: o.data.flip_normals()
    with s.it('drawings'):
        for i,x,y,h,a in((0,5.05,1.78,.46,.05),(1,5.75,1.62,.40,-.08),(2,6.45,1.95,.42,.03),(3,7.15,1.60,.40,.10),(4,2.55,1.72,.40,-.05)):
            w_=h*(240/300 if i%2 else 400/300); c_,s_=math.cos(a),math.sin(a); P=np.array([[[-w_/2,h/2,.0],[w_/2,h/2,.012]],[[-w_/2,-h/2,.02],[w_/2,-h/2,.0]]]); P=np.stack([P[...,0]*c_-P[...,1]*s_+x,P[...,0]*s_+P[...,1]*c_+y,P[...,2]+ZW+.045],-1); s.mesh((*sheet(P)[:2],np.array([[0,1],[1,1],[0,0],[1,0]],float)),s.pic(f'kid_{i}',.02),None,False)
    # a chest at the foot of the wall, a doll on it
    with s.it('chest'):
        s.box(9.75,10.95,0,.46,-3.42,-2.86,wX,.012,.003,3); s.box(9.72,10.98,.46,.58,-3.45,-2.83,wY,.03,.003,4)
        for x in(9.95,10.75): s.box(x-.03,x+.03,.02,.58,-2.85,-2.82,ir,.004)
    s.lamp((10.6,3.4,.6),9,(.45,.56,.95),1.0); s.lamp((3.5,3.5,.5),7,(.45,.56,.95),1.2); s.lamp((6.55,1.05,-1.0),5,(1.,.60,.30),.05)
# ------------------------------------------------------------------ pieces of a vault
def rotY(a): c,s_=math.cos(a),math.sin(a); return np.array([[c,0,s_],[0,1,0],[-s_,0,c]])
def rotZ(a): c,s_=math.cos(a),math.sin(a); return np.array([[c,-s_,0],[s_,c,0],[0,0,1]])
def rotX(a): c,s_=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s_],[0,s_,c]])
def put(g,p,R=None): return ((g[0] if R is None else g[0]@R.T)+A3(*p),g[1],g[2])
def statue(s,kind,x,y,z,k=1.,ry=0.,mat=None,name='statue'):
    P,_=angel.parts(kind); R=rotY(math.radians(ry)); L=[]
    for q in P: v,f,u=q['g']; v=np.asarray(v,float); L.append((np.stack([v[:,0],v[:,2],-v[:,1]],1)*k@R.T+A3(x,y,z),f,u))
    with s.it(name):
        for g in L: s.mesh(g,mat)
def skull(p,k=1.,ry=0.,tilt=0.,seed=0):
    """cranium, brow, cheeks, jaw; the holes are a mesh of their own (dark)"""
    R=rotY(ry)@rotZ(tilt); B=[ball((0,.085,-.01),(.074,.080,.092),None,18,14),ball((0,.040,.045),(.050,.044,.044),None,14,10),ball((.040,.052,.048),(.022,.016,.026),None,10,8),ball((-.040,.052,.048),(.022,.016,.026),None,10,8),box((0,.008,.046),(.062,.022,.052),.008,2),box((0,.075,.070),(.094,.016,.026),.007,2)]
    D=[ball((.027,.058,.076),(.017,.018,.014),None,10,8),ball((-.027,.058,.076),(.017,.018,.014),None,10,8),ball((0,.034,.090),(.008,.013,.008),None,8,6)]; f=lambda L: put((lambda j:(j[0]*k,j[1],j[2]))(join(L)),p,R); return f(B),f(D)
def bone(a,b,r=.014): a,b=A3(*a),A3(*b); d=(b-a)/np.linalg.norm(b-a); return join([tube([a,(a+b)/2,b],[r*1.05,r*.8,r*1.05],8,6),ball(a-d*.006,(r*1.7,)*3,None,8,6),ball(b+d*.006,(r*1.7,)*3,None,8,6)])
def sarcophagus(s,x,y,z,st,ry=0.,open_=.0,w_=2.15,d=.95,h=.92,seed=0,dark=None):
    R=rotY(ry); b=lambda c,q,bv=.02,wb=.004: put(box(c,q,bv,3,wb,seed),(x,y,z),R); L=[b((0,.06,0),(w_+.16,.12,d+.16)),b((0,h*.5,0),(w_,h-.10,d)),b((0,h-.03,0),(w_+.08,.09,d+.08))]
    for i in range(5): L.append(b((-w_/2+.2+i*(w_-.4)/4,h*.5,d/2+.012),(.05,h-.30,.03),.008))
    for i in range(4): L.append(b((-w_/2+.2+(i+.5)*(w_-.4)/4,h*.72,d/2+.012),((w_-.4)/4-.02,.05,.03),.008))
    with s.it('tomb'):
        s.mesh(join(L),st,None,False); q=put(box((0,0,0),(w_+.14,.13,d+.14),.035,4,.006,seed+3),(open_*.34,h+.075+open_*.05,open_*.30),rotY(open_*.42)@rotZ(-open_*.05)); s.mesh(put(q,(x,y,z),R),st,None,False)
        if not open_: s.mesh(put(join([ball((-.72,h+.22,0),(.12,.10,.13),None,14,10),ball((-.30,h+.19,0),(.34,.10,.24),None,18,12),ball((.35,h+.17,0),(.55,.07,.20),None,18,12)]),(x,y,z),R),st)
        elif dark: s.mesh(put(box((-w_*.24,h+.012,-.02),(w_*.4,.01,d*.7),.002,1),(x,y,z),R),dark,None,False)
def arch_(s,x0,x1,ys,rise,z0,z1,st,vs,n=28,deep=.5):
    """a barrel between two piers that runs into the depth, a ring of cut stones at its mouth, and the wall above"""
    cx,r=(x0+x1)/2,(x1-x0)/2; a=np.linspace(math.pi,0,n+1); X,Y=cx+r*np.cos(a),ys+rise*np.sin(a)**.92; Zs=np.linspace(z1,z0,7); P=np.stack([np.stack([X,Y,np.full(n+1,z)],1) for z in Zs]); o=s.mesh(sheet(P),st,None,True)
    if o.data.polygons[len(o.data.polygons)//2].normal.z>0: o.data.flip_normals()
    # the wall above the mouth
    T=np.full(n+1,9.2); P=np.stack([np.stack([X,T,np.full(n+1,z1)],1),np.stack([X,Y+.0,np.full(n+1,z1)],1)]); q=s.mesh(sheet(P),st,None,False)
    if q.data.polygons[0].normal.y>0: q.data.flip_normals()
    m=15
    for i in range(m):
        t=math.pi*(i+.5)/m; px,py=cx+(r+.10)*math.cos(t),ys+(rise+.10)*math.sin(t)**.92; nx,ny=math.cos(t)/r,math.sin(t)/rise; an=math.atan2(ny,nx); wd=math.pi*(r+rise)/2/m*1.02; s.mesh(put(box((0,0,0),(.46 if i!=m//2 else .60,wd,.42),.022,3,.008,i),(px,py,z1-.02),rotZ(an)),vs,None,False)
def rubble_(s,x,y,z,w_,n,big,mat,seed=0):
    R=np.random.RandomState(seed); L=[]
    for i in range(n):
        u=R.normal(0,.38); q=big*R.uniform(.25,1.)*(1.-.5*abs(u)); e=box((0,0,0),(q,q*R.uniform(.45,.8),q*R.uniform(.6,1.)),q*.08,3,q*.05,int(R.randint(999))); L.append(put(e,(x+u*w_,y+q*.22+max(0,(1-abs(u)*1.6))*big*.45*R.rand(),z+R.uniform(-.35,.35)*w_*.6),rotY(R.uniform(0,3))@rotZ(R.uniform(-.5,.5))@rotX(R.uniform(-.5,.5))))
    with s.it('rubble'): s.mesh(join(L),mat,None,False)
def roots(s,x,y,z,n,ln,mat,seed=0,spread=.8):
    R=np.random.RandomState(seed)
    with s.it('roots'):
        for i in range(n):
            p=A3(x+R.normal(0,spread),y,z+R.uniform(-.3,.3)); d=A3(R.normal(0,.25),-1,R.normal(0,.15)); P=[p]; l=ln*R.uniform(.45,1.)
            for k in range(14): d=d+A3(R.normal(0,.22),-.10,R.normal(0,.12)); d/=np.linalg.norm(d); p=p+d*l/14; P.append(p)
            r0=R.uniform(.012,.034); s.mesh(tube(spline(np.array(P),40),np.linspace(r0,.003,40),40,7),mat)
def puddle(s,cx,cy,cz,r,sd,flat=.62):
    if 'wet' not in s.M: t=newmat('wet'); t.n('ShaderNodeOutputMaterial',{'Surface':t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.004,.005,.008,1),'Roughness':.08,'Specular IOR Level':.6}).outputs[0]}); s.M['wet']=t.m
    q=np.random.RandomState(sd).uniform(0,6.28,4); a=np.linspace(0,2*np.pi,48,endpoint=False); rr=r*(1+.22*np.sin(2*a+q[0])+.14*np.sin(3*a+q[1])+.08*np.sin(5*a+q[2])); V=np.concatenate([[[cx,cy,cz]],np.stack([cx+rr*np.cos(a),np.full(48,cy),cz-rr*flat*np.sin(a)],1)]); me=bpy.data.meshes.new('w'); me.from_pydata(G(V).tolist(),[],[(0,i+1,(i+1)%48+1) for i in range(48)]); me.uv_layers.new(name='UVMap'); me.materials.append(s.M['wet']); o=s.link(bpy.data.objects.new('w',me))
    if o.data.polygons[0].normal.z<0: o.data.flip_normals()
def flagstones(s,x0,x1,z0,z1,h,mat,seed=0,size=.85,deep=1.2):
    """a floor of worn slabs that follows the height h(x). The model of the game has one smooth sheet instead"""
    R=np.random.RandomState(seed); L=[]; z=z0
    while z<z1-.05:
        d=min(R.uniform(.55,.95)*size,z1-z); x=x0-R.uniform(0,.5)
        while x<x1:
            l=R.uniform(.7,1.7)*size; a,b=max(x,x0),min(x+l,x1)
            if b-a>.08: c=(a+b)/2; sl=(h(b)-h(a))/(b-a); q=box((0,-.06,0),(b-a-.022,.12,d-.022),.020,3,.007,int(R.randint(9999))); L.append(put(q,(c,h(c)+R.uniform(-.014,.010),z+d/2),rotZ(math.atan(sl)+R.normal(0,.006))@rotX(R.normal(0,.008))))
            x+=l
        z+=d
    o=s.mesh(join(L),mat,None,False); o['pic']=1; X=np.arange(x0,x1+.01,.5); X[-1]=x1; q=s.mesh(sheet(np.stack([np.stack([X,[h(v) for v in X],np.full(len(X),z)],1) for z in(z0,(z0+z1)/2,z1)])),mat,None,True); q['game']=1
    if q.data.polygons[0].normal.z<0: q.data.flip_normals()
    for a,b in zip(X[:-1],X[1:]): s.box(a,b+.004,-.66,min(h(a),h(b))-.095,z1-.5,z1-.03,mat,.004)
# ------------------------------------------------------------------ the crypt. x 0..50 is 19800..24800 in the world
def crypt(s):
    ZB=-5.4; ZA=-1.0; ZF=1.5; st=s.tile('medieval_blocks_05',.42,(.62,.66,.76),name='cst',grime=.72); s2=s.tile('castle_wall_slates',.42,(.60,.64,.74),name='cs2',grime=.7); fl_=s.tile('monastery_stone_floor',.45,(.66,.69,.78),name='cfl',grime=.7); vs=s.tile('medieval_blocks_05',.9,(.74,.77,.86),name='cvs',grime=.6); dk=s.tile('medieval_blocks_05',.42,(.26,.28,.34),name='cdk'); old=angel.stone('oldst',0.,.5); bn=s.cloth('bone',(108,98,78),(176,166,138)); bd=s.cloth('hole',(6,6,8),(12,11,12)); rt=s.cloth('root',(20,15,13),(56,42,34)); wd=s.wood('cw',(18,14,13),(58,42,34),(2.,24,24)); red=s.cloth('red',(44,7,12),(104,20,28)); ir=s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron')
    PX=[.2,6.7,10.1,16.6,21.0,25.9,32.2,37.6,42.6,49.8]; pw=.46
    def h(x): return float(np.interp(x,[0,5.5,7.6,9.6,11.6,50],[0,0,-.34,-.34,0,0]))
    with s.it('shell',shell=True):
        # piers with half columns, vaults that run into the dark, a wall behind
        for i,x in enumerate(PX):
            s.slab(x-pw-.012,x+pw+.012,-.7,9.2,ZB,ZA-.02,st); s.box(x-pw-.07,x+pw+.07,-.02,.34,ZA-.3,ZA+.14,vs,.03,.008,i); s.box(x-pw-.05,x+pw+.05,2.62,2.90,ZA-.3,ZA+.12,vs,.03,.008,i+9); a=[[x,y,ZA+.02] for y in(.30,1.4,2.66)]; s.mesh(tube(a,[.27,.25,.27],14,18),vs)
        for i,(a,b) in enumerate(zip(PX[:-1],PX[1:])): arch_(s,a+pw,b-pw,2.86,min(2.5,(b-a)*.40) if i!=6 else 2.7,ZB,ZA,st,vs)
        s.slab(-.4,50.2,-.7,3.6,ZB-.3,ZB,s2); s.slab(-.4,18.,3.6,9.2,ZB-.3,ZB,s2); s.slab(-.4,-.0,-.7,9.2,ZB,ZF,s2); s.slab(50.,50.4,-.7,9.2,ZB,ZF,s2)
        for a,b in((18.,50.2),): s.slab(a,b,3.6,9.2,ZB-.3,ZB,s2)
        flagstones(s,0,22.0,ZB,ZF,h,fl_,3); flagstones(s,24.7,50.,ZB,ZF,h,fl_,4)
        s.slab(-.4,22.0,-4.2,-.62,ZB,ZF-.03,dk); s.slab(24.7,50.4,-4.2,-.62,ZB,ZF-.03,dk); s.slab(22.,24.7,-6.,-4.,ZB,ZF,dk); s.slab(22.,24.7,-4.,-.7,ZB-.3,ZB,dk)
        # niches for the dead: three rows cut into the back wall of the third bay
    def niche(x,y,w_,h_,z,dp=.7):
        s.slab(x,x+w_,y,y+h_,z-dp-.02,z-dp,bd)
    with s.it('wall of the dead'):
        for r in range(3):
            y=.45+r*.92; s.box(17.06,20.54,y-.16,y,ZB,ZB+.85,s2,.02,.005,r)
            for c in range(4): s.box(17.06+c*1.10,17.24+c*1.10,y,y+.76,ZB,ZB+.80,s2,.02,.005,r*5+c)
        s.box(17.06,20.54,3.05,3.24,ZB,ZB+.92,vs,.02,.005,5)
    R=np.random.RandomState(8); A=[];B=[]
    for r in range(3):
        for c in range(3):
            y=.45+r*.92; x=17.24+c*1.10
            for k in range(R.randint(2,5)): a,b=skull((x+.14+R.uniform(0,.64),y+(.0 if R.rand()<.75 else .11),ZB+R.uniform(.35,.68)),1.15,R.uniform(-.8,.8),R.uniform(-.35,.35)); A.append(a); B.append(b)
            for k in range(R.randint(3,7)): q=R.uniform(.05,.25); A.append(bone((x+R.uniform(.06,.25),y+.03+.03*k,ZB+q+.25),(x+R.uniform(.55,.85),y+.03+R.uniform(0,.12),ZB+q+.30)))
    with s.it('bones'): s.mesh(join(A),bn); s.mesh(join(B),bd)
    # first bay: the stair she came down, going up into the dark
    with s.it('steps up'):
        for i in range(13): s.box(1.5+i*.02,4.7,i*.235,(i+1)*.235,ZB+.0,ZA-1.0-i*.27,fl_,.018,.006,i)
    s.lamp((3.1,4.3,ZB+.6),60,(.42,.58,1.),.8,'AREA',(0,-.5,1),1.)
    # second: a tomb somebody has pushed open, and the heap of what was in it
    sarcophagus(s,8.3,h(8.4),-3.6,old,.08,1.,w_=1.9,seed=2,dark=bd); rubble_(s,7.6,h(7.6),-2.6,.6,16,.30,vs,5); A=[];B=[]
    for k in range(9): a,b=skull((9.1+R.uniform(-.35,.35),h(9.1)+R.uniform(0,.05),-2.5+R.uniform(-.4,.4)),1.15,R.uniform(-1.2,1.2),R.uniform(-1.,1.)); A.append(a);B.append(b)
    for k in range(16): x=8.9+R.uniform(-.5,.4); a=R.uniform(0,3.1); A.append(bone((x,h(8.9)+.03+.02*R.rand(),-2.5+R.uniform(-.5,.4)),(x+.36*math.cos(a),h(8.9)+.03+.05*R.rand(),-2.5+.36*math.sin(a)+R.uniform(-.2,.2))))
    with s.it('bones'): s.mesh(join(A),bn); s.mesh(join(B),bd)
    puddle(s,8.6,-.325,.1,1.35,1,.55); puddle(s,29.8,.012,-.4,.8,2,.5); puddle(s,41.,.012,.5,.7,3,.4)
    # third: drawers in the pier between second and third bay, under one name
    with s.it('wall with drawers'):
        xs=(12.37,13.30,14.23); s.box(10.5,11.93,0,4.9,-2.75,-2.2,st,.02,.004,1); s.box(14.67,16.2,0,4.9,-2.75,-2.2,st,.02,.004,2); s.box(11.90,14.70,2.02,4.9,-2.75,-2.2,st,.02,.004,3); s.box(11.90,14.70,0,1.34,-2.75,-2.2,st,.02,.004,4)
        for x in(12.835,13.765): s.box(x-.075,x+.075,1.34,2.02,-2.75,-2.2,vs,.02,.004,int(x*3))
        s.box(11.78,14.82,2.02,2.14,-2.3,-2.10,vs,.02,.004,6); s.box(11.78,14.82,1.24,1.36,-2.3,-2.10,vs,.02,.004,7); s.slab(11.9,14.7,1.34,2.02,-3.6,-3.55,bd)
        T_=angel.text(s,'AUBERT',tuple(G([[13.30,2.36,-2.19]])[0]),.26,mat=bd,depth=.004)
        bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(T_.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(T_.matrix_world); bpy.data.objects.remove(T_); me.materials.clear(); me.materials.append(bd); s.link(bpy.data.objects.new('name',me))
    with s.it('drawers'):
        for k,(x,o) in enumerate(zip(xs,(.0,.62,.40))):     # two of the three are open
            z=-2.22+o; s.box(x-.375,x+.375,1.37,1.99,z-.07,z+.02,vs,.018,.005,k+30)
            if o:
                for q in(-1,1): s.box(x+q*.345-.02,x+q*.345+.02,1.40,1.62,z-1.0,z-.06,s2,.01,.003,k)
                s.box(x-.35,x+.35,1.38,1.43,z-1.0,z-.06,s2,.01,.003,k); s.slab(x-.32,x+.32,1.435,1.44,z-1.0,z-.08,bd)
            else: s.mesh(ball((x,1.68,z+.045),(.030,.030,.030),None,12,8),ir)
            if o: s.mesh(ball((x,1.68,z+.045),(.030,.030,.030),None,12,8),ir)
    # fourth: the floor is gone, water runs down out of the wall
    rubble_(s,21.0,0,-3.2,.8,22,.44,vs,6); rubble_(s,25.5,0,-2.6,.7,18,.40,vs,7); roots(s,23.2,6.0,-2.2,16,3.4,rt,3,1.3)
    with s.it('broken edge'):
        for i in range(9): z=ZB+.4+i*.72; s.box(21.75+R.uniform(-.1,.25),22.25+R.uniform(0,.3),-.30-R.uniform(0,.1),-.04,z-.3,z+.3,fl_,.03,.02,i); s.box(24.4+R.uniform(-.25,.1),24.95,-.30-R.uniform(0,.1),-.04,z-.3,z+.3,fl_,.03,.02,i+20)
    # fifth: a stone child that prays for all of them
    statue(s,'pray',29.0,0,-3.6,1.35,8,old); sarcophagus(s,27.0,0,-4.2,old,-.06,0.,w_=1.7,d=.8,h=.7,seed=4); sarcophagus(s,31.0,0,-4.2,old,.05,0.,w_=1.7,d=.8,h=.7,seed=5)
    # sixth: the roof has fallen in, the night looks down
    s.lamp((34.9,5.35,-2.7),210,(.45,.62,1.),1.3,'AREA',(0,-1,.02),1.2)
    with s.it('grate'):
        s.slab(34.1,35.7,5.46,5.50,-3.4,-1.9,s.glow('night',(.10,.17,.38),.55))
        for k in range(6): s.box(34.2+k*.28,34.24+k*.28,5.36,5.40,-3.4,-1.9,ir,.006)
        for z in(-3.0,-2.3): s.box(34.05,35.75,5.37,5.41,z-.02,z+.02,ir,.006)
    rubble_(s,34.9,0,-3.4,1.3,46,.55,vs,9); roots(s,34.9,5.5,-2.6,18,3.0,rt,5,1.2)
    # seventh: coffins that stand
    with s.it('coffins'):
        for k,(x,a) in enumerate(((38.8,.05),(40.1,-.04),(41.4,.07))):
            P=np.array([[-.24,0],[-.40,1.42],[-.22,2.02],[.22,2.02],[.40,1.42],[.24,0]]); n=6; V=np.array([[p[0],p[1],z] for z in(0,.36) for p in P]); F=[(6,7,8),(6,8,9),(6,9,11),(9,10,11)]+[(i,(i+1)%6,6+(i+1)%6) for i in range(6)]+[(i,6+(i+1)%6,6+i) for i in range(6)]; g=(V,np.array(F),np.zeros((12,2))); o=s.mesh(put(g,(x,.02,ZB+.35),rotZ(a)@rotX(-.13)),wd,None,False); m=o.modifiers.new('b','BEVEL'); m.width=.012; m.segments=2
            s.mesh(put(join([box((0,1.35,.375),(.05,.8,.02),.006,2),box((0,1.50,.375),(.34,.05,.02),.006,2)]),(x,.02,ZB+.35),rotZ(a)@rotX(-.13)),ir,None,False)
    # the last bay: where the brooch lies
    with s.it('cloth of the altar',part='cloth'): s.curtain(44.1,3.9,.7,.9,ZB+.2,red,3,.0); s.curtain(48.4,3.9,.7,.9,ZB+.2,red,4,.0)
    with s.it('rods'):
        for x in(44.1,48.4): s.mesh(tube([[x-.62,3.92,ZB+.2],[x+.62,3.92,ZB+.2]],[.022,.022],10,6),ir)
    statue(s,'weep',46.25,0,-4.2,1.15,0,old,'mother'); s.lamp((44.6,2.0,-1.9),40,(1.,.58,.28),.25)
    # two gates across the way. They run up into the stone when somebody has earned it
    for k,x in enumerate((21.0,42.6)):
        s.box(x-.26,x+.26,3.42,3.95,ZA-.1,ZF+.05,vs,.03,.006,k+50)
        with s.it('gate',part='gate%d'%(k+1)):
            L=[]
            for i in range(14): z=-.92+i*.18; L.append(tube([[x,.02,z],[x,3.5,z]],[.020,.020],8,8)); L.append(tube([[x,.10,z],[x,-.02,z]],[.030,.004],8,4))
            for y in(.42,1.25,2.10,2.95): L.append(box((x,y,.25),(.036,.060,2.42),.008,2,0,1))
            s.mesh(join(L),ir)
    # wax: a few flames at the foot of the piers, always for somebody
    for i,(x,z,n) in enumerate(((3.2,-.55,5),(18.8,-3.4,7),(29.0,-2.7,6),(27.0,-3.6,2),(43.7,-.5,5),(46.2,-3.2,6),(11.4,-1.5,4),(38.6,-3.2,3))):
        q=np.random.RandomState(i)
        with s.it('wax'):
            for k in range(n): s.candle(x+q.uniform(-.28,.28),0,z+q.uniform(-.2,.2),q.uniform(.06,.24),0.)
        s.lamp((x,.45,z+.05),4.2*n**.7,(1.,.56,.24),.10)
    for x in(3.5,10.,23.3,41.3): s.lamp((x,4.4,-2.2),10,(.42,.56,1.),1.0)
    for x in(6.,16.,29.,46.): s.lamp((x,5.5,2.5),16,(.42,.56,1.),1.6)
# ------------------------------------------------------------------ the Red House. x 0..34.4 is 51900..55340 in the world
def ogive(x0,x1,ys,rise,n=18):
    """a pointed arch: two arcs that meet"""
    cx,r=(x0+x1)/2,(x1-x0)/2; a=np.linspace(0,math.pi/3,n+1); x=r-(2*r-2*r*np.cos(a)); y=ys+np.sin(a)/math.sin(math.pi/3)*rise; return np.concatenate([cx-x,(cx+x)[::-1][1:]]),np.concatenate([y,y[::-1][1:]])
def gothic(s,x0,x1,ys,rise,z0,z1,top,st,rib):
    X,Y=ogive(x0,x1,ys,rise); n=len(X); o=s.mesh(sheet(np.stack([np.stack([X,Y,np.full(n,z)],1) for z in np.linspace(z1,z0,6)])),st,None,True)
    if o.data.polygons[len(o.data.polygons)//2].normal.z>0: o.data.flip_normals()
    q=s.mesh(sheet(np.stack([np.stack([X,np.full(n,top),np.full(n,z1)],1),np.stack([X,Y,np.full(n,z1)],1)])),st,None,False)
    if q.data.polygons[0].normal.y>0: q.data.flip_normals()
    for dz,r_,k in((.10,.085,1.),(-.12,.055,.985),(.02,.045,1.045)): c=(x0+x1)/2; s.mesh(tube(np.stack([c+(X-c)*k,ys+(Y-ys)*k,np.full(n,z1+dz)],1),[r_]*n,10,40),rib)
def cluster(s,x,z,y0,y1,r,m,cap):
    """a pier of the old kind: one strong shaft and eight thin ones, a foot and a wreath of leaves"""
    L=[tube([[x,y0+.3,z],[x,y1-.35,z]],[r,r],18,10)]
    for i in range(8): a=math.pi*2*(i+.5)/8; L.append(tube([[x+math.cos(a)*r*1.05,y0+.3,z+math.sin(a)*r*1.05],[x+math.cos(a)*r*1.05,y1-.35,z+math.sin(a)*r*1.05]],[r*.27]*2,8,10))
    s.mesh(join(L),m); s.box(x-r*1.75,x+r*1.75,y0,y0+.16,z-r*1.75,z+r*1.75,cap,.02,.004,1); s.mesh(tube([[x,y0+.16,z],[x,y0+.24,z],[x,y0+.34,z]],[r*1.62,r*1.5,r*1.2],20,4),cap); s.mesh(tube([[x,y1-.42,z],[x,y1-.34,z],[x,y1-.10,z],[x,y1,z]],[r*1.25,r*1.38,r*1.75,r*1.9],20,6),cap)
    q=[]
    for i in range(12): a=math.pi*2*i/12; q.append(put(ball((0,0,0),(.05,.10,.035),None,8,6),(x+math.cos(a)*r*1.55,y1-.20,z+math.sin(a)*r*1.55),rotY(-a+math.pi/2)@rotX(.4)))
    s.mesh(join(q),cap)
def castle(s):
    ZB=-4.4; ZA=-1.15; ZF=1.5; W=34.4; st=s.tile('castle_wall_slates',.45,(.52,.47,.50),name='kst',grime=.7); s2=s.tile('medieval_blocks_05',.42,(.50,.44,.47),name='ks2',grime=.7); mb=s.tile('monastery_stone_floor',.7,(.30,.27,.30),name='kmb',grime=.5); cap=s.tile('medieval_blocks_05',1.1,(.64,.55,.55),name='kcap',grime=.6); rib=s.tile('monastery_stone_floor',.9,(.52,.46,.48),name='krib',grime=.6); dk=s.tile('medieval_blocks_05',.42,(.24,.20,.23),name='kdk'); old=angel.stone('oldst',0.,.15); ir=s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron'); br=s.glowless('brass'); red=s.cloth('red',(52,6,12),(122,16,26)); gold=s.cloth('goldt',(70,46,18),(150,108,48)); wx=s.wood('kw',(24,14,14),(66,40,36),(2.,24,24))
    def marble(name,c0,c1):
        if name in s.M: return s.M[name]
        t=newmat(name); tc=t.n('ShaderNodeTexCoord'); O=tc.outputs['Object']; n=t.n('ShaderNodeTexNoise',{'Vector':O,'Scale':2.2,'Detail':9,'Roughness':.62,'Distortion':1.6}).outputs[0]; v=t.n('ShaderNodeMapRange',{'Value':t.math('ABSOLUTE',t.math('SUBTRACT',n,.5)),'From Min':0,'From Max':.05,'To Min':1.,'To Max':0.}).outputs[0]; m=t.n('ShaderNodeMix',{0:v,'A':(*lin(c0),1),'B':(*lin(c1),1)},data_type='RGBA'); col=[o for o in m.outputs if o.type=='RGBA'][0]; d=t.n('ShaderNodeTexNoise',{'Vector':O,'Scale':1.2,'Detail':6}).outputs[0]; r=t.n('ShaderNodeMapRange',{'Value':d,'From Min':.35,'From Max':.65,'To Min':.16,'To Max':.50}).outputs[0]; b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':r,'Specular IOR Level':.6}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); s.M[name]=t.m; return t.m
    mk,mw=marble('mk',(16,12,15),(70,48,52)),marble('mw',(104,84,82),(58,40,42))
    P=[1.2+4.4*i for i in range(6)]+[26.6]; WN=[3.4,7.8,12.2,16.6,21.0]; ww,wy0,wy1=1.7,1.35,5.05
    with s.it('shell',shell=True):
        # the far wall of the aisle, with the red windows in it
        xs=[-.2]+[v for c in WN for v in(c-ww/2,c+ww/2)]+[27.0]
        for a,b in zip(xs[::2],xs[1::2]): s.slab(a,b,-.6,9.6,ZB-.5,ZB,st)
        for c in WN: s.slab(c-ww/2,c+ww/2,-.6,wy0,ZB-.5,ZB,st); s.slab(c-ww/2,c+ww/2,wy1,9.6,ZB-.5,ZB,st); [s.slab(c+q*ww/2-.01,c+q*ww/2+.01,wy0,wy1,ZB-.5,ZB,cap) for q in(-1,1)]; s.box(c-ww/2-.12,c+ww/2+.12,wy0-.14,wy0,ZB-.5,ZB+.18,cap,.02,.004,1)
        for a,b in zip([-3.2]+P,P[:]): 
            if b-a>1.: gothic(s,max(a,-3.2)+.30,b-.30,4.15,2.1,ZB,ZA,9.6,s2,rib)
        for x in P: s.slab(x-.312,x+.312,4.14,9.6,ZB,ZA-.004,s2)
        s.slab(-.4,0,-.6,9.6,ZB,ZF,st); s.box(-.05,27.1,.0,.30,ZB,ZB+.10,cap,.012); s.box(-.05,27.1,7.05,7.25,ZA-.05,ZA+.12,cap,.02,.004,3)
        # the floor: black and pale squares, polished by two hundred years of feet
        n=.86; A=[];B=[]
        for i in range(int(W/n)+1):
            for j in range(int((ZF-ZB)/n)+1):
                x0,x1=i*n,min((i+1)*n,W); z1=ZF-j*n; z0=max(z1-n,ZB)
                if x1-x0>.05 and z1-z0>.05: (A if (i+j)%2 else B).append(put(box((0,-.05,0),(x1-x0-.008,.10,z1-z0-.008),.006,1,0,0),((x0+x1)/2,np.random.RandomState(i*31+j).uniform(-.004,.004),(z0+z1)/2)))
        for L,m in((A,mk),(B,mw)): o=s.mesh(join(L),m,None,False); o['pic']=1
        q=s.mesh(sheet(np.array([[[0,0,ZB],[W,0,ZB]],[[0,0,ZF],[W,0,ZF]]],float)),mk,None,False); q['game']=1
        if q.data.polygons[0].normal.z<0: q.data.flip_normals()
        s.slab(-.4,W+.4,-.55,-.10,ZB,ZF-.02,cap); s.slab(-.4,W+.4,-4.2,-.55,ZB,ZF-.12,dk)
        # the tower: a shaft that goes up and up
        s.slab(26.9,W+.4,-.6,18.4,ZB-.5,ZB,s2); s.slab(26.72,27.12,3.35,18.4,ZB,ZF-.4,s2); s.slab(W,W+.4,-.6,14.2,ZB,ZF,s2); s.box(26.6,27.24,3.20,3.42,ZB,ZF-.36,cap,.02,.004,5)
        for y in(5.2,9.4,13.6): s.box(27.1,W,y,y+.22,ZB,ZB+.30,cap,.02,.004,int(y))
        for x in(28.6,33.0): s.mesh(tube([[x,0,ZB+.14],[x,18.2,ZB+.14]],[.16,.16],12,30),cap)
    for i,x in enumerate(P[:6]):
        with s.it('pier'): cluster(s,x,ZA+.05,0,4.2,.27,mb,cap)
    with s.it('pier'): cluster(s,26.55,ZA+.05,0,4.2,.24,mb,cap)
    # red glass. The sisters are in it
    for i,c in enumerate(WN):
        with s.it('glass'):
            nm='win_a' if i%2==0 else 'win_b'; P_=np.array([[[c-ww/2,wy1,ZB-.34],[c+ww/2,wy1,ZB-.34]],[[c-ww/2,wy0,ZB-.34],[c+ww/2,wy0,ZB-.34]]]); t=newmat('night_g%d'%i); im=bpy.data.images.load(f'{T3}/{nm}.png',check_existing=True); q=t.n('ShaderNodeTexImage',{'Vector':t.n('ShaderNodeUVMap',uv_map='UVMap').outputs[0]},image=im); e=t.n('ShaderNodeEmission',{'Color':q.outputs[0],'Strength':1.5}); t.n('ShaderNodeOutputMaterial',{'Surface':e.outputs[0]}); s.M['night_g%d'%i]=t.m; s.mesh((*sheet(P_)[:2],np.array([[0,1],[1,1],[0,0],[1,0]],float)),t.m,None,False)
        with s.it('tracery'):
            X,Y=ogive(c-ww/2,c+ww/2,wy1-1.25,1.22); s.mesh(tube(np.stack([X,Y,np.full(len(X),ZB-.10)],1),[.075]*len(X),10,30),cap); n=len(X)
            q=s.mesh(sheet(np.stack([np.stack([X,np.full(n,wy1+.02),np.full(n,ZB-.10)],1),np.stack([X,Y,np.full(n,ZB-.10)],1)])),st,None,False)
            if q.data.polygons[0].normal.y>0: q.data.flip_normals()
        s.lamp((c,(wy0+wy1)/2,ZB+.05),64,(1.,.10,.08),ww*.8,'AREA',(0,-.55,1),wy1-wy0-.5,g='cold')
    # what hangs, burns and watches
    for i,x in enumerate((5.6,14.4,23.2)):
        with s.it('lustre'):
            y=4.15; s.mesh(tube(np.stack([x+.62*np.cos(np.linspace(0,2*np.pi,40)),np.full(40,y),.35+.62*np.sin(np.linspace(0,2*np.pi,40))-1.9],1),[.030]*40,8),ir); s.mesh(tube([[x,y+.02,-1.55],[x,9.4,-1.55]],[.014,.014],6,8),ir)
            for k in range(8): a=k*math.pi/4; s.mesh(tube([[x,y+.8,-1.55],[x+.62*math.cos(a),y+.02,-1.55+.62*math.sin(a)]],[.010,.010],5,5),ir); s.candle(x+.62*math.cos(a),y+.03,-1.55+.62*math.sin(a),.16,0.)
        s.lamp((x,y+.45,-1.55),46,(1.,.56,.24),.45)
    for x in(3.4,12.2,21.0):
        for k in(-1,1):
            with s.it('banner',part='cloth'): s.curtain(x+k*1.42,6.9,1.1,.62,ZB+.42,red,int(x*3)+k,.0)
    for x,sd in((10.0,1),(18.8,2)): statue(s,'weep',x,0,ZA+1.02,.94,0,old,'mourner'); s.lamp((x,2.7,ZA+1.7),7,(1.,.10,.08),.5,g='cold')
    # a carpet the whole length, and the gate
    with s.it('carpet'):
        for a,b in((1.4,7.6),(8.6,13.4),(15.0,20.6),(21.8,24.0)):
            s.planks(a,b,.014,-.62,.66,red,1.4,.012,seed=3); s.box(a,b,.004,.020,-.60,-.52,gold,.002); s.box(a,b,.004,.020,.56,.64,gold,.002)
    with s.it('gate',part='gate1'):
        L=[]
        for i in range(15): z=-1.0+i*.18; L.append(tube([[24.4,.02,z],[24.4,3.9,z]],[.022,.022],8,8)); L.append(tube([[24.4,.10,z],[24.4,-.02,z]],[.034,.004],8,4)); L.append(ball((24.4,3.94,z),(.04,.07,.04),None,8,6))
        for y in(.42,1.35,2.30,3.25): L.append(box((24.4,y,.26),(.040,.070,2.60),.008,2,0,1))
        s.mesh(join(L),ir)
    s.box(24.12,24.68,3.95,4.35,ZA-.2,ZF+.05,cap,.03,.005,8,None)
    # the birds have been here for years: feathers, bones, wax that ran down the steps
    for i,(x,z,n) in enumerate(((1.6,-2.6,6),(4.7,-3.5,9),(9.0,-2.9,10),(13.3,-3.4,7),(15.6,-2.6,8),(17.8,-3.3,9),(21.5,-2.9,7),(25.6,-2.7,8),(28.0,-3.3,6),(33.3,-3.2,7))):
        q=np.random.RandomState(i)
        with s.it('wax'):
            for k in range(n): s.candle(x+q.uniform(-.34,.34),0,z+q.uniform(-.25,.25),q.uniform(.06,.30),0.)
        s.lamp((x,.50,z+.05),4.6*n**.7,(1.,.52,.22),.12)
    # the light of the red moon falls down the tower
    s.lamp((30.6,17.6,-1.6),170,(1.,.10,.07),2.4,'AREA',(0,-1,0),2.0,g='cold')
    for y in(7.2,11.6): s.lamp((30.6,y,.8),30,(.50,.44,.95),1.4)
    for x in(4.,13.,22.): s.lamp((x,6.2,2.6),15,(.52,.42,.95),1.6)
# ------------------------------------------------------------------ the old mill race. x 0..57 is 78000..83700 in the world
def wetline(t,y0,hi=1.3,green=(.030,.042,.030)):
    """where the water stood: dark, green and shining below, a pale ring of lime where it stopped"""
    if t.get('wl'): return t
    t['wl']=1; T=t.node_tree; N=T.nodes; L=T.links; b=next(n for n in N if n.type=='BSDF_PRINCIPLED'); src=b.inputs['Base Color'].links[0].from_socket; new=lambda k: N.new(k)
    tc=new('ShaderNodeTexCoord'); X=new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],X.inputs[0]); nz=new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=1.7; nz.inputs['Detail'].default_value=7; L.new(tc.outputs['Object'],nz.inputs['Vector'])
    def m(op,a,b_): q=new('ShaderNodeMath'); q.operation=op; [L.new(v,q.inputs[i]) if hasattr(v,'is_output') else setattr(q.inputs[i],'default_value',v) for i,v in enumerate((a,b_))]; return q.outputs[0]
    h=m('SUBTRACT',m('SUBTRACT',X.outputs[2],y0),m('MULTIPLY',m('SUBTRACT',nz.outputs[0],.5),1.5)); mr=new('ShaderNodeMapRange'); L.new(h,mr.inputs['Value']); mr.inputs['From Min'].default_value=hi*.25; mr.inputs['From Max'].default_value=hi; mr.inputs['To Min'].default_value=.86; mr.inputs['To Max'].default_value=0.
    mx=new('ShaderNodeMix'); mx.data_type='RGBA'; L.new(mr.outputs[0],mx.inputs[0]); L.new(src,mx.inputs[6]); mx.inputs[7].default_value=(*green,1); L.new(mx.outputs[2],b.inputs['Base Color']); r=new('ShaderNodeMapRange'); L.new(mr.outputs[0],r.inputs['Value']); r.inputs['To Min'].default_value=b.inputs['Roughness'].default_value; r.inputs['To Max'].default_value=.30; L.new(r.outputs[0],b.inputs['Roughness']); return t
def pool(s,x0,x1,y,z0,z1):
    """black water. It takes and gives light in the picture; in the game it is a real mirror (Set3.pool)"""
    if 'pool' not in s.M: t=newmat('pool'); n=t.n('ShaderNodeTexNoise',{'Vector':t.n('ShaderNodeTexCoord').outputs['Object'],'Scale':1.6,'Detail':3}).outputs[0]; t.n('ShaderNodeOutputMaterial',{'Surface':t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.003,.005,.007,1),'Roughness':.05,'Specular IOR Level':.6,'Normal':t.n('ShaderNodeBump',{'Strength':.12,'Distance':.05,'Height':n}).outputs[0]}).outputs[0]}); s.M['pool']=t.m
    o=s.mesh(sheet(np.array([[[x0,y,z0],[x1,y,z0]],[[x0,y,z1],[x1,y,z1]]],float)),s.M['pool'],None,False); o['lit']=1
    if o.data.polygons[0].normal.z<0: o.data.flip_normals()
def barrel_vault(s,x0,x1,zb,zf,ys,crown,m,holes=(),step=.5,n=22):
    """a tunnel that runs along the street: springs from the back wall, open towards us. holes: (x0,x1,z0,z1) where the light comes in"""
    zc=-1.2; r=zc-zb; a1=math.acos(min(1,(zf-zc)/r)); A=np.linspace(math.pi,a1,n+1); prof=[(zc+r*math.cos(a),ys+(crown-ys)*math.sin(a)**.94) for a in A]; X=np.linspace(x0,x1,int(round((x1-x0)/step))+1); V=[];F=[]
    for x in X: V+=[[x,y,z] for z,y in prof]
    k=n+1
    for i in range(len(X)-1):
        for j in range(n):
            cx,cz=(X[i]+X[i+1])/2,(prof[j][0]+prof[j+1][0])/2
            if any(h[0]<cx<h[1] and h[2]<cz<h[3] for h in holes): continue
            F.append((i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j))
    me=bpy.data.meshes.new('v'); me.from_pydata(G(np.array(V)).tolist(),[],F); me.uv_layers.new(name='UVMap'); me.polygons.foreach_set('use_smooth',np.full(len(F),True)); me.materials.append(m); o=s.link(bpy.data.objects.new('v',me)); q=me.polygons[len(F)//2]
    if q.normal.z>0: me.flip_normals()
    return lambda z: ys+(crown-ys)*math.sin(math.acos(max(-1,min(1,(z-zc)/r))))**.94, (zc,r,a1)
def rib_(s,x,zb,zf,ys,crown,m,w_=.62,d=.42,n=17):
    zc=-1.2; r=zc-zb; a1=math.acos(min(1,(zf-zc)/r)); L=[]
    for i in range(n):
        a=lerp(math.pi,a1,(i+.5)/n); z,y=zc+r*math.cos(a),ys+(crown-ys)*math.sin(a)**.94; nz,ny=math.cos(a)/r,math.sin(a)/(crown-ys); q=math.hypot(nz,ny); nz/=q; ny/=q; ln=(math.pi-a1)*(r+crown-ys)/2/n*1.12; an=math.atan2(ny,-nz); L.append(put(box((0,0,0),(w_,ln,d),.03,3,.008,i),(x,y-ny*d*.30,z-nz*d*.30),rotX(-(math.pi/2-an)+math.pi/2)))
    s.mesh(join(L),m,None,False)
def wheel_(s,cx,cy,z0,z1,R,wd,ir,n=28):
    """an undershot wheel: two rims, eight arms on each side, paddles between them"""
    L=[];I=[]
    for z in(z0+.09,z1-.09):
        for rr,h in((R-.16,.30),(R*.56,.16)):
            for i in range(n): a=2*math.pi*(i+.5)/n; ln=2*math.pi*rr/n*1.03; L.append(put(box((0,0,0),(h,ln,.13),.012,2,.004,i),(cx+rr*math.cos(a),cy+rr*math.sin(a),z),rotZ(a)))
        for i in range(8): a=2*math.pi*i/8+.11; L.append(put(box((0,0,0),(R-.28,.17,.11),.012,2,.004,i+50),(cx+(R*.5)*math.cos(a),cy+(R*.5)*math.sin(a),z),rotZ(a))); I.append(put(box((0,0,0),(.05,.22,.15),.006,1),(cx+(R-.38)*math.cos(a),cy+(R-.38)*math.sin(a),z),rotZ(a)))
        I.append(tube([[cx,cy,z-.10],[cx,cy,z+.10]],[.42,.42],20,4)); 
    for i in range(n):
        if i in(5,6,17): continue                       # some paddles are gone
        a=2*math.pi*i/n+.02; L.append(put(box((0,0,0),(.62,.055,z1-z0-.04),.010,2,.006,i+90),(cx+(R-.20)*math.cos(a),cy+(R-.20)*math.sin(a),(z0+z1)/2),rotZ(a+.10)))
    L.append(tube([[cx,cy,z0-.02],[cx,cy,z1+.02]],[.25,.25],16,6)); s.mesh(join(L),wd,None,False); s.mesh(join(I),ir,None,False)
def millstone(s,x,y,z,st,r=.62,lean=.22,ry=0.):
    a=np.linspace(0,2*np.pi,45); P=[]
    for rr,zz in((.10,.13),(r-.03,.13),(r,.10),(r,-.10),(r-.03,-.13),(.10,-.13),(.10,.13)): P.append(np.stack([rr*np.cos(a),r+rr*np.sin(a),np.full(45,zz)],1))
    g=sheet(np.stack(P)); L=[g]
    for i in range(10): t=2*math.pi*i/10; L.append(put(box((0,0,0),(r-.20,.030,.02),.004,1),(math.cos(t)*(r*.5+.06),r+math.sin(t)*(r*.5+.06),.135),rotZ(t+.22)))
    with s.it('millstone'):
        o=s.mesh(put(join(L),(x,y,z),rotY(ry)@rotX(-lean)),st,None,False); b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free()
def barrel_(s,x,y,z,wd,ir,h=.92,r=.30,ry=0.,lie=False):
    """twelve staves, four hoops, a lid that sits a little deeper"""
    L=[];I=[]; n=14; v=np.linspace(0,1,9); rr=r*(1+.20*np.sin(np.pi*v)); R=rotY(ry) if not lie else rotY(ry)@rotZ(math.pi/2)
    for i in range(n):
        a=2*math.pi*i/n; b=np.linspace(a+.012,a+2*math.pi/n-.012,5); P=np.stack([np.stack([rr*math.cos(t),v*h,rr*math.sin(t)],1) for t in b],1); L.append(sheet(P[::-1])); Q=P[::-1]*A3(.90,1,.90); L.append(sheet(np.stack([P[-1],Q[0]],0)))
    a=np.linspace(0,2*np.pi,29)
    for y in(.06,h-.06): L.append(sheet(np.stack([np.stack([q*np.cos(a),np.full(29,y),q*np.sin(a)],1) for q in(.001,r*.97)][::-1 if y<.1 else 1])))
    for y in(.05,.27,.73,.95): q=r*(1+.20*math.sin(math.pi*y))+.006; I.append(tube(np.stack([q*np.cos(a),np.full(29,y*h),q*np.sin(a)],1),[.017]*29,6))
    o=A3(x,y+(r*1.2+.012 if lie else 0),z)
    with s.it('barrel'):
        g=join(L); c=s.mesh(put(g,o,R),wd,None,False); b=bmesh.new(); b.from_mesh(c.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=.0005); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(c.data); b.free(); s.mesh(put(join(I),o,R),ir)
def boat_(s,x,y,z,ln,m,ry=0.,roll=0.,pitch=0.):
    """a flat rowing boat"""
    n,k=26,13; t=np.linspace(0,1,n); U=np.linspace(-1,1,k); P=np.zeros((n,k,3)); B=ln*.17*np.sin(np.pi*np.clip(t*.90+.08,0,1))**.62
    for i in range(n): sh=.10*(2*t[i]-1)**2; P[i,:,0]=(t[i]-.5)*ln; P[i,:,2]=np.sign(U)*np.abs(U)**.75*B[i]; P[i,:,1]=np.abs(U)**2.6*(.44+sh)+sh*.6
    R=rotY(ry)@rotX(roll)@rotZ(pitch)
    with s.it('boat'):
        o=s.mesh(put(sheet(P),(x,y,z),R),m); q=o.modifiers.new('t','SOLIDIFY'); q.thickness=.045; q.offset=0
        for a in(.28,.55,.78): i=int(a*n); s.mesh(put(box(((t[i]-.5)*ln,.30,0),(.24,.035,B[i]*1.75),.006,2),(x,y,z),R),m,None,False)
        for sg in(-1,1): s.mesh(put(tube(P[:,0 if sg<0 else k-1]+A3(0,.02,0),[.035]*n,8,30),(x,y,z),R),m)
def lantern_(s,x,y,z,ir,e=26,h=.0,top=None):
    """an iron lantern that hangs on something, and burns"""
    with s.it('lantern'):
        L=[box((x,y+.34,z),(.20,.03,.20),.006,1),box((x,y,z),(.20,.03,.20),.006,1),tube([[x,y+.355,z],[x,y+.44,z]],[.10,.03],4,4)]
        for a in(-1,1):
            for b in(-1,1): L.append(box((x+a*.085,y+.17,z+b*.085),(.018,.34,.018),.003,1))
        t=np.linspace(0,2*np.pi,20); L.append(tube(np.stack([x+.05*np.cos(t),y+.48+.05*np.sin(t),np.full(20,z)],1),[.008]*20,6))
        if top: L.append(tube([[x,y+.52,z],[x,top,z]],[.010,.010],5,6))
        s.mesh(join(L),ir,None,False); s.mesh(tube([[x,y+.02,z],[x,y+.13,z]],[.03,.028],10,4),s.cloth('wax',(150,140,116),(196,186,160))); s.mesh(ball((x,y+.18,z),(.018,.045,.018),None,10,8),s.glow('fl',(1.,.55,.18),26.))
    s.lamp((x,y+.20,z),e,(1.,.56,.24),.08)
def chain_(x,y0,y1,z,r=.012,k=.075):
    L=[]; y=y1; i=0
    while y>y0:
        a=np.linspace(0,2*np.pi,11); u=.028*np.cos(a); v=(k*.62)*np.sin(a); L.append(tube(np.stack([np.full(11,x)+(u if i%2 else 0*u),y-k*.5+v,np.full(11,z)+(0*u if i%2 else u)],1),[r]*11,5)); y-=k; i+=1
    return join(L)
def mill(s):
    s.low=-2.7; W=57.; ZB=-8.; ZF=1.5; WY=-2.5; YS=2.9; CR=7.3
    st=wetline(s.tile('medieval_blocks_05',.42,(.56,.58,.62),name='mst',grime=.75),WY); s2=wetline(s.tile('castle_wall_slates',.42,(.54,.56,.60),name='ms2',grime=.75),WY); va=s.tile('castle_wall_slates',.40,(.40,.42,.47),name='mva',grime=.8); vs=wetline(s.tile('medieval_blocks_05',.85,(.68,.69,.72),name='mvs',grime=.65),WY); fl_=s.tile('monastery_stone_floor',.45,(.60,.62,.68),name='mfl',grime=.7); dk=s.tile('medieval_blocks_05',.42,(.20,.22,.26),name='mdk'); old=angel.stone('oldst',0.,.7)
    wd=wetline(s.wood('mw',(20,16,14),(66,50,38),(2.,24,24)),WY,.9,(.016,.022,.014)); wv=wetline(s.wood('mwv',(20,16,14),(62,47,36),(24,2.,24)),WY,.9,(.016,.022,.014)); ir=s.tile('castle_wall_slates',2,(.2,.2,.22),name='iron'); rt=s.cloth('root',(20,15,13),(56,42,34)); sk=s.cloth('sack',(66,54,38),(120,100,72)); bd=s.cloth('hole',(6,6,8),(12,11,12))
    Q=((0.,5.6),(21.5,24.7),(50.6,57.))
    def h(x):
        for a,b in Q:
            if a-.1<=x<=b+.1: c=(a+b)/2; u=np.clip((x-a)/(c-a) if x<c else (b-x)/(b-c),0,1); return float(-.05*u*u*(3-2*u))
        return 0.
    # the wall behind: an arcade that drinks the water, thirteen mouths, no two of the same width
    PX=[3.9,8.2,12.0,17.2,21.0,25.4,29.6,33.6,40.4,44.4,48.6,53.2]; pw=.48; H=((13.0,14.7,-5.7,-3.7),(35.2,38.9,-5.9,-3.3),(27.0,28.2,-5.3,-3.9),(45.8,47.4,-5.6,-3.8))
    with s.it('shell',shell=True):
        up,_=barrel_vault(s,-.4,W+.4,ZB,ZF,YS,CR,va,H)
        for i,x in enumerate(PX): s.slab(x-pw-.012,x+pw+.012,-2.95,3.6,ZB-3.2,ZB-.02,st)
        for i,(a,b) in enumerate(zip(PX[:-1],PX[1:])):
            r_=min(1.9,(b-a-2*pw)*.44); ys=.35 if i!=7 else .45; arch_(s,a+pw,b-pw,ys,r_ if i!=7 else 1.75,ZB-3.2,ZB,st,vs)
            s.slab(a,b,-2.95,3.6,ZB-3.5,ZB-3.2,dk)
        s.slab(-.4,PX[0],-2.95,4.,ZB-.3,ZB,st); s.slab(PX[-1],W+.4,-2.95,4.,ZB-.3,ZB,st)
        # both ends
        s.slab(-.8,-.0,-2.95,CR+.6,ZB,ZF,s2); s.slab(W,W+.8,-2.95,CR+.6,ZB,ZF,s2)
        for a,b in Q: flagstones(s,a+.02,b-.02,-2.42 if a!=21.5 else -3.1,ZF,h,fl_,int(a)+3,size=.95)
        pool(s,-.4,W+.4,WY,ZB-3.2,ZF+6.)
        # the towers in which the stairs run: one comes down from the cellar, the other goes on down
        for a,b,c,w_,in_ in((-.4,3.55,1.35,.72,1),(53.45,W+.4,55.6,.82,-1)):
            arch_(s,c-w_,c+w_,1.55,.72,-6.2,-2.42,st,vs); s.slab(a,c-w_+.012,-.6,9.2,-6.2,-2.42,st); s.slab(c+w_-.012,b,-.6,9.2,-6.2,-2.42,st); s.slab(a,b,-2.95,-.02,-6.2,-2.46,st); s.slab(c-w_,c+w_,-4.2 if in_<0 else -.6,4.2,-6.5,-6.2,dk)
    # the ribs of the vault, and what they stand on
    for i,x in enumerate(PX[1:-1]):
        with s.it('rib'): rib_(s,x,ZB+.0,ZF-.4,YS,CR,vs)
        with s.it('buttress'): s.box(x-.40,x+.40,-2.95,-1.25,ZB,ZB+.72,vs,.04,.010,i); s.box(x-.31,x+.31,-1.25,2.52,ZB,ZB+.44,s2,.03,.008,i+20); s.box(x-.42,x+.42,2.50,2.86,ZB,ZB+.62,vs,.035,.008,i+40)
    with s.it('cornice'):
        for i,(a,b) in enumerate(zip([-.0]+PX[1:-1],PX[1:-1]+[W])): s.box(a+.42 if a else 3.6,b-.42 if b!=W else 53.4,2.58,2.78,ZB,ZB+.22,vs,.03,.006,i+3)
    # the piers she stands on: courses of big stones that go down into the water
    R=np.random.RandomState(4)
    for k,(a,b) in enumerate(Q):
        with s.it('pier'):
            zb=-2.42 if k!=1 else -3.1
            for j in range(5):
                y1=-.10-j*.56; g=.02+.045*j; x=a-g
                while x<b+g-.05:
                    l=min(R.uniform(.7,1.35),b+g-x)
                    if b+g-x-l<.35: l=b+g-x
                    s.box(x+.008,x+l-.008,y1-.548,y1,ZF-.52,ZF+.02+g*.6,vs if j%2 else st,.035,.012,int(R.randint(999))); x+=l
                for e in((a-g,1),(b+g-.5,-1)):
                    if (k==0 and e[1]==1) or (k==2 and e[1]==-1): continue
                    z=zb
                    while z<ZF-.55: l=min(R.uniform(.7,1.3),ZF-.52-z); s.box(e[0],e[0]+.5,y1-.548,y1,z+.008,z+l-.008,vs if j%2 else st,.035,.012,int(R.randint(999))); z+=l
                if k==1: s.box(a+.1,b-.1,y1-.548,y1,zb-.02,zb+.4,st,.035,.012,j)
    # iron rings and a ladder down into the water. Nobody has come up on it for a long time
    with s.it('iron'):
        for x in(5.70,21.38,24.82,50.48):
            t=np.linspace(0,2*np.pi,22); sg=1 if x in(5.70,24.82) else -1; s.mesh(tube(np.stack([np.full(22,x+sg*.02)+sg*.03*np.sin(t),-.62+.10*np.cos(t),.30+.10*np.sin(t)],1),[.014]*22,7),ir)
    with s.it('ladder'):
        L=[]
        for z in(-1.50,-1.02): L.append(tube([[5.84,.55,z],[5.80,.62,z],[5.74,.60,z],[5.86,-.3,z],[5.98,-2.9,z]],[.022]*5,8,30))
        for i in range(8): y=-.25-i*.32; L.append(tube([[5.86+(-.3-y)*.046,y,-1.50],[5.86+(-.3-y)*.046,y,-1.02]],[.015,.015],7,4))
        s.mesh(join(L),ir)
    # under the gangway: a trestle at every joint
    SP=((5.56,4,.03),(15.81,2,.03),(24.66,4,.03),(34.90,2,.58),(40.58,2,1.08),(46.26,2,.40))
    for q in SP:
        for i in range(q[1]+1):
            x=q[0]+i*2.28+(.16 if i==0 else -.16 if i==q[1] else 0.); y=q[2]-.20
            if any(a-.1<x<b+.1 for a,b in Q): continue
            with s.it('trestle'):
                R=np.random.RandomState(int(x*10)); 
                for z in(-.46,.40): t=R.uniform(-.05,.05); s.mesh(put(box((0,0,0),(.15,y+2.95,.15),.016,3,.008,i),(x+t,(y-2.95)/2-.06,z),rotZ(R.uniform(-.025,.025))),wv,None,False)
                s.box(x-.085,x+.085,y-.15,y,-.66,.58,wd,.014,.006,i); a=math.atan2(1.25,.86); s.mesh(put(box((0,0,0),(.06,1.45,.12),.010,2,.004,i),(x-.09,-1.30,-.03),rotX(a-math.pi/2+.9)),wv,None,False)
    # the wheel, and the opening above it through which the moon looks at it
    cx,cy=37.0,.75
    with s.it('wheel',part='wheel'): wheel_(s,cx,cy,-5.35,-3.75,3.35,wd,ir)
    with s.it('axle'): s.mesh(tube([[cx,cy,ZB-.6],[cx,cy,-2.55]],[.19,.19],16,14),wd); s.mesh(join([tube([[cx,cy,z-.05],[cx,cy,z+.05]],[.215,.215],16,3) for z in(-7.2,-6.2,-3.3,-2.7)]),ir)
    with s.it('bearing'):
        for j in range(5): g=.05*j; s.box(cx-.52-g,cx+.52+g,.42-j*.70-.69,.42-j*.70,-3.36-g*.4,-2.62+g*.4,vs if j%2 else st,.035,.012,j+3)
        s.box(cx-.40,cx+.40,.42,.60,-3.24,-2.74,wd,.02,.006,3); s.mesh(join([box((cx-.27,.74,-2.99),(.10,.34,.22),.012,2),box((cx+.27,.74,-2.99),(.10,.34,.22),.012,2)]),ir,None,False)
    def well(a,b,z0,z1,e,bars=True):
        y=min(up(z0),up(z1)); T=y+3.4
        with s.it('well'):
            s.slab(a-.3,a,y-.3,T,z0,z1,dk); s.slab(b,b+.3,y-.3,T,z0,z1,dk); s.slab(a-.3,b+.3,up(z0)-.02,T,z0-.3,z0,dk); s.slab(a-.3,b+.3,up(z1)-.02,T,z1,z1+.3,dk); s.slab(a,b,T-.02,T,z0,z1,s.glow('night',(.10,.17,.38),.55))
            if bars: s.mesh(join([box((x,y+.55,(z0+z1)/2),(.04,.04,z1-z0),.006,1) for x in np.arange(a+.14,b,.22)]+[box(((a+b)/2,y+.55,z),(b-a,.05,.04),.006,1) for z in np.linspace(z0,z1,4)[1:-1]]),ir,None,False)
        s.lamp(((a+b)/2,y+.12,(z0+z1)/2),e,(.45,.62,1.),(b-a)*.5,'AREA',(0,-1,.0),(z1-z0)*.5)
    well(*H[0],380); well(*H[1],900,False); well(*H[2],150); well(*H[3],300)
    # behind the middle pier the sluice: a gate in a frame, a hand wheel, a lamp somebody has lit again
    with s.it('sluice'):
        for x in(21.95,24.25): s.box(x-.13,x+.13,-2.95,3.35,-3.62,-3.34,wv,.02,.008,int(x*4))
        s.box(21.60,24.60,3.02,3.30,-3.66,-3.30,wd,.02,.008,3); s.box(21.95,24.25,1.92,2.12,-3.60,-3.36,wd,.02,.008,5)
        for i in range(7): x=22.10+i*.29; s.box(x,x+.28,-1.35+.02*(i%3),1.45,-3.54,-3.44,wv,.010,.006,i+7)
        for y in(-.60,.45,1.20): s.box(22.06,24.14,y,y+.13,-3.44,-3.38,wd,.010,.004,int(y*9)+9)
    with s.it('gear'):
        L=[box((22.62,2.15,-3.40),(.09,2.2,.07),.008,1),box((23.58,2.15,-3.40),(.09,2.2,.07),.008,1),tube([[21.8,2.62,-3.22],[24.4,2.62,-3.22]],[.045,.045],10,6)]
        for x in(22.62,23.58): L.append(tube([[x-.06,2.62,-3.22],[x+.06,2.62,-3.22]],[.13,.13],14,3)); L+=[box((x,1.2+k*.10,-3.36),(.09,.045,.05),.004,1) for k in range(19)]
        t=np.linspace(0,2*np.pi,30); L.append(tube(np.stack([23.10+.40*np.cos(t),2.62+.40*np.sin(t),np.full(30,-2.98)],1),[.030]*30,8)); L+=[tube([[23.10,2.62,-2.98],[23.10+.40*math.cos(a),2.62+.40*math.sin(a),-2.98]],[.020,.018],7,4) for a in np.arange(5)*2*math.pi/5+.3]; L.append(tube([[23.10,2.62,-3.25],[23.10,2.62,-2.92]],[.05,.05],10,4)); s.mesh(join(L),ir)
    lantern_(s,24.02,1.70,-2.72,ir,95,top=3.05); 
    with s.it('arm'): s.box(23.98,24.06,3.02,3.10,-3.36,-2.62,wd,.01)
    # the stairs in the towers
    with s.it('steps up'):
        for i in range(11): s.box(.66,2.04,-.02+i*.225,-.02+(i+1)*.225,-6.2,-2.75-i*.29,fl_,.018,.006,i)
    s.lamp((1.35,3.0,-5.6),44,(.42,.58,1.),.7,'AREA',(0,-.6,1),.7)
    with s.it('steps down'):
        for i in range(9): s.box(54.80,56.40,-.24-(i+1)*.225,-.02-(i+.0)*.225 if i==0 else -.02-i*.225,-6.2 if i==8 else -2.8-(i+1)*.36,-2.46-i*.36,fl_,.018,.006,i)
    s.lamp((55.6,.2,-5.6),20,(.40,.60,1.),.9,'AREA',(0,.25,1),1.2)
    with s.it('door'):                                         # it stands open. It was locked for eighty years
        q=[]
        for i in range(5): q.append(box((-.12-i*.30,1.08,0),(.29,2.06,.07),.010,3,.004,i))
        s.mesh(put(join(q),(54.80,.02,-2.36),rotY(.16)),wv,None,False); s.mesh(put(join([box((-.72,y,.045),(1.40,.09,.02),.006,2) for y in(.42,1.70)]+[ball((-1.30,1.05,.06),(.05,.05,.03),None,10,8)]),(54.80,.02,-2.36),rotY(.16)),ir,None,False)
    with s.it('moons'):                                        # three moons, one inside the other: the sign of the lock above
        t=np.linspace(0,2*np.pi,40)
        for r in(.20,.31,.42): s.mesh(tube(np.stack([55.6+r*np.cos(t),3.05+r*np.sin(t),np.full(40,-2.40)],1),[.026]*40,8),vs)
    # what millers leave behind
    barrel_(s,4.15,h(4.2),-1.95,wv,ir,.98,.31,.3); barrel_(s,4.92,h(4.9),-1.75,wv,ir,.86,.27,1.); barrel_(s,51.95,h(52.),-1.95,wv,ir,.98,.31,.6); barrel_(s,53.30,h(53.),-1.90,wv,ir,.86,.27,.12,True); s.ph('wooden_bucket_01',3.45,h(3.4),-1.75,.34,40,dark=.7)
    millstone(s,2.75,0,-2.16,vs,.62,.20); millstone(s,51.3,-.02,-1.95,vs,.66,.95,.3); millstone(s,57.0-.75,0,-2.14,vs,.40,.20)
    with s.it('sacks'):
        for i,(x,z,k) in enumerate(((22.02,-2.62,1.),(22.55,-2.72,.9),(50.98,-1.0,.95))):
            a=np.linspace(0,2*np.pi,29); P=[]; o=np.random.RandomState(i).uniform(0,6,3)
            for v,r in((0,.17),(.02,.235),(.10,.27),(.26,.275),(.42,.245),(.54,.17),(.60,.075),(.66,.105),(.71,.135),(.70,.02)): w=1+.06*np.sin(3*a+o[0]+v*3)+.035*np.sin(7*a+o[1]+v*9); P.append(np.stack([x+k*r*w*np.cos(a)*1.12+.05*k*v*math.sin(o[2]),np.full(29,h(x)+k*v)+.012*np.sin(5*a+o[2])*(v>.05),z-k*r*w*np.sin(a)*.86],1))
            s.mesh(sheet(np.stack(P)[::-1]),sk)
    # what the water has: a boat that went down at its rope, two angels that nobody carried any further, a tree
    boat_(s,8.9,-2.62,-3.4,3.8,wd,.25,.26,.16); statue(s,'weep',30.6,-3.75,-5.6,1.25,-12,old,'angel'); statue(s,'kneel',46.4,-3.05,-5.2,1.3,14,old,'angel'); statue(s,'pray',14.6,-3.0,-6.2,1.5,10,old,'child')
    s.ph('dead_tree_trunk_02',18.9,-2.75,-5.4,1.1,25,dark=.6); rubble_(s,27.3,-2.75,-6.9,.9,18,.62,vs,6); rubble_(s,42.4,-2.75,-6.6,1.1,22,.70,vs,9); rubble_(s,10.4,-2.75,-7.0,.7,14,.5,vs,12)
    for i,(x,z,n) in enumerate(((13.8,-5.8,14),(27.6,-5.4,9),(35.6,-6.0,12),(38.7,-3.2,10),(46.6,-5.7,12),(7.0,-3.0,8),(19.3,-4.4,9),(43.2,-3.2,9))): roots(s,x,up(z)+.1,z,n,2.6 if n<12 else 3.4,rt,i+3,.8)
    with s.it('chains'):
        for x,z,y in((9.9,-2.6,2.9),(18.4,-3.3,2.2),(27.4,-2.9,3.1),(33.4,-2.6,2.5),(41.8,-2.8,3.2),(49.4,-3.1,2.7)): s.mesh(chain_(x,y,up(z)+.05,z,.014,.10),ir); s.mesh(tube(spline(A3([x,y,z],[x,y-.14,z],[x+.10,y-.24,z],[x+.17,y-.12,z],[x+.15,y-.02,z]),16),[.018]*16,7),ir)
    # light in the mouths of the arcade: the other side of the hill
    for a,b in((8.2,12.0),(25.4,29.6),(33.6,40.4),(44.4,48.6)): s.lamp(((a+b)/2,.9,ZB-2.9),15,(.36,.54,1.),1.6,'AREA',(0,-.1,1),1.2)
    lantern_(s,2.62,1.95,-1.95,ir,34,top=2.36)
    with s.it('hook'): s.mesh(tube([[2.62,2.36,-2.44],[2.62,2.44,-2.2],[2.62,2.38,-1.95]],[.018]*3,8,12),ir)
    for x in np.arange(3.,57.,6.): s.lamp((x,5.2,2.6),20,(.42,.56,1.),1.8)
# ------------------------------------------------------------------ all of them
SETS_={'house':house,'inn':inn,'attic':attic,'crypt':crypt,'castle':castle,'mill':mill}




def cam(s,cx,cy,hm=9.0,asp=2.22,fov=32.): c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); s.sc.collection.objects.link(o); s.sc.camera=o; c.sensor_fit='VERTICAL'; c.angle_y=math.radians(fov); o.location=G([[cx,cy,hm*.5/math.tan(math.radians(fov/2))]])[0]; o.rotation_euler=(math.pi/2,0,0); return o
CAMS={k:[(x,y,11.) for y in(2.4,4.2,7.2) for x in(1.5,5.,8.5,12.,15.5,18.5)] for k in('house','inn')}
CAMS['crypt']=[(x,y,12.) for y in(2.4,5.2) for x in np.arange(3.,49.,4.5)]
CAMS['castle']=[(x,2.8,12.) for x in np.arange(2.,34.,4.)]+[(x,y,12.) for y in(6.,10.,14.) for x in(28.5,32.5)]
CAMS['mill']=[(x,y,13.) for y in(2.4,3.6) for x in np.arange(2.,57.,4.2)]
CAMS['attic']=[(x,y,10.) for y in(1.6,2.6) for x in(1.5,4.5,7.5,10.5,13.5)]
if __name__=='__main__':
    if sys.argv[1]=='view':
        S=Set(int(os.environ.get('SPP',24))); SETS_[sys.argv[2]](S); H=int(os.environ.get('H',360)); S.sc.render.resolution_y=H; S.sc.render.resolution_x=int(H*2.22); S.sc.view_settings.exposure=float(os.environ.get('EX',0))
        L=[float(v) for v in sys.argv[4:]] or [10.,2.6]
        for i in range(0,len(L),2): cam(S,L[i],L[i+1],float(os.environ.get('HM',9))); S.sc.render.filepath=sys.argv[3].replace('.png','_%d.png'%(i//2)); bpy.ops.render.render(write_still=True); print('VIEW',i//2,flush=True)
        print(len(S.items),'items')
