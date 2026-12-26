"""Three grave drawers in the wall of the crypt (Traces.gd, t_drawers): one closed, two open. Carved out of the stone of the game:
a height map cut into it gives relief, shade and depth. usage: python source/art/drawers.py [preview.png]"""
import os,sys,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
HERE=os.path.dirname(os.path.abspath(__file__)); T=os.path.join(HERE,'..','..','project','tex'); W,H=960,400
def rd(n): i=cv2.imread(f'{T}/{n}.png',-1); return i[...,:3].astype(np.float32)/(65535. if i.dtype==np.uint16 else 255.)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def noise(w,h,s,seed):
    r=np.random.default_rng(seed); o=np.zeros((h,w),np.float32); a=1.
    for k in range(5): o+=a*cv2.resize(r.random((max(2,int(h/s)+2),max(2,int(w/s)+2))).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC); a*=.55; s=max(2,s/2.1)
    o-=o.min(); return o/o.max()
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); n1=noise(W,H,90,4); n2=noise(W,H,18,5)
def arch(cx,y0,y1,hw,r,wob=5.):
    """distance to an opening with a flat arch over it, below 0 inside. No line is quite straight"""
    x=np.abs(xx-cx+wob*(n1-.5)*2); top=y0+r*(x/hw)**2.4; return np.maximum(np.maximum(x-hw,top-yy),yy-y1)+(n2-.5)*5
s0=rd('grave_a')[250:470,160:330]; stone=cv2.resize(np.concatenate([np.concatenate([s0,s0[:,::-1],s0,s0[:,::-1]],1),np.concatenate([s0[::-1],s0[::-1,::-1],s0[::-1],s0[::-1,::-1]],1)],0)[:283],(W,H),interpolation=cv2.INTER_CUBIC); wall=rd('wallcrypt')[60:360,60:780]; wall=cv2.resize(wall,(W,H),interpolation=cv2.INTER_CUBIC)
C=[(180,0),(480,1),(780,1)]; hgt=np.zeros((H,W),np.float32); alb=stone*.95*(.86+.28*n1[...,None]); ao=np.ones((H,W),np.float32); dep=np.zeros((H,W),np.float32)
# the frame of worked stone: joints between the blocks, worn corners
for jx in (30,330,630,930): d=np.abs(xx-jx+8*(n1-.5)); hgt-=9*np.exp(-(d/3.4)**2)*((yy>118)&(yy<388)); ao*=1-.55*np.exp(-(d/5)**2)*((yy>118)&(yy<388))
d=np.abs(yy-112+7*(n1-.5)); hgt-=10*np.exp(-(d/3.4)**2); ao*=1-.6*np.exp(-(d/5)**2)
for cx,op in C:
    e=arch(cx,150,356,112,26); hgt-=ss(8,-14,e)*(16 if not op else 70); ao*=1-.60*np.exp(-((e+2)/11)**2)*(e<14)
    if op:
        inn=ss(0,-26,e); back=arch(cx+6,178,336,78,18); q=ss(26,-26,back)              # the hole narrows: a floor and walls that are lost after a hand's width
        floor=ss(330,356,yy)*(e<0); dep=np.maximum(dep,inn*(1-.55*floor)); alb=alb*(1-(inn*(.72+.26*q))[...,None])
        alb+=(np.exp(-((yy-350)/7)**2)*(e<-3)*.10)[...,None]*np.array([.8,.95,1.1],np.float32)*stone*3
    else:
        s=ss(4,-6,e); alb=alb*(1-s[...,None])+stone[::-1,::-1]*1.12*s[...,None]; hgt+=s*(3*(n1-.5))
        for k,sy in ((-1,1),(1,1)): r=np.hypot(xx-cx-k*78,yy-262); hgt-=6*np.exp(-(r/7)**2); ao*=1-.7*np.exp(-(r/8)**2)
        r=np.hypot(xx-cx,(yy-286)); ring=np.abs(r-24); m=np.exp(-(ring/4.2)**2)*ss(262,270,yy+0*xx); hgt+=9*m; alb=alb*(1-m[...,None]*.75)+np.array([.10,.10,.105])*m[...,None]*.9; ao*=1-.5*np.exp(-((ring-8)/6)**2)*(yy>266)
# the name on the beam above them
im=Image.new('L',(W,H),0); f=ImageFont.truetype(os.path.join(HERE,'..','..','project','fonts','CormorantGaramond.ttf'),92); f.set_variation_by_axes([600]); D=ImageDraw.Draw(im); t='A U B E R T'; w=D.textlength(t,font=f); D.text(((W-w)/2,2),t,font=f,fill=255)
let=cv2.GaussianBlur(np.asarray(im,np.float32)/255,(0,0),1.5); worn=ss(.12,.50,n2*.5+n1*.5); let*=.55+.45*worn; hgt-=let*9; ao*=1-.52*let
hgt+=(n2-.5)*5+(cv2.cvtColor(stone,cv2.COLOR_BGR2GRAY)-.4)*9; hs=cv2.GaussianBlur(hgt,(0,0),1.2); gx=cv2.Sobel(hs,cv2.CV_32F,1,0,ksize=3)/8; gy=cv2.Sobel(hs,cv2.CV_32F,0,1,ksize=3)/8
N=np.dstack([-gx*.55,gy*.55,np.ones_like(gx)]); N/=np.linalg.norm(N,axis=-1,keepdims=True)
# its outline is a broken block that lies in the wall, not a plate
mg=np.minimum(np.minimum(xx-14,W-14-xx),np.minimum(yy-8,H-8-yy))+(n1-.5)*34+(n2-.5)*12; A=ss(-2,16,mg)
col=np.clip(alb*ao[...,None]*(.62+.38*ss(0,60,mg))[...,None],0,1)
out=(np.dstack([col,A])*255+.5).astype(np.uint8); nr=((N[...,[2,1,0]]*.5+.5)*255+.5).astype(np.uint8)
cv2.imwrite(f'{T}/pr_drawers.png',out); cv2.imwrite(f'{T}/pr_drawers_n.png',nr)
if len(sys.argv)>1:
    L=np.array([-.45,.70,.42]); L/=np.linalg.norm(L); nl=np.clip((N*L).sum(-1),0,1)**1.2; v=col*(np.array([.56,.40,.34])*.5+nl[...,None]*np.array([.98,.80,.62])*.9); bg=wall*np.array([.56,.40,.34])*.55; cv2.imwrite(sys.argv[1],(np.clip((v*A[...,None]+bg*(1-A[...,None]))*1.5,0,1)*255).astype(np.uint8))
