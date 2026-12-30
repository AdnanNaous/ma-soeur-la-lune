class_name AndroidDeltaDownload extends Node
## Edition-aware incremental APK handoff, enabled only in a deliberately device-tested build.
## The browser full-download route remains independent and always needs consent.
signal changed
const DIR := "user://apk_update"
const PATCH := DIR+"/download.msld"
const APK := DIR+"/verified.apk"
const RECEIPT := DIR+"/verified.json"
const PACKAGE := "com.vc351.masoeurlalune"
const RESERVE := 67108864
const STALL_MS := 60000
const STATUS_TEXTS := ["Allow installation from this app in Android settings, then retry Install.", "Android installer could not open. Retry or choose the official full update.", "Android package identity could not be verified. You may choose the official full update.", "Could not retain verified update metadata.", "Installed APK cannot be read. You may choose the full download.", "Not enough free storage for delta and Android installation. Free storage or keep playing.", "Patch cancelled. No full APK download started.", "Patch does not match this installed APK or could not be reconstructed.", "Patch download incomplete. Retry or choose the full download.", "Patch download interrupted. Retry or choose the full download.", "Patch request could not start.", "Update bytes verified. Android package identity will be checked before installation.", "Update folder unavailable.", "Verified APK changed. Retry the patch.", "Verifying and rebuilding the signed APK.", "Verifying the retained update.", "Checking the installed APK before downloading the patch.", "The installed APK does not match this patch. No data was downloaded."]
var state := "idle"
var detail := ""
var can_retry := true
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
	if eligible(): startup_cleanup()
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
	return path if f != null and f.get_length()>0 and f.get_length()<=ApkDelta.LIMIT else ""
func cleanup(retain_verified := false) -> void:
	for path in [PATCH,APK+".partial",RECEIPT+".tmp",APK,RECEIPT]:
		if path in [APK,RECEIPT] and retain_verified: continue
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
static func receipt_matches_installed(receipt: Variant, installed: Variant) -> bool:
	return receipt is Dictionary and installed is Dictionary and installed.get("package") == PACKAGE and installed.get("multiple") == false and installed.get("signers") == [AndroidApkIdentity.ACTIVE_CERT] and AndroidApkIdentity.valid_code(receipt.get("target_code")) and receipt.get("target_code") == installed.get("code") and receipt.get("target_version") == installed.get("version")
static func receipt_matches_delta(receipt: Variant, delta: Dictionary) -> bool:
	if not receipt is Dictionary or not UpdateCheck.valid_edition(str(receipt.get("edition",""))) or not RegEx.create_from_string("^[0-9a-f]{64}$").search(str(receipt.get("base_digest",""))): return false
	for key in ["edition","base_digest","target_code","target_version","target_digest","target_bytes"]:
		if receipt.get(key) != delta.get(key): return false
	return true
func read_receipt() -> Variant:
	var f := FileAccess.open(RECEIPT,FileAccess.READ)
	if f == null or f.get_length() > 8192: return null
	var receipt = JSON.parse_string(f.get_as_text())
	if not receipt is Dictionary: return null
	for key in ["target_code","target_bytes"]:
		var n = receipt.get(key)
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<=0 or n>ApkDelta.LIMIT: return null
		receipt[key] = int(n)
	return receipt
func startup_cleanup() -> void:
	# On Android the app process stops for installation. On next launch,
	# incomplete files can be discarded. A pending verified package remains
	# until an exact pinned installed-version match or explicit cancel/retry.
	for path in [PATCH,APK+".partial",RECEIPT+".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var receipt = read_receipt()
	if receipt == null or not FileAccess.file_exists(APK) or receipt_matches_installed(receipt,AndroidApkIdentity.installed_identity()):
		cleanup()
func write_receipt() -> bool:
	var value := {}
	for key in ["edition","base_digest","target_code","target_version","target_digest","target_bytes"]:
		value[key] = candidate.get(key)
	var f := FileAccess.open(RECEIPT+".tmp",FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(value))
	f.flush()
	f.close()
	if FileAccess.file_exists(RECEIPT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECEIPT))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(RECEIPT+".tmp"),ProjectSettings.globalize_path(RECEIPT)) == OK
func verify_cached(meta: Dictionary) -> void:
	var f := FileAccess.open(APK,FileAccess.READ)
	var ok := f != null and f.get_length() == int(meta.target_bytes)
	if f != null: f.close()
	if ok: ok = FileAccess.get_sha256(APK).to_lower() == str(meta.target_digest).trim_prefix("sha256:")
	mx.lock()
	worker_result = {"ok":ok}
	mx.unlock()
static func source_identity_ok(info: Variant,old: String,target_code: int) -> bool:
	return info is Dictionary and AndroidApkIdentity.valid_code(info.get("code")) and AndroidApkIdentity.valid_code(target_code) and target_code > int(info.code) and info.get("package") == PACKAGE and info.get("version") == old and info.get("multiple") == false and info.get("signers") == [AndroidApkIdentity.ACTIVE_CERT]

func verify_base(meta: Dictionary) -> void:
	var actual := FileAccess.get_sha256(str(meta.base_path)).to_lower()
	mx.lock()
	worker_result = {"ok":not actual.is_empty() and actual == str(meta.base_digest)}
	mx.unlock()

func clear_notice() -> void:
	# Only reset a settled notice, never an active transfer or verified file.
	if state in ["idle","failed"]:
		state = "idle"
		detail = ""
		candidate.clear()
		can_retry = true
		downloaded = 0

func start(delta: Dictionary) -> bool:
	# Caller must obtain explicit download consent and pass metadata validated
	# by UpdateCheck.inspect_delta, not arbitrary input or URL.
	if not eligible() or state in ["validating","downloading","reconstructing"]: return false
	var old := str(delta.get("base_version",""))
	var new := str(delta.get("target_version",""))
	var target_code = delta.get("target_code")
	if not AndroidApkIdentity.valid_code(target_code): return false
	var kind := str(delta.get("edition",""))
	var base_digest := str(delta.get("base_digest",""))
	var expected_url := UpdateCheck.patch_url(old,new,kind,target_code,base_digest)
	if kind != UpdateCheck.installed_edition() or expected_url.is_empty() or delta.get("url")!=expected_url or not str(delta.get("digest","")).begins_with("sha256:") or not ApkDelta.sha_valid(str(delta.digest).trim_prefix("sha256:")) or not str(delta.get("target_digest","")).begins_with("sha256:") or not ApkDelta.sha_valid(str(delta.target_digest).trim_prefix("sha256:")):
		return false
	var patch_bytes := int(delta.get("bytes",0))
	var target_bytes := int(delta.get("target_bytes",0))
	if target_bytes <= 0 or target_bytes > ApkDelta.LIMIT or patch_bytes < ApkDelta.HEADER_SIZE or patch_bytes*5 >= target_bytes*4:
		return false
	if not source_identity_ok(AndroidApkIdentity.installed_identity(),old,target_code):
		fail("Android package identity could not be verified. You may choose the official full update.",false)
		return false
	var base := base_path()
	if base.is_empty():
		fail("Installed APK cannot be read. You may choose the full download.",false)
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var folder := DirAccess.open(DIR)
	if folder == null:
		fail("Update folder unavailable.")
		return false
	# A player explicitly retried the same authenticated patch. If a
	# verified file was retained after installer denial or closing the app,
	# rehash it off-thread instead of spending data downloading again.
	if FileAccess.file_exists(APK) and receipt_matches_delta(read_receipt(),delta):
		candidate = delta.duplicate(true)
		state = "reconstructing"
		detail = "Verifying the retained update."
		changed.emit()
		set_process(true)
		task = WorkerThreadPool.add_task(verify_cached.bind(candidate.duplicate(true)))
		return true
	cleanup()
	if folder.get_space_left() < required_space(patch_bytes,target_bytes):
		fail("Not enough free storage for delta and Android installation. Free storage or keep playing.")
		return false
	candidate = delta.duplicate(true)
	candidate["base_path"] = base
	candidate["url"] = expected_url
	state = "validating"
	detail = "Checking the installed APK before downloading the patch."
	changed.emit()
	set_process(true)
	task = WorkerThreadPool.add_task(verify_base.bind(candidate.duplicate(true)))
	return true

func begin_download() -> bool:
	request.download_file = PATCH
	request.body_size_limit = int(candidate.bytes)
	downloaded = 0
	last_progress = Time.get_ticks_msec()
	state = "downloading"
	detail = ""
	changed.emit()
	set_process(true)
	var error := request.request(str(candidate.url),PackedStringArray(["User-Agent: MaSoeurLaLune-Delta"]),HTTPClient.METHOD_GET)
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
func fail(reason: String,retry_allowed := true) -> void:
	cleanup()
	state = "failed"
	can_retry = retry_allowed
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
	elif state in ["validating","reconstructing"] and task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		mx.lock()
		var result := worker_result.duplicate()
		mx.unlock()
		if state == "validating":
			if not result.get("ok",false):
				fail("The installed APK does not match this patch. No data was downloaded.",false)
				return
			begin_download()
			return
		if not result.get("ok",false):
			fail("Patch does not match this installed APK or could not be reconstructed.")
			return
		cleanup(true)
		if not write_receipt():
			fail("Could not retain verified update metadata.")
			return
		state = "ready"
		detail = "Update bytes verified. Android package identity will be checked before installation."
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
	# Fail closed on inaccessible Java bridge, wrong package/versionCode,
	# wrong active certificate or multiple signers. No handoff in any failure.
	var identity := AndroidApkIdentity.verify_archive(APK,str(candidate.get("target_version","")),int(candidate.get("target_code",0)))
	if not identity.get("ok",false):
		fail("Android package identity could not be verified. You may choose the official full update.")
		return ERR_UNAUTHORIZED
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var pm = AndroidApkIdentity.invoke(wrapper,activity,"getPackageManager")
	if not AndroidApkIdentity.java_true(AndroidApkIdentity.invoke(wrapper,pm,"canRequestPackageInstalls")):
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

