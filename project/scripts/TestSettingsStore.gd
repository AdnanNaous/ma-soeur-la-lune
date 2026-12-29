extends SceneTree
const Store = preload("res://scripts/SettingsStore.gd")
const P := "user://settings-store-test.json"
var checks := 0
var failures := 0
func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func raw(path: String, text: String) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for path in [P,P+".tmp",P+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	require(Store.read(P)==null,"no settings means defaults")
	var a: Dictionary = JSON.parse_string(JSON.stringify({"quality":2,"updates_seen":"4.1.2","btn":{"jump":[12,-8]}}))
	var b: Dictionary = JSON.parse_string(JSON.stringify({"quality":1,"updates_seen":"4.1.3","btn":{"jump":[15,-4]}}))
	require(Store.write(P,a)==OK and Store.read(P)==a,"first valid settings")
	require(Store.write(P,b)==OK and Store.read(P)==b,"new settings visible")
	require(Store.read_one(P+".bak")==a,"backup retains the previous valid config")
	require(Store.write(P,b)==OK and Store.read_one(P+".bak")==a,"unchanged write preserves prior backup")
	raw(P,"{\"quality\":")
	require(Store.read(P)==a,"interrupted or corrupted primary restores backup")
	require(Store.write(P,b)==OK and Store.read_one(P+".bak")==a,"damaged primary cannot replace backup")
	raw(P+".tmp","{bad")
	require(Store.read(P)==b,"unfinished temp is ignored")
	raw(P,"[]")
	require(Store.read(P)==a,"non-dictionary primary restores backup")
	raw(P,"x".repeat(Store.MAX_BYTES+1))
	require(Store.read(P)==a,"oversized primary is bounded")
	require(Store.write(P,{"x":"x".repeat(Store.MAX_BYTES)})==ERR_INVALID_DATA,"oversized write rejected")
	require(Store.read(P)==a,"rejected write preserves backup")
	for path in [P,P+".tmp",P+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("SETTINGS_STORE_TEST checks=",checks," failures=",failures)
	quit(1 if failures else 0)
