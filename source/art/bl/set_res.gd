extends SceneTree
## A room is cut into pieces five metres wide, all with the same name: what the lens and the lantern do not reach is then not worked out at all.
##   -- recut res://set/house.res ...     does the same to rooms that are installed already
const WIDE := 5.0
static func add(M: Array, arr: Array, name_: String, names: Array) -> void:
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lo := INF
	var hi := -INF
	for v in V:
		lo = minf(lo,v.x)
		hi = maxf(hi,v.x)
	if not name_ in ["room","back"] or hi-lo < WIDE*1.6 or I.size() < 3000:       # pieces that the story moves stay whole
		one(M,arr)
		names.append(name_)
		return
	var n := int(ceilf((hi-lo)/WIDE))
	var part: Array = []
	for i in n:
		part.append(PackedInt32Array())
	for t in range(0,I.size(),3):
		var x := (V[I[t]].x+V[I[t+1]].x+V[I[t+2]].x)/3.0
		var c := clampi(int((x-lo)/(hi-lo)*n),0,n-1)
		part[c].append_array(PackedInt32Array([I[t],I[t+1],I[t+2]]))
	for c in n:
		if part[c].is_empty():
			continue
		var at := {}
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var u2 := PackedVector2Array()
		var i2 := PackedInt32Array()
		for k in part[c]:
			if not at.has(k):
				at[k] = v2.size()
				v2.append(V[k])
				n2.append(arr[Mesh.ARRAY_NORMAL][k])
				u2.append(arr[Mesh.ARRAY_TEX_UV][k])
			i2.append(at[k])
		a[Mesh.ARRAY_VERTEX] = v2
		a[Mesh.ARRAY_NORMAL] = n2
		a[Mesh.ARRAY_TEX_UV] = u2
		a[Mesh.ARRAY_INDEX] = i2
		one(M,a)
		names.append(name_)
static func one(M: Array, a: Array) -> void:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	M.append(m)
static func pack(M: Array, names: Array) -> ArrayMesh:
	## the file: an empty mesh that carries its pieces, each ready for the graphics chip as it is, and how large all of them are together
	var c := ArrayMesh.new()
	var b: AABB = M[0].get_aabb()
	for m in M:
		b = b.merge(m.get_aabb())
	c.set_meta("pieces",M)
	c.set_meta("parts",names)
	c.set_meta("box",b)
	return c
static func recut(p: String) -> void:
	var O: ArrayMesh = load(p)
	var old: Array = O.get_meta("parts")
	if O.has_meta("pieces"):
		return
	var L: Array = []
	var names: Array = []
	for i in O.get_surface_count():
		add(L,O.surface_get_arrays(i),old[i],names)
	var M := pack(L,names)
	for k in O.get_meta_list():
		if k != "parts":
			M.set_meta(k,O.get_meta(k))
	print("cut ",p," ",O.get_surface_count()," -> ",L.size()," ",names," ",ResourceSaver.save(M,p,ResourceSaver.FLAG_COMPRESS))
## godot --headless --path project --script source/art/bl/set_res.gd -- house.bin res://set/house.res house.json     the model of a room, in the form the game loads. Called by put_set.py
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "recut":
		for i in range(1,a.size()):
			recut(a[i])
		quit()
		return
	var f := FileAccess.open(a[0],FileAccess.READ)
	var H: Array = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var L: Array = []
	var names: Array = []
	for q in H:
		var n := int(q.v)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(q.i)*4).to_int32_array()
		add(L,arr,q.name,names)
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	var M := pack(L,names)
	M.set_meta("stamp",J.stamp)
	M.set_meta("size",int(J.size))
	M.set_meta("pics",J.pics)
	M.set_meta("probe",J.probe)
	print("saved ",ResourceSaver.save(M,a[1],ResourceSaver.FLAG_COMPRESS)," ",names)
	quit()
