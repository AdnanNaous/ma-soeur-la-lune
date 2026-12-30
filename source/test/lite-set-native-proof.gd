extends SceneTree
## Compare the exact native ArrayMesh geometry/dependencies, not synthetic meshes.
const NAMES := ["attic","castle","crypt","house","inn","mill","under"]
func hash_bytes(data: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish().hex_encode()
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--manifest="):output = arg.trim_prefix("--manifest=")
	if output.is_empty():
		quit(2)
		return
	var rows := {}
	for name_ in NAMES:
		var path := "res://set/"+str(name_)+".res"
		var samples := []
		var loaded: ArrayMesh
		var deps := ResourceLoader.get_dependencies(path)
		for repeat in 3:
			loaded = null
			var begin := Time.get_ticks_usec()
			loaded = ResourceLoader.load(path,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
			samples.append(Time.get_ticks_usec()-begin)
			if loaded == null or loaded.get_surface_count()==0:
				push_error("Missing native mesh "+path)
				quit(1)
				return
			await process_frame
		var surfaces := []
		for i in loaded.get_surface_count():
			var material := loaded.surface_get_material(i)
			surfaces.append({"arrays_sha256":hash_bytes(var_to_bytes(loaded.surface_get_arrays(i))),"primitive":loaded.surface_get_primitive_type(i),"format":loaded.surface_get_format(i),"vertices":loaded.surface_get_array_len(i),"indices":loaded.surface_get_array_index_len(i),"name":loaded.surface_get_name(i),"material":material.resource_path if material != null else ""})
		rows[name_] = {"surfaces":surfaces,"aabb_sha256":hash_bytes(var_to_bytes(loaded.get_aabb())),"dependencies":Array(deps),"read_usec_samples":samples}
		loaded = null
		await process_frame
	var f := FileAccess.open(output,FileAccess.WRITE)
	if not f:
		quit(1)
		return
	f.store_string(JSON.stringify(rows,"  "))
	f.close()
	print("LITE_SET_NATIVE_MESH_CHECKS=",rows.size()," FAILURES=0")
	quit(0)
