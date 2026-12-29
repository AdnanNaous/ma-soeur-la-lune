extends Node
## dev only: stages every riddle and set piece for a picture. --do=pz:moon,letter,plate,...   Not part of the exported game.
var S          # Shots
var m
var W: World
func w(f: int) -> void:
	for i in f:
		await get_tree().process_frame
func snap(n: String) -> void:
	await S.snap("pz_"+n)
func at(x: float, y: float) -> void:
	m.busy = false
	W.pl.ctl = true
	W.pl.inv = 9999
	W.pl.place(Vector2(x,y))
	W.zone = ""
	W.set_zone(W.zone_at(x),true)
	W.snap_cam()
func go(s, mm, what: String, N: int) -> void:
	S = s
	m = mm
	W = m.world
	G.bot = false
	for k in what.split(","):
		if has_method("do_"+k):
			await call("do_"+k,N)
	get_tree().quit()
func do_moon(N: int) -> void:
	m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for r in Moonlock.READ:
		G.set_flag("read_"+r)
	var z := Moonlock.new()
	m.ui.add_child(z)
	await w(4)
	z.a = 1.0
	await w(N)
	await snap("moon_0")
	z.sun = 2.0*Moonlock.STEP
	z.vsun = z.sun
	z.moved = true
	z.speak("The red one never moves.")
	z.tick()
	await w(N*2)
	await snap("moon_1")
	z.solve()
	await w(N)
	await snap("moon_2")
	z.queue_free()
	await w(2)
	m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
func do_letter(N: int) -> void:
	m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var z := LetterPz.new()
	m.ui.add_child(z)
	await w(4)
	z.a = 1.0
	await w(N)
	await snap("letter_0")
	for q in z.P.duplicate():
		if not q.no:
			q.t = 0
			q.cell = q.j*z.cols+q.i
			q.p = z.home(q)
			q.r = 0.0
			z.fits(q)
	z.lang = true
	z.lan = z.org+Vector2(300,480)*z.k
	await w(N*2)
	await snap("letter_1")
	z.finish()
	await w(N*2)
	await snap("letter_2")
	z.queue_free()
	await w(2)
	m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
func do_plate(N: int) -> void:
	W.crate.position.x = Crypt.PLATE
	at(21450,-4)
	await w(N*2)
	await snap("plate_0")
	W.crypt.stone.loosen(2.0,W.pl.position)
	await w(110)
	await snap("plate_1")
func do_beam(N: int) -> void:
	G.set_flag("weeper")
	W.plate_on = true
	G.set_flag("siege_ossuary")
	for t in W.trigs:
		t.done = true
	W.mirrors[0].k = 1
	W.mirrors[0].a = 45.0
	W.redraw_beam()
	at(23020,-4)
	W.pl.face = -1.0
	W.crypt.her.st = "stalk"
	W.crypt.her.position.x = 23330
	await w(N)
	await snap("beam_0")
	W.crypt.her.position.x = Crypt.PLINTH
	W.pl.face = 1.0
	await w(N)
	W.crypt.take_place(true)
	W.redraw_beam()
	await w(N)
	await snap("beam_1")
	at(23150,-350)
	W.mirrors[2].k = 3
	W.mirrors[2].a = 135.0
	W.redraw_beam()
	await w(N)
	await snap("beam_2")
func do_water(N: int) -> void:
	for t in W.trigs:
		t.done = true
	at(36100,-4)
	await w(N)
	await snap("water_0")
	W.cist.raft.position.x = 36780
	at(36900,-4)
	await w(N)
	await snap("water_1")
	W.cist.tank = 2
	W.cist.tk = 60.0
	W.cist.lv = Cistern.TOP
	W.cist.raft.position.y = Cistern.TOP-40.0
	at(36800,-300)
	await w(N*2)
	await snap("water_2")
	at(36500,-160)
	await w(N*2)
	await snap("water_3")
func do_bells(N: int) -> void:
	for t in W.trigs:
		t.done = true
	at(7430,W.bells[2].y-4)
	W.duet.ph = 1
	W.duet.sing = 0
	await w(N*3)
	await snap("bells_0")
	W.duet.ph = 1
	W.duet.sing = -1
	W.duet.called = 1
	W.duet.br = 1.0
	at(7650,W.bells[3].y-4)
	await w(N*2)
	await snap("bells_1")
func do_race(N: int) -> void:
	at(Race.X0+420,-4)
	await w(N)
	await snap("race_0")
	at(Race.X0+1500,-20)
	W.race.start(0)
	W.race.calm_ = 0.0
	W.race.fx_ = Race.X0+1360
	await w(N*2)
	await snap("race_1")
	at(Race.X0+2300,-4)
	await w(N)
	await snap("race_2")
	at(Race.X0+3600,-150)
	await w(N)
	await snap("race_3")
func do_march(N: int) -> void:
	for t in W.trigs:
		t.done = true
	G.set_flag("march_said")
	at(9330,W.gy(9330)-4)
	W.march.st = 2
	W.march.form(9330.0+300.0)
	await w(N*3)
	await snap("march_0")
	W.march.x0 = 9330.0-1300.0
	at(9610,W.gy(9610)-4)
	W.march.x0 = 9610.0-1900.0
	await w(N*3)
	await snap("march_1")
	W.march.x0 = 9610.0-2150.0
	at(9450,W.gy(9450)-4)
	W.march.seen = .7
	await w(N)
	await snap("march_2")
func do_roof(N: int) -> void:
	for t in W.trigs:
		t.done = true
	at(Flame.R+990,-1470)
	await w(N)
	await snap("roof_0")
	W.flame.ph = 2
	W.flame.t = 0.0
	at(Flame.R+1240,-1470)
	await w(N*3)
	await snap("roof_1")
	G.set_flag("tower_lamp")
	W.flame.lit()
	at(Flame.R+1720,-1470)
	await w(N*2)
	await snap("roof_2")
func do_shadow(N: int) -> void:
	for k in ["white","kgate","kclock"]:
		G.set_flag(k)
	for t in W.trigs:
		t.done = true
	at(Keep.K0+5330,-104)
	await w(N*2)
	await snap("shadow_0")
	G.d["kturn"] = [0,4]
	W.keep.cart.position.x = W.keep.best()+90.0
	await w(N*2)
	await snap("shadow_1")
	W.pl.ctl = false
	W.keep.cart.position.x = W.keep.best()
	print("BEST ",W.keep.best()-Keep.K0," gap ",W.keep.gap())
	await w(N*2)
	await snap("shadow_2")
