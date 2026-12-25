import bpy,sys
for f in ['UAL1_Standard','UAL2_Standard','Mannequin_F']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath='q/%s.glb'%f)
    print('==',f)
    for o in bpy.data.objects: print(o.name,o.type,[round(x,2) for x in o.dimensions], len(o.data.polygons) if o.type=='MESH' else '', [m.name for m in o.data.materials] if o.type=='MESH' else '')
    print([ (a.name,int(a.frame_range[1])) for a in bpy.data.actions])
    for o in bpy.data.objects:
        if o.type=='ARMATURE': print([b.name for b in o.data.bones])
