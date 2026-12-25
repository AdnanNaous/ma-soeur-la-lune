import subprocess,numpy as np,os,glob
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
from music import ir,SR
K="/home/claude/kit/tools/kitx/GAME STUDIO DEV KIT/library"; S=K+"/full-assets/hub-expanded/sfxmint-full-sampler/"; G=K+"/asset-bank/production-sampler/generated/sfx/"
def load(f):
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f,'-ar',str(SR),'-ac','2','/tmp/_a.wav'],check=True); _,x=wavfile.read('/tmp/_a.wav'); return x.astype(float)/32768
def m(n): return load(S+n+'.mp3')
def g(n,v='natural'): return load(G+f'{n}/{n}_{v}.ogg')
def filt(x,kind,f,o=2): return sosfilt(butter(o,f,kind,fs=SR,output='sos'),x,axis=0)
def pitch(x,r):
    i=np.arange(0,len(x)-1,r); a=i.astype(int); f=(i-a)[:,None]; return x[a]*(1-f)+x[a+1]*f
def rev(x,wet=.3,sec=1.6,dark=2500):
    y=np.vstack([x,np.zeros((int(sec*SR),2))]); w=fftconvolve(y,ir(sec,dark),axes=0)[:len(y)]; return y*(1-wet*.4)+w*wet
def mixl(*a):
    L=max(len(x)+int(o*SR) for x,o,_ in a); y=np.zeros((L,2))
    for x,o,v in a: k=int(o*SR); y[k:k+len(x)]+=x*v
    return y
def save(n,x,gain=.8,q=4):
    e=np.abs(x).max(1); nz=np.where(e>.0015*max(1e-9,e.max()))[0]; x=x[:nz[-1]+1]; f=min(len(x),int(.03*SR)); x[-f:]*=np.linspace(1,0,f)[:,None]
    x=x/np.abs(x).max()*gain; wavfile.write('/tmp/_o.wav',SR,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_o.wav','-c:a','libvorbis','-q:a',str(q),f'game_audio/{n}.ogg'],check=True)
rs=np.random.RandomState(3)
def nz(n): return rs.randn(int(n*SR),2)
def env(n,a,d): t=np.arange(int(n*SR))/SR; return (np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/d))[:,None]
def loopbed(L,parts):
    """parts already length L+X ; crossfade seam"""
    n=int(L*SR); X=int(3*SR); y=parts[:n+X].copy(); h=np.linspace(0,1,X)[:,None]; y[:X]=y[:X]*np.sqrt(h)+y[n:n+X]*np.sqrt(1-h); return y[:n]
def E_(x,n,a,d): e=env(n,a,d); L=min(len(x),len(e)); return x[:L]*e[:L]
def tile(x,L):
    n=int((L)*SR); X=min(len(x)//4,int(1.5*SR)); y=np.zeros((n+len(x),2)); step=len(x)-X; w=np.ones(len(x)); w[:X]=np.sin(np.linspace(0,np.pi/2,X)); w[-X:]=np.cos(np.linspace(0,np.pi/2,X))
    for k in range(0,n,step): y[k:k+len(x)]+=x*w[:,None]
    return y[:n]
def wind(L,f0,seed=0,gust=.6):
    r=np.random.RandomState(seed); n=int(L*SR); x=r.randn(n,2); out=np.zeros((n,2)); t=np.arange(n)/SR
    for i,(f,ph) in enumerate([(f0,0),(f0*2.1,2),(f0*4.3,4)]):
        b=sosfilt(butter(2,[f*.7,f*1.4],'band',fs=SR,output='sos'),x,axis=0); e=1-gust+gust*(.5+.5*np.sin(t*.31+ph))*(.6+.4*np.sin(t*.83+ph*1.7)); out+=b*e[:,None]/(1+i*1.2)/b.std()*.1
    return out
def main():
    rnd=np.random.RandomState(9)
    for i,(v,p) in enumerate([('natural',1),('close_dry',.94),('weighted',1.06),('natural',.9)]):
        save(f'step_grass_{i}',pitch(filt(g('foot_grass',v),'low',5200),p),.5); save(f'step_stone_{i}',rev(pitch(filt(g('foot_stone',v),'low',5000),p),.18,.7),.5); save(f'step_snow_{i}',pitch(filt(g('foot_snow',v),'low',6000),p),.55); save(f'step_wood_{i}',rev(pitch(g('foot_wood',v),p),.1,.5),.5)
    save('jump',mixl((filt(g('cloth_rustle'),'low',4500),0,.9),(filt(g('jump'),'low',2500),0,.35)),.5); save('land',mixl((g('land_light'),0,.9),(g('cloth_rustle','weighted'),.03,.6)),.6); save('land_heavy',mixl((g('land_heavy'),0,1),(g('cloth_rustle','weighted'),.03,.6)),.75)
    save('djump',mixl((filt(m('short-video-whoosh-01'),'low',5000),0,.7),(pitch(m('owner-2026-09-22-short-magic-sparkle'),1.2),.02,.35)),.6)
    flut=np.vstack([filt(nz(.035)*env(.035,.004,.012),'band',[900,3800])*(1-.05*k) for k in range(12)]); save('dash',rev(mixl((m('short-video-whoosh-01'),0,1),(flut,.02,.8)),.35,1.4),.75)
    save('flare',rev(mixl((pitch(m('energy-burst-01'),1.1),0,.55),(m('magic-scifi-spell-17'),0,.5),(E_(pitch(m('temple-bell-01')[:SR*3],1.6),3,.002,.9),0,.6)),.4,2.4),.85)
    save('flare_empty',rev(mixl((m('match-strike-01')[:int(.5*SR)],0,.6)),.2,.8),.4)
    save('hurt',mixl((g('impact_soft'),0,1),(g('hurt'),0,.45),(g('cloth_rustle','weighted'),.04,.7)),.8)
    save('shade_idle',rev(filt(pitch(m('horror-wind-whisper-04')[:int(3.2*SR)],.85),'band',[250,4200]),.4,2.4),.55); save('shade_alert',rev(mixl((pitch(m('monster-01'),.72),0,.8),(pitch(m('horror-wind-whisper-04')[:SR*2],1.3),0,.6)),.45,2),.75)
    save('shade_attack',rev(mixl((pitch(m('monster-01'),1.05),0,.7),(m('short-video-whoosh-01'),.1,.9)),.25,1.2),.8); save('shade_die',rev(mixl((m('glass-shatter-01'),0,.8),(pitch(m('female-scream-01'),1.4)[:int(1.6*SR)],0,.12),(pitch(m('energy-burst-01'),.7),.02,.5)),.5,2.8),.8)
    save('mask_crack',rev(m('ice-crack-01'),.3,1.2),.7)
    save('keeper_roar',rev(mixl((pitch(m('dragon-roar-01'),.62),0,1),(pitch(m('monster-01'),.5),.1,.6),(filt(nz(3)*env(3,.3,1),'low',140)*.6,0,1)),.5,4,1800),.95); save('keeper_step',rev(mixl((pitch(g('land_heavy','weighted'),.6),0,1),(filt(nz(.6)*env(.6,.003,.12),'low',90)*2,0,1)),.35,1.6,900),.9); save('keeper_swipe',rev(mixl((pitch(m('short-video-whoosh-01'),.6),0,1),(pitch(m('monster-01'),.8),0,.4)),.3,1.5),.85); save('keeper_hurt',rev(mixl((m('ice-crack-01'),0,1),(pitch(m('dragon-roar-01'),.85)[:int(1.8*SR)],0,.8)),.45,3),.9)
    save('ice_crack',rev(mixl((m('ice-crack-01'),0,1),(pitch(m('ice-crack-01'),.6),.13,.8),(m('rock-crumbling-01')[:int(1.5*SR)],.1,.25)),.4,2.8),.9); save('ice_break',rev(mixl((pitch(m('ice-crack-01'),.55),0,1),(m('glass-shatter-01'),.04,.6),(m('rock-crumbling-01'),0,.7)),.35,2.4),.95)
    save('gate',rev(mixl((m('iron-gate-01'),0,1),(pitch(m('door-creak-01'),.7),.2,.5)),.35,2.2),.8); save('stone',rev(mixl((m('stone-door-grind-02'),0,1),(filt(nz(3.5)*env(3.5,.4,1.5),'low',110),0,.5)),.35,2.2),.85); save('lever',rev(m('mechanical-lever-36')[:int(1.2*SR)],.25,1.2),.7); save('mill',rev(mixl((m('stone-mill-grinding-01'),0,1),(m('horror-creak-17')[:SR*5],.3,.5)),.3,2),.85); save('ring_turn',rev(m('mechanical-lever-36')[:int(.45*SR)],.2,.8),.6)
    save('mirror',rev(mixl((m('ornate') if False else pitch(m('door-creak-01'),1.4),0,.5),(pitch(m('owner-2026-09-22-short-magic-sparkle'),1.4),.1,.4)),.3,1.4),.55); save('flower',rev(mixl((pitch(m('owner-2026-09-22-short-magic-sparkle'),.8),0,.7),(filt(g('cloth_rustle'),'low',3000),0,.4)),.5,2.6),.65)
    save('lamp',rev(mixl((m('match-strike-01')[:int(1.4*SR)],0,.8),(E_(pitch(m('temple-bell-01'),1.9),2,.01,.8),.25,.4)),.35,2),.75); save('save',rev(pitch(m('temple-bell-01'),1.35),.45,3.2),.6)
    save('shard',rev(mixl((m('owner-2026-09-22-short-magic-sparkle'),0,.8),(load('game_audio/mbox_4.ogg')[:SR*2],0,.6)),.4,2),.65); save('page',m('scroll-unroll-01'),.55); save('paper',m('paper-fabric-crumple-36')[:int(1.1*SR)],.5)
    tk=filt(nz(.03)*env(.03,.001,.006),'band',[1500,6000]); save('ui_tap',mixl((tk,0,.6),(E_(pitch(load('game_audio/mbox_3.ogg')[:int(.35*SR)],1),.35,.002,.09),0,.35)),.4); save('ui_back',mixl((tk,0,.6),(E_(pitch(load('game_audio/mbox_1.ogg')[:int(.35*SR)],1),.35,.002,.09),0,.35)),.38); save('ui_open',rev(mixl((m('scroll-unroll-01')[:int(.7*SR)],0,.7),(load('game_audio/mbox_5.ogg')[:SR],.05,.3)),.2,1),.5); save('ui_error',mixl((pitch(load('game_audio/mbox_1.ogg')[:int(.5*SR)],.6),0,.8),(tk,0,.5)),.45); save('ui_skill',rev(mixl((load('game_audio/mbox_2.ogg')[:SR],0,.6),(load('game_audio/mbox_4.ogg')[:SR],.09,.6),(load('game_audio/mbox_5.ogg')[:SR*2],.18,.7)),.4,2.5),.65)
    for i in range(4): save(f'voice_{i}',filt(E_(pitch(load('game_audio/mbox_%d.ogg'%(i%3+1)),.5+.06*i),.11,.003,.03),'low',1800),.16)
    save('qte_hit',rev(mixl((load('game_audio/mbox_5.ogg')[:int(.8*SR)],0,.7),(m('short-video-whoosh-01'),0,.6)),.3,1.4),.7); save('qte_open',rev(mixl((filt(nz(.5)*env(.5,.2,.1),'band',[400,2400]),0,.4),(E_(pitch(m('temple-bell-01'),2.2),1,.002,.3),0,.5)),.2,1),.55)
    save('sting',rev(mixl((pitch(m('cinematic-boom-01'),.85),0,1),(pitch(m('horror-creak-17')[:SR*3],.6),0,.35)),.5,4),.9); save('riser',rev(pitch(m('transition-riser-01'),.75),.4,2.5),.7); save('owl',rev(m('animal-owl-01'),.6,4,1800),.35); save('crow',rev(m('crow-call-sequence-01'),.4,2.4),.45); save('creak',rev(m('horror-creak-17')[:SR*4],.4,2),.45); save('splash',rev(mixl((m('water-plop-01'),0,1),(E_(m('flood-water-rush-01'),1.5,.05,.4),0,.5)),.3,1.6),.8); save('sob',rev(filt(m('crying-01'),'band',[200,2600]),.7,5,1600),.3); save('drip',rev(m('water-drip-03'),.5,3),.35)
    # heartbeat (loop 1 s)
    t=np.arange(SR)/SR; hb=np.zeros(SR)
    for o,a in((.02,1),(.30,.7)): u=np.maximum(0,t-o); hb+=a*(t>o)*np.sin(2*np.pi*(48*u+14*(1-np.exp(-u*22))/22*3))*np.exp(-u*15)
    x=np.stack([hb,hb],1); wavfile.write('/tmp/_o.wav',SR,(x/np.abs(x).max()*.9*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_o.wav','-c:a','libvorbis','-q:a','4','game_audio/heartbeat.ogg'],check=True)
    # beds
    L=48; T=L+4
    def bed(n,y,gain=.7):
        y=loopbed(L,y); y=y/np.abs(y).max()*gain; wavfile.write('/tmp/_o.wav',SR,(y*32767).astype(np.int16)); subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_o.wav','-c:a','libvorbis','-q:a','4',f'game_audio/{n}.ogg'],check=True)
    def sprinkle(y,x,times,v):
        for k,t0 in enumerate(times):
            a=int(t0*SR); e=min(len(y),a+len(x)); pan=np.array([[.5+.5*np.sin(k*2.1),.5-.5*np.sin(k*2.1)]])+.25; y[a:e]+=x[:e-a]*v*pan
    night=tile(filt(m('night-ambience-01'),'high',180),T); y=night/np.abs(night).max()*.35+wind(T,260,1)*.45+wind(T,900,2,.9)*.18; sprinkle(y,rev(filt(m('animal-owl-01'),'low',2500),.7,4,1500),[9,31],.22); sprinkle(y,rev(m('grasshopper-01'),.3,2),[17,38],.05); sprinkle(y,rev(m('horror-creak-17')[:SR*3],.6,3,1500),[24,44],.12); bed('amb_wood',y)
    y=wind(T,220,3,.7)*.7+wind(T,1300,4,.95)*.15+night/np.abs(night).max()*.10; sprinkle(y,rev(m('door-creak-01'),.6,3,1800),[12,33],.10); sprinkle(y,rev(pitch(m('temple-bell-01'),.8),.8,6,1200),[20],.05); sprinkle(y,rev(m('crow-call-sequence-01'),.7,4,2000),[41],.10); bed('amb_village',y)
    cave=tile(m('cave-ambience-01'),T); y=cave/np.abs(cave).max()*.5+wind(T,90,5,.5)*.8; dr=rev(m('water-drip-03'),.7,4)
    sprinkle(y,dr,list(np.cumsum(rnd.uniform(2.2,6.5,11))),.35); sprinkle(y,rev(pitch(m('horror-wind-whisper-04'),.8),.7,5,1800),[14,36],.12); bed('amb_crypt',y)
    bl=tile(m('blizzard-wind-01'),T); y=bl/np.abs(bl).max()*.35+wind(T,180,6,.8)*.8+wind(T,1500,7,.95)*.2; sprinkle(y,rev(pitch(m('ice-crack-01'),.4),.8,6,1500),[8,21,37],.35); bed('amb_lake',y)
import sys
if "all" in sys.argv: main()
if 'g' in sys.argv: save('gore',rev(mixl((pitch(m('gore-squish-01'),.9),0,1),(m('mud-squelch-01'),.02,.6),(m('stylized-bone-crack-01'),.0,.45)),.15,.7),.85); save('wipe',filt(m('mud-squelch-01')[:int(.35*SR)],'band',[500,5000]),.4); save('bang',rev(mixl((m('impact-slam-35'),0,1),(pitch(m('door-knock-01')[:int(.4*SR)],.6),0,.9),(m('door-creak-01'),.15,.3)),.35,1.8),.95)
import sys
if 'clock' in sys.argv:
    b=pitch(m('temple-bell-01'),1.15)[:int(1.9*SR)]; save('clock9',rev(mixl(*[(b,i*1.15,.9) for i in range(9)]),.5,4,1800),.8)
