"""The letter's music (two minutes: a music box running down over a drone), the fall, the old television going dark. python music2.py OUTDIR"""
import numpy as np,subprocess,sys
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; O=sys.argv[1]; r=np.random.RandomState(12)
def T(s): return np.arange(int(s*SR))/SR
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,a): return sosfilt(butter(2,a,'low',fs=SR,output='sos'),x)
def hp(x,a): return sosfilt(butter(2,a,'high',fs=SR,output='sos'),x)
def rev(x,sec,wet,dark=2600):
    n=int(sec*SR); t=np.arange(n)/SR; o=[]
    for k in range(2):
        h=lp(r.randn(n),dark)*np.exp(-t*5/sec); h/=np.sqrt((h**2).sum()); w=fftconvolve(x if x.ndim==1 else x[:,k],h); d=np.pad(x if x.ndim==1 else x[:,k],(0,len(w)-len(x))); o.append(d*(1-wet)+w*wet)
    return np.stack(o,1)
def save(n,x,g=.8,q=5):
    if x.ndim==1: x=np.stack([x,x],1)
    x=x/np.abs(x).max()*g; wavfile.write(f'/tmp/_{n}.wav',SR,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'/tmp/_{n}.wav','-c:a','libvorbis','-q:a',str(q),f'{O}/{n}.ogg'],check=True); print(n,round(len(x)/SR,1))
def tine(f,d,v=1.0,sick=0.0):
    t=T(d); w=1+sick*.012*np.sin(2*np.pi*.7*t+r.rand()*6)+sick*.004*np.sin(2*np.pi*5.1*t); ph=2*np.pi*np.cumsum(f*w)/SR; y=sum(a*np.sin(ph*m+i)*np.exp(-t/(dd)) for i,(m,a,dd) in enumerate(((1,1,1.6),(2.76,.34,.5),(5.40,.16,.22),(8.93,.07,.10)))); y+=hp(r.randn(len(t)),3500)*np.exp(-t/.006)*.18; return y*v
MEL=(3,7,2,-2,0,2); A4=440.0
def letter():
    L=126.0; N=int(L*SR); t=T(L); dry=np.zeros(N+SR*8); box=np.zeros(N+SR*8)
    def add(b,y,at): i=int(at*SR); b[i:i+len(y)]+=y[:max(0,len(b)-i)]
    # the box: six notes, each time a little slower, flatter, further from in tune
    at=5.0; k=0
    while at<104:
        for j,n in enumerate(MEL):
            gap=.82+.055*k+(.10*r.rand() if k>2 else 0); f=A4*2**((n-.05*k*(1 if j%2 else 1.6))/12)
            if k>=5 and r.rand()<.22: at+=gap; continue     # teeth missing from the comb
            add(box,tine(f,4.2,.55*(1-.04*k),.4+.5*k),at)
            if k%2 and j in(0,3): add(box,tine(f/2,4.2,.30,.4+.5*k),at+.03)
            at+=gap
        at+=5.2+.7*k; k+=1
    add(box,tine(A4*2**(2.6/12),6,.5,4),112.0)   # it never plays the last note
    # drone: two strings that cannot agree
    sw=.55+.45*np.sin(2*np.pi*t/23-1.2); dr=sum(np.sin(2*np.pi*f*t+p)*a for f,p,a in((55,0,.9),(55.31,1,.8),(82.6,2,.35),(110.4,3,.22),(27.5,0,.5)))*sw*np.minimum(1,t/8)*np.minimum(1,(L-t)/9)
    # glass choir, chords that step down and never come home
    ch=np.zeros(N); C=((0,3,7),(-4,0,3),(-7,-4,0),(-5,-1,2),(-9,-5,0),(-10,-6,-1))
    for i in range(12):
        a=12+i*9.0; d=11.0
        if a+d>L: break
        u=T(d); e=np.sin(np.pi*np.minimum(1,u/d))**1.4; y=sum(np.sin(2*np.pi*np.cumsum(A4/2*2**(n/12)*(1+.004*np.sin(2*np.pi*(4.1+q*.3)*u+q)*np.minimum(1,u/4)))/SR)+.35*np.sin(2*np.pi*A4*2**((n+.12)/12)*u) for q,n in enumerate(C[i%6])); ch[int(a*SR):int(a*SR)+len(u)]+=y*e*(.16+.012*i)
    # somebody hums under the floor
    hm=np.zeros(N)
    for s0 in(46.0,78.0):
        a=s0
        for n in MEL:
            d=1.5; u=T(d); f=A4/2*2**((n-.3)/12)*(1+.012*np.sin(2*np.pi*5*u)*np.minimum(1,u*2))*(1-.03*np.exp(-u*9)); ph=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(ph*m)/m**1.8 for m in range(1,10)); y=(bp(y,240,520)+.4*bp(y,700,1000))*np.minimum(1,u/.15)*np.minimum(1,(d-u)/.35); i=int(a*SR); hm[i:i+len(u)]+=y[:N-i]*.5; a+=1.42
    # a heart that slows and stops
    hb=np.zeros(N); a=52.0; g=1.05
    while a<111:
        for o,v in((0,1),(.27,.7)): u=T(.35); y=np.sin(2*np.pi*(52-18*np.minimum(1,u*8))*u)*np.exp(-u/.08)*v; i=int((a+o)*SR); hb[i:i+len(u)]+=y[:N-i]
        a+=g; g*=1.022
    # ice, far away
    ic=np.zeros(N)
    for a in(20,39,66,71,93,116): d=3.0; u=T(d); f=190*np.exp(-u*.9)+40; y=np.sin(2*np.pi*np.cumsum(f)/SR+3*np.sin(2*np.pi*31*u))*np.exp(-u/.7)+bp(r.randn(len(u)),200,1400)*np.exp(-u/.05)*.6; i=int(a*SR); ic[i:i+len(u)]+=y[:N-i]*.5
    wind=bp(r.randn(N),180,700)*(.4+.6*np.sin(2*np.pi*t/17)**2)*.10
    x=dr*.34+ch*.9+hm*.42+hb*.9+ic*.30+wind; W=rev(box[:N],4.5,.62,3600)[:N+SR*2]; Z=rev(x,3.5,.34,1800)[:N+SR*2]; m=min(len(W),len(Z)); y=Z[:m]+W[:m]*.95; y[-SR*3:]*=np.linspace(1,0,SR*3)[:,None]; y=lp(y.T,7800).T; save('letter',y,.82)
def crt():
    t=T(1.9); y=np.zeros(len(t)); y+=hp(r.randn(len(t)),1800)*np.exp(-t/.012)*1.6+np.sin(2*np.pi*(70-35*np.minimum(1,t*6))*t)*np.exp(-t/.10)*1.4; f=15600*np.exp(-t*2.3)+40; y+=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.38)*.30+bp(r.randn(len(t)),2500,9000)*np.exp(-((t-.10)/.09)**2)*.7; [y.__iadd__(np.where(t>a,np.exp(-(t-a)/.004)*r.randn(len(t)),0)*.5) for a in(.42,.61,.66,1.02)]; save('crt_off',rev(y,.5,.10,6000),.8)
def fall():
    t=T(9.0); u=t/9.0; f=1900*2**(-3.1*u**1.3); y=sum(np.sin(2*np.pi*np.cumsum(f*m*(1+.004*np.sin(2*np.pi*(5+m)*t)))/SR)/m**1.2 for m in(1,1.5,2.01,3.02))*np.sin(np.pi*np.minimum(1,u*1.02))**1.2*.32; y+=bp(r.randn(len(t)),300,2400)*u**2.2*(u<.985)*.55; y+=np.sin(2*np.pi*46*t)*np.exp(-((t-8.85)/.25)**2)*.9
    for i in range(46): a=r.uniform(.4,8.2); d=T(.7); q=np.sin(2*np.pi*r.uniform(1800,4200)*d)*np.exp(-d/.12); k=int(a*SR); y[k:k+len(d)]+=q[:len(y)-k]*.07
    save('fall',rev(y,3.0,.40,5000),.8)
def rise():
    t=T(10.0); y=np.zeros(len(t)); 
    for i,n in enumerate((0,3,7,12,15,19,24,27)): a=i*1.05; u=T(10-a); q=np.sin(2*np.pi*A4/2*2**(n/12)*u+.6*np.sin(2*np.pi*4.8*u))*np.minimum(1,u/1.2)*np.exp(-u/4.5); k=int(a*SR); y[k:k+len(u)]+=q[:len(y)-k]*.3
    save('rise',rev(y,4.0,.5,5200),.75)
if __name__=='__main__': letter(); crt(); fall(); rise()
