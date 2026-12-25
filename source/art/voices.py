import numpy as np
from sfx import *
r=np.random.RandomState(4)
def voice(notes,forms,vib=5.4,breath=.10):
    """formant singing: notes [(hz,start,len)]; forms [(f,bw,gain)]"""
    L=max(s+l for _,s,l in notes)+.4; n=int(L*SR); t=np.arange(n)/SR; f=np.zeros(n); a=np.zeros(n); last=notes[0][0]
    for hz,s,l in notes:
        i=int(s*SR); j=min(n,int((s+l)*SR)); k=np.arange(j-i)/SR; g=1-np.exp(-k/.045); f[i:]=last+(hz-last)*np.concatenate([g,np.ones(n-i-len(g))]) ; e=np.minimum(1,k/.09)*np.minimum(1,(l-k)/.16).clip(0); a[i:j]=np.maximum(a[i:j],e); last=hz
    f=f*(1+.011*np.sin(2*np.pi*vib*t)*np.minimum(1,t/.6)+.004*np.interp(t,np.arange(0,L+1,.07),r.randn(len(np.arange(0,L+1,.07))))); ph=2*np.pi*np.cumsum(f)/SR; y=np.zeros(n)
    for h in range(1,22):
        fh=f*h; g=sum(G/(1+((fh-F)/B)**2) for F,B,G in forms)/h**.55; y+=np.sin(ph*h+h)*g*(fh<9000)
    nn=r.randn(n); nn=sosfilt(butter(2,[1800,6500],'band',fs=SR,output='sos'),nn); y=(y/np.abs(y).max()+nn/np.abs(nn).max()*breath)*a; return np.stack([y,y],1)
oo=[(420,110,1.0),(1050,160,.42),(3100,300,.10)]; ah=[(900,160,1.0),(1500,200,.6),(3400,350,.16)]
B=[523.25,587.33,659.25,783.99,880.0]; MEL=[3,4,2,0,1,2]; o=0; N=[]
for i,k in enumerate(MEL): d=[.75,.75,1.1,.75,.75,1.7][i]; N.append((B[k],o,d*.96)); o+=d
c=voice(N,oo); c=filt(c,'low',2400); save('child',rev(filt(c,'high',300),.92,4.5,1700),.55)
N=[]; o=0
for i in range(7): N.append((760-28*i+r.uniform(-20,20),o,.085)); o+=.15+.012*i
save('giggle',rev(voice(N,ah,breath=.35),.75,3.2,2300),.55)
n=int(2.6*SR); t=np.arange(n)/SR; x=r.randn(n); y=np.zeros(n)
for F0,b,g in [(700,.2,1),(1500,.16,.8),(2900,.12,.6),(5200,.2,.35)]:
    y+=sosfilt(butter(2,[F0*(1-b),F0*(1+b)],'band',fs=SR,output='sos'),x)*g*(.6+.4*np.sin(2*np.pi*(1.7+F0/4000)*t+F0))
syl=np.zeros(n)
for s,l in [(.1,.16),(.34,.12),(.55,.30),(1.05,.14),(1.27,.34),(1.8,.4)]: k=(t-s)/l; syl+=np.where((k>0)&(k<1),np.sin(np.pi*np.clip(k,0,1))**.7,0)
y*=syl; pan=np.stack([y*(.5+.5*np.sin(t*2)),y*(.5-.5*np.sin(t*2))],1); save('whisper',rev(pan,.5,2.4,3500),.5)
