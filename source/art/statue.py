from cast2 import *
for who,fn in (('margaux',lambda m,a:margaux2(m,a,'white')),('elodie',elodie2)):
    s=reset(); m,a=load_body(); a.animation_data_clear(); a.rotation_mode='XYZ'; F=fn(m,a); act='Idle_Lantern_Loop'; fs=[12]*4; mo=Motion(a,act,fs,True); setact2(a,act,12,1.1,0); F.update(mo,0,dict(drag=0,wave=0)); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); V=[];Fc=[]
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        e=o.evaluated_get(dg); me=e.to_mesh(); n=len(V); mw=e.matrix_world; V+=[tuple(mw@v.co) for v in me.vertices]; Fc+=[tuple(n+i for i in p.vertices) for p in me.polygons]; e.to_mesh_clear()
    z=min(v[2] for v in V); V=[(x,y,q-z) for x,y,q in V]; j=mesh('st',V,Fc,None,True)
    for o in list(bpy.data.objects):
        if o is not j: bpy.data.objects.remove(o)
    d=j.modifiers.new('d','DECIMATE'); d.ratio=min(1,14000/len(Fc)); bpy.context.view_layer.objects.active=j; j.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); j.data.polygons.foreach_set('use_smooth',[True]*len(j.data.polygons)); print(who,len(Fc),len(j.data.polygons))
    bpy.ops.export_scene.gltf(filepath=f'/home/user/ma-soeur-la-lune/project/m3/statue_{who}.glb',use_selection=True,export_materials='NONE',export_animations=False)
