extends SceneTree
## godot --headless --path project --script source/art/bl/set_res.gd -- house.bin res://set/house.res house.json     the model of a room, in the form the game loads. Called by put_set.py
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0],FileAccess.READ)
	var H: Array = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var M := ArrayMesh.new()
	var names: Array = []
	for q in H:
		var n := int(q.v)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(q.i)*4).to_int32_array()
		M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		names.append(q.name)
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	M.set_meta("parts",names)
	M.set_meta("stamp",J.stamp)
	M.set_meta("size",int(J.size))
	M.set_meta("pics",J.pics)
	M.set_meta("probe",J.probe)
	print("saved ",ResourceSaver.save(M,a[1],ResourceSaver.FLAG_COMPRESS)," ",names)
	quit()
