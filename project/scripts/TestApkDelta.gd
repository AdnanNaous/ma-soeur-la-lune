extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://delta.json"))
	var fixture := "res://old.apk"
	var patch := "res://delta.msld"
	var result_path := "user://rebuilt.apk"
	for n in ["rebuilt.apk","rebuilt.apk.partial","corrupt.msld","bad.apk","bad.apk.partial"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+n))
	check(ApkDelta.hash_base(fixture)==str(meta.base_sha256),"streaming base digest matches exact fixture")
	check(ApkDelta.base_size(fixture)==int(meta.base_bytes),"streaming base size")
	check(ApkDelta.hash_base("user://no-such-base.apk").is_empty(),"missing base hash rejected")
	check(ApkDelta.base_size("user://no-such-base.apk")==-1,"missing base size rejected")
	var r := ApkDelta.reconstruct(fixture,patch,result_path,str(meta.patch_sha256),str(meta.target_sha256),int(meta.target_bytes))
	check(r.ok,"cross-language exact reconstruction")
	check(FileAccess.get_sha256(result_path) == str(meta.target_sha256),"new APK SHA exact")
	check(FileAccess.get_file_as_bytes(result_path)==FileAccess.get_file_as_bytes("res://new.apk"),"every byte identical")
	check(not ApkDelta.reconstruct(fixture,patch,result_path,str(meta.patch_sha256),str(meta.target_sha256),int(meta.target_bytes)).ok,"refuse overwrite")
	check(not ApkDelta.reconstruct("res://new.apk",patch,"user://bad.apk",str(meta.patch_sha256),str(meta.target_sha256),int(meta.target_bytes)).ok,"reject wrong base")
	check(not ApkDelta.reconstruct(fixture,patch,"user://bad.apk","a".repeat(64),str(meta.target_sha256),int(meta.target_bytes)).ok,"reject wrong patch digest")
	check(not ApkDelta.reconstruct(fixture,patch,"user://bad.apk",str(meta.patch_sha256),"b".repeat(64),int(meta.target_bytes)).ok,"reject wrong target digest")
	check(not ApkDelta.reconstruct(fixture,patch,"user://bad.apk",str(meta.patch_sha256),str(meta.target_sha256),int(meta.target_bytes)+1).ok,"reject wrong size")
	var bytes := FileAccess.get_file_as_bytes(patch)
	bytes.append(0)
	var f := FileAccess.open("user://corrupt.msld",FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	check(not ApkDelta.reconstruct(fixture,"user://corrupt.msld","user://bad.apk",FileAccess.get_sha256("user://corrupt.msld"),str(meta.target_sha256),int(meta.target_bytes)).ok,"reject trailing bytes even if patch hash matches")
	check(not FileAccess.file_exists("user://bad.apk") and not FileAccess.file_exists("user://bad.apk.partial"),"failure has no partial APK")
	print("APK_DELTA_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
