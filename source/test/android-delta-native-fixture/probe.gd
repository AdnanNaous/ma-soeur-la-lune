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
func diagnose_stream(path: String, lane: String) -> void:
	print("DELTA_NATIVE_DIAG stream lane=",lane," path_matches=",ApkDelta.installed_base_path()==path)
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var klass = wrapper.wrap("java.io.RandomAccessFile")
	var raf = diag_call(wrapper,klass,"RandomAccessFile",[path,"r"])
	var channel = diag_call(wrapper,raf,"getChannel")
	var buffers = wrapper.wrap("java.nio.ByteBuffer")
	var buffer = diag_call(wrapper,buffers,"allocate",[16])
	var read = diag_call(wrapper,channel,"read",[buffer,0])
	diag_call(wrapper,buffer,"position")
	var bytes = diag_call(wrapper,buffer,"array")
	if bytes is PackedByteArray:
		print("DELTA_NATIVE_DIAG NIO bytes=",bytes.slice(0,4).hex_encode()," lane=",lane)
	# Independent public Java alternative, no raw path or unrestricted read.
	var out_class = wrapper.wrap("java.io.ByteArrayOutputStream")
	var out = diag_call(wrapper,out_class,"ByteArrayOutputStream",[16])
	var channels = wrapper.wrap("java.nio.channels.Channels")
	var dst = diag_call(wrapper,channels,"newChannel",[out])
	var transferred = diag_call(wrapper,channel,"transferTo",[0,16,dst])
	var transferred_bytes = diag_call(wrapper,out,"toByteArray")
	if transferred_bytes is PackedByteArray:
		print("DELTA_NATIVE_DIAG transferTo bytes=",transferred_bytes.slice(0,4).hex_encode()," lane=",lane)
	diag_call(wrapper,dst,"close")
	diag_call(wrapper,out,"close")
	diag_call(wrapper,raf,"close")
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
	var path := ApkDelta.installed_base_path()
	print("DELTA_NATIVE_DIAG installed self base path=",path," size=",ApkDelta.base_size(path))
	if not require(not path.is_empty() and path == AndroidApkIdentity.invoke(wrapper,activity,"getPackageCodePath") and ApkDelta.base_size(path)==int(pins.base_bytes), "installed self APK path and size"): return
	if not require(ApkDelta.open_base("user://delta-fixture-save.txt")==null, "reject arbitrary Android base path"): return
	diagnose_stream(path,"main")
	var worker_result: Array = []
	var task := WorkerThreadPool.add_task(func():
		diagnose_stream(path,"worker")
		var base_sha := ApkDelta.hash_base(path)
		if base_sha != str(pins.base_sha256):
			worker_result.append({"ok":false,"error":"base SHA mismatch","sha256":base_sha})
			return
		print("DELTA_NATIVE_BASE_HASH_OK")
		worker_result.append(ApkDelta.reconstruct(path,PATCH,TARGET,str(pins.patch_sha256),str(pins.target_sha256),int(pins.target_bytes)))
	,false,"native APK stream fixture")
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if not require(worker_result.size()==1 and worker_result[0].get("ok",false), "Godot worker reconstruction: "+str(worker_result)): return
	var archive := AndroidApkIdentity.verify_archive(TARGET,"4.2.3",139)
	if not require(archive.get("ok",false), "Android archive reflection: "+str(archive)): return
	print("DELTA_NATIVE_RECONSTRUCT_AND_CERT_OK")
	var pm = AndroidApkIdentity.invoke(wrapper,activity,"getPackageManager")
	if not require(AndroidApkIdentity.java_true(AndroidApkIdentity.invoke(wrapper,pm,"canRequestPackageInstalls")), "installer permission"): return
	print("DELTA_NATIVE_INSTALL_PERMISSION_OK")
	var err := OS.shell_open(ProjectSettings.globalize_path(TARGET))
	if not require(err==OK, "installer handoff "+str(err)): return
	print("DELTA_NATIVE_INSTALLER_OPENED")
