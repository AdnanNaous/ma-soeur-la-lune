extends Node
## Keys, mouse, gamepad, and the window on a computer. The only place that knows which key does what.
## Everything ends in the same functions the touch buttons use (Hud.press, QTE.touch, QTE.drag, Dlg.adv, a click on a word),
## so a rule of the game is written once. The game asks here:
##   Desk.mode                 "touch", "key" or "pad": what the player used last
##   Desk.hands                1 while the touch controls are on the glass, 0 without them (it fades)
##   Desk.words(text)          a sentence written for fingers, said for this player ("tap" becomes "press E")
##   Desk.name_of(action)      "E", "Left mouse", "RB" ...
##   Desk.sign_(ci,action,..)  the sign of an action: the picture on the touch button, or the name of the key
## A test run (any argument in the editor) keeps the fingers; --desk or --desk=pad shows the computer version.
const KEYS := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],
	"strike":[KEY_J,KEY_X],"flare":[KEY_L,KEY_F],"dash":[KEY_SHIFT,KEY_K,KEY_C],"use":[KEY_E,KEY_ENTER,KEY_KP_ENTER],"menu":[KEY_ESCAPE,KEY_TAB]}
const MOUSE := {MOUSE_BUTTON_LEFT:"strike",MOUSE_BUTTON_RIGHT:"flare",MOUSE_BUTTON_XBUTTON1:"dash",MOUSE_BUTTON_XBUTTON2:"dash"}
const PAD := {JOY_BUTTON_A:"jump",JOY_BUTTON_X:"strike",JOY_BUTTON_Y:"use",JOY_BUTTON_B:"dash",JOY_BUTTON_LEFT_SHOULDER:"dash",JOY_BUTTON_RIGHT_SHOULDER:"flare",
	JOY_BUTTON_START:"menu",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"}
const TRIG := {JOY_AXIS_TRIGGER_RIGHT:"flare",JOY_AXIS_TRIGGER_LEFT:"dash"}
const DIR := {"left":Vector2(-1,0),"right":Vector2(1,0),"up":Vector2(0,-1),"down":Vector2(0,1)}
const FED := ["strike","flare","dash"]     # these go through Hud.press, which knows if the button is there yet
const WALK := .5                           # how far the stick is pushed when Ctrl is held
signal changed
var mode := "touch"
var hands := 1.0
var pc := false              # this machine is a computer
var lock := false            # a test run with fingers: no key and no mouse changes anything
var first := false           # nobody has ever changed a setting on this machine
var K := {}                  # physical key -> action
var down := {}               # physical keys held right now
var held := {}               # actions this file holds down for the player
var fed := {"left":0.0,"right":0.0}
var last_x := 0
var stick := Vector2.ZERO
var stick2 := Vector2.ZERO
var trig := {}
var cx := ""
var full_on := false
var w_on := false
# the light that stands for the mouse when there is none
var virt := false            # keys or a gamepad move through the menu, not the mouse
var ptr := Vector2.ZERO
var pdown := false
var cur: Control = null      # the word that is lit
var at := Vector2.ZERO       # where it was, if the page is written again
var T: Array = []            # everything that can be chosen now
var free := false            # a puzzle under the hand: the light moves freely
var glass: Control = null    # the page that takes the click in the middle of the screen
var scan_t := 0.0
var had := false
var rep := 0.0
var quiet := 0.0             # seconds since the mouse moved
var mine := false            # an event this file sent by itself
var light: Light
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pc = not OS.has_feature("mobile") and not OS.has_feature("web")
	var args := OS.get_cmdline_user_args()
	var want := ""
	for a in args:
		if a.begins_with("--desk"):
			want = a.trim_prefix("--desk").trim_prefix("=")
			want = "pad" if want == "pad" else "key"
	lock = want == "" and OS.has_feature("editor") and not args.is_empty()
	var c = SettingsStore.read(G.CFG)
	first = c == null
	G.cfg["full"] = bool(c.get("full",true)) if c is Dictionary else true
	G.cfg["wjump"] = bool(c.get("wjump",false)) if c is Dictionary else false
	bind()
	var l := CanvasLayer.new()
	l.layer = 110
	add_child(l)
	light = Light.new()
	l.add_child(light)
	if pc and not lock:
		if first:
			# Suggest a conservative preset, not Extreme, on a new desktop.
			G.cfg.quality = Q.guess()
			G.cfg.fps = DesktopQuality.fps_for(G.cfg.quality)
			if G.cfg.has("hz"):
				G.cfg.hz = false
		full_on = G.cfg.full and not OS.has_feature("editor")
		if not OS.has_feature("editor"):
			window.call_deferred()
		pointer()
		get_window().min_size = Vector2i(960,540)
		get_window().size_changed.connect(func(): skip_word.call_deferred())
		go("key" if want == "" else want)
	for a in args:
		if a.begins_with("--desk-test") and ResourceLoader.exists("res://scripts/DeskTest.gd"):
			add_child(load("res://scripts/DeskTest.gd").new())
	# the first to hear every key, before the game does
	get_tree().root.move_child.call_deferred(self,-1)
func top_quality() -> int:
	return (load("res://scripts/Q.gd").NAMES as Array).size()-1 if ResourceLoader.exists("res://scripts/Q.gd") else 3
# ------------------------------------------------------------------ keys
func bind() -> void:
	w_on = G.cfg.wjump
	K.clear()
	for a in KEYS:
		if InputMap.has_action(a):
			InputMap.erase_action(a)
		InputMap.add_action(a,.3)
		for k in KEYS[a]:
			K[k] = a
	if w_on:
		K[KEY_W] = "jump"
	for k in K:
		if not K[k] in FED and not K[k] in ["left","right"]:   # those two are told how far, see walk()
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(K[k],e)
	for b in PAD:
		if not PAD[b] in FED:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(PAD[b],e)
	for a in DIR:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_X if DIR[a].x != 0 else JOY_AXIS_LEFT_Y
		e.axis_value = DIR[a].x+DIR[a].y
		InputMap.action_add_event(a,e)
func go(n: String) -> void:
	if n == mode:
		return
	mode = n
	if pc:
		# with a mouse a click is a click. Only fingers are fingers
		Input.emulate_touch_from_mouse = n == "touch"
	virt = n == "pad"
	quiet = 0.0
	# what a finger still held is let go. Nothing else: the first push of a stick or a cross is a step already
	if n != "touch" and G.main and G.main.hud and (G.main.hud.stick_id >= 0 or G.main.hud.B.values().any(func(b): return b.id >= 0)):
		G.main.hud.release_all()
	skip_word()
	changed.emit()
func skip_word() -> void:
	var m = G.main
	if m == null or m.get("skip_btn") == null or m.hud == null:
		return
	var b: UI.Btn = m.skip_btn
	b.text = "Skip" if mode == "touch" else I18n.fmt("%s  ·  Skip",I18n.tr_text(name_of("menu")))
	b.size.x = 150.0 if mode == "touch" else 260.0
	b.position.x = m.lsize.x-m.hud.sf.z-20.0-b.size.x
func ctx() -> String:
	## what a key means now
	var m = G.main
	if m == null or m.get("hud") == null or m.get("qte_ui") == null or m.get("dlg") == null:
		return "wait"
	if m.qte_ui.live:
		return "qte"
	if m.paused or m.menu != null and is_instance_valid(m.menu):
		return "point"
	if m.dlg.live:
		return "talk" if m.dlg.ch.is_empty() else "point"
	if m.hud.active():
		return "play"
	return "point"
func device(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		go("touch")
	elif e is InputEventKey and e.pressed:
		go("key")
	elif e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 1.0:
		if pc or mode != "touch":
			go("key")
			virt = false
	elif e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > .5:
		go("pad")
func _input(e: InputEvent) -> void:
	if mine or lock:
		return
	if e is InputEventKey and pc and e.pressed and not e.echo and (e.keycode == KEY_F11 or e.keycode == KEY_ENTER and e.alt_pressed):
		G.cfg.full = not full_on
		G.save_cfg()
		get_viewport().set_input_as_handled()
		return
	device(e)
	if mode == "touch":
		return
	var c := ctx()
	if e is InputEventMouseMotion:
		quiet = 0.0
		if not virt:
			ptr = e.position
		if c == "play":
			G.main.lens.wipe(e.position/view(),7.5)
		elif c == "qte" and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			G.main.qte_ui.drag(e.position,e.relative)
		return
	if e is InputEventMouseButton:
		if c == "point":
			if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and is_instance_valid(glass) and glass is Epilogue.Sheet:
				glass.drag += 110.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -110.0
			return
		if MOUSE.has(e.button_index):
			press(MOUSE[e.button_index],e.pressed,c,true)
			get_viewport().set_input_as_handled()
		return
	var a := ""
	var on := false
	if e is InputEventKey:
		a = K.get(e.physical_keycode if e.physical_keycode else e.keycode,"")
		on = e.pressed
		if e.echo:
			if c == "point" and a in DIR:
				press(a,true,c)
			if c != "play":
				get_viewport().set_input_as_handled()
			return
		if a != "":
			if on:
				down[e.physical_keycode if e.physical_keycode else e.keycode] = a
				if a in ["left","right"]:
					last_x = -1 if a == "left" else 1
			else:
				down.erase(e.physical_keycode if e.physical_keycode else e.keycode)
	elif e is InputEventJoypadButton:
		a = PAD.get(e.button_index,"")
		on = e.pressed
	elif e is InputEventJoypadMotion:
		motion(e,c)
		return
	if a != "" and press(a,on,c):
		get_viewport().set_input_as_handled()
func motion(e: InputEventJoypadMotion, c: String) -> void:
	if TRIG.has(e.axis):
		var on: bool = e.axis_value > (.35 if trig.get(e.axis,false) else .55)
		if on != trig.get(e.axis,false):
			trig[e.axis] = on
			press(TRIG[e.axis],on,c)
		return
	var was := flick()
	match e.axis:
		JOY_AXIS_LEFT_X:
			stick.x = e.axis_value
		JOY_AXIS_LEFT_Y:
			stick.y = e.axis_value
		JOY_AXIS_RIGHT_X:
			stick2.x = e.axis_value
		JOY_AXIS_RIGHT_Y:
			stick2.y = e.axis_value
	var d := flick()
	if d != was and d != "":
		if c == "qte":
			swipe(d)
		elif c == "point" and not free:
			rep = .42
			move(d)
	if c == "qte":
		get_viewport().set_input_as_handled()
func flick() -> String:
	## the way the stick points, once it is far enough out
	if stick.length() < .6:
		return ""
	if absf(stick.x) > absf(stick.y):
		return "left" if stick.x < 0 else "right"
	return "up" if stick.y < 0 else "down"
func press(a: String, on: bool, c: String, mouse := false) -> bool:
	## one key, button or trigger. True: nobody else needs to hear of it
	var m = G.main
	if not on and held.has(a):
		let(a)
		if c == "play":
			return true
	match c:
		"play":
			if a in FED:
				if on and m.hud.vis(a):
					held[a] = true
					m.hud.press(a,true)
				return true
			walk()
			return false     # jump, use, menu, up, down: the game reads them itself
		"qte":
			if DIR.has(a) and not mouse:
				if on:
					swipe(a)
			elif a != "menu" or mouse:
				m.qte_ui.touch(m.qte_ui.o,on)
			return true
		"talk":
			if on and (mouse or a in FED):
				m.dlg.adv()
				return true
			return a in FED
		"point":
			if DIR.has(a) and a != "":
				if on:
					rep = .42
					if not free:
						move(a)
					virt = true
				return true
			if a == "menu" or a == "dash" and mode == "pad":
				if on and not menu_open():
					back()
					return true
				if on and a == "dash":
					menu_open().close()
				return a == "dash"
			if a in ["jump","use"]:
				click(on)
				return true
			return a in FED
	return false
func let(a: String) -> void:
	held.erase(a)
	Input.action_release(a)
func swipe(d: String) -> void:
	var q: QTE = G.main.qte_ui
	if q.live and q.kind == "swipe":
		q.acc = Vector2.ZERO
		q.drag(q.o,DIR[d]*130.0)
func walk() -> void:
	## the keys push the same stick a thumb does. Ctrl: not so far, so she walks
	var x := 0
	if ctx() == "play" and mode != "touch":
		var l := "left" in down.values()
		var r := "right" in down.values()
		x = last_x if l and r else (-1 if l else (1 if r else 0))
	for a in fed:
		var v := (WALK if Input.is_physical_key_pressed(KEY_CTRL) else 1.0) if x == int(DIR[a].x) else 0.0
		if v > 0.0 and (fed[a] != v or not Input.is_action_pressed(a)):
			Input.action_press(a,v)
		elif v == 0.0 and fed[a] > 0.0:
			Input.action_release(a)
		fed[a] = v
# ------------------------------------------------------------------ menus, puzzles, pages: one light instead of a mouse
func view() -> Vector2:
	return get_viewport().get_visible_rect().size
func menu_open() -> Menu:
	var n: Node = T[0] if not T.is_empty() and is_instance_valid(T[0]) else null
	while n:
		if n is Menu:
			return n
		n = n.get_parent()
	return null
func gather(n: Node, layer: int, a: float, L: Array) -> void:
	if n is SubViewport:
		return
	if n is CanvasLayer:
		if not n.visible:
			return
		layer = n.layer
	elif n is CanvasItem:
		if not n.visible:
			return
		a *= n.modulate.a
		if n is Control and n.mouse_filter == Control.MOUSE_FILTER_STOP and n.size.x > 4.0 and not n.is_queued_for_deletion():
			L.append([layer*100000+L.size(),n,n.get_global_rect(),a])
	for c in n.get_children():
		gather(c,layer,a,L)
func scan() -> void:
	## what lies on top, and what of it can be chosen
	T = []
	free = false
	glass = null
	if G.main == null:
		return
	var L: Array = []
	gather(G.main,0,1.0,L)
	L.sort_custom(func(x,y): return x[0] < y[0])
	var mid := view()*.5
	for q in L:
		if (q[1].has_signal("tapped") or q[1].has_signal("moved")):
			if q[3] < .12:
				continue
			var top: Control = null
			for z in L:
				if (z[2] as Rect2).has_point((q[2] as Rect2).get_center()):
					top = z[1]
			if top == q[1]:
				T.append(q[1])
		elif (q[2] as Rect2).has_point(mid):
			glass = q[1]
	free = glass != null and glass.has_method("_gui_input")
	if cur != null and (not is_instance_valid(cur) or not cur in T):
		cur = null
		if virt and not T.is_empty() and at != Vector2.ZERO:   # the page was written again: stay near the same place
			var bd := 1e9
			for t in T:
				var d: float = t.get_global_rect().get_center().distance_to(at)
				if d < bd:
					bd = d
					cur = t
	if virt and cur == null and not free and not T.is_empty():
		pick(T[0],false)
func pick(c: Control, sound := true) -> void:
	if c != cur and sound:
		Snd.play("ui_tap",-22,1.3)
	cur = c
	at = c.get_global_rect().get_center()
	ptr = at
func scroll_focus(d: String) -> bool:
	# Scrollable settings hide offscreen rows from the ordinary geometric
	# scan. For vertical navigation within one page, reach the next authored
	# row before picking it, so keyboard and gamepad can access every option.
	if not pc or d not in ["up","down"] or not is_instance_valid(cur):
		return false
	var parent := cur.get_parent()
	var page := parent.get_parent() as Menu.Page if parent else null
	if not is_instance_valid(page) or parent != page.inner or page.most <= 0.0:
		return false
	var rows: Array[Control] = []
	for child in parent.get_children():
		if child is Control and not child.is_queued_for_deletion() and (child.has_signal("tapped") or child.has_signal("moved")):
			rows.append(child)
	var at_row := rows.find(cur)
	var next := at_row+(-1 if d == "up" else 1)
	if at_row < 0 or next < 0 or next >= rows.size():
		return false
	page.v = 0.0
	page.reach(rows[next])
	page._process(0.0)
	if not rows[next].visible:
		return false
	pick(rows[next])
	return true
func title_step(d: String) -> bool:
	# Root-title choices follow authored order, even when Windows adds an
	# Updates button and the menu wraps onto two rows. Do not route modal
	# pages (including the real unseen-patch-note page) through this path.
	if not pc or mode == "touch" or not DIR.has(d) or not is_instance_valid(G.main):
		return false
	var title = G.main.tscreen
	if not is_instance_valid(title) or title.gone or title.reading or is_instance_valid(title.sub) or is_instance_valid(title.ask):
		return false
	var choices: Array[Control] = []
	for word in title.b:
		if is_instance_valid(word) and word in T:
			choices.append(word)
	if choices.is_empty():
		return false
	var current := choices.find(cur)
	if current < 0:
		current = choices.find(get_viewport().gui_get_focus_owner())
	pick(choices[TitleLaunchPolicy.next_index(choices.size(),current,d)])
	return true
func move(d: String) -> void:
	virt = true
	scan()
	if title_step(d):
		return
	if T.is_empty():
		return
	if cur == null:
		pick(T[0])
		return
	if scroll_focus(d):
		return
	if cur.has_signal("moved") and d in ["left","right"]:
		cur.set("v",clampf(cur.get("v")+(cur.get("hi")-cur.get("lo"))*.05*DIR[d].x,cur.get("lo"),cur.get("hi")))
		cur.emit_signal("moved",cur.get("v"))
		cur.set("h",1.0)
		return
	var o := cur.get_global_rect().get_center()
	var v: Vector2 = DIR[d]
	var b: Control = null
	var far: Control = null
	var bd := 1e9
	var fd := 0.0
	for t in T:
		if t == cur:
			continue
		var r: Rect2 = t.get_global_rect()
		var q := r.get_center()-o
		# a long row is as near as its nearest part
		var side := maxf(0.0,absf(q.dot(v.orthogonal()))-(r.size.x if v.x == 0 else r.size.y)*.5)
		var al := q.dot(v)
		if al > 8.0:
			var s := al+side*2.4
			if s < bd:
				bd = s
				b = t
		elif v.x == 0 and side < 40.0 and -al > fd:
			fd = -al
			far = t
	if b == null:
		b = far
	if b == null and v.x == 0:      # all words stand in one row: up and down go along it as well
		var i := T.find(cur)+int(v.y)
		b = T[posmod(i,T.size())]
	if b:
		pick(b)
func click(on: bool) -> void:
	if on:
		scan()
		if not free and not T.is_empty():
			if cur == null:
				virt = true
				pick(T[0])
				return
			if cur.has_signal("moved"):
				return
			ptr = cur.get_global_rect().get_center()
	if on != pdown:
		pdown = on
		send(on)
func send(on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	e.pressed = on
	e.position = ptr
	e.global_position = ptr
	mine = true
	get_viewport().push_input(e,true)
	mine = false
func glide(v: Vector2) -> void:
	var was := ptr
	ptr = (ptr+v).clamp(Vector2(8,8),view()-Vector2(8,8))
	var e := InputEventMouseMotion.new()
	e.position = ptr
	e.global_position = ptr
	e.relative = ptr-was
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pdown else 0
	mine = true
	get_viewport().push_input(e,true)
	mine = false
func back() -> void:
	## out of a painted scene, a puzzle or the letter, if it has a word for that
	var m = G.main
	if m.cine and m.cine.on:
		if m.skip_btn.visible:
			m.skip_btn.tapped.emit()
		return
	scan()
	for t in T:
		if t is UI.Btn and t.text in ["Leave","Close","Skip"]:
			t.tapped.emit()
			return
# ------------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	var rd := minf(dt/maxf(.05,Engine.time_scale),.1)
	hands = move_toward(hands,1.0 if mode == "touch" else 0.0,rd*4.0)
	if lock:
		return
	if pc and not OS.has_feature("editor") and G.cfg.full != full_on:
		full_on = G.cfg.full
		window()
	if G.cfg.wjump != w_on:
		bind()
	quiet += rd
	var c := ctx()
	if c != cx:
		if cx == "wait":
			skip_word()
		cx = c
		cur = null
		at = Vector2.ZERO
		scan_t = 0.0
		if virt:
			ptr = view()*.5
		if pdown:
			pdown = false
			send(false)
	if mode == "touch":
		return
	if c != "play":
		for a in held.keys():
			let(a)
	walk()
	if c == "play" and stick2.length() > .25:
		G.main.lens.wipe(Vector2(.5,.5)+stick2*.5,9.0)
	if not is_instance_valid(glass) and had:      # a page that is gone cannot be asked what it was: look again at once
		glass = null
		scan_t = 0.0
	had = is_instance_valid(glass)
	if c == "point":
		scan_t -= rd
		if scan_t <= 0.0:
			scan_t = .15
			scan()
		var s := stick if stick.length() > .22 else Vector2.ZERO
		for a in down.values():
			if DIR.has(a):
				s += DIR[a]*.8
		s = s.limit_length(1.0)
		if glass is Epilogue.Sheet:
			glass.drag -= s.y*rd*700.0
		elif free and s != Vector2.ZERO:
			virt = true
			glide(s*s.length()*rd*1150.0*view().y/1080.0)
		elif not free and flick() != "":
			rep -= rd
			if rep < 0.0:
				rep = .13
				move(flick())
		# the word under the light, or under the mouse, wakes up a little
		var over: Control = cur if virt else get_viewport().gui_get_hovered_control()
		if over and is_instance_valid(over) and (over.has_signal("tapped") or over.has_signal("moved")) and over.get("h") != null:
			over.set("h",maxf(over.get("h"),.62))
	cursor(c)
	light.queue_redraw()
func story_page() -> bool:
	## the credits and her letter: nothing there needs a mouse
	return is_instance_valid(glass) and (glass is Epilogue or glass is Epilogue.Sheet)
func shows() -> bool:
	## the light is only drawn where it can go anywhere
	return mode != "touch" and not lock and virt and cx == "point" and free and not story_page()
func cursor(c: String) -> void:
	if not pc:
		return
	var see = c == "point" and not virt and (quiet < 2.5 or not T.is_empty() and not G.main.cine.on or free and not story_page())
	var w := Input.MOUSE_MODE_VISIBLE if see else (Input.MOUSE_MODE_CONFINED_HIDDEN if full_on and get_window().has_focus() else Input.MOUSE_MODE_HIDDEN)
	if Input.mouse_mode != w:
		Input.mouse_mode = w
func release_on_focus_loss() -> void:
	# A release can arrive while another application has focus. Reset
	# only the game's existing action states; no OS input injection.
	down.clear()
	for a in held.keys():
		let(a)
	for a in KEYS:
		if InputMap.has_action(a):
			Input.action_release(a)
	fed = {"left":0.0,"right":0.0}
	stick = Vector2.ZERO
	stick2 = Vector2.ZERO
	trig.clear()
	last_x = 0
	rep = 0.0
func _notification(w: int) -> void:
	if not pc or lock:
		return
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_on_focus_loss()
		if G.main and G.main.get("world") and ctx() == "play":
			G.main.open_menu()       # nobody dies while they answer the door
	elif w == NOTIFICATION_WM_CLOSE_REQUEST:
		if G.main and G.main.get("playing"):
			G.save()
		G.save_cfg()
# ------------------------------------------------------------------ the window
func window() -> void:
	var w := get_window()
	if full_on:
		w.mode = Window.MODE_FULLSCREEN
		return
	w.mode = Window.MODE_WINDOWED
	var r := DisplayServer.screen_get_usable_rect(w.current_screen)
	var s := Vector2(r.size)*.82
	s = Vector2(minf(s.x,s.y*16.0/9.0),minf(s.y,s.x*9.0/16.0))
	w.size = Vector2i(s)
	w.position = r.position+(r.size-Vector2i(s))/2
func pointer() -> void:
	## the mouse is a small cold light, like everything that can be touched here
	if DisplayServer.get_name() == "headless":
		return
	var n := clampi(int(DisplayServer.screen_get_size().y*.045),40,120)
	var im := Image.create(n,n,false,Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x+.5-n*.5,y+.5-n*.5).length()/(n*.5)
			var core := smoothstep(.24,.14,d)
			var ring := smoothstep(.46,.20,d)*.62        # night around it, so it is seen on snow too
			var glow := pow(maxf(0.0,1.0-d),2.2)*.55
			var a := clampf(core+ring*(1.0-core)+glow*.5,0.0,1.0)
			var b := clampf(core+glow*.5,0.0,1.0)/maxf(a,.001)
			im.set_pixel(x,y,Color(.03+.90*b,.04+.91*b,.09+.91*b,a))
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(im),Input.CURSOR_ARROW,Vector2(n,n)*.5)
func rumble(ms: int, amp: float) -> void:
	if mode == "pad":
		for i in Input.get_connected_joypads():
			Input.start_joy_vibration(i,amp*.35,amp*.55,ms*.001)
# ------------------------------------------------------------------ names and sentences
const NAMES := {"left":"A","right":"D","up":"W","down":"S","jump":"Space","strike":"Left mouse","flare":"Right mouse","dash":"Shift","use":"E","menu":"Esc"}
const PADS := {"xbox":{"jump":"A","strike":"X","use":"Y","dash":"B","flare":"RB","menu":"Menu"},"ps":{"jump":"Cross","strike":"Square","use":"Triangle","dash":"Circle","flare":"R1","menu":"Options"},
	"nin":{"jump":"B","strike":"Y","use":"X","dash":"A","flare":"R","menu":"Plus"}}
func pad_kind() -> String:
	var n := ""
	for i in Input.get_connected_joypads():
		n = Input.get_joy_name(i).to_lower()
		break
	for q in ["ps3","ps4","ps5","dualshock","dualsense","playstation","sony"]:
		if q in n:
			return "ps"
	return "nin" if "nintendo" in n or "switch" in n or "joy-con" in n else "xbox"
func name_of(a: String, m := "") -> String:
	## what stands on the key for this action, on the keyboard that is really there
	if (m if m != "" else mode) == "pad":
		return PADS[pad_kind()].get(a,{"left":"Left","right":"Right","up":"Up","down":"Down"}.get(a,a))
	if a == "up" and w_on:
		return "Up arrow"
	if a in DIR and DisplayServer.get_name() != "headless":
		var s := OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(KEYS[a][0]))
		if s.length() == 1:
			return s
	return NAMES.get(a,a)
func spoken(a: String) -> String:
	## the same inside a sentence
	if mode == "pad":
		return {"left":"the left stick","right":"the left stick","up":"the stick up","down":"the stick down"}.get(a,name_of(a))
	return {"strike":"the left mouse button","flare":"the right mouse button"}.get(a,name_of(a))
## [as it is written for fingers, keyboard and mouse, gamepad]. Longer sentences first
const SAY := [
	["Left thumb: walk. Push further to run.","{left} and {right}: walk. Hold Ctrl to go slowly and quietly.","Left stick: walk. Push further to run."],
	["Left thumb. Push further to run.","{left} and {right}. Hold Ctrl to go slowly.","Left stick. Push further to run."],
	["Left thumb: walk.","{left} and {right}: walk.","Left stick: walk."],
	["tap the eye","press {use}","press {use}"],
	["Hold the lantern button until","Hold {strike} until","Hold {strike} until"],
	["Hold the lantern button","Hold {strike}","Hold {strike}"],
	["Tap the lantern button","Press {strike}","Press {strike}"],
	["Push the stick up and tap","Hold {up} and press {strike}","Push the stick up and press {strike}"],
	["Push up and tap","Hold {up} and press {strike}","Push up and press {strike}"],
	["In the air, pull down and tap","In the air, hold {down} and press {strike}","In the air, pull down and press {strike}"],
	["Up and tap throws","{up} and {strike}: that throws","Up and {strike} throws"],
	["Down and tap in the air falls","{down} and {strike} in the air: she falls","Down and {strike} in the air falls"],
	["Tap to strike, hold to strike hard","{Strike}: strike. Hold it: strike hard","{strike}: strike. Hold it: strike hard"],
	["Tap for three blows","{Strike}: three blows","{strike}: three blows"],
	["touch the light: tap it, hold it, or swipe the way it points","look for the light: click, hold, or press the arrow it points to","look for the light: press {jump}, hold it, or push the stick the way it points"],
	["tap the light, hold it, or swipe the way it points","click, hold, or press the arrow it points to","press {jump}, hold it, or push the stick the way it points"],
	["tap it, hold it, or swipe the way it points","click, hold, or press the arrow it points to","press {jump}, hold it, or push the stick the way it points"],
	["Hold the stick down","Hold {down}","Hold the stick down"],
	["Pull the stick down","Hold {down}","Pull the stick down"],
	["Pull the left thumb down","Hold {down}","Pull the left stick down"],
	["Wipe the blood from the glass with your finger","Move the mouse to wipe the blood from the glass","Wipe the blood from the glass with the right stick"],
	["Wipe the glass with your finger","Move the mouse to wipe the glass","Wipe the glass with the right stick"],
	["Turn the rings with your finger","Turn the rings with the mouse","Hold {jump} and turn the rings with the stick"],
	["Press jump again","Press {jump} again","Press {jump} again"],
	["tap to continue","press {jump}","press {jump}"],
	["If it glows, you can touch it.","If it glows, go there and press {use}.","If it glows, go there and press {use}."],
	["Tap ","Press {strike} ","Press {strike} "],[" tap:"," press {strike}:"," press {strike}:"],[" with your finger"," with the mouse"," with the stick"]]
func words(s: String) -> String:
	if mode == "touch" or s == "":
		return s
	var i := 2 if mode == "pad" else 1
	var o := s
	# A whole narrative sentence is translated first. For keyboard/gamepad,
	# replace the translated touchscreen phrases with translated device phrases.
	# Keep the English source transformation exactly as authored otherwise.
	if I18n.is_arabic():
		var display := I18n.tr_text(s)
		if display != s:
			o = display
			for q in SAY:
				var touch_phrase := I18n.tr_text(q[0])
				if touch_phrase in o:
					o = o.replace(touch_phrase,I18n.tr_text(q[i]))
			for a in KEYS:
				o = o.replace("{"+a+"}",I18n.tr_text(spoken(a)))
			o = o.replace("{Strike}",I18n.tr_text(spoken("strike")))
			return o
	for q in SAY:
		if q[0] in o:
			o = o.replace(q[0],q[i])
	if "{" in o:
		for a in KEYS:
			o = o.replace("{"+a+"}",spoken(a))
		var st := spoken("strike")
		o = o.replace("{Strike}",st.left(1).to_upper()+st.substr(1))
	return o
func qte_word(kind: String, dir: String) -> String:
	## under the light of a slow moment
	if mode == "touch":
		return kind
	if mode == "pad":
		return {"tap":name_of("jump"),"hold":I18n.fmt("hold %s",I18n.tr_text(name_of("jump"))),"swipe":I18n.fmt("stick %s",I18n.tr_text(dir))}.get(kind,kind)
	return {"tap":"click","hold":"hold the button","swipe":dir+" arrow"}.get(kind,kind)
func sign_(ci: CanvasItem, a: String, o: Vector2, r: float, c: Color, w := 2.4) -> void:
	## the picture of the button, or the name of the key; the name ends where the picture would
	if mode == "touch" or not KEYS.has(a):
		UI.icon(ci,a,o,r,c,w)
		return
	var z := int(r*1.25)
	var s := name_of(a)
	var x := UI.text_size(UI.fi,s,z).x
	cap(ci,o+Vector2(r-x*.5,0),a,c.a,z)
func cap(ci: CanvasItem, o: Vector2, a: String, k: float, z := 36) -> void:
	## the name of a key in a little cold light, without a frame
	var s := name_of(a)
	var x := UI.text_size(UI.fi,s,z).x
	UI.dot(ci,o,x*.5+z*1.7,Color(.006,.009,.022,.66*k),z*1.15)
	UI.dot(ci,o,x*.5+z*.95,Color(.62,.76,1.0,(.26+.05*sin(FX.t*2.4))*k),z*.82)
	UI.txtc(ci,UI.fi,o+Vector2(0,z*.31),s,z,Color(1,1,1,.96*k),0)
func page(y: float, w: float, h: float, all: bool) -> Control:
	## the table of keys for Menu.gd
	var t := Table.new()
	t.position = Vector2(0,y)
	t.size = Vector2(w,h)
	var L := [["Walk and run",I18n.fmt("%s  %s  or arrows.  Ctrl: slowly",[I18n.tr_text(name_of("left","key")),I18n.tr_text(name_of("right","key"))]),"Left stick"],
		["Jump","Space. Hold it to go higher",name_of("jump","pad")],
		["Three blows","Left mouse, or J",name_of("strike","pad")],
		["Heavy blow","Hold it, then let go",I18n.fmt("Hold %s, then let go",I18n.tr_text(name_of("strike","pad")))],
		["Lift them",I18n.fmt("%s  and  left mouse",I18n.tr_text(name_of("up","key"))),I18n.fmt("Up  and  %s",I18n.tr_text(name_of("strike","pad")))],
		["Fall on them",I18n.fmt("In the air: %s  and  left mouse",I18n.tr_text(name_of("down","key"))),I18n.fmt("In the air: down  and  %s",I18n.tr_text(name_of("strike","pad")))]]
	if all or G.flag("flare"):
		L.append(["Moon Flare","Right mouse, or L",name_of("flare","pad")])
	if all or G.has("brooch"):
		L.append(["Moth Step","Shift, or K",name_of("dash","pad")])
	L.append_array([["Use, talk, kneel","E",name_of("use","pad")],["Drop through thin floors",I18n.fmt("Hold %s",I18n.tr_text(name_of("down","key"))),"Hold down"],
		["The slow moment","Click, hold, or the arrow it shows",I18n.fmt("%s, or the stick the way it points",I18n.tr_text(name_of("jump","pad")))],
		["Wipe the glass","Move the mouse","Right stick"],["Menu, skip a scene","Esc",name_of("menu","pad")],["Full screen","F11, or Alt and Enter",""]])
	t.L = L
	return t
class Table extends Control:
	var L: Array = []
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var n := L.size()+1
		var h := minf(size.y/n,64.0)
		var z := int(minf(34.0,h*.62))
		var x := [0.0,size.x*.30,size.x*.70]
		draw_cell(UI.fi,Vector2(x[1],h*.66),"Keyboard and mouse",x[2]-x[1]-20,z,Color(.62,.74,1.0))
		draw_cell(UI.fi,Vector2(x[2],h*.66),"Gamepad",size.x-x[2],z,Color(.62,.74,1.0))
		for i in L.size():
			var y := h*(i+1)
			if i%2 == 0:
				UI.dot(self,Vector2(size.x*.5,y+h*.5),size.x*.62,Color(.50,.62,1.0,.055),h*.62)
			draw_cell(UI.fi,Vector2(x[0],y+h*.66),L[i][0],x[1]-20.0,z+2,Color(.94,.96,1.0))
			draw_cell(UI.fb,Vector2(x[1],y+h*.66),L[i][1],x[2]-x[1]-20.0,z-2,Color(.80,.85,.96))
			draw_cell(UI.fb,Vector2(x[2],y+h*.66),L[i][2],size.x-x[2],z-2,Color(.80,.85,.96))
	func draw_cell(font: Font, at: Vector2, source: String, width: float, size_: int, color: Color) -> void:
		var rendered := I18n.tr_text(source)
		var f := I18n.font_for(font,rendered)
		var direction := I18n.shaping_direction(rendered)
		var actual := maxi(12,size_)
		var measured := f.get_string_size(rendered,0,-1,actual,0,direction).x
		if measured > width:
			actual = maxi(12,int(float(actual)*width/measured))
		draw_string(f,at,rendered,0,maxf(1.0,width),actual,color,0,direction)
class Light extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _draw() -> void:
		if not Desk.shows():
			return
		var k := 1.25 if Desk.pdown else 1.0
		UI.dot(self,Desk.ptr,46.0,Color(.004,.006,.016,.72))
		UI.dot(self,Desk.ptr,40.0*k,Color(.62,.76,1.0,.55))
		UI.dot(self,Desk.ptr,12.0*k,Color(1,1,1,1))
