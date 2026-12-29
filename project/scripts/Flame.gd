class_name Flame extends Node2D
## The roof of the Red House. The wind comes from the lake in long breaths and eats the light out of her lantern.
## Behind the stone figures it is still, and somebody has left a candle there. At the far end stands the big lamp of the tower:
## it only keeps a flame if somebody stands between it and the wind.
const R := 55470.0
const LEE := [430.0,1010.0,1450.0]      # the stone figures; the still air is on their left side
const LAMP := 1660.0
const HW := 150.0
const SAFE_FROM := 8.0
const SAFE_TO := 210.0
var w: World
var ph := 0                 # 0 still, 1 it draws breath, 2 it blows
var t := 0.0
var e: Sprite2D
var lt: PointLight2D
var cand: Array = []
var help: Pz.Help
var br := 0.0
var try_ := 0.0             # the lamp took the flame, and is losing it
var streaks: Streaks
var dark_ := false
func build() -> void:
	for x in LEE:
		w.prop("statue",R+x+58.0,-1462,1.28,-3,x == 1010.0,0.0,1.1)
		var g := FX.glow(Color(1,.66,.32,.75),44)
		g.position = Vector2(R+x-34.0,-1486)
		g.z_index = 3
		w.add_child(g)
		cand.append(g)
		w.lamp_light(R+x-34.0,-1500,300,.9,Color(1,.62,.32),false)
	var s := w.prop("lamppost",R+LAMP,-1464,1.15,-4)
	e = w.emis("lamppost",s,1.7,.2)
	lt = w.lamp_light(R+LAMP-16.0,-1464-400,980,0.0,Color(1,.72,.42),true,true)
	w.inter("towerlamp",Vector2(R+LAMP,-1460),70,"Look",func(): await Pz.note(w,"flame1" if G.flag("tower_lamp") else "flame2"),func(): return not G.flag("tower_lamp"))
	streaks = Streaks.new()
	streaks.f = self
	streaks.z_index = 9
	w.add_child(streaks)
	show_()
	fresh()
	w.trig("flame0",R+300,R+520,func(): await Pz.note(w,"flame0"),func(): return not G.flag("tower_lamp") and w.pl.is_on_floor())
func fresh() -> void:
	help = Pz.Help.new([func(): br = 1.0,
		func(): G.main.hud.say("The wind comes from the lake.",Vector2(R+LAMP+240.0,-1700),4.6),
		func(): Pz.want("Stand between the wind and the big lamp. Then use the Moon Flare.")],[30.0,55.0,85.0])
func show_() -> void:
	var o: bool = G.flag("tower_lamp") or try_ > 0
	e.visible = o
	lt.energy = (1.5 if G.flag("tower_lamp") else .7) if o else 0.0
	lt.get_meta("g").visible = o
func reset() -> void:
	t = 0.0
	ph = 0
	try_ = 0.0
	br = 0.0
	if w and w.pl:
		w.pl.wind = 0.0
	if e:
		show_()
	fresh()
func lee(x: float) -> int:
	## which stone she stands behind, -1 for none
	for i in LEE.size():
		var d: float = x-(R+LEE[i])
		if d > -HW and d < 46.0:
			return i
	return -1
static func lamp_side(x: float) -> bool:
	var side := x-(R+LAMP)
	return side > SAFE_FROM and side < SAFE_TO
static func lamp_shelter(p: Vector2, mobile: bool) -> bool:
	# The marked strip and the logical shelter must agree exactly.
	return mobile and absf(p.y+1460.0) < 170.0 and lamp_side(p.x)
func flared(p: Vector2, r: float) -> void:
	if w.zone != "roof" or G.flag("tower_lamp") or absf(R+LAMP-p.x) > r+60.0:
		return
	if lamp_side(w.pl.position.x) and (not OS.has_feature("mobile") or lamp_shelter(w.pl.position,true)):
		lit()
	else:
		# it burns for a breath, and the wind takes it
		try_ = 1.5
		show_()
		Snd.at("lamp",Vector2(R+LAMP,-1700),0)
		help.t += 8.0
func lit() -> void:
	G.set_flag("tower_lamp")
	Pz.want("")
	try_ = 0.0
	show_()
	w.pl.wind = 0.0
	Snd.play("lamp",0)
	Snd.play("jingle_item",-4)
	FX.burst("flare",w.fxroot,Vector2(R+LAMP,-1850),12,40)
	FX.shake(.3)
	create_tween().tween_property(lt,"energy",2.2,.8).set_trans(Tween.TRANS_ELASTIC)
	G.shard("tower_lamp")
	G.save()
func _process(dt: float) -> void:
	if w.pl == null or e == null:
		return
	var p := w.pl
	var here: bool = w.zone == "roof" and not G.flag("tower_lamp")
	streaks.v = lerpf(streaks.v,1.0 if here and ph == 2 else (.25 if here and ph == 1 else 0.0),1.0-exp(-dt*3.0))
	if not here:
		streaks.mobile_mark = false
		if p.wind != 0.0 and w.zone != "roof":
			p.wind = 0.0
		return
	if G.main.busy or p.st == "dead":
		p.wind = 0.0
		return
	if try_ > 0:
		try_ -= dt
		lt.energy = .7*clampf(try_,0,1)*(.6+.4*sin(FX.t*31.0))
		if try_ <= 0:
			Snd.at("flare_empty",Vector2(R+LAMP,-1700),-2,1.2)
			show_()
	var q := lee(p.position.x) if absf(p.position.y+1460.0) < 170.0 else -1
	# On mobile, reaching the correct side should furnish enough light
	# to finish the last step, rather than forcing a long backtrack.
	var sheltered := lamp_shelter(p.position,OS.has_feature("mobile"))
	# out in the open the next breath of wind comes sooner
	t += dt*(1.7 if ph == 0 and q < 0 and not sheltered else 1.0)
	match ph:
		0:
			if t > 2.1:
				ph = 1
				t = 0
				Snd.play("riser",-12,.8)
		1:
			FX.gust = maxf(FX.gust,.7)
			if t > .8:
				ph = 2
				t = 0
				Snd.play("gaze_warn",-6,.6)
				FX.buzz(60,.4)
				# whatever has wings is thrown out over the wall
				for b in w.deep.birds:
					if is_instance_valid(b) and absf(b.position.x-p.position.x) < 900.0 and b.has_method("flee") and b.st != "gone":
						b.blown = 1.8
		2:
			FX.gust = maxf(FX.gust,1.5)
			if t > 2.7:
				ph = 0
				t = 0
	var open_ := q < 0 and not sheltered
	p.wind = (-150.0 if p.is_on_floor() else -260.0) if ph == 2 and open_ else 0.0
	if ph == 2 and not open_:
		p.wind = 0.0
	# out here nothing gives the light back; behind the stone it comes back from the candle
	if open_:
		var turned := p.face < 0.0
		p.light = maxf(0.0,p.light-dt*((.34 if turned else .56) if ph == 2 else .03))
		if ph == 2 and randf() < dt*16.0:
			FX.burst("ember",w.fxroot,p.act.lan.global_position if p.act.lan else p.position+Vector2(0,-90),20,3)
	else:
		p.light = minf(1.0,p.light+dt*.55)
		if q >= 0:
			cand[q].scale = Vector2.ONE*(44.0/128.0)*(1.0+.3*sin(FX.t*13.0))
	var dk: bool = p.light <= .015
	if dk != dark_:
		dark_ = dk
		p.act.lantern_on = not dk
		Snd.play("flare_empty" if dk else "lamp",-4)
	help.run(dt,p.position.x > R+LAMP-420.0)
	if br > 0:
		streaks.mark = br
	streaks.mobile_mark = OS.has_feature("mobile") and absf(w.cam_pos.x-(R+LAMP)) < 1100.0
class Streaks extends Node2D:
	## the wind, drawn: long pale threads, and a cold breath of light on the right side of the lamp when she is stuck
	var f: Flame
	var v := 0.0
	var mark := 0.0
	var mobile_mark := false
	func _process(_d: float) -> void:
		visible = v > .01 or mark > 0 or mobile_mark
		if visible:
			queue_redraw()
	func _draw() -> void:
		var c: Vector2 = f.w.cam_pos
		for i in 34:
			var sp := 1500.0+float((i*97)%600)
			var u := fposmod(FX.t*sp+i*431.0,2600.0)
			var x := c.x+1300.0-u
			var y := c.y-430.0+float((i*173)%780)+sin(x*.006+i)*24.0
			var l := 160.0+float((i*61)%180)
			draw_line(Vector2(x,y),Vector2(x+l,y-sin(x*.006+i)*8.0),Color(.75,.80,.95,.16*v),1.6,true)
		if mobile_mark and not G.flag("tower_lamp"):
			# One unlit screen-space-sized world marker; no particles or light.
			var a := Vector2(R+LAMP+SAFE_FROM+2.0,-1480.0)
			var b := Vector2(R+LAMP+SAFE_TO-2.0,-1480.0)
			var c0 := (a+b)*.5
			var ink := Color(.98,.82,.46,.90)
			draw_line(a,b,Color(.06,.045,.04,.95),8.0,true)
			draw_line(a,b,ink,3.0,true)
			draw_polyline(PackedVector2Array([a+Vector2(0,-12),a,a+Vector2(12,0)]),ink,3.0,true)
			draw_polyline(PackedVector2Array([b+Vector2(0,-12),b,b-Vector2(12,0)]),ink,3.0,true)
			draw_polyline(PackedVector2Array([c0+Vector2(-14,-32),c0+Vector2(0,-17),c0+Vector2(14,-32)]),ink,4.0,true)
		elif mark > 0 and not G.flag("tower_lamp"):
			UI.dot(self,Vector2(R+LAMP+95.0,-1466.0),130.0,Color(.55,.76,1.0,mark*(.30+.25*sin(FX.t*3.2))),44.0)
