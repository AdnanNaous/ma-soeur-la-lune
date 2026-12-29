extends SceneTree
const Quality = preload("res://scripts/DesktopQuality.gd")
var checks := 0
var fails := 0
func check(label:String, good:bool) -> void:
	checks += 1
	print("DESKTOP QUALITY ", "OK " if good else "FAIL ",label)
	if not good: fails += 1
func _initialize() -> void:
	for pair in [["Microsoft Basic Render Driver",16,0],["llvmpipe",64,0],["",16,0],["Some future GPU",16,1],["Intel(R) HD Graphics 4000",8,1],["Intel(R) HD Graphics 3000",16,0],["Intel(R) UHD Graphics 620",8,1],["Intel Iris Xe Graphics",16,2],["Intel Arc A770 Graphics",16,3],["AMD Radeon 780M",16,2],["AMD Radeon RX 580",16,3],["AMD Radeon RX 6600",16,4],["NVIDIA GeForce GT 730",16,1],["NVIDIA GeForce GTX 1050",16,2],["NVIDIA GeForce GTX 1650",16,3],["NVIDIA GeForce RTX 3050 Laptop GPU",16,3],["NVIDIA GeForce RTX 4090",32,4],["NVIDIA GeForce RTX 4090",4,0],["NVIDIA GeForce RTX 4090",8,2],["NVIDIA GeForce RTX 4090",0,1]]:
		check(pair[0]+" "+str(pair[1])+" GB",Quality.tier(pair[0],float(pair[1])) == pair[2])
	for q in 6:
		check("initial frame target "+str(q),Quality.fps_for(q) == (30 if q <= 1 else 60))
	# Existing mobile/low quality values and all unrelated gameplay flags pass through unchanged.
	for tier in 6:
		for k in ["lines","glow_h","k3aa","rings","casts","rays","texd","texn","lights","mem","front","far","grass"]:
			check("mobile "+k+" "+str(tier),Quality.render_value(k,tier,123,false)==123)
			if tier < 3 or not k in ["lines","glow_h","k3aa"]:
				check("unchanged desktop "+k+" "+str(tier),Quality.render_value(k,tier,123,true)==123)
	for tier in range(3,6):
		var i := tier-3
		check("desktop lines "+str(tier),Quality.render_value("lines",tier,0.0,true)==[1440.0,2160.0,2880.0][i])
		check("desktop bloom "+str(tier),Quality.render_value("glow_h",tier,0.0,true)==[320.0,420.0,480.0][i])
		check("desktop MSAA "+str(tier),Quality.render_value("k3aa",tier,0,true)==[1,2,3][i])
	check("ordinary 1080 preserves scale",Quality.bound_world_scale(1.0,Vector2(1920,1080))==1.0)
	check("native 4k scale",Quality.bound_world_scale(2.0,Vector2(1920,1080))==2.0)
	check("4k extreme supersample",Quality.bound_world_scale(2.5,Vector2(1920,1080))==2.5)
	check("32:9 maximum width",is_equal_approx(Quality.bound_world_scale(2.6666667,Vector2(3840,1080)),2.0))
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_8X
	check("engine 8x MSAA setting",int(vp.msaa_3d)==3)
	vp.free()
	print("DESKTOP_QUALITY_CHECKS=",checks," FAILURES=",fails)
	quit(1 if fails else 0)
