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
