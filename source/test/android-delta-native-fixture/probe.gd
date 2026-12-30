extends Node
const SAVE := "user://delta-fixture-save.txt"
const PINS := "user://delta-fixture-pins.json"
const PATCH := "user://delta-fixture.msld"
const TARGET := "user://delta-fixture-target.apk"
func require(ok: bool, why: String) -> bool:
	if not ok:
		print("DELTA_NATIVE_FAIL ",why)
		get_tree().quit(1)
		return false
	return true
func _ready() -> void:
	await get_tree().process_frame
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var identity = AndroidApkIdentity.installed_identity()
	if not require(identity is Dictionary and identity.get("package") == AndroidApkIdentity.PACKAGE and identity.get("version") == version and identity.get("signers") == [AndroidApkIdentity.ACTIVE_CERT], "installed public reflection"): return
	print("DELTA_NATIVE_IDENTITY ",identity)
	if version == "4.2.3":
		if not require(FileAccess.file_exists(SAVE) and FileAccess.get_file_as_string(SAVE) == "preserved", "save missing after actual upgrade"): return
		print("DELTA_NATIVE_INSTALLED_SAVE_OK")
		return
	if not FileAccess.file_exists(SAVE):
		var f := FileAccess.open(SAVE,FileAccess.WRITE)
		f.store_string("preserved")
		f.close()
	print("DELTA_NATIVE_USER_PATH ",ProjectSettings.globalize_path("user://"))
	if not FileAccess.file_exists(PINS):
		print("DELTA_NATIVE_BASE_READY")
		return
	var pins = JSON.parse_string(FileAccess.get_file_as_string(PINS))
	if not require(pins is Dictionary, "pins"): return
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var path = AndroidApkIdentity.invoke(wrapper,activity,"getPackageCodePath")
	if not require(path is String and FileAccess.file_exists(path) and FileAccess.get_sha256(path).to_lower() == pins.base_sha256, "real installed APK readable and exact"): return
	print("DELTA_NATIVE_BASE_HASH_OK")
	var result := ApkDelta.reconstruct(path,PATCH,TARGET,pins.patch_sha256,pins.target_sha256,int(pins.target_bytes))
	if not require(result.get("ok",false), "Godot reconstruct: "+str(result)): return
	var archive := AndroidApkIdentity.verify_archive(TARGET,"4.2.3",139)
	if not require(archive.get("ok",false), "Android archive reflection: "+str(archive)): return
	print("DELTA_NATIVE_RECONSTRUCT_AND_CERT_OK")
	var pm = AndroidApkIdentity.invoke(wrapper,activity,"getPackageManager")
	if not require(AndroidApkIdentity.invoke(wrapper,pm,"canRequestPackageInstalls") == true, "installer permission"): return
	var err := OS.shell_open(ProjectSettings.globalize_path(TARGET))
	if not require(err==OK, "installer handoff "+str(err)): return
	print("DELTA_NATIVE_INSTALLER_OPENED")
