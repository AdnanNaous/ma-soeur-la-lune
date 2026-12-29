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
	print("DESKTOP_QUALITY_CHECKS=",checks," FAILURES=",fails)
	quit(1 if fails else 0)
