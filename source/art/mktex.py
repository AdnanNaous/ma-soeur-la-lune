import numpy as np,cv2,cairocffi as cairo,math,os
_iw=cv2.imwrite
def _w(p,*a):
    if __name__=='__main__' and not p.endswith('moon.png'): return _iw(p,*a)
cv2.imwrite=_w
T='/home/claude/game/tex/'
rs=np.random.RandomState(4)
def fbm(n,base,octs,seed,pers=.5):
    r=np.random.RandomState(seed); out=np.zeros((n,n),np.float32); a=1;s=0
    for o in range(octs):
        k=base*2**o; g=r.rand(k,k).astype(np.float32); g=np.pad(g,((2,3),(2,3)),mode='wrap'); big=cv2.resize(g,None,fx=n/k,fy=n/k,interpolation=cv2.INTER_CUBIC); off=int(2*n/k); out+=a*big[off:off+n,off:off+n]; s+=a; a*=pers
    out/=s; return (out-out.min())/(out.max()-out.min())
n=512; cv2.imwrite(T+'noise.png',(np.dstack([fbm(n,4,6,3,.55),fbm(n,6,5,2),fbm(n,4,6,1)])*255).astype(np.uint8))
def rad(n,f):
    y,x=np.mgrid[0:n,0:n]; d=np.hypot(x-n/2+.5,y-n/2+.5)/(n/2); return f(np.clip(d,0,1))
# light texture
l=rad(512,lambda d:(1-d)**2*(1+0*d)*.75+.45*np.exp(-d*d*22)*(1-d)); l=np.clip(l/l.max(),0,1); cv2.imwrite(T+'light.png',np.dstack([(l*255).astype(np.uint8)]*3))
g=rad(256,lambda d:np.clip(np.exp(-d*d*9)-np.exp(-9.),0,1)); cv2.imwrite(T+'dot.png',np.dstack([np.full((256,256,3),255,np.uint8),(g*255).astype(np.uint8)]))
g=rad(256,lambda d:np.clip((1-d)**1.6,0,1)*(1-np.exp(-d*3)*.0)); sm=fbm(256,4,5,9); cv2.imwrite(T+'smoke.png',np.dstack([np.full((256,256,3),255,np.uint8),(np.clip(g*(sm*1.7-.25),0,1)*255).astype(np.uint8)]))
# ring
g=rad(512,lambda d:np.exp(-((d-.82)/.035)**2)+.35*np.exp(-((d-.76)/.09)**2)*(d<.84)); cv2.imwrite(T+'ring.png',np.dstack([np.full((512,512,3),255,np.uint8),(np.clip(g,0,1)*255).astype(np.uint8)]))
def surf(w,h,f,name):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); c=cairo.Context(s); f(c); a=np.ndarray((h,w,4),np.uint8,bytes(s.get_data())).copy().astype(np.float32); al=a[...,3:]/255; a[...,:3]=np.where(al>0,a[...,:3]/np.maximum(al,1e-3),255); _iw(T+name,np.clip(a,0,255).astype(np.uint8))
def leaf(c):
    c.set_source_rgb(1,1,1); c.move_to(4,32); c.curve_to(18,4,44,8,60,30); c.curve_to(44,54,18,58,4,32); c.fill(); c.set_source_rgba(.5,.5,.5,.6); c.set_line_width(2); c.move_to(4,32); c.line_to(58,30); c.stroke()
surf(64,64,leaf,'leaf.png')
def shard(c): c.set_source_rgb(1,1,1); c.move_to(8,50); c.line_to(30,6); c.line_to(56,38); c.line_to(34,58); c.close_path(); c.fill(); c.set_source_rgba(.6,.65,.8,.8); c.move_to(8,50); c.line_to(34,58); c.line_to(56,38); c.line_to(34,46); c.fill()
surf(64,64,shard,'shard.png')
def flake(c):
    c.translate(32,32); c.set_source_rgb(1,1,1); c.set_line_width(3); c.set_line_cap(1)
    for i in range(6): c.save(); c.rotate(i*math.pi/3); c.move_to(0,0); c.line_to(0,-26); c.move_to(0,-15); c.line_to(7,-22); c.move_to(0,-15); c.line_to(-7,-22); c.stroke(); c.restore()
surf(64,64,flake,'flake.png')
def moth(sp):
    def f(c):
        c.translate(64,64)
        for s in(-1,1):
            c.save(); c.scale(s*sp,1); gr=cairo.LinearGradient(0,0,56,-20); gr.add_color_stop_rgba(0,.75,.85,1,1); gr.add_color_stop_rgba(.7,1,1,1,1); gr.add_color_stop_rgba(1,.6,.75,1,.9); c.set_source(gr)
            c.move_to(2,-6); c.curve_to(16,-44,50,-52,58,-34); c.curve_to(60,-14,34,2,3,4); c.close_path(); c.fill(); c.move_to(2,2); c.curve_to(24,4,42,14,36,34); c.curve_to(26,48,8,30,2,12); c.close_path(); c.fill()
            c.set_source_rgba(.25,.35,.7,.55); c.arc(38,-28,7,0,7); c.fill(); c.arc(24,20,5,0,7); c.fill(); c.restore()
        c.set_source_rgb(.85,.9,1); c.save(); c.scale(1,3.4); c.arc(0,1,5,0,7); c.fill(); c.restore(); c.set_source_rgb(1,1,1); c.set_line_width(1.8); c.move_to(-1,-16); c.curve_to(-6,-28,-12,-32,-16,-32); c.move_to(1,-16); c.curve_to(6,-28,12,-32,16,-32); c.stroke()
    return f
surf(128,128,moth(1),'moth_a.png'); surf(128,128,moth(.42),'moth_b.png')
# moon 1024
N=1024; y,x=np.mgrid[0:N,0:N]; X=(x-N/2)/(N*.47); Y=(y-N/2)/(N*.47); R=np.hypot(X,Y); Z=np.sqrt(np.clip(1-R*R,0,1))
u=(np.arctan2(X,Z+1e-6)/math.pi*.5+.5); v=np.arcsin(np.clip(Y,-1,1))/math.pi+.5
def samp(f,k): return cv2.remap(f,((u*k)%1*(f.shape[0]-1)).astype(np.float32),((v*k)%1*(f.shape[0]-1)).astype(np.float32),cv2.INTER_LINEAR)
h=samp(fbm(1024,3,8,12,.55),1.4); mar=samp(fbm(1024,4,5,21,.5),1.1); H=h*.5
r=np.random.RandomState(8)
for i in range(420):
    a=r.rand()*6.283; q=math.sqrt(r.rand())*.98; cx,cy=q*math.cos(a),q*math.sin(a); cr=.008+.09*r.rand()**5; f=math.sqrt(max(.05,1-q*q)); ux,uy=math.cos(a),math.sin(a); dx,dy=X-cx,Y-cy; dr=(dx*ux+dy*uy)/f; dt=-dx*uy+dy*ux; d=np.hypot(dr,dt)/cr; H+=np.where(d<1.6,cr*3.2*(np.exp(-((d-1)/.17)**2)*.8-np.clip(1-d*d,0,1)*.7),0)
gy,gx=np.gradient(cv2.GaussianBlur(H.astype(np.float32),(0,0),1.1)); sh=1+np.clip((-gx*.8-gy*.9)*22,-.6,.6)
alb=.80-.42*np.clip((mar-.46)*3.2,0,1)+.18*(h-.5); L=alb*sh*(.62+.38*Z**.45); col=np.dstack([L*1.03,L*1.0,L*.95]); A=np.clip((1-R)*N*.47/1.6,0,1); cv2.imwrite(T+'moon.png',np.dstack([np.clip(col*255,0,255),A*255]).astype(np.uint8))
# far conifers strip (tileable) as silhouette with vertical gradient alpha detail
def conifers(name,W,Hh,n,hmin,hmax,seed,dens=1):
    r=np.random.RandomState(seed)
    def f(c):
        c.set_source_rgb(.55,.6,.7)
        T_=sorted([(r.rand()*W,r.uniform(hmin,hmax)) for _ in range(n)],key=lambda t:-t[1])
        for x,hh in T_:
            for ox in(-W,0,W):
                X0=x+ox
                if X0<-200 or X0>W+200: continue
                rr=np.random.RandomState(int(x*7)); y=Hh-hh; w=hh*.028; c.move_to(X0-w*.25,y); c.line_to(X0+w*.25,y); c.line_to(X0+w,Hh); c.line_to(X0-w,Hh); c.fill(); k=0; yy=y+hh*.03
                while yy<Hh-hh*.06:
                    t=(yy-y)/hh; L=hh*.20*t**.8+4
                    for s in(-1,1):
                        l=L*rr.uniform(.65,1.15); dr=l*rr.uniform(.25,.5); c.move_to(X0,yy-3); c.curve_to(X0+s*l*.4,yy-2,X0+s*l*.8,yy+dr*.6,X0+s*l,yy+dr); 
                        for q in range(4): c.line_to(X0+s*l*(.85-.2*q),yy+dr*(.75-.15*q)+rr.uniform(4,13)); c.line_to(X0+s*l*(.75-.2*q),yy+dr*(.6-.15*q)+3)
                        c.line_to(X0,yy+hh*.03); c.close_path(); c.fill()
                    yy+=hh*.030*rr.uniform(.7,1.25)
    surf(W,Hh,f,name)
conifers('conif_a.png',2048,700,34,300,660,3); conifers('conif_b.png',2048,460,60,140,420,7)
# mountains
def mount(c):
    r=fbm(2048,3,8,31,.5)[100]; r2=np.roll(r,0); c.set_source_rgb(.5,.58,.72); c.move_to(0,600)
    for i in range(0,2049,4): c.line_to(i,520-420*r2[i%2048]**1.2)
    c.line_to(2048,600); c.close_path(); c.fill()
surf(2048,600,mount,'mount.png')
def roofs(c):
    r=np.random.RandomState(5); c.set_source_rgb(.5,.55,.68); x=0
    while x<2048:
        w=r.uniform(90,190); h=r.uniform(120,240); rh=r.uniform(90,190)
        for ox in(0,-2048):
            c.move_to(x+ox,460); c.line_to(x+ox,460-h); c.line_to(x+ox-12,460-h+6); c.line_to(x+ox+w/2,460-h-rh); c.line_to(x+ox+w+12,460-h+6); c.line_to(x+ox+w,460-h); c.line_to(x+ox+w,460); c.fill(); c.rectangle(x+ox+w*.7,460-h-rh*.9,18,rh*.6); c.fill()
        x+=w+r.uniform(-14,60)
    c.rectangle(1180,60,64,400); c.fill(); c.move_to(1168,64); c.line_to(1212,-60); c.line_to(1256,64); c.fill()
surf(2048,460,roofs,'roofs.png')
def grassfg(c):
    r=np.random.RandomState(6)
    for i in range(520):
        x=r.rand()*1024; h=r.uniform(50,190)*(.6+.4*math.sin(x*.012)**2); l=r.uniform(-50,50); w=r.uniform(3,7); s=r.uniform(.5,1); c.set_source_rgb(.5*s,.58*s,.66*s)
        for ox in(-1024,0,1024): c.move_to(x+ox-w,220); c.curve_to(x+ox-w*.6,220-h*.5,x+ox+l*.4,220-h*.8,x+ox+l,220-h); c.curve_to(x+ox+l*.5+w,220-h*.7,x+ox+w,220-h*.4,x+ox+w,220); c.fill()
surf(1024,220,grassfg,'fg_grass.png')
