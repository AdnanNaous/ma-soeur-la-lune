"""stained glass for the 3D castle: the two sisters, the moon, the water. And small textures. python glass3.py"""
import sys; sys.path.insert(0,'/home/user/ma-soeur-la-lune/source/art')
import skia,math,random,numpy as np,cv2
from draw import Art,blob,path,col
O='/home/user/ma-soeur-la-lune/project/tex3/'
def arch(w,h,m=0):
    q=skia.Path(); s=h*.42; q.moveTo(m,h-m); q.lineTo(m,s); q.quadTo(m,h*.10+m,w/2,m); q.quadTo(w-m,h*.10+m,w-m,s); q.lineTo(w-m,h-m); q.close(); return q
def window(name,pal,seed,fig):
    W,H=512,1152; A=Art(W,H,1,seed); r=random.Random(seed); C=A.c; q=arch(W,H,14); A.fill(q,(10,8,14)); C.save(); C.clipPath(arch(W,H,26),skia.ClipOp.kIntersect,True)
    # leaded shards
    pts=np.array([[r.uniform(0,W),r.uniform(0,H)] for _ in range(230)]); yy,xx=np.mgrid[0:H:4,0:W:4]; d=((xx[...,None]-pts[:,0])**2+(yy[...,None]-pts[:,1])**2); k=d.argmin(2); cx,cy=W/2,H*.27
    im=np.zeros((H//4,W//4,3),np.float32)
    for i,(x,y) in enumerate(pts):
        R=math.hypot(x-cx,y-cy); c=np.array(pal[0] if R<118 else (pal[1] if R<175 else pal[2+(i%3)]),float); c=c*r.uniform(.55,1.25); im[k==i]=c
    im=cv2.resize(im,(W,H),interpolation=cv2.INTER_NEAREST); e=(cv2.Laplacian(cv2.resize(k.astype(np.float32),(W,H),interpolation=cv2.INTER_NEAREST),cv2.CV_32F)!=0).astype(np.uint8); e=cv2.dilate(e,np.ones((5,5),np.uint8)); n=cv2.GaussianBlur(np.random.RandomState(seed).rand(H,W).astype(np.float32),(0,0),9); n=(n-n.min())/(n.max()-n.min()); im=im*(.55+.8*n[...,None]); im[e>0]=(8,7,12)
    C.drawImage(skia.Image.fromarray(np.dstack([im.clip(0,255)[...,::-1],np.full((H,W),255)]).astype(np.uint8)),0,0)
    fig(A,W,H); C.restore()
    for y in (.20,.40,.60,.80): A.fill(path([(14,H*y),(W-14,H*y),(W-14,H*y+9),(14,H*y+9)]),(9,8,13))
    A.fill(path([(W/2-5,20),(W/2+5,20),(W/2+5,H),(W/2-5,H)]),(9,8,13)); s=skia.Paint(AntiAlias=True,Color=col((9,8,13)),Style=skia.Paint.kStroke_Style,StrokeWidth=20); C.drawPath(arch(W,H,20),s)
    cv2.imwrite(O+name+'.png',A.sf.toarray())
def girl(A,x,y,h,c,flip=1,arm=0):
    A.fill(blob([(x-h*.17,y),(x-h*.11,y-h*.42),(x-h*.05,y-h*.70),(x+h*.05,y-h*.70),(x+h*.11,y-h*.42),(x+h*.17,y)]),c); q=skia.Path(); q.addCircle(x,y-h*.80,h*.085); A.fill(q,c); A.fill(blob([(x-h*.10,y-h*.52),(x-h*.09,y-h*.82),(x,y-h*.92),(x+h*.09,y-h*.82),(x+h*.10,y-h*.52),(x,y-h*.64)]),c)
    A.stroke([(x+flip*h*.05,y-h*.62),(x+flip*h*.20,y-h*(.56+arm*.10)),(x+flip*h*.33,y-h*(.55+arm*.24))],h*.05,c,1,(1,.7))
D=(12,9,18)
def two(A,W,H): girl(A,W*.30,H*.93,H*.34,D,1,.2); girl(A,W*.72,H*.93,H*.29,D,-1,.4)
def one(A,W,H): girl(A,W*.5,H*.93,H*.34,D,1,1.4)
def water(A,W,H):
    girl(A,W*.5,H*.90,H*.30,D,1,1.9)
    for i in range(7): A.stroke([(0,H*(.62+.05*i)),(W*.3,H*(.60+.05*i)),(W*.6,H*(.635+.05*i)),(W,H*(.61+.05*i))],10,D,.85,(1,1))
RED=[(70,90,235),(40,40,180),(30,22,120),(48,26,150),(24,16,84)]; BLUE=[(235,225,205),(190,150,110),(120,66,30),(150,86,44),(84,44,22)]   # BGR
window('win_a',RED,3,two); window('win_b',RED,8,water); window('win_c',BLUE,5,one)
# clock face of the nine nights
A=Art(512,512,1,2); q=skia.Path(); q.addCircle(256,256,250); A.fill(q,(226,216,196)); q=skia.Path(); q.addCircle(256,256,232); A.fill(q,(206,194,170)); 
for i in range(9): t=-math.pi/2+i*2*math.pi/9; x,y=256+math.cos(t)*186,256+math.sin(t)*186; q=skia.Path(); q.addCircle(x,y,24); A.fill(q,(52,44,60)); q=skia.Path(); q.addCircle(x-48+i*5.6,y,24); A.c.save(); p=skia.Path(); p.addCircle(x,y,22); A.c.clipPath(p,skia.ClipOp.kIntersect,True); A.c.drawPath(p,skia.Paint(AntiAlias=True,Color=col((236,228,212)))); A.c.drawPath(q,skia.Paint(AntiAlias=True,Color=col((52,44,60)))) if i<8 else None; A.c.restore()
q=skia.Path(); q.addCircle(256,256,244); A.c.drawPath(q,skia.Paint(AntiAlias=True,Color=col((60,48,40)),Style=skia.Paint.kStroke_Style,StrokeWidth=14)); cv2.imwrite(O+'clock9.png',A.sf.toarray())
