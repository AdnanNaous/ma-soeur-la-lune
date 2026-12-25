class_name Keeper extends Node2D
## Le Veilleur: the lake's warden. First hunts Margaux across the ice, then fights in three wounds.
var w: World
var act: Actor
var active := false
var mode := "none"
var t := 0.0
var hp := 3
var face := 1.0
var cd := 1.2
var hit := false
var orb: Sprite2D
var ol: PointLight2D
var exposed := false
var n := 0
var step := 0.0
var waves: Array = []
var v := 0.0
var qte_done := false
var alpha := 0.0
const GY := -480.0
var guard := 10.0
var last := false       # the second meeting: more light in him, and nothing held back
var full := 3
var rage := 1.0
var seq := 0
var dir := 1.0
var chest := 0.0
var mercy := 0.0
var fr := 2.0                # until he stops moving altogether
var fz := 0.0
var lur := 0.0               # and then moves too far at once
var vt := 5.0                # until he uses her voice
var vn := 0
var lure: Lure = null
var lt := 9.0
var sz := 14.0               # until he reaches for her
const VOICE := ["Margaux? Is it really you?","Your hands are so cold.","I looked for you under the ice.","You pulled. Do you remember?","Stay with me. It stops hurting.","Why did you let go of my hand?","Mother is down here too.","Look at me. Look at me. Look at me."]
func _ready() -> void:
	z_index = 3
	act = Actor.new("keeper", 2.55)
	add_child(act)
	act.mat.set_shader_parameter("gain",1.55)
	act.mat.set_shader_parameter("dissolve",1.0)
	act.mat.set_shader_parameter("edge",Color(1,.25,.12))
	orb = FX.glow(Color(.6,.8,1,.9),150)
	orb.z_index = 1
	add_child(orb)
	ol = FX.light(Color(.6,.75,1),1.4,620)
	add_child(ol)
	act.frame.connect(func(a,i): if active and a == "walk" and i in [4,16]: stomp())
func stomp() -> void:
	Snd.at("keeper_step",position,2)
	FX.shake(clampf(.55-absf(w.pl.position.x-position.x)/2600.0,.1,.5))
	FX.burst("step",w.fxroot,position,6,16)
	if mode == "chase":
		Snd.at("ice_crack",position,-6)
func appear(p: Vector2) -> void:
	mode = "none"
	t = 0
	position = p
	mode = "none"          # drops a half-finished exit, or he would vanish in the middle of his own entrance
	t = 0
	guard = 10.0
	chest = 0.0
	reset_physics_interpolation()
	visible = true
	active = true
	act.play("cast",12)
	act.dissolve(1.0,0.0,1.3,Color(1,.25,.12))
	FX.burst("ice",w.fxroot,p,20,60)
func chase() -> void:
	mode = "chase"
	t = 0
	qte_done = false
	act.play("walk",40)
func fight() -> void:
	active = true
	visible = true
	mode = "walk"
	active = true
	visible = true
	t = 0
	full = 4 if last else 3
	# he tires of killing her: after each defeat he is a little slower and his hand a little lighter. Nobody is told
	mercy = clampf(float(G.d.get("ld" if last else "kd",0))/4.0,0,1)
	rage = lerpf(1.22 if last else 1.0,.96,mercy)
	guard = full_guard()
	anger = 0.0
	hp = clampi(int(G.d.get("lhp",4)),1,4) if last else clampi(int(G.d.get("khp",3)),1,3)   # the wounds you gave him last time have not closed
	G.main.hud.boss_hp(hp)
	cd = 1.1
	gloom()
func gloom() -> void:
	## every wound he takes, the night comes closer
	var q: Dictionary = World.ZN["black" if last else "lake"]
	var u := clampf(float(full-hp)/float(full),0,1)
	var tw := create_tween()
	var a0: Color = w.get_meta("amb") if w.has_meta("amb") else q.amb
	tw.tween_method(func(z: float): var a: Color = a0.lerp(q.amb*Color(1.0-.72*u,1.0-.74*u,1.0-.62*u),z); RenderingServer.global_shader_parameter_set("amb",a); w.set_meta("amb",a),0.0,1.0,1.4)
func speak() -> void:
	## her sister's voice, out of the wrong chest
	vt = randf_range(8.0,12.0)
	Snd.at("mimic_%d" % (vn%3),position,2,randf_range(.92,1.0))
	G.main.hud.say(VOICE[(vn+(3 if last else 0))%VOICE.size()],position+Vector2(0,-560),4.4,Color(.80,.88,1.0))
	vn += 1
func _process(dt: float) -> void:
	# no two pictures of him have the same bones: longer after every wound, and never quite still
	var bent := float(full-hp)/float(full) if mode != "chase" and hp > 0 else 0.0
	var br := sin(FX.t*.83)*.018+sin(FX.t*2.1)*.008
	act.scale = Vector2(1.0-.10*bent-br*.6+(.04*sin(FX.t*61.0) if lur > 0 else 0.0),1.0+.17*bent+br)
	act.rotation = bent*.05*sin(FX.t*.57)
	act.face = lerpf(act.face,face,1.0-exp(-dt*9.0))
	if absf(act.face) < .1:
		act.face = .1*face
	var c := act.bone("chest")
	var o := Vector2(c.x*act.face, c.y+8)+Vector2(12*act.face,0)
	orb.position = o
	ol.position = o
	var p := (1.0 if exposed else .42)*(1.0+.15*sin(FX.t*(11.0 if exposed else 4.0)))
	orb.modulate = (Color(1,.42,.3,p) if exposed else Color(.6,.8,1,p)) if active else Color(0,0,0,0)
	orb.scale = Vector2.ONE*(1.9 if exposed else 1.15)
	ol.energy = 1.6*p if active else 0.0
	ol.color = Color(1,.45,.3) if exposed else Color(.6,.75,1)
	for i in range(waves.size()-1,-1,-1):
		var q = waves[i]
		q.x += q.d*760*dt
		q.n.position = Vector2(q.x,GY-24)
		q.l -= dt
		if randf() < .5:
			FX.burst("ice",w.fxroot,Vector2(q.x,GY),6,3)
		if absf(w.pl.position.x-q.x) < 46 and w.pl.position.y > GY-62:
			w.pl.hurt(Vector2(q.x-q.d*30,GY))
		if q.l < 0 or q.x < 13000 or q.x > 14740:
			q.n.queue_free()
			waves.remove_at(i)
func _physics_process(dt: float) -> void:
	if not active or w.pl == null:
		return
	t += dt
	cd -= dt
	var pl = w.pl
	var dx = pl.position.x-position.x
	var ad := absf(dx)
	FX.fear = maxf(FX.fear,clampf(.7-ad/1500.0,0,.6))
	match mode:
		"chase":
			if G.main.busy:
				return
			var sp := 415.0
			if ad > 760:
				sp = 640.0
			elif ad < 330:
				sp = 372.0
			position.x += sp*dt
			face = 1.0
			act.play("walk",40)
			position.y = GY
			if ad < 150 and pl.st != "dead" and pl.inv <= 0:
				Snd.play("keeper_swipe")
				pl.hurt(position,1)
				position.x -= 430
				act.play("attack",30,false)
			if not qte_done and pl.position.x > 11900 and pl.is_on_floor():
				qte_done = true
				swipe_qte()
			if pl.position.x > 13050:
				mode = "leave"
				t = 0
				w.chase_done()
				act.dissolve(0.0,1.0,1.2)
				Snd.play("keeper_roar",-3)
		"leave":
			if t > 1.3:
				active = false
				visible = false
				mode = "none"
				Snd.music("wood",3.0)
		"walk":
			exposed = false
			face = signf(dx)
			# he stops like a held breath, then the distance is simply gone
			fr -= dt
			fz = maxf(0.0,fz-dt)
			lur = maxf(0.0,lur-dt)
			if fr <= 0:
				fz = randf_range(.35,.6)
				fr = fz+randf_range(1.6,2.8)
				Snd.at("creak",position,-6,.5)
			elif fz > 0 and fz-dt <= 0:
				lur = .20
				Snd.at("mask_crack",position,-2,.5)
			var mul := 0.0 if fz > 0 else (5.2 if lur > 0 and ad > 380 else 1.0)
			position.x = clampf(position.x+face*(120.0+(full-hp)*45.0)*rage*mul*dt,13180,14600)
			act.play("walk",22.0+(full-hp)*5.0)
			act.speed = 0.0 if fz > 0 else (90.0 if lur > 0 else 22.0+(full-hp)*5.0)
			vt -= dt
			if vt <= 0:
				speak()
			lt -= dt
			sz -= dt
			if lt <= 0 and hp < full and (lure == null or not is_instance_valid(lure)):
				lt = randf_range(14.0,20.0)
				lure = Lure.new()
				lure.w = w
				lure.position = Vector2(clampf(pl.position.x-signf(dx)*0.0+(430.0 if pl.position.x < 13870 else -430.0),13140,14640),GY)
				w.add_child(lure)
			if cd <= 0:
				if sz <= 0 and ad < 520 and hp < full:
					sz = 24.0
					start("reach")
				elif ad < 330 and sw < 2:
					sw += 1
					start("swipe")
				else:
					sw = 0
					n += 1
					var L := ["slam","roar"] if hp == full and not last else (["slam","charge","roar"] if hp >= 2 else ["charge","rain","slam","roar"])
					if last:
						L = ["rain","charge","slam","roar"]
					start(L[(n-1)%L.size()])
		"swipe":
			if not hit and t > .52 and t < .82:
				position.x += face*300*dt
				if ad < 330 and pl.position.y > GY-210 and signf(dx) == face:
					hit = true
					pl.hurt(position,heavy())
			if t > 1.35:
				back(1.25)
		"reach":
			# one arm, much longer than it was. Jump it, step through it, or be held and made to look
			if not hit and t > .86 and t < 1.12:
				position.x += face*260*dt
				if ad < 430 and pl.position.y > GY-170 and signf(dx) == face and pl.inv <= 0 and pl.st != "dash":
					hit = true
					seize()
					return
			if t > 1.9:
				back(1.0)
		"held":
			pass
		"slam":
			if not hit and t > .62:
				hit = true
				Snd.play("ice_break",0)
				FX.shake(.8)
				FX.buzz(90,1.0)
				FX.burst("ice",w.fxroot,position+Vector2(face*150,0),12,50)
				wave(-1)
				wave(1)
				if ad < 210 and pl.position.y > GY-120:
					pl.hurt(position)
			if last and hit and not twice and t > 1.05:
				# on black ice every blow comes back once
				twice = true
				FX.shake(.6)
				Snd.play("ice_break",-3,.8)
				wave(-1)
				wave(1)
			if t > (1.9 if last else 1.5):
				back(.7/rage)
		"charge":
			# head down, one long line across the ice. Jump over the antlers or step through him
			if t < .85:
				position.x -= dir*46.0*dt
				face = dir
			elif t < 1.75:
				if not hit:
					hit = true
					Snd.play("keeper_roar",0,1.2)
					FX.shake(.6)
				position.x = clampf(position.x+dir*1180.0*rage*dt,13160,14620)
				if fposmod(t,.12) < dt:
					FX.burst("ice",w.fxroot,position,6,10)
				if not struck_ and absf(pl.position.x-position.x) < 130 and pl.position.y > GY-250:
					struck_ = true
					pl.hurt(position,heavy())
			elif t > 2.3:
				back(.8/rage)
		"rain":
			# he looks up, and the sky answers
			if t > .5 and seq < (5 if not last else (8 if mercy < .5 else 6)) and t > .5+seq*.34:
				var x = pl.position.x+(pl.velocity.x*.35 if seq%2 == 0 else randf_range(-330,330))
				var s := Spear.new()
				s.w = w
				s.position = Vector2(clampf(x,13060,14690),GY)
				w.add_child(s)
				seq += 1
			if t > (3.2 if not last else 4.2):
				back(.6)
		"roar":
			# chest opens: the one moment a flare can wound him
			exposed = t > .45 and t < 3.0
			if not hit and t > .5:
				hit = true
				Snd.play("keeper_roar",1)
				FX.shake(.7)
				G.main.wave(position+Vector2(0,-300))
				G.main.hud.hint("Flare the light in his chest, then strike it!","flare")
				if hp < full:
					for i in (full-hp):
						w.hand(pl.position.x+(i*240-120)+randf_range(-60,60))
			if t > 3.4:
				back(.5)
		"shrug":
			# both arms, all the way round: jump it, or be somewhere else
			if not hit and t > .46:
				hit = true
				Snd.play("keeper_swipe",2,.8)
				FX.shake(.5)
				G.main.wave(position+Vector2(0,-160))
				if ad < 400 and pl.position.y > GY-190:
					pl.hurt(position,heavy())
			if t > 1.25:
				back(.9)
		"stun":
			exposed = true
		"dead":
			pass
var sw := 0
var twice := false
var struck_ := false
func mark(x: float, r: float, s: float, c := Color(1,.30,.22)) -> void:
	var q := Mark.new()
	q.r = r
	q.T = s
	q.c = c
	q.position = Vector2(x,GY+4)
	w.add_child(q)
func start(m: String) -> void:
	mode = m
	t = 0
	twice = false
	struck_ = false
	said_open = false
	seq = 0
	dir = signf(w.pl.position.x-position.x) if absf(w.pl.position.x-position.x) > 10 else face
	hit = false
	match m:
		"charge":
			act.play("cast",16)
			Snd.play("riser",-3,1.1)
			for i in 5:
				mark(position.x+dir*(170.0+i*210.0),120.0,.80+i*.05)
		"rain":
			act.play("cast",9)
			Snd.play("gaze_warn",2)
		"reach":
			for i in 3:
				mark(position.x+dir*(130.0+i*140.0),95.0,.86,Color(.62,.74,1.0))
			act.play("reach",12,false)
			Snd.play("breath",0,.8)
			Snd.at("mimic_1",position,0,.9)
		"shrug":
			mark(position.x,400.0,.46,Color(1,.20,.16))
			act.play("attack2",26,false)
			Snd.play("gaze_warn",0,1.5)
		"swipe":
			mark(position.x+face*190.0,185.0,.52)
			act.play("attack",24,false)
			Snd.play("keeper_swipe",0)
		"slam":
			mark(position.x,235.0,.62)
			act.play("attack2",18,false)
			Snd.play("riser",-6,1.3)
		"roar":
			act.play("cast",12)
func seize() -> void:
	mode = "held"
	var pl = w.pl
	pl.velocity = Vector2.ZERO
	act.speed = 0
	Snd.play("hit_stone_0",0,.7)
	w.focus = position+Vector2(face*150.0,-330)
	w.zoom_t = 1.35
	G.main.hud.say("Look at me.",position+Vector2(0,-560),3.0)
	var ok: bool = await G.main.qte(3,"Do not look at his face",.95,pl.position+Vector2(0,-110),"any")
	w.focus = null
	w.zoom_t = .96
	if not is_instance_valid(self) or not active or mode != "held":
		return
	if ok:
		pl.inv = 1.2
		pl.swing_now("riposte")
		Snd.play("riposte",1)
		Blade.impact(w,position+Vector2(face*60.0,-260),"stone",4.0,-face,"launch")
		G.main.wave(position+Vector2(0,-300))
		guard = full_guard()
		start("roar")
		t = .3
	else:
		pl.hurt(position,heavy())
		back(1.2)
func heavy() -> int:
	return 2 if mercy < .5 else 1
func back(c: float) -> void:
	mode = "walk"
	t = 0
	cd = c+.5*mercy
	exposed = false
	act.play("walk",24)
func wave(d: int) -> void:
	var g := FX.glow(Color(1,.35,.25,.8),70)
	g.scale = Vector2(.5,1.0)
	g.z_index = 12
	w.fxroot.add_child(g)
	waves.append({"x":position.x+d*130.0,"d":d,"l":2.4,"n":g})
func swipe_qte() -> void:
	Snd.play("keeper_swipe")
	act.play("attack",18,false)
	position.x = maxf(position.x,w.pl.position.x-330)
	var ok: bool = await G.main.qte(1,"Down",.95,w.pl.position+Vector2(0,-110),"down")
	act.play("walk",40)
	if ok:
		w.pl.act.play("dash",18,false)
		w.pl.velocity.x = 760
		FX.shake(.4)
		position.x -= 220
	else:
		w.pl.hurt(position)
		position.x -= 160
func flared(p: Vector2, r: float) -> void:
	if not active or mode == "dead":
		return
	var c := position+Vector2(0,-320)
	if exposed and mode == "roar" and absf(c.x-p.x) < r+330:
		# the light cracks; a hand has to finish it
		chest += 3.5
		act.flash(Color(1,.95,.85),.25)
		Snd.at("mask_crack",c,2,.6)
		FX.burst("shard",w.fxroot,c,12,12)
		t = minf(t,1.5)
		if chest >= 6.0:
			chest = 0.0
			wound()
		else:
			G.main.hud.pop("Now strike it",c+Vector2(0,-60))
	elif absf(c.x-p.x) < r:
		act.flash(Color(1,.9,.8))
		position.x -= face*60
## how he takes a blow depends on when it lands. While he walks he is stone, and he learns the hand that only repeats itself;
## while he draws back, or when his own blow has missed, he is open
var anger := 0.0
var lastmv := ""
var same := 0
func opening() -> bool:
	match mode:
		"swipe":
			return t > .84
		"slam":
			return t > (1.12 if last else .80)
		"charge":
			return t > 1.78
		"reach":
			return t > 1.14
		"rain":
			return t > (2.3 if not last else 3.2)
	return false
func telling() -> bool:
	return (mode == "swipe" and t < .50) or (mode == "slam" and t < .58) or (mode == "reach" and t < .82)
func struck(d: int, _from: Vector2, _fin: bool, mv := "one") -> bool:
	if not active or mode in ["dead","stun","none","chase","leave","held"]:
		return false
	act.flash(Color(1,.8,.6),.10)
	same = same+1 if mv == lastmv or mv in ["one","two","three"] and lastmv in ["one","two","three"] else 0
	lastmv = mv
	if exposed:
		chest += float(d)*(1.0 if same < 6 else .5)
		if chest >= 6.0:
			chest = 0
			wound()
		return true
	var k := .30
	if opening():
		k = 1.25
		if not said_open:
			said_open = true
			G.main.hud.pop("Open",position+Vector2(0,-430))
			Snd.at("parry",position,-2,.6)
	elif telling():
		k = 1.6
		G.main.hud.pop("Counter",position+Vector2(0,-430))
	elif mv in ["heavy","thrust","launch"]:
		k = .75
	guard -= d*k
	if k < .5:
		# he lets her tire herself out, and then he answers
		anger += 1.0+.25*same
		if anger > 5.0 and mode == "walk":
			anger = 0.0
			start("shrug")
			return true
	else:
		anger = maxf(0.0,anger-1.5)
	if guard <= 0 and mode in ["walk","swipe","slam","charge","reach","rain"]:
		guard = full_guard()
		anger = 0.0
		G.main.hud.pop("Guard broken",position+Vector2(0,-420))
		Snd.at("parry",position,3,.7)
		start("roar")
		t = .3
	return true
var said_open := false
func full_guard() -> float:
	return lerpf(10.0,7.0,mercy)
func wound() -> void:
	mode = "stun"
	t = 0
	act.play("hit",12,false)
	Snd.play("keeper_hurt",2)
	FX.hitstop(.1,.05)
	FX.shake(1.0)
	for q in waves:
		q.n.queue_free()
	waves.clear()
	w.focus = position+Vector2(0,-300)
	w.zoom_t = 1.25
	var ok: bool = await G.main.qte(3 if hp > 1 else 4,"Tear out the light",.92,position+Vector2(0,-300),"any")
	w.focus = null
	w.zoom_t = .96
	if ok:
		hp -= 1
		G.d["lhp" if last else "khp"] = maxi(1,hp)
		if G.d.hp < G.max_hp():
			var em := Hunt.Ember.new()
			em.w = w
			em.position = position+Vector2(0,-300)
			w.fxroot.add_child(em)
		G.main.hud.boss_hp(hp)
		gloom()
		vt = 1.6
		G.main.flash(.6,.30)
		Snd.play("execute",0,1.1)
		Blade.bits(w,position+Vector2(0,-300),-face,16,"stone",2.6)
		w.gore(position+Vector2(40*face,-330),face,60)
		w.gore(position+Vector2(0,-260),0,40)
		w.blood(position+Vector2(face*120,0),30)
		G.main.lens.blood(.8)
		FX.shake(1.0)
		Snd.play("keeper_hurt",3,.8)
		Snd.play("shade_die",0,.6)
		if hp <= 0:
			die()
			return
	else:
		w.pl.hurt(position)
	position.x = clampf(position.x-face*260,13200,14560)
	back(.9)
func die() -> void:
	mode = "dead"
	exposed = false
	act.play("death",9,false)
	Snd.play("keeper_roar",2,.8)
	FX.shake(1.0)
	Engine.time_scale = .45
	await get_tree().create_timer(1.1).timeout
	Engine.time_scale = 1.0
	act.dissolve(0.0,1.0,2.6,Color(1,.4,.25))
	for i in 5:
		FX.burst("moth",w.fxroot,position+Vector2(randf_range(-160,160),-randf_range(60,480)),14,24)
		await get_tree().create_timer(.22).timeout
	active = false
	await get_tree().create_timer(1.4).timeout
	if last:
		w.last_done()
	else:
		w.boss_done()
	visible = false
class Lure extends Node2D:
	## Élodie, standing on the ice with her lantern. She has no footprints
	var w: World
	var a: Actor
	var g: Sprite2D
	var t := 0.0
	var gone := false
	func _ready() -> void:
		z_index = 2
		a = Actor.new("elodie",.94)
		add_child(a)
		a.play("lantern" if a.A.anims.has("lantern") else "idle",7)
		a.mat.set_shader_parameter("gain",.9)
		a.dissolve(1.0,0.0,1.1,Color(.62,.78,1.0))
		g = FX.glow(Color(1,.72,.42,.6),150)
		g.position = Vector2(0,-110)
		add_child(g)
		Snd.at("hum_wrong",position,-3)
		G.main.hud.say("Here. I am here.",position+Vector2(0,-240),4.0)
	func _process(d: float) -> void:
		t += d
		var dx = w.pl.position.x-position.x
		a.face = signf(dx) if absf(dx) > 8 else a.face
		if gone:
			return
		if absf(dx) < 120.0 and t > 1.0:
			gone = true
			w.hand(w.pl.position.x,position.y)
			Snd.at("whisper_1",position,3,.7)
			end()
		elif t > 7.0:
			gone = true
			end()
	func end() -> void:
		a.dissolve(0.0,1.0,.7,Color(.62,.78,1.0))
		FX.burst("wisp",w.fxroot,position+Vector2(0,-90),20,16)
		var tw := create_tween()
		tw.tween_property(g,"modulate:a",0.0,.7)
		tw.tween_callback(queue_free)
class Mark extends Node2D:
	## where the blow is going to land: a pool of light that fills, then snaps shut
	var r := 200.0
	var T := .6
	var t := 0.0
	var c := Color(1,.30,.22)
	func _ready() -> void:
		z_index = 11
		light_mask = 0
		material = FX.add_mat()
	func _process(d: float) -> void:
		t += d
		if t > T+.18:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var u := clampf(t/T,0,1)
		var a := (.25+.55*u)*(1.0 if t < T else 1.0-(t-T)/.18)
		draw_set_transform(Vector2.ZERO,0.0,Vector2(1,.16))
		draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-r,-r)*1.25,Vector2(r,r)*2.5),false,Color(c.r,c.g,c.b,a*.7))
		draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-r,-r)*u,Vector2(r,r)*2.0*u),false,Color(1,.86,.70,a))
		draw_set_transform(Vector2.ZERO)
class Spear extends Node2D:
	## an icicle as long as a man. Its place on the ice glows first
	var w: World
	var t := 0.0
	var hit := false
	func _ready() -> void:
		z_index = 12
		light_mask = 0
		var m := Mark.new()
		m.r = 74.0
		m.T = .85
		m.c = Color(.45,.70,1.0)
		add_child(m)
		Snd.at("ice_crack",position,-8,1.5)
	func _process(d: float) -> void:
		t += d
		if not hit and t > .80:
			hit = true
			Snd.at("ice_break",position,-2,1.3)
			FX.shake(.35)
			FX.burst("ice",w.fxroot,position,12,26)
			if absf(w.pl.position.x-position.x) < 62 and w.pl.position.y > position.y-190:
				w.pl.hurt(position)
		if t > 1.35:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var y := -lerpf(980.0,0.0,clampf((t-.62)/.18,0,1))
		if t < .62:
			return
		var a := 1.0-clampf((t-.95)/.4,0,1)
		draw_colored_polygon(PackedVector2Array([Vector2(-17,y-240),Vector2(0,y-262),Vector2(17,y-240),Vector2(9,y-90),Vector2(0,y+6),Vector2(-9,y-90)]),Color(.40,.56,.86,.92*a))
		draw_colored_polygon(PackedVector2Array([Vector2(-6,y-246),Vector2(4,y-256),Vector2(5,y-100),Vector2(0,y),Vector2(-4,y-90)]),Color(.86,.94,1.0,.95*a))
