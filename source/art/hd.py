"""High-resolution, high-relief pass over every piece of scenery.  python hd.py NAME...
Same models and framing as env.py / env2.py / env3.py, rendered at K times the pixels with raking light, deeper bump and real occlusion."""
import sys,os
K=float(os.environ.get('K','1.6')); SPP=int(os.environ.get('SPP','14'))
import rlib
_p=rlib.pbr
def pbr(tex,scale=1.0,tint=(1,1,1),val=1.0,sat=1.0,bump=1.0,name=None,rough_mul=1.0,box=True,moss=0.0):
    key=name or f'{tex}_{scale}_{tint}_{val}_{sat}_{moss}'; new=key not in rlib.bpy.data.materials
    m=_p(tex,scale,tint,val,sat,bump*1.55,name,rough_mul,box,moss)
    if new and os.environ.get('AO','1')=='1':
        # true occlusion in the grooves and corners
        n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; src=b.inputs['Base Color'].links[0].from_socket
        ao=n.new('ShaderNodeAmbientOcclusion'); ao.samples=3; ao.inputs['Distance'].default_value=.55; mr=n.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.15; mr.inputs[2].default_value=.95; mr.inputs[3].default_value=.34; mr.inputs[4].default_value=1.0; l.new(ao.outputs['AO'],mr.inputs[0])
        x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; l.new(src,x.inputs[6]); l.new(mr.outputs[0],x.inputs[7]); l.new(x.outputs[2],b.inputs['Base Color'])
        for q in n:
            if q.type=='BUMP': q.inputs['Distance'].default_value=.07
        b.inputs['Specular IOR Level'].default_value=.45
    return m
rlib.pbr=pbr
import env,env2,env3
from rlib import *
def lights():
    sun((40,0,-56),(.93,.96,1.0),3.5,.035); sun((58,0,148),(.70,.82,1.0),2.2,.10)   # low key from the left, cold rim from behind
    n=bpy.context.scene.world.node_tree.nodes['Background']; n.inputs[0].default_value=(.52,.62,.86,1); n.inputs[1].default_value=.46
_s=env.shot
def shot(name,c,w,h,ppm,elev=9,yaw=0,samples=18,kuwa=True): return _s(name,c,w,h,int(round(ppm*K)),elev,yaw,SPP,kuwa)
for m in(env,env2,env3): m.__dict__.update(pbr=pbr,shot=shot)
env.lights=lights
def go(L):
    for n in L:
        R=env3.R3 if n in env3.R3 else env2.R2 if n in env2.R2 else env.REG
        try: reset(); bpy.context.scene.render.threads=int(os.environ.get('TH','3')); env._lib.clear(); R[n]()
        except Exception: import traceback; print('FAIL',n,traceback.format_exc()[-600:],flush=True)
if __name__=='__main__':
    a=sys.argv[1:]
    if a==['list']: print(' '.join([n for n in env.REG if n not in('ribbonfence',)]+list(env2.R2)+[n for n in env3.R3 if n!='po_bastien']))
    else: go(a)
