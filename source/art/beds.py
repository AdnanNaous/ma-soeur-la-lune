"""second layer of every place: things that happen around the listener, placed with the small delays and shadows two ears need.
python beds.py OUTDIR   (numpy, scipy, ffmpeg) -> bed_*.ogg, seamless loops"""
import sys; src=open(__file__.replace('beds.py','sfx3.py')).read(); exec(src[:src.index('# cloth and wet meat')])
r=np.random.RandomState(2024); LEN=26.0; N=int(LEN*SR)
def place(y,x,at,az,dist=1.0,g=1.0):
    """az: -90 left, 0 front, 90 right, beyond 90 behind. A later and duller copy for the far ear"""
    s=math_sin(az); itd=int(abs(s)*.00066*SR); far=lp(x,max(900,7000*(1-.80*abs(s)))); b=abs(az)>90
    if b: x=lp(x,3600); far=lp(far,2400)
    near=x*(1.0+.25*abs(s)); far=far*(1.0-.55*abs(s)); L,Rr=(near,np.concatenate([np.zeros(itd),far])) if s<0 else (np.concatenate([np.zeros(itd),far]),near)
    a=int(at*SR)
    for ch,q in((0,L),(1,Rr)):
        idx=(a+np.arange(len(q)))%N; np.add.at(y[:,ch],idx,q*g/dist)
def math_sin(az): return float(np.sin(np.radians(az)))
def room(x,sec,wet,dark):   # the same hall for both ears, but not the same reflections; wraps around so the loop has no seam
    n=int(sec*SR); t=np.arange(n)/SR; o=np.zeros_like(x)
    for c in range(2): h=lp(r.randn(n),dark)*np.exp(-t*5/sec); h/=np.sqrt((h**2).sum()); f=np.fft.irfft(np.fft.rfft(x[:,c])*np.fft.rfft(h,N),N); o[:,c]=x[:,c]*(1-wet)+f*wet
    return o
def air(lo,hi,depth=.5,k=3):   # noise that breathes, without a seam
    f=np.fft.rfftfreq(N,1/SR); o=np.zeros((N,2))
    for c in range(2): sp=np.exp(1j*r.uniform(0,2*np.pi,len(f)))*np.exp(-.5*((np.log(np.maximum(f,1))-np.log(np.sqrt(lo*hi)))/(.5*np.log(hi/lo)+.05))**2); x=np.fft.irfft(sp,N); o[:,c]=x/np.std(x)
    t=np.arange(N)/N*2*np.pi; e=1+depth*sum(np.sin(t*(j+1)+r.uniform(0,6))/(j+1.0) for j in range(k)); return o*np.maximum(.05,e)[:,None]
def tone(f,a=.004): t=np.arange(N)/SR; f=round(f*LEN)/LEN; return np.stack([np.sin(2*np.pi*f*t+a*200*np.sin(2*np.pi*t/LEN*2+p)) for p in(0,1.3)],1)
def drip(f): t=T(.35); return np.sin(2*np.pi*np.cumsum(f*(1+.9*np.exp(-t*70)))/SR)*np.exp(-t/.035)+bp(nz(.35),2000,6000)*np.exp(-t/.004)*.25
def creak(f,s): t=T(s); p=np.cumsum(f*(1+.35*np.sin(2*np.pi*t/s*.8))*(1+.05*r.randn(len(t)).cumsum()/200))/SR; x=np.sign(np.sin(2*np.pi*p))*np.abs(np.sin(2*np.pi*p))**9; return bp(x,280,2300)*np.sin(np.pi*t/s)**1.5
def groan(f,s): t=T(s); return lp(sum(np.sin(2*np.pi*np.cumsum(f*k*(1-.10*t/s+.02*np.sin(2*np.pi*.7*t)))/SR)/k**1.2 for k in(1,1.52,2.1,2.96)),700)*np.sin(np.pi*t/s)**2
def loop(n,y,g): m=np.abs(y).max(); y=y/m*g; wavfile.write('/tmp/_b.wav',SR,(y*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_b.wav','-c:a','libvorbis','-q:a','6',f'{O}/{n}.ogg'],check=True); print(n)
AZ=lambda: r.choice([-150,-110,-80,-50,-25,25,50,80,110,150])
if __name__=='__main__':
    y=air(60,220,.6)*.05                                              # crypt: water that never stops falling somewhere
    for k in range(34): place(y,drip(r.uniform(900,2300)),r.uniform(0,LEN),AZ(),r.uniform(1.2,4),.8)
    for k in range(3): place(y,groan(r.uniform(52,74),r.uniform(2.5,4)),r.uniform(0,LEN),AZ(),2.2,.6)
    loop('bed_crypt',room(y,2.8,.45,2400),.62)
    y=air(180,900,.8)*.05+air(1800,5200,.9,5)*.014                     # wood: trunks leaning on each other, one twig
    for k in range(11): place(y,creak(r.uniform(38,90),r.uniform(.7,1.9)),r.uniform(0,LEN),AZ(),r.uniform(1.4,4),.55)
    for k in range(6): place(y,bp(nz(.06),900,4200)*np.exp(-T(.06)/.008),r.uniform(0,LEN),AZ(),2.0,.8)
    loop('bed_wood',room(y,1.1,.18,2600),.55)
    y=air(300,1400,.9,4)*.05                                           # village: shutters, a chain, wind in a chimney
    for k in range(5): a=AZ(); q=r.uniform(0,LEN); [place(y,thud(.3,190,90,.04)+bp(nz(.3),300,1500)*np.exp(-T(.3)/.015),q+j*r.uniform(.3,.6),a,2.6,.7) for j in range(r.randint(1,3))]
    for k in range(7): place(y,metal(T(.5),[1410*r.uniform(.8,1.2),2330,3870],.12)*.3,r.uniform(0,LEN),AZ(),3.0,.6)
    for k in range(4): t=T(3.0); place(y,bp(nz(3.0),360+60*k,430+70*k)*np.sin(np.pi*t/3.0)**2,r.uniform(0,LEN),AZ(),2.0,1.6)
    loop('bed_village',room(y,.9,.20,2800),.55)
    y=air(30,90,.5)*.10+tone(41)*.05                                   # lake: the ice talks
    for k in range(9): t=T(2.4); f=r.uniform(700,1500); place(y,np.sin(2*np.pi*np.cumsum(f*np.exp(-t*2.6)+80)/SR)*np.exp(-t/.5),r.uniform(0,LEN),AZ(),r.uniform(1.6,4),.55)
    for k in range(5): place(y,groan(r.uniform(40,66),r.uniform(3,5)),r.uniform(0,LEN),AZ(),1.6,.8)
    loop('bed_lake',room(y,3.4,.40,3400),.66)
    y=tone(55)*.05+tone(82.5)*.022+air(90,420,.7)*.05                  # castle: a clock in another room, cloth, glass
    for k in range(int(LEN)): place(y,bp(nz(.05),1400,4200)*np.exp(-T(.05)/.005)+metal(T(.05),[2100,3300],.02)*.3,k*1.0+.02*(k%2),70 if k%2 else 58,2.6,.42)
    for k in range(7): place(y,metal(T(1.4),[2637*r.choice([1,1.122,1.335]),4186],.45)*.25,r.uniform(0,LEN),AZ(),3.2,.7)
    for k in range(4): t=T(2.2); place(y,lp(nz(2.2),500)*np.sin(np.pi*t/2.2)**2,r.uniform(0,LEN),AZ(),1.6,.8)
    loop('bed_castle',room(y,3.8,.48,3000),.58)
    y=tone(36.7)*.10+air(40,160,.6)*.10                                # under everything: a very large body of water, breathing
    for k in range(6): t=T(5.0); place(y,lp(nz(5.0),260)*np.sin(np.pi*t/5.0)**2,k*LEN/6+r.uniform(-1,1),AZ(),1.0,1.4)
    for k in range(9): place(y,drip(r.uniform(500,1100)),r.uniform(0,LEN),AZ(),r.uniform(1.6,4),.8)
    loop('bed_under',room(y,4.6,.50,1700),.62)
    y=air(120,500,.5)*.03                                              # a house at night: boards, a pipe, one breath too many
    for k in range(8): place(y,creak(r.uniform(60,140),r.uniform(.4,1.1)),r.uniform(0,LEN),AZ(),r.uniform(1.6,3.6),.5)
    for k in range(5): place(y,thud(.25,130,70,.05),r.uniform(0,LEN),AZ(),3.4,.7)
    t=T(2.6); place(y,bp(nz(2.6),500,1900)*np.sin(np.pi*t/2.6)**3,17.0,150,2.2,.55)
    loop('bed_house',room(y,.55,.22,1900),.5)
