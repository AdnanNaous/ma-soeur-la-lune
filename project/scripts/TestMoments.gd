extends Node
## Every kind of moment of the game, disturbed in every way a hand, a pocket or a phone can disturb it. Afterwards nothing may be left over:
## hands free, time running, picture open, nothing still pressed, she walks. One world for all of them, like one long evening.
##   --only=word   only the moments with this word (or "x <word>" only this disturbance)
var t
var rnd := RandomNumberGenerator.new()
func inter(id: String) -> void:
	## use a thing exactly as the button does
	for i in t.w().inters:
		if i.id == id:
			t.put(i.p.x,i.p.y-4.0)
			t.w().near = i
			t.w().use_near()
			return
func moments() -> Dictionary:
	## name -> how it begins. It is not waited for: the disturbance comes in the middle
	var m = t.m
	return {
		"standing":func(): t.put(700.0),
		"running":func(): t.put(300.0); Input.action_press("right"); get_tree().create_timer(.8).timeout.connect(func(): Input.action_release("right")),
		"jump":func(): t.put(700.0); Input.action_press("jump"); get_tree().create_timer(.2).timeout.connect(func(): Input.action_release("jump")),
		"moth step":func(): t.put(700.0); t.p().dash_buf = .14,
		"blow":func(): t.put(700.0); t.p().att_buf = .2,
		"heavy blow":func(): t.put(700.0); Input.action_press("strike"); get_tree().create_timer(.7).timeout.connect(func(): Input.action_release("strike")),
		"flare":func(): t.put(700.0); t.p().flare(true),
		"hurt":func(): t.put(700.0); t.p().inv = 0; t.p().hurt(t.p().position+Vector2(50,0)),
		"talk":func(): inter("vautrin"),
		"note":func(): inter("well"),
		"door":func(): inter("home"),
		"door out":func(): inter("home_out"),
		"stairs up":func(): t.put(28850.0,-4.0); t.w().take_stairs(28850.0,28400.0,true),
		"stairs down":func(): t.put(28400.0,-474.0); t.w().take_stairs(28850.0,28400.0,false),
		"shrine":func(): inter("shrine_village"),
		"painting":func(): inter("p1"),
		"moon lock":func(): G.d.flags.erase("millopen"); inter("cellar"),
		"letter puzzle":func(): G.d.flags.erase("letter_done"); inter("desk"),
		"memory":func(): t.w().lock(); await m.cine.play("memory3"); t.w().lock(false),
		"gift":func(): t.w().lock(); await m.ability("Test","Only a test.","flare"); t.w().lock(false),
		"slow moment":func(): t.put(700.0); m.qte(3,"Test",1.2,t.p().position+Vector2(0,-100),"any"),
		"slow swipe":func(): t.put(700.0); m.qte(1,"Test",1.2,t.p().position+Vector2(0,-100),"down"),
		"fall":func(): t.put(35000.0,-4.0); t.p().position.y = t.w().kill_y(t.p().position)+4.0,
		"death":func(): t.put(700.0); G.d.hp = 1; t.p().inv = 0; t.p().hurt(t.p().position+Vector2(50,0)),
		"ambush":func(): t.put(1500.0); t.w().siege("test",1000.0,2000.0,[["shade"]]),
		"ambush, death":func(): t.put(1500.0); t.w().siege("test",1000.0,2000.0,[["shade"]]); await t.secs(1.0); G.d.hp = 1; t.p().inv = 0; t.p().hurt(t.p().position+Vector2(50,0)),
		"moon looks":func(): t.put(700.0); t.w().gaze.cd = 0.0,
		"caught":func(): t.put(23000.0,-4.0); m.scare("weeper"),
		"mirrors open":func(): G.d.flags.erase("beam"); t.put(23000.0,-4.0); t.w().beam_done(),
		"weeper":func(): t.put(22500.0,-4.0); t.w().weeper_intro(),
		"bells":func(): t.put(7600.0); G.d.flags.erase("bells"); t.w().duet.finish_(),
		"one bell":func(): t.put(7600.0); G.d.flags.erase("bells"); t.w().ring(1),
		"the mill race":func(): G.d.flags.erase("race"); t.w().go_mill(),
		"boards fall":func(): t.put(Race.X0+950.0,-4.0); t.w().race.start(0),
		"the march sees her":func(): t.put(10600.0); t.w().march.caught(),
		"clock of the keep":func(): inter("kclock"),
		"into the Dark":func(): t.w().deep.enter_dark(),
		"out of the Dark":func(): t.w().deep.out_of_dark(),
		"candles":func(): t.put(53300.0,-4.0); G.d.flags.erase("candles"); t.w().deep.solved(),
		"mad crypt door":func(): t.w().go_crypt(),
		"hidden road":func(): t.w().road.go_in(),
		"new room":func(): t.put(4300.0); t.w().zone = ""; t.w().set_zone("village",true)}
func disturb() -> Dictionary:
	var m = t.m
	return {
		"phone away":func(): await t.away(.3),
		"focus lost":func(): t.phone(NOTIFICATION_APPLICATION_FOCUS_OUT); await t.secs(.2); t.phone(NOTIFICATION_APPLICATION_FOCUS_IN),
		"back":func(): t.back(); await t.secs(.3); t.back(),
		"menu":func(): t.finger(4,m.hud.B.menu.p,true); await t.frames(3); t.finger(4,m.hud.B.menu.p,false); m.open_menu(); await t.secs(.5),
		"fold":func(): await t.screen(1200,1080); await t.secs(.3); await t.screen(2400,1080); await t.secs(.2); await t.screen(1920,1080),
		"five fingers":func(): await five(),
		"thumbs held":func(): await held(),
		"drumming":func(): await drum(),
		"away with fingers down":func(): t.stick(1.0,7); t.finger(8,m.hud.B.jump.p,true); await t.frames(2); await t.away(.2); await t.secs(.1); t.finger(7,Vector2.ZERO,false); t.finger(8,Vector2.ZERO,false)}
func through() -> void:
	## the thumb stays on the stick through a fall and through a door, and she runs on as soon as the picture is open
	for z in [["a fall",func(): t.put(35000.0,-4.0); await t.secs(.3)],["a door",func(): inter("home"); await t.secs(.1)]]:
		if t.only != "" and not "thumb" in t.only:
			return
		t.look()
		t.put(700.0 if z[0] == "a door" else 34600.0,-4.0 if z[0] != "a door" else INF)
		await t.secs(.3)
		t.stick(1.0,7)
		await t.secs(.3)
		if z[0] == "a door":
			inter("home")
		else:
			t.p().position.y = t.w().kill_y(t.p().position)+4.0
		await t.until(func(): return t.m.busy,2.0)
		var worst := 0.0
		var x0 := INF
		while t.m.busy or not t.p().ctl or t.watch.curtain() > .97:
			if t.watch.curtain() > .97 and not t.p().ctl == false:
				worst = maxf(worst,absf(t.p().velocity.x))
			await get_tree().process_frame
		x0 = t.p().position.x
		await t.secs(.7)
		t.ok("thumb held through "+z[0]+": does not run in the dark",worst < 20.0,"%d px/s" % int(worst))
		t.ok("thumb held through "+z[0]+": runs on afterwards",t.p().position.x > x0+60.0,"%d px" % int(t.p().position.x-x0))
		t.finger(7,t.down.get(7,Vector2.ZERO),false)
		await t.secs(.3)
		t.ok("thumb held through "+z[0]+": stops when it is lifted",absf(t.p().velocity.x) < 20.0 or t.m.busy,int(t.p().velocity.x))
		await t.calm(20.0)
func five() -> void:
	var s: Vector2 = t.m.hud.size
	for i in 5:
		t.finger(10+i,Vector2(rnd.randf_range(40,s.x-40),rnd.randf_range(40,s.y-40)),true)
	await t.secs(.25)
	for i in 5:
		t.slide(10+i,t.down[10+i]+Vector2(rnd.randf_range(-120,120),rnd.randf_range(-120,120)),Vector2(20,20))
	await t.secs(.25)
	for i in 5:
		t.finger(10+i,t.down[10+i],false)
func held() -> void:
	## stick and buttons stay down while everything else happens, and are let go only much later
	t.stick(-1.0,7)
	t.finger(8,t.m.hud.B.jump.p,true)
	t.finger(9,t.m.hud.B.strike.p,true)
	await t.secs(1.4)
	for i in [7,8,9]:
		t.finger(i,t.down.get(i,Vector2.ZERO),false)
func drum() -> void:
	var s: Vector2 = t.m.hud.size
	for i in 14:
		var q := Vector2(rnd.randf_range(20,s.x-20),rnd.randf_range(20,s.y-20))
		t.finger(3,q,true)
		await t.frames(2)
		t.finger(3,q,false)
		await t.frames(1+rnd.randi()%4)
var base := {}
func fresh_world() -> bool:
	return await t.start(base)
func run() -> void:
	rnd.seed = t.sd
	base = t.state("lake",{"cp":"village","items":["oil","ribbon"],"flags":["feather","met_corbeau","crack","road_in","caught"]})
	if not await fresh_world():
		t.ok("the evening begins",false,t.stuck())
		return
	t.quiet_world()
	await through()
	var M := moments()
	var D := disturb()
	var ox := ""
	var om := ""
	if t.only.begins_with("x "):
		ox = t.only.substr(2)
	else:
		om = t.only
		if " x " in om:
			ox = om.get_slice(" x ",1)
			om = om.get_slice(" x ",0)
	for a in M:
		if om != "" and not om in a:
			continue
		for b in D:
			if ox != "" and not ox in b:
				continue
			await one(a,M[a],b,D[b])
	await t.title()
func one(a: String, begin: Callable, b: String, bother: Callable) -> void:
	var k := a+" x "+b
	G.d = base.duplicate(true)
	t.p().act.wear(G.outfit())
	t.p().light = 1.0
	t.w().zoom_t = 1.12
	t.look()
	begin.call()
	rnd.seed = hash(k)+t.sd     # each case is the same when it is run alone
	var at := rnd.randf_range(.03,1.3)
	await t.secs(at)
	await bother.call()
	var good: bool = await t.calm(45.0)
	t.release()
	var s: String = t.stuck() if not good else await t.sound_()
	if s != "":
		# is it only slow, or is it broken for good?
		if await t.calm(30.0) and (await t.sound_()) == "":
			s = "came back late: "+s
	t.ok(k,s == "","at %.2f s: %s" % [at,s] if s != "" else "")
	var z: String = t.seen(["long dark"] if a in ["weeper","caught","into the Dark"] else [])
	if z != "":
		t.ok(k+": pictures",false,"at %.2f s: %s" % [at,z])
	if s != "":
		await fresh_world()
		t.quiet_world()
