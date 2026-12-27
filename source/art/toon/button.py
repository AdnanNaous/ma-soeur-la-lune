"""The buttons of the front page: a piece of night with pale words in it, like the ones in the game. Dark on every background.
usage: python3 source/art/toon/button.py [folder]      writes phone.png pc.png (the two downloads), share.png, whatsapp.png telegram.png (small), linktree.png github.png (small) into shots/
needs: numpy opencv-python skia-python fonttools"""
import os,sys,io
import numpy as np,cv2,skia
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..','..'); OUT=sys.argv[1] if len(sys.argv)>1 else os.path.join(ROOT,'shots')
def face(name,w):
    f=instancer.instantiateVariableFont(TTFont(os.path.join(ROOT,'project','fonts',name)),{'wght':w}); b=io.BytesIO(); f.save(b)
    return skia.Typeface.MakeFromData(skia.Data.MakeWithCopy(b.getvalue()))
BIG=face('CormorantGaramond.ttf',600); SMALL=face('CormorantGaramond.ttf',600); IT=face('CormorantGaramond-Italic.ttf',600)
WHITE=skia.Paint(AntiAlias=True,Color=0xFFFFFFFF)
def lay(W,H,fn):
    s=skia.Surface(W,H); fn(s.getCanvas()); return s.toarray()[...,3].astype(np.float32)/255
def spaced(c,t,x,y,f,gap):
    for ch in t: c.drawString(ch,x,y,f,WHITE); x+=f.measureText(ch)+gap
def width(t,f,gap): return sum(f.measureText(ch)+gap for ch in t)-gap
def cloud(W,H,seed):
    R=np.random.RandomState(seed); n=np.zeros((H,W),np.float32)
    for s,w in ((90,.5),(40,.28),(16,.14)): n+=cv2.resize(R.randn(int(H/s)+3,int(W/s/3)+3).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)*w
    return np.clip(n,-1,1)
def moon(col,cx,cy,r,xx,yy,seed):
    """the red moon, small and far away, with its light in the mist"""
    d=np.hypot(xx-cx,yy-cy); disc=np.clip((r-d)/1.6+.5,0,1); limb=np.sqrt(np.clip(1-(d/r)**2,0,1)); sea=cloud(*xx.shape[::-1],seed)
    col+=np.exp(-(d/(r*2.1))**2)[...,None]*np.array([.30,.045,.035])+np.exp(-(d/(r*5.0))**2)[...,None]*np.array([.085,.014,.022])
    c=np.array([.86,.20,.15])*(.50+.50*limb)[...,None]*(1+.22*sea)[...,None]; return col*(1-disc[...,None])+c*disc[...,None]
def night(W,H,r,seed,warm):
    """the plate: rounded, darker than any page, with a breath of moonlight along its rim so that it also shows on black"""
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); m=6.0
    q=np.maximum(np.abs(np.stack([xx-W/2+.5,yy-H/2+.5],-1))-np.array([W/2-m-r,H/2-m-r]),0); e=r-np.hypot(q[...,0],q[...,1])   # distance to the edge
    a=np.clip(e+.5,0,1); n=cloud(W,H,seed)
    col=np.array([.026,.035,.074])*np.ones((H,W,3))+n[...,None]*np.array([.008,.012,.026])*(.6+.8*yy/H)[...,None]
    col+=(np.exp(-np.maximum(e,0)/2.2)*(.30+.35*(1-yy/H)))[...,None]*np.array([.34,.44,.74])          # the rim, light from above
    col+=np.exp(-np.maximum(e,0)/22.0)[...,None]*np.array([.020,.030,.070])
    return col,a,xx,yy
def ink(col,T,c,glow,s):
    g=cv2.GaussianBlur(T,(0,0),s); col=col+g[...,None]*np.array([.28,.40,.72])*glow; return col*(1-T[...,None])+np.array(c)*T[...,None]
def save(name,col,a):
    # a little grain, so that the dark does not band
    col=col+np.random.RandomState(1).randn(*col.shape[:2],1)*.0035; cv2.imwrite(os.path.join(OUT,name+'.png'),(np.dstack([col[...,::-1],a]).clip(0,1)*255).round().astype(np.uint8)); print(name,col.shape[1],col.shape[0])
def rr(x,y,w,h,r): return skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(x,y,w,h),r,r)
def device(kind,cx,cy):
    """the outline of the thing it is for; the moon stands in its window"""
    def f(c):
        p=skia.Paint(AntiAlias=True,Color=0xFFFFFFFF,Style=skia.Paint.kStroke_Style,StrokeWidth=5.0,StrokeCap=skia.Paint.kRound_Cap)
        if kind=='phone': c.drawRRect(rr(cx-82,cy-44,164,88,17),p); c.drawLine(cx+66,cy-9,cx+66,cy+9,p)
        else: c.drawRRect(rr(cx-80,cy-62,160,102,9),p); c.drawLine(cx,cy+42,cx,cy+62,p); c.drawLine(cx-36,cy+64,cx+36,cy+64,p)
    return f
def wood(kind,cx,cy):
    """a few firs on a hill in front of the moon, kept inside the window"""
    def f(c):
        c.save(); c.clipRRect(rr(cx-80,cy-42,160,84,15) if kind=='phone' else rr(cx-78,cy-60,156,98,7),True); y=cy+(42 if kind=='phone' else 38)
        h=skia.Path(); h.moveTo(cx-90,y+6); h.lineTo(cx-90,y-14); h.quadTo(cx-30,y-30,cx+20,y-15); h.quadTo(cx+60,y-6,cx+90,y-20); h.lineTo(cx+90,y+6); h.close(); c.drawPath(h,WHITE)
        for dx,t in ((-66,34),(-52,46),(-38,30),(22,40),(37,56),(52,36),(66,48)):
            for k in range(4):
                b=y-10-t*k*.21; w=(11-2.3*k)*t/46; q=skia.Path(); q.moveTo(cx+dx-w,b); q.lineTo(cx+dx,b-t*.40); q.lineTo(cx+dx+w,b); q.close(); c.drawPath(q,WHITE)
        c.restore()
    return f
def download(name,kind,word,sub,label='DOWNLOAD'):
    W,H=940,300; col,a,xx,yy=night(W,H,58,{'phone':5,'pc':11}[kind],True); cx,cy=182,150
    my=cy if kind=='phone' else cy-11; S=lay(W,H,device(kind,cx,cy))
    col=moon(col,cx-8,my-9,25,xx,yy,3); T=lay(W,H,wood(kind,cx,cy))[...,None]; col=col*(1-T)+np.array([.012,.017,.040])*T; col=ink(col,S,[.80,.86,1.0],.55,9)
    f0=skia.Font(SMALL,31); f1=skia.Font(BIG,128); f2=skia.Font(IT,42); x=336
    col=ink(col,lay(W,H,lambda c:spaced(c,label,x+4,76,f0,9)),[.60,.70,.94],.3,8)
    col=ink(col,lay(W,H,lambda c:c.drawString(word,x-3,187,f1,WHITE)),[.955,.965,1.0],.85,15)
    col=ink(col,lay(W,H,lambda c:c.drawString(sub,x+2,241,f2,WHITE)),[.68,.77,.98],.35,9); save(name,col,a)
def link(name,word):
    W,H=440,110; col,a,xx,yy=night(W,H,34,len(word),False); f=skia.Font(BIG,50); w=width(word,f,1.5)
    col=ink(col,lay(W,H,lambda c:spaced(c,word,W/2-w/2,71,f,1.5)),[.93,.95,1.0],.7,9); save(name,col,a)
def share(name):
    """one light that goes on to two others; the first one is the moon"""
    W,H=940,300; col,a,xx,yy=night(W,H,58,17,True); A,B,C=(126,150),(226,92),(226,208)
    def f(c):
        p=skia.Paint(AntiAlias=True,Color=0xFFFFFFFF,Style=skia.Paint.kStroke_Style,StrokeWidth=5.0,StrokeCap=skia.Paint.kRound_Cap)
        for q in (B,C): d=np.subtract(q,A); d=d/np.hypot(*d); u=A+d*36; v=q-d*21; c.drawLine(*map(float,u),*map(float,v),p); c.drawCircle(*map(float,q),17,p)
    col=moon(col,*A,27,xx,yy,3); col=ink(col,lay(W,H,f),[.80,.86,1.0],.55,9)
    f0=skia.Font(SMALL,31); f1=skia.Font(BIG,128); f2=skia.Font(IT,42); x=336
    col=ink(col,lay(W,H,lambda c:spaced(c,'TELL SOMEONE',x+4,76,f0,9)),[.60,.70,.94],.3,8)
    col=ink(col,lay(W,H,lambda c:c.drawString('Share',x-3,187,f1,WHITE)),[.955,.965,1.0],.85,15)
    col=ink(col,lay(W,H,lambda c:c.drawString('on X  ·  with the download page',x+2,241,f2,WHITE)),[.68,.77,.98],.35,9); save(name,col,a)
if __name__=='__main__':
    share('share'); link('whatsapp','WhatsApp'); link('telegram','Telegram')
    download('phone','phone','Phone','Android  ·  one file  ·  free'); download('pc','pc','PC','Windows  ·  one zip  ·  free'); download('pc-soon','pc','PC','Windows  ·  in development','COMING SOON'); link('linktree','Linktree'); link('github','GitHub')
