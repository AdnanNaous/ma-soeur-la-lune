"""the download button of the front page: night, and pale words in it, like the buttons in the game. Dark on every background"""
import skia,numpy as np,cv2
W,H=1040,220; F=skia.Typeface.MakeFromFile('/tmp/cg.ttf'); 
def lay(fn): s=skia.Surface(W,H); fn(s.getCanvas()); return s.toarray()[...,3].astype(np.float32)/255
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); R=np.random.RandomState(5); n=sum(cv2.resize(R.randn(int(H/s)+3,int(W/s/3)+3).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)*w for s,w in((60,.5),(26,.28),(11,.14)))
q=np.maximum(np.abs(np.stack([xx-W/2,yy-H/2],-1))-np.array([W/2-46,H/2-46]),0); d=np.hypot(q[...,0],q[...,1]); mist=np.clip((44-d)/2.0,0,1); f=skia.Font(F,84); t='Download the game'; w=f.measureText(t)
T=lay(lambda c:c.drawString(t,W/2-w/2,H/2+18,f,skia.Paint(AntiAlias=True,Color=0xFFFFFFFF))); f2=skia.Font(F,34); t2='Android  ·  one file  ·  free'; w2=f2.measureText(t2); T2=lay(lambda c:c.drawString(t2,W/2-w2/2,H/2+68,f2,skia.Paint(AntiAlias=True,Color=0xFFFFFFFF)))
col=np.array([.030,.040,.082])*np.ones((H,W,3))+np.clip(n,-1,1)[...,None]*np.array([.008,.011,.024])+np.exp(-(((xx-W/2)/(W*.34))**2+((yy-H/2)/(H*.55))**2))[...,None]*np.array([.012,.020,.050]); a=mist; ray=np.exp(-((yy-(H-34))/2.6)**2)*np.clip(1-np.abs(xx-W/2)/(W*.40),0,1)**.8; gl=cv2.GaussianBlur(T,(0,0),14)
col+=gl[...,None]*np.array([.30,.42,.72])*.8+ray[...,None]*np.array([.55,.68,1.0])*.9; col=col*(1-T[...,None])+np.array([.95,.96,1.0])*T[...,None]; col=col*(1-T2[...,None])+np.array([.66,.76,.98])*T2[...,None]; a=mist
cv2.imwrite('/home/user/ma-soeur-la-lune/shots/download.png',(np.dstack([col[...,::-1],a]).clip(0,1)*255).astype(np.uint8))
