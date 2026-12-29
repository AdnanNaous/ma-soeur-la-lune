extends SceneTree
const MipMath=preload("res://scripts/LiteMipMath.gd")
func _initialize()->void:
	var checks:=0
	var texd:=[1,1,0,0,0,0]
	var texn:=[2,2,1,0,0,0]
	for trim in [0,1,2]:
		for base in [texd,texn]:
			for level in 6:
				for soft in range(3):
					for hurt in range(3):
						var request:=int(base[level])+soft+hurt
						var relative:=MipMath.relative_cut(request,trim)
						var expected:=maxi(request,trim)
						if relative<0 or relative+trim!=expected:
							push_error("Lite mip mapping changed an effective requested mip");quit(1);return
						checks+=1
	print("LITE_RELATIVE_CUT_CHECKS=",checks," FAILURES=0")
	quit(0)
