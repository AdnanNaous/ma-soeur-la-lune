class_name SwipePrompt extends RefCounted
## Uses the regular HUD's luminous icon and aura, with no competing countdown.
## Pulse follows the music on boss phrases but never gates input.
static func show(ci: Control, direction: String, step: int, total: int, alpha: float, pulse := 0.0, finisher := false) -> void:
	var k := clampf(ci.size.y/1080.0,.4,2.0)
	var center := Vector2(ci.size.x*.5,ci.size.y*.34)
	var r := 76.0*k
	var warm := Color(.95,.81,.58)
	UI.aura_c(ci,center,r,warm,alpha,clampf(pulse,0,1)*.7)
	UI.icon(ci,direction,center,53*k,Color(.97,.98,1,alpha))
	var title := ("Final swipe: " if finisher else "Swipe ")+direction
	var label_at := center+Vector2(0,120*k)
	UI.dot(ci,label_at-Vector2(0,15*k),202*k,Color(.004,.009,.020,.73*alpha),40*k)
	UI.txtc(ci,UI.fi,label_at,title,maxi(22,roundi(46*k)),Color(1,.96,.86,alpha),0)
	UI.txtc(ci,UI.fi,label_at+Vector2(0,47*k),"%d / %d" % [step,maxi(step,total)],maxi(16,roundi(28*k)),Color(.85,.90,.98,alpha),0)
