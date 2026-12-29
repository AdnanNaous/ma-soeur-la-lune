class_name Player extends CharacterBody2D
## Responsive platforming: buffered jump, coyote time, apex hang, corner correction, ledge climb, air dash, flare.
const RUN := 440.0
const ACC := 4200.0
const DEC := 5200.0
const AIR := 3100.0
const G_UP := 2350.0
const G_DN := 3000.0
const JUMP := -1050.0
const DJUMP := -900.0
const MAXF := 1300.0
const FLARE_COOLDOWN := .42
var w: World
var act: Actor
var ctl := true            # player control enabled
var st := "move"
var stt := 0.0
var coyote := 0.0
var buf := 0.0
var dash_buf := 0.0
var dash_cd := 0.0
var dash_n := 0.0
var can_dash := true
var can_dj := true
var face := 1.0
var inp := 0.0
var auto_x := 0.0
var inv := 0.0
var light := 1.0
var flare_cd := 0.0
var saved_once := false
var was_floor := true
var fall_v := 0.0
var step_acc := 0.0
var safe := Vector2.ZERO
var surf := "grass"
var climb_from := Vector2.ZERO
var climb_to := Vector2.ZERO
var idle_t := 0.0
var drip := 0.0
var sprint := false
var ground_node: Object = null
var pushing: Node = null
signal died
signal lost(why)
var swing: Node2D = null
var att := 0.0               # time left in the current swing
var att_n := 0
var att_w := 0.0             # combo window
var att_hit := false
var att_buf := 0.0
var root := 0.0              # held fast by a trap
var air_hit := false
var hide_ := false           # she has made herself small behind something (March)
var wind := 0.0              # how hard the air pushes her (Flame)
func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 14
	floor_max_angle = deg_to_rad(52)
	safe_margin = 0.4
	z_index = 5
	var c := CollisionShape2D.new()
	var s := CapsuleShape2D.new()
	s.radius = 21
	s.height = 142
	c.shape = s
	c.position = Vector2(0,-71)
	add_child(c)
	act = Actor.new("margaux")
	act.ip = self
	add_child(act)
	act.add_lantern(true)
	act.frame.connect(_on_frame)
	refresh()
	safe = position
	pp = position
	pc = position
var pp := Vector2.ZERO
var pc := Vector2.ZERO
func _unused() -> void:
	pass
func ipos() -> Vector2:
	return pp.lerp(pc, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
func refresh() -> void:
	act.lan_radius = (560.0 if G.skill("l1") else 430.0)*(.62 if w and w.zone == "spirit" else 1.0)
func _on_frame(a: String, i: int) -> void:
	if not is_on_floor():
		return
	var n := act.nframes()
	if (a == "run" or a == "sprint") and (i == int(n*0.18) or i == int(n*0.68)):
		foot(0.0)
	elif a == "walk" and (i == int(n*0.2) or i == int(n*0.7)):
		foot(-6.0)
func foot(v: float) -> void:
	Snd.play("step_%s_%d" % [surf, randi()%4], -9.0+v, 1.0, 0.08)
	w.prints.add(position,face,surf)
	FX.burst("step", w.fxroot, position+Vector2(-face*8,-4), 6, 9 if act.anim != "walk" else 4)
	if surf == "stone" and randf() < .45:
		FX.burst("splash",w.fxroot,position+Vector2(face*6,-3),6)
	if act.anim != "walk":
		w.noise(position,250.0 if G.skill("o1") else 400.0)
var ran := false
func late() -> void:
	## she stops. One more step does not
	var b := position-Vector2(face*340.0,0)
	await get_tree().create_timer(randf_range(.42,.62)).timeout
	Snd.at("step_%s_%d" % [surf,randi()%4],b,-7.0,.88)
	if randf() < .4:
		await get_tree().create_timer(.5).timeout
		Snd.at("step_%s_%d" % [surf,randi()%4],b,-11.0,.84)
func jheld() -> bool:
	return ctl and Input.is_action_pressed("jump")
func request_jump() -> void:
	if ctl and st not in ["dead","hold"]:
		buf = .15
func clear_motion_requests() -> void:
	buf = 0.0
	coyote = 0.0
	dash_buf = 0.0
	att_buf = 0.0
	drop_t = 0.0
func set_state(s: String) -> void:
	st = s
	stt = 0.0
	if act and act.spr:
		act.spr.modulate.a = 1.0
func _physics_process(dt: float) -> void:
	pp = pc
	phys(dt)
	pc = position
func phys(dt: float) -> void:
	stt += dt
	inv = maxf(0, inv-dt)
	dash_cd = maxf(0, dash_cd-dt)
	flare_cd = maxf(0.0, flare_cd-dt/maxf(.05,Engine.time_scale))
	buf = maxf(0, buf-dt)
	dash_buf = maxf(0, dash_buf-dt)
	coyote = maxf(0, coyote-dt)
	dash_n = maxf(0.0,dash_n-dt*1.05)
	att_buf = maxf(0, att_buf-dt)
	root = maxf(0, root-dt)
	if w.zone != "roof" or G.flag("tower_lamp"):
		light = minf(1.0, light + dt*(0.16 if is_on_floor() else 0.08)*(1.2 if G.flag("v_up") else 1.0))   # v_up: Monsieur Vautrin gave some of the oil back
	RenderingServer.global_shader_parameter_set("push", Vector4(position.x, position.y-10, clampf(velocity.x/900.0,-1,1), 70.0))
	inp = 0.0
	if ctl:
		inp = Input.get_axis("left","right")
		if absf(inp) < 0.18:
			inp = 0.0
		if Input.is_action_just_pressed("jump"):
			request_jump()
		if Input.is_action_just_pressed("dash"):
			dash_buf = 0.14
		if Input.is_action_just_pressed("flare") and st == "move":
			flare()
		if Input.is_action_just_pressed("strike"):
			att_buf = 0.20
	elif auto_x != 0.0:
		inp = auto_x
	match st:
		"move":
			move(dt)
		"dash":
			dash(dt)
		"climb":
			climb(dt)
		"hurt":
			velocity.y += G_DN*dt
			velocity.x = move_toward(velocity.x, 0, 900*dt)
			move_and_slide()
			# a quick hand gets out of it sooner
			if stt > .15 and dash_buf > 0 and G.has("brooch") and can_dash and dash_cd <= 0 and root <= 0:
				start_dash()
			elif stt > 0.32 or (stt > .20 and buf > 0 and is_on_floor()):
				set_state("move")
		"dead","hold":
			velocity.y = minf(velocity.y+G_DN*dt, MAXF)
			velocity.x = move_toward(velocity.x, 0, 2400*dt)
			if position.y > w.kill_y(position)+60.0:   # nobody follows her further down than this
				velocity = Vector2.ZERO
			move_and_slide()
	act.face = lerpf(act.face, face, 1.0-exp(-dt*26.0)) if absf(act.face-face) > 0.02 else face
	if absf(act.face) < 0.12:
		act.face = 0.12*face
	anims(dt)
	# last safe ground
	if is_on_floor() and st == "move" and w.is_safe(position):
		safe = position
	if position.y > w.kill_y(position) and st != "dead":
		fall_out()
	was_floor = is_on_floor()
func swim(dt: float) -> void:
	## the drowned street holds her up to the chest. She cannot fight in it, and it does not hurt her
	var to: float = w.cist.lv+96.0+sin(FX.t*1.9)*4.0
	drop_charge()
	att = 0
	mv = ""
	att_buf = 0
	dash_buf = 0
	velocity.x = move_toward(velocity.x,signf(inp)*210.0 if inp != 0 else 0.0,900.0*dt)
	velocity.y = move_toward(velocity.y,clampf((to-position.y)*4.0,-330.0,240.0),2600.0*dt)
	if inp != 0:
		face = signf(inp)
	if buf > 0 and position.y < to+40.0:
		velocity.y = -720.0
		buf = 0
		Snd.play("splash",-8,1.4)
	can_dash = true
	coyote = 0
	fall_v = 0
	move_and_slide()
	if inp != 0:
		try_ledge()
func move(dt: float) -> void:
	if w.zone == "cistern" and w.cist.deep_at(position) and velocity.y > -500.0:
		swim(dt)
		return
	var fl := is_on_floor()
	if fl:
		coyote = 0.12
		can_dash = true
		can_dj = true
		air_hit = false
		if not was_floor:
			landed()
	var walk := absf(inp) < 0.62
	var top := RUN*(0.42 if walk else (1.12 if sprint else 1.0))
	var target := signf(inp)*top if inp != 0 else 0.0
	if pushing:
		target *= 0.42
	if att > 0 and fl:
		target *= .30
	if root > 0:
		target = 0.0
		buf = 0
		dash_buf = 0
	strikes(dt)
	target += wind
	if fl:
		velocity.x = move_toward(velocity.x, target, (ACC if inp != 0 and signf(inp)==signf(velocity.x+inp*.01) else DEC)*dt)
	else:
		velocity.x = move_toward(velocity.x, target, AIR*dt*(1.0 if inp != 0 else 0.45))
	if inp != 0 and att <= .06:
		face = signf(inp)
	var gr := G_UP if velocity.y < 0 else G_DN
	if absf(velocity.y) < 110 and jheld() and not fl:
		gr *= 0.52
	if velocity.y < 0 and not jheld() and ctl:
		gr *= 2.1
	velocity.y = minf(velocity.y + gr*dt, MAXF)
	if buf > 0:
		if att > 0 and mv != "" and mv != "plunge" and (att_hit or Blade.of(mv).T-att > Blade.of(mv).off):
			att = 0      # the blow has done its work: the jump may have the rest of it
			mv = ""
		if coyote > 0:
			jump(JUMP)
			act.play("jump", 30, false)
		elif G.has("feather") and can_dj:
			can_dj = false
			jump(DJUMP)
			act.play("djump", 22, false)
			Snd.play("djump", -3)
			FX.burst("petal", w.fxroot, position, 6)
			FX.buzz(12, .3)
	if dash_buf > 0 and G.has("brooch") and can_dash and dash_cd <= 0 and root <= 0:
		start_dash()
		return
	var vy := velocity.y
	fall_v = vy
	# corner correction
	if vy < 0 and test_move(global_transform, Vector2(0, vy*dt)):
		for o in [8,-8,16,-16,24,-24]:
			if not test_move(global_transform.translated(Vector2(o,0)), Vector2(0, vy*dt)):
				position.x += o
				break
	if fl and ctl and Input.is_action_pressed("down") and Input.get_action_strength("down") > .62:
		drop_t += dt
	else:
		drop_t = 0.0
	if drop_t > .13 or (fl and buf > 0 and Input.get_action_strength("down") > .5):
		thin_drop()
	pushing = null
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o and o.has_method("shove") and absf(c.get_normal().x) > .7 and inp != 0 and signf(inp) == -signf(c.get_normal().x):
			if not (o is World.Crate and o.locked):
				pushing = o
			o.shove(signf(inp), dt)
		if o and o.has_method("stood") and c.get_normal().y < -.6:
			o.stood(self)
	if not is_on_floor() and inp != 0 and velocity.y > -260:
		try_ledge()
var drop_t := 0.0
func thin_drop() -> void:
	for i in get_slide_collision_count():
		var o := get_slide_collision(i).get_collider()
		if o and (o.has_meta("thin") or o is World.Plat):
			position.y += 26
			velocity.y = 60
			buf = 0
			coyote = 0
			drop_t = -.3
			return
var mv := ""                 # the blow in the air right now (Blade.MV)
var ch := -1.0               # how long the hand has been held back; -1 when it is not
var gat: Blade.Gather = null
const CH_FULL := .62
func swing_now(id: String) -> void:
	var m: Dictionary = Blade.of(id)
	mv = id
	n_used[id] = int(n_used.get(id,0))+1
	att_buf = 0
	att = m.T
	att_w = att+.36
	att_hit = false
	if inp != 0:
		face = signf(inp)
	act.anim = ""
	act.play(m.an,m.sp,false)
	if is_on_floor() and m.push > 0:
		velocity.x = face*m.push
	act.squash = Vector2(1.0+.05*m.wt,1.0-.035*m.wt)
	var q := Blade.Swing.new()
	q.pl = self
	q.f = face
	q.id = id
	q.m = m
	w.add_child(q)
	swing = q
	Snd.play(m.snd,-6.0+1.6*m.wt,m.pit)
	if m.wt < 2:
		Snd.play("swing_%d" % (att_n%2),-15)
	FX.buzz(int(6+4*m.wt),.25)
	w.noise(position,360)
func strikes(dt: float) -> void:
	slid = maxf(0.0,slid-dt)
	att_w = maxf(0,att_w-dt)
	var fl := is_on_floor()
	if att > 0:
		att -= dt
		var m: Dictionary = Blade.of(mv) if mv != "" else Blade.of("one")
		var el: float = m.T-att
		if mv == "plunge":
			# the whole weight of her comes down behind the light
			velocity.y = maxf(velocity.y,1150.0)
			velocity.x *= .90
			if not att_hit and w.strike(self,position+Vector2(face*m.x,-20),Vector2(m.hw,m.hh),m.d,true,mv):
				att_hit = true
				if slid <= 0.0:
					velocity.y = -720
					can_dash = true
					can_dj = true
				att = 0
				mv = ""
			elif fl:
				slam(150.0,2)
				att = .16
				mv = ""
		elif not att_hit and el > m.on and el < m.off:
			if w.strike(self,position+Vector2(face*m.x,-74),Vector2(m.hw,m.hh),m.d,m.get("fin",false),mv):
				att_hit = true
				if not fl and not air_hit:
					air_hit = true
					velocity.y = minf(velocity.y,-330)
					can_dash = true
			if m.get("slam",false) and el > .24 and not slammed:
				slammed = true
				if fl:
					slam(210.0,1)
		if att <= 0:
			mv = ""
	# hold the button: the flame gathers. Let go: everything at once
	var held: bool = ctl and Input.is_action_pressed("strike") and fl and root <= 0
	if held and att <= .02 and att_buf <= 0:
		if ch < 0:
			ch = 0.0
		ch += dt
		if ch > .16 and gat == null:
			gat = Blade.Gather.new()
			gat.pl = self
			w.add_child(gat)
			Snd.play("charge",-9)
		if gat:
			gat.u = clampf((ch-.16)/(CH_FULL-.16),0,1)
			act.lan_over = Vector2(-26.0*face,-150.0)
			velocity.x *= .86
			if ch-dt < CH_FULL and ch >= CH_FULL:
				Snd.play("charge_full",-6)
				FX.buzz(30,.7)
				act.flash(Color(1,.86,.6),.2)
	elif ch >= 0:
		var c0 := ch
		drop_charge()
		if c0 > .16 and ctl and st == "move":
			slammed = false
			att_n = 2
			swing_now("heavy" if c0 >= CH_FULL else "three")
			return
	if att_buf > 0 and att <= .07 and root <= 0:
		if not fl:
			swing_now("plunge" if Input.get_action_strength("down") > .4 else "air")
		elif Input.is_action_pressed("up"):
			swing_now("launch")
			att_w = 0
		else:
			att_n = (att_n+1)%3 if att_w > 0 else 0
			swing_now(["one","two","three"][att_n])
var slammed := false
var n_used := {}
var slid := 0.0
func slip(d: float) -> void:
	## there is no standing on him: she slides off his shoulder and lands on her feet, some way off
	slid = .6
	velocity = Vector2(d*560.0,-360.0)
	can_dj = false
func drop_charge() -> void:
	ch = -1.0
	if gat:
		gat.queue_free()
		gat = null
		act.lan_over = null
func slam(r: float, d: int) -> void:
	## the ground passes the blow on to everybody standing on it
	Snd.play("slam",-3)
	FX.shake(.55)
	FX.buzz(70,1.0)
	FX.burst("step",w.fxroot,position,6,18)
	var q := Blade.Ring.new()
	q.R = r
	q.position = position+Vector2(face*40.0,-4)
	w.fxroot.add_child(q)
	Blade.bits(w,position+Vector2(face*50.0,-8),face,4,"stone",1.2)
	w.quake(position+Vector2(face*40.0,0),r,d,self)
	w.noise(position,900)
func jump(v: float) -> void:
	velocity.y = v
	buf = 0
	coyote = 0
	act.squash = Vector2(.86,1.15)
	FX.buzz(10,.25)
	if v == JUMP:
		Snd.play("jump", -6)
		FX.burst("step", w.fxroot, position, 6)
func landed() -> void:
	var v := fall_v
	if v > 260:
		act.squash = Vector2(1.0+minf(.22,v/5200.0), 1.0-minf(.24,v/4600.0))
		FX.burst("step", w.fxroot, position, 6, 12)
		w.noise(position,420)
		Snd.play("land_heavy" if v > 1050 else "land", -8 if v < 1050 else -4)
		if v > 1050:
			FX.shake(.22)
			FX.buzz(24,.5)
		if absf(inp) < .2:
			act.play("land", 30, false)
func start_dash() -> void:
	set_state("dash")
	drop_charge()
	mv = ""
	att = 0
	act.lan_over = null
	dash_buf = 0
	can_dash = false
	# one step, and another. After the third she needs a breath
	dash_n = dash_n+1.0
	dash_cd = .42+.50*maxf(0.0,dash_n-1.7)
	if inp != 0:
		face = signf(inp)
	velocity = Vector2(face*1180.0, 0)
	act.play("dash", 26, false)
	act.squash = Vector2(1.18,.86)
	Snd.play("dash", -3)
	FX.buzz(16,.4)
	FX.shake(.10)
	FX.burst("moth", w.fxroot, position+Vector2(0,-80), 6, 22)
	act.hide_lantern = false
	if G.skill("o3"):
		inv = maxf(inv, .30)
func dash(dt: float) -> void:
	var T := .30 if G.skill("o2") else .235
	velocity = Vector2(face*1180.0*(1.0 - .25*stt/T), 0)
	act.spr.modulate.a = .55
	if int(stt*90) % 4 == 0:
		ghost()
	if G.skill("o4"):
		w.hit_enemies(position+Vector2(0,-70), 74, 1, self)
	if att_buf > 0 and stt > .07:
		# out of the step, straight through them
		act.spr.modulate.a = 1.0
		set_state("move")
		swing_now("thrust")
		inv = maxf(inv,.18)
		return
	move_and_slide()
	if buf > 0 and is_on_floor():
		act.spr.modulate.a = 1
		set_state("move")
		jump(JUMP)
		velocity.x = face*760
		return
	if stt >= T or is_on_wall():
		act.spr.modulate.a = 1.0
		velocity.x = face*RUN
		set_state("move")
		act.play("air", 12)
func ghost() -> void:
	var g := Sprite2D.new()
	g.centered = false
	g.region_enabled = true
	g.texture = act.spr.texture.diffuse_texture
	g.region_rect = act.spr.region_rect
	g.offset = act.spr.offset
	g.scale = act.spr.scale
	g.position = position
	g.material = FX.add_mat()
	g.modulate = Color(.55,.65,1.0,.55)
	g.z_index = 4
	w.fxroot.add_child(g)
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, .32)
	t.tween_callback(g.queue_free)
func try_ledge() -> void:
	var sp := get_world_2d().direct_space_state
	var f := signf(inp)
	var o := global_position
	var q := PhysicsRayQueryParameters2D.create(o+Vector2(f*46,-168), o+Vector2(f*46,-62), 1)
	q.hit_from_inside = true
	var r := sp.intersect_ray(q)
	if r.is_empty() or r.normal.y > -.75:
		return
	if r.collider.has_method("no_ledge"):
		return
	var y: float = r.position.y
	var q2 := PhysicsRayQueryParameters2D.create(o+Vector2(0,y-o.y-12), o+Vector2(f*50,y-o.y-12), 1)
	if not sp.intersect_ray(q2).is_empty():
		return
	var q3 := PhysicsRayQueryParameters2D.create(o+Vector2(f*46,y-o.y-10), o+Vector2(f*46,y-o.y-150), 1)
	if not sp.intersect_ray(q3).is_empty():
		return
	var q4 := PhysicsRayQueryParameters2D.create(o+Vector2(0,y-o.y+16), o+Vector2(f*46,y-o.y+16), 1)
	if sp.intersect_ray(q4).is_empty():
		return
	climb_from = position
	climb_to = Vector2(o.x+f*46, y-1)
	face = f
	set_state("climb")
	velocity = Vector2.ZERO
	act.play("climb", 34, false)
	Snd.play("land", -12, 1.2)
	FX.buzz(12,.3)
func climb(_dt: float) -> void:
	var u := clampf(stt/.30, 0, 1)
	position = Vector2(lerpf(climb_from.x, climb_to.x, smoothstep(.45,1.0,u)), lerpf(climb_from.y, climb_to.y, smoothstep(0.0,.72,u)))
	if u >= 1.0:
		position = climb_to
		velocity = Vector2(face*160,40)
		set_state("move")
	elif buf > 0 and u > .5:
		position = climb_to
		set_state("move")
		jump(JUMP)
func claim_flare(free: bool) -> bool:
	if free:
		return true
	if not G.flag("flare") or flare_cd > 0.0 or not ctl or st != "move":
		return false
	# A match, an empty lamp and an accepted cast all share this gate.
	# Rate-limit costly light, particle, sound and hitstop work before
	# allocating effects or consuming oil. Authored free calls are exempt.
	flare_cd = FLARE_COOLDOWN
	return true
func flare(free := false) -> void:
	if not claim_flare(free):
		return
	var cost := .24 if G.skill("l2") else .34
	if light < cost and not free and int(G.d.get("matches",0)) > 0:   # one of Bastien's matches
		G.d["matches"] = int(G.d.matches)-1
		light = 1.0
		Snd.play("lamp",-4,1.3)
		G.main.hud.hint("One of Bastien's matches. %s" % ["None left.","One left.","Two left."][mini(2,int(G.d.matches))],"")
		if int(G.d.matches) <= 0:
			G.d.items.erase("matches")
	if light < cost and not free:
		Snd.play("flare_empty", -4)
		G.main.hud.flash_light()
		return
	if not free:
		light -= cost
	var big := G.skill("l4")
	act.play("cast", 30, false)
	set_state("move")
	stt = 0
	var p := position+Vector2(face*44,-104)
	w.noise(position,760)
	Snd.play("flare", -1)
	FX.shake(.26)
	FX.buzz(40,.7)
	FX.hitstop(.045,.12)
	FX.burst("flare", w.fxroot, p, 22, 90 if big else 60)
	w.flare_light(p, 1.35 if big else 1.0)
	G.main.wave(p)
	w.flare_at(p, 470.0 if big else 360.0, 2 if big else 1)
	G.main.hud.flare_used()
func hurt(from: Vector2, dmg := 1) -> void:
	if inv > 0 or st == "dead" or not ctl or G.main.busy:
		return
	G.d.hp = maxi(0, int(G.d.hp)-dmg)
	lost.emit("hit from %d" % int(from.x))
	G.changed.emit()
	inv = 1.25
	Snd.play("hurt", -1)
	FX.shake(.55)
	FX.hitstop(.09,.04)
	FX.buzz(70,1.0)
	act.flash(Color(1,.35,.3))
	G.main.hurt_fx()
	if G.d.hp <= 0:
		if G.skill("m4") and not saved_once:
			saved_once = true
			G.d.hp = 2
			G.changed.emit()
			G.toast.emit("shard","Her hand in mine","Élodie would not let you fall")
			FX.burst("moth", w.fxroot, position+Vector2(0,-80), 20, 40)
		elif G.has("thread"):   # Madame Corbeau's thread, once in the whole story
			G.d.items.erase("thread")
			G.d.hp = 2
			G.changed.emit()
			G.toast.emit("save","The black thread breaks","It held you once")
			FX.burst("moth", w.fxroot, position+Vector2(0,-80), 20, 40)
		else:
			die()
			return
	set_state("hurt")
	act.play("hit", 24, false)
	velocity = Vector2(signf(position.x-from.x+.01)*430, -430)
	drop_charge()
	mv = ""
	att = 0
	act.lan_over = null
func die() -> void:
	set_state("dead")
	drop_charge()
	mv = ""
	act.lan_over = null
	ctl = false
	act.play("death", 20, false)
	Snd.play("jingle_death", -2)
	Engine.time_scale = .5
	await get_tree().create_timer(.5).timeout
	Engine.time_scale = 1.0
	act.dissolve(0.0, 1.0, 1.2, Color(.6,.7,1))
	FX.burst("moth", w.fxroot, position+Vector2(0,-40), 20, 40)
	act.lantern_on = false
	var s := Soul.new()
	s.position = position+Vector2(0,-80)
	w.add_child(s)
	Snd.play("rise",-6,1.25)
	w.zoom_t = 1.0
	var tw := create_tween()
	tw.tween_method(func(u: float): s.position.y = position.y-80.0-1500.0*u*u; w.focus = Vector2(s.position.x+30.0*sin(u*7.0),minf(position.y-180.0,s.position.y+120.0)),0.0,1.0,.05 if G.bot else 3.0)
	await tw.finished
	w.focus = null
	s.queue_free()
	died.emit()
class Soul extends Node2D:
	var tr: Array = []
	var t := 0.0
	func _ready() -> void:
		z_index = 50
		light_mask = 0
		material = FX.add_mat()
	func _process(d: float) -> void:
		t += d
		tr.push_front(position+Vector2(26.0*sin(t*3.4),0))
		if tr.size() > 46:
			tr.pop_back()
		queue_redraw()
	func _draw() -> void:
		for i in tr.size():
			var k := 1.0-i/46.0
			draw_circle(tr[i]-position+Vector2(sin(i*1.7)*i*.2,0),5.0*k,Color(.72,.86,1.0,.32*k),true,-1,true)
		if tr.size() > 0:
			G.main.cine.star(self,tr[0]-position,15.0,1.0)
func fall_out() -> void:
	if G.main.busy:      # somebody is still speaking: she waits here, out of sight, and is fetched when it is over
		position.y = w.kill_y(position)+1.0
		velocity = Vector2.ZERO
		return
	G.d.hp = maxi(0, int(G.d.hp)-1)
	lost.emit("fell")
	G.changed.emit()
	G.main.hurt_fx()
	Snd.play("splash" if w.zone == "lake" else "hurt", -2)
	FX.buzz(70,1.0)
	if G.d.hp <= 0:
		die()
		return
	G.main.blink(func(): place(w.recover(safe)); inv = 1.8; w.breathe(safe))
func place(p: Vector2) -> void:
	position = p
	velocity = Vector2.ZERO
	clear_motion_requests()
	was_floor = false
	fall_v = 0.0
	pp = p
	pc = p
	reset_physics_interpolation()
	act.prev_pos = p
	if act.cape:
		act.cape.reset()
	set_state("move")
	safe = p
	w.snap_cam()
func anims(dt: float) -> void:
	if st != "move":
		return
	var fl := is_on_floor()
	var a := act.anim
	if a == "wake" and not ctl:      # she lies there until the scene lets her stand up
		return
	if hide_ and fl and att <= 0:
		act.play("kneel",20,false)
		idle_t = 0
		return
	if att > 0:
		return
	if a in ["cast"] and not act.finished:
		return
	if w.zone == "cistern" and w.cist.wet_:
		act.play("air" if absf(velocity.x) > 60.0 else "idle",7)
		idle_t = 0
		return
	if not fl:
		if a in ["jump","djump","dash"] and not act.finished:
			return
		act.play("air", 12)
		idle_t = 0
		return
	var sp := absf(velocity.x)
	if pushing:
		act.play("push", 22)
		return
	if sp > 300:
		ran = true
		act.play("sprint" if sprint else "run", 28.0*(sp/RUN)*(1.05 if not sprint else 1.0))
		idle_t = 0
	elif sp > 30:
		act.play("walk", clampf(24.0*sp/170.0, 14, 34))
		idle_t = 0
	else:
		if a == "land" and not act.finished:
			return
		if a in ["interact","kneel","wake","hit","climb","death"] and not act.finished:
			return
		if not ctl and a in ["kneel","wake","interact","death"]:
			return
		if ran and ctl:
			ran = false
			if w.zone in ["crypt","house","cistern","inn","castle","spirit","chapel"] and w.fight == null and randf() < .42:
				late()
		act.play("idle", 12)
		idle_t += dt
		drip -= dt
		if drip < 0 and idle_t > 1.5:
			drip = randf_range(1.2,3.4)
			w.drip(position+Vector2(randf_range(-20,20),-70))
