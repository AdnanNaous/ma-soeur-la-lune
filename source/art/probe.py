import env,collections
from env import *
import rlib; rlib.reset()
o=lib('Chandelier_01')[0]; me=o.data
print('mats',[m.name for m in me.materials]); 
# islands
import bmesh
bm=bmesh.new(); bm.from_mesh(me); seen=set(); I=[]
for v in bm.verts:
    if v in seen: continue
    st=[v]; seen.add(v); c=[]
    while st:
        a=st.pop(); c.append(a)
        for e in a.link_edges:
            b=e.other_vert(a)
            if b not in seen: seen.add(b); st.append(b)
    I.append(c)
print('chand top',max(v.co.z for v in me.vertices))
for c in sorted(I,key=lambda c:-len(c))[:26]:
    zs=[v.co.z for v in c]; xs=[v.co.x for v in c]; ys=[v.co.y for v in c]; mi=collections.Counter(f.material_index for v in c for f in v.link_faces).most_common(1)
    print(len(c),'x%.2f..%.2f y%.2f..%.2f z%.2f..%.2f'%(min(xs),max(xs),min(ys),max(ys),min(zs),max(zs)),mi)
b=lib('wooden_bookshelf_worn')[0]; h=collections.Counter()
for p in b.data.polygons:
    if p.normal.z>.9: h[round(p.center.z,3)]+=p.area
print('shelf',[(z,round(a,3)) for z,a in sorted(h.items()) if a>.05], [m.name for m in b.data.materials])
bk=lib('book_encyclopedia_set_01')
for q in bk[:4]: zs=[v.co.z for v in q.data.vertices]; print(q.name,q.dimensions[:],min(zs),[m.name for m in q.data.materials])
