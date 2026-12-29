class_name QTE extends Control
## The held breath: the world slows, the colour drains out of everything but blood and moonlight, and one soft light asks for a finger.
## tap it, hold it, or draw the way it points before it goes dark. Runs on real time while the world is slow.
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
var r := 134.0
var pop := 0.0
var good := 0.0
var gp := Vector2.ZERO
var fail := 0.0
var acc := Vector2.ZERO
var base := Vector2.ZERO
var held := -1.0        # how long the finger has rested on the light
var bar := 0.0          # letterbox and drained colour, 0..1
var face := 0.0         # her sister's face in the dark for a moment
var tail := 0.0         # the slow second after a good blow
var swipe_mode := false
var swipe_finger: Variant = null
var swipe_used := false
const SWIPE_CODES := {"left":"<","right":">","up":"^","down":"v"}
const SWIPE_NAMES := {"<":"left",">":"right","^":"up","v":"down"}
const HOLD := .55
var st: Strophe         # the long form: a whole phrase in time with the music
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	st = Strophe.new()
	add_child(st)
	st.over.connect(func(ok): sung(ok))
	resized.connect(refit)
var was_size := Vector2.ZERO
func reset_swipe() -> void:
	if swipe_mode:
		swipe_finger = null
		swipe_used = false
		acc = Vector2.ZERO
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		reset_swipe()
func refit() -> void:
	reset_swipe()
	## the glass was folded while the light burned: it stays in reach
	if was_size.x > 8.0 and size.x > 8.0:
		o = (o/was_size*size).clamp(Vector2(190,230),(size-Vector2(190,230)).max(Vector2(191,231)))
	was_size = size
func sing(w: World, b: Beat, notes: Array, t0: float, o := {}) -> void:
	## starts a phrase; the answer comes with the signal done, as for every other moment
	live = true
	tail = 0.0
	Snd.duck = 1.0
	st.start(w,b,notes,t0,o)
func sung(ok: bool) -> void:
	live = false
	Snd.duck = 0.0
	if FX.stop_t <= 0:
		Engine.time_scale = 1.0
	done.emit(ok)
func start(c: int, l: String, w: float, p: Vector2, pt := "") -> void:
	n = c
	i = 0
	lab = l
	win = w*1.5
	base = p
	pat = pt
	swipe_mode = OS.has_feature("mobile")
	reset_swipe()
	live = true
	tail = 0.0
	Engine.time_scale = .14
	FX.stop_t = 0
	G.main.black(0.0,.12)      # nobody is asked for a finger in the dark
	Snd.duck = 1.0
	Snd.hush(-16.0)
	Snd.play("heartbeat",0,1.0,0.0)
	next()
func next() -> void:
	t = 0
	pop = 0
	held = -1.0
	acc = Vector2.ZERO
	Snd.play("qte_open",-9,.8)
	FX.buzz(16,.4)
	var s := size
	# in reach of the right thumb, then the left: never where the finger already lies
	var c := Vector2(s.x*(.72 if i%2 == 0 else .30),s.y*.52)+Vector2(randf_range(-50,50),randf_range(-90,90))
	o = c.clamp(Vector2(190,230),s-Vector2(190,230))
	kind = "tap"
	if swipe_mode:
		kind = "swipe"
		dir = SWIPE_NAMES[PuzzleRules.swipe_direction(i,str(SWIPE_CODES.get(pat,"")))]
	elif pat in ["down","up","left","right"]:
		kind = "swipe"
		dir = pat
	elif pat == "hold":
		kind = "hold"
	elif pat == "any":
		# a story told by the hand: reach, hold, tear
		kind = ["tap","hold","swipe"][i%3]
		dir = ["up","left","right","down"][randi()%4]
		if i == n-1:
			kind = "swipe"
func hit() -> void:
	if st.live:
		st.poke()
		return
	good = 1.0
	gp = o
	Liquid.dip(gp,.75,560.0,.15)
	Snd.play("qte_hit",-3,.92+i*.12)
	FX.buzz(30,.8)
	FX.shake(.22)
	i += 1
	if i == n-1 and n > 2:
		face = 1.0
		Snd.play("whisper_%d" % (randi()%2),1,.86)
	if i >= n:
		finish(true)
	else:
		next()
func finish(ok: bool) -> void:
	if st.live:
		st.stop(ok)
		return
	live = false
	reset_swipe()
	Snd.duck = 0.0
	Snd.hush(0.0)
	if ok:
		# the world lets go slowly, so the blow is seen
		tail = .34
		Engine.time_scale = .34
		Snd.play("rise",-9,1.5)
	else:
		Engine.time_scale = 1.0
		fail = 1.0
		Snd.play("heartbeat",2,.7,0.0)
	done.emit(ok)
func touch(p: Vector2, down: bool, id := 0) -> void:
	if not live:
		return
	if st.live:
		st.touch(p,down,id)
		return
	if swipe_mode:
		if down and swipe_finger == null:
			swipe_finger = id
			swipe_used = false
			acc = Vector2.ZERO
		elif not down and swipe_finger == id:
			reset_swipe()
		return
	if down:
		acc = Vector2.ZERO
		if p.distance_to(o) < r*2.1:
			if kind == "tap":
				hit()
			elif kind == "hold":
				held = 0.0
	else:
		held = -1.0
func drag(p: Vector2, rel: Vector2, id := 0) -> void:
	if live and st.live:
		st.drag(p,rel,id)
		return
	if not live or kind != "swipe":
		return
	if swipe_mode:
		if swipe_finger != id or swipe_used:
			return
		acc += rel
		if PuzzleRules.swipe_matches(str(SWIPE_CODES[dir]),acc):
			swipe_used = true
			hit()
		elif acc.length() >= 95.0:
			swipe_used = true
		return
	acc += rel
	var d: Vector2 = {"down":Vector2(0,1),"up":Vector2(0,-1),"left":Vector2(-1,0),"right":Vector2(1,0)}[dir]
	if acc.dot(d) > 80 and absf(acc.dot(d.orthogonal())) < 150:
		hit()
func _unhandled_input(e: InputEvent) -> void:
	if live and not st.live and swipe_mode:
		if e.is_action_pressed(dir) and not e.is_echo():
			hit()
		return
	if live and not st.live and (e.is_action_pressed("jump") or e.is_action_pressed("use") or e.is_action_pressed("flare") or e.is_action_pressed("strike")):
		hit()
func _process(dt: float) -> void:
	if swipe_mode and G.main != null and G.main.away:
		reset_swipe()
		return
	var rd := dt/maxf(.05,Engine.time_scale)
	good = maxf(0,good-rd*1.8)
	fail = maxf(0,fail-rd*1.6)
	face = maxf(0,face-rd*1.5)
	bar = lerpf(bar,1.0 if live or tail > 0 else 0.0,1.0-exp(-rd*(9.0 if live else 4.0)))
	if tail > 0:
		tail -= rd
		if tail <= 0 and not live and absf(Engine.time_scale-.34) < .01:
			Engine.time_scale = 1.0
	if live and not st.live:
		t += rd
		pop = lerpf(pop,1.0,1.0-exp(-rd*10))
		if held >= 0:
			held += rd
			if held > HOLD:
				hit()
				return
		if G.bot and t > .12:
			hit()
			return
		if not swipe_mode and t > win and not (held >= 0 and t < win+HOLD):
			finish(false)
	G.main.pm.set_shader_parameter("drain",bar)
	visible = bar > .004 or live or good > 0 or fail > 0 or st.visible
	if visible:
		queue_redraw()
func _draw() -> void:
	var s := size
	var bh := s.y*.085*smoothstep(0,1,bar)
	draw_rect(Rect2(0,0,s.x,bh),Color(.002,.003,.007))
	draw_rect(Rect2(0,s.y-bh,s.x,bh),Color(.002,.003,.007))
	if face > 0:
		var fa := sin(clampf(face,0,1)*PI)*.42
		var tx := FX.tex("po_elodie_sad")
		var fh := s.y*.92
		var fw := fh*tx.get_width()/tx.get_height()
		draw_texture_rect(tx,Rect2(s.x*.5-fw*.5,s.y*.06+face*14.0,fw,fh),false,Color(.70,.82,1.0,fa))
	if good > 0:
		var u := 1.0-good
		UI.dot(self,gp,r*(1.4+3.4*u),Color(.80,.88,1.0,good*good*.55))
		for k in 3:          # the drop has fallen: waves run out from it
			var v := clampf(u*1.25-k*.16,0.0,1.0)
			if v > 0.0 and v < 1.0:
				Liquid.ripple(self,gp,r*(.45+3.6*(1.0-pow(1.0-v,1.8))),r*(.13+.22*v),Color(.86,.93,1.0,(1.0-v)*(1.0-v)*(.95-.25*k)),1.0,k*2.0)
		Liquid.pool(self,gp,r*.62*(1.0-u*u),Color(1,1,1,good*good),1.0,1.4)
	if fail > 0:
		UI.dot(self,s*.5,s.x*.9,Color(.35,.01,.01,fail*.45),s.y*.95)
	if not live or st.live:
		return
	var u := 1.0 if swipe_mode else clampf(1.0-t/win,0,1)
	var on := smoothstep(0,1,pop)
	if swipe_mode:
		# A fixed, high-contrast instruction; swipe anywhere, no shrinking timer.
		SwipePrompt.show(self,dir,i+1,n,on)
		return
	var fl := 1.0+.06*sin(t*13.0)*(1.0-u)
	# the light it stands in shrinks and warms as the moment runs out
	UI.dot(self,o,r*2.6,Color(.004,.006,.016,.72*on))
	var c := Color(.70,.82,1.0).lerp(Color(1.0,.50,.40),smoothstep(.45,.0,u))
	UI.dot(self,o,r*(1.6+1.5*u)*fl,Color(c.r,c.g,c.b,(.26+.26*(1.0-u))*on))
	# a wave closes in on it: when it arrives the moment is over
	Liquid.ripple(self,o,r*lerpf(1.02,2.75,u),r*lerpf(.10,.26,u),Color(c.r,c.g,c.b,.95*on),1.0+.8*(1.0-u),1.0)
	if kind == "hold":
		Liquid.fill(self,o,r*.94*fl,Color(c.r,c.g,c.b,.95*on),clampf(maxf(held,0.0)/HOLD,0.0,1.0),1.0+(1.6 if held >= 0 else 0.0))
	else:
		Liquid.pool(self,o,r*.86*fl,Color(c.r*.80,c.g*.80,c.b*.86,.62*on),1.3,1.3)
	var io := o
	if kind == "swipe":
		var d: Vector2 = {"down":Vector2(0,1),"up":Vector2(0,-1),"left":Vector2(-1,0),"right":Vector2(1,0)}[dir]
		for k in 3:
			var ph := fposmod(t*1.6-k*.22,1.0)
			UI.icon(self,dir,o+d*(ph*150.0-50.0),r*.62,Color(1,1,1,on*sin(ph*PI)))
		io = o
	else:
		UI.icon(self,"hand",io,r*(.62-.10*sin(t*6.0)),Color(1,1,1,.95*on))
	var translated := I18n.tr_text(lab)
	var w := UI.text_size(UI.fi,translated,58).x
	UI.dot(self,Vector2(s.x/2,bh+92),w*.5+190,Color(.004,.006,.016,.75*bar),84)
	if I18n.contains_arabic(translated):
		UI.txtc(self,UI.fi,Vector2(s.x/2,bh+112),translated,58,Color(.94,.95,1.0,bar),0)
	else:
		UI.spaced(self,lab,Vector2(s.x/2,bh+112),58,Color(.94,.95,1.0,bar),5.0,false,UI.fi)
	if n > 1:
		for k in n:
			var q := Vector2(s.x/2+(k-(n-1)/2.0)*46,bh+150)
			UI.dot(self,q,20,Color(.70,.80,1.0,.85*bar if k < i else .22*bar))
			if k < i:
				UI.dot(self,q,8,Color(1,1,1,bar))
	var sw: String = "Swipe "+dir.capitalize() if swipe_mode else Desk.qte_word(kind,dir)
	UI.dot(self,o+Vector2(0,r*1.42),130,Color(.004,.006,.016,.7*on),50)
	UI.txtc(self,UI.fi,o+Vector2(0,r*1.42+14),sw,46,Color(.95,.96,1.0,on),0)
