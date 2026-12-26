extends Node
## dev only, not exported: pictures and tests of everything that lies over the world.
## --ui=load:crypt:1.4,load:lake     loading scenes, photographed after so many seconds (default 1.2)
## --ui=boot,title,confirm,credits   --ui=set:pic,menu:bag        the title and what opens from it, without loading the world
## --ui=game:hud,game:pause          with the world loaded (add --bot --fast)
## --ui=stress                       opens the menu in every kind of moment and prints UI OK or UI FAIL
var out := "user://shots/"
var shape_n := ""          # the shape of the glass, in front of every name
var m
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true      # only what is photographed is drawn: seven frames fill every buffer of the lens
	for i in 7:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out+shape_n+n.replace(":","_")+".png")
	print("SHOT ",n)
	RenderingServer.render_loop_enabled = false
func w(f: int) -> void:
	for i in f:
		await get_tree().process_frame
func go(main) -> void:
	m = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var L: Array = []
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--ui="):
			L = Array(x.substr(5).split(","))
	if L[0] == "save":       # somebody has played already: the title offers to go on
		G.d = G.fresh()
		for f in ["woke","lan","flare"]:
			G.d.flags[f] = true
		G.d.cp = "crypt"
		G.d.time = 1520.0
		G.save()
	if L[0] == "boot":
		await w(12)
		await snap("ui_boot")
	while m.tscreen == null and not m.playing:
		await get_tree().process_frame
	for k in L:
		var z: PackedStringArray = k.split(":")
		match z[0]:
			"load":
				m.loader.progress = Callable()
				if m.loader.live:
					m.loader.drop()
				m.loader.seen.clear()
				var stop := [float(z[2]) if z.size() > 2 else 1.2]
				m.loader.open(z[1],func(): return clampf(m.loader.t/4.0,0.0,1.0))
				while m.loader.t < stop[0]:
					await get_tree().process_frame
				await snap("ui_load_"+z[1])
				if z.size() > 3:      # the end of it as well
					m.loader.progress = Callable()
					m.loader.p = 1.0
					m.loader.going = true
					m.loader.melt = float(z[3])
					await w(2)
					await snap("ui_melt_"+z[1])
				m.loader.drop()
			"wait":
				await get_tree().create_timer(float(z[1])).timeout
			_:
				if has_method("do_"+z[0]):
					await call("do_"+z[0],z)
	get_tree().quit()
func do_title(_z) -> void:
	await until(4.2)
	await snap("ui_title")
func until(s: float) -> void:
	## seconds of the title, however slow the pictures come
	while m.tscreen and is_instance_valid(m.tscreen) and m.tscreen.t < s:
		m.tscreen.t += .12
		await get_tree().process_frame
	if m.tscreen and m.tscreen.logo:
		m.tscreen.logo.u = 1.0
	m.tscreen.a = 1.0
	if m.title is TitleFilm:
		m.title.show_v = 1.0
	await w(4)
func do_confirm(_z) -> void:
	m.tscreen.ask = Menu.Ask.new("Begin again? The night you are in will be lost.","Begin again","Keep it",func(): pass)
	m.tscreen.add_child(m.tscreen.ask)
	for i in 10:
		m.tscreen.ask.a = minf(1.0,m.tscreen.ask.a+.2)
		await w(1)
	await snap("ui_confirm")
	m.tscreen.ask.queue_free()
	await w(2)
func settle_menu(q: Menu) -> void:
	for i in 10:
		q.a = minf(1.0,q.a+.2)
		q.bt = 3.0
		if q.body:
			q.body.t = 3.0
		await w(1)
	await w(3)
func do_set(z) -> void:
	await until(4.0)
	var q := Menu.new()
	q.title = true
	q.part = z[1]
	q.tab = "set"
	m.tscreen.sub = q
	m.tscreen.add_child(q)
	await settle_menu(q)
	if z.size() > 2:
		q.body.y = float(z[2])
		await w(4)
	if "keys" in z:
		UI.keys = true
		q.focus_first()
		await w(14)
	await snap("ui_set_"+z[1]+("_"+z[2] if z.size() > 2 else ""))
	if z[1] == "touch" and "edit" in z:
		q.edit()
		for i in 12:
			q.editor.a = 1.0
			await w(1)
		await snap("ui_edit")
	if z[1] == "sound" and "tap" in z:
		q.tapper = Menu.Tapper.new()
		q.tapper.menu = q
		q.add_child(q.tapper)
		for i in 8:
			q.tapper.a = 1.0
			await w(1)
		await snap("ui_tapper")
		q.tapper.queue_free()
	UI.keys = false
	q.queue_free()
	m.tscreen.sub = null
	await w(3)
func at(x: float, y := 1e9) -> void:
	var W: World = m.world
	m.busy = false
	W.pl.ctl = true
	W.pl.inv = 9999
	W.pl.place(Vector2(x,y if y < 1e8 else W.gy(x,-400.0 if x > 8700.0 and x < 17000.0 else INF)-4.0))
	W.zone = ""
	W.set_zone(W.zone_at(x),true)
	W.snap_cam()
	await m.arrive()          # a place is only photographed when it is there, and when the dark before it has lifted
	m.black(0.0,.01)
	while m.blkv > .01 or m.ink.visible or m.loader.live:
		await get_tree().process_frame
func rich() -> void:
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather","letter","crow"]
	for f in ["flare","woke","lan"]:
		G.d.flags[f] = true
	G.d.time = 742.0
	G.d.q = {"main":5,"lamps":0,"crows":0,"salt":0}
	G.d.lamps = ["a","b"]
	G.d.crows = 1
	G.d.shards = ["a","b","c","d"]
	G.changed.emit()
func do_game(z) -> void:
	## game:hud:x  game:pick:x  game:area:x  game:low:x  game:gaze:x  game:boss  game:dlg  game:choice  game:pause:tab
	while not m.playing:
		await get_tree().process_frame
	G.bot = false
	rich()
	var x := float(z[2]) if z.size() > 2 and z[2].is_valid_float() else 900.0
	if z[1] != "pause":
		await at(x)
	for t in m.world.trigs:
		t.done = true
	await w(4)
	var H: Hud = m.hud
	H.tq.clear()
	H.toasts.clear()
	H.picks.clear()
	match z[1]:
		"hud":
			H.goal_u = 9.0
			H.quest_t = 9.0
			await w(5)
		"pick":
			H.quest_t = 0.0
			H.picks.append(["brooch","Moth Brooch"])
			H.pick_t = 1.3
			await w(3)
		"area":
			H.quest_t = 0.0
			H.area_s = m.world.ZN[m.world.zone].n
			H.area_t = 1.8
			G.shard("zz")
			await w(1)
			for q in H.toasts:
				q.u = 1.6
			await w(3)
		"low":
			G.d.hp = 1
			H.hp_show = 2.0
			H.hurt = .8
			H.quest_t = 0.0
			H.weak = 1.0
			await w(2)
		"gaze":
			H.quest_t = 0.0
			m.world.gaze.ph = 2
			m.world.gaze.v = 1.0
			await w(5)
		"press":
			H.quest_t = 0.0
			H.B.strike.id = 5
			H.stick_id = 6
			H.so = Vector2(H.size.x*.18,H.size.y*.70)
			H.sv = Vector2(.8,-.2)
			H.au.strike.touch(H.B.strike.p+Vector2(10,14))
			for i in 7:
				H.B.strike.h = 1.0
				H.stick_a = 1.0
				await w(1)
		"boss":
			H.quest_t = 0.0
			H.boss(true)
			H.bossv = 1.0
			H.boss_u = 2.6
			H.bhp = 2
			H.bh = 2.0
			await w(3)
		"dlg","choice":
			H.quest_t = 0.0
			m.busy = true
			m.dlg.live = true
			m.dlg.say("v","Ah. There is still a light in it.")
			for i in 14:
				m.dlg.a = 1.0
				m.dlg.typing = false
				m.dlg.tx.visible_characters = -1
				await w(1)
			if z[1] == "choice":
				m.dlg.choose([["Have you seen her?","a"],["Where are your faces?","b"]])
				await get_tree().create_timer(.8).timeout
				m.dlg.ch[0].down = true
				await w(6)
		"pause":
			await at(900.0)
			await w(6)
			m.open_menu()
			await w(2)
			m.menu.show_tab(z[2] if z.size() > 2 else "goal")
			await settle_menu(m.menu)
			for i in 8:
				m.menu.body.t = 5.0
				await w(1)
	await snap("ui_game_"+"_".join(z.slice(1)))
	H.release_all()
	m.dlg.live = false
	if m.menu and is_instance_valid(m.menu):
		m.menu.queue_free()
		m.paused = false
		get_tree().paused = false
		await w(3)
func say(n: String, ok: bool, x = "") -> void:
	print("UI ","OK   " if ok else "FAIL ",n,"  ",x)
func calm(n: String) -> void:
	## the menu is closed again: is everything as it was?
	var t := 0.0
	while t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if m.menu and is_instance_valid(m.menu) and not m.menu.closing and t > 1.0:
			m.menu.back()       # a wish for the menu that came true after the moment
		if m.world and m.world.pl.ctl and not m.busy and not m.paused and not m.loader.live and not m.dlg.live and not m.qte_ui.live and absf(Engine.time_scale-1.0) < .02 and m.blkv < .2 and not get_tree().paused:
			break
	say(n,t < 14.0,"%.1f s  busy=%s ctl=%s paused=%s loader=%s dlg=%s" % [t,m.busy,m.world.pl.ctl if m.world else "-",m.paused,m.loader.live,m.dlg.live])
func press_menu() -> bool:
	## the way a thumb does it, and the way back
	m.open_menu()
	var t := 0.0
	while t < 2.4 and not (m.menu and is_instance_valid(m.menu)):
		await get_tree().process_frame
		t += get_process_delta_time()
	var ok: bool = m.menu != null and is_instance_valid(m.menu)
	if ok:
		await w(30)
		for k in ["bag","quest","set","goal"]:
			m.menu.show_tab(k)
			await w(8)
		m.menu.back()
		while m.menu and is_instance_valid(m.menu):
			await get_tree().process_frame
	return ok
func do_stress(_z) -> void:
	if m.tscreen and not G.bot:      # with the real loading scenes: a saved evening is opened from the title
		await w(20)
		G.d = G.fresh()
		for f in ["woke","lan","flare"]:
			G.d.flags[f] = true
		G.d.items = ["lantern","key"]
		G.d.cp = "village"
		G.save()
		m.start(true)
		for i in 8:
			await w(12)
			m.open_menu()
		say("the menu waits while the world is loaded",not m.paused or m.playing)
	while not m.playing:
		await get_tree().process_frame
	G.bot = false
	rich()
	G.d.q = {"main":0}
	var W: World = m.world
	for t in W.trigs:
		t.done = true
	await at(700.0)
	await w(40)
	say("walking",await press_menu())
	await calm("walking, after")
	# a conversation
	m.dlg.play("well")
	await w(20)
	say("in a conversation",await press_menu())
	say("the conversation waited",m.dlg.live)
	for i in 6:
		m.dlg.adv()
		await w(12)
	await calm("conversation, after")
	# a choice
	var got := [-1]
	(func(): m.dlg.live = true; got[0] = await m.dlg.choose([["One","a"],["Two","b"]]); m.dlg.live = false).call()
	await w(20)
	var o: bool = await press_menu()
	if m.dlg.ch.size() > 1:
		m.dlg.ch[1].hit()
	await w(5)
	say("in front of a choice",o and got[0] == 1,got[0])
	await calm("choice, after")
	# in the air
	W.pl.place(Vector2(700,W.gy(700)-500))
	await w(6)
	say("falling",await press_menu())
	await calm("falling, after")
	# in a fight, right in the blow
	W.pl.inv = 9999
	W.siege("t",400,1100,[["shade","crawler"]])
	await w(50)
	W.pl.swing_now("one")
	await w(3)
	say("in a fight",await press_menu())
	for e in W.enemies.duplicate():
		if is_instance_valid(e) and e.temp:
			e.die()
	await w(200)
	await calm("fight, after")
	# the slow moment: the menu has to wait until it is over
	m.qte_ui.start(1,"Test",1.2,W.pl.position,"tap")
	await w(6)
	m.open_menu()
	say("the slow moment is not disturbed",not m.paused)
	m.qte_ui.finish(true)
	await w(150)
	if m.menu and is_instance_valid(m.menu):
		m.menu.back()
		await w(60)
	await calm("slow moment, after")
	# through a door, in every phase of it
	for d in [2,20,50,90,140]:
		await at(700.0)
		await w(10)
		W.door_to(Vector2(27900,-4),1.0)
		await w(d)
		m.open_menu()
		await w(40)
		if m.menu and is_instance_valid(m.menu):
			m.menu.back()
		await calm("a door, after %d frames" % d)
		say("  she stands in the house",absf(W.pl.position.x-27900) < 200.0 and W.zone == "house",W.pl.position)
		if m.menu and is_instance_valid(m.menu):
			m.menu.back()
			await w(60)
	# death
	await at(700.0)
	await w(20)
	W.pl.inv = 0
	G.d.hp = 1
	W.pl.hurt(W.pl.position+Vector2(60,0))
	await w(40)
	m.open_menu()
	await calm("death, after")
	if m.menu and is_instance_valid(m.menu):
		m.menu.back()
	await w(120)
	await calm("death, menu closed")
	# a cutscene
	(func(): m.busy = true; await m.cine.play("memory1"); m.busy = false).call()
	await w(120)
	m.open_menu()
	say("a cutscene is not disturbed",not m.paused)
	m.cine.skip = true
	await calm("cutscene, after")
	if m.menu and is_instance_valid(m.menu):
		m.menu.back()
		await w(60)
	# keys only
	m.open_menu()
	await w(40)
	var ok2: bool = m.menu != null and is_instance_valid(m.menu)
	if ok2:
		for k in [KEY_DOWN,KEY_DOWN,KEY_DOWN,KEY_DOWN,KEY_ENTER]:
			key(k)
			await w(6)
		var f := get_viewport().gui_get_focus_owner()
		say("keys move the light",f != null,f)
		say("keys open a page",m.menu.tab != "goal" or m.menu.body != null,m.menu.tab)
		key(KEY_ESCAPE)
		await w(60)
	say("Escape closes the menu",ok2 and not (m.menu and is_instance_valid(m.menu)))
	await calm("keys, after")
	print("UI DONE")
func key(k: int) -> void:
	for on in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
func do_face(z) -> void:
	## face:v  face:m:fear  : one speaker with a long line, over the title scene
	const T := {"m":"I tied the ribbon in her hair that morning. I remember it. So who is wearing it now, out there on the ice?","e":"You always said there was nothing in the dark. You never once came in to look.","v":"You carried her up those steps when she was small. You dropped her once. Nobody else knows that, and I am sorry that I do.","b":"But his lamp went out, and when a lamp goes out they come closer. You have to be ready, Mademoiselle. Hit my straw man. He does not mind.","c":"Three graves by the chapel are standing open. The song will wake what is in them. Take this salt, one hand of it for each grave.","k":"IF SHE HOLDS ON, SHE FALLS IN. EVERY ONE OF US WAS HELD BY SOMEBODY."}
	while m.title == null and not m.playing:
		await get_tree().process_frame
	if m.tscreen:
		m.tscreen.visible = false
	m.dlg.live = true
	m.dlg.sp = ""
	m.dlg.expr.clear()
	m.dlg.say(z[1],T[z[1]],z[2] if z.size() > 2 else "")
	for i in 26:
		m.dlg.a = 1.0
		m.dlg.pa = 1.0
		m.dlg.px = 0.0
		m.dlg.vt = minf(m.dlg.vt,40.0)
		m.dlg.syl = 1.0
		await w(1)
		if i > 12 and Stream.I and Stream.I.ready_now():
			break
	m.dlg.tx.visible_characters = -1
	await w(3)
	await snap("ui_face_"+"_".join(z.slice(1)))
	m.dlg.live = false
	m.dlg.typing = false
	m.dlg.next_.emit()
	if m.tscreen:
		m.tscreen.visible = true
	await w(2)
func do_push(_z) -> void:
	## the way from the title into the first loading scene
	await until(5.0)
	if m.title is TitleFilm:
		m.title.show_v = 1.0
	m.start(false)
	var i := 0
	for s in [.35,.8,1.25,1.7,2.4]:
		var t0: float = m.loader.t
		while (m.loader.t if m.loader.live else 0.0) < s:
			await get_tree().process_frame
		await snap("ui_push_%d" % i)
		i += 1

func do_shape(z) -> void:
	## shape:1260:540[:left:top:right:bottom]  the window is folded into this shape, with a cutout if one is given. Everything after it is
	## photographed in it. The X server must be at least as large
	RenderingServer.render_loop_enabled = true
	UI.notch = Rect2(float(z[3]),float(z[4]),float(z[5]),float(z[6])) if z.size() > 6 else Rect2()
	get_window().size = Vector2i(int(z[1]),int(z[2]))
	for i in 6:
		await RenderingServer.frame_post_draw
	m.hud.layout()
	RenderingServer.render_loop_enabled = false
	shape_n = "%sx%s_" % [z[1],z[2]]
	print("SHAPE ",z[1],"x",z[2]," canvas ",m.lsize," one mm = %.1f px" % UI.mm)
func do_cfg(z) -> void:
	## cfg:lefty:1  cfg:reach:.6
	G.cfg[z[1]] = (float(z[2]) if z[2].contains(".") else (int(z[2]) == 1 if typeof(G.cfg[z[1]]) == TYPE_BOOL else int(z[2])))
	UI.apply()
	shape_n += z[1]+z[2]+"_"
func do_begin(_z) -> void:
	## from the title into the world, without the waiting
	for f in ["woke","lan","flare"]:
		G.d.flags[f] = true
	G.d.cp = "village"
	G.save()
	m.start(true)
	while not m.playing or m.loader.live:
		await get_tree().process_frame
	await w(10)

func do_water(z) -> void:
	## water:tap water:hold water:swipe water:good water:lock water:song water:hand  : lights that ask for a finger, with a finger on them
	while not m.playing:
		await get_tree().process_frame
	G.bot = false
	rich()
	await at(4400.0)
	for t in m.world.trigs:
		t.done = true
	m.world.gaze.cd = 1e9
	var q: QTE = m.qte_ui
	match z[1]:
		"tap","hold","swipe","good":
			q.start(3,"Tear free",30.0,m.world.pl.position,{"tap":"","good":"","swipe":"left"}.get(z[1],z[1]))
			q.t = 18.0
			q.pop = 1.0
			q.bar = 1.0
			await w(4)
			if z[1] == "hold":
				q.held = .34
			if z[1] == "good":
				q.good = .62
				q.gp = q.o
				q.o = Vector2(q.size.x*.30,q.size.y*.5)
				Liquid.dip(q.gp,.75,560.0,.15)
			Liquid.at = q.o+Vector2(-120,70)
			Liquid.since = FX.t
			Liquid.down = true
			await w(3)
			q.held = .34 if z[1] == "hold" else -1.0
			await snap("ui_water_"+z[1])
			q.live = false
			q.bar = 0.0
			q.good = 0.0
			Engine.time_scale = 1.0
			m.pm.set_shader_parameter("drain",0.0)
		"lock":
			for r in Moonlock.READ:
				G.d.flags["read_"+r] = true
			m.moonlock()
			await w(5)
			var M: Moonlock = null
			for c in m.ui.get_children():
				if c is Moonlock:
					M = c
			M.a = 1.0
			M.drag = 1
			Liquid.at = M.c+Vector2(-M.R[1],-60)
			Liquid.since = FX.t
			Liquid.down = true
			await w(12)
			await snap("ui_water_lock")
			M.done.emit(false)
			await w(40)
		"hand":
			var F := Finale.new()
			m.cl(3).add_child(F)
			m.hud.shown = false
			while F.ph < 1:
				await w(1)
			for i in 60:
				F.hold = .62
				F.hand_a = 1.0
				await w(1)
			F.hold = .62
			await snap("ui_water_hand")
			F.get_parent().queue_free()
			m.hud.shown = true
	Liquid.down = false
	await w(3)
func do_ink(z) -> void:
	## ink:.45  the dark between two places, half way
	m.ink.visible = true
	m.ink.material.set_shader_parameter("t",float(z[1]))
	await snap("ui_ink_"+z[1].replace(".",""))
	m.ink.visible = false
