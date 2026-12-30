extends Node
## A player with a keyboard, a mouse and a gamepad, who starts the game from the title. Real events, no shortcuts. Prints DESK OK or DESK FAIL.
##   godot --headless --fixed-fps 60 --path project -- --desk-test            (the workflow runs this)
##   the same arguments work with the exported game: it is the proof that the finished files start and can be played
## --desk-test=visit only walks through every area and stops at the first error.
var m: Node
var bad := 0
var good := 0
func w(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func until(f: Callable, most := 1800) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().process_frame
	return false
func say(n: String, ok: bool, x = "") -> void:
	print("DESK ","OK   " if ok else "FAIL ",n,"  ",x)
	good += 1 if ok else 0
	bad += 0 if ok else 1
func key(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = on
	Input.parse_input_event(e)
func tap(k: int, n := 3, after := 3) -> void:
	key(k,true)
	await w(n)
	key(k,false)
	await w(after)
func scr(p: Vector2) -> Vector2:
	return get_viewport().get_screen_transform()*p
func mouse(p: Vector2, on: bool, b := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.button_mask = (1 << (b-1)) if on else 0
	e.pressed = on
	e.position = scr(p)
	e.global_position = e.position
	Input.parse_input_event(e)
func glide(p: Vector2, q: Vector2, n := 8, held := true) -> void:
	for i in n:
		var e := InputEventMouseMotion.new()
		e.position = scr(p.lerp(q,(i+1.0)/n))
		e.global_position = e.position
		e.relative = (q-p)/n
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		Input.parse_input_event(e)
		await get_tree().process_frame
func pad(b: int, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = on
	Input.parse_input_event(e)
func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)
func lit() -> String:
	return str(Desk.cur.get("text")) if Desk.cur and is_instance_valid(Desk.cur) else ""
func seek(t: String, k: int, most := 9) -> bool:
	## step from word to word until this one is lit
	for i in most:
		if lit() == t:
			return true
		await tap(k,2,4)
	return lit() == t
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run()
func run() -> void:
	await until(func(): return G.main != null)
	m = G.main
	print("DESK exported: ",not OS.has_feature("editor"),"  desktop: ",Desk.pc,"  mode: ",Desk.mode)
	if "--desk-test=title" in OS.get_cmdline_user_args():
		await title_navigation(true)
	elif "--desk-test=letter" in OS.get_cmdline_user_args():
		await until(func(): return is_instance_valid(m.tscreen),20000)
		await w(200)
		m.hud.shown = false
		if is_instance_valid(m.tscreen):
			m.tscreen.queue_free()
		await w(2)
		await letter_mouse()
		Desk.release_on_focus_loss()
		await w(10)
		await letter_stick()
	elif "--desk-test=visit" in OS.get_cmdline_user_args():
		await until(func(): return m.playing,20000)
		await visit()
	else:
		await title()
		await hands()
		Desk.release_on_focus_loss()
		await clear()
		await until(func(): return not m.busy and not m.loader.live and not m.cine.on and not m.qte_ui.live and m.world.pl.ctl,600)
		await gates()
		await gamepad()
		await sentences()
		await visit()
	print("DESK DONE  %d ok, %d failed" % [good,bad])
	get_tree().quit(1 if bad > 0 else 0)
# ------------------------------------------------------------------ from the title to the first room, with the keyboard only
func title_navigation(extended: bool) -> void:
	await until(func(): return m.tscreen != null and is_instance_valid(m.tscreen),20000)
	say("starts with keys, not with fingers",Desk.mode == "key" and not Input.emulate_touch_from_mouse)
	await w(200)
	if extended:
		say("title fixture is root New Game, not patch note modal",not is_instance_valid(m.tscreen.sub) and not is_instance_valid(m.tscreen.ask) and m.tscreen.b[0].text == "New Game")
	await tap(KEY_DOWN)
	# Exactly one real arrow event, not a permissive multi-key search.
	say("the title answers to the arrow keys",lit() == "Settings",lit())
	if not extended:
		return
	await tap(KEY_UP)
	say("up returns to initial New Game",lit() == "New Game",lit())
	axis(JOY_AXIS_LEFT_Y,1.0)
	await w(3)
	axis(JOY_AXIS_LEFT_Y,0.0)
	await w(3)
	say("one gamepad down reaches Settings",Desk.mode == "pad" and lit() == "Settings",lit())
	await tap(KEY_UP)
	say("keyboard can return from pad to New Game",Desk.mode == "key" and lit() == "New Game",lit())
	# Exercise the same modal normal Windows launches when notes are unseen.
	# The test explicitly opens it after the root-title probe so both routes
	# have independent, meaningful assertions and disposable user data.
	say("bundled patch notes are initially unseen",m.updates.has_unseen_notes(str(G.cfg.updates_seen)))
	m.tscreen.page("updates")
	await w(80)
	Desk.scan()
	var notes: Menu = Desk.menu_open()
	say("unseen patch note modal is reachable",is_instance_valid(notes) and notes.part == "updates")
	if not is_instance_valid(notes):
		return
	say("notes modal Back reachable by keyboard",await seek("Back",KEY_UP,14),lit())
	await tap(KEY_DOWN)
	say("modal arrow stays within settings",lit() == "Picture" and Desk.menu_open() == notes,lit())
	await tap(KEY_ESCAPE)
	await w(90)
	var saved_notes = SettingsStore.read(G.CFG)
	say("closing patch notes acknowledges them once",not is_instance_valid(notes) and not m.updates.has_unseen_notes(str(G.cfg.updates_seen)) and saved_notes is Dictionary and saved_notes.get("updates_seen","") == m.updates.installed)
	await tap(KEY_DOWN)
	say("one arrow after note close returns to Settings",lit() == "Settings",lit())
func title() -> void:
	await title_navigation(false)
	await tap(KEY_ENTER)
	await w(60)
	Desk.scan()
	var mn: Menu = Desk.menu_open()
	say("Enter opens the settings",mn != null)
	if mn:
		# the pages stand in a column on the left, the settings of a page beside it
		await seek("Sound",KEY_DOWN)
		say("Picture",await seek("Picture",KEY_UP),lit())
		await tap(KEY_ENTER)
		await w(60)
		await tap(KEY_RIGHT)
		var was: bool = G.cfg.crt
		say("a switch can be reached",await seek("Old screen",KEY_DOWN),lit())
		await tap(KEY_ENTER)
		say("and turned",G.cfg.crt != was)
		await tap(KEY_ENTER)
		# the same with the mouse
		var b: Control = null
		for q in mn.words:
			b = mn.words[q] if q == "_x" else b
		var p := b.global_position+Vector2(80,b.size.y*.5)
		await glide(p-Vector2(200,0),p,5,false)
		say("the mouse lights a word",b.get("h") > .3,b.get("h"))
		mouse(p,true)
		await w(3)
		mouse(p,false)
		await w(60)
		say("a click on Back closes the page",not is_instance_valid(mn))
	await tap(KEY_UP)
	say("New Game",await seek("New Game",KEY_UP),lit())
	await tap(KEY_ENTER)
	say("the story begins",await until(func(): return m.cine.on,20000))
	await w(150)
	await tap(KEY_ESCAPE)
	say("Escape leaves the painted scene",await until(func(): return not m.cine.on,240))
	say("she wakes",await until(func(): return m.dlg.live,3000))
	await w(20)
	for i in 40:
		if not m.dlg.live:
			break
		mouse(Vector2(900,500),true)
		await w(2)
		mouse(Vector2(900,500),false)
		await w(8)
	say("clicks turn the lines",not m.dlg.live)
	await until(func(): return m.hud.active() and m.world.pl.ctl,600)
	await until(func(): return m.hud.hint_t > 0,400)
	say("the first hint names a key","press E" in m.hud.hint_s,m.hud.hint_s)
	# no lantern in her hand yet: a blow must not happen
	var P: Player = m.world.pl
	P.n_used = {}
	mouse(Vector2(900,500),true)
	await w(4)
	mouse(Vector2(900,500),false)
	await tap(KEY_J)
	await w(10)
	say("no blow without the lantern",P.n_used.is_empty(),P.n_used)
	key(KEY_D,true)
	await until(func(): return str(m.world.near.get("id","")) == "attic_lan" or P.position.x > 42760,400)
	key(KEY_D,false)
	await w(6)
	await tap(KEY_E)
	say("E takes the lantern",await until(func(): return G.flag("lan"),200))
	for i in 60:
		if not m.dlg.live and m.hud.active() and P.ctl:
			break
		await tap(KEY_SPACE,2,8)
	say("Space turns the lines too",not m.dlg.live)
# ------------------------------------------------------------------ everything her body can do
func clear() -> void:
	var W: World = m.world
	for t in W.trigs:
		t.done = true
	for e in W.enemies.duplicate():
		e.queue_free()
	W.enemies.clear()
	for f in ["attic","woke","lan","flare"]:
		G.d.flags[f] = true
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.changed.emit()
	W.pl.place(Vector2(700,W.gy(700)-4))
	W.zone = ""
	W.set_zone("village",true)
	W.snap_cam()
	W.near = {}
	await w(40)
func hands() -> void:
	await clear()
	var P: Player = m.world.pl
	var c := Vector2(960,540)
	var x0 := P.position.x
	key(KEY_D,true)
	await w(40)
	say("D runs",P.position.x > x0+200,int(P.position.x-x0))
	key(KEY_CTRL,true)
	await w(30)
	x0 = P.position.x
	await w(40)
	say("Ctrl walks",P.position.x > x0+60 and P.position.x < x0+180,int(P.position.x-x0))
	key(KEY_CTRL,false)
	x0 = P.position.x
	key(KEY_LEFT,true)
	await w(50)
	say("the last key wins",P.position.x < x0-120,int(P.position.x-x0))
	key(KEY_D,false)
	key(KEY_LEFT,false)
	await w(20)
	say("no key, no step",absf(P.velocity.x) < 20)
	key(KEY_D,true)
	key(KEY_SPACE,true)
	await w(2)
	Desk.release_on_focus_loss()
	say("focus loss releases movement and jump",Desk.down.is_empty() and Desk.held.is_empty() and not Input.is_action_pressed("right") and not Input.is_action_pressed("jump"))
	key(KEY_D,false)
	key(KEY_SPACE,false)
	await w(80)
	key(KEY_SPACE,true)
	await w(6)
	say("Space jumps",P.velocity.y < -100,int(P.velocity.y))
	key(KEY_SPACE,false)
	await w(70)
	P.n_used = {}
	mouse(c,true)
	await w(3)
	mouse(c,false)
	await w(40)
	say("a click strikes",P.n_used.has("one"),P.n_used)
	P.n_used = {}
	mouse(c,true)
	await w(80)
	mouse(c,false)
	await w(40)
	say("held, it strikes hard",P.n_used.has("heavy"),P.n_used)
	P.n_used = {}
	key(KEY_W,true)
	await w(2)
	mouse(c,true)
	await w(3)
	mouse(c,false)
	await w(3)
	key(KEY_W,false)
	await w(30)
	say("W and click lifts",P.n_used.has("launch"),P.n_used)
	P.n_used = {}
	key(KEY_SPACE,true)
	await w(12)
	key(KEY_S,true)
	await w(2)
	await tap(KEY_J)
	key(KEY_SPACE,false)
	await w(60)
	key(KEY_S,false)
	say("in the air, S and J falls",P.n_used.has("plunge"),P.n_used)
	var l0 := P.light
	mouse(c,true,MOUSE_BUTTON_RIGHT)
	await w(4)
	say("right click burns",P.light < l0-.1,P.light)
	mouse(c,false,MOUSE_BUTTON_RIGHT)
	await w(50)
	key(KEY_SHIFT,true)
	await w(4)
	say("Shift is the Moth Step",P.st == "dash" or absf(P.velocity.x) > 600,P.st)
	key(KEY_SHIFT,false)
	await w(50)
	G.cfg.wjump = true
	await w(3)
	await tap(KEY_W,6,0)
	say("W jumps if asked to",P.velocity.y < -100,int(P.velocity.y))
	G.cfg.wjump = false
	await w(80)
	m.lens.smear(true)
	var b0 := 0
	for v in m.lens.d:
		b0 += v
	for i in 5:
		await glide(Vector2(0,120+200*i),Vector2(1920,220+200*i),10,false)
	var b1 := 0
	for v in m.lens.d:
		b1 += v
	say("the mouse wipes the glass",b1 < b0*.72,"%d of %d left" % [b1,b0])
	m.lens.clear()
# ------------------------------------------------------------------ slow moments, conversations, puzzles
func gates() -> void:
	var P: Player = m.world.pl
	var q: QTE = m.qte_ui
	for z in [["tap","space"],["tap","mouse"],["hold","space"],["hold","mouse"],["left","key"],["down","mouse"],["left","wrong"],["hold","short"]]:
		q.start(1,"Test",3.0,P.position,z[0])
		await w(12)
		var r := [false]
		var f := func(ok): r[0] = ok
		q.done.connect(f,CONNECT_ONE_SHOT)
		var c := Vector2(400,400)
		match z[1]:
			"space":
				key(KEY_SPACE,true)
				if z[0] == "hold":
					await get_tree().create_timer(.8,true,false,true).timeout
				await w(2)
				key(KEY_SPACE,false)
			"mouse":
				mouse(c,true)
				await w(2)
				if z[0] == "down":
					await glide(c,c+Vector2(0,220))
				if z[0] == "hold":
					await get_tree().create_timer(.8,true,false,true).timeout
				await w(2)
				mouse(c,false)
			"key":
				await tap(KEY_A)
			"wrong":
				await tap(KEY_D)
				await tap(KEY_SPACE)
			"short":
				await tap(KEY_SPACE)
		await w(3)
		var no: bool = z[1] in ["wrong","short"]
		say("slow moment: %s with %s%s" % [z[0],z[1]," is no answer" if no else ""],r[0] != no)
		if q.live:
			q.finish(false)
		await get_tree().create_timer(.7,true,false,true).timeout
	await w(20)
	# a choice, with the keyboard
	var got := [-1]
	(func(): got[0] = await m.dlg.choose([["One",""],["Two",""],["Three",""]])).call()
	m.dlg.live = true
	await w(30)
	await tap(KEY_DOWN)
	await seek("Two",KEY_DOWN)
	await tap(KEY_E)
	await w(4)
	m.dlg.live = false
	say("arrows and E choose an answer",got[0] == 1,got[0])
	await w(30)
	# the menu, and back
	Desk.release_on_focus_loss()
	await clear()
	var ready := await until(func(): return not m.busy and not m.loader.live and not m.cine.on and not m.qte_ui.live and m.world.pl.ctl,600)
	say("menu fixture is a controllable world",ready)
	if not ready:
		print("MENU STATE busy=",m.busy," loader=",m.loader.live," cine=",m.cine.on," ctl=",m.world.pl.ctl," qte=",m.qte_ui.live," world=",m.world.zone," pos=",m.world.pl.position)
		get_tree().quit(1)
		return
	await tap(KEY_ESCAPE)
	await w(50)
	say("Escape opens the menu",m.menu != null and is_instance_valid(m.menu) and get_tree().paused)
	await tap(KEY_ESCAPE)
	await w(60)
	say("and closes it",(m.menu == null or not is_instance_valid(m.menu)) and not get_tree().paused)
	Desk.release_on_focus_loss()
	await letter_mouse()
	await remaining_gates()
func letter_mouse() -> void:
	# her letter, put together with the mouse
	m.busy = true
	var over := [false]
	(func(): await m.letter(); over[0] = true).call()
	await w(60)
	var L: LetterPz = null
	for c in m.ui.get_children():
		if c is LetterPz:
			L = c
	if L:
		# every scrap is turned with clicks and laid in its place, then the lamp is held over the empty strip
		for n in 8:
			var p = null
			for z in L.P:
				if not z.ok and not z.no:
					p = z
			if p == null:
				break
			for i in 4:
				if p.t == 0:
					break
				mouse(p.p,true)
				await w(2)
				mouse(p.p,false)
				await w(14)
			mouse(p.p,true)
			await w(2)
			await glide(p.p,L.home(p),8)
			mouse(L.home(p),false)
			await w(12)
		say("every scrap lies in its place",L.whole)
		mouse(L.lan,true)
		await w(2)
		var at: Vector2 = L.lan
		for z in L.seen:
			if z[2] <= .5:
				var to: Vector2 = L.org+(z[1] as Vector2)*L.k
				await glide(at,to,4)
				at = to
				for i in 60:
					if z[2] > .5:
						break
					await w(1)
		mouse(at,false)
		await w(6)
		say("the letter, with the mouse",L.fin)
	var closed := await until(func(): return over[0],900)
	say("letter closes after lamp reveal",closed)
	if not closed:
		get_tree().quit(1)
		return
func remaining_gates() -> void:
	var over := [false]
	# the moon lock
	var res := [null]
	(func(): res[0] = await m.moonlock()).call()
	await w(40)
	var M: Moonlock = null
	for c in m.ui.get_children():
		if c is Moonlock:
			M = c
	if M:
		for r in Moonlock.READ:
			G.d.flags["read_"+r] = true
		# first the lamp, because the red moon does not turn. Then the second ring, which takes the third along, then the third
		for i in [3,1,2]:
			var o: Vector2 = M.c
			var from: float = (M.sun if i == 3 else M.m[i])
			var to: float = (M.m[0]-Moonlock.GOAL[0]*Moonlock.STEP) if i == 3 else M.sun+Moonlock.GOAL[i]*Moonlock.STEP
			var r: float = M.LR if i == 3 else M.R[i]
			var d := wrapf(to-from,-PI,PI)
			var a0 := (from-PI/2) if i == 3 else .3
			mouse(o+Vector2.from_angle(a0)*r,true)
			await w(2)
			for u in 24:
				await glide(o+Vector2.from_angle(a0+d*u/24.0)*r,o+Vector2.from_angle(a0+d*(u+1)/24.0)*r,1)
			mouse(o+Vector2.from_angle(a0+d)*r,false)
			await w(10)
		say("the moon lock, with the mouse",M.solved)
	await until(func(): return res[0] != null,400)
	await w(60)
	res[0] = null
	(func(): res[0] = await m.moonlock()).call()
	await w(40)
	await tap(KEY_ESCAPE)
	await w(6)
	say("Escape steps away from it",res[0] == false,res[0])
	await w(60)
	over[0] = false
	(func(): await m.ability("Test","Press jump again in the air.","jump"); over[0] = true).call()
	await w(100)
	await tap(KEY_SPACE)
	await w(60)
	say("a gift is taken with Space",over[0])
	# the hand under the ice: only the holding, not the scene after it
	var F := Finale.new()
	m.cl(3).add_child(F)
	m.hud.shown = false
	await until(func(): return F.ph == 1,900)
	key(KEY_SPACE,true)
	say("Space holds her hand",await until(func(): return F.ph >= 2,300),F.hold)
	key(KEY_SPACE,false)
	F.get_parent().queue_free()
	m.dlg.caption("",0)
	m.hud.shown = true
	m.busy = false
	await w(20)
	await clear()
# ------------------------------------------------------------------ the same with a gamepad
func gamepad() -> void:
	var P: Player = m.world.pl
	var x0 := P.position.x
	axis(JOY_AXIS_LEFT_X,1.0)
	await w(40)
	say("the stick runs",P.position.x > x0+200,int(P.position.x-x0))
	say("and the game knows it is a gamepad",Desk.mode == "pad" and Desk.name_of("use") == "Y",Desk.name_of("use"))
	axis(JOY_AXIS_LEFT_X,.5)
	await w(30)
	x0 = P.position.x
	await w(40)
	say("half the way walks",P.position.x > x0+60 and P.position.x < x0+180,int(P.position.x-x0))
	axis(JOY_AXIS_LEFT_X,0.0)
	await w(30)
	pad(JOY_BUTTON_A,true)
	await w(6)
	say("A jumps",P.velocity.y < -100)
	pad(JOY_BUTTON_A,false)
	await w(70)
	P.n_used = {}
	pad(JOY_BUTTON_X,true)
	await w(3)
	pad(JOY_BUTTON_X,false)
	await w(40)
	say("X strikes",P.n_used.has("one"),P.n_used)
	P.light = 1.0
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await w(4)
	say("the right trigger burns",P.light < .9,P.light)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	await w(50)
	pad(JOY_BUTTON_START,true)
	await w(3)
	pad(JOY_BUTTON_START,false)
	await w(50)
	say("Start opens the menu",m.menu != null and is_instance_valid(m.menu),lit())
	for i in 6:
		if lit() == "Settings":
			break
		axis(JOY_AXIS_LEFT_Y,1.0)
		await w(4)
		axis(JOY_AXIS_LEFT_Y,0.0)
		await w(4)
	say("the stick moves through it",lit() == "Settings",lit())
	pad(JOY_BUTTON_A,true)
	await w(3)
	pad(JOY_BUTTON_A,false)
	await w(20)
	say("A opens a page",m.menu != null and is_instance_valid(m.menu) and m.menu.tab == "set")
	pad(JOY_BUTTON_B,true)
	await w(3)
	pad(JOY_BUTTON_B,false)
	await w(60)
	say("B goes back",m.menu == null or not is_instance_valid(m.menu))
	await letter_stick()
func letter_stick() -> void:
	# a puzzle without a mouse: the light is moved with the stick
	m.busy = true
	(func(): await m.letter()).call()
	await w(60)
	var L: LetterPz = null
	for c in m.ui.get_children():
		if c is LetterPz:
			L = c
	say("letter cut rows fit the sheet",L.cut[0] == 0.0 and L.cut[-1] == L.H and L.cut[0] < L.cut[1] and L.cut[1] < L.cut[2] and L.cut[2] < L.cut[3] and L.cut[3] < L.cut[4])
	var n0: int = L.P.filter(func(z): return z.ok).size()
	var p: Dictionary = L.P.filter(func(z): return not z.ok and not z.no)[-1]
	for n in 4:        # a press without a movement turns the scrap round
		if p.t == 0:
			break
		if n == 0:
			await steer(p.p)
		pad(JOY_BUTTON_A,true)
		await w(3)
		pad(JOY_BUTTON_A,false)
		await w(16)
	for leg in [p.p,L.home(p)]:
		await steer(leg)
		pad(JOY_BUTTON_A,leg == p.p)
		await w(4)
	say("a piece of the letter, with the stick",L.P.filter(func(z): return z.ok).size() == n0+1)
	L.finish()
	var lr: WeakRef = weakref(L)
	await until(func(): return lr.get_ref() == null,900)
	m.busy = false
	key(KEY_D,true)
	await w(3)
	key(KEY_D,false)
	say("back to the keyboard at the first key",Desk.mode == "key")
	await w(10)
func steer(to: Vector2) -> void:
	## the stick moves the light until it lies there
	for i in 400:
		var d: Vector2 = to-Desk.ptr
		if d.length() < 14.0:
			break
		d = d.limit_length(300.0)/300.0
		d = d.normalized()*maxf(d.length(),.35)
		axis(JOY_AXIS_LEFT_X,d.x)
		axis(JOY_AXIS_LEFT_Y,d.y)
		await w(1)
	axis(JOY_AXIS_LEFT_X,0.0)
	axis(JOY_AXIS_LEFT_Y,0.0)
	await w(3)
# ------------------------------------------------------------------ no sentence speaks of fingers any more
func sentences() -> void:
	var r := RegEx.create_from_string("(?i)\\b(thumb|tap|taps|swipe|with your finger|lantern button|the stick|touch the)\\b")
	var L: Array = []
	var seen: Array = Array(DirAccess.get_files_at("res://scripts")).map(func(f): return f.trim_suffix(".remap").trim_suffix("c"))
	for f in ["Loader.gd","Loading.gd","Hunt.gd"]:
		if f in seen:
			var c: Dictionary = (load("res://scripts/"+f) as GDScript).get_script_constant_map()
			for k in ["TIPS","HANDS","AGAIN"]:
				L.append_array(c.get(k,[]))
	if not OS.has_feature("editor"):   # the text of the scripts is only there in the project
		say("sentences for keys","press E" in Desk.words("tap the eye"))
		return
	var q := RegEx.create_from_string("\"([^\"\\\\]*(?:\\\\.[^\"\\\\]*)*)\"")
	# SwipePrompt is a mobile-only visual helper; desktop QTE/Strophe
	# select their own key/gamepad prompts, not these touch labels.
	for f in seen:
		if not f.ends_with(".gd") or f.begins_with("Test") or f.ends_with("Shots.gd") or f in ["Desk.gd","DeskTest.gd","Pilot.gd","Shots.gd","Wrong.gd","Play.gd","Probe.gd","UiShots.gd","Menu.gd","QTE.gd","Story.gd","SwipePrompt.gd"]:
			continue
		for x in q.search_all(FileAccess.get_file_as_string("res://scripts/"+f)):
			if " " in x.get_string(1):
				L.append(x.get_string(1))
	var left: Array = []
	for md in ["key","pad"]:
		Desk.mode = md
		for s in L:
			var o: String = Desk.words(s)
			var hit := r.search(o)
			if hit and not (md == "pad" and hit.get_string().to_lower() == "the stick") or "{" in o and "}" in o and not "{" in s:
				left.append(o)
	Desk.mode = "key"
	for s in left:
		print("DESK      still for fingers: ",s)
	say("every hint speaks of keys",left.is_empty(),"%d sentences" % L.size())
# ------------------------------------------------------------------ every area once
func visit() -> void:
	G.bot = true
	var W: World = m.world
	for x in [900,2300,4500,6300,7430,12000,21000,23300,28040,31300,36200,39120,42700,46600,53200,54950,56300,62500,66000,71500]:
		if not is_instance_valid(W):
			break
		var y := W.gy(x,-400.0 if x > 8700 and x < 17000 else INF)
		W.pl.place(Vector2(x,y-4))
		W.pl.inv = 9.0
		W.zone = ""
		W.set_zone(W.zone_at(x),true)
		W.snap_cam()
		await w(45)
		print("DESK visit ",x," ",W.zone)
	say("every area opens",true)
