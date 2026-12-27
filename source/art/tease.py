"""Puts the teaser together: python tease.py FRAMES_DIR OUT.mp4 [WIDTH]
FRAMES_DIR: tease.0000.jpg ... from bl/shots4.py (24 a second). Sounds and letters are the game's own."""
import sys,os,glob,subprocess,wave
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project'); D,OUT=sys.argv[1:3]; W=int(sys.argv[3]) if len(sys.argv)>3 else 1920; H=W*9//16; FPS=24; DUR=10.0; SR=48000; CUT=7.35
sst=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
F=sorted(glob.glob(D+'/tease.[0-9]*.jpg')); assert len(F)>=int(CUT*FPS),len(F)
# ---- the title
logo=cv2.imread(R+'/tex/logo.png',cv2.IMREAD_UNCHANGED).astype(np.float32)/255; a=logo[...,3]; ys,xs=np.where(a>.02); logo=logo[ys.min():ys.max()+1,xs.min():xs.max()+1]; k=W*.50/logo.shape[1]; logo=cv2.resize(logo,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
def line(txt,size,col,sp=0):
    f=ImageFont.truetype(R+'/fonts/EBGaramond.ttf',int(size*W/1920)); im=Image.new('L',(W,int(size*W/1920*2))); d=ImageDraw.Draw(im); w=sum(d.textlength(c,font=f)+sp*W/1920 for c in txt)-sp*W/1920; x=(W-w)/2
    for c in txt: d.text((x,im.height*.2),c,255,font=f); x+=d.textlength(c,font=f)+sp*W/1920
    return np.asarray(im,np.float32)/255,np.array(col,np.float32)
L1=line('A PSYCHOLOGICAL HORROR GAME  ·  ANDROID',42,(.80,.78,.84),5); L2=line('FREE ON GITHUB',36,(.86,.30,.26),7)
def card(t):
    x=np.zeros((H,W,3),np.float32); g=sst(7.75,8.7,t); s=1+.012*(t-8); lg=cv2.resize(logo,None,fx=s,fy=s,interpolation=cv2.INTER_LINEAR); h,w=lg.shape[:2]; y0=int(H*.43-h/2); x0=(W-w)//2; al=lg[...,3:]*g; halo=cv2.GaussianBlur(cv2.copyMakeBorder(lg[...,3],H,H,W,W,cv2.BORDER_CONSTANT)[H-y0:2*H-y0,W-x0:2*W-x0],(0,0),W*.03); x+=halo[...,None]*np.array([.10,.07,.32],np.float32)*g
    x[y0:y0+h,x0:x0+w]=x[y0:y0+h,x0:x0+w]*(1-al)+lg[...,:3]*al
    for (m,c),y,u in((L1,.655,sst(8.3,9.0,t)),(L2,.745,sst(8.7,9.4,t))): y=int(H*y); x[y:y+m.shape[0]]+=m[...,None]*c[::-1]*u
    return x*(1-sst(9.75,9.99,t))
# ---- the sound
def snd(n): r=subprocess.run(['ffmpeg','-v','error','-i',f'{R}/audio/{n}.ogg','-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True,check=True).stdout; return np.frombuffer(r,np.float32).reshape(-1,2).copy()
N=int(DUR*SR); mix=np.zeros((N,2),np.float32); T=np.arange(N)/SR
def low(x,fc):      # one pole, the corner may move
    y=np.zeros_like(x); s=np.zeros(2,np.float32); al=1-np.exp(-2*np.pi*np.broadcast_to(fc,(len(x),))/SR)
    for i in range(len(x)): s=s+al[i]*(x[i]-s); y[i]=s
    return y
def put(x,at,g=1.,to=None):
    i=int(at*SR); n=min(len(x),N-i); x=x[:n]*g
    if to is not None: x=x*(1-sst(to-.25,to,T[i:i+n]))[:,None]
    mix[i:i+n]+=x
w=snd('amb_lake')[SR*4:SR*4+N]; stop=1-sst(2.9,4.2,T); w=low(w,220+7800*stop); mix+=w*(.85*(sst(0,.7,T)*stop)+.16*sst(8.0,9.3,T)*(1-sst(9.5,9.99,T)))[:,None]
for n,at,g in(('mbox_1',.45,.55),('mbox_2',1.55,.50),('mbox_3',2.75,.50)): put(snd(n),at,g,4.25 if n=='mbox_3' else 4.6)
put(snd('lamp'),3.6,.55); hb=low(snd('heartbeat'),300.); put(hb,4.75,.36); put(hb,5.95,.46)
put(low(snd('stone'),1500.)[:int(2.6*SR)],4.85,.80,CUT); dr=snd('dread'); put(dr*sst(0,3.0,np.arange(len(dr))/SR)[:,None],4.4,.42,CUT)
b=snd('bell_1'); put(low(b,2600.),CUT+.05,.62)
mix*=(1-sst(9.6,9.99,T))[:,None]; mix=np.tanh(mix*1.05); mix*=.84/max(.84,np.abs(mix).max()); wv=OUT+'.wav'
with wave.open(wv,'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((mix*32767).astype('<i2').tobytes())
p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-i',wv,'-c:v','libx264','-preset','slow','-crf',os.environ.get('CRF','19'),'-pix_fmt','yuv420p','-profile:v','high','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','192k','-ar',str(SR),'-movflags','+faststart','-t',str(DUR),OUT],stdin=subprocess.PIPE)
rs=np.random.RandomState(5)
for i in range(int(DUR*FPS)):
    t=i/FPS
    if t<CUT+.1: x=cv2.resize(cv2.imread(F[min(i,len(F)-1)]),(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255*sst(-.05,.75,t)*(1-sst(CUT-.12,CUT+.06,t))
    else: x=card(t)
    x=x+rs.normal(0,.0035,(H,W,1)).astype(np.float32); p.stdin.write((x.clip(0,1)*255+.5).astype(np.uint8).tobytes())
p.stdin.close(); p.wait(); os.remove(wv); print(OUT,os.path.getsize(OUT)//1024,'KB')
