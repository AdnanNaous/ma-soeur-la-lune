"""Weight and dread: a sound for every blow on every kind of body, and the things she hears when nobody is there (numpy only). python sfx3.py OUTDIR"""
import numpy as np,subprocess,sys,os
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; O=sys.argv[1]; r=np.random.RandomState(31)
def T(s): return np.arange(int(s*SR))/SR
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,a): return sosfilt(butter(2,a,'low',fs=SR,output='sos'),x)
def hp(x,a): return sosfilt(butter(2,a,'high',fs=SR,output='sos'),x)
def nz(s): return r.randn(int(s*SR))
def env(t,a,d): return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/d)
def rev(x,sec,wet,dark=3000):
    n=int(sec*SR); t=np.arange(n)/SR; o=[]
    for k in range(2): h=lp(r.randn(n),dark)*np.exp(-t*5/sec); h/=np.sqrt((h**2).sum()); o.append(np.concatenate([x,np.zeros(n)])*(1-wet)+fftconvolve(x,h)[:len(x)+n]*wet if len(x)+n<=len(x)+n-1 else np.pad(x,(0,n))*(1-wet)+np.pad(fftconvolve(x,h),(0,1))[:len(x)+n]*wet)
    return np.stack(o,1)
def save(n,x,g=.8,q=4):
    if x.ndim==1: x=np.stack([x,x],1)
    m=np.abs(x).max(1); e=np.where(m>.002*m.max())[0][-1]; x=x[:e+1].copy(); f=min(len(x),int(.04*SR)); x[-f:]*=np.linspace(1,0,f)[:,None]; x=x/np.abs(x).max()*g
    wavfile.write('/tmp/_s.wav',SR,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_s.wav','-c:a','libvorbis','-q:a',str(q),f'{O}/{n}.ogg'],check=True); print(n,round(len(x)/SR,2))
def metal(t,F,d): return sum(np.sin(2*np.pi*f*t+i)*np.exp(-t/(d/(1+i*.35)))/(1+i*.4) for i,f in enumerate(F))
def oo(f,s,v=5.4):
    t=T(s); vib=1+.010*np.sin(2*np.pi*v*t)*np.minimum(1,t*3); ph=2*np.pi*np.cumsum(f*vib*(1-.03*np.exp(-t*14)))/SR; x=sum(np.sin(ph*k)/k**1.7 for k in range(1,12)); y=bp(x,260,520)*1.0+bp(x,760,1050)*.45+bp(nz(s),900,2600)*.012; return y*np.minimum(1,t/.09)*np.minimum(1,(s-t)/.16)

def add(y,x,at,g=1.):
    a=int(at*SR); e=min(len(y),a+len(x)); y[a:e]+=x[:e-a]*g
def thud(s,f0,f1,d): t=T(s); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t*30))/SR)*np.exp(-t/d)
# cloth and wet meat
for i in range(3):
    y=np.zeros(int(.5*SR)); add(y,thud(.4,150-12*i,48,.075),0,1.5); add(y,lp(nz(.2),700)*np.exp(-T(.2)/.03),0,2.2)
    for k in range(7): d=r.uniform(.02,.05); add(y,bp(nz(d),350,1300)*np.sin(np.pi*T(d)/d)**2,.02+k*.026+r.uniform(0,.01),r.uniform(.4,1.1)*np.exp(-k*.35))
    save(f'hit_flesh_{i}',rev(y,.3,.12,1800),.92)
# porcelain and bone
for i in range(3):
    y=np.zeros(int(.6*SR)); add(y,thud(.35,190,70,.05),0,1.0)
    for k in range(9): f=r.uniform(900,4200); q=T(.05); add(y,np.sin(2*np.pi*f*q)*np.exp(-q/r.uniform(.004,.013))+hp(nz(.05),2500)*np.exp(-q/.004)*.7,abs(r.normal(0,.05)),r.uniform(.3,.9))
    add(y,metal(T(.4),[1450+130*i,2380,3910],.05),0,.35); save(f'hit_bone_{i}',rev(y,.5,.18,5200),.9)
# what is not there any more
for i in range(3):
    t=T(.75); f=520-60*i; ph=2*np.pi*np.cumsum(f*(1-.45*t/.75))/SR; y=sum(np.sin(ph*m+m)/m**1.1 for m in(1,1.51,2.03,2.98))*np.minimum(1,t/.012)*np.exp(-t/.19)*.5+bp(nz(.75),900,3600)*np.exp(-((t-.10)/.09)**2)*.8+thud(.75,120,44,.09)
    save(f'hit_spirit_{i}',rev(y,1.1,.38,4200),.85)
# ice, stone, the warden's ribs
for i in range(3):
    y=np.zeros(int(.9*SR)); add(y,thud(.6,120,38,.13),0,1.7); add(y,metal(T(.8),[173+9*i,391,642,1017,1630],.16),0,.55); add(y,hp(nz(.2),1800)*np.exp(-T(.2)/.02),0,.8)
    for k in range(6): add(y,bp(nz(.03),1200,5200)*np.exp(-T(.03)/.006),.05+r.uniform(0,.28),r.uniform(.2,.6))
    save(f'hit_stone_{i}',rev(y,.8,.22,3400),.95)
# air
for i in range(3):
    s=.30+.03*i; t=T(s); u=t/s; x=nz(s); y=sum(bp(x,f*.75,f*1.3)*np.exp(-((u-c)/.15)**2) for f,c in((420+60*i,.30),(850,.42),(1700+260*i,.50),(3000,.56))); save(f'whoosh_{i}',rev(y,.25,.1),.62)
t=T(.62); u=t/.62; x=nz(.62); y=sum(bp(x,f*.7,f*1.35)*np.exp(-((u-c)/.17)**2)*g for f,c,g in((160,.40,2.2),(330,.46,1.6),(760,.55,1),(1500,.62,.7))); save('whoosh_heavy',rev(y,.5,.18),.85)
t=T(.36); u=t/.36; x=nz(.36); y=sum(bp(x,f*.8,f*1.25)*np.exp(-((u-c)/.12)**2) for f,c in((1200,.25),(2300,.33),(3900,.42)))+metal(t,[2600,3900,5200],.09)*.12; save('whoosh_thrust',rev(y,.4,.2),.7)
t=T(1.0); y=sum(np.sin(2*np.pi*np.cumsum(f*(1+.5*t**1.6))/SR)/(k+1) for k,f in enumerate((92,138.6,185,277)))*np.minimum(1,t/.6)*(1+.35*np.sin(2*np.pi*(7+9*t)*t))+bp(nz(1.0),1800,5200)*.10*t; save('charge',rev(y,.4,.2),.5)
t=T(.9); y=metal(t,[880,1319,1760,2637],.28)*.6+thud(.9,90,60,.10)*.6; save('charge_full',rev(y,1.2,.4,6000),.6)
y=np.zeros(int(1.3*SR)); add(y,thud(1.2,130,31,.24),0,2.3); add(y,lp(nz(.6),420)*np.exp(-T(.6)/.12),0,3)
for k in range(22): add(y,bp(nz(.05),500,3400)*np.exp(-T(.05)/.012),.03+abs(r.normal(0,.22)),r.uniform(.15,.7))
save('slam',rev(y,1.1,.25,2200),.97)
t=T(1.1); y=metal(t,[660,990,1485,2220,3330],.30)*.8*np.minimum(1,t/.002)+hp(nz(1.1),3500)*np.exp(-t/.015); z=bp(nz(1.1),500,2600)*np.exp(-((t-.30)/.13)**2); save('riposte',rev(y+z*.5,1.4,.36,6000),.88)
t=T(2.0); g=np.minimum(1,t/.55)**2*(t<.60)+(t>=.60)*np.exp(-(t-.60)/.35); y=sum(np.sin(2*np.pi*np.cumsum(f*(1+.9*np.minimum(t,.6)))/SR)/(k+1.2) for k,f in enumerate((311,466,622,932,1397)))*g; add(y,thud(1.3,150,29,.30),.60,3.0); add(y,hp(nz(.5),2200)*np.exp(-T(.5)/.05),.60,1.6)
for k in range(16): q=T(.18); f=r.uniform(1400,5200); add(y,np.sin(2*np.pi*f*q)*np.exp(-q/.04),.62+abs(r.normal(0,.22)),.35)
save('execute',rev(y,2.0,.34,4600),.95)
# the thing that borrows her voice: right words, wrong throat
def low(y,k): n=int(len(y)*k); return np.interp(np.linspace(0,len(y)-1,n),np.arange(len(y)),y)
for i,(F,D) in enumerate((((392,370,311),(.5,.4,1.1)),((466,466,440,330),(.3,.3,.4,1.2)),((330,349,330,262,247),(.45,.3,.45,.5,1.5)))):
    y=np.concatenate([np.concatenate([oo(f,d,4.1),np.zeros(int(.03*SR))]) for f,d in zip(F,D)]); a=low(y,1.55); b=low(y,1.62); n=min(len(a),len(b)); t=np.arange(n)/SR; x=(a[:n]+.7*b[:n])*(1+.35*np.sin(2*np.pi*31*t)); save(f'mimic_{i}',rev(lp(x,2600),2.6,.5,1700),.8)
# the lullaby with one note that was never in it
A=440; note=[A*2**(q/12) for q in(3,7,2,-2,0,1.45)]; y=np.concatenate([np.concatenate([oo(f*.998**i,d),np.zeros(int(.05*SR))]) for i,(f,d) in enumerate(zip(note,(.75,.62,.85,.62,.62,2.1)))]); save('hum_wrong',rev(lp(y,1900),3.8,.74,1700),.6)
# somebody breathing, close, on the left
t=T(6.4); y=np.zeros(len(t))
for k,(a,d,f) in enumerate(((.2,1.3,900),(1.8,1.6,560),(3.6,1.2,940),(5.0,1.3,520))): q=T(d); add(y,(bp(nz(d),f*.6,f*1.6)+hp(nz(d),4200)*.12)*np.sin(np.pi*q/d)**1.7,a,1)
x=rev(y,.5,.10,3000); x[:,1]*=.35; save('breath',x,.5)
# a tone nobody notices until it stops
t=T(24.0); y=sum(np.sin(2*np.pi*f*t+p)*(1+.3*np.sin(2*np.pi*w*t))*g for f,p,w,g in((46.0,0,1/12,1),(46.5,1,1/8,1),(69.0,2,1/6,.5),(92.5,0,1/24,.35),(1108.0,0,1/12,.018),(1111.0,0,1/8,.018)))+lp(nz(24.0),160)*.8; n=int(2*SR); w=np.linspace(0,1,n); y[:n]=y[:n]*w+y[-n:]*(1-w); y=y[:-n]; wavfile.write('/tmp/_s.wav',SR,(np.stack([y,y],1)/np.abs(y).max()*.6*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_s.wav','-c:a','libvorbis','-q:a','4',f'{O}/under.ogg'],check=True)
# furniture that was pushed while she was out of the room
t=T(1.9); y=bp(nz(1.9),180,900)*(.5+.5*np.sign(np.sin(2*np.pi*(19+5*np.sin(3*t))*t)))*np.minimum(1,t/.2)*np.exp(-((t-.9)/.55)**2); save('drag',rev(y,1.2,.4,1500),.6)
# what used to be a stab: the floor of the room slowly breathing in
t=T(3.0); g=np.exp(-((t-1.3)/.75)**2); y=(np.sin(2*np.pi*np.cumsum(39-4*t/3)/SR)*1.6+sum(np.sin(2*np.pi*f*t+f)*k for f,k in((110,.22),(116.5,.22),(164.8,.09),(233.1,.05)))+bp(nz(3.0),240,1100)*.5)*g; save('dread',rev(y,1.8,.35,1500),.75)
