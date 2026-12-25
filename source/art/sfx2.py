"""Original synthesized effects for combat, the moon's gaze and the hauntings (numpy only). python sfx2.py OUTDIR"""
import numpy as np,subprocess,sys,os
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; O=sys.argv[1]; r=np.random.RandomState(5)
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
for i in range(2):   # lantern on its chain cutting the air
    t=T(.34); u=t/.34; x=nz(.34); y=sum(bp(x,f*.8,f*1.25)*np.exp(-((u-c)/.16)**2) for f,c in((500,.28),(900,.40),(1600+300*i,.48),(2600,.55))); y+=metal(t,[1870+90*i,2710,3920],.05)*.05*np.exp(-((u-.45)/.2)**2); save(f'swing_{i}',rev(y,.3,.12),.7)
for i in range(2):   # lands on porcelain and cloth
    t=T(.42); y=np.sin(2*np.pi*(95-40*np.minimum(1,t*9))*t)*np.exp(-t/.07)*1.4+lp(nz(.42),1500)*np.exp(-t/.035)+metal(t,[2100+170*i,3350,4720,6100],.07)*.22+hp(nz(.42),4000)*np.exp(-t/.018)*.4; save(f'strike_{i}',rev(y,.35,.15),.9)
t=T(.8); y=metal(t,[1320,1985,2790,4180,5600],.22)*.7+hp(nz(.8),3000)*np.exp(-t/.02)*.6; save('parry',rev(y,1.0,.3,6000),.85)
t=T(.7); y=np.zeros(len(t)); k=int(.045*SR); s=metal(t,[640,1130,1710,2460,3500],.09)*.8+lp(nz(.7),2600)*np.exp(-t/.02)*1.4; y+=s; y[k:]+=s[:-k]*.5; save('trap',rev(y,.6,.2),.95)
# the moon turns its eye: a glass bowl rubbed until it groans
t=T(4.2); g=np.minimum(1,t/2.2)*np.minimum(1,(4.2-t)/1.2); f=92*(1+.10*(t/4.2)**2); ph=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(ph*m+.6*np.sin(2*np.pi*(3+m*.4)*t))/m**.8 for m in(1,1.06,2.02,3.01,4.97,7.1))*g+bp(nz(4.2),300,900)*g*.25; save('gaze',rev(y,2.4,.45,2200),.8)
t=T(2.6); y=metal(t,[220,331,466,587,880],1.1)+np.sin(2*np.pi*55*t)*np.exp(-t/.7)*1.2; save('gaze_warn',rev(y,2.5,.4,2600),.8)
t=T(1.4); y=bp(nz(1.4),700,5200)*np.exp(-((t-.25)/.22)**2)+np.sin(2*np.pi*(700-380*t)*t)*np.exp(-t/.5)*.12; save('gaze_burn',rev(y,1.2,.4),.7)
# a child humming the lullaby, very far away
def oo(f,s,v=5.4):
    t=T(s); vib=1+.010*np.sin(2*np.pi*v*t)*np.minimum(1,t*3); ph=2*np.pi*np.cumsum(f*vib*(1-.03*np.exp(-t*14)))/SR; x=sum(np.sin(ph*k)/k**1.7 for k in range(1,12)); y=bp(x,260,520)*1.0+bp(x,760,1050)*.45+bp(nz(s),900,2600)*.012; return y*np.minimum(1,t/.09)*np.minimum(1,(s-t)/.16)
A=440; note=[A*2**(q/12) for q in(3,7,2,-2,0,2)]; y=np.concatenate([np.concatenate([oo(f*.998**i,d),np.zeros(int(.05*SR))]) for i,(f,d) in enumerate(zip(note,(.75,.62,.85,.62,.62,1.35)))]); save('hum',rev(lp(y,2200),3.4,.72,1900),.6)
def wh(s,k):
    t=T(s); y=np.zeros(len(t)); p=0
    while p<s-.15:
        d=r.uniform(.07,.17); a=int(p*SR); q=T(d); f=r.choice([900,1500,2300,3300]); seg=(bp(nz(d),f*.7,f*1.5)+hp(nz(d),5000)*.35*(r.rand()<.4))*np.sin(np.pi*q/d)**1.4; y[a:a+len(seg)]+=seg*r.uniform(.4,1); p+=d*r.uniform(.8,1.5)
    return y
for i in range(2): a=wh(1.7,i); b=wh(1.7,i+5); x=rev(a,1.3,.4,4500); z=rev(b,1.3,.4,4500); n=min(len(x),len(z)); save(f'whisper_{i}',np.stack([x[:n,0]+z[:n,0]*.25,z[:n,1]+x[:n,1]*.25],1),.55)
t=T(1.3); y=np.zeros(len(t))
for p,g_ in((0,1),(.30,.85),(.62,1.1)): q=T(.25); s=np.sin(2*np.pi*(150-60*np.minimum(1,q*12))*q)*np.exp(-q/.045)+lp(nz(.25),900)*np.exp(-q/.02)*.8; a=int(p*SR); y[a:a+len(s)]+=s*g_
save('knock',rev(y,.9,.3,1800),.85)
t=T(.9); y=lp(nz(.9),500)*np.exp(-t/.25)*2+np.sin(2*np.pi*46*t)*np.exp(-t/.3)*1.5
for i in range(14): a=int(r.uniform(.02,.6)*SR); s=bp(nz(.05),600,3000)*np.exp(-T(.05)/.012); y[a:a+len(s)]+=s*r.uniform(.3,1)
save('rockfall',rev(y,1.0,.25,2500),.95)
t=T(1.2); y=np.zeros(len(t))
for i in range(26): a=int(abs(r.normal(.0,.42))*SR); q=T(.09); s=bp(nz(.09),500,1900)*np.sin(np.pi*q/.09)**2; e=min(len(y),a+len(s)); y[a:e]+=s[:e-a]*r.uniform(.3,1)
save('wings',rev(y,.7,.25,4000),.7)
