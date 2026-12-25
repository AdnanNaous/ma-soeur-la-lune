class_name March extends Node2D
## The shore of the lake, before the Keeper. The ones who drowned walk home every night, in a long line, in step, and they do not get there.
## They cannot be fought. They look straight ahead. Whoever stands still behind something is a stone to them.
const COVER := [[9335.0,"rocks_b",1.02],[9610.0,"boat",.92],[9880.0,"rocks_a",.62]]
const HW := 84.0
const V := 118.0
# who walks where in the line: figure, steps behind the first, size
const FILE := [["watchman",0.0,1.16],["corbeau",150.0,1.08],["watchman",290.0,1.20],
	["watchman",830.0,1.18],["bastien",980.0,1.02],
	["corbeau",1500.0,1.10],["watchman",1640.0,1.22],["watchman",1790.0,1.14],
	["watchman",2330.0,1.42]]
var w: World
var st := 0                 # 0 not yet, 1 the bell, 2 they walk, 3 they have seen her, 4 over
var x0 := 0.0               # where the first one is
var L: Array = []
var t := 0.0
var step_t := 0.0
var bell_t := 0.0
var seen := 0.0
var hid := 0.0              # how long she has been a stone
var a := 0.0
var tipped := false
var back_x := 9335.0
func build() -> void:
	for q in COVER:
		var s := w.prop(q[1],q[0],w.gy(q[0])+30.0,q[2],7,q[1] == "boat",0.0,.62,true)
		s.modulate = Color(.62,.66,.78)
	w.trig("march",9150,9320,func(): await begin(),func(): return not G.flag("march") and not G.flag("chased") and st == 0 and w.pl.is_on_floor(),false)
func on() -> bool:
	return st in [1,2]
func near(x: float) -> float:
	var b: float = COVER[0][0]
	for q in COVER:
		if absf(q[0]-x) < absf(b-x):
			b = q[0]
	return b
func begin() -> void:
	st = 1
	t = 0.0
	Snd.music("",1.2)
	w.dread.silence(80.0)
	Snd.at("bell_1",Vector2(w.pl.position.x+1300.0,-700.0),2,.52)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	if not G.flag("march_said"):
		G.set_flag("march_said")
		await Pz.note(w,"march0")
	form(w.pl.position.x+1250.0)
func form(x: float) -> void:
	wipe()
	x0 = x
	st = 2
	seen = 0.0
	for q in FILE:
		var c := Actor.new(q[0],q[2])
		c.z_index = 3
		w.add_child(c)
		c.play("walk" if c.A.anims.has("walk") else "idle",13,true,fposmod(q[1]*.013,1.0)*8.0)
		c.face = -1.0
		c.mat.set_shader_parameter("gain",.50)
		c.mat.set_shader_parameter("rimk",1.25)
		c.mat.set_shader_parameter("rimc",Color(.62,.78,1.0))
		c.modulate.a = 0.0
		c.set_meta("o",q[1])
		L.append(c)
	# the last one is the tallest, and he is the only one with a light
	var g := FX.glow(Color(.66,.82,1.0,.5),150)
	g.position = Vector2(-30,-120)
	L[-1].add_child(g)
func wipe() -> void:
	for c in L:
		if is_instance_valid(c):
			c.queue_free()
	L.clear()
func reset() -> void:
	wipe()
	if st != 4:
		st = 0
	if w and w.pl:
		w.pl.hide_ = false
func hidden() -> bool:
	var p := w.pl
	return absf(near(p.position.x)-p.position.x) < HW and absf(p.velocity.x) < 40.0 and absf(p.inp) < .2 and p.is_on_floor() and p.att <= 0 and p.ch < 0 and p.act.anim != "cast"
func caught() -> void:
	## no blow and no wound: they simply all stop. Then it is a little earlier again
	st = 3
	w.lock()
	Snd.hush(-40.0)
	for c in L:
		c.speed = 0.0
		c.face = signf(w.pl.position.x-c.position.x)
		c.mat.set_shader_parameter("rimk",2.4)
	FX.buzz(140,1.0)
	await get_tree().create_timer(.05 if G.bot else 1.5).timeout
	w.pl.act.lantern_on = false
	G.main.dark(1.0,.25)
	await get_tree().create_timer(.05 if G.bot else .9).timeout
	Snd.at("breath",w.pl.position,2,.8)
	Snd.hush(0.0)
	w.pl.light = minf(w.pl.light,.25)
	w.pl.place(Vector2(back_x-20.0,w.gy(back_x)-4.0))
	w.snap_cam()
	var x := maxf(x0+320.0,back_x+760.0)
	form(minf(x,back_x+1300.0))
	await get_tree().create_timer(.05 if G.bot else .6).timeout
	w.pl.act.lantern_on = true
	G.main.dark(0.0,1.0)
	w.lock(false)
	G.main.hud.hint("Stand still behind something until they have passed.","")
func over() -> void:
	st = 4
	G.set_flag("march")
	wipe()
	w.pl.hide_ = false
	w.pl.act.lantern_on = true
	await Pz.note(w,"march1")
	G.shard("march")
	Snd.cur = "x"
	Snd.music(World.ZN["lake"].mus,4.0)
	G.save()
func _process(dt: float) -> void:
	if w.pl == null or st in [0,4]:
		return
	if w.zone != "lake":
		if st == 2:
			reset()
		return
	if st == 3 or G.main.busy or w.pl.st == "dead":
		return
	t += dt
	var p := w.pl
	FX.fear = maxf(FX.fear,.12)
	if st == 1:
		return
	x0 -= V*dt
	var hd := hidden()
	hid = hid+dt if hd else 0.0
	p.hide_ = hd and hid > .12
	p.act.lantern_on = not p.hide_
	step_t -= dt
	bell_t -= dt
	var close := 1e9
	var hot := 0.0
	for c in L:
		var x: float = x0+float(c.get_meta("o"))
		c.position = Vector2(x,w.gy(x)+2.0+2.0*absf(sin(t*3.0+x*.01)))
		# out of the fog, along the shore, and into the fog at the cliff
		c.modulate.a = clampf(1.15-absf(x-p.position.x)/900.0,0.0,1.0)*clampf((x-8860.0)/160.0,0.0,1.0)
		var d := x-p.position.x          # they look to the left
		close = minf(close,absf(d))
		if d > -70.0 and d < 380.0 and absf(p.position.y-c.position.y) < 330.0:
			hot = maxf(hot,1.0-maxf(0.0,d)/520.0)
	if step_t <= 0:
		step_t = .56
		if close < 1100.0:
			Snd.at("step_snow_%d" % (randi()%4),Vector2(clampf(x0,p.position.x-500.0,p.position.x+700.0),p.position.y),-4,.72)
	if bell_t <= 0:
		bell_t = 4.6
		Snd.at("bell_1",Vector2(x0+2330.0,p.position.y-200.0),-4,.52)
	if hot > 0.0 and not p.hide_:
		seen += dt*(1.5+2.6*hot)
		if seen > .25 and fmod(seen,.25) < dt*3.0:
			FX.buzz(24,.6)
	else:
		seen = maxf(0.0,seen-dt*1.2)
	if p.hide_:
		back_x = near(p.position.x)
		if close < 220.0:
			Snd.threat(.7)
			if fmod(t,.9) < dt:
				Snd.play("heartbeat",0,1.0,0)
				FX.buzz(14,.3)
	elif not tipped and t > 5.0 and x0-p.position.x < 800.0:
		tipped = true
		G.main.hud.hint("Stand still behind something until they have passed.","")
	for c in L:
		c.mat.set_shader_parameter("rimk",1.25+seen*1.6)
	if seen >= 1.0:
		caught()
		return
	var last := x0+2330.0
	if last < p.position.x-430.0 or last < 8890.0:
		over()
