from rlib import *
reset()
for a in sorted(os.listdir('ph')):
    if a in('fir_tree_01','pine_tree_01','jacaranda_tree','tree_small_02','island_tree_02'): continue
    e=gltf(a); bpy.context.view_layer.update(); L=[]
    for n in e['meshes']:
        o=bpy.data.objects[n]; L.append((n[:26],[round(x,2) for x in o.dimensions],len(o.data.polygons)))
    print(a,len(L),L[:7])
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
