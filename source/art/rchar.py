from chars import *
import json,time
who=sys.argv[-1]
def rng(a,b,n,loop=False): return [a+(b-a)*i/(n if loop else n-1) for i in range(n)]
L='LAN:'
AN={
'margaux':dict(idle=('Idle_Lantern_Loop',rng(0,60,24,1)),run=(L+'Jog_Fwd_Loop',rng(0,22,28,1)),sprint=(L+'Sprint_Loop',rng(0,16,22,1)),walk=(L+'Walk_Loop',rng(0,32,24,1)),
 jump=('Jump_Start',rng(3,14,8)),air=('Jump_Loop',rng(0,60,12,1)),land=(L+'Jump_Land',rng(3,24,12)),dash=('Shield_Dash',rng(2,12,6)),djump=('NinjaJump_Start',rng(2,14,7)),
 cast=(L+'Spell_Simple_Enter',rng(4,12,7)),interact=(L+'Interact',rng(8,42,14)),kneel=(L+'Fixing_Kneeling',rng(0,30,12)),wake=('LayToIdle',rng(0,36,30)),
 hit=('Hit_Chest',rng(0,8,8)),death=('Death01',rng(20,66,18)),climb=('ClimbUp_1m',rng(1,13,14)),push=('Push_Loop',rng(0,64,20,1))),
'watchman':dict(idle=('Idle_FoldArms_Loop',rng(0,60,20,1)),talk=('Idle_Talking_Loop',rng(0,70,24,1))),
'bastien':dict(idle=('Idle_Torch_Loop',rng(0,30,20,1)),talk=(L+'Idle_Talking_Loop',rng(0,70,24,1))),
'corbeau':dict(idle=('Idle_Loop',rng(0,60,20,1)),talk=('Idle_Talking_Loop',rng(0,70,24,1))),
'elodie':dict(idle=('Idle_Loop',rng(0,60,20,1)),talk=('Idle_Talking_Loop',rng(0,70,24,1)),walk=('Walk_Loop',rng(0,32,20,1)),kneel=('Fixing_Kneeling',rng(0,30,12)),lantern=('Idle_Lantern_Loop',rng(0,60,16,1))),
'shade':dict(idle=('Zombie_Idle_Loop',rng(0,32,16,1)),walk=('Zombie_Walk_Fwd_Loop',rng(0,32,24,1)),attack=('Zombie_Scratch',rng(0,43,22))),
'keeper':dict(idle=('Zombie_Idle_Loop',rng(0,32,18,1)),walk=('Zombie_Walk_Fwd_Loop',rng(0,32,24,1)),attack=('Zombie_Scratch',rng(0,43,26)),cast=('Spell_Simple_Idle_Loop',rng(0,50,16,1)),hit=('Hit_Chest',rng(0,8,8)),death=('Death01',rng(0,66,24))),
'weeper':dict(idle=('Idle_Loop',rng(0,60,12,1)),walk=('Walk_Formal_Loop',rng(0,32,20,1)),run=(L+'Sprint_Loop',rng(0,16,16,1)),attack=('Zombie_Scratch',rng(0,43,20))),
'crawler':dict(idle=('Swim_Idle_Loop',rng(0,80,14,1)),walk=('Swim_Fwd_Loop',rng(0,32,24,1)),attack=('Roll',rng(2,16,12))),
}[who]
P=300 if who=='keeper' else 150
WW,HH=(3.0,2.9) if who=='keeper' else (2.6,2.3); CZ=HH/2-.18
s,m,a=setup(who); a.rotation_euler=(0,0,math.radians(66)); a.rotation_mode='XYZ'
sun((50,0,-30),(.92,.95,1.0),2.0,.3); sun((60,0,150),(.75,.85,1.0),2.0,.3); s.world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.68,.82,1); s.world.node_tree.nodes['Background'].inputs[1].default_value=.75
co=cam((0,0,CZ),WW,HH,P,elev=5); s.cycles.samples=14; s.cycles.max_bounces=3
for md in [m]: pass
od=W+f'fr/{who}/'; os.makedirs(od,exist_ok=True); meta={}
BN=dict(neck='neck_01',head='Head',hand='hand_r',handl='hand_l',chest='spine_03',pelvis='pelvis',footl='foot_l',footr='foot_r')
ex,ez=Vector((1,0,0)),Vector((0,math.sin(math.radians(5)),math.cos(math.radians(5))))
def frames():
    for an,(act,fs) in AN.items():
        if act.startswith(L): act=lantern_layer(a,act[len(L):],ARM_R)
        for i,f in enumerate(fs): yield an,act,i,f
t0=time.time(); n=0
for an,act,i,f in frames():
    setact(a,act,f); bpy.context.view_layer.update()
    b={}
    for k,bn in BN.items():
        p=a.matrix_world@(a.pose.bones[bn].tail if bn in('Head','hand_r','hand_l') else a.pose.bones[bn].head); b[k]=[round(p.dot(ex)*P,1),round(-p.dot(ez)*P,1)]
    hb=a.matrix_world@a.pose.bones['Head'].head; b['skull']=[round(hb.dot(ex)*P,1),round(-hb.dot(ez)*P,1)]
    meta.setdefault(an,[]).append(b); render(od+f'{an}_{i:02d}_c.png'); n+=1
json.dump(dict(meta=meta,ppm=P,ox=WW*P/2,oy=(CZ+HH/2)*P),open(od+'meta.json','w')); print('BEAUTY',who,n,time.time()-t0,flush=True)
patch_normals(); s.cycles.use_denoising=False; s.cycles.samples=6; s.view_settings.view_transform='Raw'; s.cycles.max_bounces=0
for an,act,i,f in frames(): setact(a,act,f); render(od+f'{an}_{i:02d}_n.png')
print('DONE',who,time.time()-t0,flush=True)
