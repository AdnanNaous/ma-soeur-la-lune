class_name UpdateCheck extends Node
## A read-only release check. Android's browser/package installer handles the actual download and signature/consent.
## This never downloads an APK in the game process or installs anything silently.
signal changed
const API := "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/latest"
const DOWNLOAD_BASE := "https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/"
const TAG_PREFIX := "ma-soeur-la-lune-"
const ASSET := "MaSoeurLaLune.apk"
const DELTA_PREFIX := "MaSoeurLaLune-from-"
const MAX_RESPONSE := 262144
var installed := ""
var state := "idle"
const AUTO_INTERVAL_MS := 600000
const RETRY_INTERVAL_MS := 120000
var last_check_ms := -1
var available := {}
var request: HTTPRequest
var notes: Array[String] = []
var delta_manager: AndroidDeltaDownload
const NOTES_PATH := "res://data/patch_notes.json"
const MAX_NOTES_BYTES := 16384

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	installed = str(ProjectSettings.get_setting("application/config/version",""))
	notes = read_notes(installed)
	request = HTTPRequest.new()
	request.use_threads = true
	request.timeout = 10.0
	request.body_size_limit = MAX_RESPONSE
	request.max_redirects = 0
	add_child(request)
	request.request_completed.connect(finished)
	if OS.has_feature("android") and OS.has_feature("android_delta_enabled") and not OS.has_feature("mobile_preview"):
		delta_manager = AndroidDeltaDownload.new()
		add_child(delta_manager)
		delta_manager.changed.connect(func(): changed.emit())

static func version_parts(text: String) -> PackedInt32Array:
	# Strict stable semver used by this repository's BUILD and CI.
	if text.length() > 23: return PackedInt32Array()
	var pat := RegEx.create_from_string("^(0|[1-9][0-9]{0,5})\\.(0|[1-9][0-9]{0,5})\\.(0|[1-9][0-9]{0,5})$")
	var hit := pat.search(text)
	if not hit: return PackedInt32Array()
	return PackedInt32Array([int(hit.get_string(1)),int(hit.get_string(2)),int(hit.get_string(3))])

static func compare_versions(a: String, b: String) -> int:
	var aa := version_parts(a)
	var bb := version_parts(b)
	if aa.size() != 3 or bb.size() != 3: return -2
	for i in 3:
		if aa[i] < bb[i]: return -1
		if aa[i] > bb[i]: return 1
	return 0

# Bundled notes describe the installed package, not whatever happens to be latest online.
static func inspect_notes(payload: Variant, local_version: String) -> Array[String]:
	var result: Array[String] = []
	if not payload is Dictionary or version_parts(local_version).is_empty(): return result
	if payload.get("version") != local_version: return result
	var items = payload.get("changes")
	if not items is Array or items.is_empty() or items.size() > 8: return result
	for line in items:
		if not line is String or line.strip_edges().is_empty() or line.length() > 180 or line.contains("\n") or line.contains("\r"):
			return []
		result.append(line.strip_edges())
	return result

static func read_notes(local_version: String) -> Array[String]:
	var file := FileAccess.open(NOTES_PATH,FileAccess.READ)
	if not file or file.get_length() > MAX_NOTES_BYTES: return []
	return inspect_notes(JSON.parse_string(file.get_as_text()),local_version)

func has_unseen_notes(seen_version: String) -> bool:
	if notes.is_empty(): return false
	return seen_version.is_empty() or compare_versions(installed,seen_version) == 1

static func inspect_release(payload: Variant, local_version: String) -> Dictionary:
	if not payload is Dictionary or payload.get("draft",true) != false or payload.get("prerelease",true) != false:
		return {"state":"unavailable"}
	var tag = payload.get("tag_name")
	if not tag is String or not tag.begins_with(TAG_PREFIX): return {"state":"unavailable"}
	var version: String = tag.trim_prefix(TAG_PREFIX)
	var order := compare_versions(version,local_version)
	if order == -2: return {"state":"unavailable"}
	var assets = payload.get("assets")
	if not assets is Array: return {"state":"unavailable"}
	var found := {}
	for asset in assets:
		if not asset is Dictionary or asset.get("name") != ASSET: continue
		# Fail closed on an unexpected URL, partial upload, missing digest or malformed metadata.
		if not found.is_empty(): return {"state":"unavailable"}
		var bytes = asset.get("size")
		var digest = asset.get("digest")
		var url: String = DOWNLOAD_BASE+str(tag)+"/"+ASSET
		if asset.get("state") != "uploaded" or asset.get("browser_download_url") != url:
			return {"state":"unavailable"}
		if not (bytes is float or bytes is int) or not is_finite(float(bytes)) or float(bytes) != floorf(float(bytes)) or bytes <= 0 or bytes >= 2147483648:
			return {"state":"unavailable"}
		if not digest is String or not RegEx.create_from_string("^sha256:[0-9a-fA-F]{64}$").search(digest):
			return {"state":"unavailable"}
		found = {"version":version,"bytes":int(bytes),"url":url,"digest":digest.to_lower()}
	if found.is_empty(): return {"state":"unavailable"}
	if order <= 0: return {"state":"current","version":version}
	found["state"] = "available"
	var delta := inspect_delta(assets,local_version,found)
	if not delta.is_empty(): found["delta"] = delta
	return found

# Optional exact-version patch metadata. The installed APK SHA must still
# match the delta's embedded base digest; this is not an install authorization.
static func inspect_delta(assets: Array, local_version: String, target: Dictionary) -> Dictionary:
	if version_parts(local_version).is_empty() or compare_versions(str(target.get("version","")),local_version) != 1:
		return {}
	# Target versionCode is encoded into the uniquely named official asset;
	# release tooling derives it from aapt on the already-verified exact APK.
	var pattern := RegEx.create_from_string("^"+DELTA_PREFIX+local_version.replace(".","\\.")+"-vc([1-9][0-9]{0,9})\\.msld$")
	var found := {}
	for entry in assets:
		if not entry is Dictionary or not entry.get("name") is String:
			continue
		var name: String = entry.name
		var hit := pattern.search(name)
		if hit == null: continue
		var target_code := int(hit.get_string(1))
		if not AndroidApkIdentity.valid_code(target_code): return {}
		var url := DOWNLOAD_BASE+TAG_PREFIX+str(target.version)+"/"+name
		if not found.is_empty():
			return {}
		var size = entry.get("size")
		var digest = entry.get("digest")
		if not (size is int or size is float) or not is_finite(float(size)) or float(size) != floorf(float(size)) or size < 92 or size*5 >= int(target.get("bytes",0))*4:
			return {}
		if entry.get("state") != "uploaded" or entry.get("browser_download_url") != url or not digest is String or not RegEx.create_from_string("^sha256:[0-9a-fA-F]{64}$").search(digest):
			return {}
		found = {"name":name,"bytes":int(size),"url":url,"digest":digest.to_lower(),"base_version":local_version,"target_version":target.version,"target_bytes":target.bytes,"target_digest":target.digest,"target_code":target_code}
	return found

static func auto_due(now_ms: int, last_ms: int, current_state: String, eligible: bool) -> bool:
	if not eligible or current_state == "checking": return false
	if last_ms < 0: return true
	var interval := RETRY_INTERVAL_MS if current_state == "offline" else AUTO_INTERVAL_MS
	return now_ms >= last_ms and now_ms-last_ms >= interval

func auto_check(eligible: bool) -> void:
	if auto_due(Time.get_ticks_msec(),last_check_ms,state,eligible):
		check()

func check() -> void:
	if delta_busy(): return
	if OS.has_feature("mobile_preview"):
		state = "preview"
		available.clear()
		changed.emit()
		return
	if state == "checking" or not is_instance_valid(request): return
	state = "checking"
	last_check_ms = Time.get_ticks_msec()
	available.clear()
	changed.emit()
	var err := request.request(API,PackedStringArray(["Accept: application/vnd.github+json","User-Agent: MaSoeurLaLune-UpdateCheck"]),HTTPClient.METHOD_GET)
	if err != OK:
		state = "offline"
		changed.emit()

func finished(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	available.clear()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		state = "offline"
	else:
		var json := JSON.new()
		var parsed = json.data if json.parse(body.get_string_from_utf8()) == OK else null
		var outcome := inspect_release(parsed,installed)
		state = str(outcome.get("state","unavailable"))
		if state == "available": available = outcome
	changed.emit()

func version_label() -> String:
	return "v"+installed if not version_parts(installed).is_empty() else "Unknown version"

func size_text() -> String:
	var bytes := float(available.get("bytes",0))
	return "%.2f GB" % (bytes/1000000000.0) if bytes >= 1000000000.0 else "%.0f MB" % (bytes/1000000.0)

func summary() -> String:
	match state:
		"preview": return "Test build · Public updates are disabled."
		"checking": return version_label()+" · Checking…"
		"current": return version_label()+" · You're up to date."
		"available": return version_label()+" · v"+str(available.version)+" is available ("+size_text()+")."
		"offline": return version_label()+" · Could not connect. Play offline."
		"unavailable": return version_label()+" · No verified update available."
		_: return version_label()+" · Check for a published update."

# Feature-gated delta controls. A failed optional patch never starts a full APK
# automatically. The menu asks the player again, using the exact full size.
func delta_busy() -> bool:
	return is_instance_valid(delta_manager) and delta_manager.state in ["downloading","reconstructing","ready"]
func delta_action() -> String:
	if not is_instance_valid(delta_manager): return ""
	match delta_manager.state:
		"downloading": return "Cancel"
		"reconstructing": return "Wait"
		"ready": return "Install"
		"failed": return "Full download"
	if state == "available" and available.has("delta") and delta_manager.eligible():
		return "Patch"
	return ""
func delta_summary() -> String:
	if not is_instance_valid(delta_manager): return ""
	if delta_manager.state == "downloading":
		return I18n.fmt("%.1f / %.1f MB",[delta_manager.downloaded/1000000.0,float(delta_manager.candidate.get("bytes",0))/1000000.0])
	return I18n.tr_text(delta_manager.detail)
func delta_size_text() -> String:
	return I18n.fmt("%.1f MB",float(available.get("delta",{}).get("bytes",0))/1000000.0)
func start_delta() -> bool:
	return not delta_busy() and is_instance_valid(delta_manager) and available.has("delta") and delta_manager.start(available.delta)
func install_delta() -> Error:
	return delta_manager.install() if is_instance_valid(delta_manager) else ERR_UNAVAILABLE
func cancel_delta() -> void:
	if is_instance_valid(delta_manager): delta_manager.cancel()

func download() -> Error:
	if is_instance_valid(delta_manager) and delta_manager.state == "reconstructing": return ERR_BUSY
	if is_instance_valid(delta_manager) and delta_manager.state in ["downloading","ready"]: delta_manager.cancel()
	if OS.has_feature("mobile_preview"): return ERR_UNAVAILABLE
	if state != "available" or available.is_empty(): return ERR_UNAVAILABLE
	var version := str(available.get("version",""))
	if compare_versions(version,installed) != 1: return ERR_INVALID_DATA
	var url := DOWNLOAD_BASE+TAG_PREFIX+version+"/"+ASSET
	if available.get("url") != url: return ERR_INVALID_DATA
	# User deliberately confirms before this action. The official OS installer checks package signature.
	return OS.shell_open(url)


