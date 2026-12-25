class_name QTE extends Control
## Timed action prompts: tap or swipe before the ring closes. Runs on real time while the world slows.
signal done(ok)
var live := false
var n := 1
var i := 0
var win := 1.0
var t := 0.0
var o := Vector2.ZERO
var lab := ""
var kind := "tap"
var dir := "down"
var pat := ""
var r := 92.0
var pop := 0.0
var good := 0.0
var gp := Vector2.ZERO
var fail := 0.0
var acc := Vector2.ZERO
var base := Vector2.ZERO
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
func start(c: int, l: String, w: float, p: Vector2, pt := "") -> void:
	n = c
	i = 0
	lab = l
	win = w*(1.35 if G.skill("m3") else 1.0)
	base = p
	pat = pt
	live = true
	Engine.time_scale = .16
	FX.stop_t = 0
	next()
func next() -> void:
	t = 0
	pop = 0
	acc = Vector2.ZERO
	Snd.play("qte_open",-3)
	FX.buzz(16,.4)
	var s := size
	var c := Vector2(s.x*(.70 if i%2==0 else .60),s.y*.52)+Vector2(randf_range(-70,70),randf_range(-120,110))
	if i%3 == 1:
		c.x = s.x*randf_range(.28,.40)
	o = c.clamp(Vector2(170,190),s-Vector2(170,170))
	kind = "tap"
	if pat == "down":
		kind = "swipe"
		dir = "down"
	elif pat == "any" and i%2 == 1:
		kind = "swipe"
		dir = ["up","left","right","down"][randi()%4]
func hit() -> void:
	good = 1.0
	gp = o
	Snd.play("qte_hit",-1,1.0+i*.10)
	FX.buzz(30,.8)
	FX.shake(.3)
	i += 1
	if i >= n:
		finish(true)
	else:
		next()
func finish(ok: bool) -> void:
	live = false
	Engine.time_scale = 1.0
	if not ok:
		fail = 1.0
		Snd.play("ui_error",-2)
	done.emit(ok)
func touch(p: Vector2, down: bool) -> void:
	if not live:
		return
	if down:
		acc = Vector2.ZERO
		if kind == "tap" and p.distance_to(o) < r*1.9:
			hit()
func drag(_p: Vector2, rel: Vector2) -> void:
	if not live or kind != "swipe":
		return
	acc += rel
	var d: Vector2 = {"down":Vector2(0,1),"up":Vector2(0,-1),"left":Vector2(-1,0),"right":Vector2(1,0)}[dir]
	if acc.dot(d) > 85 and absf(acc.dot(d.orthogonal())) < 140:
		hit()
func _unhandled_input(e: InputEvent) -> void:
	if live and (e.is_action_pressed("jump") or e.is_action_pressed("use") or e.is_action_pressed("flare")):
		hit()
func _process(dt: float) -> void:
	var rd := dt/maxf(.05,Engine.time_scale)
	good = maxf(0,good-rd*2.6)
	fail = maxf(0,fail-rd*2.0)
	if live:
		t += rd
		pop = lerpf(pop,1.0,1.0-exp(-rd*16))
		if G.bot and t > .12:
			hit()
			return
		if t > win:
			finish(false)
	queue_redraw()
func _draw() -> void:
	if good > 0:
		draw_arc(gp,r*(1.0+(1.0-good)*1.8),0,TAU,64,Color(1,.85,.7,good),5,true)
		draw_circle(gp,r*(1.0+(1.0-good)*.6),Color(1,.6,.45,good*.35),true,-1,true)
	if fail > 0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.6,.02,.02,fail*.25))
	if not live:
		return
	var u := clampf(1.0-t/win,0,1)
	var rr := r*(.6+.4*pop)
	draw_circle(o,rr,Color(.10,.012,.018,.82),true,-1,true)
	draw_arc(o,rr,0,TAU,64,Color(1,.92,.9),3,true)
	draw_arc(o,rr*(1.0+1.25*u),0,TAU,72,Color(1,.24,.2,.35+.65*(1.0-u)),6,true)
	draw_arc(o,rr*1.12,-PI/2,-PI/2+TAU*u,64,Color(1,.72,.45),4,true)
	UI.icon(self,dir if kind == "swipe" else "hand",o,rr*.72,Color(1,.95,.93),4.5)
	var w := UI.ftw.get_string_size(lab,0,-1,54).x
	draw_string_outline(UI.ftw,Vector2(size.x/2-w/2,size.y*.20),lab,0,-1,54,12,Color(0,0,0,.7))
	draw_string(UI.ftw,Vector2(size.x/2-w/2,size.y*.20),lab,0,-1,54,Color(1,.86,.83))
	if n > 1:
		for k in n:
			draw_circle(Vector2(size.x/2+(k-(n-1)/2.0)*34,size.y*.20+34),7,Color(1,.35,.3) if k < i else Color(1,1,1,.3),true,-1,true)
	var sw := "swipe" if kind == "swipe" else "tap"
	w = UI.fi.get_string_size(sw,0,-1,38).x
	draw_string(UI.fi,o+Vector2(-w/2,rr+46),sw,0,-1,38,Color(1,.9,.88))
