"""the figures of the painted cutscenes: python scenes.py  (rewrites the figure layers of tex/s_*.png, the landscapes stay)"""
import portrait3 as pt; from portrait3 import *; import skia
sys.path.insert(0,'/home/user/ma-soeur-la-lune/source/art')
def canvas(): return np.zeros((1080,1920,4),np.float32)
def over(C,o,x,y,k=1.0,rot_=0.,flip=False,al=1.0):
    """premultiplied paste: o RGBA uint8, centre x,y, scale, rotation in degrees"""
    o=o.astype(np.float32)/255; 
    if flip: o=o[:,::-1]
    o=o.copy(); o[...,:3]*=o[...,3:]; h,w=o.shape[:2]; M=cv2.getRotationMatrix2D((w/2,h/2),rot_,k); M[0,2]+=x-w/2; M[1,2]+=y-h/2
    if k<.75: s=cv2.GaussianBlur(o,(0,0),.42/k)
    else: s=o
    q=cv2.warpAffine(s,M,(1920,1080),flags=cv2.INTER_LINEAR)*al; C[...,:3]=C[...,:3]*(1-q[...,3:])+q[...,:3]; C[...,3:]=C[...,3:]*(1-q[...,3:])+q[...,3:]
def save(n,C): a=np.maximum(C[...,3:],1e-4); o=np.dstack([C[...,:3]/a,C[...,3:]]).clip(0,1); cv2.imwrite(OUT+n+'.png',(o[...,[2,1,0,3]]*255).astype(np.uint8)); print(n,flush=True)
def sk(fn):
    s=skia.Surface(1920,1080); fn(s.getCanvas()); a=s.toarray(); return a[...,[2,1,0,3]] if s.imageInfo().colorType()!=skia.kRGBA_8888_ColorType else a
def tail(P,w,c=RED):   # a scarf end in the water
    return dict(g=tube(P,[w*.7,w,w*.9,w*1.1,w*.5][:len(P)] if len(P)<=5 else np.interp(np.linspace(0,1,len(P)),[0,.3,.7,1],[w*.7,w,w*1.1,w*.4]),12,40,.22,side=A3(1,0,0)),c=c,s0=(.62,.50,.62),s1=(.36,.28,.40),back=-.05)
if __name__=='__main__':
    todo=sys.argv[1:] or ['quarrel','two','bed','ice','grave']
    old=lambda n: cv2.imread(OUT+n+'.png',-1)[...,[2,1,0,3]]
    if 'quarrel' in todo:
        a,_=shoot('margaux','anger',('angry',1.05,1.12,0,-30),0,smoke=False,fr=(.80,1.40)); b,_=shoot('elodie','sad',('sad',.85,1.05,-4,-26),1,smoke=False,fr=(.86,1.34)); C=canvas(); over(C,a,560,640,.70); over(C,b,1330,650,.72); save('s_quarrel_1',C)
    if 'two' in todo:
        a,_=shoot('margaux','x',('sad',.12,1.05,14,-6),0,smoke=False,fr=(1.10,1.50),par2=dict(lift=.21,drag=.0),warm=.55,extra=lambda mo:[tail([mo.pos('neck_01',4)+A3(-.05,.02,-.03),mo.pos('neck_01',4)+A3(-.30,.20,.10),mo.pos('neck_01',4)+A3(-.42,.30,.30),mo.pos('neck_01',4)+A3(-.60,.40,.36),mo.pos('neck_01',4)+A3(-.72,.45,.56)],.040)]); b,_=shoot('elodie','x',('round',.12,1.05,14,-6),1,smoke=False,fr=(1.10,1.44),par2=dict(lift=.21,drag=.0),warm=.55); C=canvas(); over(C,a,770,560,.86,-7); over(C,b,1130,590,.84,7); save('s_two_1',C)
    if 'bed' in todo:
        a,_=shoot('margaux_g' if 'margaux_g' in SETS else 'margaux','x',('sad',.12,1.0,12,-8),0,smoke=False,fr=(.86,1.40),warm=.9,lan=False); b,_=shoot('elodie','x',('round',.12,1.0,14,-10),1,smoke=False,fr=(.86,1.32),warm=.9); O=old('s_bed_1') if not os.path.exists('/tmp/s_bed_old.png') else cv2.imread('/tmp/s_bed_old.png',-1)[...,[2,1,0,3]]
        if not os.path.exists('/tmp/s_bed_old.png'): cv2.imwrite('/tmp/s_bed_old.png',O[...,[2,1,0,3]])
        def board(c):
            P=skia.Path(); P.moveTo(60,1080); P.cubicTo(40,560,150,400,420,410); P.cubicTo(700,380,900,400,1130,430); P.cubicTo(1330,450,1440,640,1470,1080); P.close(); c.drawPath(P,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([skia.Point(0,400),skia.Point(0,900)],[0xFF6C7A9E,0xFF27304C]))); c.save(); c.clipPath(P,skia.ClipOp.kIntersect,True)
            for x in range(150,1450,130): c.drawLine(x,380,x-30+x*.02,1080,skia.Paint(AntiAlias=True,Color=0x66101424,StrokeWidth=5,Style=skia.Paint.kStroke_Style))
            q=skia.Path(); q.moveTo(60,1080); q.cubicTo(60,600,170,452,420,458); q.cubicTo(700,430,900,448,1120,478); c.drawPath(q,skia.Paint(AntiAlias=True,Color=0x55C8D4F4,StrokeWidth=7,Style=skia.Paint.kStroke_Style)); c.restore(); c.drawPath(P,skia.Paint(AntiAlias=True,Color=0xFF090A12,StrokeWidth=9,Style=skia.Paint.kStroke_Style))
        def quilt(c):
            P=skia.Path(); P.moveTo(-20,1100); P.lineTo(-20,852); P.cubicTo(200,800,420,776,640,806); P.cubicTo(860,842,1040,792,1240,800); P.cubicTo(1500,812,1700,852,1940,880); P.lineTo(1940,1100); P.close(); c.drawPath(P,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([skia.Point(0,780),skia.Point(0,1080)],[0xFF3C4F86,0xFF141A33]))); c.save(); c.clipPath(P,skia.ClipOp.kIntersect,True)
            R=np.random.RandomState(4)
            for k in range(15): x=k*140-30; q=skia.Path(); q.moveTo(x,790); q.cubicTo(x+40,880,x-30,960,x+R.uniform(-60,60),1090); c.drawPath(q,skia.Paint(AntiAlias=True,Color=0xDD0A0C18,StrokeWidth=R.uniform(3,6),Style=skia.Paint.kStroke_Style,StrokeCap=skia.Paint.kRound_Cap)); q2=skia.Path(); q2.moveTo(x+12,800); q2.cubicTo(x+70,870,x+10,960,x+50,1090); q2.lineTo(x+110,1090); q2.cubicTo(x+60,960,x+110,880,x+40,800); q2.close(); c.drawPath(q2,skia.Paint(AntiAlias=True,Color=0x55070A18))
            for y in (884,980): q=skia.Path(); q.moveTo(-20,y+30); q.cubicTo(500,y-30,1200,y+20,1940,y+40); c.drawPath(q,skia.Paint(AntiAlias=True,Color=0x99090B16,StrokeWidth=3.5,Style=skia.Paint.kStroke_Style))
            c.restore(); q=skia.Path(); q.moveTo(-20,852); q.cubicTo(200,800,420,776,640,806); q.cubicTo(860,842,1040,792,1240,800); q.cubicTo(1500,812,1700,852,1940,880); c.drawPath(q,skia.Paint(AntiAlias=True,Color=0xFF090A12,StrokeWidth=9,Style=skia.Paint.kStroke_Style)); q.offset(0,11); c.drawPath(q,skia.Paint(AntiAlias=True,Color=0x669FB4EE,StrokeWidth=5,Style=skia.Paint.kStroke_Style))
        C=canvas(); over(C,sk(board),960,540); over(C,a,610,670,.62,-9); over(C,b,960,700,.60,10); over(C,sk(quilt),960,540)
        m=np.zeros((1080,1920),np.float32); cv2.fillConvexPoly(m,np.array([[1404,700],[1630,694],[1628,932],[1404,946]]),1.0,cv2.LINE_AA); g=O.copy(); yy,xx=np.mgrid[0:1080,0:1920]; gl=np.exp(-((xx-1515)**2+(yy-800)**2)/(2*150.**2)); G_=np.zeros((1080,1920,4),np.uint8); G_[...,:3]=(255,158,82); G_[...,3]=(gl*120).astype(np.uint8); over(C,G_,960,540); g[...,3]=(g[...,3]*m).astype(np.uint8); over(C,g,960,540); save('s_bed_1',C)
    if 'ice' in todo:
        def up(m,t):
            for sd,sx in(('l',.20),('r',-.10)): M=m[BI['spine_03']]@IREST[BI['spine_03']]; ik(m,sd,ap(M,A3(sx*(1.7 if sd=='l' else 2.4),-.10,1.95 if sd=='r' else 1.62)),M[:3,:3]@A3(sx*3,.4,0),1)
        a,_=shoot('margaux','x',('sad',.8,1.05,-18,-26),0,clip='Jump_Loop',frame=20,fade=False,smoke=False,fr=(3.3,1.55),par2=dict(lift=.34,drag=0,wave=1),warm=.0,mods=up,lan=False,size=(1500,1650),extra=lambda mo:[tail([mo.pos('neck_01',4)+A3(0,.02,0),mo.pos('neck_01',4)+A3(.10,.12,.35),mo.pos('neck_01',4)+A3(.02,.10,.70),mo.pos('neck_01',4)+A3(.16,.16,1.05),mo.pos('neck_01',4)+A3(.10,.10,1.35)],.050)])
        C=canvas(); O2=cv2.imread(OUT+'s_ice_2.png',-1)[...,[2,1,0,3]] if not os.path.exists('/tmp/s_ice2_old.png') else cv2.imread('/tmp/s_ice2_old.png',-1)[...,[2,1,0,3]]
        if not os.path.exists('/tmp/s_ice2_old.png'): cv2.imwrite('/tmp/s_ice2_old.png',O2[...,[2,1,0,3]])
        bub=O2.copy(); bub[:,560:1000][(bub[:,560:1000,3]>150)]=0; over(C,a,880,560,.60,6); over(C,bub,960,540); save('s_ice_2',C)
        def down(m,t): M=m[BI['spine_03']]@IREST[BI['spine_03']]; ik(m,'r',ap(M,A3(-.05,-.62,1.62)),M[:3,:3]@A3(-.6,.3,0),1); ik(m,'l',ap(M,A3(.12,-.40,1.50)),M[:3,:3]@A3(.6,.3,0),1)
        b,_=shoot('elodie','x',('round',1.1,1.0,-16,-10),0,fade=False,smoke=False,fr=(1.30,1.30),warm=.0,mods=down,view=20); C=canvas(); over(C,b,955,-6,.27,180); save('s_ice_1',C)
    if 'grave' in todo:
        C=canvas(); 
        W_=[(105,560,.86,0,0),(395,640,.70,0,1),(610,705,.56,0,2),(1310,705,.56,1,2),(1530,640,.70,1,1),(1812,555,.88,1,0)]
        G_=np.zeros((1080,1920,4),np.uint8); yy,xx=np.mgrid[0:1080,0:1920]; 
        for (x,y) in((505,890),(1420,890)): G_[...,3]=np.maximum(G_[...,3],(np.exp(-((xx-x)**2+(yy-y)**2)/(2*120.**2))*130).astype(np.uint8))
        G_[...,:3]=(255,160,84)
        for x,y,k,fl,j in W_:
            nm='watchman' if j!=1 else ('bastien' if x<900 else 'corbeau'); o,_=shoot(nm,'x',{'watchman':('slit',1,1.2,4,-24),'bastien':('round',.6,1,8,-24),'corbeau':('crow',1,1.1,6,-14)}[nm],0,clip='Idle_FoldArms_Loop' if nm!='corbeau' else 'Idle_Loop',frame=6+j*9,fade=False,smoke=False,fr=(2.45,1.02),warm=.35,dim=.80,size=(1100,1500)); over(C,o,x,y,k*.62,0,bool(fl))
        over(C,G_,960,540)
        def lamps(c):
            for x in(505,1420):
                c.drawRoundRect(skia.Rect(x-17,862,x+17,918),8,8,skia.Paint(AntiAlias=True,Color=0xFFFFD890)); c.drawRoundRect(skia.Rect(x-17,862,x+17,918),8,8,skia.Paint(AntiAlias=True,Color=0xFF0B0C14,StrokeWidth=6,Style=skia.Paint.kStroke_Style)); c.drawLine(x,862,x,842,skia.Paint(AntiAlias=True,Color=0xFF0B0C14,StrokeWidth=5))
        over(C,sk(lamps),960,540); save('s_grave_2',C)
