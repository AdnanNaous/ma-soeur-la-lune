"""what the nights left behind: python props.py  -> tex/pr_*.png + _n.png   (bodies without faces, hands without bodies, a sheet)"""
from cast import *; from acts import rng; import sys
OUT=os.environ.get('GAME','/home/user/ma-soeur-la-lune/project')+'/tex/'; BL=rgb('5E1018'); BL2=rgb('8A1822'); SKIN=rgb('8C93A8')
def save(nm,V,P,pad=4):
    B=raster(V,P); c,n=page(V,B,P); ys,xs=np.where(c[...,3]>5); s=np.s_[max(0,ys.min()-pad):ys.max()+pad,max(0,xs.min()-pad):xs.max()+pad]; c,n=c[s],n[s]; al=(c[...,3]>8)
    cc=c.copy(); cc[~al,:3]=20; n=n.copy(); n[~al]=(128,128,255); cv2.imwrite(OUT+f'pr_{nm}.png',cc[...,[2,1,0,3]]); cv2.imwrite(OUT+f'pr_{nm}_n.png',n[...,::-1]); print(nm,c.shape); return cc
class Villager(Fig):
    """one of the masked people, after"""
    head=1.30; leg=.98; sh=.95; eye='sad'
    def __init__(s,c,l,h,seed): super().__init__(); s.c,s.l,s.h=rgb(c),rgb(l),rgb(h); s.H=hairdo(np.random.RandomState(seed),7,6,.16,.14,(.034,.044),bang=5,len_mid=.03,flick=.05)
    def parts(s,mo,i,par):
        P=[]
        def st(u,v,N,c_,x,y): q=np.sin(u*23+v*7)*.5+np.sin(u*11-v*13+1)*.5; e=(np.hypot(((u-.12+.5)%1-.5)*2.2,v-.22+.10*q)<.30); c_=c_.copy(); c_[e]=BL; e2=(np.hypot(((u-.12+.5)%1-.5)*2.2,v-.22+.10*q)<.17); c_[e2]=BL2*.6; return c_,None,None
        for sd in 'lr': P+=s.leg_(mo,i,sd,A3(26,27,38),rgb('2B2430'),h=.24)
        P.append(s.skirt(mo,i,par,s.c,.62,.104,.30,6,.045,hem=ragged(13,.10,.03,2),c2=hsv(s.c,.5))); P.append(s.torso(mo,i,s.l,(.112,.100,.108,.126,.062),fn=st)); P.append(s.neck(mo,i,.036,SKIN*.5))
        for sd in 'lr': P.append(s.arm(mo,i,sd,s.c,(.044,.038,.034))); P+=s.hand(mo,i,sd,SKIN*.8,1.05)
        P.append(s.cape(mo,i,par,s.l,.20,.062,.66,7,.035,hem=ragged(9,.2,.05,4))); par=dict(par); par['eyes']=0.0; P.append(s.skull(mo,i,par)); P+=s.comb(s.H,mo,i,par,s.h,hsv(s.h,.55),line=.7); return P
def body(F,clip,f,yaw,lean=0,pitch=0,hy=0,ground=.18,w=3.2,h=2.4,extra=None):
    mo=Motion(clip,[f,f],False,F.leg,F.head,hy,pitch,lean,None,F.sh,None,neck=F.neckup); V=View(230,w,h,ground,yaw,7); P=F.parts(mo,0,dict(drag=0,wave=0)); return V,P,mo
def hand(cut,curl,c,k=1.0,flip=1):
    """a hand that let go, or did not"""
    P=[]; H=A3(0,0,.045)*k; G=[tube([H+A3(-.075,0,0)*k,H,H+A3(.055,0,.012)*k,H+A3(.095,0,.012)*k],[.030*k,.034*k,.044*k,.040*k],14,16,.62,side=A3(0,1,0))]
    for j,(o,l) in enumerate(((-.030,.085),(-.010,.100),(.012,.095),(.032,.075))):
        a=H+A3(.092,o*flip,.012)*k; b=a+A3(l*.45,o*.25*flip,.030*(1-curl)+.012)*k; e=b+A3(l*(.5-.55*curl),0,-.034-.03*curl)*k; g=e+A3(l*(.30-.55*curl),0,-.026)*k; G.append(tube([a,b,e,g],[.0135*k,.0125*k,.0112*k,.0070*k],9,12))
    G.append(tube([H+A3(.01,-.036*flip,.0)*k,H+A3(.050,-.072*flip,.012)*k,H+A3(.090,-.080*flip,-.010)*k],[.015*k,.0135*k,.008*k],9,9)); P.append(dict(g=join(G),c=c))
    if cut: P.append(dict(g=ball(H+A3(-.079,0,0)*k,A3(.010,.030,.026)*k),c=BL2,crease=0)); P.append(dict(g=tube([H+A3(-.075,.004,.004)*k,H+A3(-.112,.006,.006)*k],[.011*k,.0125*k],10,5),c=IVORY)); P.append(dict(g=tube([H+A3(-.074,-.012,-.006)*k,H+A3(-.098,-.016,-.010)*k],[.006*k,.007*k],8,5),c=IVORY))
    return P
def pool(r,seed,z=.004,c=BL):
    a=np.linspace(0,2*np.pi,64,endpoint=False); R=np.random.RandomState(seed); q=1+.16*np.sin(a*3+R.rand()*6)+.10*np.sin(a*5+R.rand()*6)+.05*np.sin(a*9); X=np.stack([np.stack([np.sin(a)*r[0]*q*t,np.cos(a)*r[1]*q*t,np.full(64,z*(1-t))],1) for t in (0.001,.5,.8,1)],0); return dict(g=sheet(X,True),c=c,s0=(.8,.8,.8),s1=(.6,.6,.6),line=.3)
if __name__=='__main__':
    V1=Villager('3A4058','545C78','6A6470',3); V2=Villager('4A3A40','6A5058','3C3238',7)
    v,P,_=body(V1,'Death01',58,60); save('corpse1',v,P)
    v,P,_=body(V2,'Sitting_Idle_Loop',5,56,16,34); save('corpse2',v,P)
    v,P,_=body(V2,'LayToIdle',1,62); save('corpse3',v,P)
    v=View(520,.62,.42,.10,20,22); save('hand1',v,[pool((.15,.10),3)]+hand(1,.35,SKIN*.85))
    v=View(520,.62,.42,.10,150,26); save('hand2',v,[pool((.17,.09),5)]+hand(1,.95,A3(22,24,38),1.05,-1))
    # somebody pulled the sheet up as far as it goes, and laid his scarf on it
    B_=CAST['bastien'](); mo=Motion('Death01',[58,58],False,B_.leg,1.15,0,0,0,None,B_.sh); J=np.array([mo.pos(b,0) for b in BONES]); ax=unit((mo.pos('Head',0)-mo.pos('foot_l',0))*A3(1,1,0)); sd=np.array([-ax[1],ax[0],0]); c0=(mo.pos('pelvis',0))*A3(1,1,0); nu,nv=120,60; X=np.zeros((nv,nu,3)); L=np.linspace(-1.02,1.02,nu); W_=np.linspace(-.52,.52,nv); rel=J-c0; u=rel@ax; w=rel@sd; z=J[:,2]
    for j in range(nv):
        for i in range(nu):
            d=((u-L[i])/.21)**2+((w-W_[j])/.19)**2; e_=np.minimum(z+.075,.27)*np.exp(-d*.7); h=.045*np.log(np.exp(e_/.045).mean()*3+1e-9); h=min(h,.30); h=max(h,.0)*1.0; fold=.007*math.sin(L[i]*23+W_[j]*9)+.006*math.sin(L[i]*13-W_[j]*17); q=abs(W_[j])/.52; X[j,i]=c0+ax*L[i]*(1+.02*math.sin(W_[j]*20))+sd*W_[j]*(1+.05*math.sin(L[i]*13))+A3(0,0,max(.006,h*(1-q**6)+fold*(1-q)))
    def st(u,v,N,c_,x,y): e=np.hypot((u-.60)*3.0,(v-.52)*1.4)+.05*np.sin(u*60)+.05*np.sin(v*31)<.0; return c_,None,None
    P=[dict(g=sheet(X),c=rgb('C2C8D6'),c2=rgb('98A2BC'))]; g=ap(np.eye(4),c0+ax*.42); Q=[c0+ax*(.40+.05*k)+sd*(-.30+.12*k)+A3(0,0,.262+.012*math.sin(k*2)) for k in range(6)]; Q=[q+A3(0,0,-.10 if k in(0,5) else (-.03 if k in(1,4) else 0)) for k,q in enumerate(Q)]; P.append(dict(g=tube(Q,[.050]*6,10,30,.35),c=rgb('C07A34'),back=-.10)); v=View(230,2.9,1.5,.25,60,12); save('sheet',v,P)
