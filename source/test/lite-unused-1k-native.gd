extends SceneTree
## Native dependency and UID closure over actual imported source.
const EXT := ["tscn","tres","scn","res","gltf","glb","gd","material","mesh"]
func _initialize() -> void:
	call_deferred("run")
func roots_at(path: String, out: Array[String]) -> void:
	for file in DirAccess.get_files_at(path):
		if file.get_extension().to_lower() in EXT:
			out.append(path.path_join(file))
	for dir in DirAccess.get_directories_at(path):
		if not dir.begins_with("."):
			roots_at(path.path_join(dir),out)
func fail(message: String) -> void:
	push_error(message)
	quit(1)
func run() -> void:
	var input := ""
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--static="):input=arg.trim_prefix("--static=")
		if arg.begins_with("--native="):output=arg.trim_prefix("--native=")
	var document = JSON.parse_string(FileAccess.get_file_as_string(input))
	if not document is Dictionary or document.entries.size()!=25 or output.is_empty():
		fail("missing static alternate proof")
		return
	var needles: Array[String] = []
	var uids: Array[String] = []
	for row in document.entries:
		var src := "res://"+str(row.source)
		var uid := str(row.uid)
		if not ResourceLoader.exists(src) or ResourceUID.get_id_path(ResourceUID.text_to_id(uid))!=src:
			fail("native alternate UID mismatch "+src)
			return
		needles.append(src)
		needles.append(src.get_file())
		needles.append("res://"+str(row.cache).trim_prefix("assets/"))
		needles.append(uid)
		uids.append(uid)
	var roots: Array[String] = []
	roots_at("res://",roots)
	roots_at("res://.godot/imported",roots)
	var unique := {}
	for path in roots:
		if ResourceLoader.exists(path):unique[path]=true
	var pending: Array = unique.keys()
	var root_count := pending.size()
	var visited := {}
	var dependency_count := 0
	while not pending.is_empty():
		var path: String = pending.pop_back()
		if visited.has(path):continue
		visited[path]=true
		for dependency in ResourceLoader.get_dependencies(path):
			dependency_count+=1
			for needle in needles:
				if needle in dependency:
					fail("native alternate dependency "+path+" -> "+dependency)
					return
			var chosen := ""
			var u := ""
			for part in dependency.split("::"):
				if part.begins_with("res://"): chosen=part
				elif part.begins_with("uid://"):u=part
			if not u.is_empty():
				var resolved := ResourceUID.get_id_path(ResourceUID.text_to_id(u))
				if not resolved.is_empty():
					for needle in needles:
						if needle in resolved:
							fail("native alternate UID reference "+path+" -> "+resolved)
							return
					if chosen.is_empty():chosen=resolved
			if chosen.is_empty() and not u.is_empty():
				fail("unresolved native dependency UID "+u)
				return
			if not chosen.is_empty():
				if not ResourceLoader.exists(chosen):
					fail("unresolved native dependency "+chosen)
					return
				if not visited.has(chosen):
					pending.append(chosen)
	if root_count<20 or dependency_count<20:
		fail("native dependency closure incomplete")
		return
	var loaded_models := 0
	for row in document.gltf_models:
		var model := ResourceLoader.load("res://"+str(row.path),"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if model == null or model.get_state().get_node_count()<=0:
			fail("native model dependency load failed "+str(row.path))
			return
		loaded_models+=1
		model=null
		await process_frame
	if loaded_models!=7:
		fail("missing native glTF models")
		return
	uids.sort()
	var out := FileAccess.open(output,FileAccess.WRITE)
	if not out:
		fail("cannot write native proof")
		return
	out.store_string(JSON.stringify({"format":1,"static_sha256":FileAccess.get_sha256(input),"candidate_count":25,"candidate_uids":uids,"root_count":root_count,"visited_count":visited.size(),"dependency_count":dependency_count,"loaded_models":loaded_models,"native_references":0},"  "))
	out.close()
	print("LITE_UNUSED_NATIVE_CHECKS=25 DEPENDENCIES=",dependency_count," MODELS=7 FAILURES=0")
	quit(0)
