class_name UpdateCheck extends Node
## Edition-aware release discovery. Full fallback opens the browser; the
## feature-gated delta worker builds an exact signed APK before Android consent.
signal changed
const RELEASE_API := "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/"
const API := RELEASE_API+"latest"
const DOWNLOAD_BASE := "https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/"
const TAG_PREFIX := "ma-soeur-la-lune-"
const ASSET := "MaSoeurLaLune.apk"
const LITE_ASSET := "MaSoeurLaLune-Lite.apk"
const DELTA_PREFIX := "MaSoeurLaLune-from-"
const LITE_DELTA_PREFIX := "MaSoeurLaLune-Lite-from-"
const FULL_EDITION := "full"
const LITE_EDITION := "lite"
const MAX_RESPONSE := 262144
var installed := ""
var edition := FULL_EDITION
var lookup_version := ""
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
	edition = installed_edition()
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

static func installed_edition() -> String:
	return LITE_EDITION if OS.has_feature("android") and OS.has_feature("mobile_lite") else FULL_EDITION

static func valid_edition(kind: String) -> bool:
	return kind in [FULL_EDITION,LITE_EDITION]

static func tag_for(version: String,kind: String) -> String:
	if not valid_edition(kind) or version_parts(version).is_empty(): return ""
	return TAG_PREFIX+version+("-lite" if kind == LITE_EDITION else "")

static func asset_for(kind: String) -> String:
	if not valid_edition(kind): return ""
	return LITE_ASSET if kind == LITE_EDITION else ASSET

static func delta_prefix_for(kind: String) -> String:
	if not valid_edition(kind): return ""
	return LITE_DELTA_PREFIX if kind == LITE_EDITION else DELTA_PREFIX

static func apk_url(version: String,kind: String) -> String:
	var tag := tag_for(version,kind)
	return DOWNLOAD_BASE+tag+"/"+asset_for(kind) if not tag.is_empty() else ""

static func patch_url(old: String,new: String,kind: String,code: int,base_digest: String) -> String:
	var tag := tag_for(new,kind)
	if tag.is_empty() or compare_versions(new,old)!=1 or not AndroidApkIdentity.valid_code(code):
		return ""
	if not RegEx.create_from_string("^[0-9a-f]{64}$").search(base_digest):
		return ""
	return DOWNLOAD_BASE+tag+"/"+delta_prefix_for(kind)+old+"-vc"+str(code)+"-base-"+base_digest+".msld"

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

static func inspect_release(payload: Variant, local_version: String,kind := FULL_EDITION,expected_version := "") -> Dictionary:
	if not valid_edition(kind): return {"state":"unavailable"}
	if not payload is Dictionary or payload.get("draft",true) != false or payload.get("prerelease",true) != false:
		return {"state":"unavailable"}
	var tag = payload.get("tag_name")
	if not tag is String or not tag.begins_with(TAG_PREFIX): return {"state":"unavailable"}
	var version: String = tag.trim_prefix(TAG_PREFIX)
	if kind == LITE_EDITION:
		if not version.ends_with("-lite"): return {"state":"unavailable"}
		version = version.trim_suffix("-lite")
	if tag != tag_for(version,kind) or (not expected_version.is_empty() and version != expected_version):
		return {"state":"unavailable"}
	var order := compare_versions(version,local_version)
	if order == -2: return {"state":"unavailable"}
	var assets = payload.get("assets")
	if not assets is Array: return {"state":"unavailable"}
	var found := {}
	for asset in assets:
		if not asset is Dictionary or asset.get("name") != asset_for(kind): continue
		# Fail closed on an unexpected URL, partial upload, missing digest or malformed metadata.
		if not found.is_empty(): return {"state":"unavailable"}
		var bytes = asset.get("size")
		var digest = asset.get("digest")
		var url := apk_url(version,kind)
		if asset.get("state") != "uploaded" or asset.get("browser_download_url") != url:
			return {"state":"unavailable"}
		if not (bytes is float or bytes is int) or not is_finite(float(bytes)) or float(bytes) != floorf(float(bytes)) or bytes <= 0 or bytes >= 2147483648:
			return {"state":"unavailable"}
		if not digest is String or not RegEx.create_from_string("^sha256:[0-9a-fA-F]{64}$").search(digest):
			return {"state":"unavailable"}
		found = {"version":version,"edition":kind,"bytes":int(bytes),"url":url,"digest":digest.to_lower()}
	if found.is_empty(): return {"state":"unavailable"}
	if order <= 0: return {"state":"current","version":version,"edition":kind}
	found["state"] = "available"
	var delta := inspect_delta(assets,local_version,found)
	if not delta.is_empty(): found["delta"] = delta
	return found

# Only the Full release controls the stable version number. Lite then resolves
# that exact version's own tag; never substitute the Full payload if missing.
static func inspect_latest(payload: Variant,local_version: String,kind: String) -> Dictionary:
	if not valid_edition(kind): return {"state":"unavailable"}
	var full := inspect_release(payload,local_version,FULL_EDITION)
	if kind == FULL_EDITION or full.state != "available":
		return full if kind == FULL_EDITION else {"state":full.state}
	var version := str(full.version)
	var tag := tag_for(version,LITE_EDITION)
	return {"state":"lookup","version":version,"url":RELEASE_API+"tags/"+tag}

# The exact installed APK SHA is encoded in the immutable patch asset name.
# Prehash it off-thread before any patch download; the patch header then
# independently validates the same base again during reconstruction.
static func inspect_delta(assets: Array, local_version: String, target: Dictionary) -> Dictionary:
	if version_parts(local_version).is_empty() or compare_versions(str(target.get("version","")),local_version) != 1:
		return {}
	# Target versionCode is encoded into the uniquely named official asset;
	# release tooling derives it from aapt on the already-verified exact APK.
	var kind := str(target.get("edition",""))
	if not valid_edition(kind): return {}
	var pattern := RegEx.create_from_string("^"+delta_prefix_for(kind)+local_version.replace(".","\\.")+"-vc([1-9][0-9]{0,9})-base-([0-9a-f]{64})\\.msld$")
	var found := {}
	for entry in assets:
		if not entry is Dictionary or not entry.get("name") is String:
			continue
		var name: String = entry.name
		var hit := pattern.search(name)
		if hit == null: continue
		var target_code := int(hit.get_string(1))
		if not AndroidApkIdentity.valid_code(target_code): return {}
		var base_digest := hit.get_string(2)
		var url := patch_url(local_version,str(target.version),kind,target_code,base_digest)
		if url.is_empty(): return {}
		if not found.is_empty():
			return {}
		var size = entry.get("size")
		var digest = entry.get("digest")
		if not (size is int or size is float) or not is_finite(float(size)) or float(size) != floorf(float(size)) or size < 92 or size*5 >= int(target.get("bytes",0))*4:
			return {}
		if entry.get("state") != "uploaded" or entry.get("browser_download_url") != url or not digest is String or not RegEx.create_from_string("^sha256:[0-9a-fA-F]{64}$").search(digest):
			return {}
		found = {"name":name,"edition":kind,"base_digest":base_digest,"bytes":int(size),"url":url,"digest":digest.to_lower(),"base_version":local_version,"target_version":target.version,"target_bytes":target.bytes,"target_digest":target.digest,"target_code":target_code}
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
	if is_instance_valid(delta_manager): delta_manager.clear_notice()
	available.clear()
	lookup_version = ""
	changed.emit()
	_fetch(API)

func _fetch(url: String) -> void:
	if state != "checking" or not is_instance_valid(request): return
	var err := request.request(url,PackedStringArray(["Accept: application/vnd.github+json","User-Agent: MaSoeurLaLune-UpdateCheck"]),HTTPClient.METHOD_GET)
	if err != OK:
		state = "offline"
		lookup_version = ""
		changed.emit()

func finished(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	available.clear()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		state = "unavailable" if not lookup_version.is_empty() and response_code == 404 else "offline"
	else:
		var json := JSON.new()
		var parsed = json.data if body.size() <= MAX_RESPONSE and json.parse(body.get_string_from_utf8()) == OK else null
		var outcome := inspect_latest(parsed,installed,edition) if lookup_version.is_empty() else inspect_release(parsed,installed,edition,lookup_version)
		if outcome.state == "lookup":
			lookup_version = str(outcome.version)
			state = "checking"
			_fetch.call_deferred(str(outcome.url))
			return
		state = str(outcome.get("state","unavailable"))
		if state == "available": available = outcome
	lookup_version = ""
	changed.emit()

func version_label() -> String:
	return "v"+installed if not version_parts(installed).is_empty() else "Unknown version"

func size_text() -> String:
	return format_bytes(int(available.get("bytes",0)))

static func format_bytes(bytes: int) -> String:
	return "%.2f GB" % (bytes/1000000000.0) if bytes >= 1000000000 else "%.1f MB" % (bytes/1000000.0)

func offered_size_text() -> String:
	# The main action shows the data it needs, not the reconstructed APK size.
	return delta_size_text() if delta_action() in ["Patch","Retry"] else size_text()

func edition_label() -> String:
	return "Lite" if edition == LITE_EDITION else "Full"

func title_offer_summary() -> String:
	if state != "available": return ""
	return I18n.fmt("%s · %s",[I18n.tr_text(edition_label()),offered_size_text()])

func pending_notice_version(shown_version: String,automatic: bool,modal_safe: bool) -> String:
	if not automatic or not modal_safe or state!="available" or available.get("edition")!=edition or delta_busy(): return ""
	var version := str(available.get("version",""))
	return version if version != shown_version and compare_versions(version,installed)==1 else ""

func notice_text() -> String:
	if state != "available": return ""
	return I18n.fmt("Update v%s available for %s (%s). Open Updates now? Download starts only after confirmation.",[str(available.version),I18n.tr_text(edition_label()),offered_size_text()])

func summary() -> String:
	match state:
		"preview": return "Test build · Public updates are disabled."
		"checking": return version_label()+" · Checking…"
		"current": return version_label()+" · You're up to date."
		"available": return version_label()+" · v"+str(available.version)+" is available ("+offered_size_text()+")."
		"offline": return version_label()+" · Could not connect. Play offline."
		"unavailable": return version_label()+" · No verified update available."
		_: return version_label()+" · Check for a published update."

# Feature-gated delta controls. A failed optional patch never starts a full APK
# automatically. The menu asks the player again, using the exact full size.
func delta_busy() -> bool:
	return is_instance_valid(delta_manager) and delta_manager.state in ["validating","downloading","reconstructing","ready"]
func delta_action() -> String:
	if not is_instance_valid(delta_manager): return ""
	match delta_manager.state:
		"downloading": return "Cancel"
		"validating","reconstructing": return "Wait"
		"ready": return "Install"
		"failed": return "Retry" if state == "available" and available.has("delta") and delta_manager.can_retry else "Unavailable"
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
	if is_instance_valid(delta_manager) and delta_manager.state in ["validating","reconstructing"]: return ERR_BUSY
	if OS.has_feature("mobile_preview"): return ERR_UNAVAILABLE
	if state != "available" or available.is_empty(): return ERR_UNAVAILABLE
	var version := str(available.get("version",""))
	if compare_versions(version,installed) != 1: return ERR_INVALID_DATA
	var url := apk_url(version,edition)
	if url.is_empty() or available.get("edition") != edition or available.get("url") != url: return ERR_INVALID_DATA
	if is_instance_valid(delta_manager) and delta_manager.state in ["downloading","ready"]: delta_manager.cancel()
	# User deliberately confirms before this action. The official OS installer checks package signature.
	return OS.shell_open(url)


