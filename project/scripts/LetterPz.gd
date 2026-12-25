class_name LetterPz extends Control
## Touch puzzle: drag the burnt scraps of Élodie's letter back together.
signal done
const TXT := "Margaux,\n\nI am going to Paris in the spring,\nand I am going alone.\nPlease don't be angry.\nYou taught me not to fear the dark,\nand now I would like to see it.\n\nCome to the lake tonight.\nI will bring the lantern.\n\nYour Élodie"
var sv: SubViewport
var P: Array = []
var hold := -1
var ho := Vector2.ZERO
var W := 620.0
var H := 780.0
var org := Vector2.ZERO
var a := 0.0
var fin := false
var glow := 0.0
var k := 1.0
var cols := 2
var rows := 3
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	sv = SubViewport.new()
	sv.size = Vector2i(620,780)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	var bg := ColorRect.new()
	bg.size = Vector2(620,780)
	bg.color = Color(.80,.74,.62)
	sv.add_child(bg)
	var nr := TextureRect.new()
	nr.texture = FX.tex("fab_wool")
	nr.modulate = Color(.72,.62,.46,.35)
	nr.size = bg.size
	nr.stretch_mode = TextureRect.STRETCH_TILE
	sv.add_child(nr)
	var l := UI.para(TXT,UI.fi,38,Color(.13,.07,.09))
	l.remove_theme_color_override("font_shadow_color")
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0))
	l.position = Vector2(48,54)
	l.size = Vector2(540,700)
	sv.add_child(l)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for j in rows:
		for i in cols:
			P.append({"i":i,"j":j,"p":Vector2.ZERO,"r":rng.randf_range(-.5,.5),"ok":false,"lift":0.0,"sx":[-.36,.36,-.40,.42,-.34,.38][j*cols+i],"sy":[-.22,-.26,.05,.02,.27,.25][j*cols+i]})
	resized.connect(lay)
	lay()
	if G.bot:
		(func(): await get_tree().create_timer(.3).timeout; finish()).call()
func home(q) -> Vector2:
	return org+Vector2((q.i+.5)*W/cols,(q.j+.5)*H/rows)*k
func lay() -> void:
	k = minf((size.y-150)/H,1.15)
	org = Vector2(size.x/2-W*k/2,size.y/2-H*k/2+30)
	for q in P:
		if not q.ok:
			var mx := W/cols*k*.5+50.0
			var my := H/rows*k*.5+50.0
			q.p = Vector2(clampf(size.x*(.5+q.sx*.95),mx,size.x-mx),clampf(size.y*(.55+q.sy),my+40.0,size.y-my))
func _gui_input(e: InputEvent) -> void:
	if fin:
		return
	if e is InputEventMouseButton:
		if e.pressed:
			for n in range(P.size()-1,-1,-1):
				var q = P[n]
				if not q.ok and absf(e.position.x-q.p.x) < W/cols*k*.55 and absf(e.position.y-q.p.y) < H/rows*k*.55:
					P.remove_at(n)
					P.append(q)
					hold = P.size()-1
					ho = q.p-e.position
					Snd.play("paper",-8)
					FX.buzz(8,.2)
					break
		elif hold >= 0:
			var q = P[hold]
			hold = -1
			if q.p.distance_to(home(q)) < 95*k:
				q.ok = true
				q.p = home(q)
				Snd.play("page",-3)
				Snd.play("mbox_%d" % (1+randi()%5),-6)
				FX.buzz(22,.5)
				P.erase(q)
				P.insert(0,q)
				if P.all(func(z): return z.ok):
					finish()
	elif e is InputEventMouseMotion and hold >= 0:
		P[hold].p = e.position+ho
func finish() -> void:
	if fin:
		return
	fin = true
	for q in P:
		q.ok = true
	Snd.play("jingle_item",-5)
	await get_tree().create_timer(.4 if G.bot else 3.4).timeout
	done.emit()
func _process(dt: float) -> void:
	a = minf(1,a+dt*2.5)
	if fin:
		glow = minf(1,glow+dt)
	for n in P.size():
		var q = P[n]
		q.lift = lerpf(q.lift,1.0 if n == hold else 0.0,1.0-exp(-dt*14))
		if q.ok:
			q.p = q.p.lerp(home(q),1.0-exp(-dt*14))
			q.r = lerpf(q.r,0.0,1.0-exp(-dt*12))
		elif n == hold:
			q.r = lerpf(q.r,0.0,1.0-exp(-dt*6))
	queue_redraw()
func edge(i: int, j: int, s: int, t: float, vert: bool) -> float:
	return (sin(t*13.0+(i*3+j*5+s))*5.0+sin(t*31.0+(i*7+j*2+s))*3.0)*sin(t*PI) if true else 0.0
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.008,.016,.90*a))
	var t := "Put her words back together"
	draw_string(UI.fi,Vector2(size.x/2-UI.fi.get_string_size(t,0,-1,44).x/2,62),t,0,-1,44,Color(1,.90,.86,a))
	draw_rect(Rect2(org,Vector2(W,H)*k),Color(.8,.75,.68,.07*a))
	draw_rect(Rect2(org,Vector2(W,H)*k),Color(.8,.78,.85,.25*a),false,1.5)
	var pw := W/cols
	var ph := H/rows
	for q in P:
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var n := 14
		var o := Vector2(q.i*pw,q.j*ph)
		var cc := o+Vector2(pw,ph)/2
		for s in 4:
			for m in n:
				var u := float(m)/n
				var b: Vector2
				match s:
					0:
						b = Vector2(u*pw,edge(q.i,q.j,0,u,false) if q.j > 0 else 0.0)
					1:
						b = Vector2(pw+(edge(q.i+1,q.j,7,u,true) if q.i < cols-1 else 0.0),u*ph)
					2:
						b = Vector2((1-u)*pw,ph+(edge(q.i,q.j+1,0,1-u,false) if q.j < rows-1 else 0.0))
					3:
						b = Vector2(edge(q.i,q.j,7,1-u,true) if q.i > 0 else 0.0,(1-u)*ph)
				var w := o+b
				uv.append(w/Vector2(W,H))
				pts.append(q.p+(w-cc).rotated(q.r)*k*(1.0+.05*q.lift))
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p+Vector2(5,8)*(1+q.lift*2.5))
		draw_colored_polygon(sh,Color(0,0,0,.45*a))
		draw_polygon(pts,PackedColorArray([Color(1,1,1,a).lerp(Color(1.15,1.08,.98,a),glow)]),uv,sv.get_texture())
		pts.append(pts[0])
		draw_polyline(pts,Color(.10,.04,.03,a*(1.0-glow*.7)),4.0*k,true)
