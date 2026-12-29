class_name TitleLaunchPolicy extends RefCounted
## Pure title launch/navigation decisions. Keep player patch notes visible
## while excluding explicitly requested automated interaction test routes.
static func testing(args: PackedStringArray) -> bool:
	for a in args:
		if a == "--desk-test" or a.begins_with("--desk-test="):
			return true
		if a.begins_with("--bot") or a.begins_with("--pilot") or a.begins_with("--wrong") or a.begins_with("--play") or a.begins_with("--at") or a.begins_with("--probe"):
			return true
	return false
static func actions(android: bool, windows: bool, mobile_preview: bool, windows_preview: bool, args: PackedStringArray, bot: bool, unseen: bool) -> Dictionary:
	if testing(args) or bot:
		return {"poll":false,"notes":false}
	if android and not mobile_preview:
		return {"poll":true,"notes":unseen}
	if windows and not windows_preview:
		return {"poll":false,"notes":unseen}
	return {"poll":false,"notes":false}
static func next_index(count: int, current: int, direction: String) -> int:
	if count <= 0:
		return -1
	var i := current if current >= 0 and current < count else 0
	if direction in ["down","right"]:
		return posmod(i+1,count)
	if direction in ["up","left"]:
		return posmod(i-1,count)
	return i
