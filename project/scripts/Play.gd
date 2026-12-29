class_name Play extends Node
## dev only: plays the game with the real controls from the first step to the ending and reports every place it gets stuck
var m
var w: World
var pl: Player
var fails := []
var t0 := 0
var snaps := false
var deaths := 0
var was_dead := false
var god := false
var sk := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func log_(s: String) -> void:
	print("PLAY %6.1f x=%d y=%d hp=%d q=%d | %s" % [G.d.time, int(pl.position.x) if pl else 0, int(pl.position.y) if pl else 0, G.d.hp, G.qstep("main"), s])
func fr(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame
func hold(a: String, v: bool) -> void:
	if v:
		Input.action_press(a,1.0)
	else:
		Input.action_release(a)
func rel() -> void:
	for a in ["left","right","jump","dash","flare","down"]:
		Input.action_release(a)
func free_() -> void:
	var n := 0
	while is_instance_valid(w) and (m.busy or not pl.ctl) and n < 6000:
		await fr()
		n += 1
	if n >= 6000:
		log_("LOCKED: control never came back")
		fails.append("lock")
func snap(n: String) -> void:
	if not snaps:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/work/shots/p%02d_%s.png" % [sk,n])
	sk += 1
func tap(a: String, n := 3) -> void:
	hold(a,true)
	await fr(n)
	hold(a,false)
func fight() -> void:
	for e in w.enemies:
		if is_instance_valid(e) and e.visible and e.st != "dead" and not e.hang and absf(e.position.x-pl.position.x) < 260 and absf(e.position.y-pl.position.y) < 160 and G.flag("flare") and pl.light > .4:
			if e.kind != "weeper":
				pl.face = signf(e.position.x-pl.position.x)
				await tap("flare",2)
				return
func walk(x: float, tol := 26.0, tmax := 26.0, y := INF, air := false) -> bool:
	var t := 0.0
	var stuck := 0.0
	var jt := 0.0
	var last := pl.position.x
	while is_instance_valid(w):
		if pl.st == "dead":
			rel()
			deaths += 1
			log_("DIED (walking to %d)" % int(x))
			while is_instance_valid(w) and pl.st == "dead":
				await fr()
			await fr(40)
			await free_()
			G.d.hp = G.max_hp()
		if m.busy or not pl.ctl:
			rel()
			await free_()
		var d := x-pl.position.x
		if absf(d) < tol and (pl.is_on_floor() or air) and (y == INF or absf(pl.position.y-y) < 60):
			rel()
			return true
		hold("right",d > 0)
		hold("left",d < 0)
		var dt := get_physics_process_delta_time()
		t += dt
		jt -= dt
		stuck = stuck+dt if absf(pl.position.x-last) < 1.0 else maxf(0,stuck-dt*2)
		last = pl.position.x
		var f := signf(d)
		var gap := pl.is_on_floor() and ground_below(pl.position.x+f*70,pl.position.y) > 120
		if jt <= 0:
			hold("jump",false)
		if pl.is_on_floor() and jt <= -.05 and (stuck > .14 or gap or (y != INF and y < pl.position.y-50 and absf(d) < 240)):
			hold("jump",true)
			jt = .42
			stuck = 0
		elif not pl.is_on_floor() and pl.velocity.y > 40 and G.has("feather") and pl.can_dj and jt <= -.05 and (y == INF or y < pl.position.y-10 or ground_below(pl.position.x+f*40,pl.position.y) > 300):
			hold("jump",true)
			jt = .4
		elif not pl.is_on_floor() and pl.velocity.y > 200 and G.has("brooch") and pl.can_dash and ground_below(pl.position.x,pl.position.y) > 500:
			await tap("dash",2)
		if god:
			pl.inv = maxf(pl.inv,.3)
		await fight()
		await fr()
		if t > tmax:
			rel()
			log_("STUCK going to x=%d y=%s near=%s st=%s" % [int(x),str(y),w.near.get("id","-"),pl.st])
			fails.append("walk %d" % int(x))
			return false
	return false
func ground_below(x: float, y: float) -> float:
	var sp := pl.get_world_2d().direct_space_state
	var r := sp.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x,y-40),Vector2(x,y+900),1))
	return 9999.0 if r.is_empty() else r.position.y-y
func use(id: String) -> void:
	await fr(4)
	for i in 40:
		if w.near.get("id","") == id:
			break
		else:
			await fr()
	if w.near.get("id","") != id:
		log_("NO PROMPT for %s (near=%s)" % [id,w.near.get("id","-")])
		fails.append("use "+id)
		return
	await w.use_near()
	await fr(3)
	if is_instance_valid(w):
		await free_()
	log_("used "+id)
func drop() -> void:
	hold("down",true)
	await fr(24)
	hold("down",false)
	await fr(24)
func bell(i: int) -> void:
	if i == 2:
		var j := 3 if pl.position.x > w.bells[2].x else 1
		await walk(w.bells[j].x,30,20,w.bells[j].y)
	await walk(w.bells[i].x,30,30,w.bells[i].y)
	await use("bell%d" % i)
func go(main) -> void:
	m = main
	snaps = "--snaps" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speed="):
			Engine.time_scale = float(a.substr(8))
			Engine.max_physics_steps_per_frame = 32
	while not m.playing:
		await get_tree().process_frame
	w = m.world
	pl = w.pl
	await fr(20)
	await free_()
	log_("START")
	t0 = Time.get_ticks_msec()
	var from := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = int(a.substr(7))
	if from < 1:
		await snap("start")
		await walk(70,40)
		await use("ribbon")
		await walk(905,20)
		await use("home")
		await snap("street")
		await walk(2010-60,40)
		await use("vautrin")
		await walk(2470)
		await snap("well")
		await walk(2560,40)
		await use("bastien")
		await walk(3440,30)
		await use("gate")
		await walk(905,20,40)
		await use("home")
		await snap("house")
	if from < 2:
		if from == 1:
			G.d.flags["home_in"] = true
			G.give("key",false)
			pl.place(Vector2(27150,-2))
			await fr(20)
		await walk(28040,30)
		await use("hearth")
		await fr(150)
		await walk(27880,24)
		await use("p1")
		await snap("hearth")
		await walk(28860,20,20)
		await walk(28330,24,30,-470)
		await use("desk")
		await snap("desk")
		await walk(28040,24,20,-470)
		await use("bed")
		await walk(27560,24,20,-470)
		await use("p2")
		await walk(27110,24,20,-470)
		await use("bal_out")
		await snap("balcony")
		await walk(1560,40,20,-392)
		await walk(1880,40,20,-462)
		await snap("planks")
		await walk(2180,40,20,-420)
		await walk(2470,30,20,-436)
		await walk(2520,24)
		await use("b2")
		await walk(31560,24,20,-470)
		await use("p3")
		await fr(120)
		await snap("inn_up")
		await walk(31080,24,25,-470)
		await use("sheet")
		await drop()
		await fr(30)
		await walk(31000,24,25,0)
		await snap("inn")
		await use("inn_out")
		await walk(905,20,40)
		await use("home")
		await walk(28290,24,25,0)
		await use("cellar")
		log_("--- crypt")
	if from < 3:
		if from == 2:
			for k in ["flare","home_in","millopen","crypt_in"]:
				G.d.flags[k] = true
			pl.place(Vector2(20230,-2))
			await fr(20)
		await snap("crypt")
		await walk(20720,30,20)
		hold("right",true)
		var n := 0
		while not w.plate_on and n < 900:
			await fr()
			n += 1
			await fight()
		rel()
		if not w.plate_on:
			log_("CRATE did not reach the plate, crate x=%d" % int(w.crate.position.x))
			fails.append("crate")
		await fr(120)
		await snap("plate")
		await walk(22600,40,30)
		await free_()
		await fr(60)
		await snap("weeper")
		god = true
		var sol := [1,3,3,1]
		for i in 4:
			var ip: Vector2
			for q in w.inters:
				if q.id == "mir%d" % i:
					ip = q.p
			if i == 2:
				await walk(22820,30,30,-190)
				await walk(23130,30,20,-345)
			await walk(ip.x,40,30,ip.y)
			var g := 0
			while w.mirrors[i].k != sol[i] and g < 5:
				w.near = {}
				await use("mir%d" % i)
				g += 1
				await fr(12)
		await fr(150)
		await snap("beam")
		if not G.flag("beam"):
			log_("BEAM not solved")
			fails.append("beam")
		await walk(24290,40,30,0)
		await use("brooch")
		await walk(24470,40)
		await use("lift")
		god = false
		log_("--- wood")
	if from < 4:
		if from == 3:
			for k in ["flare","home_in","millopen","crypt_in"]:
				G.d.flags[k] = true
			G.give("brooch",false)
			pl.place(Vector2(3950,-60))
			await fr(20)
		await snap("wood")
		await walk(4560,40)
		await use("shrine_wood")
		await walk(4950,30)
		pl.light = 1.0
		pl.face = 1
		await tap("flare")
		await fr(40)
		await walk(5235,40,25)
		await snap("pit")
		pl.light = 1.0
		pl.face = 1
		await tap("flare")
		await fr(40)
		await walk(5625,40,25)
		await walk(6000,40,25)
		await walk(6450,40)
		await use("corbeau")
		await walk(6660,30)
		pl.light = 1.0
		pl.face = 1
		await tap("flare")
		await fr(20)
		await walk(6790,30)
		await use("shrine_chapel")
		await snap("chapel")
		# The first half is sung by the game; wait for the reply window.
		await walk(7000,40)
		for wait_frame in 600:
			if w.duet.called > 0 and w.duet.sing < 0:
				break
			await fr()
		for i in World.MEL.slice(3,6):
			await bell(int(i))
		await free_()
		await snap("bells")
		if not G.flag("bells"):
			log_("BELLS not solved")
			fails.append("bells")
		await walk(8290,40,30,w.gy(8290))
		await use("altar")
		await walk(8620,30)
		log_("--- cliff")
		await walk(8900,60,40,w.gy(8900,-560))
		await snap("cliff")
		await walk(8990,30)
		await use("shrine_lake")
	if from == 4:
		for k in ["flare","home_in","millopen","crypt_in","bells"]:
			G.d.flags[k] = true
		G.give("brooch",false)
		G.give("feather",false)
		pl.place(Vector2(8990,-560))
		await fr(20)
	if from == 5:
		G.d.flags["chased"] = true
		G.give("feather",false)
		G.give("brooch",false)
		G.d.flags["flare"] = true
		pl.place(Vector2(13100,-484))
		await fr(20)
	if from < 5:
		await walk(10400,60,40)
		await free_()
		log_("--- chase")
		await snap("chase")
		await walk(13180,60,60)
		log_("chased=%s" % str(G.flag("chased")))
	if from < 6:
		await walk(13400,60,20)
		await free_()
		log_("--- boss")
		await snap("boss")
		var bt := 0.0
		while is_instance_valid(w) and not G.flag("boss") and bt < 150:
			if m.busy or not pl.ctl:
				await free_()
			if pl.st == "dead":
				deaths += 1
				log_("DIED at the Keeper")
				while pl.st == "dead":
					await fr()
				await fr(60)
				await free_()
				G.d.hp = G.max_hp()
				if not w.keeper.active:
					await walk(13400,60,30)
					await free_()
			var k = w.keeper
			if k == null or not is_instance_valid(k):
				break
			var d: float = k.position.x-pl.position.x
			pl.inv = maxf(pl.inv,.2)
			if k.exposed and absf(d) < 600:
				pl.light = 1.0
				pl.face = signf(d)
				await tap("flare",2)
				await fr(30)
			else:
				var side := -signf(d+.01)
				var tx: float = k.position.x+side*470.0
				if tx < 13080 or tx > 14660:
					tx = k.position.x-side*470.0
				hold("right",tx > pl.position.x+30)
				hold("left",tx < pl.position.x-30)
				if absf(d) < 300 and pl.can_dash and randf() < .2:
					await tap("dash",2)
				if randf() < .03:
					await tap("jump",12)
				await fr(3)
			bt += 5.0/60.0
		if not G.flag("boss"):
			log_("BOSS not beaten: hp=%s mode=%s" % [str(w.keeper.hp),w.keeper.mode])
			fails.append("boss")
	await free_()
	log_("--- end")
	await snap("after")
	await walk(15470,30,60)
	var e := 0
	while not G.flag("finished") and e < 6000:
		await fr()
		e += 1
	print("PLAY finished=%s deaths=%d time=%.0fs shards=%d fails=%s" % [str(G.flag("finished")),deaths,G.d.time,G.d.shards.size() if G.d.has("shards") else -1,str(fails)])
	get_tree().quit()
