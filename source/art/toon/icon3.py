"""the app icon and the face in the dark: python icon3.py"""
import portrait3 as pt; from portrait3 import *; from scenes import canvas,over,save
P_=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project')+'/'
def moon(n,r,cx,cy,sky=True):
    yy,xx=np.mgrid[0:n,0:n].astype(np.float32); d=np.hypot(xx-cx,yy-cy); T=cv2.imread(P_+'tex/moon.png',-1); R=int(r*2); c_=int(T.shape[0]*.024); T=T[c_:-c_,c_:-c_]; t=cv2.resize(T[...,:3],(R,R),interpolation=cv2.INTER_AREA).astype(np.float32)/255; im=np.zeros((n,n,3),np.float32)
    g=np.clip(yy/n,0,1)[...,None]; im[:]=np.array([.030,.040,.085])*(1-g)+np.array([.075,.105,.190])*g
    st=np.random.RandomState(4); 
    for _ in range(70): x,y=st.randint(0,n,2); cv2.circle(im,(int(x),int(y)),1 if n<600 else 2,(.45,.5,.62),-1,cv2.LINE_AA)
    im+=np.exp(-np.maximum(0,d-r)/(n*.10))[...,None]*np.array([.20,.27,.44]); x0,y0=int(cx-r),int(cy-r); m=np.clip(r-d,0,1)[...,None]; M=np.zeros_like(im); ys=slice(max(0,y0),min(n,y0+R)); xs=slice(max(0,x0),min(n,x0+R)); M[ys,xs]=t[ys.start-y0:ys.stop-y0,xs.start-x0:xs.stop-x0][...,::-1]; l=M.mean(2,keepdims=True); M=np.clip((l*.75+.30),0,1)*np.array([.86,.92,1.06]); im=im*(1-m)+np.clip(M,0,1)*m; return np.clip(im,0,1)
if __name__=='__main__':
    o,_=shoot('margaux','x',('sad',1.05,1.30,-4,-14),0,smoke=False,view=30,fr=(.80,1.43),par2=dict(drag=.40),warm=.8,size=(1500,1500)); a=o[...,3:].astype(np.float32)/255; fg=o[...,:3].astype(np.float32)/255
    def comp(n,k,dy,mr,mc,bg=True):
        B=moon(n,n*mr,n*mc[0],n*mc[1]) if bg else np.zeros((n,n,3),np.float32); A=np.zeros((n,n,1),np.float32); s=int(n*k); q=cv2.resize(np.dstack([fg*a,a]),(s,s),interpolation=cv2.INTER_AREA); x0=(n-s)//2; y0=int(n*dy); F=np.zeros((n,n,4),np.float32); y1=min(n,y0+s); F[max(0,y0):y1,max(0,x0):min(n,x0+s)]=q[max(0,-y0):y1-y0,max(0,-x0):s-max(0,(x0+s)-n)]; return B*(1-F[...,3:])+F[...,:3],F
    im,_=comp(1024,1.22,-.02,.40,(.5,.44)); yy=np.linspace(0,1,1024)[:,None,None]; fog=np.clip((yy-.72)/.28,0,1)**1.4*.85; im=im*(1-fog)+np.array([.10,.14,.24])*fog; wr=lambda p,i: cv2.imwrite(p,(np.clip(i,0,1)*255).astype(np.uint8)[...,[2,1,0]+([3] if i.shape[2]==4 else [])]); wr(P_+'icon.png',cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA))
    L=cv2.resize(im,(192,192),interpolation=cv2.INTER_AREA); m=np.zeros((768,768),np.uint8); cv2.rectangle(m,(150,0),(618,768),255,-1); cv2.rectangle(m,(0,150),(768,618),255,-1); [cv2.circle(m,c,150,255,-1) for c in((150,150),(618,150),(150,618),(618,618))]; m=cv2.resize(m,(192,192),interpolation=cv2.INTER_AREA)/255.; wr(P_+'icon_legacy.png',np.dstack([L,m]).astype(np.float32))
    wr(P_+'icon_bg.png',moon(432,432*.29,216,200)); _,F=comp(432,.86,.10,.3,(.5,.5),False); f4=np.dstack([F[...,:3]/np.maximum(F[...,3:],1e-4),F[...,3:]]); wr(P_+'icon_fg.png',f4)
    lum=F[...,:3].mean(2); face=(lum<.10)&(F[...,3]>.6); mono=np.zeros((432,432,4),np.float32); mono[...,:3]=1; yy_,xx_=np.mgrid[0:432,0:432]; dk=cv2.dilate(((lum<.05)&(F[...,3]>.9)&(yy_<300)).astype(np.uint8),np.ones((9,9))); mono[...,3]=F[...,3]*np.where((lum>.16)&((dk==0)|(lum>.62)),1.0,.0); wr(P_+'icon_mono.png',mono)
    w,_=shoot('weeper','x',('hollow',1.25,1.45,-6,-40),0,smoke=False,view=40,fr=(.66,1.68),par2=dict(drag=.05),warm=.0,fade=False,size=(1920,1080)); C=canvas(); C[...,:3]=(.004,.005,.010); C[...,3]=1; over(C,w,960,600,1.15); cv2.imwrite(P_+'tex/po_weeper.png',(C[...,[2,1,0]]*255).clip(0,255).astype(np.uint8))
