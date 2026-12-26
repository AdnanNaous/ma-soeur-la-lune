"""The outdoors with a body: houses, walls and piers seen the way an eye in the street sees them.
One-point perspective: what faces us keeps its true size (100 pixels in the game are one metre on the front plane), everything behind it runs
away towards the eye. Three pictures per thing: colour, normal, and in the blue channel of the normal how far behind the front plane each pixel
lies (env.gdshader uses it to slide the depth when she walks past, project/shaders/env.gdshader `deep`), and a light picture for lit windows.
usage: OUT=dir PPM=192 SPP=20 python3 source/art/vol.py NAME...       pack them with: python3 source/art/vol.py pack NAME..."""
import sys,os,json,math,random
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); PRJ=os.path.join(HERE,'..','..','project',''); OUT=os.environ.get('OUT','/tmp/vol/')+'/'
DEEP=8.0        # metres of depth in the blue channel, the front plane at .125
TEX='bark_willow_02 jolcham_oak_bark_01 medieval_blocks_02 castle_wall_slates worn_mossy_plasterwall medieval_wood weathered_planks poly_wool_herringbone knitted_fleece roof_slates_02 roof_slates_03 mossy_rock forrest_ground_01 cobblestone_floor_08 mossy_brick snow_field_aerial rock_boulder_cracked stone_wall_04 quatrefoil_jacquard_fabric dark_wood dark_paneled_wood rough_linen'.split()
MOD='fir_sapling_medium grass_medium_01 grass_medium_02 rock_moss_set_01 rock_moss_set_02 fern_02 dry_branches_medium_01 wooden_barrels_01 wooden_bucket_01 modular_wooden_pier wooden_lantern_01 gothic_statue tree_stump_01 dead_tree_trunk_02 street_lamp_01 large_iron_gate namaqualand_cliff_01 brass_candleholders searsia_lucida shrub_02'.split()
if __name__=='__main__' and sys.argv[1]=='fetch':
    # everything is CC0 from Poly Haven
    import concurrent.futures as cf,urllib.request; W=os.environ['WORK'].rstrip('/'); os.makedirs(W+'/tex',exist_ok=True); os.makedirs(W+'/ph',exist_ok=True); sys.path.insert(0,HERE); os.chdir(W); from ph import get,dl
    def tx_(a):
        try:
            f=json.loads(get('https://api.polyhaven.com/files/'+a))
            for suf,ks in(('d',('Diffuse','diffuse','col_01','coll1','Color')),('n',('nor_gl',)),('r',('Rough','rough','arm'))):
                k=[x for x in ks if x in f]
                if k: g=f[k[0]]; g=g.get('2k') or g['1k']; open(f'tex/{a}_{suf}.jpg','wb').write(get((g.get('jpg') or g.get('png'))['url']))
            return a,'ok'
        except Exception as e: return a,'ERR',repr(e)[:120]
    with cf.ThreadPoolExecutor(6) as ex:
        for r in list(ex.map(tx_,TEX))+list(ex.map(dl,MOD)): print(*r,flush=True)
    import cv2
    for a in('medieval_wood','weathered_planks','dark_wood'):      # the grain the other way round
        for q in 'dnr': cv2.imwrite(f'tex/{a}_rot_{q}.jpg',cv2.rotate(cv2.imread(f'tex/{a}_{q}.jpg'),cv2.ROTATE_90_CLOCKWISE))
    sys.exit()
if __name__=='__main__' and sys.argv[1]=='pack':
    import cv2
    MT=json.load(open(PRJ+'data/env.json'))
    for n in sys.argv[2:]:
        m=json.load(open(OUT+n+'.json'))
        if n.startswith('fir_'): m['ppm']=round(m['h']/12.5,1)      # a grown fir of the game is twelve metres, whatever the model was
        c=cv2.imread(OUT+n+'_c.png',-1); nn=cv2.imread(OUT+n+'_n.png',-1)
        if m['h']>2300:      # nothing needs more lines than that on a phone
            q=2208/m['h']; c,nn=[cv2.resize(i,None,fx=q,fy=q,interpolation=cv2.INTER_AREA) for i in(c,nn)]; m.update({k:round(m[k]*q,1) for k in('ox','oy','ppm')},w=c.shape[1],h=c.shape[0])
        al=(c[...,3]>8).astype(np.uint8); k=np.ones((3,3),np.uint8)
        def bleed(im,N=6):
            im=im.copy(); q=al.copy()
            for _ in range(N): b=cv2.blur((im[...,:3]*q[...,None]).astype(np.float32),(3,3)); w=cv2.blur(q.astype(np.float32),(3,3))[...,None]; d=cv2.dilate(q,k); f=(d==1)&(q==0); im[f,:3]=(b/np.maximum(w,1e-4))[f].clip(0,255).astype(np.uint8); q=d
            return im
        if n in('p_stone','p_stone_s','log','p_branch'):      # nothing may hang in the air under a slab
            _,L_,S_,_c=cv2.connectedComponentsWithStats((c[...,3]>24).astype(np.uint8)); c[...,3][L_!=1+S_[1:,4].argmax()]=0; al=(c[...,3]>8).astype(np.uint8)
        c=bleed(c); f=c[...,:3].astype(np.float32); g=cv2.GaussianBlur(f,(0,0),1.4,borderType=cv2.BORDER_REFLECT); c[...,:3]=np.clip(f+(f-g)*.40,0,255).astype(np.uint8)
        nn[...,:3]=cv2.bilateralFilter(nn[...,:3],5,26,2.0); nb=bleed(nn,10)[...,:3]; far=int(m.get('dmin',.125)*255); _,lb=cv2.distanceTransformWithLabels((1-al).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); yy,xx=np.where(al>0); idx=np.zeros(lb.max()+1,np.int64); idx[lb[yy,xx]]=yy*al.shape[1]+xx; dp=nn[...,0].reshape(-1)[idx[lb]]; dp=np.where(al>0,dp,cv2.GaussianBlur(dp,(0,0),6)); nb[cv2.dilate(al,np.ones((21,21),np.uint8))==0]=(0,128,128); nb[...,0]=cv2.medianBlur(dp.astype(np.uint8),5)
        cv2.imwrite(PRJ+f'tex/{n}.png',c); cv2.imwrite(PRJ+f'tex/{n}_n.png',nb)
        if os.path.exists(OUT+n+'_e.png'):
            e=cv2.imread(OUT+n+'_e.png',-1); ef=e[...,:3].astype(np.float32)*(e[...,3:]/255.); h,w=ef.shape[:2]; s=cv2.resize(ef,(w//4,h//4),interpolation=cv2.INTER_AREA); bl=cv2.GaussianBlur(s,(0,0),max(2,m['ppm']*.10/4))*.40+cv2.GaussianBlur(s,(0,0),max(4,m['ppm']*.32/4))*.55; bl=cv2.resize(bl,(w,h),interpolation=cv2.INTER_CUBIC); o=np.clip(ef+bl,0,255); cv2.imwrite(PRJ+f'tex/{n}_e.png',o.astype(np.uint8))
        a=c[...,3]>110; ys=np.where(a.sum(1)>2)[0]; yb=int(ys[-1]); band=a[max(0,yb-max(4,int(a.shape[0]*.05))):yb+1]; xs=np.where(band.any(0))[0]
        q={x:m[x] for x in('w','h','ox','oy','ppm')}; q.update(fl=round(float(xs[0]-m['ox']),1),fr=round(float(xs[-1]-m['ox']),1),fb=round(float(yb-m['oy']),1),ft=round(float(ys[0]-m['oy']),1)); q['deep']=m.get('eye',0.0); q['ex']=m.get('ex',0.0)
        MT[n]=q; print(n,q)
    json.dump(MT,open(PRJ+'data/env.json','w')); sys.exit()
if __name__=='__main__' and sys.argv[1]=='far':
    # the furthest planes: real trees, real hills, real houses, with the air between them already in the picture (2048 wide, they repeat)
    import cv2
    def rd_(n): c=cv2.imread(OUT+n+'_c.png',-1).astype('f4'); d=cv2.imread(OUT+n+'_n.png',-1)[...,0].astype('f4')/255.; return c,d
    def air_(c,d,f0,f1,col=(150,118,92)):
        a=c[...,3:]/255.; f=np.clip(f0+(f1-f0)*np.clip((d-.125)/.875,0,1),0,1)[...,None]; h=np.linspace(1,0,c.shape[0])[:,None,None]; f=np.clip(f+.35*(1-h)**3,0,.95); return np.concatenate([c[...,:3]*(1-f)+np.array(col)*f,c[...,3:]],2)
    for n in sys.argv[2:]:
        if n in('conif_a','conif_b'):     # the edge of the wood: the three firs of the game, small, in four rows with air between them
            W_,H_=2048,{'conif_a':700,'conif_b':460}[n]; o=np.zeros((H_,W_,4),'f4'); R=np.random.RandomState({'conif_a':4,'conif_b':9}[n]); T=[cv2.imread(PRJ+f'tex/{q}.png',-1).astype('f4') for q in('fir_a','fir_b','fir_c')]; K=1.0 if n=='conif_a' else .66
            for lay in range(4):
                m=[17,14,11,7][lay]; f=[.74,.52,.30,.08][lay]; base=H_-np.array([120,78,40,6])[lay]*K
                for i in range(m):
                    if R.rand()<[.05,.12,.22,.30][lay]: continue
                    im=T[R.randint(3)]; h=[330,390,450,540][lay]*K*R.uniform(.55,1.12); sc=h/im.shape[0]; k=cv2.resize(im,None,fx=sc*R.uniform(.9,1.1),fy=sc,interpolation=cv2.INTER_AREA); k=k[:,::-1] if R.rand()<.5 else k; k=k.copy()
                    lum=np.linspace(1.75,.80,k.shape[0])[:,None,None]; k[...,:3]=np.clip(k[...,:3]*lum*1.15,0,255)*(1-f)+np.array((150,118,92))*f; x=int((i+R.uniform(.05,.95))*W_/m-k.shape[1]/2); y=int(base-k.shape[0]*.965+R.uniform(-10,10)*K)
                    for dx in(-W_,0,W_):
                        x0=x+dx; a0,b0=max(0,x0),max(0,y); a1,b1=min(W_,x0+k.shape[1]),min(H_,y+k.shape[0])
                        if a1<=a0 or b1<=b0: continue
                        s_=k[b0-y:b1-y,a0-x0:a1-x0]; al=s_[...,3:]/255.; q=o[b0:b1,a0:a1]; na=al+q[...,3:]/255.*(1-al); q[...,:3]=(s_[...,:3]*al+q[...,:3]*(q[...,3:]/255.)*(1-al))/np.maximum(na,1e-4); q[...,3:]=na*255
                yy=np.arange(H_)[:,None]; xx=np.arange(W_)[None]*2*np.pi/W_; ln=base+(9*np.sin(xx*2+lay)+6*np.sin(xx*5+lay*2)+3*np.sin(xx*13))*K; g=np.clip((yy-ln)/(5*K),0,1)[...,None]*255; c_=np.array((62,54,44))*(1-f)+np.array((150,118,92))*f; na=np.maximum(o[...,3:],g); o[...,:3]=o[...,:3]*(1-g/255.)+c_*(g/255.); o[...,3:]=na
            o=np.clip(o,0,255).astype('u1')
        elif n=='mount':
            c,d=rd_(n); o=air_(c*np.array([1.5,1.5,1.5,1]),d,.05,.75 if n!='mount' else .88); o=np.clip(o,0,255).astype('u1')
        else:                    # the roofs of the lower town, put together from the houses that stand in the street
            W_,H_=2048,460; o=np.zeros((H_,W_,4),'f4'); R=np.random.RandomState(5); T=[]
            for q in('house_a','house_b','house_c'): T.append((cv2.imread(PRJ+f'tex/{q}.png',-1).astype('f4'),cv2.imread(PRJ+f'tex/{q}_e.png').astype('f4'),json.load(open(PRJ+'data/env.json'))[q]))
            ch=(cv2.imread(PRJ+'tex/chapel.png',-1).astype('f4'),None,json.load(open(PRJ+'data/env.json'))['chapel'])
            for lay in range(3):
                n_=[21,16,12][lay]
                for i in range(n_):
                    t=ch if lay==1 and i==5 else T[R.randint(3)]; im,em,m=t; sc=[.110,.138,.165][lay]*160./m['ppm']*R.uniform(.85,1.12); k=cv2.resize(im,None,fx=sc,fy=sc,interpolation=cv2.INTER_AREA); k[...,:3]=k[...,:3]*1.25; e=cv2.resize(em,(k.shape[1],k.shape[0]),interpolation=cv2.INTER_AREA) if em is not None else 0*k[...,:3]
                    if R.rand()<.6: e=e*0
                    k[...,:3]=np.clip(k[...,:3]+e*1.2,0,255)
                    if R.rand()<.5: k=k[:,::-1]
                    f=[.62,.36,.10][lay]; k=np.concatenate([k[...,:3]*(1-f)+np.array((150,118,92))*f,k[...,3:]],2); y=H_-[96,48,6][lay]-int(k.shape[0]*.96)+R.randint(-14,14); x=int((i+R.uniform(.1,.9))*W_/n_)
                    for dx in(-W_,0,W_):
                        x0,y0=x+dx,y; a0,b0=max(0,x0),max(0,y0); a1,b1=min(W_,x0+k.shape[1]),min(H_,y0+k.shape[0])
                        if a1<=a0 or b1<=b0: continue
                        s_=k[b0-y0:b1-y0,a0-x0:a1-x0]; al=s_[...,3:]/255.; q=o[b0:b1,a0:a1]; q[...,:3]=q[...,:3]*(1-al)+s_[...,:3]*al; q[...,3:]=np.maximum(q[...,3:],s_[...,3:])
                g=np.linspace(0,1,H_)[:,None]; gy=np.clip((np.arange(H_)[:,None]-(H_-[104,56,14][lay]+8*np.sin(np.arange(W_)[None]*2*np.pi*3/W_)))/6.,0,1)[...,None]; o[...,:3]=o[...,:3]*(1-gy)+np.array([(120,96,76),(90,72,58),(60,50,42)][lay])*gy; o[...,3:]=np.maximum(o[...,3:],gy*255)
            o=np.clip(o,0,255).astype('u1')
        a=(o[...,3]>8).astype('u1'); bl=cv2.blur((o[...,:3]*a[...,None]).astype('f4'),(9,9)); w=cv2.blur(a.astype('f4'),(9,9))[...,None]; o[...,:3]=np.where(a[...,None]>0,o[...,:3],(bl/np.maximum(w,1e-3)).clip(0,255)); cv2.imwrite(PRJ+f'tex/{n}.png',o); print(n,o.shape)
    sys.exit()
os.environ.setdefault('K','1'); sys.path.insert(0,HERE); import hd; from hd import *; import env; from env import *; from rlib import *; pbr=hd.pbr
R0=random.Random
def island(m,lo=.62,hi=1.30,hue=.0):
    """every stone, slate and board has a colour of its own"""
    if m.get('isl'): return m
    m['isl']=1; n=m.node_tree.nodes; l=m.node_tree.links; b=[x for x in n if x.type=='BSDF_PRINCIPLED'][0]; src=b.inputs['Base Color'].links[0].from_socket if b.inputs['Base Color'].is_linked else None
    g=n.new('ShaderNodeNewGeometry'); mr=n.new('ShaderNodeMapRange'); mr.inputs[3].default_value=lo; mr.inputs[4].default_value=hi; l.new(g.outputs['Random Per Island'],mr.inputs[0]); x=n.new('ShaderNodeVectorMath'); x.operation='SCALE'; l.new(mr.outputs[0],x.inputs['Scale'])
    if src: l.new(src,x.inputs[0])
    else: x.inputs[0].default_value=b.inputs['Base Color'].default_value[:3]
    l.new(x.outputs[0],b.inputs['Base Color']); return m
class Pile:
    """many boxes in one mesh, each an island. jit: how crooked the mason was"""
    def __init__(s,mat,bevel=.012,seg=1): s.v=[];s.f=[];s.m=mat;s.b=bevel;s.seg=seg
    def box(s,c,d,rot=(0,0,0),top=1.0):
        x,y,z=[a/2 for a in d]; R=mathutils.Euler([math.radians(a) for a in rot]).to_matrix(); b=len(s.v); c=V(*c)
        for p in((-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x*top,-y*top,z),(x*top,-y*top,z),(x*top,y*top,z),(-x*top,y*top,z)): s.v.append(c+R@V(*p))
        for q in((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): s.f.append(tuple(b+i for i in q))
    def done(s,name='pile'):
        if not s.v: return
        o=mesh(name,s.v,s.f,s.m)
        if s.b: m=o.modifiers.new('b','BEVEL'); m.width=s.b; m.segments=s.seg; m.limit_method='NONE'
        return o
def walls(P,x0,x1,z0,z1,y,holes,th,side=None):
    """a wall with real openings. holes: (xmin,xmax,zmin,zmax). side: the wall runs along y instead (x is fixed)"""
    X=sorted({x0,x1,*[h[0] for h in holes],*[h[1] for h in holes]}); Z=sorted({z0,z1,*[h[2] for h in holes],*[h[3] for h in holes]})
    for a,b in zip(X,X[1:]):
        for c,d in zip(Z,Z[1:]):
            mx,mz=(a+b)/2,(c+d)/2
            if any(h[0]<mx<h[1] and h[2]<mz<h[3] for h in holes): continue
            if side is None: P.box((mx,y+th/2,mz),(b-a+.002,th,d-c+.002))
            else: P.box((side+math.copysign(th/2,-side+y),mx,mz),(th,b-a+.002,d-c+.002))
def pane(x,y,z,w,h,lit,rnd,rec=.20,shut=True,arch=False,sill=True,cold=False):
    """a window with depth: glass far back in the wall, leaded bars, a deep frame, a sill that throws a shadow, shutters that hang"""
    wd=island(M('wood')); fr=Pile(wd,.008); g=flat('E_win',(.9,.5,.2),.5,(1.0,.52,.18),2.6) if lit else M('dark')
    if cold and lit: g=M('glowc')
    n=6; v=[(x+(i/n-.5)*w,y+rec,z+(j/n-.5)*h) for j in range(n+1) for i in range(n+1)]; f=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(n) for i in range(n)]; mesh('gl',v,f,g)
    if lit:      # curtains and what stands on the sill: only shapes against the light
        cl=flat('curt',(.10,.045,.030),.95); q=Pile(cl,.0)
        for sx in(-1,1):
            for k in range(5): q.box((x+sx*(w/2-.035-.045*k*(.6+.4*rnd.random())),y+rec-.05-.02*(k%2),z+.02),(.05,.03,h*(1.0-.02*k)),(0,sx*k*1.2,0))
        q.done()
        if rnd.random()<.7: k=x+rnd.uniform(-.2,.2)*w; lathe2([(.045,0),(.06,.05),(.04,.12),(.05,.15),(.0,.15)],flat('pot',(.02,.018,.02),.6),12,(k,y+rec-.09,z-h/2+.01))
    for sx in(-1,1): fr.box((x+sx*(w/2-.02),y+rec-.05,z),(.07,.10,h)); fr.box((x+sx*(w/2+.055),y-.02,z),(.12,.16,h+.12),(0,rnd.uniform(-.6,.6),0))
    fr.box((x,y+rec-.05,z),(.05,.08,h)); fr.box((x,y+rec-.05,z+h*.10),(w,.08,.05)); fr.box((x,y+rec-.05,z+h/2-.02),(w,.10,.07)); fr.box((x,y+rec-.05,z-h/2+.02),(w,.10,.07)); fr.box((x,y-.035,z+h/2+.10),(w+.42,.20,.15),(0,rnd.uniform(-.8,.8),0)); fr.done('fr')
    ld=Pile(M('iron'),0)
    for k in range(1,4):
        if k!=2: ld.box((x+(k/4-.5)*w,y+rec-.02,z),(.012,.012,h))
    for k in range(1,6): ld.box((x,y+rec-.02,z+(k/6-.5)*h),(w,.012,.012))
    ld.done('ld')
    if sill: s=Pile(island(M('stone')),.018); s.box((x,y-.07,z-h/2-.07),(w+.34,.34,.10),(3,0,0)); s.done('sl')
    if shut:
        P=Pile(island(M('planks'),.5,1.2),.006); I=Pile(M('iron'),0)
        for sx in(-1,1):
            a=rnd.choice([4,7,24]) if sx<0 else rnd.choice([3,6,10]); W_=w*.52; ca,sa=math.cos(math.radians(a)),math.sin(math.radians(a)); hx=x+sx*(w/2+.12)
            for k in range(4): t=(k+.5)*W_/4; P.box((hx+sx*t*ca,y-.07-t*sa,z+rnd.uniform(-.012,.012)),(W_/4-.008,.035,h+.06),(0,rnd.uniform(-.7,.7),-sx*a))
            for q in(-.32,.32): t=W_/2; P.box((hx+sx*t*ca,y-.10-t*sa,z+q*h),(W_*.94,.030,.085),(0,0,-sx*a)); I.box((hx+sx*W_*.25,y-.125-W_*.25*sa,z+q*h),(W_*.5,.012,.035),(0,0,-sx*a))
        P.done('sh'); I.done('ir')
def slates(x0,z0,x1,z1,y0,y1,mat,rnd,nr=None,miss=.02,th=.028):
    """one slope from the eave (x0,z0) to the ridge (x1,z1): slate over slate, a few slipped, a few gone. what lies under it is dark boarding"""
    dx,dz=x1-x0,z1-z0; L=math.hypot(dx,dz); ux,uz=dx/L,dz/L; nx,nz=-uz*math.copysign(1,dx),abs(ux); nr=nr or int(L/.205); P=Pile(mat,0); a=-math.degrees(math.atan2(dz,dx)); nc=int((y1-y0)/.27)
    sagf=lambda t,q:-.10*math.sin(t*math.pi)-.10*math.sin(q*math.pi)*t
    for r in range(nr):
        t=(r+.5)/nr
        for c in range(nc+1):
            if rnd.random()<miss: continue
            y=y0+(c+(.5 if r%2 else 0))*(y1-y0)/nc; w=(y1-y0)/nc-.012
            if y-w/2<y0-.03 or y+w/2>y1+.03: continue
            s=sagf(t,(y-y0)/(y1-y0)); sl=-.05*rnd.random() if rnd.random()<.06 else 0; q=t*L+sl
            P.box((x0+ux*q+nx*(.05+rnd.uniform(0,.012)),y,z0+uz*q+nz*(.05+rnd.uniform(0,.012))+s),(L/nr*1.55,w,th),(rnd.uniform(-1.5,1.5),a-4.0*math.copysign(1,-dx)*-1,rnd.uniform(-2.2,2.2)))
    P.done('slates'); B=Pile(flat('under',(.030,.026,.028),.9),0); n=10
    for i in range(n): t=(i+.5)/n; B.box((x0+ux*t*L-nx*.02,(y0+y1)/2,z0+uz*t*L-nz*.02+sagf(t,.5)*.95-.02),(L/n*1.06,y1-y0-.02,.07),(0,a,0))
    B.done('under')
def ivy(rnd,x0,x1,z1,y,n=1500,side=None,mat=None):
    """it starts at the ground, climbs, branches, and every leaf sits on a stem"""
    mt=mat or island(flat('ivy',(.020,.036,.018),.50,spec=.40),.40,1.9); ws=[]; m=MB(); at=lambda x,z,o: V(x,y-o,z) if side is None else V(side+math.copysign(o,side),x,z)
    def climb(x,z,H,d,r,dep):
        pts=[(x,z)]
        while z<H: d=max(-.8,min(.8,d+rnd.uniform(-.28,.28))); x=max(x0,min(x1,x+d*.09)); z+=.065; pts.append((x,z)); 
        if len(pts)<3: return
        ws.extend(pts); m.tube([at(a,b_,.02) for a,b_ in pts],lambda u:r*(1-.8*u)+.002,5)
        if dep:
            for k in range(3): i=rnd.randrange(1,len(pts)-1); climb(pts[i][0],pts[i][1],min(H,pts[i][1]+rnd.uniform(.3,.9)),rnd.choice([-.8,.8]),r*.6,dep-1)
    for k in range(max(3,int((x1-x0)*5))): climb(rnd.uniform(x0,x1),.0,z1*rnd.uniform(.4,1.0),rnd.uniform(-.2,.2),.016,1)
    m.obj('vine',M('bark')); v=[];f=[]; L=((0,-.70),(.40,-.92),(.55,-.45),(1.0,-.30),(.72,.08),(.80,.55),(.36,.50),(0,1.10),(-.36,.50),(-.80,.55),(-.72,.08),(-1.0,-.30),(-.55,-.45),(-.40,-.92))
    for i in range(int(n*1.7)):
        x,z=rnd.choice(ws); s=rnd.uniform(.026,.060)*(1.15-.4*z/z1); x+=rnd.gauss(0,.055); z=max(.03,z+rnd.gauss(0,.05)); a=math.pi+rnd.uniform(-.9,.9); o=rnd.uniform(.03,.10); tx,tz=rnd.uniform(-.5,.5),rnd.uniform(-.2,.6); b=len(v)
        for px,pz in ((0,0),)+L: qx=px*math.cos(a)-pz*math.sin(a); qz=px*math.sin(a)+pz*math.cos(a); v.append(at(x+qx*s,z+qz*s,o+s*(tx*qx-tz*qz*.8-.22*abs(px)**1.5)))
        q=len(L); f+=[(b,b+1+k,b+1+(k+1)%q) for k in range(q)]
    mesh('ivy',v,f,mt)
def shot1p(name,c,w,h,ppm,eye,D=13.0,y0=0.0,spp=None,lit=False,tone=1.45):
    """c: (x,z) middle of the picture on the front plane y0. eye: (x,z) where we stand, D metres before the front plane"""
    tint_import(); s=bpy.context.scene
    sun((46,0,38),(.93,.96,1.0),2.7*tone,.06); sun((64,0,-150),(.66,.80,1.0),1.7*tone,.10); sun((70,0,-30),(.70,.80,1.0),.55*tone,.6)      # key from the right where the moon stands, a cold rim, a breath from the left
    bg=s.world.node_tree.nodes['Background']; bg.inputs[0].default_value=(.52,.62,.86,1); bg.inputs[1].default_value=.50*tone
    cd=bpy.data.cameras.new('c'); cd.type='PERSP'; cd.sensor_width=36; cd.clip_end=300; m=max(w,h); cd.lens=36*D/m; cd.shift_x=(c[0]-eye[0])/m; cd.shift_y=(c[1]-eye[1])/m; o=bpy.data.objects.new('c',cd); bpy.context.collection.objects.link(o); o.location=(eye[0],y0-D,eye[1]); o.rotation_euler=(math.radians(90),0,0); s.camera=o
    s.render.resolution_x=int(round(w*ppm)); s.render.resolution_y=int(round(h*ppm)); s.render.threads=int(os.environ.get('TH','4')); os.makedirs(OUT,exist_ok=True); p=OUT+name; spp=spp or int(os.environ.get('SPP','20'))
    MT=dict(w=int(round(w*ppm)),h=int(round(h*ppm)),ox=round((w/2-c[0])*ppm,1),oy=round((h/2+c[1])*ppm,1),ppm=ppm,eye=round(D,2),ex=eye[0])
    em=[q for q in bpy.data.materials if q.name.startswith('E_')]; st={}
    for q in em: b=q.node_tree.nodes['Principled BSDF']; st[q.name]=b.inputs['Emission Strength'].default_value; b.inputs['Emission Strength'].default_value=0
    s.cycles.samples=spp; render(p+'_c.png')
    if em and lit:
        for q in em: q.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=st[q.name]
        L=[q for q in bpy.data.objects if q.type=='LIGHT']
        for q in L: q.hide_render=True
        bg.inputs[1].default_value=0; s.cycles.samples=16; render(p+'_e.png')
    depths(p,(0,1,0),y0); json.dump(MT,open(p+'.json','w')); print('SHOT',name,MT,flush=True)
def depths(p,dr,o0):
    """normal in red and green, distance behind the front plane (along dr, from o0) in blue"""
    s=bpy.context.scene; patch_normals()
    for q in bpy.data.materials:
        if not q.use_nodes: continue
        n=q.node_tree.nodes; l=q.node_tree.links
        for e in [x for x in n if x.type=='EMISSION' and x.inputs[0].is_linked]:
            src=e.inputs[0].links[0].from_socket; sp=n.new('ShaderNodeSeparateXYZ'); l.new(src,sp.inputs[0]); g=n.new('ShaderNodeNewGeometry'); sg=n.new('ShaderNodeVectorMath'); sg.operation='DOT_PRODUCT'; sg.inputs[1].default_value=dr; l.new(g.outputs['Position'],sg.inputs[0]); mr=n.new('ShaderNodeMapRange'); mr.inputs[1].default_value=o0-DEEP*.125; mr.inputs[2].default_value=o0+DEEP*.875; l.new(sg.outputs['Value'],mr.inputs[0]); cb=n.new('ShaderNodeCombineXYZ'); l.new(sp.outputs[0],cb.inputs[0]); l.new(sp.outputs[1],cb.inputs[1]); l.new(mr.outputs[0],cb.inputs[2]); l.new(cb.outputs[0],e.inputs[0])
    s.cycles.use_denoising=False; s.cycles.samples=12; s.view_settings.view_transform='Raw'; s.cycles.max_bounces=0; render(p+'_n.png')
def shotA(name,elev,yaw,ppm,pad=.10,spp=None,lit=None,tone=1.45,box_=None):
    """a thing seen from above and a little from the side, without perspective, so it can stand anywhere on the road. The frame fits itself round it"""
    tint_import(); bpy.context.view_layer.update(); e,y=math.radians(elev),math.radians(yaw); rt=V(math.cos(y),math.sin(y),0); fw=V(-math.sin(y)*math.cos(e),math.cos(y)*math.cos(e),-math.sin(e)); up=rt.cross(fw)
    A=[]
    for o in bpy.data.objects:
        if o.type=='MESH' and not o.hide_render and o.name in bpy.context.scene.objects:
            for q in o.bound_box: w=o.matrix_world@V(*q); A.append((w.dot(rt),w.dot(up)))
    A=np.array(A); x0,z0=A.min(0)-pad; x1,z1=A.max(0)+pad
    if box_: x0,x1,z0,z1=box_
    w,h=x1-x0,z1-z0; c=rt*((x0+x1)/2)+up*((z0+z1)/2); s=bpy.context.scene
    sun((46,0,38),(.93,.96,1.0),2.7*tone,.06); sun((64,0,-150),(.66,.80,1.0),1.7*tone,.10); sun((70,0,-30),(.70,.80,1.0),.55*tone,.6); bg=s.world.node_tree.nodes['Background']; bg.inputs[0].default_value=(.52,.62,.86,1); bg.inputs[1].default_value=.50*tone
    cd=bpy.data.cameras.new('c'); cd.type='ORTHO'; cd.ortho_scale=max(w,h); cd.clip_end=300; o=bpy.data.objects.new('c',cd); bpy.context.collection.objects.link(o); o.location=c-fw*60; o.rotation_euler=(math.radians(90)-e,0,y); s.camera=o
    s.render.resolution_x=int(round(w*ppm)); s.render.resolution_y=int(round(h*ppm)); s.render.threads=int(os.environ.get('TH','4')); os.makedirs(OUT,exist_ok=True); p=OUT+name
    MT=dict(w=int(round(w*ppm)),h=int(round(h*ppm)),ox=round(float(-x0*ppm),1),oy=round(float(z1*ppm),1),ppm=ppm,eye=0.0); em=[q for q in bpy.data.materials if q.name.startswith('E_')]; st={}
    for q in em: b=q.node_tree.nodes['Principled BSDF']; st[q.name]=b.inputs['Emission Strength'].default_value; b.inputs['Emission Strength'].default_value=0
    s.cycles.samples=spp or int(os.environ.get('SPP','20')); render(p+'_c.png')
    if em and lit is not False:
        for q in em: q.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=st[q.name]
        for q in bpy.data.objects:
            if q.type=='LIGHT': q.hide_render=True
        bg.inputs[1].default_value=0; s.cycles.samples=16; render(p+'_e.png')
    depths(p,tuple(V(-math.sin(y),math.cos(y),0)),0.0); json.dump(MT,open(p+'.json','w')); print('SHOT',name,MT,flush=True)
# ------------------------------------------------------------------ the houses
def house3(name,seed,cx,W,d,h1,h2,rh,dx,wins1,wins2,gab,eye,view,sl='slate',chim=None,ivy_=None,side=1,brick=.5,signb=False):
    """the front plane is y=0. side: which flank we see (-1 left, 1 right). dx door, wins1/wins2 windows of the two floors (x,z,w,h,lit), gab: window in the gable"""
    rnd=R0(seed); st=island(M('stone'),.55,1.35); wd=island(M('wood'),.7,1.2); pl=M('plaster'); pk=island(M('planks'),.55,1.25); T=.34; J=.34; pz=.42; z1=pz+h1; zt=z1+h2; x0,x1=cx-W/2,cx+W/2; X0,X1=x0-.26,x1+.26; sx=x0 if side<0 else x1; SX=X0 if side<0 else X1
    # footing: rough stones, bigger below, some come forward
    P=Pile(st,.03,2)
    for r in range(3):
        x=x0-.12
        while x<x1+.10: w=rnd.uniform(.24,.62); P.box((x+w/2,.02+rnd.uniform(-.05,.05)+J*.0,r*.155+.06),(w-.015,.50+rnd.uniform(0,.10),.165),(rnd.uniform(-2,2),rnd.uniform(-1.5,1.5),rnd.uniform(-2,2))); x+=w
        y=.1
        while y<d: w=rnd.uniform(.3,.7); P.box((sx-side*.02+side*rnd.uniform(-.04,.05),y+w/2,r*.155+.06),(.50,w-.015,.165),(rnd.uniform(-2,2),rnd.uniform(-1.5,1.5),rnd.uniform(-2,2))); y+=w
    P.done('foot')
    # ground floor, with its openings
    door=(dx-.50,dx+.50,pz-.05,pz+2.02); H1=[door]+[(x-w/2,x+w/2,z-h/2,z+h/2) for x,z,w,h,_ in wins1]; Q=Pile(pl,0); walls(Q,x0,x1,pz-.05,z1,.0,H1,T); walls(Q,T,d,pz-.05,z1,0,[(d*.42,d*.42+.7,pz+.85,pz+1.8)],T,side=sx); Q.done('w1')
    box((cx,d/2+.2,(pz+z1)/2),(W-2*T-.02,d-T,z1-pz-.02),M('dark'),bevel=0); box((cx,d-.1,(pz+zt)/2),(W-.1,.2,zt-pz),pl,bevel=0)
    # where the plaster fell off you see what the wall is made of
    bk=island(M('brick'),1.1,2.2)
    for k in range(int(9*brick)):
        fx=rnd.uniform(x0+.2,x1-.2); fz=rnd.choice([rnd.uniform(pz,pz+.7),rnd.uniform(z1-.7,z1-.2)]); 
        if any(h[0]-.35<fx<h[1]+.35 and h[2]-.35<fz<h[3]+.3 for h in H1): continue
        r=rnd.uniform(.18,.5); m=22; mesh('bl',[(fx+math.cos(a)*r*(1+.35*noise.noise(V(math.cos(a)*1.7+k,math.sin(a)*1.7,seed))),-.004-.003*k,fz+math.sin(a)*r*.75*(1+.45*noise.noise(V(math.cos(a)*2.3+k,math.sin(a)*2.3,9)))) for a in [2*math.pi*i/m for i in range(m)]],[tuple(range(m))],bk)
    for k in range(3): fy=rnd.uniform(.4,d-.5); fz=rnd.uniform(pz,z1-.3); r=rnd.uniform(.25,.6); m=22; mesh('bl',[(sx+side*(.004+.003*k),fy+math.cos(a)*r*(1+.4*noise.noise(V(math.cos(a)*1.7+k,math.sin(a)*1.7,seed+3))),fz+math.sin(a)*r*.7) for a in [side*2*math.pi*i/m for i in range(m)]],[tuple(range(m))],bk)
    # corner stones
    P=Pile(st,.02,2); z=pz; i=0
    while z<z1-.1:
        h=rnd.uniform(.22,.32)
        for X_,s in((x0,-1),(x1,1)): w=.46 if (i+(s>0))%2 else .28; P.box((X_-s*(w/2-.03),T/2-.05,z+h/2),(w,T+.08,h-.015),(0,rnd.uniform(-.8,.8),0)); 
        P.box((sx-side*(.17-.03),(.46 if i%2 else .28)/2+T*.4,z+h/2),(T,.5,h-.015)); z+=h; i+=1
    P.done('quoin')
    # the upper floor stands out over the street on its joists
    H2=[(x-w/2,x+w/2,z-h/2,z+h/2) for x,z,w,h,_ in wins2]; Q=Pile(pl,0); walls(Q,X0,X1,z1,zt,-J,H2,T); walls(Q,-J+T,d+.1,z1,zt,0,[(d*.30,d*.30+.62,z1+.75,z1+1.65)],T,side=SX); Q.done('w2'); box((cx,d/2+.2,(z1+zt)/2),(X1-X0-2*T-.02,d-T,h2-.02),M('dark'),bevel=0); box((cx,(d-J)/2,z1+.03),(X1-X0-.04,d+J-.04,.06),pk,bevel=0)
    B=Pile(wd,.012,2); n=int((X1-X0)/.62)
    for i in range(n+1): B.box((X0+.10+(X1-X0-.2)*i/n,-J/2+.05,z1-.10),(.15,J+.34,.18),(0,rnd.uniform(-1.5,1.5),0))
    for i in range(int(d/.75)): B.box((SX-side*.10,.35+i*.75,z1-.10),(.62,.14,.16))
    yb=-J-.035
    for z,t in((z1+.09,.20),(zt-.08,.18)): B.box((cx,yb,z),(X1-X0+.06,.13,t),(0,rnd.uniform(-.35,.35),0)); B.box((SX+side*.035,d/2-J/2,z),(.13,d+J,t))
    m=5
    for i in range(m+1):
        x=X0+.09+(X1-X0-.18)*i/m
        if any(h[0]-.10<x<h[1]+.10 for h in H2): continue
        B.box((x,yb,(z1+zt)/2),(.16,.11,h2),(0,rnd.uniform(-.8,.8),0))
    for s in(-1,1): a=s*rnd.uniform(24,30); xx=cx+s*(X1-X0)*.40; B.box((xx,yb+.01,z1+h2*.46),(.13,.09,h2*.92),(0,a,0))
    for i in range(int(d/1.05)+1): B.box((SX+side*.03,-J+.10+i*1.05,(z1+zt)/2),(.11,.15,h2)); 
    for i in range(int(d/1.05)):
        if i%2==0: B.box((SX+side*.025,-J+.62+i*1.05,z1+h2*.5),(.09,.12,h2*.98),(rnd.choice([-1,1])*24,0,0))
    # the gable, and the roof over it
    gy=-J; mesh('gab',[(X0,gy,zt),(X1,gy,zt),(cx,gy,zt+rh),(X0,d+.1,zt),(X1,d+.1,zt),(cx,d+.1,zt+rh)],[(0,1,2),(4,3,5)],pl); L=math.hypot((X1-X0)/2,rh); an=math.degrees(math.atan2(rh,(X1-X0)/2))
    B.box((cx,gy-.03,zt+rh*.40),((X1-X0)*.60,.11,.14)); 
    for s in(-1,1): B.box((cx+s*(X1-X0)*.155,gy-.03,zt+rh*.20),(.13,.10,rh*.40),(0,s*0,0)); B.box((cx+s*(X1-X0)*.10,gy-.03,zt+rh*.60),(.12,.09,rh*.42),(0,-s*22,0))
    ov=.46; f0=gy-.52; f1=d+.35; ex=(X1-X0)/2+ov; ez=zt-ov*rh/((X1-X0)/2); sm=island(M(sl),.55,1.45)
    for s in(-1,1):
        slates(cx+s*ex,ez,cx+s*.02,zt+rh+.02,f0,f1,sm,rnd)
        B.box((cx+s*ex/2,f0+.02,(ez+zt+rh)/2-.13),(math.hypot(ex,zt+rh-ez)+.05,.07,.24),(0,-math.degrees(math.atan2(zt+rh-ez,-s*ex))*1.0,0))
        for i in range(9): B.box((cx+s*(ex-.32),f0+.35+i*(f1-f0-.6)/8,ez+.18),(.80,.10,.12),(0,(-an if s<0 else an),0))
    for i in range(int((f1-f0)/.34)): P2=(cx,f0+.17+i*.34,zt+rh+.035+rnd.uniform(-.01,.01)-.10*math.sin(math.pi*i*.34/(f1-f0))); mesh('rt',[(P2[0]+a,P2[1]+b,P2[2]+c_) for a,c_ in((-.17,-.16),(0,.06),(.17,-.16)) for b in(-.17,.17)],[(0,1,3,2),(2,3,5,4)],sm)
    B.done('beams')
    for x,z,w,h,l in wins1: pane(x,0,z,w,h,l,rnd)
    for x,z,w,h,l in wins2: pane(x,-J,z,w,h,l,rnd,shut=w>.6)
    if gab: Q=Pile(M('dark'),0); pane(gab[0],gy-.13,gab[1],gab[2],gab[3],gab[4],rnd,rec=.12,shut=False)
    # flank windows: dark, deep
    F=Pile(wd,.01)
    for y,z,w,h,X_ in((d*.42+.35,pz+1.32,.7,.95,sx),(d*.30+.31,z1+1.2,.62,.90,SX)):
        F.box((X_-side*.16,y,z),(.02,w,h)); 
        for q in(-1,1): F.box((X_+side*.03,y+q*(w/2+.04),z),(.12,.10,h+.2)); F.box((X_+side*.04,y,z+q*(h/2+.05)),(.16,w+.24,.10))
        F.box((X_-side*.08,y,z),(.05,.05,h)); F.box((X_-side*.08,y,z),(.05,w,.05))
    F.done('flk')
    # the door: steps, posts, a lid of slates over it, iron
    D_=Pile(pk,.008); 
    for i in range(5): D_.box((dx-.40+.2*i,.20,pz+.98),(.192,.05,2.0),(0,rnd.uniform(-.3,.3),0))
    D_.done('door'); D2=Pile(wd,.012,2)
    for s in(-1,1): D2.box((dx+s*.57,-.04,pz+1.03),(.17,.30,2.16),(0,rnd.uniform(-.5,.5),0))
    D2.box((dx,-.06,pz+2.14),(1.46,.34,.18),(0,rnd.uniform(-.5,.5),0))
    for s in(-1,1): D2.box((dx+s*.74,-.34,pz+2.36),(.09,.72,.09),(-28,0,0)); D2.box((dx+s*.74,-.40,pz+2.26),(.08,.60,.08))
    D2.done('dfr'); I=Pile(M('iron'),.004)
    for z in(.45,1.55): I.box((dx-.05,.165,pz+z),(.78,.02,.07))
    I.done('irn'); blobm((dx+.33,.12,pz+1.0),.045,M('brass')); S2=Pile(st,.025,2)
    for i in range(3): S2.box((dx+rnd.uniform(-.03,.03),-.30-.26*i,pz-.12-.14*i),(1.34+.16*i,.50,.15),(0,rnd.uniform(-.5,.5),rnd.uniform(-1,1)))
    S2.done('steps'); r2=rnd; q=Pile(sm,0)
    for r in range(4):
        for c in range(7): q.box((dx-.78+.26*c+(.13 if r%2 else 0),-.16-.16*r,pz+2.62-.095*r),(.25,.26,.026),(-30+rnd.uniform(-2,2),0,rnd.uniform(-2,2)))
    q.done('lid')
    if chim:
        c=Pile(st,.02,2); hx,hy,ht=chim; z=zt+rh*.20; i=0
        while z<ht:
            h=.20
            for a in range(4): s=1 if (a+i)%2 else 0; c.box((hx+[-.30,.30,0,0][a]*(1 if a<2 else 1),hy+[0,0,-.30,.30][a],z),((.24,.84-.24*s,h-.012) if a<2 else (.60+.24*s,.24,h-.012)),(0,0,rnd.uniform(-1,1)))
            z+=h; i+=1
        c.box((hx,hy,ht+.02),(1.06,1.06,.12)); c.done('chim')
        for s in(-.2,.2): lathe2([(.11,0),(.13,.05),(.10,.42),(.13,.46),(.10,.46),(.09,.1)],flat('pot2',(.16,.075,.05),.8),14,(hx+s,hy,ht+.07))
    if ivy_: ivy(R0(seed+5),*ivy_[:3],-.0,ivy_[3])
    ivy(R0(seed+6),.2,d*.7,zt*.75,0,1300,side=sx+side*.0)
    # what people leave against a wall
    lg=lib('wooden_barrels_01'); put(lg[0],(sx-side*.45 if side<0 else sx-.5,-.42,0),.95,rnd.random()*90) if name!='house_b' else None
    rk=lib('rock_moss_set_02'); gr=lib('grass_medium_02')+lib('grass_medium_01')
    for i in range(16): put(rnd.choice(rk),(rnd.uniform(x0-.3,x1+.3),rnd.uniform(-.55,-.30),-.05),rnd.uniform(.07,.22),rnd.random()*360)
    for i in range(70): px=rnd.uniform(x0-.4,x1+.4); (put(rnd.choice(gr),(px,rnd.uniform(-.62,-.28),-.03),rnd.uniform(.5,1.0),rnd.random()*360) if abs(px-dx)>.8 else None)
    for i in range(30): put(rnd.choice(gr),(sx+side*rnd.uniform(.25,.6),rnd.uniform(0,d),-.03),rnd.uniform(.5,1.1),rnd.random()*360)
    shot1p(name,view[0],view[1],view[2],int(os.environ.get('PPM','192')),eye,lit=True)
V3={}
def vol(f): V3[f.__name__]=f; return f
@vol
def house_a(): house3('house_a',2,.60,4.30,5.0,2.50,2.40,4.10,-.80,[(1.72,1.62,.88,1.08,True)],[(-.38,4.22,.64,1.02,True),(1.62,4.22,.64,1.02,True)],(.60,6.45,.58,.78,True),(-7.2,2.4),((.05,5.05),9.1,11.3),'slate',(1.75,1.5,9.1),(2.3,2.75,3.2,500),-1,.6)
@vol
def house_b(): house3('house_b',5,-.52,5.40,5.0,2.50,2.20,3.35,.86,[(-1.96,1.62,.88,1.08,True)],[(-1.64,4.14,.64,1.00,False),(.62,4.14,.64,1.00,True)],None,(8.0,2.4),((.15,4.35),10.6,9.9),'slate2',(-1.9,1.2,8.2),(-3.2,-2.6,3.0,520),1,.8)
@vol
def house_c(): house3('house_c',7,.38,3.70,4.4,2.60,3.00,4.90,1.10,[(-.39,1.62,.80,1.04,True)],[(-.38,4.55,.60,1.05,True),(1.15,4.55,.60,1.05,True)],(.38,7.75,.52,.80,True),(-6.6,2.4),((-.05,5.75),8.3,12.8),'slate2',(1.3,1.5,10.6),(1.7,2.2,4.2,520),-1,.5)
# ------------------------------------------------------------------ the furthest planes
def firs(name,W_,H_,ppm,n,deep,s0,s1,seed):
    P0=W_/ppm; r=R0(seed); L=lib('fir_sapling_medium'); q=[o for o in L]; print('firs',[(o.name,round(o.dimensions.z,1)) for o in q])
    hz=lambda x,y:.35*math.sin(2*math.pi*x/P0*2+y)+.25*math.sin(2*math.pi*x/P0*5+y*2)
    for i in range(n):
        x=P0*(i+r.random())/n-P0/2; y=r.random()**.8*deep; o=put(r.choice(q),(x,y,hz(x,y)-.3),r.uniform(s0,s1),r.random()*360,r.uniform(-3,3))
    v=[];f=[]
    for i in range(121):
        x=-1.5*P0+3*P0*i/120
        for j in range(9): v.append((x,-1+(deep+2)*j/8,hz(x,-1+(deep+2)*j/8)-.2 if j else -3))
    for i in range(120):
        for j in range(8): a=i*9+j; f.append((a,a+9,a+10,a+1))
    mesh('gr',v,f,M('dirt'),True)
    for x in [x for x in bpy.data.objects if x.get('sc')]:
        for dx in(-P0,P0): c=x.copy(); c.location.x+=dx; c['sc']=0; bpy.context.collection.objects.link(c)
    global DEEP; DEEP=deep*1.15; shotA(name,5,0,ppm,box_=(-P0/2,P0/2,-.4,H_/ppm-.4),tone=2.2)
@vol
def conif_a(): firs('conif_a',2048,700,52,24,14,1.35,2.75,4)
@vol
def conif_b(): firs('conif_b',2048,460,38,40,24,1.1,2.30,8)
@vol
def mount():
    P0=20.48; n1,n2=560,150; v=[];f=[]
    def rid(x,y):
        a=2*math.pi*x/P0; h=0; am=1.0; fr=1.0
        for o in range(6): q=noise.noise(V(math.cos(a)*1.1*fr,math.sin(a)*1.1*fr,y*.42*fr+o*7)); h+=am*(1-abs(q)*2.1); am*=.48; fr*=2.05
        return h
    for i in range(n1+1):
        x=-P0/2+P0*i/n1
        for j in range(n2+1): y=9.0*j/n2; e=math.sin(min(1,y/8.0)*math.pi*.5)**1.3; v.append((x,y,rid(x,y)*1.05*e*(.55+.45*math.sin(2*math.pi*x/P0+.8)**2)+y*.16-.3))
    for i in range(n1):
        for j in range(n2): a=i*(n2+1)+j; f.append((a,a+n2+1,a+n2+2,a+1))
    m=pbr('rock_boulder_cracked',.9,(.50,.58,.80),.8,.35,1.8); mesh('mt',v,f,m,True); global DEEP; DEEP=9.5
    n=m.node_tree.nodes; l=m.node_tree.links; b=[x for x in n if x.type=='BSDF_PRINCIPLED'][0]; src=b.inputs['Base Color'].links[0].from_socket; g=n.new('ShaderNodeNewGeometry'); sp=n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Normal'],sp.inputs[0]); ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=1.6; ns.inputs['Detail'].default_value=9
    ad=n.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; l.new(ns.outputs[0],ad.inputs[0]); ad.inputs[1].default_value=.7; l.new(sp.outputs[2],ad.inputs[2]); mr=n.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.95; mr.inputs[2].default_value=1.12; l.new(ad.outputs[0],mr.inputs[0]); mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; l.new(mr.outputs[0],mx.inputs[0]); l.new(src,mx.inputs[6]); mx.inputs[7].default_value=(.62,.70,.86,1); l.new(mx.outputs[2],b.inputs['Base Color'])
    shotA('mount',7,0,100,box_=(-P0/2,P0/2,-.6,5.4),tone=1.6)
# ------------------------------------------------------------------ Bastien's pupil: sacking, straw and a post. The body is its own picture, it swings on the post
def cloth(name,c,sc=60.,b=.5):
    """woven stuff: threads both ways, stains, wear"""
    m=flat(name,c,.92,spec=.15); n=m.node_tree.nodes; l=m.node_tree.links; q=n['Principled BSDF']; tc=n.new('ShaderNodeTexCoord'); H=[]
    for ax in((1,0,0),(0,0,1)): mp=n.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(0,math.pi/2*ax[2],0); w=n.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value=sc; w.inputs['Distortion'].default_value=1.6; w.inputs['Detail'].default_value=2; l.new(tc.outputs['Object'],mp.inputs[0]); l.new(mp.outputs[0],w.inputs['Vector']); H.append(w.outputs[1])
    ad=n.new('ShaderNodeMath'); ad.operation='MULTIPLY'; l.new(H[0],ad.inputs[0]); l.new(H[1],ad.inputs[1]); bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=b; bp.inputs['Distance'].default_value=.006; l.new(ad.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],q.inputs['Normal'])
    ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=5; ns.inputs['Detail'].default_value=8; l.new(tc.outputs['Object'],ns.inputs['Vector']); mr=n.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.35; mr.inputs[2].default_value=.70; mr.inputs[3].default_value=.45; mr.inputs[4].default_value=1.25; l.new(ns.outputs[0],mr.inputs[0]); x=n.new('ShaderNodeVectorMath'); x.operation='SCALE'; x.inputs[0].default_value=c; l.new(mr.outputs[0],x.inputs['Scale']); l.new(x.outputs[0],q.inputs['Base Color']); return m
def _straw(coat):
    r=R0(5); bl=cloth('sack',(.26,.185,.10)); st=island(flat('strw',(.40,.29,.12),.85),.45,1.6); wd=M('bark'); rp=flat('rope',(.13,.10,.07),.95); rd=cloth('scf',(.22,.016,.020),50.,.8)
    def blob(rows,mat,seed,sy=.72,fold=.05,n=44):       # a stuffed thing: rings of (z, radius, x, y)
        v=[];f=[]
        for i,(z,R_,x,y) in enumerate(rows):
            for k in range(n): a=2*math.pi*k/n; q=R_*(1+fold*math.sin(a*7+z*9+seed)+fold*.8*noise.noise(V(math.cos(a)*2,math.sin(a)*2,z*4+seed))); v.append((x+math.cos(a)*q,y+math.sin(a)*q*sy,z))
        for i in range(len(rows)-1):
            for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
        f+=[tuple(range(n))[::-1],tuple(range((len(rows)-1)*n,len(rows)*n))]; o=mesh('bl',v,f,mat,True); m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=1; return o
    def tuft(p,d,n,L,sp):
        v=[];f=[]; d=V(*d).normalized()
        for i in range(n):
            q=(d+V(r.gauss(0,sp),r.gauss(0,sp),r.gauss(0,sp))).normalized(); l=L*r.uniform(.5,1.15); b=len(v); s_=q.cross(V(.3,1,.2)).normalized()*.0045; o=V(*p)+V(r.gauss(0,.02),r.gauss(0,.02),r.gauss(0,.012)); g=V(0,0,-.10*l*r.random()); v+=[o-s_,o+s_,o+q*l*.55+s_+g,o+q*l*.55-s_+g,o+q*l+g*3]; f+=[(b,b+1,b+2,b+3),(b+3,b+2,b+4)]
        mesh('tf',v,f,st)
    m=MB(); m.tube([V(-.66,.03,.60),V(-.2,.03,.635),V(.25,.03,.62),V(.67,.03,.655)],lambda u:.030+.006*math.sin(u*9),9); m.tube([V(0,.05,-.62),V(.01,.05,.95)],lambda u:.040,9); m.obj('ar',wd)
    blob([(-.14,.11,0,0),(-.10,.20,0,0),(.02,.245,.01,0),(.16,.235,0,0),(.28,.175,-.005,0),(.42,.225,0,0),(.58,.235,.005,0),(.68,.19,0,0),(.74,.09,0,0)],bl,2)
    blob([(.76,.06,0,-.01),(.80,.115,0,-.02),(.88,.165,.005,-.03),(.98,.185,.012,-.03),(1.08,.170,.02,-.03),(1.16,.115,.03,-.02),(1.20,.05,.04,-.02),(1.25,.055,.055,-.02),(1.285,.075,.075,-.02)],bl,7,.86,.035)
    m=MB()
    for z,R_ in((.28,.185),(1.205,.052)): m.tube([V(math.cos(a)*R_*1.02+(.04 if z>1 else 0),math.sin(a)*R_*(.76 if z<1 else .9),z+.012*math.sin(a*2)) for a in [2*math.pi*i/26 for i in range(27)]],lambda u:.013,6)
    # stitches: two crosses for the eyes, a seam that is almost a mouth
    ey=MB()
    for sx in(-1,1):
        c=V(.012+sx*.070,-.186,1.005+.006*sx)
        for d in(-1,1): ey.tube([c+V(-.032*d,.004,-.034),c+V(0,-.006,0),c+V(.032*d,.004,.034)],lambda u:.0065,5)
    ey.tube([V(-.075+.15*i/8+.012,-.168-.018*math.sin(i/8*math.pi),.895+.010*math.sin(i*1.9)) for i in range(9)],lambda u:.0045,5)
    for i in range(6): x=-.060+.026*i+.012; ey.tube([V(x,-.176-.014*math.sin((i+1)/7*math.pi),.880),V(x+.004,-.180-.014*math.sin((i+1)/7*math.pi),.915)],lambda u:.0035,5)
    ey.obj('ey',flat('thr',(.02,.014,.012),.8)); m.obj('rp',rp)
    # hands of straw tied to the stick, straw at the neck and out of a torn side
    for sx in(-1,1): tuft((sx*.60,.0,.625),(sx*1.0,-.25,-.10),150,.24,.26); mm=MB(); mm.tube([V(sx*.59,.03+math.cos(a)*.045,.625+math.sin(a)*.045) for a in [2*math.pi*i/12 for i in range(13)]],lambda u:.010,5); mm.obj('tw',rp)
    tuft((0,-.10,.74),(0,-.8,-.3),120,.13,.5); tuft((.17,-.12,.10),(.5,-1,-.4),90,.16,.35); tuft((0,0,-.13),(0,-.2,-1),170,.22,.34)
    if coat:       # the coat he gave away
        ct=cloth('coat',(.030,.062,.078),42.,.6); v=[];f=[]; n=50; R_=[(.74,.13),(.70,.235),(.58,.285),(.40,.285),(.20,.300),(-.02,.335),(-.24,.375),(-.34,.390)]
        for z,q in R_:
            for k in range(n+1): a=-math.pi/2+.10+k/n*(2*math.pi-.20); w_=q*(1+.05*math.sin(a*6+z*3)*(1.2-z)); v.append((math.cos(a)*w_,math.sin(a)*w_*.74,z+.02*math.sin(a*3)))
        for i in range(len(R_)-1):
            for k in range(n): b=i*(n+1)+k; f.append((b,b+1,b+n+2,b+n+1))
        o=mesh('ct',v,f,ct,True); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.022
        for sx in(-1,1): mm=MB(); mm.tube([V(sx*.14,.02,.66),V(sx*.30,.01,.66),V(sx*.44,.0,.635),V(sx*.56,.0,.615)],lambda u:.105-.022*u+.008*math.sin(u*14),16); mm.obj('sl',ct); mesh('lp',[(sx*.02,-.20,.72),(sx*.15,-.225,.66),(sx*.055,-.245,.46)],[(0,1,2)],ct)
        for i in range(5): o=blobm((.045,-.232-.012*i,.44-.145*i),.017,M('brass')); o.scale=(1,.5,1)
    # a red rag for a scarf
    mm=MB(); mm.tube([V(math.cos(a)*(.135+.01*math.sin(a*3)),-.02+math.sin(a)*.125,.772+.016*math.sin(a*2+1)) for a in [2*math.pi*i/26 for i in range(27)]],lambda u:.034+.006*math.sin(u*31),10); mm.tube([V(.09,-.14,.77),V(.13,-.20,.66),V(.12,-.215,.52),V(.155,-.21,.40)],lambda u:.032*(1-.2*u)+.004*math.sin(u*20),9); mm.obj('sc',rd)
@vol
def straw_b(): _straw(False); shotA('straw_b',7,-10,330,.05)
@vol
def straw_c(): _straw(True); shotA('straw_c',7,-10,330,.05)
@vol
def straw_p():
    m=MB(); m.tube([V(.0,.05,-.35),V(.012,.05,.2),V(-.008,.05,.72)],lambda u:.052+.006*math.sin(u*17),12); m.obj('p',M('bark')); r=R0(3); rk=lib('rock_moss_set_02'); g=lib('grass_medium_02')
    for i in range(9): a=r.random()*6.3; put(r.choice(rk),(math.cos(a)*.15,.05+math.sin(a)*.13,-.05),r.uniform(.05,.11),r.random()*360)
    for i in range(16): a=r.random()*6.3; put(r.choice(g),(math.cos(a)*.22,.05+math.sin(a)*.18,-.03),r.uniform(.5,1.0),r.random()*360)
    shotA('straw_p',12,0,300,box_=(-.45,.45,-.12,.85))
# ------------------------------------------------------------------ everything else keeps its model and gets a new eye: from above, turned, so its top and one flank show
#        elev yaw  ppm
AGAIN=dict(cart=(17,-24,150),fence=(19,0,150,.40),crate=(20,-26,190),barrels=(18,0,170),well=(15,-9,180),rubble=(20,-14,160),stairs_stone=(18,-22,170),lamppost=(12,-20,230),gate=(11,-20,170),gate_door=(9,-10,170),arch_street=(9,-20,150),
    balcony=(22,0,170,-.36),p_wood=(24,0,170,.36),p_brick=(24,0,170,.34),p_stone=(24,0,170,.30),p_stone_s=(24,0,190,.30),p_branch=(20,0,170,.2),grave_a=(18,-26,200),grave_c=(18,24,200),statue=(15,-22,200),altar=(20,0,190,.36),bellframe=(16,0,190,.40),
    tent=(14,-18,170),boat=(22,-22,170),pier=(24,0,150,.36),pillar=(14,-14,180),shrine=(14,-24,200),stump=(20,0,170),log=(18,-14,170),rocks_a=(18,0,200),rocks_b=(16,0,200),mirror_base=(18,-20,200),fir_a=(4,0,150),fir_b=(4,0,150),fir_c=(4,0,150),bush_a=(12,0,190),shrub=(14,0,190),fern=(20,0,190),tree_a=(4,0,170),tree_d=(4,0,160))
# big things that stand behind the road, drawn from the street like the houses: front plane, eye, picture (centre x, centre z, width, height), ppm
STREET=dict(chapel=(-4.0,(6.5,3.0),(-1.6,9.3,14.6,20.6),110),mill=(-3.0,(8.0,3.0),(.6,6.2,12.0,13.6),120),arch_street=(-.55,(-4.6,2.0),(.25,3.55,7.6,8.0),150),gate=(-.47,(-5.0,2.0),(.2,2.5,6.0,6.0),170))
import env2,env3
def skew(k):
    """depth becomes a slant to the side, so the front edge stays level under her feet"""
    bpy.context.view_layer.update(); S_=Matrix(((1,k,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1))); L=[(o,o.matrix_world.copy()) for o in bpy.data.objects if o.type=='MESH' and o.name in bpy.context.scene.objects]
    for o,mw in L: me=o.data.copy(); me.transform(S_@mw); o.data=me; o.parent=None
    for o,mw in L: o.matrix_world=Matrix.Identity(4)
    bpy.context.view_layer.update()
def again(n):
    el,yw,pp,*sk=AGAIN.get(n,(0,0,0)); F=env3.R3.get(n) or env2.R2.get(n) or env.REG[n]; done=[]
    def cap(name,c,w,h,ppm,elev=9,yaw=0,samples=18,kuwa=True):
        if name!=n or done: return
        done.append(1); kp=float(os.environ.get('KP','1'))
        if n in STREET: y0,ey,v,pq=STREET[n]; shot1p(n,(v[0],v[1]),v[2],v[3],int(pq*kp),ey,y0=y0,lit=True)
        else:
            if n=='well':      # the ridge lies over the two posts, so its slope is seen from the road
                for o in bpy.data.objects:
                    if o.name.startswith('roof'): o.rotation_euler=(0,0,math.radians(90)); o.scale=(1.0,1.0,1.0)
            if sk: skew(sk[0])
            shotA(n,el,yw,int(pp*kp))
    if n=='altar':      # a flame sits on its wick, it does not hang above it
        _b=env.blobm; env.blobm=lambda c,r,mat:(lambda o:(setattr(o,'scale',(.42,.42,1.0)),setattr(o,'location',(c[0],c[1],c[2]-.085)),o)[2])(_b(c,r,mat))
    old=[(m,m.__dict__['shot']) for m in(env,env2,env3)]
    for m in(env,env2,env3): m.shot=cap
    try: F()
    finally:
        for m,o in old: m.shot=o
# ------------------------------------------------------------------ the ground behind the road: seven metres of it, running back. It repeats every 12.8 m
P_=12.8
def ground3(name,mat,seed,amp,sc,deep=7.0,elev=12.0,ppm=150,rut=0.0,tone=1.45):
    nz=lambda x,b,k:noise.noise(V(math.cos(2*math.pi*x/P_)*2.0*k,math.sin(2*math.pi*x/P_)*2.0*k,b)); nx=170; ny=40; v=[];f=[]
    hz=lambda x,y:(nz(x,y*.55+seed,1)*amp+nz(x,y*1.6+seed+9,3)*amp*.45+nz(x,y*4+seed+3,7)*amp*.12)*min(1,.35+y*.5)-rut*math.exp(-((y-1.3-.25*nz(x,3,1))/.16)**2)-rut*math.exp(-((y-2.7-.25*nz(x,3,1))/.16)**2)
    for i in range(nx*3+1):
        x=-1.5*P_+3*P_*i/(nx*3)
        for j in range(ny+1): y=-.25+(deep+.25)*(j/ny)**1.15; v.append((x,y,hz(x,y)))
    for i in range(nx*3):
        for j in range(ny): a=i*(ny+1)+j; f.append((a,a+ny+1,a+ny+2,a+1))
    mesh(name,v,f,mat,True); rnd=R0(seed); sc(rnd,hz)
    for x in [x for x in bpy.data.objects if x.get('sc')]:
        for dx in(-P_,P_): c=x.copy(); c.location.x+=dx; c['sc']=0; bpy.context.collection.objects.link(c)
    e=math.radians(elev); shotA(name,elev,0,ppm,box_=(-P_/2,P_/2,-.10,deep*math.sin(e)+.55),tone=tone)
def many(rnd,hz,L,n,y0,y1,s0,s1,sink=.04,tilt=0,pw=1.0):
    for i in range(n): x=rnd.uniform(-P_/2,P_/2); y=y0+(y1-y0)*rnd.random()**pw; put(rnd.choice(L),(x,y,hz(x,y)-sink),s0+(s1-s0)*rnd.random()**1.7,rnd.random()*360,rnd.uniform(-tilt,tilt))
def leaves(rnd,hz,n,y1,mat):
    v=[];f=[]
    for i in range(n):
        x=rnd.uniform(-P_/2,P_/2); y=rnd.uniform(-.2,y1); s=rnd.uniform(.03,.07); a=rnd.random()*6.3; z=hz(x,y)+rnd.uniform(.01,.04); b=len(v)
        for px,py in((-1,0),(-.2,.55),(1,0),(-.2,-.55)): v.append((x+(px*math.cos(a)-py*math.sin(a))*s,y+(px*math.sin(a)+py*math.cos(a))*s,z+rnd.uniform(-.01,.02)))
        f.append((b,b+1,b+2,b+3))
    for dx in(-P_,0,P_): mesh('lv',[(q[0]+dx,q[1],q[2]) for q in v],f,mat)
@vol
def g_yard():
    def sc(r,hz):
        g=lib('grass_medium_02')+lib('grass_medium_01'); k=lib('rock_moss_set_02')+lib('rock_moss_set_01'); fe=lib('fern_02'); br=lib('dry_branches_medium_01'); st=island(M('stone2'),.5,1.4); P=Pile(st,.03,2)
        for i in range(70): x=r.uniform(-P_/2,P_/2); y=abs(r.gauss(0,.8)); P.box((x,y,hz(x,y)-.02),(r.uniform(.14,.42),r.uniform(.14,.34),r.uniform(.08,.2)),(r.uniform(-9,9),r.uniform(-9,9),r.random()*90))   # cobbles that wandered off the road
        o=P.done('cob'); o['sc']=1
        many(r,hz,k,34,.3,6.6,.08,.46,.08,30); many(r,hz,g,900,-.1,6.9,.9,2.4); many(r,hz,g,700,2.6,6.9,1.2,2.9); many(r,hz,fe,16,1.6,6.5,.6,1.3); many(r,hz,br,5,.6,5,.5,.9,.0); leaves(r,hz,900,6.5,island(flat('leaf',(.115,.060,.030),.8),.35,1.7))
    ground3('g_yard',M('dirt'),21,.16,sc,rut=.05)
@vol
def g_wild():
    def sc(r,hz):
        g=lib('grass_medium_02')+lib('grass_medium_01'); k=lib('rock_moss_set_02')+lib('rock_moss_set_01'); fe=lib('fern_02'); br=lib('dry_branches_medium_01'); pr=[]
        for q in range(7):
            m=MB(); x=r.uniform(-6,6); y=r.uniform(.6,5.5); d=V(r.choice([-1,1]),r.uniform(-.4,.3),0); pts=[V(x,y,hz(x,y)+.10)]
            for i in range(16): d=(d+V(r.uniform(-.1,.1),r.uniform(-.25,.25),0)).normalized(); z=pts[-1]+d*.17; pts.append(V(z.x,z.y,hz(z.x,z.y)+.05*math.sin(i*.9)+.02))
            m.tube(pts,lambda t:.10*(1-t)**.7+.012,9); o=m.obj('rt',M('bark')); o['sc']=1
        many(r,hz,k,42,.2,6.8,.08,.60,.10,30); many(r,hz,g,1700,-.1,6.9,1.0,3.0); many(r,hz,fe,46,.4,6.8,.7,1.6); many(r,hz,br,16,.3,6,.6,1.2,.0); leaves(r,hz,1500,6.8,island(flat('leaf',(.105,.062,.032),.8),.35,1.7))
    ground3('g_wild',M('dirt'),33,.30,sc)
@vol
def g_snow():
    def sc(r,hz):
        k=lib('rock_moss_set_02'); g=lib('grass_medium_02'); br=lib('dry_branches_medium_01'); many(r,hz,k,34,.2,6.8,.12,.8,.10,30); many(r,hz,g,150,-.1,6.5,.6,1.4,.06); many(r,hz,br,12,.3,6,.6,1.1,.02)
    ground3('g_snow',M('snow'),45,.26,sc)
# ------------------------------------------------------------------ churchyard, yards and the roof of the Red House
def course(P,x0,x1,z0,z1,y0,y1,rnd,h=(.18,.30),w=(.24,.66),miss=0.,wob=.03,per=None):
    """a wall laid stone by stone, both faces"""
    z=z0
    while z<z1-.05:
        hh=min(rnd.uniform(*h),z1-z); x=x0
        while x<x1-.02:
            ww=min(rnd.uniform(*w),x1-x)
            if ww<.12: break
            if rnd.random()>=miss*(1 if z>z0+(z1-z0)*.55 else .15): P.box((x+ww/2,(y0+y1)/2+rnd.uniform(-wob,wob),z+hh/2),(ww-.018,abs(y1-y0)+rnd.uniform(0,wob),hh-.016),(rnd.uniform(-1.5,1.5),rnd.uniform(-1.4,1.4),rnd.uniform(-1.5,1.5)))
            x+=ww
        z+=hh
@vol
def wall_low():
    r=R0(12); st=island(M('stone'),.5,1.4); P=Pile(st,.028,2); course(P,-3.2,3.2,-.1,1.05,-.24,.24,r,miss=.16)
    for i in range(14):
        if r.random()<.78: P.box((-3.0+i*.46,0,1.12+r.uniform(-.03,.02)),(.45,.66,.15),(r.uniform(-4,4),r.uniform(-4,4),r.uniform(-4,4)))
    for i in range(16): P.box((r.uniform(-3.1,3.1),r.uniform(-.75,-.35),.05),(r.uniform(.12,.4),r.uniform(.12,.3),r.uniform(.1,.24)),(r.uniform(-30,30),r.uniform(-30,30),r.random()*90))
    P.done(); ivy(R0(3),-2.6,-.6,1.2,-.26,520); ivy(R0(4),1.4,2.9,1.3,-.26,420); g=lib('grass_medium_02')+lib('grass_medium_01'); f=lib('fern_02')
    for i in range(90): put(r.choice(g),(r.uniform(-3.2,3.2),r.uniform(-.8,-.25),-.04),r.uniform(.9,2.0),r.random()*360)
    for i in range(5): put(r.choice(f),(r.uniform(-3,3),r.uniform(-.7,-.35),-.03),r.uniform(.6,1.1),r.random()*360)
    skew(.36); shotA('wall_low',18,0,180)
@vol
def fence_iron():
    r=R0(8); ir=pbr('rock_boulder_cracked',1.6,(.40,.26,.20),.34,.7,.8,name='rust') ; P=Pile(ir,.0); st=island(M('stone'),.6,1.3); Q=Pile(st,.02,2)
    for i in range(27):
        if i in(9,10,19): continue
        x=-2.45+i*.188; t=r.uniform(-1.5,1.5)+(9 if i==11 else 0); h=1.45+.10*math.sin(i*1.05)**2; P.box((x,0,h/2+.08),(.026,.026,h),(r.uniform(-1,1),t,45)); P.box((x+math.sin(math.radians(t))*h/2,0,h+.16),(.055,.055,.17),(0,t,45),.05)
    for z in(.32,1.18): P.box((-.85,.0,z),(3.35,.05,.045),(0,.7,0)); P.box((1.75,.0,z+(-.05 if z>1 else 0)),(1.5,.05,.045),(0,-2.2,0))
    for x in(-2.62,0.92,2.62): Q.box((x,0,.14),(.42,.42,.34),(0,0,r.uniform(-3,3))); Q.box((x,0,.86),(.30,.30,1.2),(0,r.uniform(-1.4,1.4),0)); Q.box((x,0,1.50),(.42,.42,.12)); Q.box((x,0,1.66),(.26,.26,.22),(0,0,0),.4)
    P.done(); Q.done(); ivy(R0(2),-2.7,-2.2,1.5,-.1,230); g=lib('grass_medium_02')
    for i in range(46): put(r.choice(g),(r.uniform(-2.7,2.7),r.uniform(-.25,.2),-.04),r.uniform(.8,1.7),r.random()*360)
    skew(.40); shotA('fence_iron',16,0,200)
@vol
def tomb():
    r=R0(5); st=island(M('stone2'),.6,1.3); s2=island(M('stone'),.6,1.3); W_,D,H=3.0,3.4,2.7; P=Pile(st,.02,2)
    course(P,-W_/2,-.62,.45,H,0,.4,r,wob=.012); course(P,.62,W_/2,.45,H,0,.4,r,wob=.012); course(P,-.62,.62,2.25,H,0,.4,r,wob=.012)
    for sx in(-1,1):
        for z in range(10): 
            y=.4
            while y<D: w=r.uniform(.4,.8); P.box((sx*(W_/2-.2),y+w/2,.45+z*.225+.11),(.4+r.uniform(-.01,.02),w-.015,.21)); y+=w
    for i in range(3): P.box((0,-.25-.30*i+.1,.38-.15*i),(W_+.5+.2*i,.7+.1*i,.16),(0,r.uniform(-.4,.4),0))
    box((0,D/2,1.5),(W_-.7,D-.5,2.4),M('dark'),bevel=0); box((0,D/2,.22),(W_+.35,D+.3,.46),s2,bevel=.03)
    P.box((0,-.02,H+.10),(W_+.42,.62,.20)); P.box((0,D/2,H+.06),(W_+.36,D+.3,.12)); P.done()
    mesh('ped',[(-W_/2-.2,-.22,H+.2),(W_/2+.2,-.22,H+.2),(0,-.22,H+1.25),(-W_/2-.2,.25,H+.2),(W_/2+.2,.25,H+.2),(0,.25,H+1.25)],[(0,1,2),(4,3,5),(0,2,5,3),(1,4,5,2)],s2)
    sm=island(M('slate'),.55,1.4)
    for sx in(-1,1): slates(sx*(W_/2+.32),H+.10,sx*.02,H+1.2,.1,D+.2,sm,r)
    for sx in(-1,1): lathe2([(.17,0),(.19,.06),(.13,.12),(.125,1.72),(.18,1.82),(.20,1.9),(.0,1.9)],s2,20,(sx*.92,-.12,.46))
    I=Pile(M('iron'),.0)
    for i in range(9): I.box((-.52+.13*i,.12,1.32),(.026,.026,1.8))
    for z in(.7,1.4,2.0): I.box((0,.12,z),(1.2,.03,.05))
    I.done(); m=MB(); m.tube([V(math.cos(q)*.17,-.27,H+.62+math.sin(q)*.17) for q in [math.radians(-210+i*240/16) for i in range(17)]],lambda u:.045*math.sin(max(.06,min(.94,u))*math.pi)+.006,8); m.obj('mo',M('brass')); ivy(R0(9),-1.5,-.7,2.6,-.02,520); ivy(R0(10),.3,D,2.4,0,700,side=-W_/2)
    g=lib('grass_medium_02')
    for i in range(50): put(r.choice(g),(r.uniform(-2,2),r.uniform(-1.05,-.7),-.04),r.uniform(.8,1.7),r.random()*360)
    shot1p('tomb',(-.35,2.0),5.6,4.8,180,(-5.5,2.2),lit=False)
@vol
def woodpile():
    r=R0(6); en=island(pbr('jolcham_oak_bark_01',1.1,(.80,.66,.52),1.0,.6,1.2,name='cutw'),.7,1.3); bk=island(M('bark'),.6,1.3); m=MB(); e=[]
    for row in range(6):
        for i in range(13-row%2):
            R_=r.uniform(.085,.125); x=-1.45+i*.235+(row%2)*.118; z=.12+row*.205; L=r.uniform(.78,.95); y=r.uniform(-.05,.05); mm=MB(); mm.tube([V(x,y,z),V(x+r.uniform(-.02,.02),y+L,z)],lambda u:R_,9); mm.obj('lg',bk); mesh('en',[(x+math.cos(q)*R_*.98,y-.004,z+math.sin(q)*R_*.98) for q in [2*math.pi*k/12 for k in range(12)]],[tuple(range(12))],en)
    P=Pile(island(M('wood'),.7,1.2),.01)
    for sx in(-1,1): P.box((sx*1.66,.15,.75),(.12,.12,1.6),(0,sx*3,0)); P.box((sx*1.66,.85,.85),(.12,.12,1.8),(0,sx*3,0))
    P.done(); sl=Pile(island(M('planks'),.6,1.2),.006)
    for i in range(12): sl.box((-1.85+i*.335,.42,1.63+r.uniform(-.01,.01)),(.325,1.35,.035),(12,0,r.uniform(-1.5,1.5)))
    sl.done(); skew(.36); shotA('woodpile',18,0,180)
@vol
def battle():
    r=R0(14); st=island(M('stone2'),.5,1.35); P=Pile(st,.022,2); h=P_/2
    course(P,-h,h,-1.6,.72,0,.55,r,wob=.02); P.box((0,.27,.78),(P_,.74,.14))
    n=9
    for i in range(n):
        x=-h+P_*(i+.5)/n; q=[1,1,.45,1,1,0,1,.7,1][i]
        if q>0: course(P,x-.46,x+.46,.85,.85+1.15*q,0,.55,r,wob=.02,miss=.3 if q<1 else 0); 
        if q==1: P.box((x,.27,2.06),(1.10,.78,.13),(0,r.uniform(-.6,.6),0))
    P.done(); s2=Pile(M('iron'),0)
    for i in range(n): x=-h+P_*i/n; s2.box((x,.27,1.1),(.03,.03,.7)); 
    s2.done(); ivy(R0(7),-4.5,-2.5,1.6,-.02,500); ivy(R0(8),2.2,3.6,1.9,-.02,420)
    shotA('battle',12,0,150,box_=(-h,h,-1.2,2.35))
def cone(r_,mat,x,y,z0,R_,H_,rows,seg=20,over=.25):
    P=Pile(mat,0)
    for k in range(rows):
        t=k/rows; q=(R_+over)*(1-t)**.94+.03; z=z0+H_*t; m=max(5,int(seg*(q/(R_+over))**.8+4))
        for i in range(m): a=2*math.pi*(i+.5*(k%2))/m; P.box((x+math.cos(a)*q,y+math.sin(a)*q,z+H_/rows*.5),(.035,2*math.pi*q/m*.98,H_/rows*1.55),(0,-math.degrees(math.atan2(R_+over,H_))+r_.uniform(-2,2),math.degrees(a)))
    P.done(); m=MB(); m.tube([V(x,y,z0+H_*.96),V(x+.02,y,z0+H_+1.1)],lambda u:.05*(1-u)+.012,7); m.obj('ro',M('iron'))
def redwin(x,y,z,w,h):
    g=flat('E_red',(.6,.05,.04),.5,(1.0,.13,.07),2.2); A=arch_pts(w,h); mesh('rw',[(x+a,y,z+b) for a,b in A],[tuple(range(len(A)))],g); arch_frame(w,h,y-.05,z,M('stone'),.09,x=x); I=Pile(M('iron'),0); I.box((x,y-.02,z+h*.7),(.04,.03,h*1.5)); I.box((x,y-.02,z+h*.45),(w,.03,.04)); I.done()
@vol
def spire_a():
    r=R0(15); st=island(M('stone2'),.55,1.3); P=Pile(st,.02,2); W_=3.6
    course(P,-W_/2,W_/2,-3.0,5.2,0,.5,r,h=(.24,.36),w=(.34,.8),wob=.015)
    z=-3.0
    while z<5.2:
        y=.3
        while y<W_: w=r.uniform(.4,.85); P.box((-W_/2+.24,y+w/2,z+.15),(.5,w-.02,.285)); y+=w
        z+=.30
    for z in(1.0,5.2): P.box((0,W_/2-.05,z),(W_+.5,W_+.5,.26))
    for i in range(7): P.box((-W_/2+W_*(i+.5)/7,-.18,5.0),(.26,.4,.34)); P.box((-W_/2-.18,W_*(i+.5)/7,5.0),(.4,.26,.34))
    for sx in(-1,1): P.box((sx*(W_/2-.1),-.12,-.6),(.7,.6,4.6))
    P.done(); box((0,W_/2,1.0),(W_-.4,W_-.4,8.2),M('dark'),bevel=0); redwin(0,-.02,2.0,.85,1.2); redwin(-.0,-.02,-1.9,.55,.9); r2=island(M('slate2'),.5,1.4); cone(r,r2,0,W_/2,5.3,W_/2*1.06,6.6,30,26); shot1p('spire_a',(-.4,4.6),6.6,15.6,120,(-8,1.0),lit=True)
@vol
def spire_b():
    r=R0(16); sm=island(M('slate'),.5,1.45); st=island(M('stone'),.55,1.3); W_=8.4; D=4.4; P=Pile(st,.022,2); course(P,-W_/2,W_/2,-2.4,1.0,0,.5,r,h=(.24,.34),w=(.34,.8)); P.box((0,.1,1.05),(W_+.4,.9,.2)); P.done(); box((0,D/2,-.6),(W_-.1,D-.2,3.2),M('dark'),bevel=0)
    # the long slope faces us
    dx=1.0; L=(1.05,.0-.35); n=0; Q=Pile(sm,0); H_=4.6; nr=30; nc=34
    for k in range(nr):
        t=(k+.5)/nr
        for c in range(nc+1):
            if r.random()<.02: continue
            x=-W_/2-.2+(W_+.4)*(c+(.5 if k%2 else 0))/nc; sg=-.14*math.sin(math.pi*t)-.10*math.sin(math.pi*c/nc)*t
            if x>W_/2+.2: continue
            Q.box((x,-.35+t*D*.72,1.1+t*H_+sg),((W_+.4)/nc-.012,.03,H_/nr*1.75),(-math.degrees(math.atan2(D*.72,H_))+r.uniform(-1.6,1.6),r.uniform(-2,2),0))
    Q.done(); mesh('un',[(-W_/2,-.25,1.0),(W_/2,-.25,1.0),(W_/2,D*.72,1.0+H_-.06),(-W_/2,D*.72,1.0+H_-.06)],[(0,1,2,3)],flat('under',(.03,.026,.028),.9)); B=Pile(island(M('wood')),.012)
    for x in(-2.4,1.7):     # dormers
        z=2.35; y=.30; pl=M('plaster'); box((x,y+.75,z+.55),(1.15,1.5,1.1),pl,bevel=0)
        for s in(-1,1): slates(x+s*.82,z+1.02,x+s*.02,z+1.85,y-.28,y+2.0,sm,r); B.box((x+s*.52,y-.03,z+.5),(.12,.10,1.15)); B.box((x+s*.40,y-.22,z+1.42),(.09,.08,1.15),(0,-s*45,0))
        mesh('dg',[(x-.6,y-.02,z+1.05),(x+.6,y-.02,z+1.05),(x,y-.02,z+1.75)],[(0,1,2)],pl); g=flat('E_red',(.6,.05,.04),.5,(1.0,.13,.07),2.2); box((x,y-.03,z+.55),(.62,.04,.85),g if x<0 else M('dark'),bevel=0); B.box((x,y-.06,z+.55),(.05,.05,.9)); B.box((x,y-.06,z+.62),(.66,.05,.05)); B.box((x,y-.08,z+.06),(1.2,.2,.09))
    B.done(); C=Pile(st,.02,2)
    for hx,ht in((-.2,7.4),(3.4,6.6)):
        z=3.2; i=0
        while z<ht:
            for q in range(4): s=(q+i)%2; C.box((hx+[-.34,.34,0,0][q],2.6+[0,0,-.34,.34][q],z),((.26,.94-.26*s,.21) if q<2 else (.68+.26*s,.26,.21)),(0,0,r.uniform(-1,1)))
            z+=.22; i+=1
        C.box((hx,2.6,ht+.03),(1.2,1.2,.14))
        for q in(-.22,.22): lathe2([(.12,0),(.14,.05),(.11,.5),(.14,.55),(.11,.55),(.1,.1)],flat('pot2',(.16,.075,.05),.8),14,(hx+q,2.6,ht+.1))
    C.done(); shot1p('spire_b',(.2,2.9),9.8,10.6,120,(5.5,1.6),lit=True)
def laid(P,x0,x1,z0,z1,y,th,rnd,skip=lambda x,z:False,h=(.24,.36),w=(.34,.78),wob=.014,side=None,inn=None):
    """like course(), but stones that would lie in an opening (or outside a gable) are cut or left out. side: a wall that runs back, x is fixed"""
    z=z0
    while z<z1-.04:
        hh=min(rnd.uniform(*h),z1-z); x=x0
        while x<x1-.02:
            ww=min(rnd.uniform(*w),x1-x); n=4; L=[not skip(x+ww*(i+.5)/n,z+hh/2) for i in range(n)]; i=0
            while i<n:
                if L[i]:
                    j=i
                    while j<n and L[j]: j+=1
                    a,b=x+ww*i/n,x+ww*j/n; o=rnd.uniform(-wob,wob)
                    if side is None: P.box(((a+b)/2,y+th/2+o,z+hh/2),(b-a-.016,th,hh-.015),(rnd.uniform(-.8,.8),rnd.uniform(-.7,.7),rnd.uniform(-.8,.8)))
                    else: P.box((side+(inn or -math.copysign(1,side))*th/2+o,y+(a+b)/2,z+hh/2),(th,b-a-.016,hh-.015),(rnd.uniform(-.8,.8),rnd.uniform(-.7,.7),rnd.uniform(-.8,.8)))
                    i=j
                else: i+=1
            x+=ww
        z+=hh
def inarch(x,z,cx,w,h,z0):
    """inside a pointed arch: w wide, h to the spring of the curve"""
    x=abs(x-cx); z-=z0
    if z<0 or x>w/2: return False
    return z<h or math.hypot(x+w/2,z-h)<w
@vol
def chapel():
    r=R0(31); st=island(M('stone'),.55,1.32); s2=island(M('stone2'),.6,1.3); sm=island(M('slate'),.5,1.45); W_,D,H,GH=7.0,8.0,6.4,4.6; gl=M('glowc'); dk=M('dark')
    hole=lambda x,z: inarch(x,z,0,2.0,2.1,-.3) or math.hypot(x,z-7.0)<1.22 or inarch(x,z,-2.3,.62,1.5,3.3) or inarch(x,z,2.3,.62,1.5,3.3) or (z>H and abs(x)>(W_/2+.12)*(1-(z-H)/GH))
    P=Pile(st,.018,2); laid(P,-W_/2,W_/2,-.3,H+GH,0,.5,r,hole); laid(P,.5,D,-.3,H,0,.5,r,lambda y,z:any(inarch(y,z,c,.8,1.7,2.0) for c in(2.2,4.6,6.9)),side=W_/2)
    for sx in(-1,1):
        for y0,top,ww in((-1.05,3.1,1.05),(-.62,5.4,.85)): laid(P,sx*(W_/2-.05)-ww/2,sx*(W_/2-.05)+ww/2,-.3,top,y0,-y0+.05,r); P.box((sx*(W_/2-.05),y0/2-.05,top+.05),(ww+.14,-y0+.24,.14),(24,0,0))
        P.box((sx*(W_/2-.05),-.05,6.25),(.72,.72,1.7)); P.box((sx*(W_/2-.05),-.05,7.15),(.9,.9,.16)); mesh('pin',[(sx*(W_/2-.05)+a*.34,-.05+b*.34,7.22) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]+[(sx*(W_/2-.05),-.05,9.1)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],st)
    for c in(3.4,5.8): laid(P,-.4,.4,-.3,4.6,0,.9,r) if False else P.box((W_/2+.35,c,2.0),(.8,.7,4.6)); 
    # coping on the gable, broken on one side
    for sx in(-1,1):
        n=13
        for i in range(n):
            if sx>0 and i in(9,10): continue
            t=(i+.5)/n; P.box((sx*(W_/2+.10)*(1-t),.12,H+GH*t+.12),(math.hypot(W_/2,GH)/n*.98,.86,.18),(0,sx*math.degrees(math.atan2(GH,W_/2))+r.uniform(-1.5,1.5),0))
    P.box((0,.12,H+GH+.35),(.16,.16,1.0)); P.box((0,.12,H+GH+.55),(.62,.15,.15),(0,6,0)); P.done('front')
    for i in range(5): arch_frame(2.0+i*.30,2.1+i*.05,.42-i*.13,-.3,st if i%2 else s2,.10)
    arch_frame(1.98,2.1,.12,-.3,s2,.17); box((0,3.3,2.0),(W_-1.1,3.4,4.6),dk,bevel=0); box((0,.62,7.0),(2.7,.04,2.7),gl,bevel=0)
    for sx in(-1,1): box((sx*2.3,.36,4.5),(.8,.04,2.6),gl,bevel=0); arch_frame(.66,1.5,-.03,3.3,s2,.075,x=sx*2.3); I=Pile(M('iron'),0); [I.box((sx*2.3,.32,3.4+.3*k),(.62,.02,.022)) for k in range(8)]; I.box((sx*2.3,.32,4.4),(.022,.02,2.2)); I.done()
    for R_,t,y in((1.30,.13,-.05),(1.12,.06,.10),(.36,.06,.14)): m=MB(); m.tube([V(math.cos(a)*R_,y,7.0+math.sin(a)*R_) for a in [2*math.pi*i/44 for i in range(45)]],lambda u:t,9); m.obj('ro',s2)
    for i in range(8):
        a=2*math.pi*(i+.5)/8; m=MB(); m.tube([V(math.cos(a)*.36,.14,7+math.sin(a)*.36),V(math.cos(a)*1.12,.14,7+math.sin(a)*1.12)],lambda u:.045,7); m.obj('sp',s2); b=2*math.pi*i/8; m=MB(); m.tube([V(math.cos(b)*.82+math.cos(q)*.24,.16,7+math.sin(b)*.82+math.sin(q)*.24) for q in [2*math.pi*k/16 for k in range(17)]],lambda u:.028,6); m.obj('fo',s2)
    # two leaves of oak, one of them not quite shut
    d_=Pile(island(M('planks'),.5,1.2),.008); I=Pile(M('iron'),.0)
    for sx,an in((-1,0),(1,34)):
        for i in range(5):
            q=(i+.5)*.19; x=sx*(.98-q*math.cos(math.radians(an))); y=.52+q*math.sin(math.radians(an)); h=2.35+.75*(1-(1-abs(.98-q)/1.0)**0)*0+(math.sqrt(max(0,4-(abs(.98-q)+1)**2))-0)*.98; d_.box((x,y,-.3+h/2),(.183,.07,h),(0,0,sx*an))
        for z in(.4,1.9): I.box((sx*(.98-.44*math.cos(math.radians(an))),.47+.44*math.sin(math.radians(an))*.9,z),(.80,.02,.08),(0,0,sx*an))
    d_.done(); I.done(); Q=Pile(s2,.025,2)
    for i in range(4): Q.box((r.uniform(-.04,.04),-.55-.34*i,-.28-.14*i+.05),(3.0+.5*i,.66,.17),(0,r.uniform(-.4,.4),r.uniform(-.6,.6)))
    Q.done(); slates(W_/2+.35,H-.38,.03,H+GH,.35,D+.3,sm,r); slates(-W_/2-.35,H-.38,-.03,H+GH,.35,D+.3,sm,r)
    # the tower stands a little behind and has lost a corner
    tx,ty,T_,TH_=-W_/2-1.45,1.7,3.0,12.6; T=Pile(st,.018,2); top=lambda x,z: z>11.2 and (x-(tx+T_/2))>-1.1-(12.6-z)*-.0 and r.random()<.75 and z>11.2+max(0,(tx+T_/2-x))*.9
    laid(T,tx-T_/2,tx+T_/2,-.3,TH_,ty,.45,r,lambda x,z: inarch(x,z,tx,1.25,1.5,8.9) or inarch(x,z,tx,.5,1.2,5.0) or top(x,z)); laid(T,.45,T_,-.3,TH_-.6,ty,.45,r,lambda y,z:inarch(y,z,T_/2+.2,1.1,1.5,8.9),side=tx+T_/2,inn=-1)
    for q in T.v[-0:]: pass
    for z in(4.1,8.2,11.0): T.box((tx,ty+T_/2-.1,z),(T_+.34,T_+.4,.22))
    T.done('tower'); box((tx,ty+T_/2+.1,4.2),(T_-.95,T_-.9,8.6),dk,bevel=0); box((tx,ty+T_+.0,9.8),(T_-.3,.2,3.4),dk,bevel=0); arch_frame(1.28,1.5,ty-.05,8.9,s2,.11,x=tx); arch_frame(.52,1.2,ty-.03,5.0,s2,.07,x=tx); b=lathe2([(0,.62),(.12,.6),(.2,.5),(.24,.25),(.34,.05),(.42,0)],M('bronze')); b.location=(tx,ty+.9,9.35); b.scale=(1.3,1.3,1.5); W2=Pile(island(M('wood')),.01); W2.box((tx,ty+.9,10.45),(2.4,.2,.2)); W2.done()
    c=[(tx-1.75,ty-.3),(tx+1.75,ty-.3),(tx+1.75,ty+T_+.2),(tx-1.75,ty+T_+.2)]; ap=(tx+.18,ty+T_/2,18.4); K=Pile(sm,0)
    for f in range(4):
        (ax,ay),(bx,by)=c[f],c[(f+1)%4]; nr=30; nm_=V(by-ay,-(bx-ax),0).normalized()
        for k in range(nr):
            t=(k+.3)/nr; L=math.hypot(bx-ax,by-ay)*(1-t); nc=max(1,int(L/.27)); 
            for i in range(nc):
                if r.random()<.03: continue
                u=(i+.5)/nc; px=(ax+(bx-ax)*u)*(1-t)+ap[0]*t; py=(ay+(by-ay)*u)*(1-t)+ap[1]*t; pz=TH_+(ap[2]-TH_)*t; sl=math.degrees(math.atan2(ap[2]-TH_,1.85)); K.box((px+nm_.x*.03,py+nm_.y*.03,pz),(L/nc-.012,.03,(ap[2]-TH_)/nr*1.6),(-(90-sl)*1.0+r.uniform(-1.5,1.5),0,math.degrees(math.atan2(by-ay,bx-ax))))
    K.done('spire'); mesh('sp',[(x,y,TH_-.02) for x,y in c]+[ap],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],flat('under',(.03,.026,.028),.9)); m=MB(); m.tube([V(*ap),V(ap[0]+.05,ap[1],ap[2]+1.2)],lambda u:.045,7); m.tube([V(ap[0]-.32,ap[1],ap[2]+.85),V(ap[0]+.38,ap[1],ap[2]+.92)],lambda u:.04,7); m.obj('cr',M('iron'))
    ivy(R0(3),2.5,3.6,5.6,-1.0,900); ivy(R0(4),tx-1.4,tx+.4,8.0,ty,1500); ivy(R0(5),-3.4,-2.6,3.6,-1.05,420); rk=lib('rock_moss_set_02'); g=lib('grass_medium_02')+lib('grass_medium_01')
    for i in range(26): x=r.uniform(-6.6,4.4); (put(r.choice(rk),(x,-1.25-r.random()*.6 if x>-3.8 else ty-.5-r.random()*.6,-.42),r.uniform(.12,.42),r.random()*360) if abs(x)>1.8 else None)
    for i in range(150): x=r.uniform(-6.8,4.6); (put(r.choice(g),(x,-1.35-r.random()*.5 if x>-3.8 else ty-.4-r.random()*1.2,-.40),r.uniform(.8,2.0),r.random()*360) if abs(x)>1.7 else None)
    shot1p('chapel',(-1.75,9.35),14.9,20.9,110,(6.5,3.0),lit=True)
@vol
def gate():
    r=R0(9); st=island(M('stone'),.55,1.35); P=Pile(st,.022,2)
    for sx in(-1,1):
        z=-.1
        while z<3.95:
            h=min(r.uniform(.24,.36),3.95-z); k=int(r.random()*2)
            for a,b in(((-.5,.0),(.0,.5)) if k else ((-.5,-.16),(-.16,.5))): P.box((sx*2.0+(a+b)/2,.02+r.uniform(-.012,.012),z+h/2),(b-a-.016,.98,h-.015),(r.uniform(-.6,.6),r.uniform(-.6,.6),r.uniform(-1.2,1.2)))
            z+=h
        P.box((sx*2.0,.02,.12),(1.24,1.24,.42)); P.box((sx*2.0,.02,4.02),(1.16,1.16,.14)); P.box((sx*2.0,.02,4.14),(1.32,1.32,.13)); P.box((sx*2.0,.02,4.30),(1.0,1.0,.22),(0,0,0),.72)
        # the wall it once belonged to
        z=-.1
        while z<2.3:
            h=r.uniform(.22,.32); x=.5; e=.5+max(.25,1.15-.34*z+r.uniform(-.2,.2))
            while x<e: w=min(r.uniform(.26,.6),e-x+.1); P.box((sx*(2.0+x+w/2),.05,z+h/2),(w-.016,.62,h-.015),(r.uniform(-1,1),r.uniform(-1,1),r.uniform(-1.5,1.5))); x+=w
            z+=h
        m=MB(); m.tube([V(sx*2.0+math.cos(a)*.30,.02,4.86+math.sin(a)*.30) for a in [math.radians(-230+i*280/22) for i in range(23)]],lambda u:.085*math.sin(max(.05,min(.95,u))*math.pi)+.008,10); m.obj('mo',flat('E_moon',(.62,.68,.80),.45,(.5,.7,1),.9)); m=MB(); m.tube([V(sx*2.0,.02,4.36),V(sx*2.0,.02,4.62)],lambda u:.05,8); m.obj('sm',M('iron'))
    P.done(); m=MB(); ir=M('iron')
    for dz,t in((0,.035),(.26,.024)): m.tube([V(x,.02,3.72+dz+.72*math.cos(x/1.52*math.pi/2)) for x in [-1.52+3.04*i/24 for i in range(25)]],lambda u:t,7)
    for i in range(7): x=-1.2+.4*i; z=3.72+.72*math.cos(x/1.52*math.pi/2); m.tube([V(x+math.cos(a)*.11,.02,z+.13+math.sin(a)*.11) for a in [2*math.pi*k/14 for k in range(15)]],lambda u:.014,6)
    m.obj('ov',ir); ivy(R0(2),-3.3,-1.6,3.4,-.5,900); ivy(R0(12),2.2,3.3,2.2,-.34,380); g=lib('grass_medium_02')+lib('grass_medium_01'); rk=lib('rock_moss_set_02')
    for i in range(60): x=r.choice([-1,1])*r.uniform(1.4,3.6); put(r.choice(g),(x,r.uniform(-.95,-.6),-.06),r.uniform(.8,1.8),r.random()*360)
    for i in range(9): put(r.choice(rk),(r.choice([-1,1])*r.uniform(1.7,3.6),r.uniform(-.9,-.6),-.06),r.uniform(.12,.3),r.random()*360)
    shot1p('gate',(.05,2.55),8.0,5.9,170,(-5.0,2.0),y0=-.5,lit=True)
@vol
def tent():
    r=R0(4); fa=pbr('quatrefoil_jacquard_fabric',.8,(.20,.13,.27),.62,.75,1.2); inn=flat('E_in',(.40,.20,.10),.8,(1.0,.42,.14),1.1); wd=island(M('wood')); H=3.5; nr,na=26,96
    op=lambda z: .62*max(0.,1-(z/2.05))**.8 if z<2.05 else 0.
    def R_(t): return 2.25*(1-t)**.82+.10
    v=[];f=[]
    for i in range(nr+1):
        t=i/nr; z=t*H; a0=-math.pi/2+op(z); a1=1.5*math.pi-op(z)
        for k in range(na+1):
            a=a0+(a1-a0)*k/na; fold=math.sin(a*11+.6*math.sin(z*1.5))*.055*(1-t)+math.sin(a*23+z)*.018*(1-t); sg=-.16*math.sin(t*math.pi)*(1-.3*math.sin(a*3)); q=R_(t)+fold+sg*.8; v.append((math.cos(a)*q,math.sin(a)*q*.82,z-.05*math.sin(t*3.1)))
    for i in range(nr):
        for k in range(na): b=i*(na+1)+k; f.append((b,b+1,b+na+2,b+na+1))
    o=mesh('t',v,f,fa,True); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.035; m.offset=-1
    # the flaps are tied back
    for s in(-1,1):
        v=[];f=[]
        for i in range(17):
            z=2.05*i/16; t=z/H; a=-math.pi/2+s*op(z); q=R_(t)+.02; w=.46*(1-i/16)**.7*(1-.55*math.exp(-((z-.95)/.35)**2))+.02
            for k in range(7): u=k/6; an=a+s*u*w*.55; v.append((math.cos(an)*(q+.07+.05*math.sin(u*9+z*2)),math.sin(an)*(q+.07+.05*math.sin(u*9+z*2))*.82-.03,z))
        for i in range(16):
            for k in range(6): b=i*7+k; f.append((b,b+1,b+8,b+7))
        o=mesh('fl',v,f,fa,True); m=o.modifiers.new('s','SOLIDIFY'); m.thickness=.03
    # inside: rugs, a chest, a lamp that you see only as light on the cloth
    v=[];f=[]
    for i in range(15):
        t=.55*i/14
        for k in range(25): a=.05*math.pi+k/24*.9*math.pi; v.append((math.cos(a)*R_(t)*.93,math.sin(a)*R_(t)*.76,t*H))
    for i in range(14):
        for k in range(24): b=i*25+k; f.append((b,b+25,b+26,b+1))
    mesh('in',v,f,inn,True); box((0,.1,.02),(2.6,2.4,.05),pbr('quatrefoil_jacquard_fabric',.5,(.42,.12,.10),.8,.8,1.0,name='rug'),bevel=0); c=Pile(wd,.012); c.box((-.35,.55,.30),(.8,.5,.5)); c.box((-.35,.55,.57),(.86,.56,.08)); c.done(); lathe2([(.07,0),(.09,.05),(.05,.16),(.055,.20)],M('brass'),14,(-.35,.45,.61)); blobm((-.35,.45,.86),.055,flat('E_t',(1,.6,.25),.5,(1,.5,.2),9))
    # poles, ropes, pegs
    m=MB()
    for a in range(5): q=2*math.pi*a/5+.3; m.tube([V(math.cos(q)*.05,math.sin(q)*.05,H-.35),V(math.cos(q)*-.30,math.sin(q)*-.26,H+.75+.1*a%.3)],lambda u:.035,8)
    m.obj('p',wd); m=MB()
    for a in(.15,.85,2.3,3.0,-2.55,-.55): x,y=math.cos(a)*2.95,math.sin(a)*2.5; q=R_(.42); m.tube([V(math.cos(a)*q,math.sin(a)*q*.82,.42*H),V((math.cos(a)*q+x)/2,(math.sin(a)*q*.82+y)/2,.42*H/2-.10),V(x,y,.10)],lambda u:.012,5); m.tube([V(x-.05*math.cos(a),y,.26),V(x+.06*math.cos(a),y,-.1)],lambda u:.03,6)
    m.obj('rp',flat('rope',(.16,.13,.09),.9))
    # small lamps on a line, and silver moons sewn to the cloth
    A_,B_=V(-1.95,-2.35,2.05),V(1.95,-2.35,2.05); m=MB()
    for q in(A_,B_): m.tube([V(q.x,q.y,-.1),V(q.x,q.y,2.12)],lambda u:.035,8)
    m.obj('po',wd); m=MB(); ct=lambda t: A_.lerp(B_,t)+V(0,0,-.42*math.sin(t*math.pi)); m.tube([ct(i/20) for i in range(21)],lambda u:.010,5); m.obj('ln',flat('rope',(.16,.13,.09),.9)); I=Pile(M('iron'),0); lw=flat('E_c',(.55,.68,.85),.5,(.5,.75,1),3.2)
    for i in range(5): q=ct((i+.7)/5.4); I.box((q.x,q.y,q.z-.05),(.008,.008,.10)); I.box((q.x,q.y,q.z-.11),(.13,.13,.025)); I.box((q.x,q.y,q.z-.30),(.13,.13,.02)); [I.box((q.x+a*.055,q.y+b*.055,q.z-.205),(.010,.010,.18)) for a in(-1,1) for b in(-1,1)]; blobm((q.x,q.y,q.z-.21),.042,lw)
    I.done(); g=lib('grass_medium_02')
    for i in range(60): a=r.uniform(math.pi,2*math.pi); (put(r.choice(g),(math.cos(a)*2.4,math.sin(a)*2.0,-.04),r.uniform(.7,1.6),r.random()*360) if abs(a-1.5*math.pi)>.5 else None)
    shotA('tent',11,-12,170)
def moonrelief(x,y,z,R,mat): m=MB(); m.tube([V(x+math.cos(a)*R,y,z+math.sin(a)*R) for a in [math.radians(-215+i*250/20) for i in range(21)]],lambda u:R*.20*math.sin(max(.05,min(.95,u))*math.pi)+.003,8); m.obj('mr',mat)
@vol
def grave_a():
    r=R0(1); st=M('stone'); s2=M('stone2'); W_,H=.92,1.55; T=.20; A=arch_pts(W_,H-.80); n=len(A)
    for off,ins,dy in((0,1.0,0),(-.035,.82,-.012)):
        B=[(x*ins,(z-.75)*ins+.75) for x,z in A]; v=[(x,-T/2+dy,z) for x,z in B]+[(x,T/2+dy,z) for x,z in B]
        if ins==1.0: f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i+1,i,n+i,n+i+1) for i in range(n-1)]; o=mesh('g',v,f,st); m=o.modifiers.new('b','BEVEL'); m.width=.022; m.segments=2; m.limit_method='ANGLE'
    m=MB(); m.tube([V(x*.84,-T/2-.004,(z-.75)*.84+.76) for x,z in A if z>.2]+[V(W_*.42,-T/2-.004,.22),V(-W_*.42,-T/2-.004,.22)],lambda u:.020,7); m.obj('fr',st); moonrelief(0,-T/2-.004,1.08,.155,st); I=Pile(M('dark'),0)
    for k in range(5): 
        x=-.26
        while x<.26: w=r.uniform(.03,.12); (I.box((x+w/2,-T/2+.0005,.78-.095*k),(w,.006,.024)) if r.random()<.86 else None); x+=w+.022
    I.done(); P=Pile(s2,.03,2); P.box((0,0,.08),(1.16,.52,.24),(0,1.5,0)); P.box((0,-.72,-.02),(.98,.10,.16)); P.box((-.46,-.45,-.02),(.10,.6,.15)); P.box((.46,-.45,-.02),(.10,.6,.15)); P.done(); mesh('md',[(-.42+.84*i/8,-.72+.55*j/5,.02+.10*math.sin(math.pi*i/8)*math.sin(math.pi*j/5)+.02*r.random()) for j in range(6) for i in range(9)],[(j*9+i,j*9+i+1,j*9+i+10,j*9+i+9) for j in range(5) for i in range(8)],M('dirt'),True)
    for o in list(bpy.context.scene.objects):
        if o.name.startswith(('g','fr','mr','pile')) and o.name not in('md',): o.rotation_euler=(math.radians(-3.5),math.radians(2.5),0)
    g=lib('grass_medium_02')+lib('grass_medium_01'); ivy(R0(7),-.55,-.25,1.2,-T/2,150)
    for i in range(34): put(r.choice(g),(r.uniform(-.7,.7),r.choice([r.uniform(-.9,-.75),r.uniform(-.65,-.2)]),-.03),r.uniform(.5,1.2),r.random()*360)
    skew(.30); shotA('grave_a',17,0,220)
@vol
def grave_c():
    r=R0(3); st=M('stone'); s2=island(M('stone2'),.7,1.25); P=Pile(s2,.03,2)      # a stone chest with a sleeping lid, one corner broken off
    P.box((0,0,.06),(2.3,1.15,.22)); P.box((0,0,.22),(2.1,.98,.14)); P.done(); B=Pile(st,.02,2); B.box((0,0,.62),(1.80,.74,.70)); 
    for x in(-.88,-.30,.30,.88): B.box((x,-.38,.62),(.12,.08,.70)); B.box((x,-.38,.94),(.18,.12,.06)); B.box((x,-.38,.31),(.18,.12,.06))
    B.box((-.06,0,1.03),(2.0,.92,.13)); B.box((-.10,0,1.13),(1.8,.74,.10),(0,0,0),.9); B.done(); 
    for x in(-.59,0,.59): moonrelief(x,-.375,.63,.12,st)
    m=MB(); m.tube([V(.75,-.05,1.19),V(-.6,-.02,1.22),V(-.72,-.02,1.24)],lambda u:.10+.05*math.sin(u*3.1),12); m.obj('sl',st); blobm((-.82,-.02,1.29),.105,st); ivy(R0(8),.2,1.05,1.1,-.42,260); rk=lib('rock_moss_set_02'); g=lib('grass_medium_02')+lib('grass_medium_01')
    for i in range(5): put(r.choice(rk),(r.uniform(.8,1.4),r.uniform(-.8,-.4),-.02),r.uniform(.06,.15),r.random()*360)
    for i in range(46): put(r.choice(g),(r.uniform(-1.3,1.3),r.uniform(-.85,-.6),-.04),r.uniform(.6,1.4),r.random()*360)
    skew(.34); shotA('grave_c',19,0,200)
def icemat():
    m=bpy.data.materials.new('icefield'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; tc=n.new('ShaderNodeTexCoord')
    def N(t,**k):
        x=n.new('ShaderNode'+t)
        for q,v in k.items(): setattr(x,q,v)
        return x
    def mth(op,a,b_=None):
        x=N('Math',operation=op); (l.new(a,x.inputs[0]) if hasattr(a,'links') else setattr(x.inputs[0],'default_value',a))
        if b_ is not None: (l.new(b_,x.inputs[1]) if hasattr(b_,'links') else setattr(x.inputs[1],'default_value',b_))
        return x.outputs[0]
    # the pattern must come round after 12.8 m: it is read on a cylinder
    sx=N('SeparateXYZ'); g=N('NewGeometry'); l.new(g.outputs['Position'],sx.inputs[0]); an=mth('MULTIPLY',sx.outputs[0],2*math.pi/P_); R=P_/(2*math.pi); cb=N('CombineXYZ'); l.new(mth('MULTIPLY',mth('COSINE',an),R),cb.inputs[0]); l.new(mth('MULTIPLY',mth('SINE',an),R),cb.inputs[1]); l.new(sx.outputs[1],cb.inputs[2]); P=cb.outputs[0]
    def noi(sc,d=6,ds=0.): x=N('TexNoise'); l.new(P,x.inputs['Vector']); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=d; x.inputs['Distortion'].default_value=ds; return x.outputs[0]
    def crk(sc,w,seed):
        mp=N('Mapping'); l.new(P,mp.inputs[0]); mp.inputs[1].default_value=(seed,0,0); mx=N('VectorMath',operation='ADD'); nz_=N('TexNoise'); l.new(P,nz_.inputs['Vector']); nz_.inputs['Scale'].default_value=1.3; sc_=N('VectorMath',operation='SCALE'); l.new(nz_.outputs[1],sc_.inputs[0]); sc_.inputs['Scale'].default_value=.7; l.new(mp.outputs[0],mx.inputs[0]); l.new(sc_.outputs[0],mx.inputs[1])
        v=N('TexVoronoi',feature='DISTANCE_TO_EDGE'); l.new(mx.outputs[0],v.inputs['Vector']); v.inputs['Scale'].default_value=sc; r=N('MapRange'); l.new(v.outputs[0],r.inputs[0]); r.inputs[1].default_value=0; r.inputs[2].default_value=w; r.inputs[3].default_value=1; r.inputs[4].default_value=0; return r.outputs[0]
    c=mth('MAXIMUM',mth('MULTIPLY',crk(.30,.022,0),.9),mth('MULTIPLY',crk(1.1,.035,5),.45)); sn=N('MapRange'); l.new(noi(.55,8,.6),sn.inputs[0]); sn.inputs[1].default_value=.50; sn.inputs[2].default_value=.62; f=N('Mix',data_type='RGBA'); l.new(noi(1.6,5),f.inputs[0]); f.inputs[6].default_value=(.010,.026,.048,1); f.inputs[7].default_value=(.045,.090,.135,1)
    f2=N('Mix',data_type='RGBA'); l.new(c,f2.inputs[0]); l.new(f.outputs[2],f2.inputs[6]); f2.inputs[7].default_value=(.16,.23,.31,1); f3=N('Mix',data_type='RGBA'); l.new(sn.outputs[0],f3.inputs[0]); l.new(f2.outputs[2],f3.inputs[6]); f3.inputs[7].default_value=(.26,.31,.40,1); l.new(f3.outputs[2],b.inputs['Base Color'])
    ro=mth('ADD',mth('MULTIPLY',sn.outputs[0],.75),.12); l.new(ro,b.inputs['Roughness']); bp=N('Bump'); l.new(mth('ADD',mth('MULTIPLY',sn.outputs[0],.6),mth('MULTIPLY',c,-.25)),bp.inputs['Height']); bp.inputs['Strength'].default_value=.8; bp.inputs['Distance'].default_value=.05; l.new(bp.outputs[0],b.inputs['Normal']); return m
@vol
def g_ice():
    def sc(r,hz):
        ic=island(flat('slab',(.055,.095,.14),.35,spec=.5),.7,1.5); P=Pile(ic,.02,2)
        for i in range(34): x=r.uniform(-P_/2,P_/2); y=r.random()**1.3*13; P.box((x,y,hz(x,y)+.02),(r.uniform(.3,1.3),r.uniform(.3,1.0),r.uniform(.08,.2)),(r.uniform(-16,16),r.uniform(-16,16),r.random()*90),r.uniform(.7,1))
        o=P.done('sl'); o['sc']=1; many(r,hz,lib('rock_moss_set_02'),7,2,13,.15,.5,.10,20); many(r,hz,lib('dry_branches_medium_01'),6,.5,10,.6,1.1,.02)
    global DEEP; DEEP=15.0; ground3('g_ice',icemat(),61,.05,sc,deep=14.0,ppm=130,tone=1.0)
if __name__=='__main__':
    for n in sys.argv[1:]:
        DEEP=8.0
        try: reset(); env._lib.clear(); (V3[n] if n in V3 else (lambda: again(n)))()
        except Exception: import traceback; print('FAIL',n,traceback.format_exc()[-900:],flush=True)
