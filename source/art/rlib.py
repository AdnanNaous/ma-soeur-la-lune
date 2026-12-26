import bpy, math, os, sys, random, mathutils
from mathutils import Vector, Matrix
W=os.environ.get('WORK','/home/claude/work/').rstrip('/')+'/'      # where the Poly Haven models (ph/) and textures (tex/) lie; vol.py fetch fills it
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES'; c=s.cycles
    c.device='CPU'; c.samples=24; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'
    c.max_bounces=4; c.diffuse_bounces=2; c.glossy_bounces=2; c.transparent_max_bounces=24
    c.use_adaptive_sampling=True; c.adaptive_threshold=0.04
    s.render.film_transparent=True; s.render.threads_mode='FIXED'; s.render.threads=2
    s.view_settings.view_transform='Standard'; s.render.use_persistent_data=True
    s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True
    w.node_tree.nodes['Background'].inputs[0].default_value=(0.42,0.5,0.75,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.9
    return s
def sun(rot,col,e,ang=0.15):
    l=bpy.data.lights.new('sun','SUN'); l.color=col; l.energy=e; l.angle=ang
    o=bpy.data.objects.new('sun',l); o.rotation_euler=[math.radians(a) for a in rot]; bpy.context.collection.objects.link(o); return o
def cam(center,w,h,ppm,elev=8,yaw=0,dist=40):
    """orthographic side camera. looks along +Y"""
    s=bpy.context.scene; c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.clip_end=200
    o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o)
    e=math.radians(elev); y=math.radians(yaw)
    d=Vector((math.sin(y)*math.cos(e),-math.cos(y)*math.cos(e),math.sin(e)))
    o.location=Vector(center)+d*dist; o.rotation_euler=(math.radians(90)-e,0,y)
    s.render.resolution_x=int(w*ppm); s.render.resolution_y=int(h*ppm); c.ortho_scale=max(w,h); s.camera=o; return o
def img(name,cs='sRGB'):
    p=W+'tex/'+name+'.jpg'; i=bpy.data.images.load(p,check_existing=True); i.colorspace_settings.name=cs; return i
_m={}
def pbr(tex,scale=1.0,tint=(1,1,1),val=1.0,sat=1.0,bump=1.0,name=None,rough_mul=1.0,box=True,moss=0.0):
    key=name or f'{tex}_{scale}_{tint}_{val}_{sat}_{moss}'
    if key in bpy.data.materials: return bpy.data.materials[key]
    m=bpy.data.materials.new(key); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
    tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3
    l.new(tc.outputs['Object' if box else 'UV'],mp.inputs[0])
    def t(suf,cs):
        x=n.new('ShaderNodeTexImage'); x.image=img(tex+'_'+suf,cs)
        if box: x.projection='BOX'; x.projection_blend=0.25
        l.new(mp.outputs[0],x.inputs[0]); return x
    d=t('d','sRGB'); nr=t('n','Non-Color'); r=t('r','Non-Color')
    h=n.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=sat; h.inputs['Value'].default_value=val
    l.new(d.outputs[0],h.inputs['Color'])
    mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(*tint,1)
    l.new(h.outputs[0],mx.inputs[6]); col=mx.outputs[2]
    if moss>0:
        g=n.new('ShaderNodeNewGeometry'); sx=n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Normal'],sx.inputs[0])
        ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=2.2; ns.inputs['Detail'].default_value=8
        a=n.new('ShaderNodeMath'); a.operation='MULTIPLY_ADD'; l.new(ns.outputs[0],a.inputs[0]); a.inputs[1].default_value=2.2; a.inputs[2].default_value=-1.35+moss
        ad=n.new('ShaderNodeMath'); ad.operation='ADD'; l.new(a.outputs[0],ad.inputs[0]); l.new(sx.outputs[2],ad.inputs[1])
        cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.45; cr.color_ramp.elements[1].position=.8; l.new(ad.outputs[0],cr.inputs[0])
        m2=n.new('ShaderNodeMix'); m2.data_type='RGBA'; l.new(cr.outputs[0],m2.inputs[0]); l.new(col,m2.inputs[6]); m2.inputs[7].default_value=(0.035,0.075,0.055,1)
        n2=n.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=40; m3=n.new('ShaderNodeMix'); m3.data_type='RGBA'; m3.inputs[6].default_value=(0.02,0.05,0.04,1); m3.inputs[7].default_value=(0.07,0.13,0.08,1); l.new(n2.outputs[0],m3.inputs[0]); l.new(m3.outputs[2],m2.inputs[7])
        col=m2.outputs[2]
    l.new(col,b.inputs['Base Color'])
    nm=n.new('ShaderNodeNormalMap'); nm.inputs[0].default_value=bump; l.new(nr.outputs[0],nm.inputs[1])
    if not box: l.new(nm.outputs[0],b.inputs['Normal'])
    else:
        bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=0.6*bump; bp.inputs['Distance'].default_value=0.04
        bw=n.new('ShaderNodeRGBToBW'); l.new(d.outputs[0],bw.inputs[0]); l.new(bw.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
    l.new(r.outputs[0],b.inputs['Roughness']); b.inputs['Specular IOR Level'].default_value=0.3
    return m
def flat(name,col,rough=.7,emit=None,es=1,metal=0,spec=.3):
    if name in bpy.data.materials: return bpy.data.materials[name]
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Specular IOR Level'].default_value=spec
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=es
    return m
def mesh(name,v,f,mat=None,smooth=False,loc=(0,0,0)):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(x) for x in v],[],f); me.update()
    o=bpy.data.objects.new(name,me); o.location=loc; bpy.context.collection.objects.link(o)
    if mat: me.materials.append(mat)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    return o
def box(c,s,mat,rot=(0,0,0),bevel=0.02,name='b'):
    x,y,z=[a/2 for a in s]
    v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    f=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    o=mesh(name,v,f,mat,loc=c); o.rotation_euler=[math.radians(a) for a in rot]
    if bevel: 
        m=o.modifiers.new('b','BEVEL'); m.width=bevel; m.segments=2
    return o
def gltf(a,scale=1.0,loc=(0,0,0),rot=(0,0,0),pick=None):
    """import polyhaven asset; returns empty parent"""
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=W+f'ph/{a}/{a}.gltf')
    new=[o for o in bpy.data.objects if o not in before]
    if pick is not None:
        ms=[o for o in new if o.type=='MESH']; ms.sort(key=lambda o:o.name); keep=ms[pick%len(ms)]
        wm=keep.matrix_world.copy(); 
        for o in new:
            if o is not keep: bpy.data.objects.remove(o)
        keep.parent=None; keep.matrix_world=wm; keep.location=(0,0,0); new=[keep]
    e=bpy.data.objects.new('E_'+a,None); bpy.context.collection.objects.link(e)
    for o in new:
        if o.parent is None: o.parent=e
    e.scale=(scale,)*3; e.location=loc; e.rotation_euler=[math.radians(r) for r in rot]
    e['meshes']=[o.name for o in new if o.type=='MESH']
    return e
def grade_all(val=1,sat=1,tint=(1,1,1)):
    pass
# ---- normal override
def normal_mat():
    m=bpy.data.materials.new('NRM'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; n.clear()
    g=n.new('ShaderNodeNewGeometry'); vt=n.new('ShaderNodeVectorTransform'); vt.vector_type='NORMAL'; vt.convert_from='WORLD'; vt.convert_to='CAMERA'
    l.new(g.outputs['Normal'],vt.inputs[0]); mu=n.new('ShaderNodeVectorMath'); mu.operation='MULTIPLY_ADD'; mu.inputs[1].default_value=(.5,.5,-.5); mu.inputs[2].default_value=(.5,.5,.5); l.new(vt.outputs[0],mu.inputs[0])
    e=n.new('ShaderNodeEmission'); l.new(mu.outputs[0],e.inputs[0]); o=n.new('ShaderNodeOutputMaterial'); l.new(e.outputs[0],o.inputs[0]); return m
def patch_normals():
    """turn every material into camera-space normal emission, preserving bump/normal + alpha"""
    for m in bpy.data.materials:
        if not m.use_nodes or m.name=='NRM': continue
        nt=m.node_tree; n=nt.nodes; l=nt.links
        out=[x for x in n if x.type=='OUTPUT_MATERIAL']
        if not out: continue
        b=[x for x in n if x.type=='BSDF_PRINCIPLED']
        vt=n.new('ShaderNodeVectorTransform'); vt.vector_type='NORMAL'; vt.convert_from='WORLD'; vt.convert_to='CAMERA'
        if b and b[0].inputs['Normal'].is_linked: l.new(b[0].inputs['Normal'].links[0].from_socket,vt.inputs[0])
        else:
            g=n.new('ShaderNodeNewGeometry'); l.new(g.outputs['Normal'],vt.inputs[0])
        mu=n.new('ShaderNodeVectorMath'); mu.operation='MULTIPLY_ADD'; mu.inputs[1].default_value=(.5,.5,-.5); mu.inputs[2].default_value=(.5,.5,.5); l.new(vt.outputs[0],mu.inputs[0])
        e=n.new('ShaderNodeEmission'); l.new(mu.outputs[0],e.inputs[0]); last=e.outputs[0]
        if b and b[0].inputs['Alpha'].is_linked:
            t=n.new('ShaderNodeBsdfTransparent'); mx=n.new('ShaderNodeMixShader'); l.new(b[0].inputs['Alpha'].links[0].from_socket,mx.inputs[0]); l.new(t.outputs[0],mx.inputs[1]); l.new(e.outputs[0],mx.inputs[2]); last=mx.outputs[0]
        l.new(last,out[0].inputs[0])
def render(path):
    s=bpy.context.scene; s.render.filepath=path; bpy.ops.render.render(write_still=True)
def render_pair(path,samples=32):
    s=bpy.context.scene; s.cycles.samples=samples; render(path+'_c.png')
    patch_normals(); s.cycles.use_denoising=False; s.cycles.samples=8; s.view_settings.view_transform='Raw'; s.cycles.max_bounces=1; s.cycles.filter_width=1.0
    render(path+'_n.png')
def std_lights():
    sun((52,0,-38),(0.80,0.88,1.0),3.0,.2)       # moon key from upper-left front
    sun((60,0,150),(0.6,0.75,1.0),2.2,.3)         # back rim
