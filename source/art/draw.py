"""Illustrated 2D art, drawn by code: portraits, cutscene pictures, the boss face.  python draw.py portraits|splash|...
Storybook gothic: ink lines that swell and taper, hollow eyes, cross-hatched shadow, a cold wash, red only for the scarf and the moon."""
import skia,numpy as np,math,random,cv2,sys,os
OUT=os.environ.get('OUT',os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','tex',''))
INK=(14,16,30)
def col(c,a=1.0): return skia.Color(int(c[0]),int(c[1]),int(c[2]),int(255*max(0,min(1,a))))
def mix(a,b,t): return tuple(x+(y-x)*t for x,y in zip(a,b))
def cr(P,closed=False,n=14):
    """smooth curve through points"""
    P=[np.array(p,float) for p in P]; N=len(P); o=[]
    for i in range(N if closed else N-1):
        a,b,c,d=(P[(i-1)%N],P[i],P[(i+1)%N],P[(i+2)%N]) if closed else (P[max(i-1,0)],P[i],P[i+1],P[min(i+2,N-1)])
        for k in range(n):
            t=k/n; o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not closed: o.append(P[-1])
    return o
def path(P,closed=True):
    q=skia.Path(); q.moveTo(*P[0]); [q.lineTo(*p) for p in P[1:]]
    if closed: q.close()
    return q
def blob(P): return path(cr(P,True))
class Art:
    def __init__(s,w,h,ss=2,seed=1):
        s.w,s.h,s.ss=w,h,ss; s.sf=skia.Surface(int(w*ss),int(h*ss)); s.c=s.sf.getCanvas(); s.c.scale(ss,ss); s.c.clear(0); s.r=random.Random(seed); s.hm=skia.Surface(int(w*ss),int(h*ss)); s.hc=s.hm.getCanvas(); s.hc.scale(ss,ss); s.hc.clear(skia.ColorBLACK); s.hair=False
    def paint(s,c,a=1,blur=0,mode=None):
        p=skia.Paint(AntiAlias=True,Color=col(c,a))
        if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur))
        if mode: p.setBlendMode(mode)
        return p
    def fill(s,q,c,a=1,blur=0,mode=None):
        s.c.drawPath(q,s.paint(c,a,blur,mode))
        if s.hair and a>.5: s.hc.drawPath(q,skia.Paint(AntiAlias=True,Color=skia.ColorWHITE))
    def grad(s,q,p0,p1,cs,st=None,a=1):
        p=skia.Paint(AntiAlias=True); p.setShader(skia.GradientShader.MakeLinear([p0,p1],[col(c,a if len(c)<4 else c[3]*a) for c in cs],st)); s.c.drawPath(q,p)
        if s.hair and a>.5: s.hc.drawPath(q,skia.Paint(AntiAlias=True,Color=skia.ColorWHITE))
    def rad(s,o,r,cs,st=None,sx=1,sy=1,mode=None):
        p=skia.Paint(AntiAlias=True); p.setShader(skia.GradientShader.MakeRadial(o,r,[col(c,c[3]) for c in cs],st))
        if mode: p.setBlendMode(mode)
        s.c.save(); s.c.translate(*o); s.c.scale(sx,sy); s.c.translate(-o[0],-o[1]); s.c.drawCircle(o,r,p); s.c.restore()
    def stroke(s,P,w,c=INK,a=1,taper=(.15,.0),n=14,wob=.0):
        """a pen line: swells in the middle, thins at the ends"""
        Q=cr(P,False,n) if len(P)>2 else [np.array(P[0],float)+(np.array(P[1],float)-np.array(P[0],float))*k/12 for k in range(13)]
        N=len(Q); L=[];R=[]
        for i,p in enumerate(Q):
            d=Q[min(i+1,N-1)]-Q[max(i-1,0)]; l=math.hypot(*d) or 1; nr=np.array([-d[1],d[0]])/l; t=i/(N-1)
            k=min(1,(t+taper[0]*.3)/max(.001,.35)) if t<.5 else 1; k=(taper[0]+(1-taper[0])*min(1,t/.30))*(taper[1]+(1-taper[1])*min(1,(1-t)/.45)); k*=1+wob*math.sin(i*1.7)
            L.append(p+nr*w*.5*k); R.append(p-nr*w*.5*k)
        s.fill(path(L+R[::-1]),c,a)
    def poly(s,L,w,c=INK,a=1):
        for p,q in zip(L,L[1:]): s.stroke([p,q],w,c,a,(1,1))
    def lock(s,P,w,c0,c1,a=1,line=None,taper=(.5,.0)):
        """one lock of hair: a ribbon with its own gradient and an ink edge"""
        Q=cr(P,False,12); N=len(Q); L=[];R=[]
        for i,p in enumerate(Q):
            d=Q[min(i+1,N-1)]-Q[max(i-1,0)]; l=math.hypot(*d) or 1; nr=np.array([-d[1],d[0]])/l; t=i/(N-1); k=(taper[0]+(1-taper[0])*min(1,t/.35))*(taper[1]+(1-taper[1])*min(1,(1-t)/.55)**.8)
            L.append(p+nr*w*.5*k); R.append(p-nr*w*.5*k)
        q=path(L+R[::-1]); s.grad(q,tuple(Q[0]),tuple(Q[-1]),[c0,mix(c0,c1,.4),c1],[0,.45,1],a)
        if line: s.stroke([tuple(L[i]) for i in range(0,N,max(1,N//7))]+[tuple(L[-1])],line,INK,.75)
    def hatch(s,q,ang,gap,w,c=INK,a=.5,jit=1.0,mask=None):
        """pen shading inside a shape; mask(x,y) in 0..1 thins it out"""
        b=q.getBounds(); s.c.save(); s.c.clipPath(q,doAntiAlias=True); cx,cy=b.centerX(),b.centerY(); R=math.hypot(b.width(),b.height())/2; d=np.array([math.cos(ang),math.sin(ang)]); n=np.array([-d[1],d[0]]); k=-R
        while k<R:
            o=np.array([cx,cy])+n*k; seg=26; t=-R
            while t<R:
                m=o+d*(t+seg/2); v=mask(*m) if mask else 1
                if v>.02 and s.r.random()<min(1,v*1.4):
                    j=s.r.uniform(-1,1)*jit; s.stroke([o+d*(t-4)+n*j,o+d*(t+seg*.5)+n*(j*.2),o+d*(t+seg+4)-n*j],w*(.45+.75*v),c,a,taper=(.2,.0),n=4)
                t+=seg*s.r.uniform(.8,1.05)
            k+=gap*s.r.uniform(.85,1.15)
        s.c.restore()
    def arr(s): return s.sf.toarray(colorType=skia.kRGBA_8888_ColorType).astype(np.float32)
def finish(A,name,size,rim=True,fade=True,seed=3,wash=.16,rimc=(150,182,240),rimd=(-1,-.75),grain=5.0):
    a=A.arr(); h,w=a.shape[:2]; c=a[...,:3].copy(); al=a[...,3]/255; rng=np.random.RandomState(seed)
    def ns(s): return cv2.resize(rng.rand(s,int(s*w/h)+1).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
    f=ns(5)*.45+ns(14)*.3+ns(46)*.25; c*=(1-wash/2+wash*f)[...,None]   # watercolour wash
    if rim:
        k=7*A.ss; M=np.float32([[1,0,-rimd[0]*k],[0,1,-rimd[1]*k]]); sh=cv2.GaussianBlur(cv2.warpAffine(al,M,(w,h)),(0,0),2.2*A.ss); r=np.clip(al-sh,0,1)*(.55+.6*f); c+=np.array(rimc,np.float32)*(r*.62)[...,None]
    pg=cv2.GaussianBlur(rng.randn(h,w).astype(np.float32),(0,0),A.ss*.7); c+=(pg*grain*1.6)[...,None]
    if fade: y=np.linspace(0,1,h)[:,None]; al=al*np.clip((1-y)/.10,0,1)**1.2
    o=np.dstack([c[...,::-1].clip(0,255),al*255]).astype(np.float32); o[...,:3]*=(al[...,None]); o=cv2.resize(o,size,interpolation=cv2.INTER_AREA); k=np.maximum(o[...,3:]/255,1e-4); o[...,:3]=np.where(o[...,3:]>1,o[...,:3]/k,o[...,:3]); cv2.imwrite(OUT+name+'.png',o.clip(0,255).astype(np.uint8)); return o
# ------------------------------------------------------------------ faces
SKIN=(214,216,232); SKS=(120,128,170)
def eye(A,o,w,h,op=1.0,look=(0,0),iris=(120,160,205),tilt=0,side=1,wide=0,tear=False,glow=0):
    """almond eye. side: +1 outer corner on the right"""
    x,y=o; hh=h*op; ic=(x-side*w*.5,y+h*.10+tilt*8); oc=(x+side*w*.52,y-h*.02-tilt*6)
    up=[ic,(x-side*w*.24,y-hh*.42+tilt*5),(x+side*w*.10,y-hh*.56-wide*6),(x+side*w*.38,y-hh*.30-tilt*3),oc]; lo=[oc,(x+side*w*.22,y+hh*.38+wide*5),(x-side*w*.10,y+hh*.46+wide*5),(x-side*w*.36,y+hh*.28),ic]
    U=cr(up,False,10); Lw=cr(lo,False,10); q=path(U+Lw[1:-1])
    if op>.12:
        A.grad(q,(x,y-hh*.6),(x,y+hh*.5),[(120,128,160),(222,226,238),(206,204,222)],[0,.42,1]); A.c.save(); A.c.clipPath(q,doAntiAlias=True); r=h*(.40 if wide<=0 else .33); i=(x+look[0]*w*.16,y-hh*.03+look[1]*h*.16)
        A.rad(i,r,[(*mix(iris,(255,255,255),.35),1),(*iris,1),(*mix(iris,INK,.55),1),(*INK,1)],[0,.45,.82,1]); 
        for k in range(26): an=k*math.tau/26+.1; A.stroke([(i[0]+math.cos(an)*r*.42,i[1]+math.sin(an)*r*.42),(i[0]+math.cos(an)*r*.86,i[1]+math.sin(an)*r*.86)],1.3,mix(iris,INK,.5),.5)
        A.c.drawCircle(i,r*(.46 if wide<=0 else .26),A.paint((4,5,12))); A.fill(blob([(ic[0],y-hh*.7),(x,y-hh*.75),(oc[0],y-hh*.7),(oc[0],y-hh*.18),(x,y-hh*.24),(ic[0],y-hh*.05)]),(10,12,28),.55,5)
        A.c.drawCircle((i[0]-r*.34,i[1]-r*.36),r*.20,A.paint((255,255,255),.95)); A.c.drawCircle((i[0]+r*.30,i[1]+r*.34),r*.10,A.paint((210,226,255),.7)); A.c.restore()
        A.stroke([tuple(p) for p in Lw[::6]]+[tuple(Lw[-1])],2.2,(60,48,72),.75)
    A.stroke([(ic[0]-side*3,ic[1]+2)]+[tuple(p) for p in (U if op>.12 else Lw[::-1])[4:-1:6]]+[(oc[0]+side*9,oc[1]+(-5 if op>.12 else 5))],7.0 if op>.12 else 5.5,INK,1,taper=(.25,.10))
    for k in range(6):
        t=.42+.11*k; U2=(U if op>.12 else Lw[::-1]); p=U2[min(len(U2)-1,int(t*len(U2)))]; d=1 if op>.12 else -1; A.stroke([tuple(p),(p[0]+side*(5+k*2.2),p[1]-d*(8+k)),(p[0]+side*(12+k*3.2),p[1]-d*(12+k*.8))],2.6,INK,.95,taper=(1,.0),n=5)
    if op>.3: A.stroke([(ic[0]+side*w*.10,y-hh*.60-6),(x,y-hh*.72-9),(oc[0]-side*4,y-hh*.42-9)],2.4,(66,58,92),.6)
    if tear:
        tx=x+side*w*.10; A.grad(path(cr([(tx-3,y+hh*.44),(tx-6,y+h*1.2),(tx-5,y+h*2.0),(tx+1,y+h*2.12),(tx+6,y+h*1.95),(tx+4,y+h*1.1),(tx+3,y+hh*.44)],True)),(tx,y),(tx,y+h*2.1),[(200,220,255,.15),(220,236,255,.85)])
def socket(A,o,rx,ry,a=.5): A.fill(blob([(o[0]+math.cos(t)*rx,o[1]+math.sin(t)*ry) for t in np.linspace(0,math.tau,9)[:-1]]),(52,40,86),a,22)
def human(name,ex,hc,iris,dress,seed):
    """hc: hair colours light, mid, dark"""
    A=Art(900,1100,2,seed); r=A.r; f=1 if name.startswith('margaux') else -1
    X=lambda x:450+(x-450)*f; P=lambda L:[(X(x),y) for x,y in L]
    hl,hmid,hd=hc
    # ---- hair behind
    A.hair=True; back=blob(P([(452,150),(590,190),(668,320),(690,500),(700,690),(668,800),(560,820),(450,790),(320,824),(236,790),(212,660),(226,480),(250,310),(330,190)])); A.grad(back,(450,150),(450,820),[mix(hd,INK,.25),mix(hd,INK,.55),mix(hd,INK,.75)])
    for i in range(46):
        t=i/45; x0=250+t*400; s_=(t-.5)*2; e=(x0+s_*70+r.uniform(-24,24),r.uniform(760,880)); A.lock(P([(450+s_*110,220),(450+s_*205,400),(x0+s_*48,620),e]),r.uniform(12,26),mix(hd,INK,.3),mix(hmid,hd,r.random()),1,1.4)
    A.hair=False
    # ---- body
    if dress=='coat':
        body=blob(P([(450,690),(560,730),(700,800),(800,900),(850,1120),(450,1180),(40,1120),(96,900),(204,800),(340,730)])); A.grad(body,(200,720),(700,1100),[(52,62,104),(30,36,66),(16,18,36)]); A.hatch(body,-.95,11,2.0,INK,.55,mask=lambda x,y:max(0,min(1,((x-450)*f+120)/420))); A.hatch(body,.35,14,1.7,INK,.4,mask=lambda x,y:max(0,min(1,((x-450)*f-40)/360)))
        A.stroke(P([(452,800),(446,920),(452,1090)]),5); [ (A.c.drawCircle((X(486),y),12,A.paint((128,136,164))),A.c.drawCircle((X(483),y-3),5,A.paint((220,226,244)))) for y in(880,980)]
        A.stroke(P([(204,800),(260,870),(300,1090)]),4,INK,.8); A.stroke(P([(700,800),(650,880),(620,1090)]),4,INK,.8)
    else:
        body=blob(P([(450,700),(545,745),(660,810),(752,905),(790,1120),(450,1180),(110,1120),(150,905),(240,810),(352,745)])); A.grad(body,(200,720),(700,1100),[(206,210,226),(140,146,182),(66,70,110)] if name=='margauxw' else [(118,124,158),(74,80,118),(34,38,66)]); A.hatch(body,-.95,12,1.9,INK,.45,mask=lambda x,y:max(0,min(1,((x-450)*f+90)/420)))
        for k in range(9): x=250+k*50; A.stroke(P([(x,1100),(x+(450-x)*.18,960),(x+(450-x)*.3,850)]),3,INK,.45)
    # ---- neck
    neck=blob(P([(402,590),(520,590),(520,690),(556,745),(450,790),(352,745),(396,690)])); A.grad(neck,(450,600),(450,780),[mix(SKS,INK,.35),mix(SKS,INK,.05)]); A.hatch(neck,-.9,8,1.7,INK,.5)
    # ---- face
    face=blob(P([(452,236),(546,262),(600,340),(606,440),(580,530),(526,606),(474,640),(424,622),(356,556),(318,470),(310,370),(356,270)])); A.grad(face,(X(330),300),(X(600),620),[(236,238,248),SKIN,(168,172,206)]); A.c.save(); A.c.clipPath(face,doAntiAlias=True)
    A.fill(blob(P([(600,250),(640,450),(560,640),(500,660),(560,560),(572,440),(560,330)])),(84,84,140),.55,16); A.fill(blob(P([(300,200),(620,200),(620,330),(450,300),(300,350)])),(60,58,104),.62,18)
    A.hatch(face,-.95,8.5,1.5,(40,40,80),.5,mask=lambda x,y:max(0,min(1,(((x-450)*f)-86)/70))); A.rad((X(372),540),52,[(214,120,140,.20),(214,120,140,0)]); A.rad((X(548),540),42,[(214,120,140,.24),(214,120,140,0)])
    n_=(X(398),462); m_=(X(530),462); socket(A,(n_[0],n_[1]+4),70,50,.55); socket(A,(m_[0],m_[1]+4),60,48,.62); A.c.restore()
    A.stroke(P([(312,380),(322,476),(360,560),(424,622),(474,640),(526,606),(582,528),(606,440)]),5.5,INK,.95,taper=(.1,.1))
    op={'blink':.05,'sad':.72,'anger':.74,'fear':1.12}.get(ex,.90); lk={'sad':(.0,.55),'anger':(.25,-.05),'fear':(.0,.0)}.get(ex,(.32,.05)); lk=(lk[0]*f,lk[1]); tl={'sad':-1.0,'anger':1.1,'fear':-.8}.get(ex,-.25); wd=1 if ex=='fear' else 0
    eye(A,n_,98,66,op,lk,iris,tl,-f,wd,ex=='sad'); eye(A,m_,84,62,op,lk,iris,tl,f,wd)
    b={'sad':(-20,8),'anger':(17,-10),'fear':(-22,-8)}.get(ex,(-3,0)); up=-14 if ex=='fear' else 0
    A.stroke(P([(442,404+b[0]+up),(396,386+up),(340,408+b[1]+up)]),10,mix(hd,INK,.55),.95,taper=(.55,.0)); A.stroke(P([(496,404+b[0]+up),(538,388+up),(582,410+b[1]+up)]),9,mix(hd,INK,.55),.95,taper=(.55,.0))
    if ex=='anger': A.stroke(P([(462,408),(466,432)]),2.6,INK,.6); A.stroke(P([(478,406),(476,430)]),2.4,INK,.6)
    A.fill(blob(P([(470,470),(486,520),(498,546),(476,552),(468,520)])),(110,108,160),.45,6); A.stroke(P([(484,506),(496,540),(478,550),(466,545)]),3.0,(48,40,70),.85); A.stroke(P([(460,546),(456,540)]),2.4,(48,40,70),.6)
    mx,my=470,590
    if ex=='fear':
        q=blob(P([(mx-20,my-6),(mx,my-15),(mx+22,my-5),(mx+18,my+16),(mx,my+24),(mx-17,my+15)])); A.fill(q,(24,10,22)); A.fill(blob(P([(mx-14,my-8),(mx+14,my-8),(mx+11,my-3),(mx-11,my-3)])),(210,208,222),.8); A.stroke(P([(mx-24,my-4),(mx-8,my-16),(mx+2,my-13),(mx+12,my-16),(mx+26,my-3)]),4,(96,40,58)); A.stroke(P([(mx-18,my+16),(mx,my+27),(mx+19,my+15)]),3.4,(96,40,58))
    else:
        d={'sad':9,'anger':7,'blink':0}.get(ex,1); A.fill(blob(P([(mx-28,my+d*.6),(mx-9,my-8),(mx+1,my-5),(mx+11,my-8),(mx+30,my+d*.6),(mx+13,my+13),(mx-10,my+13)])),(168,92,112),.85); A.stroke(P([(mx-33,my+d),(mx-10,my),(mx+1,my+3),(mx+12,my),(mx+35,my+d)]),4.2,(56,20,40)); A.stroke(P([(mx-9,my+20),(mx+13,my+20)]),2.4,(80,70,110),.5)
    # ---- scarf or collar
    if dress=='coat':
        R0,R1,R2=(214,38,44),(150,18,34),(72,8,24)
        for (y,w_,hg,s0) in ((704,196,88,1),(748,236,104,-1)):
            q=blob(P([(450-w_*.92,y-24),(450-w_*.5,y+hg*.30),(450,y+hg*.52),(450+w_*.5,y+hg*.28),(450+w_*.92,y-28),(450+w_,y+hg*.18),(450+w_*.62,y+hg*.82),(450+20,y+hg*1.12),(450-w_*.6,y+hg*.86),(450-w_,y+hg*.22)])); A.grad(q,(X(230),y),(X(690),y+hg),[R0,R1,R2]); A.hatch(q,-.7*f,9,1.9,(40,2,14),.6,mask=lambda x,yy:max(0,min(1,((x-450)*f+40)/250)))
            for k in range(7): t=(k-3)/3.2; A.stroke(P([(450+t*w_*.9,y+hg*(.05+.25*(1-t*t))),(450+t*w_*.74+18,y+hg*(.35+.3*(1-t*t))),(450+t*w_*.58,y+hg*(.62+.42*(1-t*t)))]),3.4,(48,2,16),.75)
            A.stroke(P([(450-w_*.92,y-24),(450-w_*.5,y+hg*.30),(450,y+hg*.52),(450+w_*.5,y+hg*.28),(450+w_*.92,y-28)]),5); A.stroke(P([(450-w_,y+hg*.22),(450-w_*.6,y+hg*.86),(470,y+hg*1.12),(450+w_*.62,y+hg*.82),(450+w_,y+hg*.18)]),5.5)
        q=blob(P([(300,815),(372,832),(388,960),(372,1100),(286,1100),(276,960)])); A.grad(q,(X(280),800),(X(390),1100),[R0,R1,R2]); A.hatch(q,-.7*f,9,1.8,(40,2,14),.55); A.stroke(P([(300,815),(276,960),(286,1100)]),4.5); A.stroke(P([(372,832),(388,960),(372,1100)]),4.5); A.stroke(P([(332,840),(330,960),(334,1090)]),3,(48,2,16),.7)
    else:
        if name=='margauxw':   # a burial dress: lace at the throat, no colour anywhere
            for k in range(13): t=(k-6)/6; A.fill(blob([(450+t*120+math.cos(u)*17,762+34*(1-t*t)+math.sin(u)*20) for u in np.linspace(0,6.28,9)[:-1]]),(232,234,244)); A.stroke([(450+t*120-12,770+34*(1-t*t)),(450+t*120,784+34*(1-t*t)),(450+t*120+12,770+34*(1-t*t))],2.6,INK,.7)
        for sg in(() if name=='margauxw' else (-1,1)):
            q=blob(P([(452,770),(452+sg*70,722),(452+sg*122,742),(452+sg*150,812),(452+sg*86,850),(452+sg*22,812)])); A.grad(q,(450,720),(450,850),[(236,238,248),(176,182,212)]); A.hatch(q,.9*sg,9,1.5,(50,50,90),.4,mask=lambda x,y:max(0,min(1,(y-770)/80))); A.stroke(P([(452,770),(452+sg*70,722),(452+sg*122,742),(452+sg*150,812),(452+sg*86,850),(452+sg*22,812),(452,772)]),4.2)
        if name!='margauxw': A.c.drawCircle((450,792),15,A.paint((40,60,130))); A.c.drawCircle((446,787),6,A.paint((190,214,255))) if name!='margauxw' else None
    # ---- hair in front: side locks, crown, fringe
    A.hair=True
    for sd in(-1,1):
        for i in range(15):
            t=i/14; top=(450+sd*(10+t*70),188+t*34); x1=450+sd*(150+t*30-(1-t)*4); x2=450+sd*(168+t*62+r.uniform(-8,8)); y2=r.uniform(690,860)-(1-t)*90; sh=(1 if sd<0 else .0); c0=mix(hmid,hl,.55*(1-t)+.2*sh); A.lock(P([top,(450+sd*(120+t*34),260),(x1+sd*16,400),(x2,570),(x2+sd*r.uniform(-34,24),y2)]),r.uniform(17,32),c0,mix(hd,hmid,.35+.4*sh),1,2.0,(.45,.0))
    part=432
    cap=blob(P([(450,150),(556,170),(628,250),(652,372),(590,330),(540,262),(450,232),(360,262),(312,330),(250,384),(270,262),(344,176)])); A.grad(cap,(450,150),(450,380),[mix(hmid,hl,.45),mix(hd,hmid,.65),mix(hd,hmid,.3)])
    for i in range(34): t=i/33; sd=(t-.5)*2; A.stroke(P([(part+sd*26,158),(450+sd*120,186+abs(sd)*20),(450+sd*186,290+abs(sd)*24)]),2.0,mix(hd,INK,.35),.55)
    for i in range(17):
        t=i/16; e=(322+t*276+r.uniform(-12,12),r.uniform(346,398)+70*abs(t-.42)+(34 if i%5==1 else 0)); m=(part+(e[0]-part)*.86,272-10*abs(t-.4)); A.lock(P([(part+ (t-.36)*52,176),((part+(e[0]-part)*.5),206),m,e]),r.uniform(24,40),mix(hmid,hl,.35+.6*r.random()),mix(hmid,hl,.10+.45*r.random()),1,2.0,(.55,.0))
    for i in range(26): t=i/25; A.stroke(P([(part+(t-.4)*70,180),(part+(t-.42)*250,214),(part+(t-.42)*320,300)]),1.6,mix(hd,INK,.4),.5)
    for i in range(12): t=i/11; A.stroke(P([(338+t*70,246-t*30),(326+t*66,282-t*18),(322+t*60,316-t*8)]),4.0,(255,255,255) if name.startswith('margaux') else (150,164,214),.42)
    for i in range(9): sd=r.choice((-1,1)); y=r.uniform(180,520); x=450+sd*(130+(y-180)*.24); A.stroke(P([(x,y),(x+sd*r.uniform(20,40),y+30),(x+sd*r.uniform(20,60),y+r.uniform(70,130))]),2.2,hmid,.9)
    A.hair=False
    if name=='elodie':   # the blue ribbon
        o=(X(640),268); B0,B1=(96,140,232),(34,54,130)
        for L in ([(0,0),(40,-62),(112,-78),(122,-18),(60,14)],[(0,4),(70,26),(116,78),(70,96),(14,40)]): q=blob([(o[0]+x*f,o[1]+y) for x,y in L]); A.grad(q,o,(o[0]+110*f,o[1]+40),[B1,B0,B1]); A.stroke([(o[0]+x*f,o[1]+y) for x,y in L]+[o],4)
        for L in ([(4,8),(10,90),(-14,190),(8,290)],[(10,6),(44,100),(36,210),(66,300)]): A.lock([(o[0]+x*f,o[1]+y) for x,y in L],26,B0,B1,1,3,(.8,.5))
        A.c.drawCircle(o,17,A.paint(B0)); A.c.drawCircle((o[0]-4,o[1]-4),8,A.paint((170,200,255),.8))
    return A
PORC=((250,250,255),(206,210,230),(138,144,182))
def porcelain(A,q,x0,x1,cracks,seed=2):
    """a glazed mask: cold light, a hatched shadow side, hairline cracks"""
    r=random.Random(seed); A.grad(q,(x0,300),(x1,640),[PORC[0],PORC[1],PORC[2]]); A.c.save(); A.c.clipPath(q,doAntiAlias=True); A.fill(blob([(x1-20,220),(x1+60,440),(x1-30,660),(x1-120,700),(x1-70,560),(x1-52,430)]),(60,58,110),.55,20); A.fill(blob([(x0,200),(x1,200),(x1,300),((x0+x1)/2,282),(x0,306)]),(40,38,80),.7,18); A.c.restore()
    for (o,an,n) in cracks:
        p=o; L=[p]
        for k in range(n): an+=r.uniform(-.5,.5); p=(p[0]+math.cos(an)*17,p[1]+math.sin(an)*17); L.append(p); 
        A.stroke(L,3.2,(40,38,70),.9,taper=(1,.0),n=5)
        for k in (n//3,2*n//3): b=an+r.choice((-1,1))*.9; A.stroke([L[k],(L[k][0]+math.cos(b)*22,L[k][1]+math.sin(b)*22),(L[k][0]+math.cos(b)*42,L[k][1]+math.sin(b)*36)],2.2,(40,38,70),.8,taper=(1,.0),n=5)
def hole(A,o,rx,ry,rot=0,glint=True):
    """an eye hole with something very small and wet a long way in"""
    P=[(o[0]+math.cos(t)*rx*math.cos(rot)-math.sin(t)*ry*math.sin(rot),o[1]+math.cos(t)*rx*math.sin(rot)+math.sin(t)*ry*math.cos(rot)) for t in np.linspace(0,math.tau,13)[:-1]]
    A.fill(blob([(o[0]+(x-o[0])*1.35,o[1]+(y-o[1])*1.45) for x,y in P]),(48,42,92),.5,9); A.fill(blob(P),(3,4,10)); A.stroke(P[6:]+[P[0]],5,INK,1,(.2,.2)); A.stroke(P[0:7],2.4,(190,196,224),.55,(.2,.2))
    if glint: A.c.drawCircle((o[0]+3,o[1]+3),5.5,A.paint((190,216,255),.95)); A.c.drawCircle((o[0]+3,o[1]+3),14,A.paint((130,170,255),.28,5))
def cloak(A,c,w=1.0,top=720,hat=True):
    q=blob([(450,top-20),(560,top+16),(450+250*w,top+96),(450+345*w,top+200),(450+395*w,1120),(450,1180),(450-395*w,1120),(450-345*w,top+200),(450-250*w,top+96),(340,top+16)]); A.grad(q,(200,top),(700,1100),c); A.hatch(q,-.95,11,2.0,INK,.6,mask=lambda x,y:max(0,min(1,(x-330)/420))); A.hatch(q,.4,14,1.6,INK,.45,mask=lambda x,y:max(0,min(1,(x-460)/340))); 
    A.stroke([(450-250*w,top+96),(450-170*w,top+210),(450-150*w,1090)],4,INK,.8); A.stroke([(450+250*w,top+96),(450+180*w,top+210),(450+160*w,1090)],4,INK,.8); return q
def wrap(A,y,w,h,c,seed=1):
    r=random.Random(seed)
    for k,(yy,ww) in enumerate(((y,w*.84),(y+h*.55,w))):
        q=blob([(450-ww*.92,yy-18),(450,yy+h*.42),(450+ww*.92,yy-22),(450+ww,yy+h*.2),(450+ww*.6,yy+h*.78),(452,yy+h*1.05),(450-ww*.6,yy+h*.8),(450-ww,yy+h*.22)]); A.grad(q,(260,yy),(680,yy+h),c); A.hatch(q,-.8,9,1.8,INK,.6,mask=lambda x,z:max(0,min(1,(x-400)/260)))
        for j in range(8): t=(j-3.5)/3.6; A.stroke([(450+t*ww*.9,yy+h*(.02+.26*(1-t*t))),(450+t*ww*.74+14,yy+h*.5),(450+t*ww*.6,yy+h*(.6+.36*(1-t*t)))],3.2,INK,.7)
        A.stroke([(450-ww*.92,yy-18),(450,yy+h*.42),(450+ww*.92,yy-22)],4.5); A.stroke([(450-ww,yy+h*.22),(450-ww*.6,yy+h*.8),(452,yy+h*1.05),(450+ww*.6,yy+h*.78),(450+ww,yy+h*.2)],5)
def tophat(A,o,w,h,brim,c,band=None,lean=0):
    if w<200:   # small figures: draw the big hat, scaled
        k=w/270.0; A.c.save(); A.c.translate(*o); A.c.scale(k,k); tophat(A,(0,0),270,h/k,brim/k,c,band,lean); A.c.restore(); return
    x,y=o; q=path(cr([(x-w*.5,y),(x-w*.47+lean*.5,y-h*.5),(x-w*.54+lean,y-h),(x+lean,y-h-14),(x+w*.54+lean,y-h),(x+w*.47+lean*.5,y-h*.5),(x+w*.5,y),(x,y+22)],True)); A.grad(q,(x-w*.5,y),(x+w*.5,y),c); A.hatch(q,1.45,9,1.9,INK,.6,mask=lambda a,b:max(0,min(1,(a-x+w*.12)/(w*.5)))); A.stroke([(x-w*.5,y),(x-w*.47+lean*.5,y-h*.5),(x-w*.54+lean,y-h),(x+lean,y-h-14),(x+w*.54+lean,y-h),(x+w*.47+lean*.5,y-h*.5),(x+w*.5,y)],5.5,INK,1,(.6,.6))
    if band: b=blob([(x-w*.50,y-46),(x,y-26),(x+w*.50,y-46),(x+w*.50,y-6),(x,y+18),(x-w*.50,y-6)]); A.grad(b,(x-w*.5,y),(x+w*.5,y),band)
    q=blob([(x-brim,y-14),(x-w*.6,y+6),(x,y+18),(x+w*.6,y+6),(x+brim,y-18),(x+brim*.9,y+14),(x+w*.4,y+42),(x-w*.4,y+44),(x-brim*.9,y+16)]); A.grad(q,(x-brim,y),(x+brim,y),c); A.stroke([(x-brim,y-14),(x-brim*.9,y+16),(x-w*.4,y+44),(x+w*.4,y+42),(x+brim*.9,y+14),(x+brim,y-18)],5.5,INK,1,(.3,.3))
def watchman():
    A=Art(900,1100,2,21); r=A.r; cloak(A,[(58,66,100),(32,36,64),(16,18,34)],1.0)
    for sd in(-1,1):
        for i in range(12): t=i/11; A.lock([(450+sd*118,330+t*30),(450+sd*(160+t*26),440),(450+sd*(168+t*30),560),(450+sd*(150+t*46+r.uniform(-10,10)),r.uniform(640,720))],22,(214,220,240),(120,128,166),1,2)
    A.fill(blob([(340,330),(560,330),(580,560),(530,690),(450,720),(370,690),(322,560)]),(20,20,38)); wrap(A,690,230,96,[(176,182,206),(116,122,156),(56,58,92)],3)
    q=blob([(450,262),(560,290),(590,400),(570,530),(520,630),(450,672),(382,630),(330,530),(310,400),(342,290)]); porcelain(A,q,320,590,[((560,352),1.9,8),((372,640),-1.4,5)]); A.stroke([(310,400),(330,530),(382,630),(450,672),(520,630),(570,530),(590,400)],5.5,INK,1,(.2,.2)); hole(A,(394,432),34,24,.12); hole(A,(506,432),34,24,-.12)
    A.stroke([(446,470),(438,540),(452,560),(468,552)],3.4,(60,58,100),.8); A.stroke([(404,604),(430,612),(452,606),(476,612),(500,602)],4.4,(50,40,70),.95); A.stroke([(352,392),(392,378),(430,392)],3.2,(70,66,110),.7); A.stroke([(470,392),(508,378),(548,392)],3.2,(70,66,110),.7)
    tophat(A,(450,300),270,250,236,[(70,78,116),(34,38,66),(14,16,30)],[(96,22,34),(60,12,26),(26,6,16)]); finish(A,'po_watchman',SIZE,seed=8)
def bastien():
    A=Art(900,1100,2,23); r=A.r; cloak(A,[(76,86,96),(42,52,66),(20,24,36)],.80,750)
    for i in range(26): t=i/25; x=318+t*264; A.lock([(450+(x-450)*.6,300),(x+(-22 if x<450 else 22),420),(x+(-34 if x<450 else 34)+r.uniform(-8,8),r.uniform(520,620))],24,(112,78,58),(50,32,34),1,2)
    A.fill(blob([(350,360),(550,360),(560,560),(510,700),(450,720),(390,700),(340,560)]),(20,20,38)); wrap(A,704,196,92,[(214,158,72),(156,98,42),(74,42,30)],5)
    q=blob([(450,306),(548,330),(576,430),(556,552),(508,636),(450,664),(394,636),(344,552),(326,430),(354,330)]); porcelain(A,q,330,580,[((388,344),1.2,7)],4); A.stroke([(326,430),(344,552),(394,636),(450,664),(508,636),(556,552),(576,430)],5.2,INK,1,(.2,.2)); hole(A,(398,470),30,34,0); hole(A,(504,470),30,34,0)
    A.grad(blob([(398,520),(411,560),(398,584),(385,560)]),(398,520),(398,584),[(70,110,214),(36,60,150)]); A.stroke([(446,512),(440,552),(456,562)],3,(60,58,100),.7); A.fill(blob([(430,606),(452,598),(474,606),(466,620),(440,620)]),(24,14,30)); 
    for sd in(-1,1): A.rad((450+sd*84,556),34,[(220,120,120,.34),(220,120,120,0)])
    tophat(A,(456,342),222,310,176,[(82,86,104),(44,46,64),(18,18,32)],[(190,130,52),(120,74,36),(50,28,24)],22)
    for i in range(6): A.stroke([(360+i*36,150-r.uniform(0,40)),(372+i*36,180)],3,INK,.5)
    finish(A,'po_bastien',SIZE,seed=9)
def corbeau():
    A=Art(900,1100,2,25); r=A.r; cloak(A,[(44,44,70),(24,24,44),(12,12,24)],1.02)
    A.hair=False
    for row in range(9):
        y=744+row*46; w=190+row*34
        for i in range(15+row):
            t=(i+.5*(row%2))/(14+row); x=450+(t-.5)*2*w+r.uniform(-8,8); L=r.uniform(70,104); an=(t-.5)*1.0; e=(x+math.sin(an)*L,y+math.cos(an)*L); kk=max(0,min(1,(x-250)/420)); c=mix((66,68,108),(26,26,48),kk); A.lock([(x,y),((x+e[0])/2+4,(y+e[1])/2),e],36,mix(c,(110,120,180),.28*(1-kk)),mix(c,INK,.55),1,2.6,(.6,.0)); A.stroke([(x,y+6),e],1.6,mix((120,126,170),(56,56,88),kk),.6)
    for sd in(-1,1):
        for i in range(16): t=i/15; A.lock([(450+sd*(20+t*80),236+t*26),(450+sd*(150+t*30),340),(450+sd*(176+t*36),520),(450+sd*(156+t*60+r.uniform(-12,12)),r.uniform(680,800))],26,(168,172,196),(74,76,110),1,2)
    A.fill(blob([(340,320),(560,320),(580,560),(530,690),(450,720),(370,690),(322,560)]),(20,20,38))
    q=blob([(450,252),(556,282),(586,392),(560,520),(500,584),(450,596),(400,584),(340,520),(314,392),(344,282)]); porcelain(A,q,320,590,[((548,330),2.2,7),((360,320),.9,5)],6); A.stroke([(314,392),(340,520),(400,584),(450,596),(500,584),(560,520),(586,392)],5.5,INK,1,(.2,.2))
    hole(A,(386,420),32,30,.2); hole(A,(514,420),32,30,-.2)
    b=blob([(404,470),(450,440),(496,470),(500,540),(478,650),(452,770),(436,772),(424,650),(402,540)]); A.grad(b,(400,460),(500,700),[(236,232,226),(190,182,184),(84,78,104)]); A.hatch(b,-.9,8,1.7,INK,.6,mask=lambda x,y:max(0,min(1,(x-446)/40))); A.stroke([(404,470),(402,540),(424,650),(444,776)],5.5,INK,1,(.3,.0)); A.stroke([(496,470),(500,540),(478,650),(444,776)],5.5,INK,1,(.3,.0)); A.stroke([(450,452),(456,560),(450,700)],3,(80,70,96),.7); [A.stroke([(432,540+k*0),(426,552),(432,562)],3.4) or A.stroke([(472,540),(478,552),(472,562)],3.4) for k in(0,)]
    for i in range(18): t=i/17; A.lock([(432+(t-.4)*60,206),(380+t*150,232),(322+t*262,300+20*math.sin(i)),(306+t*292,r.uniform(340,390))],30,(196,200,220),(104,108,140),1,2,(.6,.0))
    finish(A,'po_corbeau',SIZE,seed=10)
def skull(A,o=(450,560),k=1.0,blood=True,glow=(120,170,255)):
    """the Keeper: a stag's skull, antlers hung with little white bells"""
    r=A.r; X=lambda x,y:(o[0]+x*k,o[1]+y*k); B=lambda L:blob([X(*p) for p in L]); S=lambda L,w,c=INK,a=1,tp=(.2,.0):A.stroke([X(*p) for p in L],w*k,c,a,tp)
    for sd in(-1,1):
        for pts,w in (([(60,-170),(120,-260),(196,-340),(230,-460),(214,-590)],44),([(150,-296),(230,-330),(306,-400),(330,-490)],27),([(214,-400),(160,-470),(136,-560)],24),([(228,-450),(300,-520),(336,-610)],22),([(120,-262),(96,-330),(104,-404)],20),([(306,-404),(362,-420),(404,-476)],16)):
            L=[X(sd*x,y) for x,y in pts]; A.lock(L,w*k,(224,220,224),(110,108,140),1,3.4*k,(1,.0)); 
            for j in range(5): t=j/5; p=cr(L,False,8); q=p[int(t*len(p))]; A.stroke([tuple(q),(q[0]+9*k,q[1]-22*k)],2*k,(70,66,96),.6)
    for sd in(-1,1): A.lock([X(sd*96,-120),X(sd*190,-120),X(sd*236,-70)],40*k,(150,146,160),(70,66,90),1,3*k,(1,.1))
    q=B([(0,-190),(92,-172),(136,-90),(128,10),(92,90),(74,220),(66,320),(36,372),(0,382),(-36,372),(-66,320),(-74,220),(-92,90),(-128,10),(-136,-90),(-92,-172)]); A.grad(q,X(-120,-160),X(110,360),[(248,246,250),(200,198,214),(110,108,146)]); A.c.save(); A.c.clipPath(q,doAntiAlias=True); A.fill(B([(150,-200),(160,200),(80,400),(30,400),(56,200),(76,0),(70,-120)]),(54,50,96),.6,16*k); A.fill(B([(-20,80),(20,80),(26,300),(0,340),(-26,300)]),(90,86,130),.35,12*k); A.hatch(q,-.95,9*k,1.8*k,INK,.55,mask=lambda x,y:max(0,min(1,((x-o[0])/k-24)/80))); A.c.restore()
    S([(0,-190),(-92,-172),(-136,-90),(-128,10),(-92,90),(-74,220),(-66,320),(-36,372),(0,382),(36,372),(66,320),(74,220),(92,90),(128,10),(136,-90),(92,-172),(0,-190)],7,INK,1,(.6,.6))
    for sd in(-1,1):
        e=[(sd*46,-44),(sd*84,-72),(sd*124,-48),(sd*120,2),(sd*84,24),(sd*50,2)]; A.fill(B([(x*1.08,y*1.1) for x,y in e]),(40,34,70),.6,8*k); A.fill(B(e),(3,4,10)); S(e+[e[0]],5,INK); c=X(sd*84,-20); A.rad(c,56*k,[(*glow,.95),(*glow,.35),(*glow,0)],[0,.35,1]); A.c.drawCircle(c,9*k,A.paint((240,248,255)))
        n=[(sd*8,214),(sd*32,232),(sd*38,290),(sd*20,322),(sd*8,300)]; A.fill(B(n),(6,6,16)); S([(sd*104,60),(sd*70,96),(sd*58,150)],4,(70,66,100),.8); S([(sd*12,-150),(sd*20,-60),(sd*14,40),(sd*18,150)],3,(80,76,110),.6)
        for j in range(5): S([(sd*(10+j*11),366-j*4),(sd*(10+j*11),344-j*5)],3.4,INK,.9)
    for L in ([(30,-186),(20,-140),(44,-108),(30,-66)],[(-70,-160),(-54,-120),(-72,-96)]): S(L,4,INK,.9,(1,.0))
    if blood:
        for x,y0,l,w in((-84,16,150,13),(-66,20,92,8),(84,16,190,14),(104,8,96,8),(22,318,96,11),(-14,372,70,9),(58,20,60,6)): S([(x,y0),(x+4,y0+l*.5),(x+1,y0+l)],w,(150,14,24),1,(.8,.5)); A.c.drawCircle(X(x+1,y0+l),w*.62*k,A.paint((176,22,32)))
def keeper_po():
    A=Art(900,1100,2,27); cloak(A,[(48,64,60),(28,36,40),(12,14,24)],1.05,790)
    for i in range(60): x=A.r.uniform(150,750); y=A.r.uniform(860,1080); A.lock([(x,y),(x+A.r.uniform(-20,20),y+40),(x+A.r.uniform(-30,30),y+90)],14,(66,88,76),(20,26,30),.8,1.6)
    skull(A,(450,640),.98); finish(A,'po_keeper',SIZE,seed=12)
def bells(): pass
def scare(n='po_weeper'):
    """the face behind the glass: long, white, open"""
    A=Art(1280,720,2,31); r=A.r; A.c.clear(col((3,3,8))); cx=640
    for i in range(70): t=i/69; sd=-1 if i%2 else 1; A.lock([(cx+sd*(20+t*60),-60),(cx+sd*(180+t*60),120),(cx+sd*(196+t*150),420),(cx+sd*(150+t*300+r.uniform(-30,30)),800)],r.uniform(20,40),(40,42,66),(8,8,18),1,2)
    q=blob([(cx,-40),(cx+130,0),(cx+176,160),(cx+160,360),(cx+110,560),(cx+50,690),(cx,712),(cx-50,690),(cx-110,560),(cx-160,360),(cx-176,160),(cx-130,0)]); A.grad(q,(cx-160,0),(cx+160,640),[(236,238,248),(176,180,206),(84,86,126)]); A.hatch(q,-.95,9,2,INK,.55,mask=lambda x,y:max(0,min(1,abs(x-cx)/120-.45)))
    for sd in(-1,1):
        e=[(cx+sd*34,226),(cx+sd*80,176),(cx+sd*136,206),(cx+sd*140,276),(cx+sd*88,316),(cx+sd*40,284)]; A.fill(blob([(cx+sd*84+(x-cx-sd*84)*1.35,246+(y-246)*1.4) for x,y in e]),(40,20,44),.75,16); A.fill(blob(e),(1,1,4)); A.stroke(e+[e[0]],7,INK); A.c.drawCircle((cx+sd*80,250),6,A.paint((255,255,255))); A.c.drawCircle((cx+sd*80,250),20,A.paint((255,120,110),.35,7))
        for j in range(5): x=cx+sd*(52+j*18); L=r.uniform(140,380); A.stroke([(x,290),(x+sd*6,290+L*.5),(x+sd*2,290+L)],r.uniform(6,15),(120,8,18),1,(.9,.3))
        A.stroke([(cx+sd*30,150),(cx+sd*84,128),(cx+sd*150,166)],7,(60,54,90),.8)
    m=blob([(cx-44,410),(cx,372),(cx+44,410),(cx+60,520),(cx+36,640),(cx,672),(cx-36,640),(cx-60,520)]); A.fill(blob([(cx-60,400),(cx,350),(cx+60,400),(cx+84,520),(cx+40,680),(cx-40,680),(cx-84,520)]),(50,20,46),.7,16); A.fill(m,(2,1,5)); A.stroke([(cx-44,410),(cx,372),(cx+44,410),(cx+60,520),(cx+36,640),(cx,672),(cx-36,640),(cx-60,520),(cx-44,410)],6)
    for j in range(9): t=(j-4)/4.4; x=cx+t*42; A.lock([(x,392+abs(t)*26),(x+1,414+abs(t)*22),(x,r.uniform(430,456)+abs(t)*10)],11,(222,216,206),(150,136,130),1,1.8,(1,.1))
    for y in range(5): A.stroke([(cx-50+y*3,430+y*48),(cx,418+y*50),(cx+52-y*3,434+y*48)],2.6,(60,20,34),.6)
    finish(A,n,(1920,1080),rim=False,fade=False,seed=4,wash=.3)
def hairmask(A,name):
    m=A.hm.toarray(colorType=skia.kRGBA_8888_ColorType)[...,0].astype(np.float32); al=A.arr()[...,3]/255; m=cv2.GaussianBlur(m*al,(0,0),4*A.ss); cv2.imwrite(OUT+name+'.png',cv2.resize(m,(450,550),interpolation=cv2.INTER_AREA).clip(0,255).astype(np.uint8))
SIZE=(1350,1650)
def portraits(only=None):
    M=((250,250,255),(176,184,210),(84,92,132)); E=((104,112,160),(46,48,82),(18,18,36))
    for n,hc,ir,dr,xs in (('margaux',M,(128,170,214),'coat',('neutral','sad','anger','fear','blink')),('margauxw',M,(128,170,214),'dress',('neutral','sad','anger','fear','blink')),('elodie',E,(92,112,150),'dress',('neutral','sad','fear','blink'))):
        for ex in xs:
            if only and only!=n+'_'+ex: continue
            A=human(n,ex,hc,ir,dr,7 if n.startswith('margaux') else 11); finish(A,'po_%s%s'%(n,'' if ex=='neutral' else '_'+ex),SIZE,seed=5); print(n,ex,flush=True)
            if ex=='neutral' and n!='margauxw': hairmask(A,'po_%s_h'%n)
    if only in(None,'masks'): [f() for f in (watchman,bastien,corbeau,keeper_po,scare)]
# ------------------------------------------------------------------ cutscene pictures, 1920x1080 in layers: NAME_0 (back, opaque), NAME_1, NAME_2 (nearer, transparent)
W_,H_=1920,1080
def ns(rng,s,w=W_,h=H_): return cv2.resize(rng.rand(s,int(s*w/h)+1).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
def sky(seed,top,low,stars=700,clouds=.5,moon=None,cloudc=(70,84,130)):
    """painted night: brushed gradient, stars, torn cloud, a moon with a face of craters"""
    rng=np.random.RandomState(seed); y=np.linspace(0,1,H_)[:,None]; f=ns(rng,4)*.5+ns(rng,9)*.3+ns(rng,26)*.2; t=np.clip(y+.22*(f-.5),0,1)[...,None]; im=np.array(top,np.float32)*(1-t)+np.array(low,np.float32)*t
    st=np.zeros((H_,W_),np.float32)
    for k in range(stars): x,yy=rng.randint(4,W_-4),int(rng.rand()**1.5*H_*.86); b=rng.rand()**3; cv2.circle(st,(x,yy),1 if b<.6 else 2,float(.25+.75*b),-1,cv2.LINE_AA)
    im+=(st+cv2.GaussianBlur(st,(0,0),3)*1.6)[...,None]*np.array((226,234,255),np.float32)*.85
    if moon:
        (mx,my,r,c)=moon; Y,X=np.mgrid[0:H_,0:W_].astype(np.float32); d=np.hypot(X-mx,Y-my); im+=np.array(c,np.float32)*(np.exp(-np.maximum(0,d-r)/(r*.55))*.34)[...,None]; m=np.clip((r-d)+.5,0,1)[...,None]
        cr_=ns(rng,14)*.4+ns(rng,34)*.35+ns(rng,80)*.25; sh=np.clip(1.08-.42*((X-mx)*.5+(Y-my)*.7)/r*.6,0,1.2); disc=np.array(c,np.float32)*(.66+.55*cr_)[...,None]*sh[...,None]
        for k in range(16): a=rng.rand()*6.28; q=rng.rand()**.5*r*.86; rr=r*rng.uniform(.04,.15); dd=np.hypot(X-mx-math.cos(a)*q,Y-my-math.sin(a)*q); disc*=(1-.24*np.clip((rr-dd)/6,0,1)+.12*np.exp(-((dd-rr)/5)**2))[...,None]
        im=im*(1-m)+disc*m
    if clouds:
        w=ns(rng,3)*.4+ns(rng,8)*.3+ns(rng,20)*.2+ns(rng,48)*.1; w=cv2.resize(w[:, :],(W_,H_)); k=np.clip((w-.52)*4.2,0,1)[...,None]*clouds; lit=np.clip((np.roll(w,-9,0)-w)*9+.35,0,1)[...,None]; im=im*(1-k)+k*(np.array(cloudc,np.float32)*(.35+1.1*lit))
    return im
def save0(im,name,seed=1):
    rng=np.random.RandomState(seed); im=im+cv2.GaussianBlur(rng.randn(H_,W_).astype(np.float32),(0,0),.8)[...,None]*9; Y,X=np.mgrid[0:H_,0:W_]; v=np.clip(1.12-.62*((X/W_-.5)**2*2.0+(Y/H_-.5)**2*2.2),0,1); cv2.imwrite(OUT+name+'.png',(im*v[...,None])[...,::-1].clip(0,255).astype(np.uint8))
def layer(A,name,**k): return finish(A,name,(W_,H_),fade=False,**k)
def house(A,x,y,w,h,lean,c,win=None,seed=0):
    r=random.Random(seed); L=lambda u,v:(x+u*w+lean*v*h*.18,y-v*h); q=path([L(-.5,0),L(-.5,.56),L(.5,.56),L(.5,0)]); A.grad(q,L(0,.6),L(0,0),[c,mix(c,INK,.6)]); A.hatch(q,1.4,9,1.6,INK,.5,mask=lambda a,b:max(0,min(1,(a-x)/(w*.5))))
    q=path(cr([L(-.66,.52),L(-.34,.80),L(.02,1.06),L(.36,.78),L(.66,.50),L(.0,.60)],True,6)); A.grad(q,L(-.5,1),L(.5,.5),[mix(c,(120,134,190),.28),mix(c,INK,.55)]); A.stroke([L(-.66,.52),L(-.34,.80),L(.02,1.06),L(.36,.78),L(.66,.50)],5,INK,1,(.4,.4))
    A.fill(path([L(.20,.80),L(.20,1.10),L(.32,1.10),L(.32,.74)]),mix(c,INK,.45))
    for u,v,lit in (win or [(-.22,.30,0),(.20,.30,0),(.0,.66,0)]):
        a,b=L(u,v); ww=w*.085; hh=h*.075; q=path([(a-ww,b-hh),(a+ww,b-hh),(a+ww,b+hh),(a-ww,b+hh)])
        if lit: A.rad((a,b),ww*5.5,[(255,196,110,.55),(255,170,80,0)]); A.fill(q,(255,214,140)); 
        else: A.fill(q,mix(INK,c,.25))
        A.stroke([(a,b-hh),(a,b+hh)],2.6,INK); A.stroke([(a-ww,b),(a+ww,b)],2.6,INK); A.stroke([(a-ww,b-hh),(a+ww,b-hh),(a+ww,b+hh),(a-ww,b+hh),(a-ww,b-hh)],3,INK,1,(1,1),3)
def tree(A,x,y,h,c,seed,w=26):
    r=random.Random(seed)
    def br(p,an,l,w,d):
        e=(p[0]+math.cos(an)*l,p[1]+math.sin(an)*l); m=((p[0]+e[0])/2+r.uniform(-.12,.12)*l,(p[1]+e[1])/2+r.uniform(-.1,.1)*l); A.lock([p,m,e],w,c,c,1,None,(1,.55 if d else .0))
        if d: [br(e if k else m,an+(k-.8)*r.uniform(.45,.75)+r.uniform(-.2,.2),l*r.uniform(.55,.78),w*.58,d-1) for k in range(3)]
    br((x,y),-math.pi/2+r.uniform(-.14,.14),h*.36,w,4)
def girl(A,o,h,who,arms=((-.5,.9),(.5,.9)),rot=0,float_=0,lantern=False,kneel=False,face=True,seed=0):
    """small full figure. arms: direction of each arm, unit vector-ish"""
    r=random.Random(seed); k=h/300.0; M=who=='m'; A.c.save(); A.c.translate(*o); A.c.rotate(rot); A.c.scale(k,k); c0,c1=((62,76,124),(22,26,52)) if M else ((176,182,214),(84,88,130)); hr=((236,240,252),(150,160,196)) if M else ((62,62,98),(24,24,46)); f=float_
    if not kneel:
        for s_ in(-1,1): A.lock([(s_*16,-80),(s_*18+f*8*s_,-40),(s_*20+f*20*s_,-4+f*6)],17,(44,40,60),(20,18,32),1,2,(1,.7))
    y0=-6 if kneel else -66
    for i in range(22 if f else 0): t=(i-10.5)/10.5; w=r.uniform(-14,14); A.lock([(t*30,-262),(t*62+w,-322),(t*88-w*1.6,-372-f*r.uniform(0,30)),(t*130+w*2,-420-f*r.uniform(0,90))],15,hr[0],mix(hr[0],hr[1],.8),1,1.3,(1,.0))
    q=blob([(0,-214),(28,-204),(44,-130),(74+f*10,y0),(0,y0+12),(-74-f*10,y0),(-44,-130),(-28,-204)]); 
    for s_,(ax,ay) in zip((-1,1),arms):
        A.lock([(s_*24,-196),(s_*24+ax*44,-196+ay*44),(s_*24+ax*92,-196+ay*88)],21,c0,c1,1,2.2,(1,.75)); hx,hy=s_*24+ax*98,-196+ay*94; A.c.drawCircle((hx,hy),8.5,A.paint(SKIN))
        if lantern and s_==1: A.rad((hx,hy+34),120,[(255,196,110,.75),(255,150,60,.25),(255,150,60,0)],[0,.35,1]); A.fill(path([(hx-13,hy+16),(hx+13,hy+16),(hx+15,hy+50),(hx-15,hy+50)]),(255,220,150)); A.stroke([(hx-13,hy+16),(hx+13,hy+16),(hx+15,hy+50),(hx-15,hy+50),(hx-13,hy+16)],3.4,INK,1,(1,1),3); A.stroke([(hx-9,hy+16),(hx,hy-2),(hx+9,hy+16)],2.6,INK,1,(1,1))
    A.grad(q,(-60,-200),(60,-60),[c0,c1]); A.hatch(q,-.95,7,1.5,INK,.55,mask=lambda x,y:max(0,min(1,(x+6)/40))); A.stroke([(-74-f*10,y0),(-44,-130),(-28,-204),(0,-214),(28,-204),(44,-130),(74+f*10,y0)],3,INK)
    A.fill(blob([(0,-292),(34,-274),(44,-240),(42,-196),(30,-176),(-30,-176),(-42,-196),(-44,-240),(-34,-274)]),mix(hr[1],INK,.25))
    A.grad(blob([(0,-280),(25,-262),(24,-232),(0,-206),(-24,-232),(-25,-262)]),(-20,-280),(20,-210),[(240,242,250),(168,172,206)])
    if face:
        for s_ in(-1,1): A.c.drawCircle((s_*10+3,-242),4.2,A.paint(INK)); A.c.drawCircle((s_*10+3,-242),9,A.paint((60,48,96),.35,3))
        A.stroke([(-4,-222),(3,-221),(10,-222)],1.8,(90,40,60))
    for i in range(10): t=i/9; A.lock([(-2,-290),(-26+t*52,-284),(-34+t*68,-256+8*abs(t-.5))],12,hr[0],mix(hr[0],hr[1],.5),1,1.2,(.7,.0))
    for s_ in(-1,1): A.lock([(s_*14,-286),(s_*40,-250),(s_*42,-190)],15,hr[0],hr[1],1,1.6,(.7,.1))
    if M:
        A.lock([(-32,-200),(0,-188),(32,-200)],24,(214,38,44),(150,18,34),1,2.6,(1,1)); T=[(20,-196),(60,-230-f*60),(96,-300-f*90),(160,-330-f*130)] if f else [(-22,-192),(-32,-140),(-26,-90)]; A.lock(T,20,(214,38,44),(120,14,30),1,2.4,(1,.5))
    else: A.fill(blob([(24,-284),(48,-306),(56,-284),(34,-272)]),(96,140,232)); A.lock([(32,-278),(46,-250),(40,-216)],7,(96,140,232),(40,64,150),1,1.2,(1,.4))
    A.c.restore()
def put(im,src,o,sc,rot=0,tint=(1,1,1),flip=False,al=1.0):
    """lay a finished RGBA picture onto a float RGB picture"""
    a=src[:,::-1] if flip else src; h,w=a.shape[:2]; M=cv2.getRotationMatrix2D((w/2,h/2),rot,sc); M[0,2]+=o[0]-w/2; M[1,2]+=o[1]-h/2; pm=a.copy(); pm[...,:3]*=pm[...,3:]/255; q=cv2.warpAffine(pm,M,(im.shape[1],im.shape[0]),flags=cv2.INTER_AREA); k=q[...,3:]/255*al; im[...,:3]=im[...,:3]*(1-k)+q[...,2::-1]*np.array(tint,np.float32)*al if im.shape[2]==3 else im[...,:3]
    return im
def putA(dst,src,o,sc,rot=0,tint=(1,1,1),flip=False):
    """the same onto a transparent RGBA (BGR order) canvas"""
    a=src[:,::-1] if flip else src; h,w=a.shape[:2]; M=cv2.getRotationMatrix2D((w/2,h/2),rot,sc); M[0,2]+=o[0]-w/2; M[1,2]+=o[1]-h/2; pm=a.copy(); pm[...,:3]*=pm[...,3:]/255*np.array(tint[::-1],np.float32); q=cv2.warpAffine(pm,M,(dst.shape[1],dst.shape[0]),flags=cv2.INTER_AREA); k=q[...,3:]/255; dst[...,:3]=dst[...,:3]*(1-k)+q[...,:3]; dst[...,3:]=dst[...,3:]*(1-k)+q[...,3:]; return dst
def wr(dst,name):
    k=np.maximum(dst[...,3:]/255,1e-4); o=dst.copy(); o[...,:3]=np.where(dst[...,3:]>1,dst[...,:3]/k,0); cv2.imwrite(OUT+name+'.png',o.clip(0,255).astype(np.uint8))
def bust(name,ex):
    M=((250,250,255),(176,184,210),(84,92,132)); E=((104,112,160),(46,48,82),(18,18,36)); A=human(name,ex,M if name=='margaux' else E,(128,170,214) if name=='margaux' else (92,112,150),'coat' if name=='margaux' else 'dress',7 if name=='margaux' else 11); return finish(A,'_tmp_%s_%s'%(name,ex),(900,1100),seed=5,fade=False)
def new(): return Art(W_,H_,1,41)
def s_fall():
    save0(sky(3,(8,10,30),(44,58,104),900,.75,(1500,210,120,(206,214,240))),'s_fall_0'); A=new()
    for i,(x,w,h,l) in enumerate(((120,250,330,-.3),(380,230,410,.2),(1240,250,380,-.25),(1500,280,450,.3),(1790,260,340,-.2),(980,200,300,.15))): house(A,x,1000,w,h,l,(44,54,92),None,i)
    house(A,680,1010,300,470,-.12,(54,64,106),[(-.22,.30,0),(.20,.30,0),(.0,.66,1)],9); [tree(A,x,1080,h,(18,22,42),i+3) for i,(x,h) in enumerate(((30,520),(1090,430),(1880,560)))]; A.grad(path(cr([(0,990),(400,968),(900,992),(1400,966),(1920,988)])+[(1920,1080),(0,1080)]),(0,960),(0,1080),[(40,50,88),(10,12,26)]); layer(A,'s_fall_1')
def s_bed():
    rng=np.random.RandomState(5); im=np.zeros((H_,W_,3),np.float32)+np.array((26,30,60),np.float32); f=ns(rng,5)*.5+ns(rng,18)*.5; im*=(.7+.6*f)[...,None]; A=new()
    for i in range(24): A.stroke([(i*84,0),(i*84+3,500),(i*84,1080)],2.4,(50,58,104),.45,(1,1))
    A.grad(path([(1260,90),(1700,90),(1700,640),(1260,640)]),(1260,90),(1700,640),[(110,140,210),(50,70,130)]); A.rad((1500,300),250,[(236,242,255,.95),(210,224,255,.55),(150,180,240,0)],[0,.36,1]); 
    A.c.drawRect(skia.Rect.MakeLTRB(1150,0,1260,1080),A.paint((27,31,62))); A.c.drawRect(skia.Rect.MakeLTRB(1700,0,1920,1080),A.paint((27,31,62))); A.c.drawRect(skia.Rect.MakeLTRB(1150,0,1920,90),A.paint((27,31,62)))
    for q in ([(1480,80),(1480,650)],[(1250,360),(1710,360)],[(1250,80),(1710,80),(1710,650),(1250,650),(1250,80)]): A.poly(q,18,(20,20,40))
    A.lock([(1210,40),(1180,360),(1230,760)],130,(66,40,70),(30,18,40),1,4,(1,.8)); A.lock([(1750,40),(1790,360),(1740,760)],130,(66,40,70),(30,18,40),1,4,(1,.8)); a=A.arr(); k=a[...,3:]/255; im=im*(1-k)+a[...,:3]; save0(im,'s_bed_0')
    d=np.zeros((H_,W_,4),np.float32); B=new(); B.grad(blob([(180,470),(700,400),(1240,440),(1420,640),(1400,1000),(160,1000)]),(200,420),(1200,900),[(214,220,242),(130,140,186)]); B.hatch(blob([(180,470),(700,400),(1240,440),(1420,640),(1400,1000),(160,1000)]),-.9,14,1.8,INK,.3,mask=lambda x,y:(x-500)/1100); d=putA(d,finish(B,'_t',(W_,H_),fade=False),(960,540),1); d=putA(d,bust('margaux','sad' if 0 else 'blink'),(560,610),.86,14); d=putA(d,bust('elodie','blink'),(960,640),.84,-15)
    C=new(); q=path(cr([(-40,860),(300,790),(620,836),(900,800),(1240,850),(1500,800),(1960,880)])+[(1960,1120),(-40,1120)]); C.grad(q,(0,780),(0,1080),[(92,106,164),(46,54,100),(18,22,48)]); C.hatch(q,.5,13,2,INK,.4,mask=lambda x,y:max(0,min(1,(y-840)/200))); C.stroke([(-40,860),(300,790),(620,836),(900,800),(1240,850),(1500,800),(1960,880)],7,INK,1,(1,1)); [C.stroke([(x,830),(x+40,930),(x+10,1080)],4,INK,.5) for x in range(120,1900,170)]
    C.rad((1500,830),330,[(255,206,130,.55),(255,170,80,.16),(255,170,80,0)],[0,.4,1]); C.grad(path([(1400,820),(1610,808),(1622,924),(1412,938)]),(1400,810),(1620,930),[(150,96,60),(70,38,34)]); C.poly([(1400,820),(1610,808),(1622,924),(1412,938),(1400,820)],5); C.grad(path([(1400,820),(1426,716),(1628,704),(1610,808)]),(1400,710),(1620,810),[(190,126,76),(100,58,44)]); C.poly([(1400,820),(1426,716),(1628,704),(1610,808)],5); [C.stroke([(1440+i*28,816-i*1.6),(1440+i*28,780-i*1.6-9*(i%3))],5,(255,226,160)) for i in range(6)]
    d=putA(d,finish(C,'_t',(W_,H_),fade=False),(960,540),1); wr(d,'s_bed_1')
def s_quarrel():
    im=sky(8,(12,14,34),(66,72,120),500,.8,(960,330,190,(214,222,246)),(80,92,140)); A=new(); [tree(A,x,1100,h,(16,18,38),i+20) for i,(x,h) in enumerate(((60,760),(960,520),(1860,800)))]; a=A.arr(); k=a[...,3:]/255; im=im*(1-k)+a[...,:3]; rng=random.Random(4); save0(im,'s_quarrel_0')
    d=np.zeros((H_,W_,4),np.float32); d=putA(d,bust('elodie','sad'),(1420,640),1.02,-4,(.96,.98,1.06)); d=putA(d,bust('margaux','anger'),(500,640),1.02,4,(.96,.98,1.06)); wr(d,'s_quarrel_1')
    C=new()
    for i,(x,y,r_) in enumerate(((820,860,-14),(980,800,9),(1080,900,22),(900,960,-4))):
        C.c.save(); C.c.translate(x,y+60); C.c.rotate(r_); C.c.scale(.72,.72); q=path(cr([(-86,-54),(-20,-60),(60,-48),(88,-10),(70,48),(0,54),(-70,60),(-92,10)],True,4)); C.grad(q,(-80,-50),(80,60),[(240,234,214),(176,164,160)]); C.stroke([(-86,-54),(-20,-60),(60,-48),(88,-10),(70,48),(0,54),(-70,60),(-92,10),(-86,-54)],3.4,INK); [C.stroke([(-62,-32+j*16),(0,-34+j*16),(54,-31+j*16)],2.4,(60,54,90),.75) for j in range(5)]; C.c.restore()
    for i in range(120): x,y=rng.uniform(0,W_),rng.uniform(0,H_); C.c.drawCircle((x,y),rng.uniform(2,7),C.paint((236,242,255),rng.uniform(.3,.9),1.5))
    layer(C,'s_quarrel_2',rim=False)
def s_ice():
    rng=np.random.RandomState(9); y=np.linspace(0,1,H_)[:,None]; X=np.linspace(0,1,W_)[None]; t=np.clip(y*1.15+.1*(ns(rng,6)-.5),0,1)[...,None]; im=np.array((64,96,150),np.float32)*(1-t)**1.7+np.array((4,6,18),np.float32)*t; 
    ray=np.exp(-((X-.5)/(.05+.30*y))**2)*(1-y)**.8*(.6+.8*cv2.resize(rng.rand(1,40).astype(np.float32),(W_,H_),interpolation=cv2.INTER_CUBIC)); im+=ray[...,None]*np.array((170,200,240),np.float32)*.55; A=new()
    q=path(cr([(0,0),(0,150),(260,190),(520,150),(700,200),(800,120),(900,96),(1040,100),(1130,140),(1220,210),(1440,150),(1700,196),(1920,150),(1920,0)],False,4)); A.grad(q,(0,0),(0,210),[(210,226,246),(110,140,190)]); A.rad((965,20),190,[(255,255,255,1),(236,242,255,.9),(180,206,250,0)],[0,.45,1],1.0,.62)
    for i in range(40): a=A.r.uniform(.1,math.pi-.1); x=965+math.cos(a)*170; yy=60+math.sin(a)*60; A.stroke([(x,yy),(x+math.cos(a)*90,yy+math.sin(a)*24),(x+math.cos(a)*A.r.uniform(160,520),yy+math.sin(a)*40+A.r.uniform(-20,20))],4,(240,248,255),.7)
    a=A.arr(); k=a[...,3:]/255; im=im*(1-k)+a[...,:3]; save0(im,'s_ice_0')
    B=new(); girl(B,(975,-210),340,'e',((.10,-1.0),(-.45,-.95)),184,0,False,True); layer(B,'s_ice_1')
    C=new(); girl(C,(900,860),430,'m',((-.55,-.95),(.45,-1.0)),-12,1.0); r=C.r
    for i in range(70): x=900+r.gauss(0,150); y_=r.uniform(120,820); R=r.uniform(3,13); C.c.drawCircle((x,y_),R,C.paint((190,216,250),.22)); C.stroke([(x-R*.8,y_),(x-R*.3,y_-R*.8),(x+R*.5,y_-R*.7)],2.4,(230,242,255),.8)
    layer(C,'s_ice_2')
def s_grave():
    im=sky(12,(10,12,32),(74,84,132),600,.9,(960,360,270,(216,224,246)),(74,86,134)); A=new(); [tree(A,x,1000,h,(20,22,44),i+40) for i,(x,h) in enumerate(((180,700),(520,520),(1420,560),(1780,760)))]; a=A.arr(); k=a[...,3:]/255; im=im*(1-k)+a[...,:3]; save0(im,'s_grave_0'); A=new(); g=path(cr([(0,860),(480,828),(960,850),(1440,826),(1920,864)])+[(1920,1080),(0,1080)]); A.grad(g,(0,830),(0,1080),[(60,70,112),(14,16,34)]); A.hatch(g,.12,14,2,INK,.45)
    A.lock([(960,900),(958,700),(962,560)],36,(96,100,132),(60,62,96),1,4,(1,1)); A.lock([(860,660),(960,652),(1062,662)],34,(96,100,132),(60,62,96),1,4,(1,1)); A.lock([(900,668),(950,716),(1010,680),(1050,760),(1040,860)],26,(214,38,44),(120,14,30),1,3,(1,.5)); A.fill(blob([(820,880),(960,846),(1100,880),(1130,930),(960,950),(790,930)]),(30,32,58)); layer(A,'s_grave_1'); C=new(); r=C.r
    for i,(x,h,sg) in enumerate(((150,560,1),(400,470,1),(640,400,1),(1300,400,-1),(1540,480,-1),(1790,570,-1))):
        b=1040; q=blob([(x,b-h*.70),(x+h*.15,b-h*.62),(x+h*.24,b),(x,b+30),(x-h*.24,b),(x-h*.15,b-h*.62)]); C.grad(q,(x-h*.2,b-h),(x+h*.2,b),[(44,50,86),(14,16,32)]); C.hatch(q,-.95,9,1.8,INK,.5); fx=x+sg*h*.03; C.grad(blob([(fx,b-h*.86),(fx+h*.075,b-h*.80),(fx+h*.06,b-h*.68),(fx,b-h*.62),(fx-h*.06,b-h*.68),(fx-h*.075,b-h*.80)]),(fx-h*.07,b-h*.86),(fx+h*.07,b-h*.62),[(246,248,255),(150,156,196)])
        for s_ in(-1,1): C.fill(blob([(fx+s_*h*.028+math.cos(t)*h*.017,b-h*.755+math.sin(t)*h*.020) for t in np.linspace(0,6.28,7)[:-1]]),(4,4,12))
        tophat(C,(fx,b-h*.845),h*.15,h*.20,h*.135,[(40,44,74),(20,22,42),(8,8,18)])
        if i in(1,4): hx=x+sg*h*.24; C.stroke([(x+sg*h*.12,b-h*.52),(hx,b-h*.42)],h*.035,(30,34,60),1,(1,1)); C.rad((hx,b-h*.32),h*.42,[(255,200,120,.7),(255,160,70,.2),(255,160,70,0)],[0,.35,1]); C.fill(path([(hx-14,b-h*.38),(hx+14,b-h*.38),(hx+16,b-h*.28),(hx-16,b-h*.28)]),(255,222,150)); C.stroke([(hx-14,b-h*.38),(hx+14,b-h*.38),(hx+16,b-h*.28),(hx-16,b-h*.28),(hx-14,b-h*.38)],4,INK,1,(1,1),3)
    layer(C,'s_grave_2')
def s_two():
    rng=np.random.RandomState(15); y=np.linspace(0,1,H_)[:,None]; X=np.linspace(0,1,W_)[None]; t=np.clip(y+.1*(ns(rng,6)-.5),0,1)[...,None]; im=np.array((50,78,132),np.float32)*(1-t)**1.5+np.array((4,5,16),np.float32)*t; ray=np.exp(-((X-.5)/(.08+.3*y))**2)*(1-y); im+=ray[...,None]*np.array((190,212,250),np.float32)*.42; save0(im,'s_two_0')
    d=np.zeros((H_,W_,4),np.float32); A=new(); r=A.r
    for sd,c0,c1 in((-1,(214,222,244),(110,120,166)),(1,(60,62,98),(22,22,44))):
        cx,cy=(815,350) if sd<0 else (1070,366)
        for i in range(46): t=i/45; w=r.uniform(-40,40); A.lock([(cx+sd*(t-.35)*250,cy+40+abs(t-.4)*150),(cx+sd*(20+t*300)+w*.4,cy-70+t*40),(cx+sd*(30+t*470)-w,cy-190+t*70),(cx+sd*(60+t*640)+w,cy-300+t*150+r.uniform(-60,40))],r.uniform(26,52),c0,mix(c0,c1,.8),1,2.2,(1,.0))
    A.lock([(700,860),(520,700),(360,520),(180,420),(20,250)],70,(200,34,42),(110,12,28),1,4,(1,.3)); d=putA(d,finish(A,'_t',(W_,H_),fade=False),(960,540),1); d=putA(d,bust('margaux','blink'),(740,700),.98,-13,(.92,.97,1.10)); d=putA(d,bust('elodie','blink'),(1150,716),.96,14,(.92,.97,1.10)); wr(d,'s_two_1')
    C=new(); C.rad((950,960),420,[(255,206,130,.62),(255,160,70,.20),(255,160,70,0)],[0,.4,1]); r=C.r
    for i in range(110): x=r.uniform(100,1820); y_=r.uniform(0,1080); R=r.uniform(3,15); C.c.drawCircle((x,y_),R,C.paint((190,216,250),.18)); C.stroke([(x-R*.8,y_),(x-R*.3,y_-R*.8),(x+R*.5,y_-R*.7)],2.4,(230,242,255),.7)
    layer(C,'s_two_2',rim=False)
def s_rise():
    save0(sky(21,(6,8,26),(70,92,150),1300,.55,(960,300,150,(236,240,252)),(90,110,166)),'s_rise_0'); A=new(); [tree(A,x,1010,h,(18,22,46),i+60) for i,(x,h) in enumerate(((60,560),(260,420),(1660,440),(1870,600)))]; q=path([(0,930),(1920,930),(1920,1080),(0,1080)]); A.grad(q,(0,930),(0,1080),[(110,136,190),(18,24,52)]); 
    for i in range(60): x=A.r.gauss(960,150*(1+i/40)); y=934+i*2.4; A.stroke([(x-A.r.uniform(20,90),y),(x,y+1),(x+A.r.uniform(20,90),y)],3,(236,242,255),.6)
    A.fill(blob([(840,1000),(960,986),(1090,1002),(1060,1030),(950,1040),(850,1026)]),(5,6,16)); A.stroke([(840,1000),(850,1026),(950,1040),(1060,1030),(1090,1002)],4,(220,234,255)); layer(A,'s_rise_1')
def s_last():
    save0(sky(33,(8,4,14),(54,12,24),420,.7,(960,420,330,(214,44,40)),(60,20,34)),'s_last_0'); A=new(); [tree(A,x,800,h,(8,6,16),i+80) for i,(x,h) in enumerate(((40,620),(250,420),(430,300),(1500,320),(1700,460),(1890,660)))]; q=path([(0,770),(1920,770),(1920,1080),(0,1080)]); A.grad(q,(0,770),(0,1080),[(26,12,24),(6,5,12),(2,2,6)]); r=A.r
    for i in range(150): x=r.gauss(960,130*(1+i/60)); y=776+i*2.0; A.stroke([(x-r.uniform(16,80),y),(x,y+1),(x+r.uniform(16,80),y)],3,(214,50,44),.42)
    for i in range(26): x=r.uniform(0,1920); y=r.uniform(800,1070); an=r.uniform(-.3,.3); L=[(x,y)]; 
    for i in range(16): x=r.uniform(100,1820); y=r.uniform(800,1060); A.stroke([(x,y),(x+r.uniform(30,90),y+r.uniform(-9,9)),(x+r.uniform(110,240),y+r.uniform(-16,16))],2.4,(150,120,160),.35)
    for x in(900,1010): A.lock([(x,850),(x,700)],15,(20,14,26),(8,6,14),1,None,(1,1)); A.lock([(x-38,736),(x+38,734)],13,(20,14,26),(8,6,14),1,None,(1,1))
    A.lock([(872,742),(912,764),(934,740),(944,800),(938,846)],12,(190,30,38),(110,12,26),1,2,(1,.5)); layer(A,'s_last_1',rimc=(230,70,60),rimd=(0,1))
def splash(*n):
    for q in (n or ('s_fall','s_bed','s_quarrel','s_ice','s_grave','s_two','s_rise','s_last')): globals()[q](); print(q,flush=True)
def paper():
    """the last page of Élodie's journal: water stains, soft folds, a torn edge, a child's drawing at the foot"""
    w,h=1400,2700; rng=np.random.RandomState(8); r=random.Random(8); A=Art(w,h,1,8)
    def nz(s): return cv2.resize(rng.rand(int(s*h/w)+2,s).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
    f=nz(4)*.4+nz(11)*.3+nz(37)*.2+nz(130)*.1; im=np.array((226,212,184),np.float32)*(.74+.46*f)[...,None]; Y,X=np.mgrid[0:h,0:w].astype(np.float32)
    e=np.minimum(np.minimum(X,w-X),np.minimum(Y,h-Y)); im*=(.52+.48*np.clip(e/170,0,1)**.7)[...,None]
    for k in range(4):
        cx,cy,R=r.uniform(0,w),r.uniform(0,h),r.uniform(120,330); d=np.hypot(X-cx,(Y-cy)*r.uniform(.8,1.2))+60*(nz(9)-.5); im*=(1-.16*np.exp(-((d-R)/9)**2)-.07*(d<R))[...,None]*np.array((1,.985,.955),np.float32)**(d<R)[...,None]
    for y0 in(h/3,2*h/3): im*=(1-.16*np.exp(-((Y-y0)/3)**2)+.06*np.exp(-((Y-y0-9)/7)**2))[...,None]
    for y0 in range(330,h-560,78): im*=(1-.10*np.exp(-((Y-y0)/1.2)**2))[...,None]
    im+=cv2.GaussianBlur(rng.randn(h,w).astype(np.float32),(0,0),.8)[...,None]*7
    c=(40,40,78)
    for cx,sg in((560,1),(840,-1)):   # two girls holding hands, drawn by a small hand
        y=h-250; L=[(cx+math.cos(t)*44,y-150+math.sin(t)*46) for t in np.linspace(0,6.5,12)]; A.stroke(L,5,c,.85,(1,.6)); A.poly([(cx,y-104),(cx-58,y+40),(cx+58,y+40),(cx,y-104)],5,c,.85); [A.stroke([(cx+k*20,y+40),(cx+k*21,y+98)],5,c,.85,(1,.7)) for k in(-1,1)]; A.stroke([(cx+sg*14,y-70),(cx+sg*80,y-40),(700,y-22)],5,c,.85,(1,.8)); A.stroke([(cx-sg*14,y-70),(cx-sg*70,y-24)],5,c,.85,(1,.7)); [A.c.drawCircle((cx+k*15,y-156),4,A.paint(c)) for k in(-1,1)]; A.stroke([(cx-14,y-132),(cx,y-124),(cx+14,y-132)],3.4,c,.85)
        for j in range(7): A.stroke([(cx-40+j*13,y-186+abs(j-3)*7),(cx-52+j*17,y-110+abs(j-3)*3)],3.2,(150,20,30) if sg>0 and j==9 else c,.7)
    A.stroke([(516,h-344),(604,h-338)],11,(170,34,40),.9,(1,.8)); A.stroke([(530,h-340),(500,h-270)],9,(170,34,40),.9,(1,.4)); A.rad((1130,h-420),70,[(60,60,100,.0),(60,60,100,.0)]); A.stroke([(1130+math.cos(t)*66,h-430+math.sin(t)*66) for t in np.linspace(.2,6.6,14)],5,c,.8,(1,.5)); A.stroke([(1108,h-450),(1112,h-440)],6,c,.8,(1,1)); A.stroke([(1146,h-450),(1150,h-440)],6,c,.8,(1,1)); A.stroke([(1104,h-408),(1130,h-396),(1156,h-408)],4,c,.8)
    for (x,y,R) in((1180,420,17),(1206,452,6),(210,1690,12),(236,1716,5),(1010,2110,9)): A.fill(blob([(x+math.cos(t)*R*r.uniform(.8,1.2),y+math.sin(t)*R*r.uniform(.8,1.2)) for t in np.linspace(0,6.28,9)[:-1]]),(30,30,62),.9)
    a=A.arr(); k=a[...,3:]/255; im=im*(1-k)+a[...,:3]*(1 if 1 else k); tear=18+26*nz(60)[...]+10*nz(200); al=np.clip((np.minimum(np.minimum(X,w-X),np.minimum(Y,h-Y))-tear)/2.5,0,1); o=np.dstack([im[...,::-1].clip(0,255),al*255]); cv2.imwrite(OUT+'paper.png',o.astype(np.uint8)); print('paper')
def _moonbg(S,seed=4,cy=.44,R=.36):
    rng=np.random.RandomState(seed); k=S/1024; Y,X=np.mgrid[0:S,0:S].astype(np.float32); cy*=S; R*=S; im=np.zeros((S,S,3),np.float32)+np.array((9,9,22),np.float32); d=np.hypot(X-S/2,Y-cy); im+=np.array((190,30,30),np.float32)*(np.exp(-np.maximum(0,d-R)/(90*k))*.5)[...,None]; f=cv2.resize(rng.rand(16,16).astype(np.float32),(S,S),interpolation=cv2.INTER_CUBIC)*.5+cv2.resize(rng.rand(48,48).astype(np.float32),(S,S),interpolation=cv2.INTER_CUBIC)*.5; m=np.clip(R-d+.5,0,1)[...,None]; disc=np.array((222,44,38),np.float32)*(.62+.6*f)[...,None]*np.clip(1.1-.35*((X-S/2)+(Y-cy))/R*.6,0,1.2)[...,None]
    for q_ in range(18): a=rng.rand()*6.28; q=rng.rand()**.5*R*.86; rr=rng.uniform(14,56)*k; dd=np.hypot(X-S/2-math.cos(a)*q,Y-cy-math.sin(a)*q); disc*=(1-.26*np.clip((rr-dd)/(8*k),0,1)+.12*np.exp(-((dd-rr)/(6*k))**2))[...,None]
    return im*(1-m)+disc*m
def _front(S,k,oy,ice=1.0,lift=0):
    A=Art(1024,1024,2,44); skull(A,(512,oy),k); A.c.save(); A.c.translate(0,-lift); A.fill(path([(0,1024),(1024,1024),(1024,1400),(0,1400)]),(10,12,28)) if lift else None
    for i,(x,h_,w_) in enumerate(((40,230,150),(170,330,130),(300,220,120),(420,150,110),(540,140,110),(660,210,120),(780,320,130),(900,250,140),(1000,300,120))):
        h_*=ice; q=path([(x-w_*.6,1040),(x-w_*.1,1024-h_),(x+w_*.12,1024-h_*.86),(x+w_*.62,1040)]); A.grad(q,(x-w_*.4,1024-h_),(x+w_*.5,1040),[(104,124,176),(30,38,72),(8,9,22)]); A.fill(path([(x-w_*.1,1024-h_),(x+w_*.12,1024-h_*.86),(x+w_*.2,1040),(x-w_*.05,1040)]),(190,212,246),.42); A.poly([(x-w_*.6,1040),(x-w_*.1,1024-h_),(x+w_*.12,1024-h_*.86),(x+w_*.62,1040)],7)
    for x,y,l,w in((150,700,190,20),(178,712,120,12),(790,714,180,18),(520,906,90,14)): y=1024-(1024-y)*ice; A.stroke([(x,y),(x+4,y+l*.5),(x+2,y+l)],w,(150,10,20),1,(.9,.5)); A.c.drawCircle((x+2,y+l),w*.62,A.paint((184,22,32)))
    A.c.restore(); a=A.arr(); a=cv2.resize(a,(S,S),interpolation=cv2.INTER_AREA); return a
def icons():
    """red moon, black ice, blood, and the thing that guards the lake"""
    P=os.path.join(OUT,'..','') if not os.environ.get('OUT') else OUT; w=lambda n,o:cv2.imwrite(P+n,o.clip(0,255).astype(np.uint8))
    a=_front(1024,.94,600); al=a[...,3:]/255; full=(_moonbg(1024)*(1-al)+a[...,:3])[...,::-1]; w('icon.png',cv2.resize(full,(512,512),interpolation=cv2.INTER_AREA)); r=cv2.resize(full,(192,192),interpolation=cv2.INTER_AREA); Y,X=np.mgrid[0:192,0:192]; q=np.maximum(np.abs(X-95.5)-58,0)**2+np.maximum(np.abs(Y-95.5)-58,0)**2; w('icon_legacy.png',np.dstack([r,np.clip(38-np.sqrt(q)+.5,0,1)*255]))
    w('icon_bg.png',cv2.resize(_moonbg(1024,cy=.47,R=.29)[...,::-1],(432,432),interpolation=cv2.INTER_AREA)); a=_front(1024,.66,560,.62,190); k=np.maximum(a[...,3:]/255,1e-4); o=np.dstack([(a[...,:3]/k)[...,::-1],a[...,3:]]); w('icon_fg.png',cv2.resize(o,(432,432),interpolation=cv2.INTER_AREA))
    A=Art(1024,1024,2,44); skull(A,(512,580),.62,False); m=cv2.resize(A.arr(),(432,432),interpolation=cv2.INTER_AREA); l=m[...,:3].mean(2); al=m[...,3]*np.clip((l-40)/70,0,1); w('icon_mono.png',np.dstack([np.full_like(l,255)]*3+[al])); print('icons')
# ------------------------------------------------------------------ signs made of light, for the buttons
def glyphs():
    """every sign in the interface as soft light: a thin warm core that dissolves into its own glow. No hard edge survives"""
    U=158.0; Z=512
    W=(255,255,255)
    def mk(name,fn):
        A=Art(Z,Z,1,3); X=lambda x,y:(Z/2+x*U,Z/2+y*U)
        fn(A,X); a=A.sf.toarray()[...,3].astype(np.float32)/255.
        core=cv2.GaussianBlur(a,(0,0),5.0); g1=cv2.GaussianBlur(a,(0,0),15); g2=cv2.GaussianBlur(a,(0,0),40)
        o=1-np.exp(-(core*1.05+g1*.75+g2*.85)); yy,xx=np.mgrid[0:Z,0:Z]; r=np.hypot(xx-Z/2,yy-Z/2)/(Z/2); o*=np.clip((1-r)/.16,0,1)
        im=np.dstack([np.full((Z,Z,3),255,np.uint8),(o*255).astype(np.uint8)]); cv2.imwrite(os.path.join(OUT,'ic_%s.png'%name),cv2.resize(im,(256,256),interpolation=cv2.INTER_AREA))
    def L(A,X,P,w=15,a=1,t=(.12,.05)): A.stroke([X(*p) for p in P],w,W,a,t)
    def D(A,X,o,r,a=1,b=0): q=skia.Path(); q.addCircle(*X(*o),r*U); A.fill(q,W,a,b)
    def B(A,X,P,a=1,b=0): A.fill(blob([X(*p) for p in P]),W,a,b)
    def arc(cx,cy,r,a0,a1,n=9,ry=None): return [(cx+math.cos(t)*r,cy+math.sin(t)*(ry or r)) for t in np.linspace(a0,a1,n)]
    pi=math.pi
    def jump(A,X):
        L(A,X,[(-.60,.16),(-.24,-.22),(0,-.52)],22,1,(.05,.7)); L(A,X,[(.60,.16),(.24,-.22),(0,-.52)],22,1,(.05,.7))
        L(A,X,[(-.42,.56),(-.17,.26),(0,.04)],15,.5,(.05,.7)); L(A,X,[(.42,.56),(.17,.26),(0,.04)],15,.5,(.05,.7))
    def strike(A,X):
        o=[X(*p) for p in arc(-.30,.34,1.02,-pi*.62,-pi*.02,24)]; i=[X(*p) for p in arc(-.40,.42,.92,-pi*.60,-pi*.04,24)]
        A.fill(path(o+i[::-1]),W,1); L(A,X,arc(-.32,.36,.66,-pi*.50,-pi*.10),8,.45,(.02,.3)); D(A,X,(.66,.30),.13,1); D(A,X,(.66,.30),.26,.35,14)
    def flare(A,X):
        D(A,X,(0,0),.20,1); D(A,X,(0,0),.40,.35,20)
        for k in range(8):
            t=k*pi/4; r=.84 if k%2==0 else .60; L(A,X,[(math.cos(t)*.32,math.sin(t)*.32),(math.cos(t)*.55,math.sin(t)*.55),(math.cos(t)*r,math.sin(t)*r)],14,1,(1,.0))
    def dash(A,X):
        for s in (-1,1):
            B(A,X,[(0,-.10),(s*.30,-.52),(s*.78,-.58),(s*.80,-.20),(s*.46,.06),(s*.06,.06)],.62); B(A,X,[(s*.05,.06),(s*.42,.12),(s*.50,.42),(s*.26,.66),(s*.05,.30)],.48)
            L(A,X,[(0,-.10),(s*.30,-.46),(s*.80,-.56)],9,1,(.4,.1)); L(A,X,[(s*.02,-.22),(s*.10,-.56),(s*.26,-.74)],6,.8,(.5,.1))
        L(A,X,[(0,-.24),(0,.06),(0,.44)],20,1,(.5,.1))
    def use(A,X):
        L(A,X,[(-.80,0),(-.40,-.36),(0,-.46),(.40,-.36),(.80,0)],13); L(A,X,[(-.80,0),(-.40,.36),(0,.46),(.40,.36),(.80,0)],13); D(A,X,(0,0),.21,1); D(A,X,(0,0),.36,.3,14)
    def menu(A,X):
        for k,(y,w,a) in enumerate(((-.42,.62,1),(0,.44,.8),(.42,.26,.6))): L(A,X,[(-w,y),(0,y-.03),(w,y)],15,a,(.02,.02))
    def arrow(dx,dy):
        def f(A,X):
            n=(-dy,dx); P=lambda u,v:(dx*u+n[0]*v,dy*u+n[1]*v)
            L(A,X,[P(-.32,-.44),P(.10,-.18),P(.36,0)],20,1,(.05,.8)); L(A,X,[P(-.32,.44),P(.10,.18),P(.36,0)],20,1,(.05,.8))
        return f
    def hand(A,X):
        D(A,X,(0,0),.30,.9,4); D(A,X,(0,0),.60,.22,18)
        for t in range(3): L(A,X,arc(0,0,.62,-pi*.42+t*pi*2/3,pi*.10+t*pi*2/3),10,.7,(.02,.02))
    def lantern(A,X):
        L(A,X,arc(0,-.42,.26,pi,2*pi),11); B(A,X,[(-.36,-.34),(0,-.44),(.36,-.34),(.40,.40),(0,.52),(-.40,.40)],.22); L(A,X,[(-.36,-.36),(-.40,.02),(-.38,.44)],13,1,(.6,.6)); L(A,X,[(.36,-.36),(.40,.02),(.38,.44)],13,1,(.6,.6)); L(A,X,[(-.46,-.36),(0,-.42),(.46,-.36)],14); L(A,X,[(-.48,.46),(0,.52),(.48,.46)],14)
        B(A,X,[(0,-.26),(.15,.06),(.09,.26),(-.09,.26),(-.15,.06)],1,3)
    def ribbon(A,X):
        for s in (-1,1): B(A,X,[(0,0),(s*.34,-.40),(s*.72,-.30),(s*.66,.10),(s*.24,.12)],.72); L(A,X,[(0,.02),(s*.16,.36),(s*.42,.74)],20,.85,(.7,.1))
        D(A,X,(0,0),.12,1)
    def key(A,X):
        L(A,X,arc(0,-.42,.26,0,pi),13); L(A,X,arc(0,-.42,.26,pi,2*pi),13); L(A,X,[(0,-.14),(0,.26),(0,.74)],15,1,(1,.7)); L(A,X,[(.02,.44),(.28,.44)],12,1); L(A,X,[(.02,.68),(.24,.68)],12,1)
    def musicbox(A,X):
        B(A,X,[(-.62,-.02),(0,-.06),(.62,-.02),(.58,.50),(0,.56),(-.58,.50)],.35); L(A,X,[(-.64,-.04),(0,-.08),(.64,-.04)],13); L(A,X,[(-.60,.52),(0,.58),(.60,.52)],13); L(A,X,[(-.60,0),(-.60,.50)],11); L(A,X,[(.60,0),(.60,.50)],11); L(A,X,[(-.60,-.06),(-.44,-.62),(.10,-.68),(.66,-.58)],11); D(A,X,(0,.24),.12,1); L(A,X,[(.62,.20),(.82,.16),(.84,-.02)],10)
    def letter(A,X):
        B(A,X,[(-.56,-.50),(.10,-.54),(.52,-.46),(.54,.20),(.46,.56),(-.10,.54),(-.56,.50)],.26); [L(A,X,[(-.38,y),(0,y-.03),(w,y)],9,.95,(.2,.1)) for y,w in ((-.26,.34),(-.02,.38),(.22,.16))]; L(A,X,[(-.56,-.50),(.10,-.54),(.52,-.46)],10); L(A,X,[(-.56,.50),(-.10,.54),(.46,.56)],10)
    def oil(A,X):
        B(A,X,[(-.20,-.34),(.20,-.34),(.46,.10),(.42,.60),(0,.70),(-.42,.60),(-.46,.10)],.30); L(A,X,[(-.18,-.62),(-.18,-.34),(-.46,.10),(-.42,.60),(0,.68),(.42,.60),(.46,.10),(.18,-.34),(.18,-.62)],12); L(A,X,[(-.26,-.66),(.26,-.66)],16); B(A,X,[(-.36,.22),(0,.16),(.36,.22),(.34,.54),(0,.62),(-.34,.54)],.62,3)
    def salt(A,X):
        B(A,X,[(-.18,-.36),(.18,-.36),(.56,.24),(.40,.66),(-.40,.66),(-.56,.24)],.42); L(A,X,[(-.34,-.66),(-.14,-.36),(.14,-.36),(.34,-.66)],11); L(A,X,[(-.24,-.34),(.24,-.34)],12)
        for q in ((-.12,.10),(.14,.20),(-.02,.38),(.26,.44),(-.26,.40)): D(A,X,q,.045,1)
    def book(A,X):
        B(A,X,[(-.50,-.62),(.40,-.62),(.50,-.52),(.50,.56),(.40,.64),(-.50,.64)],.30); L(A,X,[(-.50,-.62),(.44,-.62),(.50,-.54),(.50,.54),(.44,.64),(-.50,.64),(-.50,-.62)],12); L(A,X,[(-.32,-.60),(-.32,.62)],7,.7); L(A,X,arc(.10,.0,.24,-pi*.35,pi*1.15,14),13)
    def feather(A,X):
        B(A,X,[(-.46,.60),(-.50,.10),(-.10,-.46),(.44,-.72),(.42,-.20),(.06,.30)],.42); L(A,X,[(-.56,.76),(-.20,.20),(.44,-.70)],11,1,(.5,.1))
        for k in range(5): u=k/5; L(A,X,[(-.34+.62*u,.42-.9*u),(-.10+.56*u,.36-.80*u)],7,.6)
    def mask(A,X):
        # the dark, held out in two open hands: a round nothing with a rim of light, and the hands under it
        D(A,X,(0,-.20),.44,.85,10); A.c.drawPath((lambda q:(q.addCircle(*X(0,-.18),.36*U),q)[1])(skia.Path()),skia.Paint(AntiAlias=True,BlendMode=skia.BlendMode.kClear))
        for s in (-1,1):
            L(A,X,[(s*.10,.52),(s*.38,.42),(s*.58,.16),(s*.62,-.06)],15,1,(.2,.6)); L(A,X,[(s*.34,.44),(s*.44,.22),(s*.42,.10)],9,.8,(.2,.6)); L(A,X,[(s*.22,.56),(s*.30,.76)],13,.8,(.2,.7))
    def matches(A,X):
        for x,t,h in ((-.34,-.10,1),(0,.02,1),(.34,.13,1)):
            L(A,X,[(x,.66),(x+t*.5,.05),(x+t,-.46)],11,.95,(.1,.1)); B(A,X,[(x+t-.075,-.42),(x+t,-.66),(x+t+.085,-.42),(x+t,-.32)],1)
    def thread(A,X):
        L(A,X,arc(0,-.02,.52,-pi*.05,pi*1.55,18,.34),9,1,(.05,.05)); L(A,X,arc(.02,.06,.50,pi*.1,pi*1.75,18,.33),7,.75,(.05,.05))
        D(A,X,(.50,-.08),.075,1); L(A,X,[(.50,-.08),(.66,.24),(.52,.50),(.64,.78)],8,.95,(.2,.7)); L(A,X,[(.50,-.08),(.40,.22),(.36,.44)],7,.8,(.2,.7))
    def moon(k):
        def f(A,X):
            D(A,X,(0,0),.62,1)
            if k<4:
                q=skia.Path(); q.addCircle(*X(.34,-.10),.58*U); A.c.drawPath(q,skia.Paint(AntiAlias=True,BlendMode=skia.BlendMode.kClear))
        return f
    for n,f in dict(jump=jump,strike=strike,flare=flare,dash=dash,use=use,menu=menu,left=arrow(-1,0),right=arrow(1,0),up=arrow(0,-1),down=arrow(0,1),hand=hand,lantern=lantern,ribbon=ribbon,key=key,musicbox=musicbox,letter=letter,oil=oil,salt=salt,book=book,feather=feather,mask=mask,matches=matches,thread=thread,full=moon(4),crescent=moon(1)).items(): mk(n,f)
if __name__=='__main__':
    a=sys.argv[1:]; globals()[a[0]](*a[1:])
