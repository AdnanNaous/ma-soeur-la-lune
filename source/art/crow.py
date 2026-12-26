"""The crows of Saint-Lune: one small sheet, 8 drawings in the air and 4 at rest (tex/crow.png, cells of 256).
Every wing is laid feather by feather over an arm that bends, so no drawing is a cardboard triangle.
usage: python3 source/art/crow.py"""
import numpy as np,skia,os,math
C=256; K=3; W=C*8; H=C*2; P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','tex','crow.png')
sf=skia.Surface(W*K,H*K); cv=sf.getCanvas(); cv.clear(0)
def col(v,a=1.0,b=(1.0,1.02,1.32)): return skia.Color4f(min(1,v*b[0]),min(1,v*b[1]),min(1,v*b[2]),a)
def feather(o,d,l,w,v,rim=0.0,curve=.12):
    o=np.array(o,float); d=np.array(d,float)/np.hypot(*d); n=np.array([-d[1],d[0]]); t=o+d*l+n*curve*l
    p=skia.Path(); a=o+n*w*.5; b=o-n*w*.5; m1=o+d*l*.6+n*(w*.75+curve*l*.4); m2=o+d*l*.6+n*(-w*.6+curve*l*.4)
    p.moveTo(*a); p.quadTo(*m1,*t); p.quadTo(*m2,*b); p.close(); q=skia.Paint(AntiAlias=True)
    q.setShader(skia.GradientShader.MakeLinear([skia.Point(*o),skia.Point(*t)],[col(v*.8).toColor(),col(v*1.5).toColor()])); cv.drawPath(p,q)
    if rim>0:
        q=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=1.1,Color4f=col(rim,.55)); r=skia.Path(); r.moveTo(*b); r.quadTo(*m2,*t); cv.drawPath(r,q)
def wing(s,a1,a2,k,v,rim):
    """s shoulder, a1 angle of the arm, a2 angle of the hand (degrees, 0 points back along the body, 90 up), k length"""
    r=math.radians; e=np.array(s)+k*.36*np.array([-math.cos(r(a1)),-math.sin(r(a1))]); h=e+k*.34*np.array([-math.cos(r(a2)),-math.sin(r(a2))])
    n=9
    for i in range(n):          # the arm: short feathers that point back
        u=i/(n-1); o=np.array(s)*(1-u)+e*u; a=r(a1*(.35+.35*u)-16+10*u); feather(o,[-math.cos(a),-math.sin(a)*.6+.35],k*(.34+.10*u),9,v*(.8+.3*(i%2)),rim*.4)
    n=8
    for i in range(n):          # the hand: long ones, spread like fingers
        u=i/(n-1); o=e*(1-u)+h*u; a=r(a2*(.45+.62*u)-14*(1-u)+6*u); feather(o,[-math.cos(a),-math.sin(a)],k*(.44+.26*u-.12*u*u),8.5-2.5*u,v*(.8+.35*(i%2)),rim*(.5+.5*u))
    p=skia.Path(); p.moveTo(*s); p.quadTo(*(e+np.array([4,-5])),*h); q=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=10,StrokeCap=skia.Paint.kRound_Cap,Color4f=col(v)); cv.drawPath(p,q)
    q=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=1.8,Color4f=col(rim,.7)); cv.save(); cv.translate(0,-4.6); cv.drawPath(p,q); cv.restore()
def body(tail=0.0,head=0.0,legs=False,open_=0.0,v=.032,puff=0.0):
    for i in range(5):          # tail
        a=math.radians(8+tail+(i-2)*7); feather((92,140),[-math.cos(a),math.sin(a)*1.0],62-abs(i-2)*4,9,v*(.8+.25*(i%2)),.10)
    b=skia.Path(); b.moveTo(82,140); b.cubicTo(96,118-puff,128,108-puff,154,112); b.cubicTo(172,116,176,132,160,146); b.cubicTo(138,164+puff,104,160,82,140); b.close()
    q=skia.Paint(AntiAlias=True); q.setShader(skia.GradientShader.MakeLinear([skia.Point(120,106),skia.Point(124,162)],[col(v*2.6).toColor(),col(v*.45).toColor()])); cv.drawPath(b,q)
    r=np.random.RandomState(4)
    for i in range(46):         # the small feathers of the back and the breast
        u,w=r.rand(),r.rand(); feather((94+u*66,120+w*28-(1-abs(u*2-1))*6),[-1,.18+.3*w],11,5,v*(2.0-1.5*w)*(.8+.4*r.rand()),.0,.05)
    cv.save(); cv.rotate(head,158,124); h=skia.Path(); h.moveTo(150,110); h.cubicTo(160,98,178,96,186,106); h.cubicTo(192,116,186,130,170,134); h.cubicTo(156,136,148,124,150,110); h.close(); q.setShader(skia.GradientShader.MakeLinear([skia.Point(170,98),skia.Point(170,134)],[col(v*2.8).toColor(),col(v*.7).toColor()])); cv.drawPath(h,q)
    for s in (-1,1):            # beak
        k=skia.Path(); k.moveTo(185,111); k.quadTo(202,110+s*open_*8,214,118+s*open_*11); k.quadTo(200,121+s*open_*3,186,120); k.close(); q2=skia.Paint(AntiAlias=True,Color4f=col(v*(2.2 if s<0 else 1.3))); cv.drawPath(k,q2)
    q2=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=1.6,Color4f=col(.22,.6)); k=skia.Path(); k.moveTo(153,106); k.cubicTo(162,97,177,96,185,105); k.quadTo(200,109,212,116); cv.drawPath(k,q2)
    cv.drawCircle(178,111,2.5,skia.Paint(AntiAlias=True,Color4f=skia.Color4f(.95,.20,.12,1))); cv.drawCircle(178.6,110.4,.9,skia.Paint(AntiAlias=True,Color4f=skia.Color4f(1,.8,.7,1))); cv.restore()
    if legs:
        for x in (122,134):
            q3=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=3,StrokeCap=skia.Paint.kRound_Cap,Color4f=col(.045)); cv.drawLine(x,152,x+3,176,q3); q3.setStrokeWidth(2.2)
            for d in (-9,7,11): cv.drawLine(x+3,176,x+3+d,179,q3)
FL=[(82,64),(62,30),(28,2),(-6,-26),(-34,-52),(-30,-66),(6,-30),(50,20)]   # one beat: arm and hand, the hand comes late
for i,(a1,a2) in enumerate(FL):
    cv.save(); cv.scale(K,K); cv.translate(C*i,20); b=(a1/80.0)*6; cv.translate(0,b)
    wing((138,120),a1+8,a2+10,96,.022,.10); body(tail=-4,head=-6+b*.6); wing((132,122),a1,a2,108,.034,.24); cv.restore()
def folded(v=.030):
    for i in range(9): feather((146-i*2,120+i*2.2),[-1,.20+.03*i],78-i*3,10,v*(.8+.35*(i%2)),.16*(i<3))
for i,(hd,op,pf) in enumerate([(0,0,0),(26,0,4),(-16,1.0,2),(8,0,7)]):
    cv.save(); cv.scale(K,K); cv.translate(C*i,C); cv.rotate(-14,128,150); body(tail=8,head=hd+14,legs=True,open_=op,puff=pf); folded(); cv.restore()
a=np.array(sf.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType)).astype('f4'); a=a.reshape(H,K,W,K,4)
al=a[...,3:]/255.; o=np.zeros((H,W,4),'f4'); s=al.mean((1,3)); o[...,:3]=(a[...,:3]*al).mean((1,3))/np.maximum(s,1e-4); o[...,3]=s[...,0]*255
import cv2; o=o.astype('u1'); m=o[...,3]==0; bl=cv2.dilate(o[...,:3],np.ones((5,5))); o[...,:3][m]=bl[m]; cv2.imwrite(P,cv2.cvtColor(o,cv2.COLOR_RGBA2BGRA)); print(P,o.shape)
