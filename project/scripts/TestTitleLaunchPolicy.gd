extends SceneTree
## No art or project boot required. Runs the real production policy.
const Policy = preload("res://scripts/TitleLaunchPolicy.gd")
var checked := 0
var failed := 0
func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		push_error(label)
func _initialize() -> void:
	var none := PackedStringArray()
	check(Policy.actions(false,true,false,false,none,false,true).notes,"normal Windows unseen notes")
	check(not Policy.actions(false,true,false,false,none,false,false).notes,"acknowledged Windows notes stay closed")
	check(not Policy.actions(false,true,false,false,none,false,true).poll,"Windows does not APK poll")
	check(Policy.actions(true,false,false,false,none,false,true) == {"poll":true,"notes":true},"normal Android poll + notes")
	check(Policy.actions(true,false,false,false,none,false,false) == {"poll":true,"notes":false},"Android acknowledged notes")
	check(Policy.actions(false,true,false,true,none,false,true) == {"poll":false,"notes":false},"Windows preview")
	check(Policy.actions(true,false,true,false,none,false,true) == {"poll":false,"notes":false},"Android preview")
	for arg in ["--desk-test","--desk-test=letter","--desk-test=title","--desk-test=visit","--bot","--pilot","--wrong","--play","--at","--probe"]:
		var args := PackedStringArray([arg])
		check(Policy.actions(false,true,false,false,args,false,true) == {"poll":false,"notes":false},"Windows test " + arg)
		check(Policy.actions(true,false,false,false,args,false,true) == {"poll":false,"notes":false},"Android test " + arg)
	check(Policy.actions(false,true,false,false,PackedStringArray(["--desk=key"]),false,true).notes,"normal explicit desktop key mode")
	check(Policy.actions(false,true,false,false,none,true,true) == {"poll":false,"notes":false},"bot gate")
	for count in [5,6,7,8]:
		check(Policy.next_index(count,0,"down") == 1,"first down authored order")
		check(Policy.next_index(count,0,"right") == 1,"first right authored order")
		check(Policy.next_index(count,1,"up") == 0,"first up authored order")
		check(Policy.next_index(count,count-1,"down") == 0,"wrap at end")
		check(Policy.next_index(count,0,"left") == count-1,"wrap at start")
	check(Policy.next_index(6,-1,"down") == 1,"missing focus starts from first option")
	print("TITLE_POLICY_CHECKS=%d FAILURES=%d" % [checked,failed])
	quit(1 if failed else 0)
