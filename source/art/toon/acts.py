"""which movement of the library each figure uses, how many drawings it gets, and how it is acted"""
from cast import *
def rng(a,b,n,loop=False): return [a+(b-a)*k/(n if loop else n-1) for k in range(n)]
S=lambda a,k=1,ph=0: (lambda t: a*math.sin(2*math.pi*(k*t+ph)))
LA=lantern_arm
blink=lambda n,at: [0.12 if k in at else (.55 if k-1 in at or k+1 in at else 1.0) for k in range(n)]
# clip, frames, loop, what the air does, how the body leans, where the head looks, what the lantern arm does
M_=dict(
 idle=dict(c='Idle_Loop',f=rng(0,60,28,1),loop=1,par=dict(drag=.03,wave=1,lag=.6,eyes=blink(28,(19,))),lean=S(1.2,1),pitch=lambda t: -10+2*math.sin(2*math.pi*t),lan=LA(-.17,-.23,1.09,1,.006,1,.004)),
 run=dict(c='Jog_Fwd_Loop',f=rng(0,22,28,1),loop=1,par=dict(drag=.62,wave=2),lean=lambda t: 13+2.5*math.cos(4*math.pi*t),pitch=lambda t: -14+4*math.sin(4*math.pi*t),lan=LA(-.17,-.24,1.14,.82,.060,1,.022)),
 sprint=dict(c='Sprint_Loop',f=rng(0,16,22,1),loop=1,par=dict(drag=.95,wave=2),lean=lambda t: 15+3*math.cos(4*math.pi*t),pitch=lambda t: -18+4*math.sin(4*math.pi*t),lan=LA(-.18,-.16,1.08,.72,.10,1,.02)),
 walk=dict(c='Walk_Loop',f=rng(0,32,26,1),loop=1,par=dict(drag=.20,wave=1),lean=lambda t: 5+1.2*math.cos(4*math.pi*t),pitch=lambda t: -10+2*math.sin(4*math.pi*t),lan=LA(-.17,-.24,1.11,.9,.03,1,.012)),
 jump=dict(c='Jump_Start',f=rng(3,14,9),par=dict(drag=.25),lean=lambda t: 16*(1-t),lan=LA(-.20,-.26,1.20,.7)),
 air=dict(c='Jump_Loop',f=rng(0,60,12,1),loop=1,par=dict(drag=.40,wave=2),lean=6,lan=LA(-.22,-.22,1.22,.7)),
 land=dict(c='Jump_Land',f=rng(3,24,13),par=dict(drag=.10),lean=lambda t: 14*math.sin(math.pi*min(1,t*1.6))),
 dash=dict(c='Shield_Dash',f=rng(2,12,7),par=dict(drag=1.25),lean=16,lan=LA(-.20,-.12,1.02,.7)),
 djump=dict(c='NinjaJump_Start',f=rng(2,14,8),par=dict(drag=.35)),
 cast=dict(c='Spell_Simple_Enter',f=rng(4,12,8),par=dict(drag=.12)),
 interact=dict(c='Interact',f=rng(8,42,14),par=dict(drag=.02)),
 kneel=dict(c='Fixing_Kneeling',f=rng(0,30,14),par=dict(drag=.0)),
 wake=dict(c='LayToIdle',f=rng(0,36,30),par=dict(drag=0,eyes=[.1]*9+[.3,.5,.3,.1,.1,.4,.8]+[1]*14)),
 hit=dict(c='Hit_Chest',f=rng(0,8,8),par=dict(drag=-.20,eyes=.45)),
 death=dict(c='Death01',f=rng(20,58,20),par=dict(drag=.05,eyes=[1]*8+[.7,.6,.5,.4,.3,.2]+[.1]*6)),
 climb=dict(c='ClimbUp_1m',f=rng(1,13,14),par=dict(drag=.05)),
 push=dict(c='Push_Loop',f=rng(0,64,22,1),loop=1,par=dict(drag=.10),lean=6,pitch=-6),
 atk1=dict(c='Sword_Attack',f=rng(5,17,10),par=dict(drag=.45),lean=6),atk2=dict(c='Sword_Regular_A',f=rng(2,9,9),par=dict(drag=.45),lean=6),atk3=dict(c='Sword_Regular_C',f=rng(3,23,14),par=dict(drag=.35)),
 heavy=dict(c='OverhandThrow',f=rng(4,18,13),par=dict(drag=.30),lean=5),execute=dict(c='Sword_Heavy_Combo',f=rng(50,72,14),par=dict(drag=.4)),thrust=dict(c='Sword_Dash',f=rng(5,17,10),par=dict(drag=1.0)),
 airatk=dict(c='Sword_Regular_B',f=rng(1,9,9),par=dict(drag=.4)),plunge=dict(c='Sword_Regular_C',f=rng(11,14,3),par=dict(drag=.2)),knock=dict(c='Hit_Knockback',f=rng(0,20,12),par=dict(drag=-.35,eyes=.4)),getup=dict(c='LayToIdle',f=rng(2,34,16),par=dict(drag=0)))
ACTS={'margaux':M_,'margaux_w':M_,'margaux_g':{k:M_[k] for k in('idle','run','walk','land','cast','interact','kneel','wake','hit','death','climb','push')}}
def motion(F,who,an):
    q=ACTS[who][an]; mo=Motion(q['c'],q['f'],bool(q.get('loop')),F.leg,F.head,q.get('hyaw',F.hyaw),q.get('pitch',0),q.get('lean',0),q.get('lan'),F.sh,q.get('mods'),neck=F.neckup,floor=q.get('floor')); par=dict(drag=.05,wave=1 if q.get('loop') else 0); par.update(q.get('par',{})); return mo,par

W=lambda c,f,loop=0,**k: dict(c=c,f=f,loop=loop,**k)
Q=lambda **k: dict(drag=.03,wave=1,lag=.6,**k)
KN=dict(knock=W('Hit_Knockback',rng(0,20,12),par=dict(drag=-.3,eyes=.4)),getup=W('LayToIdle',rng(2,34,16),par=dict(drag=0)),hit=W('Hit_Chest',rng(0,8,7),par=dict(drag=-.15,eyes=.4)))
ACTS['watchman']=dict(idle=W('Idle_FoldArms_Loop',rng(0,60,22,1),1,par=Q(eyes=blink(22,(13,)))),talk=W('Idle_Talking_Loop',rng(0,70,26,1),1,par=Q(eyes=blink(26,(8,)))),walk=W('Walk_Formal_Loop',rng(0,32,24,1),1,par=dict(drag=.18,wave=1),lean=4),run=W('Jog_Fwd_Loop',rng(0,22,20,1),1,par=dict(drag=.55,wave=2),lean=14),attack=W('Sword_Attack',rng(0,26,18),par=dict(drag=.3)),**KN)
ACTS['bastien']=dict(idle=W('Idle_Loop',rng(0,60,22,1),1,par=Q(eyes=blink(22,(7,)))),talk=W('Idle_Talking_Loop',rng(0,70,26,1),1,par=Q(eyes=blink(26,(17,)))))
ACTS['corbeau']=dict(idle=W('Idle_Loop',rng(0,60,22,1),1,par=Q(),lean=9),talk=W('Idle_Talking_Loop',rng(0,70,26,1),1,par=Q(),lean=8,hyaw=lambda t:-24+14*math.sin(4*math.pi*t)))
ACTS['elodie']=dict(idle=W('Idle_Loop',rng(0,60,22,1),1,par=Q(eyes=blink(22,(10,)))),talk=W('Idle_Talking_Loop',rng(0,70,26,1),1,par=Q(eyes=blink(26,(5,)))),walk=W('Walk_Loop',rng(0,32,22,1),1,par=dict(drag=.2,wave=1),lean=4),kneel=W('Fixing_Kneeling',rng(0,30,14),par=dict(drag=0)),lantern=W('Idle_Loop',rng(0,60,18,1),1,par=Q(),lan=LA(-.15,-.24,1.16)))
ZP=lambda t: -24
ACTS['shade']=dict(idle=W('Zombie_Idle_Loop',rng(0,32,18,1),1,par=dict(drag=.05,wave=1),pitch=ZP),walk=W('Zombie_Walk_Fwd_Loop',rng(0,32,26,1),1,par=dict(drag=.18,wave=1),pitch=ZP),run=W('Sprint_Loop',rng(0,16,18,1),1,par=dict(drag=.8,wave=2),lean=30,pitch=-22),attack=W('Zombie_Scratch',rng(0,43,24),par=dict(drag=.2),pitch=-18),attack2=W('Melee_Hook',rng(0,11,13),par=dict(drag=.4),lean=12,pitch=-10),climb=W('ClimbUp_1m',rng(1,15,14),par=dict(drag=.05)),**KN)
ACTS['weeper']=dict(idle=W('Idle_Loop',rng(0,60,18,1),1,par=dict(drag=.0,wave=1,lag=.7),lean=10,pitch=18),walk=W('Walk_Formal_Loop',rng(0,32,24,1),1,par=dict(drag=.10,wave=1),lean=8,pitch=10),run=W('Sprint_Loop',rng(0,16,18,1),1,par=dict(drag=.95,wave=2),lean=24,pitch=-16),attack=W('Zombie_Scratch',rng(0,43,22),par=dict(drag=.2),pitch=-14),**KN)
ACTS['crawler']=dict(idle=W('Swim_Fwd_Loop',[8+3*math.sin(2*math.pi*k/18) for k in range(18)],1,par=dict(drag=.0,wave=1),lean=-30,pitch=-14,floor=.045),walk=W('Swim_Fwd_Loop',rng(0,32,26,1),1,par=dict(drag=.08,wave=1),lean=lambda t:-24+7*math.sin(4*math.pi*t),pitch=-14,floor=.045),attack=W('Swim_Fwd_Loop',[6+k*1.6 for k in range(14)],par=dict(drag=.2),lean=lambda t:-24-34*math.sin(math.pi*min(1,t*1.3)),pitch=-16,floor=.045),hit=W('Swim_Fwd_Loop',rng(6,12,6),par=dict(eyes=.3),lean=-46,pitch=10,floor=.045),leap=W('Hit_Knockback',rng(1,6,9),par=dict(drag=.5)))
ACTS['keeper']=dict(idle=W('Zombie_Idle_Loop',rng(0,32,20,1),1,par=dict(drag=.05,wave=1),pitch=-22),walk=W('Zombie_Walk_Fwd_Loop',rng(0,32,26,1),1,par=dict(drag=.2,wave=1),pitch=-24),attack=W('Zombie_Scratch',rng(0,43,28),par=dict(drag=.25),pitch=-16),attack2=W('OverhandThrow',rng(0,24,20),par=dict(drag=.35),pitch=-10),reach=W('Melee_Hook',rng(0,11,16),par=dict(drag=.4),lean=14),cast=W('Spell_Simple_Idle_Loop',rng(0,50,18,1),1,par=dict(drag=.05,wave=1)),hit=W('Hit_Chest',rng(0,8,9),par=dict(drag=-.15,eyes=.35)),death=W('Death01',rng(0,58,28),par=dict(drag=.05,eyes=[1]*12+[.8,.6,.4,.3,.2]+[.1]*11)))
