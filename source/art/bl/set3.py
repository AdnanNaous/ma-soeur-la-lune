"""Building the places of the films in Blender: ground with relief, snow, reeds that bend, bare trees, firs, crooked houses, crosses, lanterns; and figures that really stand in them.
All CC0: Poly Haven textures (set/*.jpg) and models (fetched when needed), everything else is geometry made here."""
import sys,os,math,json,time,numpy as np,cv2
from fig3 import *          # Stage, shapes, NT, newmat, lin, noise, unit, ap, ik, BI ...
import fig3,core,cast,bpy,mathutils,urllib.request
import air
from air import V,Cam
HERE=os.path.dirname(os.path.abspath(__file__)); SET=HERE+'/set/'
# ------------------------------------------------------------------ memory: a film has up to nine figures at once, so their painted skins are kept small
DRY=bool(os.environ.get('DRY')); BIG=1.
def image(name,a,cs='Non-Color'):
    """colour in 8 bit, relief and eyes as half-size float"""
    if a.ndim==2: a=np.stack([a]*3,-1)
    k=name[-1]; H,W=a.shape[:2]; w=int((1024 if k=='c' else 512 if k=='h' else 768)*BIG); w=min(w,W); 
    if DRY: w=16
    if w<W: a=cv2.resize(a.astype(np.float32),(w,max(4,H*w//W)),interpolation=cv2.INTER_AREA)
    H,W=a.shape[:2]
    if a.shape[2]==3: a=np.concatenate([a,np.ones((H,W,1),np.float32)],-1)
    a=np.ascontiguousarray(a,np.float32)
    if k=='c': a[...,:3]=air.srgb(a[...,:3])
    im=bpy.data.images.new(name,W,H,alpha=True,float_buffer=k!='c'); im.colorspace_settings.name='sRGB' if k=='c' else 'Non-Color'; im.alpha_mode='CHANNEL_PACKED'; im.pixels.foreach_set(a[::-1].ravel()); im.update(); return im
fig3.image=image
# ------------------------------------------------------------------ models from Poly Haven
def need(a,res='1k'):
    for d in('/home/claude/work/ph/',os.environ.get('PH',os.path.expanduser('~/ph/'))):
        if os.path.exists(f'{d}{a}/{a}.gltf'): return f'{d}{a}/{a}.gltf'
    def get(u):
        for k in range(5):
            try: return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'indie-game-asset-fetch/1.0'}),timeout=60).read()
            except Exception as e: err=e; time.sleep(2+k*2)
        raise err
    f=json.loads(get('https://api.polyhaven.com/files/'+a)); r=res if res in f['gltf'] else list(f['gltf'])[0]; g=f['gltf'][r]['gltf']; d=d+a; os.makedirs(d,exist_ok=True)
    for k,v in g['include'].items(): q=d+'/'+k; os.makedirs(os.path.dirname(q),exist_ok=True); open(q,'wb').write(get(v['url']))
    open(f'{d}/{a}.gltf','wb').write(get(g['url'])); return f'{d}/{a}.gltf'
_lib={}
def model(a):
    """list of meshes of a model (hidden originals, used through put)"""
    if a in _lib: return _lib[a]
    b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=need(a)); new=[o for o in bpy.data.objects if o not in b]; bpy.context.view_layer.update(); L=[]
    for o in sorted([o for o in new if o.type=='MESH'],key=lambda o:o.name): me=o.data; me.transform(o.matrix_world); L.append(me)
    for o in new: bpy.data.objects.remove(o)
    _lib[a]=L; return L
def M4(loc=(0,0,0),rz=0.,s=1.,rx=0.,ry=0.):
    s=(s,)*3 if not hasattr(s,'__len__') else s; return mathutils.Matrix.Translation(loc)@mathutils.Euler((math.radians(rx),math.radians(ry),math.radians(rz)),'XYZ').to_matrix().to_4x4()@mathutils.Matrix.Diagonal((*s,1))
def put(me,loc=(0,0,0),rz=0.,s=1.,rx=0.,ry=0.,cen=False):
    o=bpy.data.objects.new('p',me); m=M4(loc,rz,s,rx,ry)
    if cen: c=np.array([v.co for v in me.vertices]) if len(me.vertices)<99999 else None; b=(c.min(0)+c.max(0))/2; m=m@mathutils.Matrix.Translation((-b[0],-b[1],-c[:,2].min()))
    o.matrix_world=m; bpy.context.scene.collection.objects.link(o); return o
def putall(a,*q,**k): return [put(m,*q,**k) for m in model(a)]
# ------------------------------------------------------------------ meshes and curves from numpy
def mesh(v,f,mat=None,uv=None,smooth=True,name='s',link=True,normals=None):
    v=np.asarray(v,np.float32); f=np.asarray(f,np.int32); k=f.shape[1]
    if k==4 and (f[:,2]==f[:,3]).any(): q=f[:,2]==f[:,3]; f=np.concatenate([f[:,:3],f[~q][:,[0,2,3]]]); k=3      # some corners fall together: all triangles
    me=bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co',v.ravel()); me.loops.add(f.size); me.loops.foreach_set('vertex_index',f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start',np.arange(0,f.size,k,dtype=np.int32)); me.polygons.foreach_set('use_smooth',np.full(len(f),bool(smooth)))
    if uv is not None: q=me.uv_layers.new(name='UVMap'); q.data.foreach_set('uv',np.asarray(uv,np.float32)[f.ravel()].ravel())
    me.update()
    if mat: me.materials.append(mat)
    if not link: return me
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def curves(X,r,mat=None,name='c',link=True):
    """X[n,m,3] r[n,m]"""
    n,m=X.shape[:2]; h=bpy.data.hair_curves.new(name); h.add_curves([m]*n); h.attributes['position'].data.foreach_set('vector',X.astype(np.float32).ravel()); a=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT'); a.data.foreach_set('value',np.broadcast_to(r,(n,m)).astype(np.float32).ravel())
    if mat: h.materials.append(mat)
    if not link: return h
    o=bpy.data.objects.new(name,h); bpy.context.scene.collection.objects.link(o); return o
def move(o,X): o.data.attributes['position'].data.foreach_set('vector',X.astype(np.float32).ravel()); o.data.update_tag()
class MB:
    """many small solids in one mesh"""
    def __init__(s): s.v=[]; s.f=[]; s.n=0
    def add(s,v,f): s.v.append(np.asarray(v,float)); s.f.append(np.asarray(f)+s.n); s.n+=len(v)
    def tube(s,P,R,seg=8,rough=0.,seed=0):
        P=np.asarray(P,float); R=np.interp(np.linspace(0,1,len(P)),np.linspace(0,1,len(np.atleast_1d(R))),np.atleast_1d(R)) if np.size(R)!=len(P) else np.asarray(R,float); T=np.gradient(P,axis=0); T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9); u=np.cross(T,V(.31,.9,.2)); u/=np.maximum(np.linalg.norm(u,axis=1,keepdims=True),1e-6)
        for i in range(1,len(P)): q=u[i-1]-T[i]*(u[i-1]@T[i]); u[i]=q/max(np.linalg.norm(q),1e-6)
        w=np.cross(T,u); a=np.arange(seg)*2*np.pi/seg; r=R[:,None]*(1+rough*(np.sin(a*3+P[:,2:3]*2.1+seed)*.5+np.sin(a*5-P[:,2:3]*3.7+seed*2)*.3+np.sin(P[:,2:3]*7+a*2)*.3)) if rough else np.repeat(R[:,None],seg,1); X=P[:,None]+r[...,None]*(np.cos(a)[None,:,None]*u[:,None]+np.sin(a)[None,:,None]*w[:,None]); i=np.arange(len(P)-1)[:,None]*seg; k=np.arange(seg)[None]; k1=(k+1)%seg; s.add(X.reshape(-1,3),np.stack([i+k,i+k1,i+seg+k1,i+seg+k],-1).reshape(-1,4))
    def box(s,c,d,R=None,jit=0.,seed=0):
        x=np.array([[a,b,e] for a in(-.5,.5) for b in(-.5,.5) for e in(-.5,.5)])*np.asarray(d,float)
        if jit: x=x+np.random.RandomState(seed).uniform(-jit,jit,x.shape)
        if R is not None: x=x@np.asarray(R).T
        s.add(x+np.asarray(c,float),[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])
    def obj(s,mat,smooth=True,name='mb',link=True): return mesh(np.concatenate(s.v),np.concatenate(s.f),mat,smooth=smooth,name=name,link=link)
def Rz(a): a=math.radians(a); return np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]])
def Ry(a): a=math.radians(a); return np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
def Rx(a): a=math.radians(a); return np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])
def bevel(o,w=.015,seg=2): m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=seg; m.limit_method='ANGLE'; return o
# ------------------------------------------------------------------ materials
_im={}
def tex(n,cs='sRGB'):
    if n not in _im: i=bpy.data.images.load(SET+n+'.jpg'); i.colorspace_settings.name=cs; _im[n]=i
    return _im[n]
_mt={}
def pbr(name,scale=.5,tint=(1,1,1),sat=.6,rough=.8,bump=.6,snow=0.,snown=3.,moss=0.,spec=.3,wet=0.,obj=False,key='',dist=.03):
    """a Poly Haven surface laid on in world space; snow settles where the surface looks up"""
    k=(name,scale,tint,sat,rough,bump,snow,snown,moss,spec,wet,obj,key,dist)
    if k in _mt: return _mt[k]
    t=newmat(name); tc=t.n('ShaderNodeTexCoord'); g=t.n('ShaderNodeNewGeometry'); mp=t.n('ShaderNodeMapping',{'Vector':tc.outputs['Object'] if obj else g.outputs['Position'],'Scale':(scale,)*3}); d=t.n('ShaderNodeTexImage',{'Vector':mp.outputs[0]},image=tex(name+'_d'),projection='BOX',projection_blend=.3); nn=t.n('ShaderNodeTexImage',{'Vector':mp.outputs[0]},image=tex(name+'_n','Non-Color'),projection='BOX',projection_blend=.3); h=t.n('ShaderNodeHueSaturation',{'Saturation':sat,'Value':1.,'Color':d.outputs[0]}); m=t.n('ShaderNodeMix',data_type='RGBA',blend_type='MULTIPLY'); m.inputs[0].default_value=1.; t.t.links.new(h.outputs[0],m.inputs[6]); m.inputs[7].default_value=(*tint,1); col=m.outputs[2]
    big=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':.7,'Detail':3.}); vr=t.n('ShaderNodeMapRange',{'Value':big.outputs[0],'From Min':.3,'From Max':.7,'To Min':.62,'To Max':1.25}); vm=t.n('ShaderNodeVectorMath',{0:col},operation='SCALE'); t.t.links.new(vr.outputs[0],vm.inputs['Scale']); col=vm.outputs[0]
    bw=t.n('ShaderNodeRGBToBW',{0:d.outputs[0]}); sx=t.n('ShaderNodeSeparateColor',{'Color':nn.outputs[0]}); hh=t.math('ADD',t.math('MULTIPLY',bw.outputs[0],1.0),t.math('MULTIPLY',sx.outputs[1],.35)); bp=t.n('ShaderNodeBump',{'Strength':bump,'Distance':dist,'Height':hh}); rg=t.math('SUBTRACT',rough+.12,t.math('MULTIPLY',bw.outputs[0],.25)); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':rg,'Normal':bp.outputs[0],'Specular IOR Level':spec,'Coat Weight':wet,'Coat Roughness':.18}); sh=b.outputs[0]
    if snow: sh=_snowon(t,sh,g,snow,snown)
    t.n('ShaderNodeOutputMaterial',{'Surface':sh}); _mt[k]=t.m; return t.m
def _snowon(t,sh,g,amount,ns,col=(.62,.70,.84)):
    z=t.n('ShaderNodeSeparateXYZ',{0:g.outputs['Normal']}).outputs[2]; n=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':ns,'Detail':5.,'Roughness':.6}); f=t.math('ADD',z,t.math('MULTIPLY',t.math('SUBTRACT',n.outputs[0],.5),1.1)); mr=t.n('ShaderNodeMapRange',{'Value':f,'From Min':1.0-amount-.10,'From Max':1.0-amount+.12},clamp=True); bn=t.n('ShaderNodeBump',{'Strength':.5,'Distance':.02,'Height':n.outputs[0]}); s=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(*col,1),'Roughness':.72,'Subsurface Weight':.35,'Subsurface Radius':(.06,.09,.14),'Subsurface Scale':.5,'Normal':bn.outputs[0],'Sheen Weight':.3}); return t.n('ShaderNodeMixShader',{0:mr.outputs[0],1:sh,2:s.outputs[0]}).outputs[0]
def snowmat(col=(.60,.68,.82),bump=.7,scale=.35,name='snow'):
    k=('snow',col,bump,scale)
    if k in _mt: return _mt[k]
    t=newmat(name); g=t.n('ShaderNodeNewGeometry'); mp=t.n('ShaderNodeMapping',{'Vector':g.outputs['Position'],'Scale':(scale,)*3}); d=t.n('ShaderNodeTexImage',{'Vector':mp.outputs[0]},image=tex('snow_field_aerial_d'),projection='BOX',projection_blend=.4); bw=t.n('ShaderNodeRGBToBW',{0:d.outputs[0]}); n1=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':9.,'Detail':6.,'Roughness':.65}); n2=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':140.,'Detail':2.}); h=t.math('ADD',t.math('MULTIPLY',bw.outputs[0],.9),t.math('ADD',t.math('MULTIPLY',n1.outputs[0],.55),t.math('MULTIPLY',n2.outputs[0],.10))); bp=t.n('ShaderNodeBump',{'Strength':bump,'Distance':.05,'Height':h}); v=t.n('ShaderNodeMapRange',{'Value':bw.outputs[0],'From Min':.25,'From Max':.9,'To Min':.72,'To Max':1.08}); c=t.n('ShaderNodeVectorMath',{0:(*col,)},operation='SCALE'); t.t.links.new(v.outputs[0],c.inputs['Scale'])
    b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':c.outputs[0],'Roughness':.62,'Subsurface Weight':.4,'Subsurface Radius':(.05,.08,.14),'Subsurface Scale':.5,'Normal':bp.outputs[0],'Sheen Weight':.25,'Sheen Roughness':.4,'Specular IOR Level':.35}); t.n('ShaderNodeOutputMaterial',{'Surface':b.outputs[0]}); _mt[k]=t.m; return t.m
def icemat(patch=.5,deep=(.010,.022,.040),crack=1.,name='ice',ps=.16,seed=0.):
    """black lake ice: a mirror with milk in it, cracks, and wind-blown snow lying on top"""
    t=newmat(name); g=t.n('ShaderNodeNewGeometry'); P=t.n('ShaderNodeVectorMath',{0:g.outputs['Position'],1:(seed,seed*.7,0)},operation='ADD').outputs[0]; dst=t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':1.3,'Detail':3.}); wp=t.n('ShaderNodeVectorMath',{0:dst.outputs[1],1:(.5,.5,.5)},operation='MULTIPLY'); P2=t.n('ShaderNodeVectorMath',{0:P,1:wp.outputs[0]},operation='ADD').outputs[0]
    cr=None
    for sc,wd,k in((.42,.010,1.),(1.3,.012,.6),(3.1,.018,.3)):
        v=t.n('ShaderNodeTexVoronoi',{'Vector':P2,'Scale':sc},feature='DISTANCE_TO_EDGE'); q=t.n('ShaderNodeMapRange',{'Value':v.outputs[0],'From Min':0.,'From Max':wd,'To Min':k*crack,'To Max':0.},clamp=True).outputs[0]; cr=q if cr is None else t.math('MAXIMUM',cr,q)
    st=t.n('ShaderNodeMapping',{'Vector':P,'Scale':(ps,ps*2.3,ps)}); sn=t.n('ShaderNodeTexNoise',{'Vector':st.outputs[0],'Scale':3.,'Detail':8.,'Roughness':.58,'Distortion':.4}); mk=t.n('ShaderNodeMapRange',{'Value':sn.outputs[0],'From Min':.62-patch*.25,'From Max':.72-patch*.25},clamp=True).outputs[0]; fine=t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':11.,'Detail':5.}); mlk=t.n('ShaderNodeTexNoise',{'Vector':P,'Scale':1.7,'Detail':6.}); c=t.n('ShaderNodeMix',data_type='RGBA'); t.t.links.new(t.math('ADD',t.math('MULTIPLY',cr,.8),t.math('MULTIPLY',t.math('SUBTRACT',mlk.outputs[0],.45),.5),clamp=True),c.inputs[0]); c.inputs[6].default_value=(*deep,1); c.inputs[7].default_value=(.20,.30,.42,1)
    rg=t.math('ADD',.07,t.math('ADD',t.math('MULTIPLY',fine.outputs[0],.16),t.math('MULTIPLY',cr,.35))); bp=t.n('ShaderNodeBump',{'Strength':.22,'Distance':.02,'Height':t.math('SUBTRACT',t.math('MULTIPLY',mlk.outputs[0],.8),t.math('MULTIPLY',cr,.4))}); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':c.outputs[2],'Roughness':rg,'Normal':bp.outputs[0],'Specular IOR Level':.7,'IOR':1.31}); s2=t.n('ShaderNodeBump',{'Strength':.6,'Distance':.04,'Height':t.math('ADD',mk,t.math('MULTIPLY',fine.outputs[0],.4))}); s=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(.55,.63,.78,1),'Roughness':.7,'Subsurface Weight':.2,'Subsurface Radius':(.05,.08,.12),'Subsurface Scale':.3,'Normal':s2.outputs[0]}); mx=t.n('ShaderNodeMixShader',{0:mk,1:b.outputs[0],2:s.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); return t.m
def plain(name,c,rough=.7,emit=None,es=1.,metal=0.,spec=.3,sss=0.,trans=0.,alpha=1.,sheen=0.):
    k=('plain',name)
    if k in _mt: return _mt[k]
    t=newmat(name); b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':(*c,1),'Roughness':rough,'Metallic':metal,'Specular IOR Level':spec,'Subsurface Weight':sss,'Subsurface Radius':(.05,.04,.03),'Sheen Weight':sheen}); sh=b.outputs[0]
    if emit is not None: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=es
    if trans: tr=t.n('ShaderNodeBsdfTranslucent',{'Color':(*c,1)}); sh=t.n('ShaderNodeMixShader',{0:trans,1:sh,2:tr.outputs[0]}).outputs[0]
    if alpha<1: tp=t.n('ShaderNodeBsdfTransparent'); sh=t.n('ShaderNodeMixShader',{0:alpha,1:tp.outputs[0],2:sh}).outputs[0]
    t.n('ShaderNodeOutputMaterial',{'Surface':sh}); _mt[k]=t.m; return t.m
def blade(name,root,tip,snow=0.,trans=.35,rough=.6):
    """grass, reeds, needles: colour along the blade, every blade a little different, snow on the tips"""
    k=('blade',name)
    if k in _mt: return _mt[k]
    t=newmat(name); hi=t.n('ShaderNodeHairInfo'); r=t.n('ShaderNodeValToRGB',{0:hi.outputs['Intercept']}); e=r.color_ramp.elements; e[0].position=0.; e[0].color=(*root,1); e[1].position=1.; e[1].color=(*tip,1); rn=t.n('ShaderNodeMapRange',{'Value':hi.outputs['Random'],'To Min':.5,'To Max':1.45}); c=t.n('ShaderNodeVectorMath',{0:r.outputs[0]},operation='SCALE'); t.t.links.new(rn.outputs[0],c.inputs['Scale']); col=c.outputs[0]
    if snow: g=t.n('ShaderNodeNewGeometry'); z=t.n('ShaderNodeSeparateXYZ',{0:g.outputs['Normal']}).outputs[2]; f=t.n('ShaderNodeMapRange',{'Value':t.math('ADD',z,t.math('MULTIPLY',hi.outputs['Random'],.6)),'From Min':1.15-snow,'From Max':1.45-snow},clamp=True); m=t.n('ShaderNodeMix',data_type='RGBA'); t.t.links.new(f.outputs[0],m.inputs[0]); t.t.links.new(col,m.inputs[6]); m.inputs[7].default_value=(.60,.68,.82,1); col=m.outputs[2]
    d=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':rough,'Specular IOR Level':.3}); tr=t.n('ShaderNodeBsdfTranslucent',{'Color':col}); mx=t.n('ShaderNodeMixShader',{0:trans,1:d.outputs[0],2:tr.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':mx.outputs[0]}); _mt[k]=t.m; return t.m
# ------------------------------------------------------------------ ground
def fbm(x,y,s=1.,seed=0,o=4):
    """-1..1"""
    N=air.N3; n=N.shape[0]; out=np.zeros(np.shape(x)); a=1.; w=0
    for k in range(o):
        u=np.mod(np.asarray(x)*s*2**k/8+seed*.37+k*.13,1)*n; v=np.mod(np.asarray(y)*s*2**k/8+seed*.71+k*.29,1)*n; i=u.astype(int)%n; j=v.astype(int)%n; fu=u-np.floor(u); fv=v-np.floor(v); z=(seed*7+k*11)%n; i1=(i+1)%n; j1=(j+1)%n; q=(N[i,j,z]*(1-fu)+N[i1,j,z]*fu)*(1-fv)+(N[i,j1,z]*(1-fu)+N[i1,j1,z]*fu)*fv; out=out+a*(q*2-1); w+=a; a*=.5
    return out/w
def terrain(h,x0,x1,y0,y1,nx=260,ny=220,mat=None,dense=None,py=1.0):
    """height field; py>1 puts more rows near the camera"""
    x=np.linspace(x0,x1,nx); y=y0+(y1-y0)*np.linspace(0,1,ny)**py; X,Y=np.meshgrid(x,y); Z=h(X,Y); j,i=np.meshgrid(np.arange(ny-1),np.arange(nx-1),indexing='ij'); a=(j*nx+i).ravel(); return mesh(np.stack([X,Y,Z],-1).reshape(-1,3),np.stack([a,a+1,a+nx+1,a+nx],-1),mat,name='ground')
def tuft(P,h,r,seed=0,seg=7,lean=.35,bend=.6):
    """blades from the points P: rest shape and how much each part gives way"""
    R=np.random.RandomState(seed); n=len(P); t=np.linspace(0,1,seg); hh=(h*R.uniform(.45,1.25,n)); a=R.uniform(0,6.28,n); l=lean*R.uniform(.1,1.4,n); d=np.stack([np.cos(a),np.sin(a)],1)*l[:,None]; X=np.zeros((n,seg,3)); X[...,2]=P[:,2:3]+hh[:,None]*t*(1-.22*bend*t*l[:,None]*2); X[...,:2]=P[:,None,:2]+d[:,None]*(hh[:,None]*t**1.8)[...,None]; rr=r*R.uniform(.6,1.3,n)[:,None]*(1-.86*t**1.6); return X,rr,hh,R.uniform(0,6.28,n)
class Wind:
    """grass, reeds and twigs of a scene, bent anew in every frame"""
    def __init__(s): s.L=[]
    def add(s,o,X,h,ph,k=1.): s.L.append((o,X,h,ph,k))
    def blow(s,t,dir=(1,.1),k=1.):
        d=unit(V(dir[0],dir[1],0))
        for o,X,h,ph,q in s.L:
            u=np.linspace(0,1,X.shape[1]); g=.55+.45*fbm(X[:,0,0]*.5-t*1.5*d[0],X[:,0,1]*.5-t*1.5*d[1],1.2,3,2); a=(.30*g+.10*np.sin(t*5.2+ph)*g+.05*np.sin(t*9.1+ph*2))*k*q; Y=X.copy(); Y+=d*(a[:,None]*h[:,None]*u**1.9)[...,None]; Y[...,2]-=(a[:,None]**2*h[:,None]*.5*u**2); move(o,Y)
def scatter(h,x0,x1,y0,y1,n,seed=0,dens=None,sink=.02):
    R=np.random.RandomState(seed); x=R.uniform(x0,x1,n); y=R.uniform(y0,y1,n)
    if dens is not None: k=R.uniform(0,1,n)<dens(x,y); x,y=x[k],y[k]
    return np.stack([x,y,h(x,y)-sink],1)
# ------------------------------------------------------------------ trees
def walk(R,p,d,L,n,wander,grav=0.):
    P=[p]; d=unit(d); s=R.uniform(0,99,3); k=R.uniform(2,3.4,3)
    for i in range(n): u=i/n; w=np.sin(s+u*k*3)*.6+np.sin(s*2+u*k*7)*.4; d=unit(d+w*wander*np.array([1,.8,.8])*.5+V(0,0,grav)); P.append(P[-1]+d*L/n)
    return np.array(P)
def tree(seed=1,H=9.,R0=.3,lean=0.,depth=4,spread=1.,mat=None,roots=7,twig=True,link=True,first=.34):
    """a bare old tree: trunk, crooked arms, twigs down to a few millimetres"""
    R=np.random.RandomState(seed); m=MB(); tw=[]
    def br(p,d,L,r,k):
        n=max(5,int(L*4)) if k>1 else 5; P=walk(R,p,d,L,n,.55 if k<depth else .25,.035 if k>1 else -.01)
        if k<=1 and twig: tw.append((P,r)); 
        else: m.tube(P,r*(1-np.linspace(0,1,len(P))*.75)+.003,[0,4,5,7,9,12][min(5,k+1)],.18 if k>2 else 0,seed+k)
        if k<=0: return
        c=[0,4,5,5,6][min(4,k)]
        for i in range(c):
            u=.25+.72*(i+R.uniform(0,.7))/c; j=min(len(P)-2,int(u*(len(P)-1))); dd=unit(P[j+1]-P[j]); q=np.cross(dd,unit(R.normal(0,1,3))); q=unit(q); br(P[j],unit(dd*.62+q*R.uniform(.55,1.05)*spread+V(0,0,R.uniform(-.05,.4))),L*R.uniform(.42,.68),r*(1-u*.72)*R.uniform(.5,.72),k-1)
    T=walk(R,V(0,0,-.3),V(lean,0,1),H*.6,26,.20); u=np.linspace(0,1,len(T)); m.tube(T,R0*(1+1.3*np.exp(-u*14))*(1-.5*u),18,.22,seed)
    top=T[-1]; dd=unit(T[-1]-T[-3])
    for s in(-1,1,-.2): br(top-dd*.1,unit(dd+V(s*.8*spread,R.uniform(-.4,.4),.2)),H*.40,R0*.42,depth-1)
    for i in range(6): uu=first+.10*i; j=int(uu*(len(T)-1)); a=R.uniform(0,6.28) if i>3 else (0 if i%2 else math.pi)+R.uniform(-.6,.6); br(T[j],unit(V(math.cos(a)*spread,math.sin(a)*spread,R.uniform(.15,.7))),H*R.uniform(.24,.40),R0*.36,depth-1)
    for i in range(roots):
        a=2*math.pi*(i+R.uniform(0,.5))/roots; P=[V(math.cos(a)*R0*.6,math.sin(a)*R0*.6,R0*1.4)]; d=unit(V(math.cos(a),math.sin(a),-.7))
        for k in range(8): d=unit(d+V(R.uniform(-.25,.25),R.uniform(-.25,.25),-.05 if P[-1][2]>.05 else .06)); P.append(P[-1]+d*R0*.7)
        m.tube(np.array(P),R0*.42*(1-np.linspace(0,1,9))**.8+.01,9,.15,i)
    mat=mat or bark(); a=m.obj(mat,link=link,name='tree')
    if not tw: return [a]
    n=6; X=np.stack([P[np.linspace(0,len(P)-1,n).astype(int)] for P,_ in tw]); r=np.stack([rr*(1-np.linspace(0,1,n)*.8)+.0016 for _,rr in tw]); return [a,curves(X,r,blade('twig',(.045,.042,.050),(.030,.030,.040),.55,0.),link=link)]
def bark(snow=.42): return pbr('bark_willow_02',.55,(.42,.46,.58),.35,.85,1.,snow,5.)
def fir(seed=1,H=9.,link=True,snow=1.,dense=1.,name='fir'):
    """a fir with needles, branches heavy with snow. Returns data blocks, so a wood can repeat them"""
    R=np.random.RandomState(seed); m=MB(); u=np.linspace(0,1,14); T=np.stack([np.sin(u*3+seed)*.05*H*.1,np.cos(u*2.3+seed)*.05*H*.1,-.3+u*(H+.3)],1); m.tube(T,.018*H*(1-u*.94)+.005,8,.15,seed); X=[]; W=[]; SN=[]
    z=.10*H
    while z<H*.985:
        q=z/H; L=(1-q)**.85*H*.27*R.uniform(.75,1.15)+.08; c=int(R.randint(5,8)*(1 if q<.8 else .8)); a0=R.uniform(0,6.28)
        for i in range(c):
            a=a0+6.28*i/c+R.uniform(-.25,.25); l=L*R.uniform(.7,1.15); d=V(math.cos(a),math.sin(a),0); s=np.linspace(0,1,8); P=np.stack([np.interp(z,T[:,2],T[:,0])+d[0]*l*s,np.interp(z,T[:,2],T[:,1])+d[1]*l*s,z+l*(.10*s-.62*s**1.7*(1-.5*q)+.22*s**4)],1); m.tube(P,(.010*H*(1-q)*.5+.004)*(1-s*.8),4); sd=V(-d[1],d[0],0); n=int((26+l*46)*dense)
            for k in range(n):
                w=R.uniform(.12,1); p=np.array([np.interp(w,s,P[:,e]) for e in range(3)]); g=(1 if k%2 else -1); ll=(.055+.30*l*(1-w)**.7*w**.3)*R.uniform(.6,1.2); dd=unit(d*.75+sd*g*R.uniform(.5,1.1)+V(0,0,-.35)); Q=p+dd*ll*np.linspace(0,1,4)[:,None]; Q[:,2]-=np.linspace(0,1,4)**2*ll*.35; W.append(Q)
            if snow: P2=P[1:].copy(); P2[:,2]+=.035*l+.01; SN.append((P2,l))
        z+=H*(.030+.022*(1-q))*R.uniform(.8,1.2)
    W=np.array(W); nn=W.shape[0]; X=[]; rr=[]; k=9
    for j in range(k):   # needles round every twig
        f=(j+.5)/k*3; i=int(f); w=f-i; p=W[:,i]*(1-w)+W[:,i+1]*w; t=W[:,i+1]-W[:,i]; t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-6); 
        for g in range(3): q=R.normal(0,1,(nn,3)); q=q-t*(q*t).sum(1,keepdims=True); q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6); l=R.uniform(.028,.062,nn)[:,None]*(H/9)**.6; X.append(np.stack([p,p+(t*.6+q*.7)*l*.5,p+(t*.75+q*.75-V(0,0,.12))*l],1))
    X=np.concatenate(X); A=[m.obj(bark(.2),link=False,name=name+'t'),curves(X,np.array([[.0042,.0036,.0012]])*(H/9)**.5,blade('needle',(.012,.022,.024),(.030,.050,.052),.62*snow,.15),link=False,name=name+'n')]
    if snow:
        b=MB()
        for i,(P,l) in enumerate(SN):
            w=.10*l+.02; s=np.linspace(0,1,len(P)); d=unit(P[-1]*V(1,1,0)-P[0]*V(1,1,0)+1e-6); sd=V(-d[1],d[0],0); c=np.linspace(-1,1,5); G=P[:,None]+(sd*(c[:,None])*w*1.15)[None]*(np.sin(np.pi*np.clip(s*.9+.12,0,1))[:,None,None]*(1+.35*np.sin(i*3.1+s*9)[:,None,None])); G[...,2]+=(.05*l+.012)*(1-c**2)[None]*np.sin(np.pi*np.clip(s+.05,0,1))[:,None]-.10*w*np.abs(c)[None]; j,k_=np.meshgrid(np.arange(len(P)-1),np.arange(4),indexing='ij'); a=(j*5+k_).ravel(); b.add(G.reshape(-1,3),np.stack([a,a+1,a+6,a+5],-1))
        A.append(b.obj(snowmat(),link=False,name=name+'s'))
    return A if not link else [put(q) if isinstance(q,bpy.types.Mesh) else put(q) for q in A]
# ------------------------------------------------------------------ a figure in the scene
class Actor(Stage):
    off=None      # cloth and hair stop at height 0: people under water are built high up and hung down into the scene
    """one figure inside a scene that already exists. near: how many metres to the lens, decides how thick a hair must be to be seen"""
    def __init__(s,who,per=100,rad=.0024,edge=.35):
        s.who=who; s.sc=bpy.context.scene; s.per,s.rad=per,rad; s.mats={}; s.fig=CAST[who](); s.obs=[]; s.edge=edge; s.col=bpy.data.collections.get('cast') or bpy.data.collections.new('cast')
    def mat(s,k,p,par,i):
        n=len(s.mats); m=super().mat(k,p,par,i)
        if len(s.mats)>n and p['kind'] in('cloth','skin','leather','bone','felt'):      # the airy edge of the game figures would eat thin fingers here
            for q in m.node_tree.nodes:
                if q.type=='MAP_RANGE': q.inputs['To Max'].default_value*=s.edge if p['kind']=='cloth' else 0.
        if len(s.mats)>n and p['kind']=='hair':      # solid strands: no see-through tips, three times faster
            for q in m.node_tree.nodes:
                if q.type=='MAP_RANGE' and abs(q.inputs['To Max'].default_value-.25)<1e-3: q.inputs['To Max'].default_value=1.
        return m
    def show(s,mo,i,par,deform=None,extra=()):
        s.clear(); P=shapes(s.fig,mo,i,par)
        for sd in 'lr':     # wrist and ball of the thumb: one piece of flesh from sleeve to fingertip
            H,E,Mi,Ix,Pk,Th=[mo.pos(q+'_'+sd,i) for q in('hand','lowerarm','middle_01','index_01','pinky_01','thumb_02')]; hp=[q for q in P if q.get('part')=='hand']
            if hp: P.append(dict(g=core.join([core.tube([E*.22+H*.78,H,H*.5+Mi*.5,Mi],[.021,.022,.025,.019],12,9,.72,side=Ix-Pk),core.tube([H*.85+Mi*.15,H*.55+Th*.45,Th,Th+(Th-H)*.28],[.018,.016,.0125,.008],10,8),core.tube([H*.4+Ix*.6,Ix],[.016,.013],8,5),core.tube([H*.4+Pk*.6,Pk],[.015,.012],8,5)]),c=hp[0]['c'],kind=hp[0].get('kind','skin'),part='hand'))
        for q in P:         # skirts fall in long soft folds
            if q.get('part')=='skirt' and 'grid' in q:
                nv=q['grid'].shape[0]; X=q['g'][0].reshape(nv,-1,3); w=X.shape[1]; wrap=not q['ggap']; Y=np.concatenate([X[:,-7:-1],X,X[:,1:7]],1) if wrap else X; Y=np.stack([cv2.GaussianBlur(Y[...,k].astype(np.float32),(0,0),sigmaX=1.5,sigmaY=2.2,borderType=cv2.BORDER_REPLICATE) for k in range(3)],-1); Y=Y[:,6:6+w] if wrap else Y; ce=X.mean(1,keepdims=True); rx_=np.linalg.norm(X-ce,axis=2,keepdims=True); ry_=np.linalg.norm(Y-ce,axis=2,keepdims=True); Y=ce+(Y-ce)*np.maximum(1.,(rx_+.026)/np.maximum(ry_,1e-4)*(rx_>ry_-.004))      # but never through a knee
                u=np.linspace(0,1,nv)[:,None,None]; k=np.clip(np.minimum(u/.10,1),0,1); q['g']=((X*(1-k)+Y*k).reshape(-1,3),q['g'][1],q['g'][2])
        for q in P:         # a ribbon is silk, not bone
            if 'kind' not in q and q['c'][2]>q['c'][0]*1.4: q['kind']='cloth'; q['part']='bow'; q['c']=np.asarray(q['c'],float)*V(.80,.95,1.10)
        P+=list(extra)
        if deform: P=deform(P)
        s.add(P,par,i); s.parts=P
        for o in s.obs:
            s.col.objects.link(o)
            if s.off is not None: o.location=s.off
        return s.box
PAR={'spine_01':'pelvis','spine_02':'spine_01','spine_03':'spine_02','neck_01':'spine_03','Head':'neck_01'}
for sd in 'lr': PAR.update({f'clavicle_{sd}':'spine_03',f'upperarm_{sd}':f'clavicle_{sd}',f'lowerarm_{sd}':f'upperarm_{sd}',f'hand_{sd}':f'lowerarm_{sd}',f'middle_01_{sd}':f'hand_{sd}',f'middle_03_{sd}':f'middle_01_{sd}',f'thumb_02_{sd}':f'hand_{sd}',f'index_01_{sd}':f'hand_{sd}',f'pinky_01_{sd}':f'hand_{sd}',f'thigh_{sd}':'pelvis',f'calf_{sd}':f'thigh_{sd}',f'foot_{sd}':f'calf_{sd}',f'ball_{sd}':f'foot_{sd}'})
ORD=['pelvis','spine_01','spine_02','spine_03','neck_01','Head']+[b for sd in 'lr' for b in(f'clavicle_{sd}',f'upperarm_{sd}',f'lowerarm_{sd}',f'hand_{sd}',f'middle_01_{sd}',f'middle_03_{sd}',f'thumb_02_{sd}',f'index_01_{sd}',f'pinky_01_{sd}')]+[b for sd in 'lr' for b in(f'thigh_{sd}',f'calf_{sd}',f'foot_{sd}',f'ball_{sd}')]
KIDS={b:[c for c in ORD if c==b or any(c==x for x in [])] for b in ORD}
def _desc(b): L=[b]; [L.extend(_desc(c)) for c in ORD if PAR.get(c)==b]; return L
KIDS={b:_desc(b) for b in ORD}
_clip={}
def clip(a):
    if a not in _clip: _clip[a]=core.Z['A_'+a].astype(np.float64)
    return _clip[a]
def _q(R):
    U,_,W=np.linalg.svd(R); R=U@W; return mathutils.Matrix(R.tolist()).to_quaternion()
def pose(layers):
    """[(clip, frame (loops), weight)] -> joints; turned joint by joint, so nothing shrinks between two movements"""
    L=[(clip(a),f,w) for a,f,w in layers if w>1e-3]; tot=sum(w for *_,w in L); F=[]
    for X,f,w in L: n=len(X)-1; f=f%n; k=int(f); u=f-k; F.append((X[k],X[(k+1)],u,w/tot))
    G=np.zeros((len(core.BONES),4,4)); 
    for b in ORD:
        p=PAR.get(b); q=None; t=np.zeros(3); aw=0
        for A,B,u,w in F:
            for M,ww in((A,(1-u)*w),(B,u*w)):
                if ww<=1e-6: continue
                l=M[BI[b]] if p is None else np.linalg.inv(M[BI[p]])@M[BI[b]]; r=_q(l[:3,:3]); t=t+l[:3,3]*ww; aw+=ww; q=r if q is None else q.slerp(r,ww/aw)
        l=np.eye(4); l[:3,:3]=np.array(q.to_matrix()); l[:3,3]=t; G[BI[b]]=l if p is None else G[BI[p]]@l
    return G
def turn(m,b,R3,about=None):
    """turns a joint and everything that hangs on it (R3 in the axes of the figure)"""
    o=m[BI[b],:3,3].copy() if about is None else np.asarray(about,float); T=np.eye(4); T[:3,:3]=R3; T[:3,3]=o-R3@o
    for c in KIDS[b]: m[BI[c]]=T@m[BI[c]]
def ikleg(m,sd,target,pole=(0,-1,.1),w=1.,flat=None):
    """puts a foot somewhere; the knee follows"""
    S,E,H=[m[BI[b+'_'+sd],:3,3].copy() for b in('thigh','calf','foot')]; l1=np.linalg.norm(E-S); l2=np.linalg.norm(H-E); T=H*(1-w)+np.asarray(target,float)*w; d=T-S; D=min(max(np.linalg.norm(d),.1),(l1+l2)*.992); d=unit(d); a=math.acos(np.clip((l1*l1+D*D-l2*l2)/(2*l1*D),-1,1)); p=np.asarray(pole,float); p=unit(p-d*(p@d)); E2=S+d*math.cos(a)*l1+p*math.sin(a)*l1; H2=S+d*D; dl=m[BI['ball_'+sd],:3,3]-H
    if flat is not None: dl=np.asarray(flat,float)*np.linalg.norm(dl)
    m[BI['calf_'+sd],:3,3]=E2; m[BI['foot_'+sd],:3,3]=H2; m[BI['ball_'+sd],:3,3]=H2+dl
class Take(core.Motion):
    """a figure through a whole shot. fn(t) -> dict(L=layers, at=(x,y,z), yaw, lean, side, pitch, hyaw, roll, mods). Hair and cloth lag behind the true path of the body"""
    def __init__(s,fig,fn,dur,fps): s.f,s.fn,s.fps=fig,fn,fps; s.n=max(2,int(dur*fps)); s.loop=False; s.c={}
    def frame(s,k):
        if k in s.c: return s.c[k]
        if len(s.c)>90: s.c.clear()
        F=s.f; q=s.fn(k/s.fps); m=pose(q['L']); lk=lambda a,d: q.get(a,d); pz=m[BI['pelvis'],2,3]; d=np.array([0,0,-pz*(1-F.leg)])
        for b in core.LEGS: m[BI[b],2,3]*=F.leg
        for b in ['pelvis']+core.UP: m[BI[b],:3,3]+=d
        c=m[BI['spine_03']]; ax=c[:3,0].copy(); o=c[:3,3].copy()
        for sd in 'lr':
            e=m[BI['upperarm_'+sd],:3,3]-o; off=-ax*(e@ax)*(1-F.sh)
            for b in core.ARM(sd): m[BI[b],:3,3]+=off
        if lk('pre',None): q['pre'](m)
        ln,sl,tw=lk('lean',0),lk('side',0),lk('twist',0)
        if ln or sl or tw:
            for b,w in(('spine_01',.4),('spine_02',.3),('spine_03',.3)): turn(m,b,core.rot('X',ln*w)[:3,:3]@core.rot('Y',sl*w)[:3,:3]@core.rot('Z',tw*w)[:3,:3])
            turn(m,'Head',core.rot('X',-ln*.6)[:3,:3]@core.rot('Y',-sl*.5)[:3,:3])
        if F.neckup: m[BI['Head'],:3,3]+=unit(m[BI['Head'],:3,3]-m[BI['neck_01'],:3,3])*F.neckup
        if lk('mods',None): q['mods'](m)
        hm=m[BI['Head']]; h=F.head*lk('hk',1.); m[BI['Head']]=hm@core.rot('X',lk('pitch',0))@core.rot('Y',lk('hyaw',0))@core.rot('Z',lk('roll',0))@np.diag([h,h,h,1.])
        W=np.eye(4); W[:3,:3]=lk('R',Rz(lk('yaw',0))); W[:3,3]=lk('at',(0,0,0)); pv=lk('about',None)
        if pv is not None: W[:3,3]+=np.asarray(pv)-W[:3,:3]@np.asarray(pv)
        m=W[None]@m
        if lk('fix',None): m[:,:3,3]+=q['fix'](m)      # move the whole body so that something touches
        if lk('world',None): q['world'](m)             # hands that hold a place in the world
        s.c[k]=m; return m
    def at(s,b,i,D=True):
        i=max(0.,min(s.n-1,i)); k=int(i); u=i-k; X=s.frame(k)[BI[b]]
        if u>1e-4: X=X*(1-u)+s.frame(min(k+1,s.n-1))[BI[b]]*u
        return X@core.IREST[BI[b]] if D else X
    M=property(lambda s:(_ for _ in ()).throw(AttributeError('use frame()')))
def key(t,*K,ease=True):
    """K: (time,value)... smooth between the keys"""
    if t<=K[0][0]: return np.asarray(K[0][1],float)*1.
    for (a,x),(b,y) in zip(K[:-1],K[1:]):
        if t<=b: u=(t-a)/(b-a); u=u*u*(3-2*u) if ease else u; return np.asarray(x,float)*(1-u)+np.asarray(y,float)*u
    return np.asarray(K[-1][1],float)*1.
# ------------------------------------------------------------------ the scene
class Scene:
    def __init__(s,W=1280,H=720,spp=48,seed=0,threads=0,bounces=4):
        _lib.clear(); _im.clear(); _mt.clear(); bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=sc=bpy.context.scene; bpy.data.collections.new('cast'); sc.render.engine='CYCLES'; c=sc.cycles; c.samples=spp; c.use_adaptive_sampling=True; c.adaptive_threshold=.05; c.adaptive_min_samples=8; c.use_denoising=True; c.denoising_input_passes='RGB_ALBEDO_NORMAL'; c.denoising_prefilter='ACCURATE'; c.max_bounces=bounces; c.transparent_max_bounces=10; c.diffuse_bounces=2; c.glossy_bounces=2; c.transmission_bounces=3; c.caustics_reflective=False; c.caustics_refractive=False; c.sample_clamp_indirect=4.; c.pixel_filter_type='BLACKMAN_HARRIS'; c.filter_width=1.7
        if threads: sc.render.threads_mode='FIXED'; sc.render.threads=threads
        s.W,s.H=W,H; sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.film_transparent=True; sc.render.use_persistent_data=True; vl=sc.view_layers[0]; vl.use_pass_mist=True; im=sc.render.image_settings
        if hasattr(im,'media_type'): im.media_type='MULTI_LAYER_IMAGE'
        im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'; sc.view_settings.view_transform='Raw' if 'Raw' in [e.identifier for e in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'Standard'
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; s.w=w; w.mist_settings.start=0.; w.mist_settings.depth=120.; w.mist_settings.falloff='INVERSE_QUADRATIC'; s.far=120.; s.camo=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(s.camo); sc.camera=s.camo; s.camo.data.clip_start=.05; s.camo.data.clip_end=400; s.camo.data.sensor_width=36; s.wind=Wind(); s.lamps={}; s.sm=[]; s.seed=seed
    def world(s,col,k=1.,moon=None,mcol=(1,1,1),mk=0.,wide=14.):
        """light of the night sky, with a glow round the moon for everything that mirrors"""
        t=NT(s.w); g=t.n('ShaderNodeTexCoord'); n=t.n('ShaderNodeSeparateXYZ',{0:g.outputs['Generated']}); up=t.n('ShaderNodeMapRange',{'Value':n.outputs[2],'From Min':-.1,'From Max':.7,'To Min':1.5,'To Max':.55}); a=t.n('ShaderNodeBackground',{'Color':(*col,1),'Strength':t.math('MULTIPLY',up.outputs[0],k)}); sh=a.outputs[0]
        if moon is not None: d=t.n('ShaderNodeVectorMath',{0:g.outputs['Generated'],1:tuple(unit(moon))},operation='DOT_PRODUCT'); q=t.math('POWER',t.math('MAXIMUM',d.outputs['Value'],0.),900./wide); e=t.n('ShaderNodeBackground',{'Color':(*mcol,1),'Strength':t.math('MULTIPLY',q,mk)}); s.wm=e; sh=t.n('ShaderNodeAddShader',{0:sh,1:e.outputs[0]}).outputs[0]
        t.n('ShaderNodeOutputWorld',{'Surface':sh})
    def sun(s,d,e,col,ang=2.,name=None):
        """d: where it stands"""
        q=bpy.data.lights.new('s','SUN'); q.energy=e; q.color=col; q.angle=math.radians(ang); o=bpy.data.objects.new('s',q); s.sc.collection.objects.link(o); o.rotation_euler=mathutils.Vector(unit(d)).to_track_quat('Z','Y').to_euler(); s.lamps[name or len(s.lamps)]=o; return o
    def area(s,p,to,e,col,size=2.,name=None,shape='DISK'):
        q=bpy.data.lights.new('a','AREA'); q.energy=e; q.color=col; q.size=size; q.shape=shape; o=bpy.data.objects.new('a',q); s.sc.collection.objects.link(o); o.location=p; o.rotation_euler=mathutils.Vector(np.asarray(p,float)-np.asarray(to,float)).to_track_quat('Z','Y').to_euler(); s.lamps[name or len(s.lamps)]=o; return o
    def point(s,p,e,col,r=.04,name=None): q=bpy.data.lights.new('p','POINT'); q.energy=e; q.color=col; q.shadow_soft_size=r; o=bpy.data.objects.new('p',q); s.sc.collection.objects.link(o); o.location=p; s.lamps[name or len(s.lamps)]=o; return o
    def only(s,o):
        """this lamp is for the figures: the rim that lifts them out of the night"""
        c=bpy.data.collections.get('cast') or bpy.data.collections.new('cast'); o.light_linking.receiver_collection=c; return o
    def lens(s,cam,focus=None,fst=2.8):
        M=np.eye(4); M[:3,0],M[:3,1],M[:3,2]=cam.B[0],cam.B[1],-cam.B[2]; M[:3,3]=cam.C; s.camo.matrix_world=mathutils.Matrix(M.tolist()); d=s.camo.data; d.type='PERSP'; d.lens=cam.lens; d.dof.use_dof=focus is not None
        if focus is not None: d.dof.focus_distance=focus; d.dof.aperture_fstop=fst; d.dof.aperture_blades=0
        s.cam,s.focus,s.fst=cam,focus,fst
    def render(s,path):
        s.tr=0.
        if DRY: return np.full((s.H,s.W,3),.1,np.float32),np.ones((s.H,s.W),np.float32),np.full((s.H,s.W),6.,np.float32)
        s.sc.render.filepath=path; t0=time.time(); bpy.ops.render.render(write_still=True); s.tr=time.time()-t0; import OpenEXR
        with OpenEXR.File(path,separate_channels=True) as f: ch={(q.name() or '')+'|'+k:np.asarray(v.pixels,np.float32) for q in f.parts for k,v in q.channels.items()}
        g=lambda *e: next(ch[k] for k in ch if any(k.endswith(x) for x in e)); c=np.stack([g('Combined.R'),g('Combined.G'),g('Combined.B')],-1); a=g('Combined.A').clip(0,1); m=g('Mist.Z','Mist.V','Mist.X','Mist'); os.remove(path); seen=np.maximum(1-m,0); q=1-seen/np.maximum(a,1e-3); d=np.where(a>.01,np.clip(q,0,1)**2*s.far,s.far*3).astype(np.float32); d=np.minimum(d,cv2.medianBlur(d,5)); return c,a,np.maximum(d,.05)
    def shade(s,d,centre,size,depth=60.,res=768,hide=(),blur=1.2,hard=14.,out=1.,least=0.):
        """what the light at direction d cannot reach: one quick picture from where it stands. Returns (map, matrix) for air.py"""
        if DRY: return np.full((res,res),depth*9,np.float32),np.eye(4)
        import mathutils as mu; sc=s.sc; d=unit(d); R=np.array(mu.Vector(d).to_track_quat('Z','Y').to_matrix()); C=np.asarray(centre,float)+d*depth*.5; keep=(sc.camera,sc.render.resolution_x,sc.render.resolution_y,sc.cycles.samples,sc.cycles.use_denoising,s.w.mist_settings.depth,s.w.mist_settings.falloff,sc.cycles.max_bounces); cd=bpy.data.cameras.new('sm'); cd.type='ORTHO'; cd.ortho_scale=size; cd.clip_end=depth*1.2; cd.clip_start=.01; co=bpy.data.objects.new('sm',cd); sc.collection.objects.link(co); M=np.eye(4); M[:3,:3]=R; M[:3,3]=C; co.matrix_world=mu.Matrix(M.tolist()); sc.camera=co; sc.render.resolution_x=sc.render.resolution_y=res; sc.cycles.samples=2; sc.cycles.use_denoising=False; s.w.mist_settings.depth=depth; s.w.mist_settings.falloff='LINEAR'; sc.cycles.max_bounces=0
        for o in hide: o.hide_render=True
        f0=s.far; s.far=depth; p='/tmp/sm_%d.exr'%os.getpid(); sc.render.filepath=p; bpy.ops.render.render(write_still=True); import OpenEXR
        with OpenEXR.File(p,separate_channels=True) as f: ch={k:np.asarray(v.pixels,np.float32) for q in f.parts for k,v in q.channels.items()}
        m=next(v for k,v in ch.items() if 'Mist' in k); os.remove(p); s.far=f0; Dm=np.clip(m,0,1)*depth
        for o in hide: o.hide_render=False
        sc.camera,sc.render.resolution_x,sc.render.resolution_y,sc.cycles.samples,sc.cycles.use_denoising,s.w.mist_settings.depth,s.w.mist_settings.falloff,sc.cycles.max_bounces=keep; bpy.data.objects.remove(co); bpy.data.cameras.remove(cd)
        Dm=np.where(Dm>depth*.995,depth*9,Dm); D8=cv2.GaussianBlur(np.minimum(Dm,depth*2),(0,0),blur) if blur else Dm; X,Y,Z_=R[:,0],R[:,1],-R[:,2]; B=np.zeros((4,4)); B[0,:3]=X/size; B[0,3]=.5-X@C/size; B[1,:3]=-Y/size; B[1,3]=.5+Y@C/size; B[2,:3]=Z_; B[2,3]=-Z_@C; B[3,0]=hard; B[3,1]=out; B[3,2]=least; return D8.astype(np.float32),B
