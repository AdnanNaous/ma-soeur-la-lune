"""python farm.py SHARD SHARDS   renders its share of job.json. Runs on the build machines of the repository (render.yml) or at home.
job: {"figs":{"margaux":["idle","run"] or "*"},"sub":2,"spp":24,"over":1.5}   or {"shots":["name",...]} (see shots.py)"""
import sys,json,os,time,pickle
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); J=json.load(open(os.environ.get('JOB',HERE+'/job.json'))); k,n=int(sys.argv[1]),int(sys.argv[2]); OUT=os.environ.get('OUT','out'); os.makedirs(OUT,exist_ok=True)
PPM={'keeper':190}; SIZE={'keeper':(4.6,3.8)}
def view(w,over): from core import View; W,H=SIZE.get(w,(3.2,2.6)); q=PPM.get(w,180); V=View(int(q*over),W,H,ss=1); return V,q
def figs():
    from fig3 import Stage,acts,shapes,finish,bones,readexr; import cv2,numpy as np
    L=[(w,a,i) for w,A in J['figs'].items() for a in (list(acts.ACTS[w]) if A=='*' else A) for i in range(len(acts.ACTS[w][a]['f'])*J.get('sub',2))]; L.sort(); me=L[k::n] if J.get('scatter',1) else L[len(L)*k//n:len(L)*(k+1)//n]; S=None; M={}; R=[]; t0=time.time()
    for w,a,i in me:
        if S is None or S.who!=w: S=Stage(w,J.get('spp',24),J.get('per',90)); V,q=view(w,J.get('over',1.5)); S.light(V); M={}
        if a not in M: M[a]=acts.motion(S.fig,w,a)
        mo,par=M[a]; f=i/J.get('sub',2); S.clear(); S.add(shapes(S.fig,mo,f,par),par,f); px=V.px(S.box); x0=int(max(0,px[:,0].min()+V.ox-14)); x1=int(min(V.W,px[:,0].max()+V.ox+14)); y0=int(max(0,V.oy+px[:,1].min()-14)); y1=int(min(V.H,V.oy+px[:,1].max()+14)); S.camera(V,(x0/V.W,x1/V.W,1-y1/V.H,1-y0/V.H)); p=os.path.join(OUT,'t.exr'); S.render(p); c,nn,g=readexr(p); os.remove(p); z=q/V.ppm; col,nr=finish(c,nn,g,V,z); al=col[...,3]; ys,xs=np.where(al>4)
        if not len(ys): print('EMPTY',w,a,i); continue
        a0,a1,b0,b1=max(0,ys.min()-1),ys.max()+2,max(0,xs.min()-1),xs.max()+2; nm=f'{w}.{a}.{i:03d}'; cv2.imwrite(f'{OUT}/{nm}.png',col[a0:a1,b0:b1][...,[2,1,0,3]]); cv2.imwrite(f'{OUT}/{nm}.n.png',nr[a0:a1,b0:b1][...,::-1]); B={kk:[round(v*z,1) for v in vv] for kk,vv in bones(mo,f,V,S.fig).items()}; R.append((w,a,i,float(b0-V.ox*z),float(a0-V.oy*z),B)); print(nm,round((time.time()-t0)/len(R),1),'s each',len(R),'/',len(me),flush=True)
    json.dump(R,open(f'{OUT}/meta_{k:02d}.json','w'))
if 'figs' in J: figs()
if 'shots' in J: import shots; shots.farm(J,k,n,OUT)
if 'ports' in J: import port; port.farm(J,k,n,OUT)
if 'sets' in J:                  # rooms: {"sets":["house"],"spp":48,"ppm":160}
    os.environ.setdefault('PH',os.path.abspath('ph')); os.environ.setdefault('TEX3',os.path.abspath('project/tex3')); os.environ.setdefault('TEX',os.path.abspath('project/tex')); os.environ['SPP']=str(J.get('spp',48)); os.environ['PPM']=str(J.get('ppm',160)); os.environ['LAYERS']=','.join(str(v) for v in J.get('layers',[])); import setkit
    for q in J['sets']: setkit.render(q,k,n,OUT)
if 'vol' in J:      # the outdoors (source/art/vol.py): every machine fetches the CC0 models and draws its share
    import subprocess; V=os.path.join(HERE,'..','vol.py'); E=dict(os.environ,WORK=os.environ.get('WORK',os.path.abspath('work')),OUT=os.path.abspath(OUT),PPM=str(J.get('ppm',192)),KP=str(J.get('kp',1)),SPP=str(J.get('spp',32)),TH=str(os.cpu_count() or 4))
    me=J['vol'][k::n]
    if me: subprocess.run([sys.executable,V,'fetch'],env=E); subprocess.run([sys.executable,V]+me,env=E)
