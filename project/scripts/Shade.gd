class_name Shade extends Node2D
## The Hollow. kinds: "shade" (stalks, grabs), "crawler" (fast, low, lunges), "weeper" (moves only while unseen).
var hy := 0.0
var w: World
var kind := "shade"
var act: Actor
var x0 := 0.0
var x1 := 0.0
var home := 0.0
var alive := true
var hp := 2
var st := "idle"
var t := 0.0
var face := -1.0
var v := 0.0
var cd := 0.0
var smoke: CPUParticles2D
var eye: Sprite2D
var snd := 0.0
var seen := false
var hit := false
var hang := false
var vy := 0.0
var gone := false
var stare := 0.0
var fly := Vector2.ZERO
func _ready() -> void:
	z_index = 4
	act = Actor.new(kind, 1.14 if kind == "shade" else (1.05 if kind == "weeper" else 1.0))
	add_child(act)
	act.mat.set_shader_parameter("edge", Color(1,.18,.12))
	smoke = FX.parts("smoke")
	smoke.position = Vector2(0,-80 if kind != "crawler" else -20)
	smoke.z_index = -1
	if kind == "crawler":
		smoke.emission_rect_extents = Vector2(70,8)
	add_child(smoke)
	eye = FX.glow(Color(1,.10,.06,.55), 30)
	add_child(eye)
	hp = {"shade":2,"crawler":1,"weeper":3}[kind]
	act.play("idle", 10)
	if hang:
		position.y = w.gy(position.x,hy)-900
		visible = false
	if kind == "weeper":
		act.mat.set_shader_parameter("gain",1.35)
	w.contact(self,96.0 if kind != "crawler" else 170.0)
func reset() -> void:
	if gone:
		return
	alive = true
	hp = {"shade":2,"crawler":1,"weeper":3}[kind]
	st = "idle"
	seen = false
	visible = not hang
	act.mat.set_shader_parameter("dissolve",0.0)
	smoke.emitting = true
	position = Vector2(home, w.gy(home,hy)-(900 if hang else 0))
	reset_physics_interpolation()
func to_player() -> float:
	return w.pl.position.x-position.x
func _process(dt: float) -> void:
	if not alive:
		return
	var h := act.bone("skull")
	eye.position = Vector2((h.x+10)*act.face, h.y-10)+act.position
	eye.modulate.a = (.65+.3*sin(FX.t*8.0+home)) if st != "idle" else .3
	act.face = lerpf(act.face, face, 1.0-exp(-dt*12.0))
	if absf(act.face) < .15:
		act.face = .15*face
	if kind == "crawler":
		act.position = act.position.lerp(Vector2(0,62),1.0)
func _physics_process(dt: float) -> void:
	if not alive or w.pl == null:
		return
	t += dt
	cd = maxf(0,cd-dt)
	snd -= dt
	var pl := w.pl
	var dx := to_player()
	var dy := pl.position.y-position.y
	var ad := absf(dx)
	if G.main.busy and st != "dead" and kind != "weeper":
		act.play("idle",10)
		return
	var rng := (330.0 if G.skill("o1") else 560.0)*(1.15 if kind == "crawler" else 1.0)
	if ad < 900 and st != "idle" and absf(dy) < 300:
		Snd.threat(clampf(1.25-ad/800.0,0,1))
		FX.fear = maxf(FX.fear, clampf(.9-ad/520.0,0,.75))
	match kind:
		"weeper":
			weeper(dt,dx,ad,dy)
		_:
			hunter(dt,dx,ad,dy,rng)
func hunter(dt: float, dx: float, ad: float, dy: float, rng: float) -> void:
	var cr := kind == "crawler"
	match st:
		"idle":
			if hang:
				if ad < 210 and absf(w.pl.position.y-w.gy(position.x,hy)) < 260:
					st = "drop"
					visible = true
					vy = 0
					Snd.at("shade_alert",position,2,1.4)
					face = signf(dx)
				return
			v = 0
			act.play("walk" if fposmod(FX.t*.2+home,1.0) < .5 else "idle", 9)
			if act.anim == "walk":
				position.x = clampf(position.x+face*26*dt,x0,x1)
			if position.x <= x0+2:
				face = 1.0
			elif position.x >= x1-2:
				face = -1.0
			if ad < rng and absf(dy) < 230:
				st = "alert"
				t = 0
				face = signf(dx)
				Snd.at("shade_alert",position,2, 1.5 if cr else 1.0)
				act.play("idle",26)
				FX.shake(.18)
			elif snd < 0:
				snd = randf_range(4,8)
				Snd.at("shade_idle",position,-6,1.3 if cr else 1.0)
		"drop":
			vy += 2600*dt
			position.y += vy*dt
			act.rotation = lerpf(act.rotation,0,.2)
			if position.y >= w.gy(position.x,hy):
				position.y = w.gy(position.x,hy)
				st = "chase"
				hang = false
				Snd.at("land_heavy",position)
				FX.shake(.4)
				FX.burst("step",w.fxroot,position,6,14)
				w.blood(position,8)
		"alert":
			if t > (.22 if cr else .45):
				st = "chase"
				t = 0
		"chase":
			face = signf(dx) if ad > 14 else face
			var sp := 330.0 if cr else 205.0
			sp *= 1.0-.09*G.d.lamps.size()
			v = move_toward(v, face*sp, 900*dt)
			position.x = clampf(position.x+v*dt, x0-140, x1+140)
			act.play("walk", 46 if cr else 30)
			if snd < 0:
				snd = .33 if cr else 1.4
				Snd.at("step_grass_%d" % (randi()%4) if cr else "shade_idle",position,-8 if cr else -5,.7 if cr else 1.0)
				if cr:
					w.blood_drop(position+Vector2(randf_range(-30,30),-6))
			if ad < (165 if cr else 92) and absf(dy) < 130 and cd <= 0:
				st = "attack"
				t = 0
				hit = false
				act.play("attack", 30 if cr else 34, false)
				Snd.at("shade_attack",position,1,1.35 if cr else 1.0)
				v = face*(720 if cr else 160)
			if ad > 1050:
				st = "idle"
		"attack":
			v = move_toward(v,0,(900 if cr else 700)*dt)
			position.x = clampf(position.x+v*dt,x0-160,x1+160)
			if cr:
				position.y = w.gy(position.x,hy)-maxf(0,sin(minf(1,t/.42)*PI))*66
			if not hit and t > (.10 if cr else .30) and t < (.40 if cr else .52) and ad < (74 if cr else 118) and absf(dy) < 120:
				hit = true
				if w.pl.ctl and w.pl.inv <= 0 and not w.pl.st in ["dash","dead"] and ((not G.flag("qte_seen")) or randf() < .34):
					grab()
				else:
					w.pl.hurt(position)
			if t > (.62 if cr else .85):
				st = "chase"
				cd = .9 if cr else 1.05
				position.y = w.gy(position.x,hy)
		"stun":
			v = move_toward(v,0,1300*dt)
			position.x = clampf(position.x+v*dt,x0-200,x1+200)
			if t > .75:
				st = "chase"
				cd = .4
	if st != "drop" and st != "attack":
		position.y = w.gy(position.x,hy)
func grab() -> void:
	G.set_flag("qte_seen")
	st = "grab"
	act.play("attack",0,false,12)
	var n := 3 if kind == "shade" else 2
	G.main.lens.smear(true)
	FX.fear = 1.0
	var ok: bool = await G.main.qte(n, "TEAR FREE", 1.05, w.pl.position+Vector2(0,-110))
	if not is_instance_valid(self):
		return
	if ok:
		st = "stun"
		t = 0
		v = -face*620
		w.pl.inv = 1.0
		w.pl.velocity = Vector2(face*-60,-200)
		w.gore(position+Vector2(face*20,-120),face*-1,20)
		damage(1,w.pl.position)
	else:
		w.pl.inv = 0
		w.pl.hurt(position, 2)
		st = "chase"
		cd = 1.2
func weeper(dt: float, dx: float, ad: float, dy: float) -> void:
	# she only moves when Margaux faces away from her
	var looking := signf(w.pl.face) == signf(position.x-w.pl.position.x)
	var active := ad < 1150 and absf(dy) < 420
	if st == "idle":
		if active:
			st = "stalk"
			seen = false
		return
	if st == "stun":
		if t > 1.6:
			st = "stalk"
	if not active:
		act.speed = 0
		return
	Snd.threat(clampf(1.3-ad/600.0,0,1))
	FX.fear = maxf(FX.fear, clampf(1.0-ad/480.0,0,.9))
	face = signf(dx) if ad > 10 else face
	if looking or G.main.busy or st == "stun":
		act.speed = 0.0
		act.position.x = sin(FX.t*47.0)*(1.6 if ad < 320 else .4)
		v = 0
		if not seen:
			seen = true
			if ad < 620:
				Snd.play("sting",-4 if ad < 300 else -9,1.2)
				FX.shake(.3 if ad < 300 else .12)
				FX.buzz(45,.8)
		if snd < 0:
			snd = randf_range(2.6,5)
			Snd.at("sob",position,2)
	else:
		if seen:
			seen = false
			Snd.at("creak",position,-2,1.6)
		act.position.x = 0
		var sp := 455.0
		position.x = clampf(position.x+face*sp*dt,x0,x1)
		position.y = w.gy(position.x,hy)
		act.play("run",34)
		act.speed = 34
		if snd < 0:
			snd = .16
			Snd.at("step_stone_%d" % (randi()%4),position,-3,1.3)
		if ad < 78 and w.pl.inv <= 0 and absf(dy) < 120:
			st = "stun"
			t = 0
			scream()
func scream() -> void:
	Snd.play("shade_attack",3,1.5)
	Snd.play("sting",2)
	G.main.scare("weeper")
	w.pl.hurt(position,2)
	position.x = clampf(position.x-face*420,x0,x1)
	reset_physics_interpolation()
func damage(d: int, from: Vector2) -> void:
	if not alive or st == "drop":
		return
	hp -= d
	act.flash(Color(1,.9,.75))
	w.gore(position+Vector2(0,-100 if kind != "crawler" else -30), signf(position.x-from.x), 12)
	Snd.at("mask_crack",position,0)
	FX.burst("shard",w.fxroot,position+Vector2(0,-150 if kind != "crawler" else -40),20,6)
	if hp <= 0:
		die()
	else:
		st = "stun"
		t = 0
		v = signf(position.x-from.x)*430
func die() -> void:
	alive = false
	st = "dead"
	smoke.emitting = false
	eye.modulate.a = 0
	Snd.at("shade_die",position,2)
	FX.burst("shard",w.fxroot,position+Vector2(0,-140),20,18)
	w.gore(position+Vector2(0,-90),0,34)
	w.blood(position,14)
	FX.shake(.3)
	FX.hitstop(.06,.08)
	act.dissolve(0.0,1.0,.95,Color(1,.2,.12))
	w.pl.light = minf(1.0,w.pl.light+.34)
	await get_tree().create_timer(1.1).timeout
	visible = false
	if kind == "weeper":
		gone = true
