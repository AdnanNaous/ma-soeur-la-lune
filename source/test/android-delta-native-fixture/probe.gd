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
# Diagnostic only; the original require below independently enforces the production path.
func diag_value(label: String, value: Variant) -> void:
	var detail := type_string(typeof(value))
	if value is String or value is int or value is bool:
		detail += " " + str(value)
	elif value is Array or value is PackedByteArray:
		detail += " size=" + str(value.size())
	elif value is Object:
		detail += " " + value.get_class()
	print("DELTA_NATIVE_DIAG ", label, " = ", detail)
func diag_call(wrapper: Variant, obj: Variant, method: String, args: Array = []) -> Variant:
	var valid: bool = obj is Object and obj.has_method("has_java_method") and obj.has_java_method(method)
	print("DELTA_NATIVE_DIAG method ", method, " available=", valid)
	if not valid:
		return null
	var value = obj.callv(method, args)
	var exc = wrapper.get_exception()
	diag_value(method, value)
	diag_value(method + " exception", exc)
	return null if exc != null else value
func diag_field(wrapper: Variant, info: Variant, field_name: String) -> Variant:
	var klass = diag_call(wrapper,info,"getClass")
	var field = diag_call(wrapper,klass,"getField",[field_name])
	var value = diag_call(wrapper,field,"get",[info])
	diag_value(field_name,value)
	return value
func diagnose_identity() -> void:
	print("DELTA_NATIVE_DIAG android=", OS.has_feature("android"), " runtime=", Engine.has_singleton("AndroidRuntime"), " wrapper=", Engine.has_singleton("JavaClassWrapper"))
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		return
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	diag_value("activity",activity)
	var pm = diag_call(wrapper,activity,"getPackageManager")
	var info = diag_call(wrapper,pm,"getPackageInfo",[AndroidApkIdentity.PACKAGE,AndroidApkIdentity.GET_SIGNING_CERTIFICATES])
	var package = diag_field(wrapper,info,"packageName")
	var version_ = diag_field(wrapper,info,"versionName")
	var code = diag_call(wrapper,info,"getLongVersionCode")
	var signing = diag_field(wrapper,info,"signingInfo")
	var multiple = diag_call(wrapper,signing,"hasMultipleSigners")
	var signers = diag_call(wrapper,signing,"getApkContentsSigners")
	if signers is Array and signers.size() == 1:
		var bytes = diag_call(wrapper,signers[0],"toByteArray")
		if bytes is PackedByteArray:
			print("DELTA_NATIVE_DIAG active signer expected-match=", AndroidApkIdentity.certificate_sha(bytes) == AndroidApkIdentity.ACTIVE_CERT)
	diag_value("installed_identity",AndroidApkIdentity.installed_identity())
func _ready() -> void:
	await get_tree().process_frame
	var version := str(ProjectSettings.get_setting("application/config/version"))
	diagnose_identity()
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
	diag_value("base path raw",path)
	var path_text := AndroidApkIdentity.java_text(wrapper,path)
	print("DELTA_NATIVE_DIAG base path normalized=",path_text)
	print("DELTA_NATIVE_DIAG Godot base exists=",FileAccess.file_exists(path_text))
	var f := FileAccess.open(path_text,FileAccess.READ)
	print("DELTA_NATIVE_DIAG Godot base open=",f != null," error=",FileAccess.get_open_error()," length=",f.get_length() if f != null else -1)
	if f != null: f.close()
	var godot_sha := FileAccess.get_sha256(path_text).to_lower()
	print("DELTA_NATIVE_DIAG Godot base sha=",godot_sha," expected=",pins.base_sha256," target_bytes=",pins.target_bytes," base_bytes=",pins.base_bytes)
	var java_file_class = wrapper.wrap("java.io.File")
	var java_file = java_file_class.File(path_text)
	diag_call(wrapper,java_file,"exists")
	diag_call(wrapper,java_file,"canRead")
	diag_call(wrapper,java_file,"length")
	if not require(path is String and FileAccess.file_exists(path) and godot_sha == pins.base_sha256, "real installed APK readable and exact"): return
	print("DELTA_NATIVE_BASE_HASH_OK")
	var result := ApkDelta.reconstruct(path,PATCH,TARGET,pins.patch_sha256,pins.target_sha256,int(pins.target_bytes))
	if not require(result.get("ok",false), "Godot reconstruct: "+str(result)): return
	var archive := AndroidApkIdentity.verify_archive(TARGET,"4.2.3",139)
	if not require(archive.get("ok",false), "Android archive reflection: "+str(archive)): return
	print("DELTA_NATIVE_RECONSTRUCT_AND_CERT_OK")
	var pm = AndroidApkIdentity.invoke(wrapper,activity,"getPackageManager")
	if not require(AndroidApkIdentity.java_true(AndroidApkIdentity.invoke(wrapper,pm,"canRequestPackageInstalls")), "installer permission"): return
	print("DELTA_NATIVE_INSTALL_PERMISSION_OK")
	var err := OS.shell_open(ProjectSettings.globalize_path(TARGET))
	if not require(err==OK, "installer handoff "+str(err)): return
	print("DELTA_NATIVE_INSTALLER_OPENED")
