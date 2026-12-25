import mido,subprocess,numpy as np,random,sys,math
from scipy.io import wavfile
from scipy.signal import fftconvolve,butter,sosfilt
SR=44100; SF='/usr/share/sounds/sf2/FluidR3_GM.sf2'
N={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def p(s):
    if isinstance(s,int): return s
    a=N[s[0]]; i=1
    while s[i] in '#b': a+=1 if s[i]=='#' else -1; i+=1
    return a+12*(int(s[i:])+1)
PIANO,CEL,MBOX,ORG,ACC,HARP,VLN,VLA,VC,CB,TREM,PIZZ,STR,SLOW,CHOIR,OOH,HORN,OBOE,CLAR,FLUTE,PADW,PADH,BELL,TAIKO,TIMP,GLASS,SOLOV=0,8,10,19,21,46,40,41,42,43,44,45,48,49,52,53,60,68,71,73,89,91,14,116,47,92,54
class Song:
    def __init__(s,bpm,beats): s.bpm=bpm; s.beats=beats; s.tr=[]
    def inst(s,prog,vol=90,pan=64,hum=.012): t=dict(prog=prog,vol=vol,pan=pan,n=[],hum=hum); s.tr.append(t); return t
def add(t,b,d,ps,v=70):
    if not isinstance(ps,(list,tuple)): ps=[ps]
    for q in ps: t['n'].append((b,d,p(q),v))
_ir={}
def ir(sec,dark):
    k=(sec,dark)
    if k not in _ir:
        r=np.random.RandomState(7); n=int(sec*SR); t=np.arange(n)/SR; x=r.randn(n,2)*np.exp(-6.2*t/sec)[:,None]
        lo=sosfilt(butter(2,dark,fs=SR,output='sos'),x,axis=0); hi=sosfilt(butter(2,6500,fs=SR,output='sos'),x,axis=0)*np.exp(-9*t/sec)[:,None]
        y=lo+hi*.5; y=sosfilt(butter(1,120,'high',fs=SR,output='sos'),y,axis=0); pre=int(.022*SR); y=np.vstack([np.zeros((pre,2)),y]); _ir[k]=y/np.sqrt((y**2).sum(0))
    return _ir[k]
def render(song,name,wet=.45,sec=3.6,dark=2600,loop=True,gain=.86,extra=None):
    rnd=random.Random(1); mid=mido.MidiFile(ticks_per_beat=480); mt=mido.MidiTrack(); mid.tracks.append(mt); mt.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(song.bpm)))
    ch=0
    for t in song.tr:
        if ch==9: ch+=1
        ev=[(0,0,mido.Message('program_change',channel=ch,program=t['prog'])),(0,1,mido.Message('control_change',channel=ch,control=7,value=t['vol'])),(0,1,mido.Message('control_change',channel=ch,control=10,value=t['pan'])),(0,1,mido.Message('control_change',channel=ch,control=91,value=0)),(0,1,mido.Message('control_change',channel=ch,control=93,value=0))]
        for b,d,q,v in t['n']:
            j=rnd.gauss(0,t['hum']); a=max(0,int((b+j)*480)); ev.append((a,3,mido.Message('note_on',channel=ch,note=q,velocity=max(1,min(127,int(v+rnd.gauss(0,3))))))); ev.append((a+max(30,int(d*480)),2,mido.Message('note_off',channel=ch,note=q)))
        ev.sort(key=lambda e:(e[0],e[1])); tr=mido.MidiTrack(); mid.tracks.append(tr); last=0
        for a,_,m in ev: m.time=a-last; last=a; tr.append(m)
        ch+=1
    mid.save(f'mus/{name}.mid'); subprocess.run(['fluidsynth','-ni','-q','-g','0.7','-R','0','-C','0','-r',str(SR),'-F',f'mus/{name}.wav',SF,f'mus/{name}.mid'],check=True,capture_output=True)
    _,x=wavfile.read(f'mus/{name}.wav'); x=x.astype(np.float64)/32768
    L=int(song.beats*60/song.bpm*SR); tail=int(8*SR); y=np.zeros((L+tail,2)); m=min(len(x),len(y)); y[:m]=x[:m]
    if extra is not None: e=extra(L); y[:len(e)]+=e
    w=fftconvolve(y,ir(sec,dark),axes=0)[:L+tail]; y=y*(1-wet*.35)+w*wet*1.0
    if loop: out=y[:L].copy(); out[:tail]+=y[L:L+tail]
    else: out=y; f=int(3*SR); out[-f:]*=np.linspace(1,0,f)[:,None]
    rms=np.sqrt((out**2).mean()); out=out/np.abs(out).max(); out=np.tanh(out*1.25)/np.tanh(1.25)*gain
    wavfile.write(f'mus/{name}.wav',SR,(out*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'mus/{name}.wav','-c:a','libvorbis','-q:a','5',f'game_audio/{name}.ogg'],check=True); print(name,round(len(out)/SR,1),'s')
def noise_bed(freq,amp,lfo=.07,seed=1):
    def f(L):
        r=np.random.RandomState(seed); x=r.randn(L,2); x=sosfilt(butter(2,[freq*.6,freq*1.6],'band',fs=SR,output='sos'),x,axis=0); t=np.arange(L)/L; k=max(1,round(lfo*L/SR)); e=(.55+.45*np.sin(2*np.pi*k*t))*(.7+.3*np.sin(2*np.pi*(2*k+1)*t)); x=x*e[:,None]; return x/np.abs(x).max()*amp
    return f
# ---- the lullaby (3/4) : E G D | A C D  -- bells A3 C4 D4 E4 G4
LUL=[(0,2,'E5'),(2,1,'G5'),(3,3,'D5'),(6,1,'A4'),(7,1,'C5'),(8,1,'D5'),(9,3,'E5'),(12,2,'E5'),(14,1,'G5'),(15,2,'A5'),(17,1,'G5'),(18,1,'D5'),(19,1,'C5'),(20,1,'B4'),(21,3,'A4')]
CH3=[('A',['A3','C4','E4']),('G',['G3','B3','D4']),('F',['F3','A3','C4']),('A',['A3','C4','E4']),('A',['A3','C4','E4']),('F',['F3','A3','C4']),('G',['G3','B3','D4']),('A',['A3','C4','E4'])]
def up(s,o): return p(s)+12*o
def lullaby(t,b0,v=66,o=0,sc=1): 
    for b,d,q in LUL: add(t,b0+b*sc,d*sc*.98,up(q,o),v)
def waltz(t,b0,v=46,o=0,arp=False,chords=CH3):
    for i,(r,c) in enumerate(chords):
        b=b0+i*3
        if arp:
            c2=[p(x)+12*o for x in c]; seq=[c2[0],c2[1],c2[2],c2[0]+12,c2[2],c2[1]]
            for k,q in enumerate(seq): add(t,b+k*.5,1.2,q,v-(k%3)*4)
        else:
            add(t,b,2.8,p(r+'2')+12*o,v+8); add(t,b+1,.9,[p(x)+12*o for x in c],v-8); add(t,b+2,.9,[p(x)+12*o for x in c],v-12)
def pads(t,b0,v=44,o=0,chords=CH3,L=3):
    for i,(r,c) in enumerate(chords): add(t,b0+i*L,L*1.04,[p(x)+12*o for x in c],v)
def bass(t,b0,v=54,o=0,chords=CH3,L=3):
    for i,(r,c) in enumerate(chords): add(t,b0+i*L,L*1.0,p(r+'2')+12*o,v)
def title():
    s=Song(76,24*5); pi=s.inst(PIANO,98,60); mb=s.inst(MBOX,78,80); st=s.inst(SLOW,72,50); vc=s.inst(VC,84,74); ch=s.inst(OOH,52,64); hp=s.inst(HARP,70,36); cb=s.inst(CB,70,64); vl=s.inst(VLN,62,44)
    lullaby(mb,0,60); waltz(pi,0,34,arp=True)
    lullaby(pi,24,72); waltz(pi,24,42); pads(st,24,34); bass(cb,24,42)
    C2=[('F',['F3','A3','C4']),('C',['G3','C4','E4']),('G',['G3','B3','D4']),('A',['A3','C4','E4']),('D',['F3','A3','D4']),('A',['A3','C4','E4']),('E',['G#3','B3','E4']),('E',['G#3','B3','D4'])]
    mel=[(0,2,'C5'),(2,1,'A4'),(3,2,'G4'),(5,1,'E4'),(6,2,'D5'),(8,1,'B4'),(9,3,'C5'),(12,2,'F5'),(14,1,'D5'),(15,2,'E5'),(17,1,'C5'),(18,3,'B4'),(21,3,'G#4')]
    for b,d,q in mel: add(vc,48+b,d*.98,up(q,-1),72); add(vl,48+b,d*.98,up(q,0),44)
    waltz(hp,48,48,arp=True,chords=C2); pads(st,48,40,chords=C2); bass(cb,48,50,chords=C2); pads(ch,48,30,o=1,chords=C2)
    lullaby(vl,72,64); lullaby(pi,72,74); pads(ch,72,44,o=1); pads(st,72,50); waltz(pi,72,48); bass(cb,72,56); waltz(hp,72,40,arp=True,o=1)
    lullaby(mb,96,56); pads(st,96,26); 
    for i,(r,c) in enumerate(CH3): add(pi,96+i*3,2.9,[p(r+'2'),p(c[1])],36)
    render(s,'title',.5,4.2)
def village():
    s=Song(92,24*4); ac=s.inst(ACC,58,54); cl=s.inst(CLAR,70,78); pz=s.inst(PIZZ,78,64); hp=s.inst(HARP,60,90); cb=s.inst(CB,66,64); st=s.inst(SLOW,44,64); ce=s.inst(CEL,54,100)
    C=[('A',['A3','C4','E4']),('D',['A3','D4','F4']),('E',['G#3','B3','E4']),('A',['A3','C4','E4']),('F',['A3','C4','F4']),('D',['A3','D4','F4']),('E',['G#3','D4','E4']),('A',['A3','C4','E4'])]
    M=[(0,1.5,'A4'),(1.5,.5,'B4'),(2,1,'C5'),(3,2,'F5'),(5,1,'E5'),(6,1,'D5'),(7,1,'B4'),(8,1,'G#4'),(9,3,'A4'),(12,1.5,'C5'),(13.5,.5,'D5'),(14,1,'E5'),(15,2,'D5'),(17,1,'A4'),(18,1.5,'B4'),(19.5,.5,'G#4'),(20,1,'B4'),(21,3,'A4')]
    for k in range(4):
        b=24*k
        for i,(r,c) in enumerate(C): add(pz,b+i*3,.5,r+'2',62); add(pz,b+i*3+1,.4,c,44); add(pz,b+i*3+2,.4,c,38)
        pads(st,b,30,chords=C)
        if k in(1,3):
            for bb,d,q in M: add(ac,b+bb,d*.95,q,58)
        if k==2:
            for bb,d,q in M: add(cl,b+bb,d*.95,up(q,-1),62)
        if k in(0,2): 
            for i in range(8): add(ce,b+i*3+2.5,1,[up(C[i][1][i%3],2)],34)
        if k==3: lullaby(ce,b,40,1)
    render(s,'village',.42,3.0)
def wood():
    s=Song(58,64); pd=s.inst(PADW,64,64); st=s.inst(SLOW,66,50); vc=s.inst(VC,72,80); ce=s.inst(CEL,62,96); hp=s.inst(HARP,60,34); ch=s.inst(OOH,46,64); cb=s.inst(CB,80,64); fl=s.inst(FLUTE,48,44)
    C=[('D',['A3','D4','F4']),('Bb',['Bb3','D4','F4']),('G',['Bb3','D4','G4']),('A',['A3','C#4','E4'])]*2+[('D',['A3','D4','E4']),('F',['A3','C4','F4']),('Eb',['Bb3','Eb4','G4']),('A',['A3','C#4','G4'])]*2
    for i,(r,c) in enumerate(C):
        add(pd,i*4,4.2,c,46); add(st,i*4,4.2,[up(c[0],-1),up(c[2],-1)],40); add(cb,i*4,4,r+'2',52)
        if i%2==0: add(ch,i*4,8,up(c[1],1),34)
    rnd=random.Random(3)
    for i in range(16):
        c=C[i][1]
        for k in range(3):
            if rnd.random()<.6: add(ce,i*4+rnd.choice([.5,1,1.5,2.5,3,3.5]),2,up(rnd.choice(c),rnd.choice([1,2])),rnd.randint(28,44))
    for b,d,q in [(8,3,'D3'),(11,1,'E3'),(12,3,'F3'),(15,1,'E3'),(16,6,'D3'),(40,3,'A3'),(43,1,'G3'),(44,3,'F3'),(47,1,'E3'),(48,6,'D3')]: add(vc,b,d,q,60)
    for b,d,q in [(24,1.5,'A5'),(25.5,.5,'G5'),(26,2,'F5'),(28,3,'E5'),(56,1.5,'E5'),(57.5,.5,'G5'),(58,2,'D5'),(60,1,'A4'),(61,1,'C5'),(62,2,'C#5')]: add(fl,b,d,q,40)
    render(s,'wood',.6,5.0,2200,extra=noise_bed(420,.05,.05,2))
def crypt():
    s=Song(50,48); cb=s.inst(CB,90,64); ch=s.inst(CHOIR,58,64); tr=s.inst(TREM,44,40); gl=s.inst(GLASS,46,84); ti=s.inst(TIMP,70,64); vc=s.inst(VC,66,86); ph=s.inst(PADH,60,50)
    C=[('C',['G2','C3','Eb3']),('C',['Ab2','C3','F3']),('B',['F2','B2','D3']),('C',['G2','C3','Eb3']),('Ab',['Ab2','C3','Eb3']),('G',['G2','B2','D3'])]*2
    for i,(r,c) in enumerate(C):
        add(cb,i*4,4.1,r+'1' if p(r+'1')>=28 else r+'2',70); add(ph,i*4,4.2,c,50)
        if i%3!=1: add(ch,i*4+1,3.4,[up(c[1],1),up(c[2],1)],38)
        if i in(2,5,8,11): add(tr,i*4,4,[up(c[2],2),up(c[2],2)+1],32)
        add(ti,i*4,.5,p('C2') if i%2==0 else p('G2'),44); add(ti,i*4+.35,.5,p('C2'),26)
    rnd=random.Random(5)
    for i in range(12): add(gl,i*4+rnd.choice([1,2,3]),3,up(rnd.choice(C[i][1]),3),30)
    for b,d,q in [(12,4,'G3'),(16,2,'Ab3'),(18,2,'G3'),(20,4,'D3'),(36,4,'C4'),(40,2,'B3'),(42,2,'Ab3'),(44,4,'G3')]: add(vc,b,d,q,50)
    render(s,'crypt',.7,6.0,1700,extra=noise_bed(120,.10,.06,4))
def chapel():
    s=Song(60,72); og=s.inst(ORG,54,64); ch=s.inst(CHOIR,66,64); oo=s.inst(OOH,60,50); bl=s.inst(BELL,58,80); cb=s.inst(CB,60,64); vl=s.inst(VLN,46,40)
    C=[('A',['E3','A3','C4']),('F',['F3','A3','C4']),('D',['F3','A3','D4']),('E',['E3','G#3','B3']),('A',['E3','A3','C4']),('C',['G3','C4','E4']),('F',['F3','A3','D4']),('E',['E3','G#3','B3'])]
    for k in range(3):
        b=k*24
        pads(og,b,46,chords=C); bass(cb,b,50,chords=C)
        if k>0: pads(ch,b,46,o=1,chords=C)
        if k==1: lullaby(oo,b,56)
        if k==2: lullaby(vl,b,54,1); lullaby(bl,b,40)
        add(bl,b,6,'A4',44); add(bl,b+12,6,'E4',36)
    render(s,'chapel',.68,6.5,3000)
def danger():
    s=Song(112,32); tr=s.inst(TREM,74,44); cb=s.inst(CB,96,64); tk=s.inst(TAIKO,96,64); vc=s.inst(VC,86,84); ch=s.inst(CHOIR,50,64); pz=s.inst(PIZZ,60,30)
    for i in range(8):
        r=['D2','D2','Eb2','D2','D2','Bb1','C#2','D2'][i]; add(tr,i*4,4,[up(r,2),up(r,2)+3,up(r,3)-(1 if i%2 else 0)],48+i*2)
        for k in range(8): add(vc,i*4+k*.5,.35,up(r,1) if k%4 else up(r,1)+(1 if k==4 else 0),66 if k%4==0 else 50)
        add(cb,i*4,3.8,p(r) if p(r)>=28 else p(r)+12,80)
        for k,v in [(0,96),(1.5,60),(2.5,74),(3.5,50)]: add(tk,i*4+k,.5,'D2',v)
    render(s,'danger',.4,2.6,2400)
def boss():
    s=Song(132,96); vc=s.inst(VC,98,84); vla=s.inst(VLA,86,40); st=s.inst(STR,90,56); tr=s.inst(TREM,62,40); cb=s.inst(CB,104,64); tk=s.inst(TAIKO,110,64); ti=s.inst(TIMP,100,64); ch=s.inst(CHOIR,84,64); hn=s.inst(HORN,86,74); og=s.inst(ORG,52,64); bl=s.inst(BELL,64,90); vl=s.inst(VLN,84,46)
    C=[('A',['A3','C4','E4']),('A',['A3','C4','F4']),('F',['A3','C4','F4']),('E',['G#3','B3','E4']),('A',['A3','C4','E4']),('D',['A3','D4','F4']),('Bb',['Bb3','D4','F4']),('E',['G#3','B3','E4'])]
    for bar in range(32):
        r,c=C[bar%8]; b=bar*3; sec=bar//8
        rr=p(r+'2')
        for k in range(6): add(vc,b+k*.5,.38,rr+(12 if k in(2,5) else 0),84 if k==0 else 66)
        add(cb,b,2.8,rr-12 if rr-12>=28 else rr,86)
        for k,v in [(0,104),(1,56),(1.5,72),(2.5,64)]: add(tk,b+k,.4,'D2',v if sec!=2 else v*.5)
        if bar%2==0: add(ti,b,.8,rr if rr<53 else rr-12,90)
        if sec>=1:
            for k in range(6): add(vla,b+k*.5,.36,p(c[k%3])+(12 if k>2 else 0),58)
        if sec in(1,3): add(ch,b,2.95,[up(x,1) for x in c],78)
        if sec==3: add(og,b,3,c,60)
        if sec==2: add(tr,b,3,[up(c[0],1),up(c[2],1)],56)
    for k,o,t in [(24,-1,hn),(72,0,vl),(72,-1,hn)]: lullaby(t,k,84,o)
    for b,d,q in [(48,3,'E5'),(51,3,'F5'),(54,3,'E5'),(57,3,'D5'),(60,3,'C5'),(63,3,'D5'),(66,3,'F5'),(69,3,'G#5')]: add(vl,b,d,q,78)
    for b in (24,48,72): add(bl,b,6,'A4',80)
    render(s,'boss',.38,2.8,2600)
def memory():
    s=Song(66,48); mb=s.inst(MBOX,96,64); pd=s.inst(PADW,50,64); ce=s.inst(CEL,50,90); pi=s.inst(PIANO,54,44)
    lullaby(mb,0,64); lullaby(mb,24,60); pads(pd,0,34); pads(pd,24,40)
    for i,(r,c) in enumerate(CH3): add(mb,i*3+1,1,p(c[1]),34); add(mb,i*3+2,1,p(c[2]),30); add(pi,24+i*3,3,[p(r+'2'),p(c[2])],34)
    render(s,'memory',.62,5)
def outro():
    s=Song(70,24*5+3); pi=s.inst(PIANO,100,60); st=s.inst(SLOW,84,50); vl=s.inst(VLN,78,42); vc=s.inst(VC,84,80); ch=s.inst(OOH,66,64); mb=s.inst(MBOX,70,86); cb=s.inst(CB,78,64); hn=s.inst(HORN,56,76); hp=s.inst(HARP,66,34)
    C2=[('F',['F3','A3','C4']),('C',['G3','C4','E4']),('G',['G3','B3','D4']),('A',['A3','C4','E4']),('F',['F3','A3','C4']),('C',['G3','C4','E4']),('G',['G3','B3','D4']),('C',['G3','C4','E4'])]
    waltz(pi,0,40,arp=True); lullaby(vc,0,62,-1)
    lullaby(pi,24,70); waltz(pi,24,42,arp=True,chords=C2); pads(st,24,40,chords=C2); bass(cb,24,46,chords=C2)
    lullaby(vl,48,78,0); pads(st,48,56,chords=C2); pads(ch,48,46,o=1,chords=C2); waltz(hp,48,54,arp=True,chords=C2); bass(cb,48,60,chords=C2)
    lullaby(vl,72,88,1); lullaby(hn,72,66,-1); lullaby(pi,72,80); pads(st,72,68,chords=C2); pads(ch,72,60,o=1,chords=C2); waltz(hp,72,60,arp=True,chords=C2); bass(cb,72,70,chords=C2); lullaby(vc,72,70,-1)
    lullaby(mb,96,58); pads(st,96,30); add(pi,120,3,['A2','E3','A3','C4','E4'],40)
    render(s,'outro',.55,4.6,loop=False)
def jingles():
    s=Song(96,6); h=s.inst(HARP,96,54); c=s.inst(CEL,90,74); st=s.inst(SLOW,60,64)
    for i,q in enumerate(['A4','C5','E5','G5','A5']): add(h,i*.25,2,q,70); add(c,i*.25+.02,2,up(q,1),52)
    add(st,.5,4,['A3','E4','C5'],50); render(s,'jingle_item',.5,3,loop=False,gain=.7)
    s=Song(80,12); h=s.inst(HARP,96,54); c=s.inst(BELL,80,74); st=s.inst(STR,84,64); ch=s.inst(OOH,84,64)
    for i,q in enumerate(['A3','E4','A4','C5','E5','G5','D6','E6']): add(h,i*.3,3,q,72)
    add(st,0,3,['F3','A3','C4','E4'],54); add(st,3,6,['A3','E4','A4','C5','E5'],70); add(ch,3,6,['A4','E5','A5'],66); add(c,3,6,'A5',70); render(s,'jingle_power',.55,4,loop=False,gain=.8)
    s=Song(60,6); vc=s.inst(VC,90,64); pi=s.inst(PIANO,90,64); add(pi,0,5,['A1','E2','Bb2'],80); add(vc,0,4,['A2','Bb2'],60); render(s,'jingle_death',.6,5,1500,loop=False,gain=.8)
    # five bells
    for i,q in enumerate(['A3','C4','D4','E4','G4']):
        s=Song(60,4); b=s.inst(BELL,120,64,0); m=s.inst(PADH,40,64,0); g=s.inst(BELL,70,64,0); add(b,0,4,q,110); add(g,0,4,up(q,-1),90); add(g,.0,4,up(q,1)+7,34); render(s,f'bell_{i+1}',.55,5,3500,loop=False,gain=.85)
        s=Song(60,1.5); b=s.inst(MBOX,120,64,0); add(b,0,1.4,up(q,1),90); render(s,f'mbox_{i+1}',.4,2.5,loop=False,gain=.7)
if __name__=='__main__':
    for f in (sys.argv[1:] or ['title','village','wood','crypt','chapel','danger','boss','memory','outro','jingles']): globals()[f]()
