"""the faces in the conversations, seen close: python port.py OUT name:mood ...   or through farm.py {"ports":["margaux:sad",...]}
moon from behind, the lantern from below, and in the middle a hole with two lights that are alive"""
import fig3; from fig3 import *; from toonset import SETS,FR,fbm
finer=None
def shoot(name,mood,out,spp=56,scale=1.0):
    fig3.TK=2 if name=='keeper' else 3; W,H=int(1350*scale),int(1650*scale); who,an,moods,flip=SETS[name]; kind,op,sz,pitch,yaw=moods[mood]; S=Stage(who,spp,per=300,rad=.00062); S.sub=1; F=S.fig; F.eye='many' if who=='keeper' else kind; F.esize*=sz
    s=dict(acts.ACTS[who][an]); h=FR[name][0]*1.02; cz=FR[name][1]; mo=Motion(s['c'],s['f'],True,F.leg,F.head,yaw,pitch,3,None,F.sh,s.get('mods'),neck=F.neckup); mo.q=acts.ACTS[who][an]; par=dict(s['par']); par['eyes']=op; par['drag']=.20; ppm=H/h; V=View(ppm,W/ppm,h,0,46,3,1); V.oy=(cz+h/2)*ppm; V.W,V.H=W,H
    P=F.parts(mo,4,par); hd=mo.pos('Head',4)*.4+ap(mo.at('Head',4),HC)*.6; V.ox=W*.5-(hd@V.B[0])*ppm*.8; S.add(P,par,4)
    # camera: same axes, moved so that the head sits in the middle
    import mathutils
    B=V.B; M=np.eye(4); M[:3,0],M[:3,1],M[:3,2]=B[0],B[1],B[2]; cx=(W/2-V.ox)/ppm; cy=(V.oy-H/2)/ppm; M[:3,3]=B[0]*cx+B[1]*cy+B[2]*20; S.cam.matrix_world=mathutils.Matrix(M.tolist()); S.cam.data.ortho_scale=max(W,H)/ppm; S.sc.render.resolution_x=W; S.sc.render.resolution_y=H
    S.light(V,key=.55,rim=13.,amb=.14,fill=.10)
    def lamp(d,e,col,r):   # a real lamp near her: d right, up, toward us, from the head
        q=bpy.data.lights.new('l','AREA'); q.energy=e; q.color=col; q.size=r; o=bpy.data.objects.new('l',q); S.sc.collection.objects.link(o); p=hd+d[0]*B[0]+d[1]*B[1]+d[2]*B[2]; o.location=p; o.rotation_euler=mathutils.Vector(p-hd+B[1]*.15).to_track_quat('Z','Y').to_euler()
    lamp((.55,-.62,.55),9.,(1.0,.50,.20),.22); lamp((-.75,.55,.35),5.,(.50,.66,1.0),.6)
    p=out+f'/{name}_{mood}.exr'; S.render(p); c,n,g=readexr(p); hr=fig3.LASTHAIR; os.remove(p)
    a=c[...,3].clip(0,1); im=srgb(np.maximum(c[...,:3],0)); im=im/(1+np.maximum(im-.84,0)*1.0); k=kuwahara(np.dstack([im,a]),max(2,int(4*scale))); e=np.clip(g*2,0,1)[...,None]; q=np.dstack([im,a]); q=k*.62*(1-e)+q*(.38*(1-e)+e); a=q[...,3].clip(0,1); im=q[...,:3]
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); yy/=H; xx/=W; gl=np.clip(g*1.4,0,1); gc=np.asarray(F.glow,float)/255
    halo=cv2.GaussianBlur(gl.astype(np.float32),(0,0),24*scale)*.75+cv2.GaussianBlur(gl.astype(np.float32),(0,0),80*scale)*1.2; im+=halo[...,None]*gc*a[...,None]*(1-e)*.40
    ys,xs=np.where(gl>.6); hx,hy=(xs.mean(),ys.mean()) if len(xs) else (W/2,H*.35)
    if mood=='sad' and len(xs):    # one line of light runs down
        w=xs<(xs.min()+xs.max())/2; X,Y=xs[w],ys[w]; m=np.zeros((H,W),np.float32); cx=X.mean()+X.std()*.4; cy=Y.max()-8; pt=[(cx+6*scale*math.sin(k*.5),cy+k*13*scale) for k in range(16)]
        for k in range(15): cv2.line(m,tuple(int(v) for v in pt[k]),tuple(int(v) for v in pt[k+1]),1.0,max(1,int((6-3.2*k/15)*scale)),cv2.LINE_AA)
        cv2.circle(m,(int(pt[-1][0]),int(pt[-1][1])),max(2,int(8*scale)),1.0,-1,cv2.LINE_AA); im+=(m*.75+cv2.GaussianBlur(m,(0,0),14*scale)*1.1)[...,None]*gc
    if mood=='anger': im*=np.array([1.10,.92,.92])
    if mood=='fear': im*=np.array([.86,.95,1.08])
    up=lambda s_,sd: cv2.resize(fbm(1650,1350,s_,sd),(W,H))
    dd=np.sqrt(((xx*W-hx)/(320*scale))**2+((yy*H-hy)/(400*scale))**2); sm=np.clip(1.62-dd+up(380,21)*.30,0,1)**1.4*.74; sm=cv2.GaussianBlur(sm.astype(np.float32),(0,0),5)
    al=np.maximum(a,sm*(1-a)*.85); im=(im+np.array([.010,.012,.026])*(1-a)[...,None])/np.maximum(np.maximum(a,al),.02)[...,None]*np.where(a[...,None]>al[...,None],1,1); fd=np.clip((1.0-yy)/.20+up(240,40)*.16*np.clip((yy-.68)/.2,0,1),0,1); al*=np.where(yy>.66,fd**1.2,1); im*=(1-.55*np.clip((yy-.55)/.42,0,1))[...,None]; red=np.clip((im[...,0]-im[...,2]*1.6)*2.2,0,1)[...,None]*(1-np.clip(cv2.resize(e[...,0].astype(np.float32),(W,H)),0,1))[...,None]; im=im*(1-red*np.array([.30,.12,.12])); im=np.clip(im,0,1)**1.12
    o=np.dstack([im,al]).clip(0,1)
    if flip: o=o[:,::-1]; hr=None if hr is None else hr[:,::-1]
    base='po_'+name+('' if mood=='__' else '_'+mood); cv2.imwrite(f'{out}/{base}.png',(o[...,[2,1,0,3]]*255).astype(np.uint8))
    if mood=='__' and hr is not None: cv2.imwrite(f'{out}/po_{name}_h.png',(cv2.GaussianBlur(cv2.resize(hr.astype(np.float32),(450,550),interpolation=cv2.INTER_AREA),(0,0),2)*255).clip(0,255).astype(np.uint8))
def farm(J,k,n,out):
    L=J['ports']; L=[f'{a}:{m}' for a in SETS for m in SETS[a][2]] if L=='*' else L
    for q in L[k::n]: a,m=q.split(':'); t=time.time(); shoot(a,m,out,J.get('spp',56),J.get('scale',1.0)); print(q,round(time.time()-t),'s',flush=True)
if __name__=='__main__':
    for q in sys.argv[2:]: a,m=q.split(':'); t=time.time(); shoot(a,m,sys.argv[1],int(os.environ.get('SPP',16)),float(os.environ.get('SC',.35))); print(q,round(time.time()-t))
