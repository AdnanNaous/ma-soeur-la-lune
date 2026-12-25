import numpy as np,cv2
# periodic wallpaper multiplier, 12.8 x 4.9 m at 260 px/m
W,H=3328,1274; T=208 # .8 m
S=4; m=np.zeros((T*S,T*S),np.float32); c=T*S/2
def el(cx,cy,a,b,ang,v): cv2.ellipse(m,(int(cx),int(cy)),(int(a),int(b)),ang,0,360,v,-1,cv2.LINE_AA)
def motif(ox,oy):
    k=T*S
    for s in(-1,1):
        for t,(dx,dy,a,b,an) in enumerate([(.10,.10,.13,.045,55),(.13,-.02,.12,.04,20),(.09,-.13,.11,.035,-35),(.05,.19,.09,.03,75)]): el(ox+s*dx*k,oy-dy*k,a*k,b*k,-s*an,1.)
    el(ox,oy-.17*k,.035*k,.11*k,0,1.); el(ox,oy+.16*k,.03*k,.08*k,0,1.)
    # crescent heart
    el(ox,oy,.085*k,.085*k,0,0.); el(ox,oy,.07*k,.07*k,0,1.); el(ox+.03*k,oy-.012*k,.055*k,.055*k,0,0.)
k=T*S
for ox,oy in((c,c),(0,0),(k,0),(0,k),(k,k)): motif(ox,oy)
yy,xx=np.mgrid[0:k,0:k]/k  # ogee lattice
for sg in(0,.5):
    pass
d=np.abs(np.cos(2*np.pi*xx)+np.cos(2*np.pi*yy)); m=np.maximum(m,(d<.035).astype(np.float32)*.8)
m=cv2.resize(m,(T,T),interpolation=cv2.INTER_AREA); D=np.tile(m,(H//T+1,W//T))[:H]
r=np.random.default_rng(4)
def pn(fx,fy):  # periodic in x value noise
    g=r.random((fy+3,fx)); g=np.hstack([g,g[:,:3]]); b=cv2.resize(g.astype(np.float32),(int(W*(fx+3)/fx),int(H*(fy+3)/fy)),interpolation=cv2.INTER_CUBIC)
    # wrap: crop with offset 1 cell
    o=int(W/fx); return b[:H,o:o+W]
f=sum(pn(6*2**i,3*2**i)*.55**i for i in range(6)); f=(f-f.min())/(f.max()-f.min())
st=pn(170,2)*.6+pn(60,2)*.4; st=(st-st.min())/(st.max()-st.min())
z=np.linspace(1,0,H)[:,None]
drip=np.clip((st-.52)*4,0,1)*np.clip((z-.35)*1.6,0,1)
damp=1/(1+np.exp((f-.40)*22))              # mould blotches
fade=np.clip((f-.55)*2.2,0,1)
wear=sum(pn(40*2**i,16*2**i)*.6**i for i in range(4)); wear=(wear-wear.min())/(wear.max()-wear.min())
D=D*np.clip((wear-.25)*3,0,1)
v=1.0-.42*D-.50*damp-.33*drip+.35*fade; v*=.78+.22*np.clip((z)*1.3,0,1)
v=np.clip(v,.12,1.4)/1.4
rgb=np.stack([v*(1-.0*damp),v*(1+.10*damp),v*(1+.12*damp)],-1) # RGB
cv2.imwrite('tex/env2_paper_d.jpg',(np.clip(rgb[...,::-1],0,1)*255).astype(np.uint8),[1,95])
