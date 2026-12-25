"""the Book of Names, open and shut, its stand, and loose pages. python book.py -> tex/pr_book*.png, pr_lectern, page.png"""
from props import *
LE=rgb('3B2333'); LE2=rgb('5C3348'); GOLD=rgb('C9A04E'); PAPER=rgb('E2D8C2'); PS=rgb('B8A98E')
def block(sg,w,h,open_,z0=0.,thick=.075):
    """one half of the open book: pages that rise from the spine and fall to the edge"""
    n,m=26,10; X=np.zeros((m,n,3)); u=np.linspace(0,1,n); x=sg*(.012+u*w); zz=z0+thick*(1.0-.10*u)*np.minimum(1,(u*9)**.5*.6+.4)+.050*np.sin(np.pi*u**.62)*open_
    for j in range(m): X[j]=np.stack([x,np.full(n,(j/(m-1)-.5)*h),zz],1)
    return X,x,zz
def text_fn(seed):
    R=np.random.RandomState(seed); 
    def fn(u,v,N,c,x,y):
        L=(v*15)%1; ln=np.floor(v*15); wd=np.array([R.uniform(.55,.95) for _ in range(20)]); wd=np.random.RandomState(seed).uniform(.5,.96,20)[np.clip(ln,0,19).astype(int)]; e=((np.abs(L-.5)<.13)&(u>.10)&(u<wd)&(v>.10)&(v<.92)&(np.sin(u*170+ln*7)>-.55)).astype(np.float32)*.62; r=((ln==3)|(ln==9))&(e>0); c=c.copy(); c[r]=RED*.8; e[r]=0; return c,None,e
    return fn
def open_book(w=.34,h=.52,op=1.0):
    P=[]
    for sg in(-1,1):
        X,x,zz=block(sg,w,h,op); P.append(dict(g=sheet(X),c=PAPER,c2=PS,g0=.6,fn=text_fn(3+sg),s0=(.80,.76,.80),s1=(.55,.52,.62)))
        S_=np.zeros((2,X.shape[1],3)); S_[0]=X[-1]; S_[1]=X[-1]; S_[1][:,2]=-.004
        for e_ in (0,-1): S2=np.stack([X[e_],np.where([[0,0,1]],0,1)*X[e_]+A3(0,0,.004)]); P.append(dict(g=sheet(S2),c=PS,fn=cloth_fn(((.2,.26),(.45,.5),(.7,.75)),.5)))
        S3=np.stack([X[:,-1],X[:,-1]*A3(1,1,0)+A3(0,0,.004)]); P.append(dict(g=sheet(S3),c=PS,fn=cloth_fn(((.2,.26),(.45,.5),(.7,.75)),.5)))
        a,b=sg*.004,sg*(w+.035); C=np.array([[[a,-h/2-.022,-.004],[b,-h/2-.022,-.004]],[[a,h/2+.022,-.004],[b,h/2+.022,-.004]]]); P.append(dict(g=sheet(C),c=LE2,back=.004)); C2=C.copy(); C2[...,2]-=.018; P.append(dict(g=sheet(C2),c=LE,back=.008))
        for (x0,y0) in((b,-h/2-.022),(b,h/2+.022)): P.append(dict(g=tube([A3(x0-sg*.05,y0,.004),A3(x0,y0,.004),A3(x0,y0*(1-.12),.004)],[.010,.014,.010],8,10),c=GOLD))
    P.append(dict(g=tube([A3(0,-h/2-.02,-.010),A3(0,h/2+.02,-.010)],[.022,.022],12,6),c=LE)); P.append(dict(g=sheet(np.stack([np.stack([np.full(12,.004+.018*q)+.02*np.sin(np.linspace(0,4,12)),np.linspace(-.24,-.24-.30,12)+0*q,np.linspace(.09,-.10,12)],1) for q in(0,1)])),c=RED,s0=(.6,.5,.6),back=-.02)); return P
def shut_book(w=.36,h=.52,t=.15):
    P=[]; 
    def box(x0,x1,y0,y1,z0,z1,c,**k):
        V=[];q=[[(x0,y0,z1),(x1,y0,z1),(x0,y1,z1),(x1,y1,z1)],[(x0,y0,z0),(x1,y0,z0),(x0,y0,z1),(x1,y0,z1)],[(x0,y1,z0),(x1,y1,z0),(x0,y1,z1),(x1,y1,z1)],[(x1,y0,z0),(x1,y1,z0),(x1,y0,z1),(x1,y1,z1)],[(x0,y0,z0),(x0,y1,z0),(x0,y0,z1),(x0,y1,z1)]]
        return [dict(g=sheet(np.array(f,float).reshape(2,2,3)),c=c,**k) for f in q]
    P+=box(0,w,-h/2,h/2,0,.018,LE2); P+=box(.01,w-.014,-h/2+.014,h/2-.014,.018,t-.018,PS,fn=cloth_fn(((.15,.2),(.35,.39),(.55,.6),(.75,.8)),.55))
    def cov(u,v,N,c,x,y):
        a,b=(u-.5)*w,(v-.5)*h; r=np.hypot(a,b); m=(r<.105)&(np.hypot(a-.040,b+.018)>.088); c=c.copy(); c[m]=GOLD; ring=(np.abs(r-.128)<.0055)|((np.maximum(np.abs(a)/(w*.44),np.abs(b)/(h*.45))>.97)&(np.maximum(np.abs(a)/(w*.44),np.abs(b)/(h*.45))<1.0)); c[ring]=GOLD*.8; return c,None,None
    top=box(0,w,-h/2,h/2,t-.018,t,LE2); top[0]['fn']=cov; P+=top; P.append(dict(g=tube([A3(.0,-h/2,t/2),A3(.0,h/2,t/2)],[t*.50,t*.50],18,8,.6,side=A3(0,0,1)),c=LE,fn=cloth_fn(((.14,.17),(.32,.35),(.62,.65),(.82,.85)),1.0)))
    for y in(-.14,.14): P+=box(w-.03,w+.028,y-.022,y+.022,t*.2,t+.012,GOLD)
    return P
def turn(P,R,off=A3(0,0,0)):
    for p in P: v,f,u=p['g']; p['g']=(v@R[:3,:3].T+off,f,u)
    return P
if __name__=='__main__':
    v=View(330,1.5,1.4,.6,0,8,3); R=rot('Z',14)@rot('X',58); save('book_open',v,turn(open_book(),R)); save('book_shut',v,turn(shut_book(),rot('Z',10)@rot('X',52),A3(-.18,0,0)))
    # the stand: iron, three feet, a bowl of candle wax
    P=turn(open_book(.30,.46),rot('X',62),A3(0,-.02,1.12)); I=rgb('2C3140'); P+=[dict(g=tube([A3(0,0,.10),A3(0,0,.5),A3(0,0,1.0)],[.040,.030,.038],14,12),c=I),dict(g=ball(A3(0,0,.55),A3(.055,.055,.055)),c=I),dict(g=ball(A3(0,0,1.02),A3(.07,.07,.05)),c=I)]
    for k in range(3): a=2*math.pi*k/3+.4; P.append(dict(g=tube([A3(0,0,.16),A3(math.cos(a)*.13,math.sin(a)*.13,.10),A3(math.cos(a)*.27,math.sin(a)*.27,.02)],[.030,.026,.018],10,12),c=I))
    for sg in(-1,1):
        P.append(dict(g=tube([A3(0,0,.92),A3(sg*.22,0,.86),A3(sg*.34,0,1.02)],[.018,.016,.014],8,12),c=I)); P.append(dict(g=tube([A3(sg*.34,0,1.03),A3(sg*.34,0,1.05)],[.050,.055],12,4),c=I)); P.append(dict(g=tube([A3(sg*.34,0,1.05),A3(sg*.34,0,1.05+.13+.05*(sg>0))],[.026,.022],10,6),c=rgb('CFC4AE')))
    save('lectern',View(300,1.2,1.7,.1,12,6,3),P)
    import cv2; c=np.zeros((96,72,4),np.uint8); q=np.array([[8,10],[60,4],[66,84],[14,92]]); cv2.fillConvexPoly(c,q,(194,216,226,255),cv2.LINE_AA); 
    for k in range(9): cv2.line(c,(17+k//2,18+k*8),(17+k//2+int(20+16*np.random.RandomState(k).rand()),16+k*8),(96,92,120,255) if k!=2 else (43,32,196,255),2,cv2.LINE_AA)
    cv2.polylines(c,[q],True,(30,24,24,255),2,cv2.LINE_AA); cv2.imwrite(OUT+'page.png',c)
