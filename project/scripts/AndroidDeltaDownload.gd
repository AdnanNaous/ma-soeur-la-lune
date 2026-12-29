class_name AndroidDeltaDownload extends Node
## A staged native handoff: only enabled in a deliberately device-tested build.
## The browser full-download route remains independent and always needs consent.
signal changed
const DIR := "user://apk_update"
const PATCH := DIR+"/download.msld"
const APK := DIR+"/verified.apk"
const PACKAGE := "com.vc351.masoeurlalune"
const RESERVE := 67108864
const STALL_MS := 60000
var state := "idle"
var detail := ""
var request: HTTPRequest
var candidate: Dictionary = {}
var downloaded := 0
var last_progress := 0
var task := -1
var mx := Mutex.new()
var worker_result: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	request = HTTPRequest.new()
	request.use_threads = true
	request.max_redirects = 3
	request.timeout = 0
	add_child(request)
	request.request_completed.connect(completed)
	set_process(false)
func eligible() -> bool:
	# Do not expose an untested updater in normal releases or preview APKs.
	return OS.has_feature("android") and OS.has_feature("android_delta_enabled") and not OS.has_feature("mobile_preview")
static func required_space(delta_bytes: int, target_bytes: int) -> int:
	# Reconstructed APK plus conservative installer staging copy and reserve.
	return delta_bytes+2*target_bytes+RESERVE
func base_path() -> String:
	if not eligible() or not Engine.has_singleton("AndroidRuntime"): return ""
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null or not activity.has_java_method("getPackageCodePath") or not activity.has_java_method("getPackageName"): return ""
	if str(activity.getPackageName()) != PACKAGE: return ""
	var path := str(activity.getPackageCodePath())
	var f := FileAccess.open(path,FileAccess.READ)
	return path if f != null and f.get_length()>0 else ""
func cleanup(retain_verified := false) -> void:
	for path in [PATCH,APK+".partial",APK]:
		if path == APK and retain_verified: continue
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func start(delta: Dictionary) -> bool:
	# Caller must obtain explicit download consent and pass metadata validated
	# by UpdateCheck.inspect_delta, not arbitrary input or URL.
	if not eligible() or state in ["downloading","reconstructing"]: return false
	var old := str(delta.get("base_version",""))
	var new := str(delta.get("target_version",""))
	var expected_url := UpdateCheck.DOWNLOAD_BASE+UpdateCheck.TAG_PREFIX+new+"/"+UpdateCheck.DELTA_PREFIX+old+".msld"
	if UpdateCheck.compare_versions(new,old)!=1 or delta.get("url")!=expected_url or not str(delta.get("digest","")).begins_with("sha256:") or not ApkDelta.sha_valid(str(delta.digest).trim_prefix("sha256:")) or not str(delta.get("target_digest","")).begins_with("sha256:") or not ApkDelta.sha_valid(str(delta.target_digest).trim_prefix("sha256:")):
		return false
	var patch_bytes := int(delta.get("bytes",0))
	var target_bytes := int(delta.get("target_bytes",0))
	if target_bytes <= 0 or target_bytes > ApkDelta.LIMIT or patch_bytes < ApkDelta.HEADER_SIZE or patch_bytes*5 >= target_bytes*4:
		return false
	var base := base_path()
	if base.is_empty():
		fail("Installed APK cannot be read. You may choose the full download.")
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var folder := DirAccess.open(DIR)
	if folder == null:
		fail("Update folder unavailable.")
		return false
	cleanup()
	if folder.get_space_left() < required_space(patch_bytes,target_bytes):
		fail("Not enough free storage for delta and Android installation. Free storage or keep playing.")
		return false
	candidate = delta.duplicate(true)
	candidate["base_path"] = base
	request.download_file = PATCH
	request.body_size_limit = patch_bytes
	downloaded = 0
	last_progress = Time.get_ticks_msec()
	state = "downloading"
	detail = ""
	changed.emit()
	set_process(true)
	var error := request.request(expected_url,PackedStringArray(["User-Agent: MaSoeurLaLune-Delta"]),HTTPClient.METHOD_GET)
	if error != OK:
		fail("Patch request could not start.")
		return false
	return true
func cancel() -> void:
	if state not in ["downloading","ready"]: return
	if state == "downloading": request.cancel_request()
	cleanup()
	state = "idle"
	detail = "Patch cancelled. No full APK download started."
	set_process(false)
	changed.emit()
func fail(reason: String) -> void:
	cleanup()
	state = "failed"
	detail = reason
	set_process(false)
	changed.emit()
func _process(_dt: float) -> void:
	if state == "downloading":
		var now := Time.get_ticks_msec()
		var current := request.get_downloaded_bytes()
		if current != downloaded:
			downloaded = current
			last_progress = now
			changed.emit()
		elif now-last_progress >= STALL_MS:
			request.cancel_request()
			fail("Patch download interrupted. Retry or choose the full download.")
	elif state == "reconstructing" and task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		mx.lock()
		var result := worker_result.duplicate()
		mx.unlock()
		if not result.get("ok",false):
			fail("Patch does not match this installed APK or could not be reconstructed.")
			return
		cleanup(true)
		state = "ready"
		detail = "Update verified. Android will ask before installation."
		set_process(false)
		changed.emit()
func completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if state != "downloading": return
	var f := FileAccess.open(PATCH,FileAccess.READ)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or f == null or f.get_length() != int(candidate.bytes):
		fail("Patch download incomplete. Retry or choose the full download.")
		return
	f.close()
	state = "reconstructing"
	detail = "Verifying and rebuilding the signed APK."
	changed.emit()
	task = WorkerThreadPool.add_task(rebuild.bind(candidate.duplicate(true)))
func rebuild(meta: Dictionary) -> void:
	var result := ApkDelta.reconstruct(str(meta.base_path),PATCH,APK,str(meta.digest).trim_prefix("sha256:"),str(meta.target_digest).trim_prefix("sha256:"),int(meta.target_bytes))
	mx.lock()
	worker_result = result
	mx.unlock()
func install() -> Error:
	# Only call on a second user confirmation. Godot 4.6.3's Android
	# OS.shell_open uses its existing app-private FileProvider and ACTION_VIEW.
	# Android itself validates signing lineage and shows installation consent.
	if not eligible() or state != "ready" or not FileAccess.file_exists(APK): return ERR_UNAVAILABLE
	# The worker has just verified full SHA256 and writes exclusively to this
	# app-private file. Avoid a second 1GB hash on the render thread; Android
	# will verify the actual APK signature. Check the immutable file length.
	var f := FileAccess.open(APK,FileAccess.READ)
	if f == null or f.get_length() != int(candidate.target_bytes):
		fail("Verified APK changed. Retry the patch.")
		return ERR_INVALID_DATA
	f.close()
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity != null and activity.has_java_method("getPackageManager"):
		var pm = activity.getPackageManager()
		if pm != null and pm.has_java_method("canRequestPackageInstalls") and not pm.canRequestPackageInstalls():
			detail = "Allow installation from this app in Android settings, then retry Install."
			changed.emit()
			return ERR_UNAUTHORIZED
	var err := OS.shell_open(ProjectSettings.globalize_path(APK))
	if err != OK:
		detail = "Android installer could not open. Retry or choose the official full update."
		changed.emit()
	return err
func _exit_tree() -> void:
	if is_instance_valid(request) and state == "downloading":
		request.cancel_request()
		cleanup()
	if task >= 0:
		# Do not delete a partial file while worker may be writing it.
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		cleanup(true)
