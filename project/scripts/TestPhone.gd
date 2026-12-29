extends Node
## What a phone does to a game: calls, the pocket, lost fingers, all fingers at once, a tired memory, vibration.
var t
const OUT := NOTIFICATION_APPLICATION_FOCUS_OUT
const IN := NOTIFICATION_APPLICATION_FOCUS_IN
const PAUSE := NOTIFICATION_APPLICATION_PAUSED
const RESUME := NOTIFICATION_APPLICATION_RESUMED
func awake() -> String:
	## after the phone came back: sound on, clock running, and the world stands only when the menu is there
	var e := []
	if AudioServer.is_bus_mute(0):
		e.append("still silent")
	if t.m.away:
		e.append("still asleep")
	if absf(Engine.time_scale-1.0) > .02 and not t.m.qte_ui.live and FX.stop_t <= 0.0:
		e.append("time runs at %.2f" % Engine.time_scale)
	if get_tree().paused and not t.m.paused:
		e.append("the world stands and no menu is there")
	return ", ".join(e)
func run() -> void:
	for q in [["fingers",fingers],["calls",calls],["pocket",pocket],["vibration",vibration],["memory",memory],["title",at_title]]:
		if not t.skip(q[0]):
			await q[1].call()
	await t.title()
func fresh() -> void:
	await t.start(t.state("lake",{"cp":"village","items":["oil","ribbon"]}))
	t.quiet_world()
	t.put(700.0)
# ------------------------------------------------------------------
func fingers() -> void:
	await fresh()
	var H: Hud = t.m.hud
	var P: Player = t.p()
	var all := {"jump":"jump","strike":"strike","dash":"dash","flare":"flare"}
	t.look()
	# run, and everything else at the same time
	t.stick(1.0,0)
	await t.secs(.3)
	var i := 1
	P.light = 1.0
	for k in all:
		t.finger(i,H.B[k].p,true)
		i += 1
	await t.frames(2)
	var on: Array = all.keys().filter(func(k): return Input.is_action_pressed(k))
	t.ok("stick and four buttons at once",on.size() == 4 and Input.is_action_pressed("right"),on)
	await t.secs(.3)
	for j in [3,1,4,2]:
		t.finger(j,t.down.get(j,Vector2.ZERO),false)
		await t.frames(2)
	t.ok("let go one after the other, the stick stays",not all.keys().any(func(k): return Input.is_action_pressed(k)) and Input.is_action_pressed("right"),t.stuck())
	t.finger(0,Vector2.ZERO,false)
	await t.frames(3)
	t.ok("all fingers up: nothing pressed",not Input.is_action_pressed("right") and t.stuck() == "" or P.st != "move",t.stuck())
	await t.calm(10.0)
	# the hand of a child: ten fingers, everywhere, dragged across, half of them lost
	var r := RandomNumberGenerator.new()
	r.seed = t.sd
	for round_ in 6:
		for j in 10:
			t.finger(j,Vector2(r.randf_range(10,H.size.x-10),r.randf_range(10,H.size.y-10)),true)
			if j%3 == 0:
				await t.frames(1)
		for s in 6:
			for j in 10:
				if t.down.has(j):
					t.slide(j,t.down[j]+Vector2(r.randf_range(-90,90),r.randf_range(-90,90)),Vector2(9,9))
			await t.frames(2)
		for j in 10:
			if j%2 == 0:
				t.lost(j)
			else:
				t.finger(j,t.down.get(j,Vector2.ZERO),false)
		await t.frames(2)
		await t.calm(20.0)
	var s: String = await t.sound_()
	t.ok("ten fingers, half of them taken by the phone, six times",s == "",s)
	# a lost finger releases its button
	t.put(700.0)
	await t.secs(.3)
	for k in all:
		t.finger(5,H.B[k].p,true)
		await t.frames(3)
		t.lost(5)
		await t.frames(3)
		t.ok("lost finger on "+k,not Input.is_action_pressed(k) and H.B[k].id < 0)
		await t.secs(.6)
	t.stick(1.0,2)
	await t.secs(.2)
	t.lost(2)
	await t.secs(.3)
	t.ok("lost thumb: she stops",absf(t.p().velocity.x) < 20.0,int(t.p().velocity.x))
	# A strike, flare or dash alone must release immediately on a scene lock.
	for k in ["strike","flare","dash"]:
		t.finger(6,H.B[k].p,true)
		await t.frames(2)
		t.w().lock()
		await t.frames(2)
		t.ok(k+" alone released by scene",H.B[k].id < 0 and not Input.is_action_pressed(k))
		t.w().lock(false)
		t.finger(6,Vector2.ZERO,false)
		await t.secs(.5)
	# the same finger comes down twice, its going up was never told
	t.finger(1,H.B.jump.p,true)
	await t.frames(3)
	t.finger(1,H.B.strike.p,true)
	await t.frames(3)
	t.ok("recycled touch immediately releases old jump",H.B.jump.id < 0 and not Input.is_action_pressed("jump"))
	t.finger(1,H.B.strike.p,false)
	await t.secs(.5)
	s = t.stuck()
	t.ok("a finger that never went up",s == "" and H.B.jump.id < 0,s)
	t.release()
	await t.calm(10.0)
	# Twelve short taps, including taps that begin and end within a single
	# physics tick; each grounded jump must still leave the floor.
	t.put(700.0)
	await t.secs(.6)
	for n in 12:
		t.ok("jump begins grounded %d" % n, P.is_on_floor())
		t.finger(9,H.B.jump.p,true)
		t.finger(9,H.B.jump.p,false)
		t.ok("jump accepted %d" % n,await t.until(func(): return P.velocity.y < -100.0,.3))
		t.ok("jump lands %d" % n,await t.until(func(): return P.is_on_floor(),2.0))
	G.set_flag("flare")
	P.light = 1.0
	await t.secs(.5)
	P.light = 1.0
	var before := P.light
	P.flare()
	var spent := P.light
	for n in 50:
		P.flare()
	t.ok("rapid flare spends once",spent < before and is_equal_approx(P.light,spent),P.light)
	await t.secs(.6)
	var after := P.light
	P.flare()
	t.ok("flare is available again after cooldown",P.light < after,P.light)
	s = await t.sound_()
	t.ok("fingers: she plays on",s == "",s+t.seen())
func calls() -> void:
	## every order in which Android can tell it, in every kind of moment
	var orders := {"a call":[OUT,PAUSE,RESUME,IN],"a call, told the other way round":[PAUSE,OUT,IN,RESUME],"a small window over the game":[OUT,IN],"put away twice":[OUT,PAUSE,PAUSE,RESUME,IN],"woken without focus":[OUT,PAUSE,RESUME],"focus without a sleep":[IN,RESUME],"a nervous phone":[OUT,IN,OUT,IN,OUT,PAUSE,RESUME,IN]}
	await fresh()
	for k in orders:
		for where in ["playing","talking","scene","menu"]:
			await t.calm(20.0)
			t.put(700.0)
			await t.secs(.3)
			t.look()
			match where:
				"talking":
					t.w().talk("vautrin")
				"scene":
					(func(): t.w().lock(); await t.m.cine.play("memory3"); t.w().lock(false)).call()
				"menu":
					t.m.open_menu()
			await t.secs(.7)
			var time0: float = G.d.time
			for n in orders[k]:
				t.phone(n)
				await t.secs(.15)
			if orders[k][-1] == OUT or orders[k][-1] == PAUSE:
				t.phone(IN)
			await t.secs(.6)
			var s := awake()
			if s == "" and where == "playing" and k != "focus without a sleep" and not t.m.paused:
				s = "the game goes on although nobody has looked at it yet"
			if s == "" and G.d.time-time0 > 1.2:
				s = "%.1f s of the night passed" % (G.d.time-time0)
			if s == "" and not await t.calm(40.0):
				s = t.stuck()
			if s == "":
				s = await t.sound_()
			if s == "":
				s = t.seen()
			t.ok("%s while %s" % [k,where],s == "",s)
func pocket() -> void:
	## ten minutes in the pocket, in the middle of a fight
	await t.start(t.state("wood",{"flags":["wood_in"]}))
	t.put(5200.0)
	var w: World = t.w()
	var e: Shade = w.enemy(5500.0,5000.0,6000.0,"shade")
	e.st = "chase"
	await t.secs(.4)
	t.p().inv = 0.0
	var hp0: int = G.d.hp
	t.phone(OUT)
	t.phone(PAUSE)
	await t.frames(3)
	var a := [t.p().position,e.position,G.d.time]
	t.ok("in the pocket: saved, silent, still",AudioServer.is_bus_mute(0) and get_tree().paused and not G.read_save(G.SAVE).is_empty() and t.m.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	await t.secs(600.0)
	var b := [t.p().position,e.position,G.d.time]
	t.ok("ten minutes later nothing has moved",a[0].distance_to(b[0]) < 1.0 and a[1].distance_to(b[1]) < 1.0 and b[2]-a[2] < .1 and G.d.hp == hp0,"%s -> %s" % [a,b])
	t.phone(RESUME)
	t.phone(IN)
	await t.secs(.6)
	t.ok("she comes back into the menu, not into a blow",t.m.paused and t.m.menu != null and G.d.hp == hp0)
	await t.calm(20.0)
	var s: String = await t.sound_()
	t.ok("and plays on",s == "",s)
func vibration() -> void:
	await fresh()
	var keep: bool = G.cfg.haptics
	G.cfg.haptics = true
	FX.felt = 0
	t.finger(1,t.m.hud.B.jump.p,true)
	await t.frames(4)
	t.finger(1,Vector2.ZERO,false)
	await t.secs(.8)
	t.ok("a jump can be felt",FX.felt > 0 and FX.felt < 120,"%d ms" % FX.felt)
	# a minute of hard play must not turn the phone into a razor
	FX.felt = 0
	var e := 0.0
	while e < 60.0:
		Input.action_press("strike")
		await t.frames(2)
		Input.action_release("strike")
		await t.frames(14)
		if int(e)%4 == 0:
			t.p().buf = .15
		e += 16.0/60.0
		await t.frames(0)
	t.ok("a minute of blows: the motor rests most of the time",FX.felt < 15000,"%.1f s of 60" % (FX.felt/1000.0))
	G.cfg.haptics = false
	FX.felt = 0
	t.p().flare(true)
	t.p().inv = 0
	t.p().hurt(t.p().position+Vector2(50,0))
	await t.secs(1.0)
	t.ok("switched off is off",FX.felt == 0,"%d ms" % FX.felt)
	G.cfg.haptics = keep
	t.release()
	await t.calm(20.0)
func memory() -> void:
	## the phone says that it has no room left, again and again
	await fresh()
	t.look()
	for i in 5:
		t.phone(NOTIFICATION_OS_MEMORY_WARNING)
		await t.secs(.4)
	var s: String = await t.sound_()
	t.ok("no room left, five times",s == "" and t.seen() == "",s+t.seen())
func at_title() -> void:
	await t.title()
	await t.secs(2.0)
	for n in [OUT,PAUSE]:
		t.phone(n)
	await t.secs(3.0)
	for n in [RESUME,IN]:
		t.phone(n)
	await t.secs(.8)
	t.ok("a call on the title",awake() == "" and not get_tree().paused and t.m.tscreen != null and is_instance_valid(t.m.tscreen),awake())
	# and while the way into the game is open
	G.d = t.state("wood")
	G.save()
	for wait in [.05,.5,1.0,1.6]:
		t.m.start(true)
		await t.secs(wait)
		for n in [OUT,PAUSE]:
			t.phone(n)
		await t.secs(.5)
		for n in [RESUME,IN]:
			t.phone(n)
		await t.loaded(func(): return t.m.playing)
		await t.calm(30.0)
		var s: String = t.stuck()
		if s == "":
			s = await t.sound_()
		t.ok("a call %.2f s after Continue" % wait,s == "",s)
		await t.title()
