"""The Keeper's long arms for the rhythm moment: a hand that closes (six drawings), a forearm of two bones, an upper arm.
Drawn as soft bodies: every bone is a round capsule in space, neighbours melt into each other, and the height of the
result gives the normal map, so the lights in the game model it. python limb.py PROJECT/tex"""
import numpy as np,cv2,sys
O=sys.argv[1]; SS=2; r=np.random.RandomState(5)
def noise(h,w,s,seed):
    q=np.random.RandomState(seed).rand(max(3,int(h/s)+3),max(3,int(w/s)+3)).astype(np.float32); return cv2.resize(q,(w,h),interpolation=cv2.INTER_CUBIC)
def draw(h,w,C,k=3.0,seed=1,claw=()):
    """C: capsules (x0,y0,z0,r0, x1,y1,z1,r1). Returns colour with alpha, and the normal map"""
    H,W=h*SS,w*SS; Y,X=np.mgrid[0:H,0:W].astype(np.float32); X=X/SS+.25; Y=Y/SS+.25; X+=(noise(H,W,26*SS,seed)-.5)*2.6; Y+=(noise(H,W,26*SS,seed+1)-.5)*2.6
    top=np.full((H,W),-1e3,np.float32); low=np.zeros((H,W),np.float32); pale=np.zeros((H,W),np.float32); own=np.full((H,W),-1e3,np.float32)
    for i,c in enumerate(C):
        x0,y0,z0,a,x1,y1,z1,b=c; dx,dy=x1-x0,y1-y0; u=np.clip(((X-x0)*dx+(Y-y0)*dy)/(dx*dx+dy*dy+1e-6),0,1); knob=1+.20*np.cos(u*2*np.pi)*(0 if i in claw else 1); R=(a+(b-a)*u)*knob; d=np.sqrt((X-x0-u*dx)**2+(Y-y0-u*dy)**2)
        low+=np.exp(-(d-R)/k); q=np.where(d<R,z0+(z1-z0)*u+np.sqrt(np.maximum(R*R-d*d,0)),-1e3); m=q>own; own=np.where(m,q,own); pale=np.where(m,(1.0 if i in claw else .28*np.abs(np.cos(u*np.pi))**3),pale); top=np.logaddexp(top*.5,np.where(d<R+k*2,(z0+(z1-z0)*u+np.sqrt(np.maximum(R*R-d*d,0))-np.maximum(d-R,0)*3),-1e3)*.5)/.5
    s=-k*np.log(low+1e-9); al=np.clip(.5-s/1.3,0,1); hgt=cv2.GaussianBlur(np.maximum(top,-20).astype(np.float32),(0,0),1.1*SS); gx=cv2.Sobel(hgt,cv2.CV_32F,1,0,ksize=3)/8*SS; gy=cv2.Sobel(hgt,cv2.CV_32F,0,1,ksize=3)/8*SS
    n=np.stack([-gx,-gy,np.ones_like(gx)*1.0],2); n/=np.linalg.norm(n,axis=2,keepdims=True)
    g=noise(H,W,5*SS,seed+3)*.5+noise(H,W,13*SS,seed+4)*.5; sc=np.clip(noise(H,W,3*SS,seed+7)-.80,0,1)*3.0; pale=cv2.GaussianBlur(pale.astype(np.float32),(0,0),1.6*SS)
    base=np.array([.120,.092,.088],np.float32)[None,None]*(.55+.75*g)[...,None]; bone=np.array([.46,.50,.52],np.float32)[None,None]*(.6+.6*g)[...,None]; col=base+(bone-base)*np.clip(pale,0,1)[...,None]; col*=(.35+.65*np.clip(n[...,2],0,1))[...,None]; col+=np.array([.02,.02,.10],np.float32)*sc[...,None]*.5
    out=np.dstack([np.clip(col,0,1),al])*255; nm=np.dstack([np.full_like(al,1.0),-n[...,1]*.5+.5,n[...,0]*.5+.5])*255
    f=lambda z:cv2.resize(z.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA); return f(out),f(nm)
def hand(c):
    """c: 0 open and spread, 1 closed. The wrist is at the bottom, the palm looks at you"""
    C=[]; cl=[]; WX,WY=140,378; P=[(-46,-150),(-17,-168),(14,-166),(42,-146)]; ang=[-.50,-.15,.16,.46]; ln=[(62,48,38),(74,57,42),(70,55,42),(56,43,34)]
    for (px,py),a,l in zip(P,ang,ln):
        C.append((WX+px*.30,WY,0,9,WX+px,WY+py*.98,6,8.5)); a=a*(1-.45*c); x,y,z=WX+px,WY+py*.98,6; pit=0; R=7.6
        for j,q in enumerate(l):
            pit+=c*(.62,.95,.80)[j]+(.05,.10,.16)[j]; w=a+(.05-.10*(a>0))*j; X=x+np.sin(w)*np.cos(pit)*q; Y=y-np.cos(w)*np.cos(pit)*q; Z=z+np.sin(pit)*q; C.append((x,y,z,R,X,Y,Z,R*.86)); x,y,z=X,Y,Z; R*=.86
        pit+=.25+.3*c; X=x+np.sin(w)*np.cos(pit)*40; Y=y-np.cos(w)*np.cos(pit)*40; cl.append(len(C)); C.append((x,y,z,R*.9,X,Y,z+np.sin(pit)*40,.8))
    x,y,z=WX-26,WY-52,8; a=-1.12*(1-.5*c); R=9; pit=0
    C.append((WX-6,WY-8,2,10,x,y,z,9.5))
    for j,q in enumerate((58,46)):
        pit+=c*(.7,.8)[j]+.08; X=x+np.sin(a+.28*j)*np.cos(pit)*q; Y=y-np.cos(a+.28*j)*np.cos(pit)*q; Z=z+np.sin(pit)*q; C.append((x,y,z,R,X,Y,Z,R*.84)); x,y,z=X,Y,Z; R*=.84
    pit+=.3; cl.append(len(C)); C.append((x,y,z,R*.9,x+np.sin(a+.6)*np.cos(pit)*34,y-np.cos(a+.6)*np.cos(pit)*34,z+np.sin(pit)*34,.8))
    C.append((WX-10,WY+22,-2,12,WX-4,WY-14,0,12)); C.append((WX+12,WY+22,-2,11,WX+6,WY-16,0,11)); C.append((WX-30,WY-96,-3,17,WX+26,WY-96,-3,17)); C.append((WX-12,WY-48,-3,17,WX+14,WY-54,-3,17))
    return draw(400,280,C,3.4,3,claw=set(cl))
def fore():
    C=[(38,18,0,13,42,58,3,8),(42,58,3,8,36,250,5,7),(36,250,5,7,40,392,2,14),(62,22,-2,11,66,70,0,7.5),(66,70,0,7.5,60,300,2,7),(60,300,2,7,58,394,-1,13)]
    for i in range(5): x=34+r.rand()*32; C.append((x,40+r.rand()*30,1,2.2,50+r.uniform(-12,12),340+r.rand()*30,3,1.7))      # sinews
    return draw(412,100,C,3.0,21)
def upper():
    C=[(50,24,0,19,50,80,2,10.5),(50,80,2,10.5,48,300,3,10),(48,300,3,10,50,388,0,20)]
    for i in range(4): C.append((36+r.rand()*28,30,1,3.0,40+r.rand()*20,360,3,2.0))
    return draw(412,100,C,3.0,31)
def save(n,L):
    c=np.concatenate([q[0] for q in L],1); m=np.concatenate([q[1] for q in L],1); cv2.imwrite(f'{O}/{n}.png',np.clip(c,0,255).astype(np.uint8)); cv2.imwrite(f'{O}/{n}_n.png',np.clip(m,0,255).astype(np.uint8)); print(n,c.shape)
save('limb_h',[hand(c) for c in (0,.2,.4,.6,.8,1.0)]); save('limb_f',[fore()]); save('limb_u',[upper()])
