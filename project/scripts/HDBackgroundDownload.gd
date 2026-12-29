class_name HDBackgroundDownload extends Node
## Explicit, inactive-by-default release art download. No _ready/_process
## network work. Four immutable raw PNGs only, exact manifest pins, no
## redirects, no extraction, no executable resource mounts.
signal finished(ok: bool, message: String)
signal progress(done_bytes: int, total_bytes: int)
const Pack = preload("res://scripts/HDBackgroundPack.gd")
static var active_downloader: Node
var request: HTTPRequest
var active := false
var pending: Array[String] = []
var current := ""
var total_bytes := 0
var done_bytes := 0
var generation := 0

static func persist_verified_partial(name_: String) -> bool:
	if Pack.verified_raw_bytes(name_,true).is_empty():
		return false
	# An existing good image is never removed before full verification.
	var err := DirAccess.rename_absolute(Pack.part_path(name_),Pack.raw_path(name_))
	return err == OK and not Pack.verified_raw_bytes(name_).is_empty()

func start(opt_in: bool, unmetered: bool, allow_metered: bool, free_bytes: int) -> Error:
	if active or is_instance_valid(active_downloader):
		return ERR_BUSY
	if not opt_in or not unmetered and not allow_metered:
		return ERR_UNAUTHORIZED
	var folder := DirAccess.open("user://")
	if folder == null:
		return ERR_CANT_OPEN
	free_bytes = mini(free_bytes,folder.get_space_left())
	pending = Pack.missing_files()
	total_bytes = Pack.missing_bytes(pending)
	done_bytes = 0
	var offer := Pack.download_offer(opt_in,unmetered,allow_metered,free_bytes,total_bytes)
	if not offer.allowed:
		return ERR_UNAUTHORIZED
	if pending.is_empty():
		finished.emit(true,"HD backgrounds already verified")
		return OK
	active = true
	generation += 1
	var token := generation
	active_downloader = self
	request = HTTPRequest.new()
	request.use_threads = true
	request.accept_gzip = false
	request.timeout = 120.0
	request.max_redirects = 0
	add_child(request)
	request.request_completed.connect(_completed)
	progress.emit(done_bytes,total_bytes)
	return _next(token)

func _next(token: int) -> Error:
	if not active or generation != token:
		return ERR_BUSY
	if pending.is_empty():
		var valid := Pack.all_ready()
		_done(valid,"HD backgrounds verified and saved" if valid else "HD pack incomplete")
		return OK if valid else ERR_INVALID_DATA
	current = pending.pop_front()
	if not Pack.PICTURES.has(current):
		_done(false,"Unexpected HD picture")
		return ERR_INVALID_DATA
	# Resume only missing images. A stale partial is app-owned and
	# removed only on this explicit manual retry.
	if FileAccess.file_exists(Pack.part_path(current)):
		if DirAccess.remove_absolute(Pack.part_path(current)) != OK:
			_done(false,"Could not reset HD partial file")
			return ERR_CANT_CREATE
	request.download_file = Pack.part_path(current)
	request.body_size_limit = int(Pack.PICTURES[current][1])
	var err := request.request(Pack.raw_url(current),PackedStringArray(["Accept: image/png","Accept-Encoding: identity"]))
	if err != OK:
		_done(false,"Could not start HD image download")
	return err

func _completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if not active or not Pack.PICTURES.has(current):
		return
	# No redirects, even to GitHub. The content-addressed raw origin
	# already serves these exact PNGs; any redirect is a hard failure.
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_done(false,"HD image download did not complete")
		return
	if not persist_verified_partial(current):
		_done(false,"HD image length, PNG header or checksum verification failed")
		return
	done_bytes += int(Pack.PICTURES[current][1])
	var token := generation
	current = ""
	progress.emit(done_bytes,total_bytes)
	# The HTTPRequest has finished its callback before the next request.
	call_deferred("_next",token)

func cancel() -> void:
	if active:
		_done(false,"HD download cancelled; verified images kept")

func _cleanup_partial() -> void:
	# Keep already verified files, including during cancellation/retry.
	if Pack.PICTURES.has(current):
		var part := Pack.part_path(current)
		if FileAccess.file_exists(part):
			DirAccess.remove_absolute(part)
	current = ""

func _done(ok: bool,message: String) -> void:
	active = false
	generation += 1
	if active_downloader == self:
		active_downloader = null
	if request:
		request.cancel_request()
		request.queue_free()
		request = null
	_cleanup_partial()
	pending.clear()
	finished.emit(ok,message)

func _exit_tree() -> void:
	if active:
		active = false
		if active_downloader == self:
			active_downloader = null
		if request:
			request.cancel_request()
		_cleanup_partial()
