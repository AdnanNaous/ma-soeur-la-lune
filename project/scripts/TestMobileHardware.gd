extends Node
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _ready() -> void:
	check(Q.rate("Xclipse 530",8) == 1,"A55 safe initial Low")
	check(Q.rate("Samsung Xclipse 940",8) == 4,"Xclipse 940")
	check(Q.rate("Adreno (TM) 740",8) == 4,"Adreno 740")
	check(Q.rate("Vulkan 1.3 Adreno 740",8) == 4,"ignore driver version")
	check(Q.rate("Adreno (TM) 610",8) == 0,"low Adreno 610")
	check(Q.rate("Mali-G68 MC4",8) == 1,"Mali G68")
	check(Q.rate("Mali G610",8) == 2,"Mali spaces")
	check(Q.rate("Immortalis-G715",8) == 4,"Immortalis")
	check(Q.rate("Adreno 740",3) == 1,"RAM cap")
	check(Q.rate("Unknown",8) == 1,"conservative unknown GPU")
	check(not Q.surface_frame_rate_supported("29.1234"),"Android 10 has no Surface.setFrameRate")
	check(Q.surface_frame_rate_supported("30.1234"),"Android 11 enables frame-rate API")
	check(Q.surface_frame_rate_supported("33.1234"),"Android 13 enables frame-rate API")
	check(not Q.surface_frame_rate_supported("unknown"),"unknown version stays safe")
	check(Q.initial_tier(3,"29.0",true) == 0,"Android 10 starts Potato")
	check(Q.initial_tier(3,"30.0",true) == 3,"Android 11 uses hardware tier")
	check(Q.initial_tier(3,"29.0",false) == 3,"desktop defaults unaffected")
	print("MOBILE_HARDWARE_CHECKS=%d FAILURES=%d" % [checks, failures])
	get_tree().quit(failures)
