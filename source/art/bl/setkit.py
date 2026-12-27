"""a room as real geometry with rendered surfaces.
The room is made of ITEMS (sets.py). Items that hide each other go to different LAYERS. Every layer is photographed from the front and from four tilted sides by a camera without perspective, while everything else is invisible to the camera
but still throws shadow and light. Every face of the model then takes its picture from the side that sees it best: sharp, denoised, and nothing is missing when the camera of the game looks round a chair.
python setkit.py render NAME SHARD SHARDS OUT      the photographs (build machines)
python setkit.py pack NAME IN OUT                  model + one picture sheet for the game"""
import sys,os,math,json,time; import numpy as np,bpy,bmesh,mathutils,mathutils.bvhtree
from sets import Set,SETS_,CAMS,G,cam
c_,s_=math.cos(math.radians(40)),math.sin(math.radians(40)); q_=math.sqrt(.5)
DIRS={'f':((1,0,0),(0,1,0)),'t':((1,0,0),(0,c_,-s_)),'b':((1,0,0),(0,c_,s_)),'l':((q_,0,q_),(0,1,0)),'r':((q_,0,-q_),(0,1,0))}
DIRS={k:(np.array(r,float),np.array(u,float),np.cross(r,u)) for k,(r,u) in DIRS.items()}; DEN={'f':1.,'t':.72,'b':.62,'l':.72,'r':.72}
IG=np.array([[1,0,0],[0,0,-1],[0,1,0.]])
def wverts(o): v=np.zeros(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',v); M=np.array(o.matrix_world); v=v.reshape(-1,3)@M[:3,:3].T+M[:3,3]; return v@np.array([[1,0,0],[0,0,-1],[0,1,0.]]).T@np.eye(3) if False else np.stack([v[:,0],v[:,2],-v[:,1]],1)
def bounds(L): V=np.concatenate([wverts(o) for o in L if len(o.data.vertices)]); return V
def plan(S):
    """which item is photographed in which layer: nothing in a layer stands in front of something else of the same layer"""
    for it in S.items: V=bounds(it['obs']); it['V']=V; it['b']=(V[:,0].min()-.05,V[:,0].max()+.05,V[:,1].min()-.05,V[:,1].max()+.05); it['z']=(V[:,2].min(),V[:,2].max())
    L=[]
    for it in S.items:
        if it['shell']: it['layer']=0; continue
        b=it['b']; k=1
        while any(q['layer']==k and not(q['b'][1]<b[0] or q['b'][0]>b[1] or q['b'][3]<b[2] or q['b'][2]>b[3]) for q in L): k+=1
        it['layer']=k; L.append(it)
    return max(it['layer'] for it in S.items)+1
def region(S,k,d):
    r,u,n=DIRS[d]; L=[it for it in S.items if it['layer']==k and (d=='f' or it['shell'] or it['z'][1]-it['z'][0]>.07)]
    if not L: return None
    V=np.concatenate([it['V'] for it in L]); a,b=V@r,V@u; return a.min()-.04,a.max()+.04,b.min()-.04,b.max()+.04
def setup(S,spp,ppm):
    sc=S.sc; sc.render.film_transparent=True; c=sc.cycles; c.samples=spp; c.use_adaptive_sampling=True; c.adaptive_threshold=.02; c.denoising_input_passes='RGB_ALBEDO_NORMAL'; vl=sc.view_layers[0]; vl.use_pass_diffuse_color=True; im=sc.render.image_settings
    try: im.media_type='MULTI_LAYER_IMAGE'
    except Exception: pass
    im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'
def light(S,kind):
    for o in bpy.data.objects:
        if o.type=='LIGHT': o.hide_render=not o.data.name.startswith(kind)
    for k,m in S.M.items():
        cold=k.startswith('night'); warm=k in('fl','coal','flame')
        if cold or warm:
            for nd in m.node_tree.nodes:
                if nd.type=='EMISSION': e=nd.get('e0'); nd['e0']=e=nd.inputs['Strength'].default_value if e is None else e; nd.inputs['Strength'].default_value=e if (cold and kind=='cold') or (warm and kind=='warm') else 0.
    b=S.sc.world.node_tree.nodes['Background'].inputs[1]; e=S.sc.world.get('e0'); S.sc.world['e0']=e=b.default_value if e is None else e; b.default_value=e if kind=='cold' else 0.
def shoot(S,k,d,kind,out,name,ppm):
    R=region(S,k,d)
    if R is None: return
    r,u,n=DIRS[d]; ppm=ppm*DEN[d]; W=int(math.ceil((R[1]-R[0])*ppm)); H=int(math.ceil((R[3]-R[2])*ppm)); sc=S.sc; light(S,kind)
    for it in S.items:
        for o in it['obs']: o.visible_camera=it['layer']==k and not o.get('game') and not o.get('lit'); o.hide_render=bool(o.get('game'))
    c=bpy.data.cameras.new('o'); c.type='ORTHO'; c.sensor_fit='HORIZONTAL'; c.ortho_scale=W/ppm; c.clip_start=.01; c.clip_end=200; o=bpy.data.objects.new('o',c); sc.collection.objects.link(o); sc.camera=o
    p=r*(R[0]+W/ppm/2)+u*(R[3]-H/ppm/2)+n*40.; X=G(np.stack([r,u,n])); M=mathutils.Matrix.Identity(4)
    for i in range(3):
        for j in range(3): M[j][i]=X[i][j]
        M[i][3]=G(p[None])[0][i]
    o.matrix_world=M; sc.render.resolution_x=W; sc.render.resolution_y=H; sc.render.resolution_percentage=100; f=f'{out}/{name}.{k}.{d}.{kind}'; sc.render.filepath=f; t0=time.time(); bpy.ops.render.render(write_still=True); f=f+'.exr' if os.path.exists(f+'.exr') else f
    import OpenEXR
    with OpenEXR.File(f,separate_channels=True) as F: ch={(q.name() or '')+'|'+c:np.asarray(v.pixels,np.float32) for q in F.parts for c,v in q.channels.items()}
    g=lambda e: next(ch[c] for c in ch if c.endswith(e)); D={'c':np.stack([g('Combined.'+x) for x in 'RGBA'],-1).astype(np.float16),'r':np.array(R),'ppm':ppm}
    if kind=='cold': D['a']=np.stack([g('Diffuse Color.'+x) if any(c.endswith('Diffuse Color.'+x) for c in ch) else g('DiffCol.'+x) for x in 'RGB'],-1).astype(np.float16)
    np.savez_compressed(f'{out}/{name}.{k}.{d}.{kind}.npz',**D); os.remove(f); bpy.data.objects.remove(o); print('SHOT',name,k,d,kind,W,H,round(time.time()-t0),'s',flush=True)
def jobs(S,n): return [(k,d,q) for k in range(n) for d in DIRS for q in('cold','warm') if region(S,k,d) is not None]
def render(name,k,n,out):
    S=Set(); SETS_[name](S); L=jobs(S,plan(S)); setup(S,int(os.environ.get('SPP',48)),0); ppm=float(os.environ.get('PPM',160)); os.makedirs(out,exist_ok=True)
    A=lambda j: (lambda R: (R[1]-R[0])*(R[3]-R[2])*DEN[j[1]]**2)(region(S,j[0],j[1]))
    if os.environ.get('LAYERS'): L=[j for j in L if str(j[0]) in os.environ['LAYERS'].split(',')]
    L.sort(key=lambda j:-A(j)); load=[0.]*n; mine=[]
    for j in L:                                  # the longest first, each to the machine with the least to do
        i=load.index(min(load)); load[i]+=A(j)+3.
        if i==k: mine.append(j)
    if os.environ.get('ONLY'): mine=[j for j in L if j[1] in os.environ['ONLY']][k::n]
    print('JOBS',len(L),'mine',mine,flush=True)
    for j in mine: shoot(S,*j,out,name,ppm)
# ------------------------------------------------------------------ the model
def model(S,name,limit):
    dg=bpy.context.evaluated_depsgraph_get(); P=[]; tot=0
    for ii,it in enumerate(S.items):
        L=[]
        for o in it['obs']:
            if o.get('pic') or o.get('lit'): continue
            me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),depsgraph=dg); me.transform(o.matrix_world)
            if len(me.polygons)<=4 and me.polygons and me.polygons[0].normal.y>.3 and any(m and m.name.startswith(('p_','night_g')) for m in me.materials): me.flip_normals(); print('turned',o.data.materials[0].name)      # a picture looks at whoever looks at it
            q=bpy.data.objects.new('q',me); S.sc.collection.objects.link(q); L.append(q)
        if not L: continue
        bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in L]; bpy.context.view_layer.objects.active=L[0]
        if len(L)>1: bpy.ops.object.join()
        o=bpy.context.view_layer.objects.active; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004)
        bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(12),verts=bm.verts,edges=bm.edges); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); P.append((ii,o)); tot+=len(o.data.polygons)      # faces in one plane become one: nothing tears
    print('MODEL',len(P),'items',tot,'triangles',flush=True)
    def soup(o,ii):
        me=o.data; n=len(me.polygons); v=np.zeros(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3); v=np.stack([v[:,0],v[:,2],-v[:,1]],1); f=np.zeros(n*3,np.int32); me.loops.foreach_get('vertex_index',f); N=np.zeros(n*9,np.float32); me.corner_normals.foreach_get('vector',N); N=N.reshape(-1,3,3); N=np.stack([N[...,0],N[...,2],-N[...,1]],-1); return v[f.reshape(-1,3)],N,np.full(n,ii)
    def cat(): A=[soup(o,ii) for ii,o in P]; return [np.concatenate(q) for q in zip(*A)]
    def tree(T): return mathutils.bvhtree.BVHTree.FromPolygons(T.reshape(-1,3).tolist(),np.arange(len(T)*3).reshape(-1,3).tolist())
    # thin what is far too fine first
    for ii,o in P:
        n=len(o.data.polygons); nm_=S.items[ii]['name']; lim=400000 if S.items[ii]['shell'] else 90000 if nm_ in('statue','mourner','mother','giant','small','wheel','angel') else 36000 if nm_ in('ruin','ring','hole','teeth','teeth of the roof','broken edge','roots','rubble','stump') else 9000      # thinned feathers and arches tear into shards: they stay whole
        if n>lim: m=o.modifiers.new('d','DECIMATE'); m.ratio=lim/n; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces)
        for _ in range(9):                      # no face longer than a step: a big one could hide behind a chair with its middle, and would waste room on the sheet
            E=[e for e in bm.edges if e.calc_length()>.95]
            if not E: break
            bmesh.ops.subdivide_edges(bm,edges=E,cuts=1); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
        bm.to_mesh(o.data); bm.free()
    T,N,I=cat(); fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-9; T,N,I,fn,ar=T[ok],N[ok],I[ok],fn[ok],ar[ok]; fn/=ar[:,None]; C=T.mean(1); tr=tree(T); see=np.zeros(len(T),bool); V=mathutils.Vector
    pts=[C]+[T[:,i]*.86+C*.14 for i in range(3)]
    for p in pts:
        for c in np.asarray(CAMS[name],float):
            d=c-p; L=np.linalg.norm(d,axis=1); idx=np.where(((d*fn).sum(1)>0)&~see)[0]; D=d/L[:,None]; O=p+fn*.003+D*.003
            for i in idx:
                if tr.ray_cast(V(O[i]),V(D[i]),L[i])[0] is None: see[i]=True
    FULL['T'],FULL['I']=T,I                     # whoever asks what stands in the way must ask the whole model: the sides nobody sees are in the photographs too
    # a margin: whatever touches a seen face stays as well, two rounds. A hole in a rough wall is worse than a few triangles too many
    K=np.unique(np.round(T.reshape(-1,3)*500).astype(np.int64),axis=0,return_inverse=True)[1].reshape(-1,3); n1=int(see.sum())
    for _ in range(2): hot=np.zeros(K.max()+1,bool); hot[K[see].ravel()]=True; see|=hot[K].any(1)&((np.median(np.asarray(CAMS[name],float),0)-C)*fn).sum(1).__gt__(-6.)
    T,N,I,fn,ar=T[see],N[see],I[see],fn[see],ar[see]; print('SEEN',n1,'with margin',len(T),flush=True)
    if len(T)>limit:                            # the smallest triangles of the most crowded items go: by thinning those items again
        k=limit/len(T); print('over the limit, density',round(k,2))
    return T,N,I,fn
FULL={}; _TR={}
def tree_of(S,k):
    if k not in _TR: lay=np.array([it['layer'] for it in S.items])[FULL['I']]; m=np.where(lay==k)[0]; t=FULL['T'][m]; _TR[k]=(mathutils.bvhtree.BVHTree.FromPolygons(t.reshape(-1,3).tolist(),np.arange(len(t)*3).reshape(-1,3).tolist()),FULL['I'][m])
    return _TR[k]
def assign(S,T,I,fn):
    """the best side for every face, seen or not seen in its own layer"""
    A=np.zeros(len(T),np.int8); keys=list(DIRS); lay=np.array([it['layer'] for it in S.items])[I]; V=mathutils.Vector; C=T.mean(1)
    thin=np.array([not it['shell'] and it['z'][1]-it['z'][0]<=.07 for it in S.items])[I]
    for k in np.unique(lay):
        m=np.where(lay==k)[0]; tr,_=tree_of(S,k); sc=np.full((len(m),5),-9.)
        for j,d in enumerate(keys):
            n=DIRS[d][2]; q=fn[m]@n; bonus=.36 if d=='f' else 0.; sc[:,j]=q+bonus-np.where(q<.12,2.,0.); D=V(n)
            if j: sc[thin[m],j]=-5
            for i in np.where(q>=.12)[0]:
                p=C[m[i]]+fn[m[i]]*.004+n*.004
                if tr.ray_cast(V(p),D,60.)[0] is not None: sc[i,j]-=1.
        A[m]=sc.argmax(1)
    return A
def mixed(S,T,I,fn,A,FL,keys):
    """faces that something else of the same photograph covers, wholly or at a corner: they would wear its picture"""
    C=T.mean(1); P=[C]+[T[:,i]*.96+C*.04 for i in range(3)]+[(T[:,i]+T[:,(i+1)%3])*.48+C*.04 for i in range(3)]; O=FL==0; V=mathutils.Vector      # walls and what stands before them share the first photograph: there always
    for i in np.where(~O)[0]:
        tr,w=tree_of(S,FL[i]); n=DIRS[keys[A[i]]][2]
        for p in P:
            h=tr.ray_cast(V(p[i]+fn[i]*.004+n*.004),V(n),60.)
            if h[0] is not None and w[h[2]]!=I[i]: O[i]=True; break
    print('COVERED',int(O.sum()),'of',len(T),flush=True); return O
def own(S,T,I,FL,r,B,ppm,c):
    """in a piece of the photograph, what belongs to something else is painted over with the nearest that is its own"""
    import cv2; it,(rr,u,n)=r[8],DIRS[r[6]]; tr,w=tree_of(S,r[5]); V=mathutils.Vector; H,W=c.shape[:2]; st=max(1,int(ppm/40)); ys=np.arange(0,H+st,st); xs=np.arange(0,W+st,st); M=np.zeros((len(ys),len(xs)),np.uint8)
    Z=np.full(M.shape,1e3,np.float32)
    for a,y in enumerate(ys):
        for b,x in enumerate(xs):
            p=rr*((x+r[1])/ppm+B[0])+u*(B[3]-(y+r[3])/ppm)+n*80.; h=tr.ray_cast(V(p),V(-n),200.)
            if h[0] is not None: Z[a,b]=h[3]; M[a,b]=1 if w[h[2]]==it else 0
    def near(m): _,lb=cv2.distanceTransformWithLabels((1-m).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); y,x=np.where(m>0); q=np.zeros(lb.max()+1,np.int64); q[lb[y,x]]=np.arange(len(y)); q=q[lb]; return y[q],x[q]
    if M.all(): return c
    if not M.any(): return base(S,r,c)
    # the light shape of the game cuts corners that the photograph shows round: a wide margin beside whatever stands in front, a small one beside what is behind
    yy,xx=near(M); front=((M==0)&(Z<Z[yy,xx]-.05)).astype(np.uint8); E=None
    for k in (15,9,5,3):
        E=M*(1-cv2.dilate(front,np.ones((k,k),np.uint8)))*cv2.erode(M,np.ones((3,3),np.uint8),borderValue=1)
        if E.sum()>=max(4,.12*M.sum()): break
    if not E.any(): return base(S,r,c)
    M=cv2.resize(E,(len(xs)*st,len(ys)*st),interpolation=cv2.INTER_NEAREST)[:H,:W]
    if not M.any(): return base(S,r,c)
    yy,xx=near(M); f=np.ascontiguousarray(c[yy,xx]); BASE.setdefault(it,[]).append(np.median(c[M>0],0)); g=np.concatenate([cv2.GaussianBlur(np.ascontiguousarray(f[...,q:q+3]),(0,0),max(2.,ppm*.05)) for q in(0,3,6)],-1)
    return np.where(M[...,None]>0,c,g).astype(np.float32)
FB=[]; BASE={}
def base(S,r,c):
    """nothing of its own in this piece: the middle colour of the same thing elsewhere"""
    L=BASE.get(r[8]); return np.broadcast_to(np.median(L,0) if L else np.median(c.reshape(-1,9),0)*.5,c.shape).astype(np.float32).copy()
def pack(name,inp,out,size=4096,limit=150000):
    import cv2; S=Set(); SETS_[name](S); plan(S); T,N,I,fn=model(S,name,limit); A=assign(S,T,I,fn); keys=list(DIRS); lay=np.array([it['layer'] for it in S.items]); C=T.mean(1); os.makedirs(out,exist_ok=True)
    IM={}
    def load(k,d):
        if (k,d) not in IM and not os.path.exists(f'{inp}/{name}.{k}.{d}.warm.npz'): R=region(S,k,d); ppm=20.; IM[k,d]=(np.full((int((R[3]-R[2])*ppm)+2,int((R[1]-R[0])*ppm)+2,9),.03,np.float32),R,ppm); print('MISSING',k,d,flush=True)
        if (k,d) not in IM:
            c=np.load(f'{inp}/{name}.{k}.{d}.cold.npz'); w=np.load(f'{inp}/{name}.{k}.{d}.warm.npz'); a=c['c'][...,3].astype(np.float32); X=np.concatenate([c['c'][...,:3],w['c'][...,:3],c['a']],-1).astype(np.float32); X/=np.maximum(np.concatenate([np.repeat(a[...,None],9,-1)],-1),1e-3) if False else 1.
            hole=a<.98
            if hole.any() and not hole.all(): _,lb=cv2.distanceTransformWithLabels(hole.astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.where(~hole); M=np.zeros(lb.max()+1,np.int64); M[lb[ys,xs]]=np.arange(len(ys)); q=M[lb]; X=X[ys[q],xs[q]]
            IM[k,d]=(X,c['r'],float(c['ppm']))
        return IM[k,d]
    # rectangles: the faces of one item seen from one side, big ones cut in pieces
    cell=1.6; cu=np.zeros((len(T),2)); FL=lay[I]
    for a,d in enumerate(keys): m=A==a; cu[m]=np.stack([C[m]@DIRS[d][0],C[m]@DIRS[d][1]],1)
    MX=mixed(S,T,I,fn,A,FL,keys); lowf=(C[:,1]<getattr(S,'low',-.45)).astype(int); key=np.stack([FL,A,np.floor(cu[:,0]/cell).astype(int),np.floor(cu[:,1]/cell).astype(int),lowf,np.where(MX,I+1,0)],1); U,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); R=[]
    for j,(ii,a,*_) in enumerate(U):
        m=inv==j; d=keys[a]; r,u,_n=DIRS[d]; t=T[m]; X,B,ppm=load(ii,d); x=(t@r-B[0])*ppm; y=(B[3]-t@u)*ppm; low=.42 if U[j][4] else 1.; R.append([j,max(0,int(x.min())-3),min(X.shape[1],int(x.max())+4),max(0,int(y.min())-3),min(X.shape[0],int(y.max())+4),ii,d,low,int(U[j][5])-1])
    if os.environ.get('AREA'):
        q={}
        for r in R: n=f'{r[5]}.{r[6]}'; w,c=q.get(n,(0,0)); q[n]=(w+(r[2]-r[1])*(r[4]-r[3])*r[7]**2/1e3,c+1)
        print(sum(v[0] for v in q.values()),sorted(((round(v[0]),v[1],k) for k,v in q.items()),reverse=True)[:22])
    def fit(k):
        q=sorted(((int(math.ceil((r[4]-r[3])*k*r[7]))+2,int(math.ceil((r[2]-r[1])*k*r[7]))+2,r) for r in R),key=lambda t:(-t[0],-t[1])); x=y=h=0; L=[]
        for hh,ww,r in q:
            if ww>size: return None
            if x+ww>size: y+=h; x=h=0
            if y+hh>size: return None
            h=max(h,hh); L.append((r,x,y,ww,hh)); x+=ww
        return L
    a,b=.1,1.6
    for _ in range(18):
        k=(a+b)/2
        if fit(k): a=k
        else: b=k
    L=fit(a); print('OWN',sum(r[8]>=0 for r in R),'pieces painted from their own'); print('SHEET',len(R),'pieces, scale',round(a,3),'of',load(0,'f')[2],'px per metre',flush=True); sh=np.zeros((size,size,9),np.float32); UV=np.zeros((len(T),3,2),np.float32)
    for r,x,y,w,h in L:
        X,B,ppm=load(r[5],r[6]); c=X[r[3]:r[4],r[1]:r[2]]; c=own(S,T,I,FL,r,B,ppm,c) if r[8]>=0 else c; w_,h_=w-2,h-2; z=np.concatenate([cv2.resize(np.ascontiguousarray(c[...,i:i+3]),(w_,h_),interpolation=cv2.INTER_AREA if a*r[7]<1 else cv2.INTER_CUBIC).reshape(h_,w_,3) for i in(0,3,6)],-1); sh[y:y+h,x:x+w]=np.pad(z,((1,1),(1,1),(0,0)),'edge'); m=inv==r[0]; q=T[m]; rr,u,_n=DIRS[r[6]]; UV[m]=np.stack([(((q@rr-B[0])*ppm-r[1])*w_/(r[2]-r[1])+x+1)/size,(((B[3]-q@u)*ppm-r[3])*h_/(r[4]-r[3])+y+1)/size],-1)
    srgb=lambda x: np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-8)**(1/2.4)-.055)
    R_=np.random.RandomState(1)
    for i,(kk,g) in enumerate((('c',5.),('w',1.1),('a',0.))):
        q=np.maximum(sh[...,i*3:i*3+3],0); q=1-np.exp(-q*g) if g else q
        if kk=='a': q=cv2.resize(q,(size//2,size//2),interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{out}/{name}_{kk}.webp',np.clip(srgb(q)*255+R_.uniform(-.5,.5,q.shape),0,255).round().astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,93])
    # corners that are the same corner become one
    nm=[it.get('part') or it['game'] for it in S.items]; names=['back']+sorted(set(nm)-{'back'}); pt=np.array([names.index(q) for q in nm])[I]; o=np.argsort(pt,kind='stable'); T,N,UV,pt=T[o],N[o],UV[o],pt[o]; blob=b''; H=[]
    for j,q in enumerate(names):
        m=pt==j; t,n_,uv=T[m],N[m],UV[m]
        if not len(t): continue
        K=np.concatenate([np.round(t.reshape(-1,3)*2000),np.round(n_.reshape(-1,3)*40),np.round(uv.reshape(-1,2)*size*4)],1).astype(np.int32); _,ix,iv=np.unique(K,axis=0,return_index=True,return_inverse=True); iv=iv.ravel(); H.append(dict(name=q,v=len(ix),i=len(iv)))
        blob+=t.reshape(-1,3)[ix].astype('<f4').tobytes()+n_.reshape(-1,3)[ix].astype('<f4').tobytes()+uv.reshape(-1,2)[ix].astype('<f4').tobytes()+iv.reshape(-1,3)[:,::-1].astype('<i4').tobytes()
    h=json.dumps(H).encode(); open(f'{out}/{name}.bin','wb').write(np.array([len(h)],'<i4').tobytes()+h+blob); print('MESH',H,len(blob)//1024,'KB',flush=True)
if __name__=='__main__':
    if sys.argv[1]=='render': render(sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5])
    elif sys.argv[1]=='jobs': S=Set(); SETS_[sys.argv[2]](S); n=plan(S); print(n,'layers',len(jobs(S,n)),'jobs',len(S.items),'items'); print([(k,[it['name'] for it in S.items if it['layer']==k][:7]) for k in range(n)])
    else: pack(*sys.argv[2:5],size=int(os.environ.get('SIZE',4096)))
