extends Node
## Automatic tests of the whole game, run with real nodes, real saves and real fingers. Everybody can rerun them: source/test/run.sh
##   --test=loads,moments [--only=word] [--seed=3]   prints "TEST OK|FAIL suite: name  detail"; the exit code is 1 when something failed
## One file per suite: Test<Name>.gd with  func run() -> void  and  var t  (this node). Not part of the exported game.
var m: Node
var watch: Node
var good := 0
var fails := 0
var suite := ""
var only := ""
var sd := 1
var down := {}               # fingers on the glass
var fixed0 := 0              # repairs seen so far
var wbad := {}               # what the watcher had seen at the last look
func go(mm: Node) -> void:
	m = mm
	process_mode = Node.PROCESS_MODE_ALWAYS
	watch = load("res://scripts/TestWatch.gd").new()
	add_child(watch)
	watch.go(m)
	var L := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			L = Array(a.substr(7).split(","))
		if a.begins_with("--only="):
			only = a.substr(7).replace("+"," ")
		if a.begins_with("--seed="):
			sd = int(a.substr(7))
	seed(sd)
	if not "unit" in L:
		await loaded(func(): return is_instance_valid(m.tscreen) and m.tscreen != null)
	for s in L:
		suite = s
		var p := "res://scripts/Test%s.gd" % s.capitalize().replace(" ","")
		if not ResourceLoader.exists(p):
			ok("suite exists",false,p)
			continue
		var q = load(p).new()
		q.t = self
		add_child(q)
		await q.run()
		q.queue_free()
		await frames(2)
	suite = "end"
	for z in down.keys():
		finger(z,Vector2.ZERO,false)
	print("TEST END %s: %d ok, %d failed" % [",".join(L),good,fails])
	Engine.time_scale = 1.0
	get_tree().quit(1 if fails > 0 else 0)
# ------------------------------------------------------------------ results
func ok(name_: String, yes: bool, detail = "") -> bool:
	if yes:
		good += 1
	else:
		fails += 1
	print("TEST %s %s: %s  %s" % ["OK  " if yes else "FAIL",suite,name_,str(detail)])
	return yes
func skip(name_: String) -> bool:
	return only != "" and not only in name_
func look() -> void:
	## forget what the watcher and the medic said until now
	wbad = watch.bad.duplicate()
	fixed0 = m.medic.fixed.size()
func seen(ignore := []) -> String:
	## what the watcher and the medic said since look(): "" when all is well
	var s := []
	for k in watch.bad:
		if int(watch.bad[k]) > int(wbad.get(k,0)) and not ignore.any(func(i): return i in k):
			s.append(k)
	for i in range(fixed0,m.medic.fixed.size()):
		s.append("REPAIR "+str(m.medic.fixed[i]))
	return ", ".join(s)
# ------------------------------------------------------------------ time
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func secs(s: float) -> void:
	## seconds of the player's clock, whatever the world's speed is, also while the game is paused
	await get_tree().create_timer(s,true,false,true).timeout
func until(c: Callable, lim: float) -> bool:
	var e := 0.0
	while e < lim:
		if c.call():
			return true
		await get_tree().process_frame
		e += get_process_delta_time()/maxf(.02,Engine.time_scale)
	return c.call()
func loaded(c: Callable, lim := 240.0) -> bool:
	## waits for the disk: its clock is the real one
	var e := Time.get_ticks_msec()+int(lim*1000.0)
	while Time.get_ticks_msec() < e:
		if c.call():
			return true
		await get_tree().process_frame
	return c.call()
# ------------------------------------------------------------------ the game
func w() -> World:
	return m.world
func p() -> Player:
	return m.world.pl if m.world != null and is_instance_valid(m.world) else null
func title() -> void:
	## out of whatever is running, the way a player leaves: menu, Leave. The hard way when that is not possible
	release()
	if m.world == null or not is_instance_valid(m.world):
		return
	if m.playing and stuck() != "":
		await calm(12.0)
	if m.menu != null and is_instance_valid(m.menu):
		m.menu.queue_free()
		m.paused = false
		await frames(1)
	Engine.time_scale = 1.0
	FX.stop_t = 0.0
	await m.to_title()
	await until(func(): return is_instance_valid(m.tscreen) and not m.ink.visible,8.0)
func start(d: Dictionary, write := true) -> bool:
	## continue a save that looks like this. True when she can move
	await title()
	if write:
		G.d = d.duplicate(true)
		G.save()
	m.start(true)
	await loaded(func(): return m.playing)
	return await until(func(): return m.playing and m.world != null and is_instance_valid(m.world) and not m.busy and p().ctl and m.ink.visible == false and not m.loader.live,40.0)
func state(from: String, more := {}) -> Dictionary:
	## the save of one of the pilot's presets ("" is a new game), with changes on top
	var d: Dictionary = G.fresh()
	var P = load("res://scripts/Pilot.gd")
	if from != "":
		var q: Array = P.PRE[from]
		d.cp = q[0]
		d.q.main = q[1]
		d["items"] = q[2].duplicate()
		for k in ["woke","lan","attic"]+P.BASE+q[3]:
			d.flags[k.trim_prefix("-")] = not k.begins_with("-")
	for k in more:
		if k == "flags":
			for f in more.flags:
				d.flags[f] = true
		elif k == "items":
			for i in more["items"]:
				if not i in d["items"]:
					d["items"].append(i)
		elif k == "q":
			d.q.main = more.q
		else:
			d[k] = more[k]
	return d
func put(x: float, y := INF) -> void:
	## stand here, as after a door
	var q := Vector2(x,y if y != INF else w().gy(x)-4.0)
	p().place(q)
	w().zone = ""
	var z := w().zone_at(x)
	w().set_zone(z,true)
	w().snap_cam()
	if not w().rooms.ready(z):       # no player gets anywhere like this: a door waits behind its curtain (Main.arrive). The room is fetched, and nobody calls it a fault
		w().rooms.want(z)
		watch.n["no room"] = -30.0
		m.medic.n["no room"] = -30.0
func quiet_world() -> void:
	## nobody attacks and nothing wakes by itself, so one thing can be looked at alone
	for z in w().trigs:
		z.done = true
	for e in w().enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	w().enemies.clear()
	for b in w().deep.birds:
		if is_instance_valid(b):
			b.queue_free()
	w().gaze.cd = 1e9
# ------------------------------------------------------------------ a patient player
func answer() -> bool:
	## one step through whatever waits for a finger. False when nothing waits
	if m.away:       # nobody touches a phone that lies in a pocket
		return true
	if m.dlg.live:
		if not m.dlg.ch.is_empty():
			m.dlg.chosen.emit(randi()%m.dlg.ch.size())
		else:
			m.dlg.adv()
		return true
	if m.qte_ui.live:
		if not m.qte_ui.st.live:
			m.qte_ui.hit()
		return true
	if m.menu != null and is_instance_valid(m.menu):
		m.menu.close()
		return true
	for c in m.ui.get_children():
		if solve(c):
			return true
	return false
func solve(c: Node) -> bool:
	if c.is_queued_for_deletion() or not c is Control or not c.visible:
		return false
	if c is LetterPz:
		if not c.fin:
			c.finish()
		return true
	if c is Moonlock:
		if not c.solved:
			c.solve()
		return true
	if is_instance_of(c,load("res://scripts/Main.gd").Ability):
		c.end = true
		return true
	return false
func calm(lim := 60.0) -> bool:
	## answers everything until the hands are free again and stay free
	var e := 0.0
	var free := 0.0
	while e < lim:
		answer()
		if m.cine.on:
			m.cine.skip = true
		var idle: bool = m.playing and not m.busy and not m.paused and p() != null and p().ctl and not m.dlg.live and not m.qte_ui.live and not m.ink.visible and not m.loader.live and not m.away and m.blkv < .05 and m.darkv < .05 and p().st == "move"
		free = free+get_process_delta_time() if idle else 0.0
		if free > .35:
			return true
		await get_tree().process_frame
		e += get_process_delta_time()/maxf(.02,Engine.time_scale)
	return false
func stuck() -> String:
	## why the hands are not free
	var s := []
	if m.world == null or not is_instance_valid(m.world):
		return "no world"
	for q in [["not playing",not m.playing],["busy",m.busy],["paused",m.paused or get_tree().paused],["no controls",not p().ctl],["words",m.dlg.live],["cutscene",m.cine.on],["slow moment",m.qte_ui.live],["black %.2f" % m.blkv,m.blkv > .05],["dark %.2f" % m.darkv,m.darkv > .05],["ink",m.ink.visible],["a loading scene",m.loader.live],["asleep",m.away],["time %.2f" % Engine.time_scale,absf(Engine.time_scale-1.0) > .05],["state "+p().st,p().st != "move"],["no buttons",not m.hud.shown],["world asleep",m.world.process_mode == Node.PROCESS_MODE_DISABLED],["world hidden",not m.world.visible]]:
		if q[1]:
			s.append(q[0])
	for a in ["left","right","up","down","jump","strike","dash","flare"]:
		if Input.is_action_pressed(a):
			s.append("'%s' still pressed" % a)
	return ", ".join(s)
func sound_() -> String:
	## the whole check after any disturbance: nothing left over, and she walks when the thumb moves. "" when all is well
	var s := stuck()
	if s != "":
		return s
	if not p().is_on_floor():
		await until(func(): return p().is_on_floor(),4.0)
	if not p().is_on_floor():
		return "not on the ground at %s" % p().position
	var best := 0.0
	for d in [1.0,-1.0]:
		var x0: float = p().position.x
		var o := stick(d)
		await secs(.45)
		best = maxf(best,absf(p().position.x-x0))
		finger(7,o,false)
		await secs(.12)
		if m.busy or not p().ctl or p().st != "move":      # she walked into a story, that is moving too
			return ""
	if best < 24.0:
		return "the thumb does not move her (%.0f px) at %s" % [best,p().position]
	return ""
# ------------------------------------------------------------------ fingers
func finger(i: int, q: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*q
	e.pressed = on
	Input.parse_input_event(e)
	if on:
		down[i] = q
	else:
		down.erase(i)
func slide(i: int, q: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*q
	e.relative = rel
	Input.parse_input_event(e)
	down[i] = q
func stick(d: float, i := 7) -> Vector2:
	## the left thumb pushes the stick to one side and stays there
	var s: Vector2 = m.hud.size
	var o := Vector2(s.x*.24,s.y*.62)
	finger(i,o,true)
	slide(i,o+Vector2(100.0*d,0),Vector2(100.0*d,0))
	return o+Vector2(100.0*d,0)
func tap(q: Vector2, i := 3) -> void:
	finger(i,q,true)
	await frames(3)
	finger(i,q,false)
func click(q: Vector2) -> void:
	## a tap on a word or a button of the interface (the engine turns touches into mouse presses)
	for on in [true,false]:
		var c := InputEventMouseButton.new()
		c.button_index = MOUSE_BUTTON_LEFT
		c.position = get_viewport().get_screen_transform()*q
		c.global_position = c.position
		c.pressed = on
		Input.parse_input_event(c)
		await frames(2)
func release() -> void:
	for z in down.keys():
		finger(z,down[z],false)
	for a in ["left","right","up","down","jump","strike","dash","flare"]:
		if Input.is_action_pressed(a):
			Input.action_release(a)
# ------------------------------------------------------------------ the phone
func away(s := .3) -> void:
	## home button: the app goes to the background; and comes back
	phone(NOTIFICATION_APPLICATION_FOCUS_OUT)
	phone(NOTIFICATION_APPLICATION_PAUSED)
	await secs(s)
	phone(NOTIFICATION_APPLICATION_RESUMED)
	phone(NOTIFICATION_APPLICATION_FOCUS_IN)
func phone(what: int) -> void:
	get_tree().root.propagate_notification(what)
func back() -> void:
	phone(NOTIFICATION_WM_GO_BACK_REQUEST)
func lost(i: int) -> void:
	## the system takes a finger away (a call comes in, a gesture of the phone begins)
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*down.get(i,Vector2.ZERO)
	e.pressed = false
	e.canceled = true
	Input.parse_input_event(e)
	down.erase(i)
func screen(x: int, y: int) -> void:
	get_tree().root.size = Vector2i(x,y)
	await frames(3)
