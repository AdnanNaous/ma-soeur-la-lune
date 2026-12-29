class_name SwipePrompt extends RefCounted
## Same readable mobile instruction for all timed-action systems. A single
## stationary arrow, natural-language direction, any-screen gesture and progress.
static func show(ci: Control, direction: String, step: int, total: int, alpha: float) -> void:
	var k := clampf(ci.size.y/1080.0,.4,2.0)
	var center := Vector2(ci.size.x*.5,ci.size.y*.48)
	var dim := Vector2(430,390)*k
	var panel := Rect2(center-dim*.5,dim)
	ci.draw_rect(panel,Color(.014,.020,.035,.92*alpha))
	ci.draw_rect(panel,Color(.70,.82,.96,.58*alpha),false,maxf(1.0,2.0*k),true)
	UI.icon(ci,direction,center-Vector2(0,49*k),95*k,Color(.97,.98,1,alpha))
	UI.txtc(ci,UI.fi,center+Vector2(0,70*k),"SWIPE "+direction.to_upper(),maxi(22,roundi(49*k)),Color(1,.96,.86,alpha),0)
	UI.txtc(ci,UI.fi,center+Vector2(0,115*k),"Swipe anywhere",maxi(15,roundi(30*k)),Color(.83,.88,.96,alpha),0)
	UI.txtc(ci,UI.fi,center+Vector2(0,161*k),"%d / %d" % [step,maxi(step,total)],maxi(16,roundi(28*k)),Color(.80,.87,.98,alpha),0)
