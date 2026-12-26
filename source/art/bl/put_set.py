"""python put_set.py NAME DIR   installs a finished room (NAME.bin and NAME_c/_w/_a.webp from setkit.py pack) in the game, all of it or nothing.
The model and its pictures get one common stamp. The model knows the names of its pictures, so it can never be shown with older ones. It also carries 240 samples of what the pictures must look like: `--test=rooms` compares them with what the game really loads."""
import sys,os,glob,hashlib,json,subprocess; import numpy as np,cv2
n,d=sys.argv[1],sys.argv[2]; H=os.path.dirname(os.path.abspath(__file__)); R=os.environ.get('REPO') or os.path.join(H,'..','..','..'); P=os.path.join(R,'project'); GD=os.environ.get('GODOT','godot')
F=[f'{d}/{n}.bin']+[f'{d}/{n}_{k}.webp' for k in 'cwa']; miss=[f for f in F if not os.path.exists(f)]
if miss: raise SystemExit('missing: '+' '.join(miss))
t=[os.path.getmtime(f) for f in F]
if max(t)-min(t)>600: raise SystemExit('these files were not made together: '+str([round(v-min(t)) for v in t]))
st=hashlib.sha1(b''.join(open(f,'rb').read() for f in F)).hexdigest()[:8]; I={k:cv2.imread(f'{d}/{n}_{k}.webp')[...,::-1].astype(float) for k in 'cwa'}; S=I['c'].shape[0]; R_=np.random.RandomState(7); L=[]
if any(i.shape[0]!=i.shape[1] or i.shape[0] not in(S,S//2) for i in I.values()): raise SystemExit('pictures of the wrong size')
while len(L)<240:
    x,y=R_.randint(4,S//16-4,2)*16; e=[]
    for k in 'cwa': i=I[k]; q=S//i.shape[0]; b=i[y//q:y//q+16//q,x//q:x//q+16//q]; e.append([round(v/255,4) for v in b.reshape(-1,3).mean(0)])
    if max(max(v) for v in e)<.05: continue
    L.append([(x+8)/S,(y+8)/S]+e)
J=f'{d}/{n}.json'; json.dump(dict(stamp=st,size=S,pics={k:f'res://set/{n}_{k}_{st}.webp' for k in 'cwa'},probe=L),open(J,'w'))
out=f'{P}/set/{n}.res'; tmp=f'{P}/set/{n}_new.res'; subprocess.run([GD,'--headless','--path',P,'--script',os.path.abspath(H+'/set_res.gd'),'--',os.path.abspath(F[0]),f'res://set/{n}_new.res',os.path.abspath(J)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
if not os.path.exists(tmp): raise SystemExit('the model could not be written')
for f in glob.glob(f'{P}/set/{n}_?_*.webp*')+glob.glob(f'{P}/set/{n}_[cwa].webp*'): os.remove(f)
for k in 'cwa': open(f'{P}/set/{n}_{k}_{st}.webp','wb').write(open(f'{d}/{n}_{k}.webp','rb').read())
os.replace(tmp,out); print('installed',n,st,'sheet',S)
