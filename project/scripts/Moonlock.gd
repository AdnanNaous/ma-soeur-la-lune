class_name Moonlock extends Control
## Touch puzzle: three nested rings of moon phases, dragged by finger. Each ring pulls the one inside it.
signal done(ok)
const GOAL := [1,4,6]
var ang := [0.0,0.0,0.0]
var vis := [0.0,0.0,0.0]
var st := [3,6,1]
var drag := -1
var la := 0.0
var c := Vector2.ZERO
var R := [330.0,235.0,140.0]
var solved := false
var sol := 0.0
var a := 0.0
var gl := [0.0,0.0,0.0]
var acc := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 3:
		ang[i] = -st[i]*TAU/8
		vis[i] = ang[i]
	var b := UI.Btn.new("Leave","",32)
	b.size = Vector2(190,72)
	add_child(b)
	b.position = Vector2(G.main.hud.sf.x+10,G.main.hud.sf.y+10)
	b.tapped.connect(func(): if not solved: done.emit(false))
	if G.bot:
		(func(): await get_tree().create_timer(.3).timeout; for i in 3: ang[i] = -GOAL[i]*TAU/8; check()).call()
func back() -> void:
	if not solved:
		done.emit(false)
func top(i: int) -> int:
	return posmod(roundi(-ang[i]/(TAU/8)),8)
func _gui_input(e: InputEvent) -> void:
	if solved:
		return
	if e is InputEventMouseButton:
		if e.pressed:
			var d: float = e.position.distance_to(c)
			drag = -1
			for i in 3:
				if absf(d-R[i]) < 48:
					drag = i
			la = (e.position-c).angle()
			acc = 0
		elif drag >= 0:
			for i in 3:
				ang[i] = roundf(ang[i]/(TAU/8))*TAU/8
			drag = -1
			Snd.play("lever",-10,1.4)
			check()
	elif e is InputEventMouseMotion and drag >= 0:
		var n: float = (e.position-c).angle()
		var d := wrapf(n-la,-PI,PI)
		la = n
		ang[drag] += d
		if drag < 2:
			ang[drag+1] += d
		acc += absf(d)
		if acc > TAU/16:
			acc = 0
			Snd.play("ring_turn",-9,1.2-drag*.1)
			FX.buzz(9,.3)
func check() -> void:
	for i in 3:
		if top(i) != GOAL[i]:
			return
	solved = true
	Snd.play("jingle_item",-2)
	FX.buzz(90,.8)
	await get_tree().create_timer(1.7).timeout
	done.emit(true)
func _process(dt: float) -> void:
	a = minf(1,a+dt*3)
	c = Vector2(size.x/2,size.y*.53)
	var k := minf(size.y/1080.0,1.25)
	R = [330.0*k,235.0*k,140.0*k]
	for i in 3:
		vis[i] = lerpf(vis[i],ang[i],1.0-exp(-dt*20))
		gl[i] = lerpf(gl[i],1.0 if top(i) == GOAL[i] and drag < 0 and G.flag("read_"+["stone_1","stone_4","stone_6"][i]) else 0.0,1.0-exp(-dt*6))
	if solved:
		sol = minf(1,sol+dt*.8)
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.008,.018,.90*a))
	var S := Color(.82,.85,.95,a)
	draw_circle(c,R[0]+62,Color(.05,.055,.085,a),true,-1,true)
	for i in 3:
		var w = 88.0*(R[0]/330.0)
		var on: float = gl[i]
		draw_arc(c,R[i],0,TAU,120,Color(.10,.11,.17,a).lerp(Color(.24,.07,.09,a),1.0 if drag == i else 0.0),w,true)
		draw_arc(c,R[i]+w/2,0,TAU,120,Color(S.r,S.g,S.b,a*.55),2,true)
		draw_arc(c,R[i]-w/2,0,TAU,120,Color(S.r,S.g,S.b,a*.35),1.4,true)
		for k in 8:
			var an: float = vis[i]+k*TAU/8-PI/2
			var p: Vector2 = c+Vector2.from_angle(an)*R[i]
			var tp := posmod(k,8) == top(i)
			World.draw_moon(self,p,26*(R[0]/330.0)*(1.12 if tp else .92),k,(Color(.72,.84,1) if tp else Color(.55,.57,.68)).lerp(Color(.75,.95,1),on if tp else 0.0)*Color(1,1,1,a))
			if tp and on > .05:
				draw_arc(p,36,0,TAU,40,Color(.65,.85,1,on*a),2.5,true)
		for k in 16:
			var an: float = vis[i]+k*TAU/16
			draw_line(c+Vector2.from_angle(an)*(R[i]+w*.40),c+Vector2.from_angle(an)*(R[i]+w*.48),Color(S.r,S.g,S.b,a*.4),1.4,true)
	draw_circle(c,64*(R[0]/330.0),Color(.55,.06,.07,a*(.55+.45*sol)),true,-1,true)
	draw_arc(c,64*(R[0]/330.0),0,TAU,60,Color(1,.5,.45,a),2,true)
	if sol > 0:
		draw_circle(c,64+sol*900,Color(.7,.85,1,(1-sol)*.35),true,-1,true)
	var y = c.y-R[0]-74
	draw_colored_polygon(PackedVector2Array([Vector2(c.x-15,y),Vector2(c.x+15,y),Vector2(c.x,y+24)]),Color(1,.4,.35,a))
	var t := "Turn the rings"
	draw_string(UI.ftw,Vector2(c.x-UI.ftw.get_string_size(t,0,-1,46).x/2,y-24),t,0,-1,46,Color(1,.9,.88,a))
	# clues already read
	var ox: float = size.x-G.main.hud.sf.z-190
	UI.txtc(self,UI.fi,Vector2(ox+44,c.y-170),"Élodie's paintings",38,Color(1,.7,.65,a),10)
	for i in 3:
		var kn: bool = G.flag("read_"+["stone_1","stone_4","stone_6"][i])
		var p := Vector2(ox+96,c.y-100+i*92)
		for q in i+1:
			draw_line(Vector2(ox+q*13,p.y-14),Vector2(ox+q*13,p.y+14),Color(1,.6,.55,a),3,true)
		if kn:
			World.draw_moon(self,p,24,GOAL[i],Color(.72,.84,1,a))
			draw_arc(p,32,0,TAU,40,Color(.72,.84,1,a*.6),1.5,true)
		else:
			draw_arc(p,24,0,TAU,40,Color(.6,.6,.7,a*.5),1.5,true)
			draw_string(UI.fi,p+Vector2(-7,11),"?",0,-1,34,Color(.7,.7,.8,a*.8))
