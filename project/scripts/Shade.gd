class_name Shade extends Node2D
## The Hollow. "shade" stalks and grabs, "crawler" coils and leaps, "weeper" moves only while unseen, "listener" is blind and hunts by sound.
const HP := {"shade":4,"crawler":2,"weeper":7,"listener":6}
var wake := false            # drops and hunts at once
var temp := false            # called up by an ambush: never comes back
var bound := Vector2.ZERO
var poise := 0.0             # how much of being pushed about it has taken in the last moments
var armor := 0.0             # for a breath, light blows do not stop it
var ho_ := false             # this blow has already caught one of its own
const POISE := {"shade":4.0,"crawler":9.0,"weeper":4.0,"listener":3.0}
var undying := false         # she cannot be put down until she is back in her place
var tgt := 0.0
var pace := 1.0
var ear := 0.0
var glint := 0.0:                # the eyes flare before a blow, and the air round them shivers
	set(v):
		if v >= 1.0 and glint < .5 and is_inside_tree():
			Water.drop(eye.global_position if eye and eye.is_inside_tree() else position+Vector2(0,-140),.45,170.0,.7,15.0,.35)
		glint = v
var lunged := false
var lift := 0.0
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
var wound: Blade.Wound
var home0 := Vector2.ZERO
var chip := 0.0
var seen := false
var hit := false
var hang := false
var vy := 0.0
var gone := false
var life_epoch := 0
var mob_spacing_clock := 0.0
var stare := 0.0
var fly := Vector2.ZERO
func _ready() -> void:
	z_index = 4
	act = Actor.new("watchman" if kind == "listener" else kind, 1.14 if kind == "shade" else (1.05 if kind == "weeper" else (1.22 if kind == "listener" else 1.0)))
	add_child(act)
	act.mat.set_shader_parameter("edge", Color(1,.18,.12))
	act.mat.set_shader_parameter("rimk",1.15)
	act.mat.set_shader_parameter("rimc",Color(.80,.88,1.0))
	act.mat.set_shader_parameter("own",.10)
	smoke = FX.parts("smoke")
	smoke.position = Vector2(0,-80 if kind != "crawler" else -20)
	smoke.z_index = -1
	if kind == "crawler":
		smoke.emission_rect_extents = Vector2(70,8)
	add_child(smoke)
	eye = FX.glow(Color(.86,.90,1.0,.30) if kind != "weeper" else Color(1,.12,.07,.45), 30)
	add_child(eye)
	hp = HP[kind]
	act.play("idle", 10)
	if hang:
		position.y = w.gy(position.x,hy)-900
		visible = false
	if kind == "weeper":
		act.mat.set_shader_parameter("gain",1.35)
	if kind == "listener":
		act.mat.set_shader_parameter("gain",.75)
		tgt = position.x
	w.contact(self,96.0 if kind != "crawler" else 170.0)
func reset() -> void:
	life_epoch += 1
	clear_spawn_effects(OS.has_feature("mobile"))
	if OS.has_feature("mobile") and is_instance_valid(wound):
		wound.queue_free()
		wound = null
	if temp:
		alive = false
		queue_free()
		return
	if gone:
		return
	act.rotation = 0
	act.position = Vector2.ZERO
	act.spr.visible = true
	act.aura.visible = true
	up = 0.0
	vup = 0.0
	lie = 0.0
	tilt = 0.0
	poise = 0.0
	armor = 0.0
	v = 0.0
	tgt = home
	alive = true
	hp = HP[kind]
	st = "idle"
	seen = false
	visible = not hang
	act.mat.set_shader_parameter("dissolve",0.0)
	smoke.emitting = true
	position = Vector2(home, w.gy(home,hy)-(900 if hang else 0))
	reset_physics_interpolation()
func place_on(y: float) -> void:
	hy = y
	position.y = y
func to_player() -> float:
	return w.pl.position.x-position.x
func _process(dt: float) -> void:
	if not alive:
		return
	var h := act.bone("skull")
	eye.position = Vector2((h.x+10)*act.face, h.y-10)+act.position
	eye.modulate.a = (.65+.3*sin(FX.t*8.0+home)) if st != "idle" else .3
	eye.scale = Vector2.ONE*(30.0/128.0)*(1.0+glint*1.3)
	act.face = lerpf(act.face, face, 1.0-exp(-dt*12.0))
	if absf(act.face) < .15:
		act.face = .15*face
	if kind == "crawler":
		act.position = act.position.lerp(Vector2(0,62),1.0)
	# weight: thrown up, turning, coming down, lying there, getting up again
	var body: bool = act.A.anims.has("knock")
	if body and (up > 0 or lie > 0) and st != "drop":
		if up > 0 or lie > .55:
			if act.anim != "knock":
				act.play("knock",22,false)
		elif act.anim != "getup":
			act.play("getup",26,false)
	if up > 0:
		vup -= 2300.0*dt
		up += vup*dt
		tilt = lerpf(tilt,signf(v+.01)*.9,1.0-exp(-dt*5.0))
		if up <= 0:
			up = 0.0
			if vup < -260:
				Snd.at("land_heavy",position,-3,.9)
				FX.burst("step",w.fxroot,position,6,14)
				FX.shake(.22)
				act.squash = Vector2(1.25,.72)
				lie = maxf(lie,.6)
			vup = 0.0
	elif lie > 0:
		lie -= dt
		tilt = lerpf(tilt,signf(act.face)*-1.32*smoothstep(0.0,.28,lie),1.0-exp(-dt*15.0)) if kind != "crawler" else 0.0
	else:
		tilt = lerpf(tilt,0.0,1.0-exp(-dt*9.0))
	act.position.y = (62.0 if kind == "crawler" else 0.0)-up
	if not hang and st != "drop":
		act.rotation = tilt*(.25 if body and (up > 0 or lie > 0) else 1.0)
func _physics_process(dt: float) -> void:
	if not alive or w.pl == null:
		return
	t += dt
	cd = maxf(0,cd-dt)
	snd -= dt
	var pl = w.pl
	var dx := to_player()
	var dy = pl.position.y-position.y
	var ad := absf(dx)
	glint = maxf(0,glint-dt*3.2)
	listen_rings(dt)
	ear = maxf(0,ear-dt)
	poise = maxf(0.0,poise-dt*.9)
	armor = maxf(0.0,armor-dt)
	if (up > 0 or lie > .12) and st != "grab":
		st = "stun"
		t = minf(t,.2)
	if bound != Vector2.ZERO:
		position.x = clampf(position.x,bound.x,bound.y)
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
		"listener":
			if hang:
				hunter(dt,dx,ad,dy,rng)
			else:
				listener(dt,dx,ad,dy)
		_:
			hunter(dt,dx,ad,dy,rng)
	if OS.has_feature("mobile"):
		mobile_spacing(dt)
func mobile_spacing(dt: float) -> void:
	# Local, capped adjustment, only in normal ground locomotion. Never change floor,
	# interrupt an airborne attack, move a petrified weeper, or move outside its leash.
	if kind == "weeper" or not CombatReadability.separable(st,hang,up,lie):
		return
	mob_spacing_clock += dt
	if mob_spacing_clock < .075:
		return
	var step := minf(mob_spacing_clock,.10)
	mob_spacing_clock = 0.0
	var push := 0.0
	for e in w.enemies:
		if not is_instance_valid(e) or e == self or not e.alive or not e.visible:
			continue
		if not CombatReadability.separable(e.st,e.hang,e.up,e.lie) or absf(e.position.y-position.y) > 42.0:
			continue
		var min_gap := 114.0 if kind == "crawler" or e.kind == "crawler" else 84.0
		push += CombatReadability.spacing_impulse(position.x-e.position.x,min_gap,get_instance_id(),e.get_instance_id())
	if absf(push) < .01:
		return
	var q := clampf(position.x+clampf(push,-1.0,1.0)*100.0*step,minf(x0-140.0,position.x),maxf(x1+140.0,position.x))
	if bound != Vector2.ZERO:
		q = clampf(q,bound.x,bound.y)
	var y := w.gy(q,hy)
	if absf(y-position.y) <= 32.0:
		position = Vector2(q,y)
func hunter(dt: float, dx: float, ad: float, dy: float, rng: float) -> void:
	var cr := kind == "crawler"
	match st:
		"idle":
			if hang:
				if wake or (ad < 210 and absf(w.pl.position.y-w.gy(position.x,hy)) < 260):
					st = "drop" if temp else "warn"
					t = -delay
					visible = false
					Snd.at("creak",Vector2(position.x,w.gy(position.x,hy)-400.0),-3,1.3)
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
		"warn":
			# dust first, then a sound, then it lets go of the ceiling
			var gy0 = w.gy(position.x,hy)
			if randf() < dt*26.0:
				FX.burst("step",w.fxroot,Vector2(position.x+randf_range(-40,40),gy0-randf_range(300,620)),6,2)
			if t > .75:
				st = "drop"
				visible = true
				vy = 0
				Snd.at("shade_alert",position,2,1.4)
				face = signf(dx)
			return
		"drop" when temp:
			enter(dt,dx)
			return
		"drop":
			vy += 2600*dt
			position.y += vy*dt
			act.rotation = lerpf(act.rotation,0,.2)
			if position.y >= w.gy(position.x,hy):
				position.y = w.gy(position.x,hy)
				st = "chase" if kind != "listener" else "listen"
				t = 0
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
			# only two press the attack; the rest circle and wait for your back
			if ad < 270 and cd > 0.0 or ad < 250 and not w.my_turn(self):
				# waiting its turn: it paces, it does not stand
				sp = -120.0 if ad < 190 else 46.0*sin(FX.t*1.7+home)
				if cr and t > 1.1 and ad < 260 and ad > 90 and crowded(dx) and up <= 0:
					st = "vault"
					t = 0
					vx0 = position.x
					vx1 = clampf(w.pl.position.x+signf(dx)*230.0,x0-100.0,x1+100.0)
					if bound != Vector2.ZERO:
						vx1 = clampf(vx1,bound.x,bound.y)
					Snd.at("shade_alert",position,-4,1.7)
					return
			v = move_toward(v, face*sp, 900*dt)
			position.x = clampf(position.x+v*dt, x0-140, x1+140)
			act.play("walk", 46 if cr else 30)
			if snd < 0:
				snd = .33 if cr else 1.4
				Snd.at("step_grass_%d" % (randi()%4) if cr else "shade_idle",position,-8 if cr else -5,.7 if cr else 1.0)
				if cr:
					w.blood_drop(position+Vector2(randf_range(-30,30),-6))
			# no perch is out of reach: they spring at whoever hides above them
			var perch := dy < -110.0 and dy > -380.0 and ad < 170
			if ((ad < (210 if cr else 104) and absf(dy) < 130) or perch) and cd <= 0 and w.my_turn(self):
				lift = -dy+20.0 if perch else 0.0
				st = "attack"
				t = 0
				hit = false
				ho_ = false
				w.last_atk = FX.t
				w.last_by = self
				glint = 1.0
				lunged = false
				act.play("attack", 16 if cr else 25, false)
				Snd.at("shade_attack",position,1,1.35 if cr else 1.0)
				v = 0.0 if cr else face*90
			if ad > 1050:
				st = "idle"
		"attack":
			# a clear tell, then the blow: strike during the tell and it is thrown back
			var w0 := .34 if cr else .42
			if not lunged and t > w0:
				lunged = true
				v = face*(780 if cr else 300)
			v = move_toward(v,0,(900 if cr else 700)*dt)
			position.x = clampf(position.x+v*dt,x0-160,x1+160)
			if cr or lift > 0:
				position.y = w.gy(position.x,hy)-maxf(0,sin(clampf((t-w0)/.42,0,1)*PI))*maxf(66,lift)
				if lift > 0 and lunged:
					position.x = move_toward(position.x,w.pl.position.x,260*dt)
			if not hit and t > w0 and t < w0+(.32 if cr or lift > 0 else .24) and ad < (74 if cr else 124) and absf(dy) < (70 if cr else 120):
				hit = true
				if not cr and w.pl.ctl and w.pl.inv <= 0 and not w.pl.st in ["dash","dead"] and ((not G.flag("qte_seen")) or randf() < .16):
					grab()
				else:
					w.pl.hurt(position)
			if lunged and not ho_ and t < w0+.30:
				ho_ = catch_own(74.0 if cr else 118.0,2)
			if t > w0+(.52 if cr else .60):
				st = "chase"
				cd = (.8 if cr else 1.0)*randf_range(.8,1.5)
				position.y = w.gy(position.x,hy)
		"vault":
			# over her head, to where her back is. It crouches first
			var u := clampf((t-.24)/.62,0,1)
			act.play("leap" if act.A.anims.has("leap") else "attack",14,false)
			if t < .24:
				act.squash = Vector2(1.12,.84)
				face = signf(dx) if ad > 14 else face
			position.x = lerpf(vx0,vx1,u)
			position.y = w.gy(position.x,hy)-sin(u*PI)*250.0
			if u >= 1.0:
				st = "chase"
				t = 0
				v = 0.0
				cd = maxf(cd,.45)
				face = signf(w.pl.position.x-position.x+.01)
				Snd.at("land_heavy",position,-8,1.3)
				FX.burst("step",w.fxroot,position,6,8)
			return
		"flee":
			# the light is still in its eyes
			face = fdir
			v = move_toward(v,fdir*(470.0 if cr else 330.0),2200*dt)
			position.x = clampf(position.x+v*dt,x0-140,x1+140)
			act.play("run" if act.A.anims.has("run") else "walk",40)
			if t > (1.5 if cr else 1.15):
				st = "chase"
				t = 0
				cd = .5
				face = signf(dx)
		"stun":
			v = move_toward(v,0,1300*dt)
			position.x = clampf(position.x+v*dt,x0-200,x1+200)
			if t > (1.25 if parried else .5):
				parried = false
				st = "chase"
				cd = .35
	if st != "drop" and st != "attack" and st != "vault":
		position.y = w.gy(position.x,hy)
var parried := false
var vx0 := 0.0
var vx1 := 0.0
var fdir := 1.0
func crowded(dx: float) -> bool:
	## another one already stands on this side of her
	for e in w.enemies:
		if is_instance_valid(e) and e != self and e.alive and not e.hang and e.kind != "listener" and absf(e.position.x-w.pl.position.x) < 320.0 and signf(w.pl.position.x-e.position.x) == signf(dx):
			return true
	return false
func scare(p: Vector2) -> void:
	## the blind do not see it, and the crying one only turns to stone
	if not alive or hang or kind in ["listener","weeper"] or st in ["drop","grab","warn"] or up > 60.0:
		return
	st = "flee"
	t = 0
	fdir = signf(position.x-p.x+.01)
	lie = 0.0
func catch_own(reach: float, d: int) -> bool:
	## claws do not ask whose skin it is: whoever leads a blow into another one of them has a helper
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e != self and e.alive and not e.hang and not e.st in ["drop","grab","warn"] and absf(e.position.y-position.y) < 100.0 and (e.position.x-position.x)*face > 0.0 and absf(e.position.x-position.x) < reach:
			Blade.impact(w,e.position+Vector2(0,-90),Blade.MAT[e.kind],1.6,face)
			e.damage(d,position)
			if e.alive:
				e.toss(330.0)
				e.v = face*420.0
			G.main.hud.pop("Not you",e.position+Vector2(0,-190))
			return true
	return false
var beam: Pillar = null
var fy := 0.0
var ent := "light"           # how it arrives: down a pillar of light, up through the ground, or out of the fog
var delay := 0.0
var mk: Keeper.Mark = null
func clear_spawn_effects(immediate := false) -> void:
	if is_instance_valid(beam):
		if immediate:
			beam.queue_free()
		else:
			beam.go()
	beam = null
	if is_instance_valid(mk):
		mk.queue_free()
	mk = null

func _exit_tree() -> void:
	# Effects are siblings in the world, so the enemy's own deletion is not enough.
	clear_spawn_effects()
func enter(dt: float, dx: float) -> void:
	## nothing pops into the world. The place where it will stand says so first
	if fy == 0.0 and t < 0.0 and beam == null and mk == null and not visible:
		position.x = clampf(position.x,x0,x1)
	fy = w.gy(position.x,hy)
	if t < 0.0:
		visible = false
		position.y = fy
		return
	face = signf(dx)
	var L: float = {"light":2.0,"ground":1.7,"fog":2.1}[ent]
	if mk == null:
		mk = Keeper.Mark.new()
		mk.r = 120.0 if ent != "ground" else 95.0
		mk.T = L*.55
		mk.c = {"light":Color(.50,.68,1.0),"ground":Color(1.0,.34,.24),"fog":Color(.40,.48,.70)}[ent]
		mk.position = Vector2(position.x,fy+4)
		w.add_child(mk)
		match ent:
			"light":
				beam = Pillar.new()
				beam.h = 1100.0
				w.add_child(beam)
				beam.position = Vector2(position.x,fy)
				Snd.at("gaze_warn",beam.position,-6,1.3)
			"ground":
				Snd.at("rockfall",Vector2(position.x,fy),-7,.7)
				FX.shake(.16)
			"fog":
				Snd.at("breath",Vector2(position.x,fy),2,.8)
				set_meta("fx",signf(position.x-w.pl.position.x+.01))
	visible = true
	var u := clampf((t-L*.30)/(L*.70),0,1)      # the first third belongs to the warning
	var gone_ := 1.0
	match ent:
		"light":
			position.y = lerpf(fy-420.0,fy,1.0-pow(1.0-u,2.2))
			act.position.x = sin(t*5.0)*5.0*(1.0-u)
			gone_ = 1.0-smoothstep(0.0,.7,u)
			act.play("idle",6)
			act.mat.set_shader_parameter("edge",Color(.72,.86,1.0))
		"ground":
			# hands first
			position.y = fy+lerpf(120.0,0.0,smoothstep(0.0,1.0,u))
			gone_ = 1.0-smoothstep(0.0,.35,u)
			act.rotation = sin(t*9.0)*.10*(1.0-u)
			act.play("climb" if act.A.anims.has("climb") else "walk",8.0 if act.A.anims.has("climb") else 16.0,not act.A.anims.has("climb"))
			if randf() < dt*22.0*(1.0-u*.7):
				FX.burst("step",w.fxroot,Vector2(position.x+randf_range(-46,46),fy),6,4)
		"fog":
			var s: float = get_meta("fx",1.0)
			act.position.x = s*150.0*(1.0-u)
			position.y = fy
			gone_ = 1.0-smoothstep(.05,.85,u)
			act.play("walk",14)
			act.mat.set_shader_parameter("edge",Color(.10,.12,.18))
	act.mat.set_shader_parameter("dissolve",gone_)
	if u >= 1.0:
		if beam:
			beam.go()
			beam = null
		mk = null
		act.position.x = 0
		act.rotation = 0
		act.mat.set_shader_parameter("dissolve",0.0)
		act.mat.set_shader_parameter("edge",Color(1,.18,.12))
		position.y = fy
		hang = false
		# it has arrived. It looks at you for a breath before it moves
		st = "alert" if kind != "listener" else "listen"
		t = -.35
		glint = 1.0
		cd = .9
		Snd.at("shade_alert",position,1,1.4 if kind == "crawler" else .9)
		FX.shake(.18)
class Pillar extends Node2D:
	## light falling through a hole in the night
	var h := 1100.0
	var a := 0.0
	var end := false
	var t := 0.0
	func _ready() -> void:
		z_index = 3
		light_mask = 0
		material = FX.add_mat()
	func go() -> void:
		end = true
	func _process(d: float) -> void:
		t += d
		a = move_toward(a,0.0 if end else 1.0,d*(1.2 if end else 3.0))
		if end and a <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		for q in [[120.0,.10],[64.0,.20],[26.0,.34]]:
			var w0: float = q[0]*(.55+.05*sin(t*7.0))
			var w1: float = q[0]*(1.0+.05*sin(t*5.0))
			var c := Color(.50,.68,1.0,q[1]*a)
			var z := Color(.50,.68,1.0,0.0)
			draw_polygon(PackedVector2Array([Vector2(-w0,-h),Vector2(0,-h),Vector2(0,8),Vector2(-w1,8)]),PackedColorArray([z,Color(c.r,c.g,c.b,c.a*.25),c,z]))
			draw_polygon(PackedVector2Array([Vector2(w0,-h),Vector2(0,-h),Vector2(0,8),Vector2(w1,8)]),PackedColorArray([z,Color(c.r,c.g,c.b,c.a*.25),c,z]))
		draw_set_transform(Vector2.ZERO,0.0,Vector2(1,.18))
		for q in [[150.0,.16],[80.0,.34]]:
			draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-q[0],-q[0]),Vector2(q[0],q[0])*2.0),false,Color(.62,.78,1.0,q[1]*a))
		draw_set_transform(Vector2.ZERO)
		for i in 12:
			var u := fposmod(t*.35+i*.083,1.0)
			draw_circle(Vector2(sin(i*2.4+t)*44.0,-h*.55*(1.0-u)),2.2,Color(.85,.94,1.0,a*.7*sin(u*PI)))
var up := 0.0                # height above the ground when thrown
var vup := 0.0
var lie := 0.0               # seconds flat on the ground
var tilt := 0.0
func struck(d: int, from: Vector2, fin: bool, mv := "one") -> void:
	## hit by the lantern
	if not alive or st in ["drop","grab"]:
		return
	var dir := signf(position.x-from.x+.01)
	# a leash is no shelter: whoever is hit from outside its ground follows the hand that did it
	if not temp and kind != "listener" and bound == Vector2.ZERO:
		if home0 == Vector2.ZERO:
			home0 = Vector2(x0,x1)
		x0 = maxf(home0.x-520.0,minf(x0,from.x-40.0))
		x1 = minf(home0.y+520.0,maxf(x1,from.x+40.0))
	# while she is looked at she is stone. Fire wakes her, and then she can be hurt
	if kind == "weeper" and st != "stun" and mv != "quake" and signf(w.pl.face) == signf(position.x-w.pl.position.x):
		chip += .34 if mv != "heavy" else .7
		Snd.at("hit_stone_%d" % (randi()%3),position,-2,randf_range(.95,1.1))
		FX.burst("ice",w.fxroot,position+Vector2(-dir*14.0,-110),21,7)
		if not G.flag("stone_told"):
			G.set_flag("stone_told")
			G.main.hud.hint("She is stone while you look at her. Burn her first.","flare")
		if chip < 1.0:
			return
		chip = 0.0
		d = 1
	var back := kind != "weeper" and mv != "quake" and st == "idle"
	if back:
		d *= 3
		G.main.hud.pop("Unseen",position+Vector2(0,-190))
	elif st == "attack" and not lunged and mv != "quake":
		d += 1
		parried = true
		w.pl.light = minf(1.0,w.pl.light+.2)
		Snd.at("parry",position,3)
		G.main.hud.pop("Counter",position+Vector2(0,-190))
		if w.rip_cd <= 0 and not G.main.qte_ui.live and hp > d:
			riposte()
			return
	# the last one standing is not simply knocked over
	if w.fight != null and hp-d <= 0 and hp > 0 and mv != "quake" and w.fight.last_one(self) and not G.main.qte_ui.live:
		execute()
		return
	act.squash = Vector2(1.18,.84)
	tilt = dir*(.16+.10*float(Blade.MV.get(mv,Blade.MV.one).wt))
	if armor > 0.0 and mv in ["one","two","three","air","launch"] and not parried:
		# the arm is up: light blows slide off it. A held blow, a fall from above or the moth goes through
		Snd.at("hit_stone_%d" % (randi()%3),position,-2,1.2)
		FX.burst("shard",w.fxroot,position+Vector2(-dir*16.0,-110),21,4)
		v = dir*70.0
		w.pl.velocity.x = -dir*260.0
		glint = 1.0
		return
	damage(d,from)
	if not alive:
		return
	if from.y-position.y > 100.0 and kind != "weeper":
		# hit from below, where it cannot reach: it goes away from the edge
		scare(from)
		if st == "flee":
			return
	poise += {"one":1.0,"two":1.0,"three":1.3,"air":.8,"launch":1.0}.get(mv,0.0)
	if poise >= float(POISE[kind]) and not parried and up <= 0:
		# it has had enough of being pushed about: the next one will not stop it
		poise = 0.0
		armor = 1.5
		glint = 1.0
		cd = 0.0
		lie = 0.0
		st = "hunt" if kind == "listener" else ("stun" if kind == "weeper" else "chase")
		tgt = w.pl.position.x
		ear = 2.0
		v = -dir*80.0
		act.flash(Color(.70,.86,1.0),.25)
		Snd.at("shade_alert",position,0,.7)
		return
	if not parried and not fin and kind != "crawler" and mv in ["one","two"]:
		t = .22
	v = dir*(760 if fin or parried else 340)
	match mv:
		"launch":
			toss(790.0)
			v = dir*70.0
		"heavy","riposte":
			toss(430.0)
			v = dir*680.0
			lie = .9
		"three","thrust":
			if kind != "listener":
				lie = .45
		"air":
			if up > 0:
				vup = 330.0
				v = dir*60.0
		"plunge":
			vup = -1500.0
			lie = .9
		"quake":
			toss(380.0)
func toss(s: float) -> void:
	vup = s
	up = maxf(up,1.0)
	st = "stun"
	t = 0
func riposte() -> void:
	## their own blow, in her hand, very slowly
	w.rip_cd = 24.0
	st = "grab"
	var dir := signf(position.x-w.pl.position.x+.01)
	w.pl.face = dir
	act.play("attack",0,false,8)
	w.zoom_t = 1.5
	w.focus = (position+w.pl.position)*.5+Vector2(0,-120)
	var rip_epoch := life_epoch
	var ok: bool = await G.main.qte(1,"Give it back",.95,position+Vector2(0,-110),"right" if dir > 0 else "left")
	w.focus = null
	w.zoom_t = 1.12
	if not is_instance_valid(self) or not alive or life_epoch != rip_epoch:
		return
	if ok:
		w.pl.swing_now("riposte")
		w.pl.inv = maxf(w.pl.inv,.8)
		Snd.play("riposte",1)
		Blade.impact(w,position+Vector2(0,-100),Blade.MAT[kind],3.6,dir,"launch")
		G.main.wave(position+Vector2(0,-100))
		st = "stun"
		t = 0
		parried = true
		act.squash = Vector2(1.3,.74)
		damage(4,w.pl.position)
		if alive:
			toss(640.0)
			v = dir*820.0
			lie = 1.1
	else:
		st = "chase"
		cd = 1.0
		w.pl.hurt(position)
func execute() -> void:
	## the end of a fight: reach in, take hold of the light, and let it go
	st = "grab"
	var dir := signf(position.x-w.pl.position.x+.01)
	w.pl.face = dir
	act.play("idle",0,false)
	w.zoom_t = 1.62
	w.focus = (position+w.pl.position)*.5+Vector2(0,-120)
	var exec_epoch := life_epoch
	var ok: bool = await G.main.qte(3,"Let it go",1.0,position+Vector2(0,-110),"any")
	if not is_instance_valid(self) or not alive or life_epoch != exec_epoch:
		w.focus = null
		w.zoom_t = 1.12
		return
	if ok:
		w.pl.inv = 2.0
		Snd.play("execute",2)
		act.flash(Color(1,1,1),.6)
		await get_tree().create_timer(.05 if G.bot else .56,true,false,true).timeout
		if not is_instance_valid(self) or not alive or life_epoch != exec_epoch:
			w.focus = null
			w.zoom_t = 1.12
			return
		w.pl.swing_now("execute")
		Blade.impact(w,position+Vector2(0,-110),Blade.MAT[kind],4.5,dir,"heavy")
		G.main.flash(.7,.42)
		G.main.wave(position+Vector2(0,-110))
		FX.burst("moth",w.fxroot,position+Vector2(0,-110),20,40)
		FX.burst("wisp",w.fxroot,position+Vector2(0,-110),20,40)
		v = dir*300.0
		hp = 0
		die()
	else:
		hp = 2
		st = "chase"
		cd = 1.2
		w.pl.hurt(position)
	w.focus = null
	w.zoom_t = 1.12
func hear(p: Vector2) -> void:
	if not alive or hang or kind != "listener" or st in ["attack","stun","drop","dead"]:
		return
	if w.zone == "cistern" and w.cist.deep_at(position):
		return
	if p.x < x0-80 or p.x > x1+80 or absf(p.y-position.y) > 420:
		return
	tgt = clampf(p.x,x0,x1)
	if st != "hunt":
		st = "hunt"
		t = 0
		Snd.at("shade_alert",position,1,.7)
		glint = 1.0
	ear = 2.4
func listener(dt: float, dx: float, ad: float, dy: float) -> void:
	## no eyes behind the mask. Walk, and it passes. Run, and it comes.
	act.position.y = 0.0
	if w.zone == "cistern" and w.cist.deep_at(position):
		# under water they only stand there and sway
		st = "idle"
		v = 0.0
		ear = 0.0
		act.play("idle",5)
		act.position.x = sin(FX.t*.9+home)*9.0
		act.rotation = sin(FX.t*.7+home)*.05
		position.y = w.gy(position.x,hy)
		queue_redraw()
		return
	act.position.x = 0.0
	if up <= 0 and lie <= 0 and st != "stun":
		match st:
			"hunt":
				act.play("run",26)
			"idle":
				act.play("walk",13)
			"attack":
				if act.anim != "attack":
					act.play("attack",22,false)
			_:
				act.play("idle",8)
	match st:
		"idle":
			v = move_toward(v,face*52.0,160*dt)
			position.x += v*dt
			if position.x < x0+20:
				face = 1.0
			elif position.x > x1-20:
				face = -1.0
			if snd < 0 and ad < 900:
				snd = randf_range(3.5,6)
				Snd.at("whisper_0",position,-3,.8)
		"hunt":
			face = signf(tgt-position.x) if absf(tgt-position.x) > 8 else face
			v = move_toward(v,face*345.0*(1.0-.07*G.d.lamps.size()),1100*dt)
			position.x = clampf(position.x+v*dt,x0,x1)
			if absf(tgt-position.x) < 26 or ear <= 0:
				st = "listen"
				t = 0
		"listen":
			v = move_toward(v,0,900*dt)
			position.x += v*dt
			if fposmod(t,.9) < .02:
				face = -face
			if t > 2.6:
				st = "idle"
		"attack":
			if not lunged and t > .40:
				lunged = true
				v = face*420
			v = move_toward(v,0,900*dt)
			position.x = clampf(position.x+v*dt,x0-60,x1+60)
			if lunged and not ho_ and t < .66:
				ho_ = catch_own(122.0,4)
			if not hit and lunged and t < .66 and ad < 122 and absf(dy) < 130:
				hit = true
				w.pl.hurt(position,2)
			if t > 1.15:
				st = "listen"
				t = 0
		"stun":
			v = move_toward(v,0,1300*dt)
			position.x = clampf(position.x+v*dt,x0-60,x1+60)
			if t > (1.25 if parried else .5):
				parried = false
				tgt = w.pl.position.x
				ear = 2.0
				st = "hunt"
	if ad < (112 if st == "hunt" else 54) and absf(dy) < 110 and st in ["idle","hunt","listen"] and w.pl.st != "dead" and not G.main.busy:
		st = "attack"
		t = 0
		hit = false
		ho_ = false
		lunged = false
		glint = 1.0
		face = signf(dx) if absf(dx) > 4 else face
		Snd.at("shade_attack",position,2,.75)
	position.y = w.gy(position.x,hy)
	if ad < 700 and st != "idle":
		Snd.threat(clampf(1.2-ad/700.0,0,1))
	queue_redraw()
var ear_t := randf()
func listen_rings(dt: float) -> void:
	## the reach of its hearing: slow rings in the air round the mask, like drops in a still pond
	if kind != "listener" or not alive or hang or (w.zone == "cistern" and w.cist.deep_at(position)) or absf(position.x-w.cam_pos.x) > 1100.0:
		return
	ear_t -= dt
	if ear_t < 0.0:
		ear_t = 1.5 if st == "idle" else .85
		Water.drop(position+Vector2(0,-150),.30 if st == "idle" else .55,230.0 if st == "idle" else 330.0,1.9,20.0)
func grab() -> void:
	G.set_flag("qte_seen")
	st = "grab"
	act.play("attack",0,false,12)
	var n := 3 if kind == "shade" else 2
	G.main.lens.smear(true)
	FX.fear = 1.0
	var ok: bool = await G.main.qte(n, "TEAR FREE", 1.05, w.pl.position+Vector2(0,-110))
	if not is_instance_valid(self) or not alive or st != "grab":
		return
	if ok:
		st = "stun"
		t = 0
		v = -face*620
		w.pl.inv = 1.0
		w.pl.velocity = Vector2(face*-60,-200)
		if not OS.has_feature("mobile"):
			w.gore(position+Vector2(face*20,-120),face*-1,20)
		damage(CombatReadability.escape_damage(OS.has_feature("mobile"),undying,hp),w.pl.position)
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
		var sp := 455.0*pace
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
	w.pl.hurt(position,2)
	position.x = clampf(position.x-face*420,x0,x1)
	reset_physics_interpolation()
	if w.pl.st != "dead":
		G.main.scare("weeper")
func damage(d: int, from: Vector2) -> void:
	if not alive or st == "drop":
		return
	hp -= d
	act.flash(Color(1,.9,.75))
	if wound == null:
		wound = Blade.Wound.new()
		act.add_child(wound)
	wound.add(Vector2(randf_range(-14,14),(-132 if kind != "crawler" else -42)+randf_range(-26,34)),({"two":-.62,"launch":-1.15,"heavy":1.05,"thrust":.05}.get(w.pl.mv,.5)+randf_range(-.2,.2))*signf(position.x-from.x+.01),randf_range(26,40))
	if act.A.anims.has("hit") and up <= 0 and lie <= 0 and hp-0 > 0:
		act.play("hit",18,false)
	Snd.at("mask_crack",position,-5)
	FX.burst("shard",w.fxroot,position+Vector2(0,(-150 if kind != "crawler" else -40)-up),20,5)
	if hp <= 0:
		die()
	else:
		st = "stun"
		t = 0
		v = signf(position.x-from.x)*430
func die() -> void:
	if not alive:
		return
	life_epoch += 1
	var dead_epoch := life_epoch
	clear_spawn_effects(OS.has_feature("mobile"))
	if OS.has_feature("mobile") and is_instance_valid(wound):
		wound.queue_free()
		wound = null
	alive = false
	st = "dead"
	smoke.emitting = false
	eye.modulate.a = 0
	Snd.at("shade_die",position,2)
	var mobile := OS.has_feature("mobile")
	if LanternFxBudget.split_death(mobile):
		FX.burst("shard",w.fxroot,position+Vector2(0,-140),20,18)
		w.gore(position+Vector2(0,-90),0,34)
		w.blood(position,14)
	FX.shake(.3)
	var top := position+Vector2(0,(-150 if kind != "crawler" else -40)-up)
	if LanternFxBudget.split_death(mobile):
		# Original desktop cut-apart presentation.
		var dv := clampf(v,-700,700)
		if absf(dv) < 160:
			dv = signf(position.x-w.pl.position.x+.01)*220.0
		Blade.bits(w,top,signf(dv),7,"bone",1.6)
		Blade.bits(w,position+Vector2(0,-90-up),signf(dv),5,"cloth",1.2)
		var ang: float = {"two":-.62,"launch":-1.15,"heavy":1.05,"execute":.95,"three":.35,"thrust":.04,"plunge":1.45,"air":.8}.get(w.pl.mv,.5)*signf(dv)
		w.fxroot.add_child(Blade.Halves.make(w,act,top+Vector2(0,34.0 if kind != "crawler" else 6.0),ang,signf(dv),hy))
		act.spr.visible = false
		FX.burst("ember",w.fxroot,top,21,16)
	else:
		# The shade dissolves in lantern light, leaving no severed body objects.
		# If a shrine resets this actor during the tween, don't dissolve the revived actor.
		var fade := create_tween()
		fade.tween_method(func(value: float):
			if life_epoch == dead_epoch and not alive and st == "dead":
				act.mat.set_shader_parameter("dissolve",value),0.0,1.0,.6)
		FX.burst("wisp",w.fxroot,top,21,8)
	act.aura.visible = false
	w.pl.light = minf(1.0,w.pl.light+.34)
	if G.d.hp < G.max_hp() and randf() < (.5 if G.d.hp <= 2 else .24):
		var em = Hunt.Ember.new()
		em.w = w
		em.position = position+Vector2(0,-90)
		w.fxroot.add_child(em)
	await get_tree().create_timer(.65 if mobile else 1.1).timeout
	if life_epoch != dead_epoch or alive or st != "dead":
		return
	visible = false
	if kind == "weeper" and not undying:
		gone = true
	if undying:
		# whoever cries that long does not stop because of a lantern
		await get_tree().create_timer(5.0).timeout
		if is_inside_tree() and life_epoch == dead_epoch and st == "dead" and w.pl.st != "dead":
			reset()
			Snd.at("sob",position,0,.9)
		return
	if temp:
		w.enemies.erase(self)
		queue_free()
