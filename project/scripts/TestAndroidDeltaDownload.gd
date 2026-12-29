extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var worker := AndroidDeltaDownload.new()
	root.add_child(worker)
	check(not worker.eligible(),"non-Android and non-feature build disabled")
	check(not worker.start({}),"invalid or disabled patch denied")
	check(worker.install() == ERR_UNAVAILABLE,"no silent install on unsupported build")
	check(AndroidDeltaDownload.required_space(100,1000) == 2100+67108864,"conservative patch+APK+installer reserve")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AndroidDeltaDownload.DIR))
	var f := FileAccess.open(AndroidDeltaDownload.PATCH,FileAccess.WRITE)
	f.store_buffer(PackedByteArray([1,2,3]))
	f.close()
	worker.state = "downloading"
	worker.candidate = {"bytes":10}
	worker.completed(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
	check(worker.state=="failed","interrupted download fails, no automatic full transfer")
	check(not FileAccess.file_exists(AndroidDeltaDownload.PATCH),"interrupted partial removed")
	var stale := FileAccess.open(AndroidDeltaDownload.APK+".partial",FileAccess.WRITE)
	stale.store_8(1)
	stale.close()
	worker.cleanup()
	check(not FileAccess.file_exists(AndroidDeltaDownload.APK+".partial"),"stale reconstruction removed")
	worker.queue_free()
	print("APK_DELTA_BRIDGE_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
