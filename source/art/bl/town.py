"""Houses with weight: stone below, timber above, roofs that sag under old snow. Also crosses, stones, lanterns, fences."""
from set3 import *
from set3 import _mt
MATS=dict(stone=lambda:pbr('medieval_blocks_02',.45,(.50,.55,.68),.35,.85,1.2,.30,2.5,dist=.06),plaster=lambda:pbr('worn_mossy_plasterwall',.40,(.46,.49,.60),.4,.9,.8,.16,2.),wood=lambda:pbr('medieval_wood',.6,(.30,.27,.29),.5,.8,.9,.38,4.),planks=lambda:pbr('weathered_planks',.7,(.34,.33,.38),.4,.8,.8,.2,4.),slate=lambda:pbr('roof_slates_02',.5,(.34,.40,.54),.4,.6,1.,.10,2.,spec=.5),snow=snowmat,dark=lambda:plain('dark',(.006,.007,.012),.25,spec=.6),iron=lambda:plain('iron',(.03,.032,.04),.5,metal=.7),rock=lambda:pbr('rock_boulder_cracked',.8,(.40,.45,.56),.35,.85,1.2,.42,4.,dist=.05),dirt=lambda:pbr('forrest_ground_01',.7,(.34,.30,.32),.5,.95,1.4,.30,5.,dist=.08))
def mat(k): return MATS[k]() if isinstance(k,str) else k
class Kit:
    """pieces by material; warped together at the end, so nothing is square"""
    def __init__(s): s.m={}
    def __getitem__(s,k): return s.m.setdefault(k,MB())
    def out(s,warp=None,link=False,sharp=('stone','wood','planks','dark')):
        L=[]
        for k,b in s.m.items():
            if warp: b.v=[warp(v) for v in b.v]
            L.append(b.obj(mat(k),smooth=k in('snow','slate','iron'),name=str(k)[:12],link=link))
        return L
def window(K,x,y,z,w,h,lit=None,R=None,o=None,shut=0,seed=0):
    """frame, cross, sill with snow, shutters. (x,y,z) middle; faces -y. R,o: turns with its wall"""
    Q=np.eye(3) if R is None else R; o=V(0,0,0) if o is None else o; b=lambda k,c,d,jit=.004: K[k].box(o+Q@V(*c),d,Q,jit,seed+int(abs(c[0]*97+c[2]*31)))
    b(lit or 'dark',(x,y,z),(w,.02,h)); f=.07
    for sx in(-1,1): b('wood',(x+sx*(w/2+f/2),y-.02,z),(f,.12,h+2*f))
    b('wood',(x,y-.02,z+h/2+f/2),(w+3*f,.13,f*1.2)); b('wood',(x,y-.05,z-h/2-f/2),(w+4*f,.20,f)); b('snow',(x,y-.07,z-h/2+.015),(w+3.4*f,.16,.05),.012); b('wood',(x,y-.03,z),(.035,.05,h)); b('wood',(x,y-.03,z+h*.12),(w,.05,.032))
    if shut:
        for sx in(-1,1): b('planks',(x+sx*(w/2+f+w*.24),y-.05,z),(w*.46,.035,h+.06))
def roof(K,w,d,z,rh,over=.42,sag=.16,rows=13,seed=0,snow=.16,xc=0.,yc=0.,hip=0.):
    """two slopes laid in courses, ridge that hangs through, snow that creeps to the edge"""
    n=16; R=np.random.RandomState(seed); W=w/2+over; S=math.hypot(w/2,rh); f=lambda i,t,sd: None
    def P(sd,u,t,l=0.):   # u along the ridge 0..1, t from the eave 0..1, l lift off the slope
        y=yc-d/2-over+(d+2*over)*u; x=W*(1-t); zz=z-over*rh/(w/2)+(rh+over*rh/(w/2))*t; zz=zz-np.sin(t*np.pi)*sag-np.sin(u*np.pi)*sag*1.1*t+.14*(1-t)**3; return np.stack([xc+sd*(x+l*rh/S),y,zz+l*(w/2)/S],-1)
    for sd in(-1,1):
        u=np.linspace(0,1,n+1)
        for j in range(rows):
            a,b=j/rows,(j+1.25)/rows; b=min(b,1.); ed=R.uniform(-.012,.012,n+1); G=np.stack([P(sd,u,np.full(n+1,a)+ed,.075),P(sd,u,np.full(n+1,b),.02),P(sd,u,np.full(n+1,a)+ed,.030)]); i=np.arange(n); f=np.concatenate([np.stack([i,i+1,i+n+2,i+n+1],1),np.stack([i+2*(n+1),i+2*(n+1)+1,i+1,i],1)]); K['slate'].add(G.reshape(-1,3),f if sd>0 else f[:,::-1])
        G=np.stack([P(sd,u,np.zeros(n+1)),P(sd,u,np.ones(n+1))]); i=np.arange(n); K['wood'].add(G.reshape(-1,3),np.stack([i,i+1,i+n+2,i+n+1],1))
        nu,nt=46,26; U,TT=np.meshgrid(np.linspace(0,1,nu),np.linspace(-.035,1.,nt)); q=fbm(U*d*1.1+seed*3.1,TT*S*1.1+sd*7,.9,seed,4); e=np.minimum(np.minimum(U,1-U)*d*1.4,(TT+.035)*S*1.5); th=snow*(.75+1.0*q)*np.clip(e/.35,0,1)**.5+.05-.10*np.clip(1-e/.12,0,1)-.35*np.clip(-q-.18,0,1); th=np.maximum(th,.0); G=P(sd,U,TT,th); j,i=np.meshgrid(np.arange(nt-1),np.arange(nu-1),indexing='ij'); a=(j*nu+i).ravel(); f=np.stack([a,a+1,a+nu+1,a+nu],-1); K['snow'].add(G.reshape(-1,3),f if sd>0 else f[:,::-1])
        for k in range(int(d*5)):   # icicles under the eave
            uu=R.uniform(.02,.98); p=P(sd,np.array(uu),np.array(0.),.02); l=R.uniform(.04,.34)*R.uniform(.3,1); K['ice'if False else 'snow'].tube([p,p+V(0,0,-l*.6),p+V(.01,0,-l)],[.018,.011,.001],5)
        for y in(yc-d/2-over,yc+d/2+over): p=P(sd,np.array((y-yc+d/2+over)/(d+2*over)),np.array(0.)); q=P(sd,np.array((y-yc+d/2+over)/(d+2*over)),np.array(1.)); K['wood'].tube([p,(p+q)/2-V(0,0,sag*.9),q],[.085,.085,.085],4)
    u=np.linspace(0,1,14); r=P(1,u,np.ones(14),.05); r[:,0]=xc; K['snow'].tube(r+V(0,0,.03)+np.stack([0*u,0*u,.04*np.sin(u*17+seed)],1),.12,8,.3,seed)
def house(w=4.4,d=5.,h1=2.3,h2=2.3,rh=4.,seed=1,lit=(),chim=1,door=-1.,bend=(.05,.02),litmat=None,floors=1,shut=1,side=True):
    """gable towards -y. lit: names of the windows with light ('a0','a1','g','b0','s0')"""
    K=Kit(); R=np.random.RandomState(seed); y0=-d/2; W2=w+.5; z1=.5+h1; zt=z1+h2; yb=y0-.26; L=lambda n: (litmat or 'glow') if n in lit else None
    K['stone'].box((0,0,.1),(w+.2,d+.2,1.0),None,.05,seed); K['stone'].box((0,0,.5+h1/2),(w,d,h1),None,.03,seed); K['plaster'].box((0,0,z1+h2/2),(W2,d+.44,h2)); a=[(-W2/2,y0-.22,zt),(W2/2,y0-.22,zt),(0,y0-.22,zt+rh)]; b=[(-W2/2,d/2+.22,zt),(W2/2,d/2+.22,zt),(0,d/2+.22,zt+rh)]; K['plaster'].add(a+b,[(0,1,2,2),(4,3,5,5)])
    for i in range(6): K['stone'].box((-w/2-.03,y0-.02,.7+i*.38),(.42+.12*(i%2),.36,.34),None,.03,seed+i); K['stone'].box((w/2+.03,y0-.02,.7+i*.38),(.42+.12*((i+1)%2),.36,.34),None,.03,seed+i+9)
    def beam(p,q,t=.15,dep=.12,k='wood'): p,q=V(*p),V(*q); l=np.linalg.norm(q-p); x=(q-p)/l; y=V(0,1,0); z=np.cross(x,y); K[k].box((p+q)/2,(l,dep,t),np.stack([x,y,z],1),.010,int(l*77+seed))
    for z in(z1+.06,zt): beam((-W2/2-.05,yb,z),(W2/2+.05,yb,z),.19,.15)
    n=5
    for i in range(n): x=-W2/2+.08+(W2-.16)*i/(n-1); beam((x+R.uniform(-.03,.03),yb,z1),(x+R.uniform(-.03,.03),yb,zt),.14)
    for sx in(-1,1): beam((sx*W2*.48,yb,z1+.1),(sx*W2*.27,yb,zt-.1),.13,.10)
    for i in range(8): K['wood'].box((-W2/2+W2*(i+.5)/8,y0-.10,z1-.07),(.13,.42,.14),None,.01,seed+i)
    for sx in(-1,1): beam((sx*W2/2,yb,zt),(0,yb,zt+rh),.16,.12); beam((sx*W2*.27,yb,zt),(sx*W2*.13,yb,zt+rh*.72),.11,.09)
    beam((-W2*.28,yb,zt+rh*.44),(W2*.28,yb,zt+rh*.44),.14,.10); beam((0,yb,zt+rh*.44),(0,yb,zt+rh*.95),.14,.10)
    # door, steps, windows
    K['planks'].box((door,y0-.02,1.42),(.95,.10,1.85),None,.01,seed); [K['wood'].box((door+sx*.55,y0-.06,1.45),(.15,.2,2.0),None,.01,seed+5) for sx in(-1,1)]; K['wood'].box((door,y0-.10,2.48),(1.5,.34,.16),None,.012,seed); K['snow'].box((door,y0-.13,2.60),(1.42,.38,.10),None,.03,seed); K['stone'].box((door,y0-.45,.34),(1.5,.8,.28),None,.04,seed); K['snow'].box((door,y0-.47,.50),(1.35,.7,.06),None,.03,seed); K['iron'].tube([(door+.32,y0-.09,1.4),(door+.32,y0-.13,1.4)],.03,8)
    wx=-door*1.05; window(K,wx,y0-.02,1.72,.80,.95,L('b0'),shut=shut,seed=seed)
    for i,sx in enumerate((-1,1)): window(K,sx*W2*.245,yb+.02,z1+h2*.52,.60,.95,L('a%d'%i),shut=0,seed=seed+i)
    window(K,0,yb+.02,zt+rh*.21,.62,.82,L('g'),seed=seed+7)
    if side:
        for sd in(-1,1):
            Q=Rz(90*sd); 
            for j,yy in enumerate((-d*.22,d*.22)): window(K,-sd*yy if False else yy*sd,-W2/2-.02,z1+h2*.52,.62,.95,L('s%d'%(j+(0 if sd<0 else 2))),Q,seed=seed+20+j)
            for z in(z1+.06,zt): K['wood'].box((sd*(W2/2+.03),0,z),(.13,d+.5,.18))
            for i in range(5): K['wood'].box((sd*(W2/2+.03),-d/2-.1+(d+.2)*i/4,z1+h2/2),(.10,.14,h2))
    roof(K,W2,d+.44,zt,rh,.45,.20,14,seed)
    if chim: cx=chim*W2*.27; K['stone'].box((cx,.5,zt+rh*.70),(.72,.72,rh*.95),Ry(chim*2),.04,seed); K['stone'].box((cx+.02,.5,zt+rh*1.18),(.92,.92,.16),None,.03,seed); K['snow'].box((cx+.02,.5,zt+rh*1.18+.12),(.86,.86,.12),None,.04,seed); K['dark'].box((cx+.02,.5,zt+rh*1.18+.17),(.4,.4,.05))
    H=zt+rh; lx,tw=bend
    def warp(v): z=np.maximum(v[:,2],0)/H; a=tw*z*1.2; c,s_=np.cos(a),np.sin(a); x=v[:,0]*c-v[:,1]*s_+lx*H*z**1.6+.05*np.sin(v[:,2]*1.3+seed); y=v[:,0]*s_+v[:,1]*c+.04*np.sin(v[:,2]*1.1+seed*2)+lx*.35*H*z**2; return np.stack([x,y,v[:,2]+.035*np.sin(v[:,0]*1.1+seed)+.03*np.sin(v[:,1]*1.3)],1)
    R_=dict(chim=warp(np.array([[chim*W2*.27,.5,zt+rh*1.30]]))[0],g=warp(np.array([[0,yb,zt+rh*.21]]))[0],a0=warp(np.array([[-W2*.245,yb,z1+h2*.52]]))[0],a1=warp(np.array([[W2*.245,yb,z1+h2*.52]]))[0],b0=warp(np.array([[wx,y0,1.72]]))[0]); return K.out(warp),R_
MATS['glow']=lambda: glowpane('glow',(1.,.50,.17),2.6)
def glowpane(name,c,e):
    """an old pane with a warm room behind it: brighter below, curtains at the sides, bubbles in the glass"""
    k=('pane',name)
    if k in _mt: return _mt[k]
    t=newmat(name); g=t.n('ShaderNodeNewGeometry'); n=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':3.2,'Detail':3.}); n2=t.n('ShaderNodeTexNoise',{'Vector':g.outputs['Position'],'Scale':14.,'Detail':2.}); v=t.math('MULTIPLY',t.n('ShaderNodeMapRange',{'Value':n.outputs[0],'From Min':.32,'From Max':.68,'To Min':.35,'To Max':1.35}).outputs[0],t.n('ShaderNodeMapRange',{'Value':n2.outputs[0],'From Min':.3,'From Max':.7,'To Min':.8,'To Max':1.15}).outputs[0]); em=t.n('ShaderNodeEmission',{'Color':(*c,1),'Strength':t.math('MULTIPLY',v,e)}); em.name='E'; gl=t.n('ShaderNodeBsdfGlossy',{'Color':(.1,.12,.16,1),'Roughness':.12}); a=t.n('ShaderNodeAddShader',{0:em.outputs[0],1:gl.outputs[0]}); t.n('ShaderNodeOutputMaterial',{'Surface':a.outputs[0]}); _mt[k]=t.m; return t.m
# ------------------------------------------------------------------ the dead
def wcross(h=1.55,w=.95,seed=0,t=.13,link=True):
    """two beams and a rope"""
    K=Kit(); K['wood'].box((0,0,h/2-.15),(t,t*.8,h+.3),Ry(1.5),.012,seed); K['wood'].box((.01,-.02,h*.70),(w,t*.75,t*.95),Ry(-3.),.012,seed+1)
    P=[]; 
    for k in range(46): a=k/46*2*math.pi*5; P.append(V(math.cos(a)*(t*.80),-.02+math.sin(a)*(t*.72),h*.70+.055*math.sin(a*.5+.6)+.02*(k/46-.5)))
    K[ropemat()].tube(P,.011,6); K['snow'].box((.01,-.02,h*.70+t*.49),(w*.98,t*.7,.035),Ry(-3.),.012,seed); K['snow'].box((.02,0,h+.015),(t*.95,t*.75,.05),None,.014,seed); return K.out(link=link)
def ropemat(): return plain('rope',(.16,.13,.10),.95)
def stone(kind=0,seed=0,h=1.,link=False):
    R=np.random.RandomState(seed); K=Kit(); b=K['rock']
    if kind==0:   # round head
        n=26; a=np.linspace(0,np.pi,n); w=.34; P=[(w,0)]+[(w*math.cos(q),h*.62+w*1.0*math.sin(q)) for q in a]+[(-w,0)]; P=np.array(P); m=len(P); r=np.concatenate([[1],np.full(m-2,1),[1]]); F=np.array([[x,-.085,z] for x,z in P]+[[x,.085,z] for x,z in P]+[[x*.93,-.10,z*.985] for x,z in P]+[[x*.93,.10,z*.985] for x,z in P]); f=[]; i=np.arange(m-1); f+=[np.stack([i,i+m,i+m+1,i+1],1)]; f+=[np.stack([i,i+1,i+2*m+1,i+2*m],1),np.stack([i+m+1,i+m,i+3*m,i+3*m+1],1)]; f+=[np.stack([2*m+i,2*m+i+1,3*m-1-i-1+0*i,3*m-1-i],1)[:m//2],np.stack([3*m+i+1,3*m+i,4*m-1-i,4*m-1-i-1],1)[:m//2]]; b.add(F+R.normal(0,.004,F.shape),np.concatenate(f)); K['snow'].tube([V(w*.86*math.cos(q),0,h*.62+w*1.02*math.sin(q)) for q in np.linspace(.45,np.pi-.45,12)],[.02,.07,.085,.07,.02],7,.3,seed)
    elif kind==1:  # stone cross
        b.box((0,0,h*.5),(.17,.15,h*1.25),Ry(-3),.02,seed); b.box((-.02,0,h*.78),(.66,.14,.16),Ry(-3),.02,seed+1); b.box((0,0,.06),(.6,.45,.3),None,.03,seed); P=[V(math.cos(q)*.22-.02,0,h*.78+math.sin(q)*.22) for q in np.linspace(0,2*math.pi,25)]; b.tube(P,.042,7,.2); K['snow'].box((-.02,0,h*.78+.095),(.62,.13,.05),Ry(-3),.02,seed); K['snow'].box((0,0,.23),(.56,.42,.06),None,.03,seed)
    else: b.box((0,0,h*.36),(.72,.17,h*.95),Ry(R.uniform(-4,4)),.035,seed); K['snow'].box((0,0,h*.36+h*.475+.02),(.70,.16,.07),None,.03,seed)
    return K.out(link=link)
def lantern(p=(0,0,0),k=1.,e=22,name=None,S=None,col=(1.,.50,.18),light=6.,rz=0.,link=True):
    """an iron lantern with a flame inside; returns the pieces, handle top at p"""
    K=Kit(); q=V(*p); b=K['iron']; g=lambda x,y,z: q+Rz(rz)@V(x,y,z)*k
    b.tube([g(0,0,-.40),g(0,0,-.385)],[.075*k,.080*k],10); b.tube([g(0,0,-.145),g(0,0,-.11),g(0,0,-.055)],[.088*k,.060*k,.020*k],10)
    for a in range(4): x,y=math.cos(a*math.pi/2+.78)*.062,math.sin(a*math.pi/2+.78)*.062; b.tube([g(x,y,-.39),g(x,y,-.14)],.0055*k,5)
    b.tube([g(math.cos(a)*.045,0,-.05+math.sin(a)*.05) for a in np.linspace(0,np.pi,9)],.004*k,5); L=K.out(link=False); fl=MB(); u=np.linspace(0,1,9); fl.tube([g(.004*math.sin(v*6),0,-.345+.10*v) for v in u],.019*k*np.sin(np.pi*(u*.86+.10))**.8+.001,10); L.append(fl.obj(plain('flame'+str(col)+str(e),(1,.8,.5),.5,col,e),link=False,name='flame')); return [put(m) for m in L] if link else L
def picket(h,x0,x1,y,n,seed=0,hh=1.1):
    """an old iron fence that sank"""
    R=np.random.RandomState(seed); b=MB(); X=np.linspace(x0,x1,n); yy=y(X) if callable(y) else np.full(n,y); Z=h(X,yy)
    for x,q,z in zip(X,yy,Z): 
        if R.uniform()<.08: continue
        l=R.normal(0,.05); b.tube([V(x,q,z-.2),V(x+l*.5,q,z+hh*.6),V(x+l,q+l*.3,z+hh*R.uniform(.93,1.05)),V(x+l,q+l*.3,z+hh*1.13)],[.012,.012,.016,.001],5)
    for f in(.22,.86): b.tube([V(x,q,z+hh*f) for x,q,z in zip(X,yy,Z)],.012,5)
    return b.obj(MATS['iron'](),name='fence')

# ------------------------------------------------------------------ stone angels, and how a stone sits in old snow
_ang={}
def angel(kind='weep',txt='AUBERT',snow=.8):
    """data blocks of an angel of angel.py (repeat them freely), and where her neck is. Foot at z=0, looks to -y"""
    import angel as A
    k=(kind,txt,snow)
    if k in _ang and _ang[k][0] in list(bpy.data.meshes): return _ang[k][0:2],_ang[k][2]
    P,mo=A.parts(kind,scarf=True); L=[]; 
    v,f,u=core.join([p['g'] for p in P if not p.get('red')]); me=mesh(v,f,A.stone('st_'+kind,snow),u,True,'angel',link=False); me.normals_split_custom_set_from_vertices(vnormals(np.asarray(v,float),f).astype(np.float32)); L.append(me); red=[p['g'] for p in P if p.get('red')]
    z={'weep':.47,'pray':.38}[kind]; y={'weep':-.404,'pray':.05-.31-.028}[kind]; c=bpy.data.curves.new('t','FONT'); c.body=txt; c.size=.105 if kind=='weep' else .080; c.extrude=.004; c.align_x='CENTER'; c.align_y='CENTER'; c.materials.append(plain('letters',(.012,.013,.016),.9)); _ang[k]=(me,(c,V(0,y,z)),red); return _ang[k][0:2],red
def setangel(h,x,y,rz=0.,s=1.,kind='weep',txt='AUBERT',sink=.12,tilt=0.):
    """stands in the snow, a hand's breadth deep. Returns (matrix, scarf shapes)"""
    (me,(c,at)),red=angel(kind,txt); z=float(h(np.array(float(x)),np.array(float(y))))-sink; M=M4((x,y,z),rz,s,0,tilt); o=bpy.data.objects.new('angel',me); o.matrix_world=M; bpy.context.scene.collection.objects.link(o); bpy.data.collections['cast'].objects.link(o)      # she gets the rim light of the living
    if txt: o=bpy.data.objects.new('t',c); o.matrix_world=M@mathutils.Matrix.Translation(at)@mathutils.Euler((math.pi/2,0,0)).to_matrix().to_4x4(); bpy.context.scene.collection.objects.link(o)
    return np.array(M),red
def drift(h,spots):
    """snow that the wind has pushed against stones. spots: (x, y, half width, height)"""
    def f(x,y):
        z=h(x,y)
        for a,b,w,k in spots: d=np.maximum(np.maximum(np.abs(x-a),np.abs(y-b))-w*.86,0); z=z+k*np.exp(-(d/(.26+.55*w))**2)*(.75+.5*fbm(x*1.7+a,y*1.7+b,1.2,5,3))*(1+.45*np.clip((x-a)/(w+.3),-1,1))
        return z
    return f
def column(seed=0,h=1.1):
    """a broken pillar: life cut short"""
    R=np.random.RandomState(seed); K=Kit(); K['rock'].box((0,0,.08),(.62,.62,.34),None,.02,seed); K['rock'].tube([(0,0,.24),(0,0,.34),(0,0,h)],[.25,.20,.18],16,.03,seed); a=np.linspace(0,2*np.pi,16,endpoint=False); r=np.concatenate([[[0,0,h+.10]],np.stack([np.cos(a)*.175,np.sin(a)*.175,h+.10*np.sin(a+seed)+R.uniform(-.03,.06,16)],1)]); i=np.arange(16); K['rock'].add(r,np.stack([np.zeros(16,int),i+1,(i+1)%16+1,(i+1)%16+1],1)); K['snow'].tube([(-.09,0,h+.06),(.02,.02,h+.13),(.10,0,h+.09)],[.03,.08,.03],8,.3,seed); return K.out(link=False)
def oldstone(k,seed,link=False): return column(seed,1.0+.25*(seed%3)) if k%4==3 else stone(0 if k%2==0 else 2,seed)
