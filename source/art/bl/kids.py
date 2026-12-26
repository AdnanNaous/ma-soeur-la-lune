"""what two sisters drew with wax crayons on brown paper. python kids.py OUTDIR"""
import sys,math; import numpy as np,cv2
def sheet(i):
    R=np.random.RandomState(40+i); H,W=300,240 if i%2 else 400; n=cv2.GaussianBlur(R.rand(H,W).astype(np.float32),(0,0),14); n=(n-n.min())/(n.max()-n.min()); im=np.stack([np.full((H,W),v,np.float32) for v in(104,130,148)],-1)*(0.72+.36*n[...,None]); im+=R.normal(0,5,(H,W,1)); wax=np.clip(cv2.GaussianBlur(R.rand(H,W).astype(np.float32),(0,0),1.1)*3.2-.95,0,1)
    def line(P,c,w=4):
        P=np.array(P,float); m=np.zeros((H,W),np.uint8); q=[]
        for a,b in zip(P[:-1],P[1:]):
            k=max(2,int(np.hypot(*(b-a))/9)); q+=[a+(b-a)*t/k for t in range(k)]
        q=np.array(q+[P[-1]])+R.normal(0,1.5,(len(q)+1,2)); cv2.polylines(m,[q.astype(np.int32)],False,255,w,cv2.LINE_AA); a=(m/255.*wax)[...,None]; im[:]=im*(1-a)+np.array(c,float)[::-1]*a
    def disc(cx,cy,r,c,w=5): [line([(cx+(r-j*w*.9)*math.cos(t),cy+(r-j*w*.9)*math.sin(t)*R.uniform(.96,1.04)) for t in np.linspace(0,6.6,26)],c,w) for j in range(int(r/(w*.9)))]
    def girl(x,y,h,c,hair=(214,208,196)): line([(x,y-h*.62),(x-h*.24,y-h*.12),(x+h*.24,y-h*.12),(x,y-h*.62)],c,6); disc(x,y-h*.76,h*.13,hair,4); [line([(x+d*h*.09,y-h*.12),(x+d*h*.11,y)],(20,18,22),4) for d in(-1,1)]; [line([(x,y-h*.5),(x+d*h*.3,y-h*.36)],(20,18,22),4) for d in(-1,1)]
    red,blu,wh,bk=(150,24,26),(52,70,128),(226,222,208),(16,14,18)
    if i==0: disc(W*.5,H*.36,64,wh); girl(W*.36,H*.92,120,red); girl(W*.64,H*.92,96,blu)
    if i==1: disc(W*.5,H*.42,78,red); [line([(W*.12+k*22,H*.97),(W*.12+k*22+R.uniform(-8,8),H*.72+R.uniform(-14,20))],bk,5) for k in range(9)]
    if i==2: line([(60,250),(60,130),(140,60),(220,130),(220,250),(60,250)],bk,5); disc(300,80,38,wh); girl(300,262,90,blu); [line([(80,160),(110,160),(110,190),(80,190),(80,160)],(200,160,60),5)]
    if i==3: girl(W*.5,H*.55,110,blu); [line([(8,H*(.60+.05*k)+R.uniform(-3,3)),(W-8,H*(.60+.05*k)+R.uniform(-3,3))],bk,9) for k in range(8)]
    if i==4: girl(130,250,130,red); girl(250,250,104,blu); line([(160,186),(224,196)],bk,5); [line([(x,20),(x+R.uniform(-9,9),70)],bk,3) for x in range(20,390,24)]
    b=cv2.GaussianBlur(n,(0,0),3); im*=(1-.35*(b>.72))[...,None] if i%2 else 1; m=np.full((H,W),255,np.uint8); R2=np.random.RandomState(i); e=cv2.GaussianBlur(R2.rand(H,W).astype(np.float32),(0,0),5); e=(e-e.mean())/e.std(); yy,xx=np.mgrid[:H,:W]; d=np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy)); m[(d+e*2.2)<4]=0
    return np.dstack([np.clip(im,0,255).astype(np.uint8),m])
if __name__=='__main__':
    for i in range(5): cv2.imwrite(f'{sys.argv[1]}/kid_{i}.png',sheet(i))
