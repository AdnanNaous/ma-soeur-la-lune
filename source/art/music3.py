"""The Keeper's music: three loops in A minor on the lullaby, made of nothing but numbers (own synthesis, no samples).
  python music3.py OUTDIR [keeper1 keeper2 keeper3]
keeper1  72 beats a minute, 32 bars of three  (the lake: a heart, a cello, a music box)
keeper2  90 beats a minute, 48 bars of three  (the black ice: low strings that do not stop)
keeper3 108 beats a minute, 48 bars of three  (his last third: everybody sings)
A beat is a whole number of samples, the loop is a whole number of beats, and every tail is folded back into the start:
the beat map in project/scripts/Beat.gd relies on it. No G sharp anywhere, so the notes a player taps (A C D E G) fit over every bar."""
import numpy as np,subprocess,sys,os,wave
from numba import njit
from scipy.signal import butter,sosfilt
SR=44100; R=np.random.RandomState(9)
def hz(m): return 440.0*2**((m-69)/12)
def filt(x,f,kind,o=2): return sosfilt(butter(o,f,kind,fs=SR,output='sos'),x)
# ------------------------------------------------------------------ one player: a drawn wave read at a wandering speed
@njit(cache=True)
def read(tab,f,out):
    n=len(tab)-1; p=0.0
    for i in range(len(f)):
        p+=f[i]/44100.0; p-=np.floor(p); q=p*n; j=int(q); a=q-j; out[i]=tab[j]*(1-a)+tab[j+1]*a
@njit(cache=True)
def slow(n,step,s):   # a slow random line between -1 and 1
    np.random.seed(s); o=np.empty(n); a=np.random.uniform(-1,1); b=np.random.uniform(-1,1); k=0
    for i in range(n):
        u=k/step; o[i]=a+(b-a)*u*u*(3-2*u); k+=1
        if k>=step: a=b; b=np.random.uniform(-1,1); k=0
    return o
_rip={}
def body(f,kind):
    """what the wood, or the mouth, does to a partial at f"""
    if kind not in _rip:
        r=np.random.RandomState({'violin':3,'viola':5,'cello':7,'bass':11}.get(kind,13)); _rip[kind]=np.convolve(r.randn(200),np.hanning(5)/2.0,'same')*3.2
    x=np.log2(np.maximum(f,20)/20.0)*16; rip=np.interp(x,np.arange(200),_rip[kind])
    P={'violin':((280,.18,7),(470,.14,8),(560,.12,6),(1100,.3,2),(2700,.45,9),(4300,.35,2)),'viola':((220,.18,7),(380,.14,8),(600,.2,5),(1300,.4,4),(2300,.45,6)),
       'cello':((104,.2,7),(190,.16,8),(300,.2,5),(650,.3,3),(1500,.45,5),(2300,.4,3)),'bass':((62,.2,8),(105,.2,7),(240,.3,3),(700,.5,2)),
       'oo':((330,.20,20),(800,.16,13),(2500,.10,3)),'ah':((720,.18,19),(1180,.14,16),(2850,.12,11),(3600,.12,6)),'mm':((250,.25,18),(900,.2,2))}[kind]
    d=sum(g*np.exp(-(np.log2(np.maximum(f,20)/c)/(w*1.6))**2) for c,w,g in P); return 10**((d+(rip if kind in('violin','viola','cello','bass') else 0))/20)
_tab={}
def table(m,kind,bright,seed):
    k0=(round(m,1),kind,bright,seed)
    if k0 not in _tab:
        f0=hz(m); K=max(1,min(90,int(15000/f0))); k=np.arange(1,K+1); r=np.random.RandomState(seed*131+int(m*7)); voc=kind in('oo','ah','mm')
        a=k**(-1.75 if voc else -1.02)*body(k*f0,kind)/np.sqrt(1+(k*f0/bright)**(4 if not voc else 6)); ph=r.uniform(0,2*np.pi,K)*(.9 if not voc else .4)
        t=np.arange(2049)/2048.0; w=(a[:,None]*np.sin(2*np.pi*k[:,None]*t+ph[:,None])).sum(0); _tab[k0]=w/np.sqrt((w**2).mean())
    return _tab[k0]
class Loop:
    def __init__(s,bpm,bars): s.spb=int(SR*60/bpm); assert SR*60%bpm==0; s.L=s.spb*3*bars; s.bpm=bpm; s.bars=bars; s.B={}; s.n=0
    def put(s,bus,y,at):
        b=s.B.setdefault(bus,np.zeros((s.L,2))); i=int(at)%s.L; y=y if y.ndim==2 else np.stack([y,y],1)
        while len(y): m=min(len(y),s.L-i); b[i:i+m]+=y[:m]; y=y[m:]; i=0
    # ---- a section of bowed strings, or of singers
    def sec(s,bus,kind,b,d,m,v,n=5,at=.16,rel=.35,bright=3200,trem=0.0,swell=0.0,vib=1.0,pan=0.0,width=.6,glide=0.0,slur=None):
        for x in (m if isinstance(m,(list,tuple)) else [m]):
            for q in range(n):
                s.n+=1; r=np.random.RandomState(s.n); N=int((d*s.spb/SR+rel)*SR); t=np.arange(N)/SR; D=d*s.spb/SR
                de=r.normal(0,.055 if n>1 else .01); vr=r.uniform(4.9,6.0); vd=vib*r.uniform(.09,.20)*np.clip((t-.12)/.55,0,1)
                f=hz(x)*2**((de+vd*np.sin(2*np.pi*vr*t+r.uniform(0,6)+.6*slow(N,9000,s.n))+.045*slow(N,15000,s.n+7))/12)
                if slur is not None: f*=2**((slur-x)/12*np.exp(-t/.055))
                if glide: f*=2**(glide*np.clip(t/D,0,1)**1.5/12)
                y=np.empty(N); read(table(x,kind,bright,q%4),f,y)
                e=np.clip(t/at,0,1)**1.3*np.where(t>D,np.clip(1-(t-D)/rel,0,1)**1.6,1.0)*(1+.13*slow(N,12000,s.n+3))
                if swell: e*=(.22+.78*np.clip(t/D,0,1)**1.4) if swell>0 else (1-.72*np.clip(t/D,0,1))
                else: e*=.80+.20*np.sin(np.pi*np.clip(t/max(D,.01),0,1))
                if trem: k=np.cumsum(trem*(1+.10*slow(N,5000,s.n+5)))/SR+r.uniform(); e*=.30+.70*np.abs(np.sin(np.pi*k))**.7*(1+.2*slow(N,4000,s.n+9))
                if kind in('violin','viola','cello','bass'): y+=filt(r.randn(N),[900,5200],'band',1)*(.055+.16*np.exp(-t/.05))*(1.0 if not trem else 1.8)
                y*=e*v/np.sqrt(n)*(1.0); p=np.clip(pan+width*(2*(q+.5)/n-1)*(1 if n>1 else 0),-1,1); s.put(bus,np.stack([y*np.cos((p+1)*np.pi/4),y*np.sin((p+1)*np.pi/4)],1),b*s.spb+r.uniform(0,.024 if at>.05 else .010)*SR)
    def solo(s,bus,kind,b0,mel,v,o=0,bright=2600,pan=0.0,sing=1.0):
        prev=None
        for i,(b,d,m) in enumerate(mel):
            s.sec(bus,kind,b0+b,d*.99,m+12*o,v*(1.0+.12*np.sin(i*1.9)),n=2 if kind!='violin' else 2,at=.10,rel=.30,bright=bright,vib=1.35*sing,pan=pan,width=.10,slur=prev if prev is not None and abs(prev-m-12*o)<8 else None); prev=m+12*o
    # ---- things that are struck
    def heart(s,b,v,f=50.0,dub=.30):
        for o,k in((0,1.0),(dub,.55)):
            t=np.arange(int(.9*SR))/SR; p=f*t+34*(1-np.exp(-t/.028))*.028*1.9; y=np.sin(2*np.pi*p)*np.exp(-t/.17)+sum(g*np.sin(2*np.pi*p*q+q)*np.exp(-t/d) for q,g,d in((2,.50,.09),(3.1,.34,.07),(4.3,.24,.05),(6.2,.14,.035)))   # the upper partials are what a phone can play
            y=np.tanh(y*1.5)/1.2+filt(R.randn(len(t)),[90,700],'band')*np.exp(-t/.026)*2.4+filt(R.randn(len(t)),[700,2400],'band')*np.exp(-t/.007)*1.1; s.put('drum',y*np.minimum(1,t/.0015)*v*k*1.25,b*s.spb+o*SR)
    def skin(s,b,v,f=74.0,pan=0.0):
        t=np.arange(int(1.3*SR))/SR; y=sum(a*np.sin(2*np.pi*f*q*(t+.010*np.exp(-t/.02))+i)*np.exp(-t/d) for i,(q,a,d) in enumerate(((1,1,.34),(1.59,.55,.20),(2.14,.38,.15),(2.65,.25,.11),(3.16,.16,.09),(4.06,.10,.06))))
        y+=filt(R.randn(len(t)),[180,2400],'band',1)*np.exp(-t/.014)*.9; y*=np.minimum(1,t/.001)*v*1.5; s.put('drum',np.stack([y*(1-pan*.5),y*(1+pan*.5)],1),b*s.spb)
    def tine(s,b,m,v,sick=.3,pan=.0,d=3.4):
        t=np.arange(int(d*SR))/SR; f=hz(m)*(1+.006*sick*np.sin(2*np.pi*.7*t+R.uniform(0,6))+.0016*sick*np.sin(2*np.pi*5.1*t)); ph=2*np.pi*np.cumsum(f)/SR
        y=sum(a*np.sin(ph*q+i)*np.exp(-t/dd) for i,(q,a,dd) in enumerate(((1,1,1.5),(2.0,.10,.8),(2.76,.30,.45),(5.40,.15,.20),(8.93,.07,.09))))+filt(R.randn(len(t)),3500,'high')*np.exp(-t/.005)*.20
        y*=np.minimum(1,(d-t)/.4)*v; s.put('box',np.stack([y*(1-pan*.6),y*(1+pan*.6)],1),b*s.spb)
    def bell(s,b,m,v):
        t=np.arange(int(7*SR))/SR; f=hz(m); y=sum(a*np.sin(2*np.pi*f*q*t*(1+w)+i*1.7)*np.exp(-t/d) for i,(q,a,d,w) in enumerate(((.5,.8,3.4,0),(.5,.6,3.1,.0016),(1,1,2.4,0),(1.19,.75,1.9,0),(1.5,.35,1.5,0),(2,.8,1.4,.001),(2.51,.3,.9,0),(3.0,.25,.7,0),(4.1,.2,.4,0),(5.4,.12,.25,0))))
        y+=filt(R.randn(len(t)),[700,5000],'band')*np.exp(-t/.02)*.4; s.put('bell',y*np.minimum(1,t/.002)*np.minimum(1,(7-t)/2)*v*1.0,b*s.spb)
    def glass(s,b,d,m,v):
        """a bow drawn along the rim of something: never quite one note"""
        N=int((d*s.spb/SR+1.5)*SR); t=np.arange(N)/SR; D=N/SR; y=np.zeros((N,2))
        for i,(q,a) in enumerate(((1,1),(1.0065,.8),(2.32,.35),(2.35,.3),(4.25,.12))):
            f=hz(m)*q*(1+.010*slow(N,20000,s.n+i)); w=np.sin(2*np.pi*np.cumsum(f)/SR+i)*a*(.6+.4*slow(N,16000,s.n+i+20)); y[:,i%2]+=w; y[:,1-i%2]+=w*.45
        s.n+=30; s.put('glass',y*(np.sin(np.pi*t/D)**2)[:,None]*v*2.2,b*s.spb)
    def ice(s,b,v):
        d=2.6; t=np.arange(int(d*SR))/SR; f=170*np.exp(-t*1.1)+38; y=np.sin(2*np.pi*np.cumsum(f)/SR+2.6*np.sin(2*np.pi*29*t))*np.exp(-t/.6)+filt(R.randn(len(t)),[200,1500],'band')*np.exp(-t/.04)*.8; s.put('glass',y*v*2.0,b*s.spb)
    def room(s,x,sec,dark,pre=.024,seed=4):
        """the hall. The loop is a circle, so the echo of the end is already in the air at the beginning"""
        r=np.random.RandomState(seed); n=min(int(sec*SR),s.L); t=np.arange(n)/SR; o=np.zeros_like(x)
        for k in range(2):
            h=filt(r.randn(n),dark,'low')*np.exp(-6.2*t/sec)+filt(r.randn(n),[dark,7500],'band')*np.exp(-13*t/sec)*.35; h=filt(h,110,'high',1); h=np.roll(np.pad(h/np.sqrt((h**2).sum()),(0,s.L-n)),int(pre*SR)); o[:,k]=np.fft.irfft(np.fft.rfft(x[:,k]*.8+x[:,1-k]*.2)*np.fft.rfft(h),s.L)
        return o
    def out(s,name,O,gain=1.0,target=-17.0):
        MIX={'low':(.78,.18,2.4,1500),'str':(.80,.50,3.4,3000),'solo':(1.0,.48,3.6,3200),'cho':(.62,.72,4.6,2600),'box':(.95,.62,4.2,4200),'drum':(1.0,.30,2.6,900),'bell':(.55,.60,5.5,2600),'glass':(.40,.85,5.5,3400)}
        y=np.zeros((s.L,2))
        for i,(b,x) in enumerate(s.B.items()): d,w,sec,dark=MIX[b]; y+=x*d+s.room(x,sec,dark,seed=4+i)*w
        # nothing under 28 Hz, a little less mud, then a slow hand on the volume, circular like everything else
        F=np.fft.rfftfreq(s.L,1/SR); H=1/np.sqrt(1+(28/np.maximum(F,1))**6); H*=10**(-2.2*np.exp(-(np.log2(np.maximum(F,1)/260)/.8)**2)/20); H*=1/np.sqrt(1+(F/13500)**8)
        for k in range(2): y[:,k]=np.fft.irfft(np.fft.rfft(y[:,k])*H,s.L)
        e=(y**2).mean(1); w=np.exp(-np.arange(s.L)/(.18*SR)); w/=w.sum(); e=np.sqrt(np.maximum(np.fft.irfft(np.fft.rfft(e)*np.fft.rfft(w),s.L),1e-12)); th=np.sqrt((y**2).mean())*1.05; g=np.minimum(1,(th/e)**.45); y*=g[:,None]
        y*=10**(target/20)/np.sqrt((y**2).mean()); y=np.tanh(y*1.15)/1.15; pk=np.abs(y).max(); y*=min(1.0,.84/pk); os.makedirs(O,exist_ok=True); tmp=f'{O}/_{name}.wav'
        with wave.open(tmp,'wb') as W: W.setnchannels(2); W.setsampwidth(2); W.setframerate(SR); W.writeframes((y*32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg','-y','-loglevel','error','-i',tmp,'-c:a','libvorbis','-q:a','5',f'{O}/{name}.ogg'],check=True); os.remove(tmp); print(name,s.bpm,'bpm',s.bars*3,'beats',s.L/SR,'s  rms',round(20*np.log10(np.sqrt((y**2).mean())),1),'peak',round(20*np.log10(np.abs(y).max()),1)); return y
# ------------------------------------------------------------------ what is played. Midi numbers, beats of three
LUL=[(0,2,76),(2,1,79),(3,3,74),(6,1,69),(7,1,72),(8,1,74),(9,3,76),(12,2,76),(14,1,79),(15,2,81),(17,1,79),(18,1,74),(19,1,72),(20,1,71),(21,3,69)]
MOT=LUL[:7]
#   bass, chord. The song is the same as in her room; the ground under it is not
A_=(33,(57,60,64)); Bb=(34,(58,62,65)); Dm=(38,(57,62,65)); AE=(28,(57,64,69)); C_=(36,(55,60,64)); F_=(29,(57,60,65)); E_=(28,(59,62,64)); Gm=(31,(58,62,67)); Fa=(33,(57,60,65)); Es=(28,(57,59,64)); E5=(28,(52,59,64))
SONG=[A_,Bb,Dm,AE,C_,F_,E_,F_]; HOME=[A_,Bb,Dm,AE,C_,F_,E_,A_]; DOWN=[Dm,Fa,Bb,F_,Gm,Dm,Es,E5]; STILL=[A_,A_,Fa,A_,Dm,A_,Bb,E5]
def pads(s,b,ch,v,o=0,n=5,kind='viola',bus='str',**k):
    for i,(r,c) in enumerate(ch): s.sec(bus,kind if o<1 else 'violin',b+i*3,3.06,[x+12*o for x in c],v,n=n,**{**dict(at=.45,rel=.7,bright=1900),**k})
def bass(s,b,ch,v,**k):
    for i,(r,c) in enumerate(ch): s.sec('low','bass',b+i*3,3.02,r+12 if r<33 else r,v,n=3,**{**dict(at=.12,rel=.4,bright=900,vib=.5,width=.2),**k}); s.sec('low','cello',b+i*3,3.02,(r if r>=36 else r+12),v*.55,n=3,at=.2,rel=.4,bright=1300,width=.3)
def run(s,b,ch,v,P=(0,0,12,0,7,3),sub=2,acc=(1.0,.6,.8,.65,.75,.6),kind='cello',bright=1900,o=0):
    """low strings that do not stop: six short strokes a bar"""
    for i,(r,c) in enumerate(ch):
        r=r if r>=36 else r+12; th=(c[1]-r)%12
        for k in range(len(P)): m=r+(P[k] if P[k]!=3 else th)+12*o; s.sec('low',kind,b+i*3+k/sub,.62/sub,m,v*acc[k%len(acc)],n=4,at=.012,rel=.12,bright=bright*(1.15 if acc[k%len(acc)]>.9 else 1),vib=.2,width=.45,swell=-1)
def choir(s,b,ch,v,o=1,vow='oo',n=6):
    for i,(r,c) in enumerate(ch): s.sec('cho',vow,b+i*3,3.1,[c[0]+12*o,c[2]+12*o] if vow=='oo' else [x+12*o for x in c],v,n=n,at=.55,rel=.9,bright=4200,width=.8,vib=.8)
def beatb(s,b,bars,v,form='slow'):
    for i in range(bars):
        a=b+i*3
        if form=='slow': s.heart(a,v); s.heart(a+1,v*.42,46,.30) if i%2 else None; s.skin(a+2,v*.28,66,(-1)**i*.5)
        elif form=='walk': s.heart(a,v); s.skin(a+1,v*.36,70,-.4); s.heart(a+2,v*.55,47,.26); s.skin(a+2.5,v*.22,88,.5) if i%2 else None
        elif form=='run': s.heart(a,v*1.05,50,.24); s.skin(a+1,v*.55,72,-.5); s.skin(a+1.5,v*.40,72,.4); s.heart(a+2,v*.70,47,.24); s.skin(a+2.5,v*.42,90,.6); [s.skin(a+2+k/3,v*.34,104,.2) for k in range(1,3)] if i%4==3 else None
        elif form=='breath': s.heart(a,v*.8)
def box(s,b,mel,v,o=0,sick=.5,skip=()):
    for i,(x,d,m) in enumerate(mel):
        if i not in skip: s.tine(b+x,m+12*o,v*(1+.1*np.sin(i*2.3)),sick,(-1)**i*.45)
def sect(s,b,mel,v,o=0,kind='violin',trem=0.0,n=6,bright=3000,pan=0.0):
    pr=None
    for i,(x,d,m) in enumerate(mel): s.sec('str',kind,b+x,d*1.01,m+12*o,v,n=n,at=.09,rel=.30,bright=bright,trem=trem,slur=pr,pan=pan); pr=m+12*o if d<2 else None
def keeper1():
    s=Loop(72,32)
    # he stands there. A heart under the ice, and a box that somebody wound
    beatb(s,0,8,.95); bass(s,0,STILL,.34); box(s,0,MOT,.34); box(s,12,MOT,.30,-1,.9,skip=(6,)); pads(s,12,STILL[4:],.13,n=5,swell=1); s.sec('str','violin',9,15,[88,89],.075,n=5,at=2.5,rel=1.5,bright=5200,trem=11.0,swell=1,width=.9); s.glass(3,6,81,.05); s.ice(5,.10)
    # the cello knows the song
    beatb(s,24,8,.95,'walk'); bass(s,24,SONG,.36); pads(s,24,SONG,.17); s.solo('solo','cello',24,LUL,.46,-1,2300,-.15); choir(s,36,SONG[4:],.13); box(s,45,[(0,1,81),(1,1,79),(3,1,74),(5,1,72)],.14,0,1.0)
    # everybody
    beatb(s,48,8,1.05,'walk'); bass(s,48,HOME,.40); run(s,48,HOME,.26); pads(s,48,HOME,.20,bright=2400); sect(s,48,LUL,.24); sect(s,48,LUL,.17,-1,'viola'); choir(s,48,HOME,.20); s.bell(48,45,.42); s.bell(60,45,.30)
    # and it falls away again
    beatb(s,72,8,.95); bass(s,72,DOWN,.38); pads(s,72,DOWN,.20,trem=0); pads(s,84,DOWN[4:],.10,1,trem=11.5,swell=1,bright=4200); s.solo('solo','violin',72,[(0,3,81),(3,3,79),(6,2,77),(8,1,74),(9,3,76),(12,3,74),(15,3,69),(18,4,71)],.24,0,3600,.2); choir(s,84,DOWN[4:],.17); box(s,72,[(1,1,69),(7,1,74),(8,1,72),(13,1,70),(16,1,69),(19,1,76),(20,1,71)],.16,1,1.2); s.glass(84,9,76,.055); s.ice(90,.14); s.bell(72,41,.26)
    return s
def keeper2():
    s=Loop(90,48)
    beatb(s,0,8,1.0,'walk'); run(s,0,STILL,.33); bass(s,0,STILL,.32); s.bell(0,45,.42); box(s,12,MOT,.34); s.sec('str','violin',0,12,[88,89],.055,n=6,at=1.5,rel=1.5,bright=5600,trem=12.0,swell=1,width=.9); pads(s,12,STILL[4:],.14,swell=1)
    beatb(s,24,8,1.0,'walk'); run(s,24,SONG,.33); bass(s,24,SONG,.36); pads(s,24,SONG,.15); sect(s,24,LUL,.24,-1,'viola',bright=2300); s.solo('solo','cello',24,LUL,.30,-1,2500,-.2); choir(s,36,SONG[4:],.15)
    beatb(s,48,8,1.05,'run'); run(s,48,HOME,.33); bass(s,48,HOME,.38); choir(s,48,HOME,.19,1,'ah'); sect(s,48,LUL,.21,0,'violin',trem=12.0,n=7,bright=4200); pads(s,48,HOME,.16,trem=10.5,bright=2600); s.bell(48,45,.42); s.bell(60,40,.30)
    # he holds his breath: only the heart and the box
    beatb(s,72,8,.95,'breath'); bass(s,72,SONG,.24,swell=1); box(s,72,LUL,.36,0,.8,skip=(11,)); s.glass(72,9,81,.06); s.glass(84,10,77,.07); s.ice(78,.16); s.ice(89,.12); pads(s,84,SONG[4:],.13,1,trem=11.0,swell=1,bright=4600,n=6); s.sec('cho','mm',84,12,[45,52],.16,n=5,at=2,rel=1)
    beatb(s,96,8,1.1,'run'); run(s,96,HOME,.36); bass(s,96,HOME,.42); sect(s,96,LUL,.26,0,'violin',n=8,bright=3600); sect(s,96,LUL,.22,-1,'viola',n=6); choir(s,96,HOME,.23,1,'ah'); pads(s,96,HOME,.18,bright=2600); s.bell(96,45,.46); s.bell(108,45,.34); box(s,96,MOT,.18,1)
    beatb(s,120,8,1.0,'walk'); run(s,120,DOWN,.32); bass(s,120,DOWN,.38); pads(s,120,DOWN,.19); s.solo('solo','violin',120,[(0,3,81),(3,3,84),(6,2,82),(8,1,81),(9,3,79),(12,3,77),(15,3,74),(18,3,76),(21,3,77)],.26,0,3800,.2); choir(s,132,DOWN[4:],.20); pads(s,132,DOWN[4:],.10,1,trem=12.0,swell=1,bright=5000); s.bell(120,41,.3); s.ice(138,.14)
    return s
def keeper3():
    s=Loop(108,48); P=(0,12,0,7,12,3)
    def tutti(b,ch,k=1.0,mel=LUL,vow='ah'):
        beatb(s,b,8,1.12*k,'run'); run(s,b,ch,.38*k,P,acc=(1,.62,.72,.9,.62,.72)); run(s,b,ch,.18*k,(0,3,7,12,7,3),kind='viola',o=1,bright=2600); bass(s,b,ch,.42*k); choir(s,b,ch,.25*k,1,vow,7); pads(s,b,ch,.18*k,bright=2800)
        if mel: sect(s,b,mel,.27*k,0,'violin',n=8,bright=3900); sect(s,b,mel,.20*k,-1,'viola')
        s.bell(b,45,.46*k); s.bell(b+12,45,.36*k)
    tutti(0,HOME)
    # one half of the village sings, and the other half answers a bar late
    beatb(s,24,8,1.05,'run'); run(s,24,SONG,.36,P,acc=(1,.62,.72,.9,.62,.72)); bass(s,24,SONG,.40); sect(s,24,LUL,.24,0,'violin',trem=12.5,n=7,bright=4400,pan=-.4); s.solo('solo','cello',27,LUL[:-1],.36,-1,2700,.3); choir(s,24,SONG,.18); pads(s,24,SONG,.14)
    # the box, alone, much too fast
    beatb(s,48,8,1.0,'walk'); bass(s,48,DOWN,.32); box(s,48,LUL,.36,0,1.2); box(s,49.5,LUL,.15,1,1.8); s.glass(48,8,81,.06); s.glass(60,10,82,.08); pads(s,60,DOWN[4:],.17,1,trem=12.0,swell=1,bright=5000,n=6); run(s,60,DOWN[4:],.28,P); s.ice(54,.18); s.ice(66,.18); s.sec('cho','mm',48,12,[45,52,57],.17,n=5,at=1.5,rel=1)
    tutti(72,HOME,1.05); box(s,72,MOT,.20,1)
    beatb(s,96,8,1.1,'run'); run(s,96,DOWN,.38,P); bass(s,96,DOWN,.42); choir(s,96,DOWN,.25,1,'ah',7); pads(s,96,DOWN,.18,bright=2600); s.solo('solo','violin',96,[(0,3,81),(3,3,84),(6,3,86),(9,3,84),(12,3,82),(15,2,81),(17,1,79),(18,3,76),(21,3,77)],.32,0,4200,.15); s.bell(96,41,.4); s.bell(108,43,.36)
    tutti(120,HOME,1.02,None); sect(s,120,LUL,.24,1,'violin',n=6,bright=5200); sect(s,120,LUL,.24,0,'violin',n=6); s.solo('solo','cello',120,LUL,.30,-1,2600,-.2)
    return s
if __name__=='__main__':
    O=sys.argv[1]
    for n in (sys.argv[2:] or ['keeper1','keeper2','keeper3']): globals()[n]().out(n,O,target={'keeper1':-16.8,'keeper2':-15.8,'keeper3':-15.2}[n])
