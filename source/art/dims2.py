from rlib import *
reset()
for a in 'GothicBed_01 vintage_grandfather_clock_01 GothicCabinet_01 wooden_bookshelf_worn WoodenTable_01 WoodenTable_02 WoodenChair_01 painted_wooden_chair_01 dining_chair_02 brass_goblets wooden_candlestick Chandelier_01 hanging_picture_frame_01 hanging_picture_frame_02 fancy_picture_frame_01 fancy_picture_frame_02 book_encyclopedia_set_01 decorative_book_set_01 brass_candleholders'.split():
    try: e=gltf(a)
    except Exception as x: print(a,'ERR',x); continue
    bpy.context.view_layer.update(); L=[]
    for n in e['meshes']:
        o=bpy.data.objects[n]; L.append((n[-18:],[round(x,2) for x in o.dimensions]))
    print(a,len(L),L[:6])
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
