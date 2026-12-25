"""the name of the game, drawn: tall letters with thorns, eaten away at the foot by fog, and the scarf running through them.
python logo.py  -> tex/logo.png (letters), tex/logo_r.png (scarf), tex/logo_i.png (order in which it appears)"""
import skia,cv2,numpy as np,math,os
G=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project'); W,H=2048,1024; SS=2
R=np.random.RandomState(7)
def fbm(h,w,s,seed): r=np.random.RandomState(seed); return sum(cv2.resize(r.randn(int(h/s*2**k)+3,int(w/s*2**k)+3).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)*.5**k for k in range(5))
def text(cv,s,x,y,sz,sy,face,gap=0.0,skew=0.0):
    f=skia.Font(face,sz); f.setHinting(skia.FontHinting.kNone); out=[]
    for i,ch in enumerate(s):
        g=f.textToGlyphs(ch)[0]; p=f.getPath(g); w=f.getWidths([g])[0]
        if p is not None and not p.isEmpty(): m=skia.Matrix(); m.setScale(1,sy); 
        if p is not None and not p.isEmpty():
            q=skia.Path(p); q.transform(skia.Matrix().setAll(1,skew,x,0,sy,y,0,0,1)); cv.drawPath(q,skia.Paint(AntiAlias=True,Color=0xFFFFFFFF)); b=q.getBounds(); out.append((ch,b.left(),b.top(),b.right(),b.bottom()))
        x+=w+gap
    return x,out
face=skia.Typeface.MakeFromFile('/home/user/ma-soeur-la-lune/project/fonts/CormorantGaramond.ttf')
# the bold cut of the same type, made once with fontTools
from fontTools.ttLib import TTFont; from fontTools.varLib.instancer import instantiateVariableFont
if not os.path.exists('/tmp/cg.ttf'): f_=TTFont('/home/user/ma-soeur-la-lune/project/fonts/CormorantGaramond.ttf'); (instantiateVariableFont(f_,{'wght':640}) if 'fvar' in f_ else f_).save('/tmp/cg.ttf')
face=skia.Typeface.MakeFromFile('/tmp/cg.ttf')
def layer(fn):
    sf=skia.Surface(W*SS,H*SS); cv=sf.getCanvas(); cv.scale(SS,SS); r=fn(cv); return sf.toarray()[...,3].astype(np.float32)/255,r
A,L1=layer(lambda cv: text(cv,'Ma Sœur,',120,430,330,1.30,face,6))
B,L2=layer(lambda cv: text(cv,'la Lune',560,880,400,1.24,face,8))
print(L1[0],L2[0])
def thorns(M,n,seed,l0=10,l1=40):
    """at the sharp ends of the letters the pen went on"""
    r=np.random.RandomState(seed); cs,_=cv2.findContours((M>.5).astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); O=M.copy()
    for c in cs:
        c=c[:,0].astype(float); N=len(c)
        if N<200: continue
        k=26; a=c-np.roll(c,k,0); b=np.roll(c,-k,0)-c; cr=a[:,0]*b[:,1]-a[:,1]*b[:,0]; ang=cr/(np.linalg.norm(a,axis=1)*np.linalg.norm(b,axis=1)+1e-6); sgn=np.sign(cv2.contourArea(c.astype(np.float32).reshape(-1,1,2),True)) or 1; ang=ang*(-1 if sgn<0 else 1)
        idx=np.argsort(-np.abs(ang)*(ang*1.0>.35)); used=[]
        for i in idx[:4000]:
            if ang[i]<.45 or len(used)>n: break
            if any(min(abs(i-u),N-abs(i-u))<90 for u in used): continue
            used.append(i); t=(np.roll(c,-k,0)[i]-np.roll(c,k,0)[i]); d=np.array([t[1],-t[0]])/(np.linalg.norm(t)+1e-6)
            if M[int(np.clip(c[i,1]+d[1]*9,0,M.shape[0]-1)),int(np.clip(c[i,0]+d[0]*9,0,M.shape[1]-1))]>.5: d=-d
            l=r.uniform(l0,l1)*SS; bend=np.array([-d[1],d[0]])*r.uniform(-.5,.5)*l; P=[]
            for q in np.linspace(0,1,14): p=c[i]-d*5+d*l*q+bend*q*q; P.append((p,(1-q)**1.2*r.uniform(5,8)*SS*.5+.6))
            for p,w in P: cv2.circle(O,(int(p[0]),int(p[1])),max(1,int(w)),1.0,-1,cv2.LINE_AA)
    return O
A=thorns(A,26,3); B=thorns(B,30,5)
# roots: the L of the moon and the first M keep growing
def root(M,p,d,l,w,seed,depth=2):
    r=np.random.RandomState(seed); p=np.array(p,float)*SS; d=np.array(d,float); n=int(l*SS/5); 
    for k in range(n):
        u=k/n; d=d+r.normal(0,.075,2)+np.array([0,.006]); d/=np.linalg.norm(d); p=p+d*5; cv2.circle(M,(int(p[0]),int(p[1])),max(1,int(w*SS*(1-u)**.8+.8)),1.0,-1,cv2.LINE_AA)
        if depth and r.rand()<.035: s=r.choice([-1,1]); root(M,p/SS,(d[0]*.6-d[1]*s,d[1]*.6+d[0]*s),l*r.uniform(.15,.36)*(1-u*.5),w*(1-u)*.6,seed*31+k,depth-1)
b=L2[1]; Lx=[q for q in b if q[0]=='L'][0]; e_=[q for q in b if q[0]=='e'][-1]; M_=L1[1][0]
root(B,(Lx[3]-20,Lx[4]-9),(1,.10),620,5.5,11); root(B,(Lx[1]+14,Lx[4]-8),(-1,.06),430,5,17); root(A,(M_[1]+12,M_[4]-6),(-1,.12),150,4,5); root(B,(e_[3]-14,e_[4]-22),(1,-.10),190,4,23)
# the moon: a thin old crescent behind the word
yy,xx=np.mgrid[0:H*SS,0:W*SS].astype(np.float32)/SS; cx,cy,rr=1690,322,232; d1=np.hypot(xx-cx,yy-cy); d2=np.hypot(xx-cx-50,yy-cy+30); C=np.clip(rr-d1,0,1)*np.clip(d2-rr*.985,0,1)
T=np.maximum(A,B)
# etching: the edge is bitten, the foot dissolves
h,w=T.shape; g=cv2.GaussianBlur(np.maximum(T,C),(0,0),1.6*SS); n=fbm(h,w,26*SS,4)*.12+fbm(h,w,7*SS,9)*.075; E=np.clip((g+n*(.75)-.47)*5.0,0,1)
foot=np.zeros_like(E); 
for (y0,y1,x0,x1) in((300,470,0,1330),(770,965,300,W)): foot=np.maximum(foot,np.clip((yy-y0)/(y1-y0),0,1)*(yy<y1+60)*(xx>x0)*(xx<x1)*(1 if y0>500 else (yy<520)))
foot*=(np.hypot(xx-cx,yy-cy)>rr+4)|(yy>560); wear=np.clip(fbm(h,w,70*SS,13)*.26*(.25+foot)+fbm(h,w,8*SS,14)*.20*(.3+foot)+1.30-foot*1.02,0,1); E*=wear
# thin scratches of light and dark
sc=np.abs(fbm(h,w,90*SS,21)); cr=np.clip(1-sc/.018,0,1)*(fbm(h,w,300*SS,5)>-.1); val=np.clip(.95+.075*fbm(h,w,50*SS,31)-.34*foot,.35,1)*(1-.65*cr)
# the scarf
S_=np.zeros((h,w),np.float32); Sh=np.zeros((h,w),np.float32); P=[(60,560),(260,500),(470,560),(700,612),(930,545),(1150,500),(1390,560),(1640,600),(1870,500),(2016,400)]; t=np.linspace(0,len(P)-1.001,900); pt=[]
for q in t:
    i=int(q); u=q-i; a,b_,c_,d_=[np.array(P[min(max(i+k,0),len(P)-1)],float) for k in(-1,0,1,2)]; pt.append(.5*((2*b_)+(c_-a)*u+(2*a-5*b_+4*c_-d_)*u*u+(3*b_-a-3*c_+d_)*u**3))
pt=np.array(pt); tg=np.gradient(pt,axis=0); tg/=np.linalg.norm(tg,axis=1,keepdims=True); nr=np.stack([-tg[:,1],tg[:,0]],1)
for k in range(len(pt)-1):
    u=k/len(pt); wd=(7+15*np.sin(np.pi*min(1,u*1.1))**.7)*(1-.86*max(0,(u-.80)/.2)); tw=math.cos(u*17+.6); w0=wd*(.30+.70*abs(tw)); q=np.array([pt[k]+nr[k]*w0,pt[k+1]+nr[k+1]*w0,pt[k+1]-nr[k+1]*w0,pt[k]-nr[k]*w0])*SS; cv2.fillConvexPoly(S_,q.astype(np.int32),1.0,cv2.LINE_AA); cv2.fillConvexPoly(Sh,q.astype(np.int32),float(.60+.40*(tw>0)-.25*(abs(tw)<.25)),cv2.LINE_AA)
# over some letters, under others
under=(np.sin(xx/145+.8)>.05); S_*=1-under*np.clip(E*1.4,0,1); S_=np.clip((cv2.GaussianBlur(S_,(0,0),SS*.8)+fbm(h,w,8*SS,44)*.05-.45)*6,0,1)
dn=lambda M: cv2.resize(M.astype(np.float32),(W,H),interpolation=cv2.INTER_AREA)
E,val,S_,Sh,foot=dn(E),dn(val),dn(S_),dn(Sh),dn(foot); E=E*(1-S_*.98) if False else E
let=np.dstack([val*c for c in(.955,.930,.905)]+[E]); cv2.imwrite(G+'/tex/logo.png',(let*255).clip(0,255).astype(np.uint8))
red=np.dstack([Sh*.17,Sh*.12,Sh*.80,S_]); cv2.imwrite(G+'/tex/logo_r.png',(red*255).clip(0,255).astype(np.uint8))
yy,xx=np.mgrid[0:H//4,0:W//4].astype(np.float32); o=np.clip((xx/(W/4))*.62+(yy/(H/4))*.18+fbm(H//4,W//4,40,8)*.10+.08,0,1); cv2.imwrite(G+'/tex/logo_i.png',(o*255).astype(np.uint8))
bg=np.zeros((H,W,3),np.float32); bg[:]=(40,27,20); a=let[...,3:]; im=bg*(1-a)+let[...,:3]*255*a; a=red[...,3:]; im=im*(1-a)+red[...,:3]*255*a; cv2.imwrite('/tmp/claude-0/s/307722518764/scratchpad/zz.png',cv2.resize(im,None,fx=.6,fy=.6,interpolation=cv2.INTER_AREA))
