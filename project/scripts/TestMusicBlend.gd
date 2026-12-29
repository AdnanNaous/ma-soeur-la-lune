extends SceneTree
var checks := 0
var failures := 0
func ck(v: bool) -> void:
	checks += 1
	if not v:
		failures += 1
func _initialize() -> void:
	ck(is_equal_approx(MusicBlend.gain(1,0,0),1.0))
	ck(is_equal_approx(MusicBlend.gain(1,0,1),0.0))
	ck(is_equal_approx(MusicBlend.gain(0,1,.5),sqrt(.5)))
	ck(is_equal_approx(MusicBlend.db(1,0,1),-60.0))
	for j in 21:
		var t := float(j)/20
		var a := MusicBlend.gain(1,0,t)
		var b := MusicBlend.gain(0,1,t)
		ck(absf(a*a+b*b-1.0)<.00001)
	ck(MusicBlend.slot(["chapel","wood"],[true,true],[.4,.8],"chapel")==0)
	ck(MusicBlend.slot(["chapel","wood"],[true,true],[.4,.8],"crypt")==0)
	ck(MusicBlend.slot(["chapel","wood"],[true,false],[.9,0],"crypt")==1)
	ck(MusicBlend.rests("chapel") and MusicBlend.rests("wood"))
	ck(not MusicBlend.rests("keeper1") and not MusicBlend.rests("boss") and not MusicBlend.rests("title"))
	ck(MusicBlend.REST >= 4.0 and MusicBlend.REST <= 10.0)
	print("MUSIC_BLEND_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
