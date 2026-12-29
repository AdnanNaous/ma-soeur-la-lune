class_name Keeper extends Node2D
## Le Veilleur: the lake's warden, everyone it ever took, standing up together. First he hunts Margaux across the ice, then he fights.
## A fight is a song in three verses. In a verse he walks and strikes, every blow on a beat, and she has to read it and be
## somewhere else. Then the world slows down and he lets all his arms fall on her in time with the lullaby (Strophe.gd):
## whoever plays it back to him opens his chest and lands the one blow that takes a third of him.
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
var waves: Array = []
var qte_done := false
const GY := -480.0
const X0 := 13180.0
const X1 := 14600.0
var guard := 10.0
var last := false            # the second meeting: more light in him, and nothing held back
var full := 3
var rage := 1.0
var seq := 0
var dir := 1.0
var mercy := 0.0
var fr := 2.0                # until he stops moving altogether
var fz := 0.0
var lur := 0.0               # and then moves too far at once
var vt := 5.0                # until he uses her voice
var vn := 0
var lure: Lure = null
var lt := 9.0
const VOICE := ["Margaux? Is it really you?","Your hands are so cold.","I looked for you under the ice.","You pulled. Do you remember?","Stay with me. It stops hurting.","Why did you let go of my hand?","Mother is down here too.","Look at me. Look at me. Look at me."]
# ------------------------------------------------------------------ the song
var beat: Beat
var T := .8                  # seconds from the first sign to the blow, always a number of half beats
var go_at := 0.0             # when the next blow has to begin so that it lands on a beat
var nx := ""
var left_ := 3               # blows until he sings
var step_n := 0
var tries := 0               # how often he has sung in this third
var edge := 0.0              # a broken guard makes the song easier to take from him
var miss_n := 0
var arms: Array = []
var gr := 1.0                # in the song he is larger than he can be
var grt := 1.0
var jolt := Vector2.ZERO
var cam_to := Vector2.ZERO
var z_to := 1.0
## what the sheet may not have learned yet
const ALT := {"slam":"attack2","sweep":"attack","four":"cast","vanish":"cast","appear":"cast","kneel":"hit"}
## how far into a movement the hand arrives
const HITS := {"attack":.34,"attack2":.37,"reach":.50,"slam":.36,"sweep":.45,"cast":.5,"hit":.3}
const SECOND := .61          # where the lower pair arrives in the slam
## the shortest honest warning of every blow, in seconds
const TELL := {"sweep":.62,"slam":.70,"reach":.90,"charge":.90,"rain":.80,"summon":.90,"shrug":.52}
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
	beat = Beat.new()
	add_child(beat)
	var ey := Eyes.new()
	ey.k = self
	act.add_child(ey)
	act.frame.connect(func(a,i): if active and a == "walk" and i in [4,16]: stomp())
func mv(a: String, spd := 24.0, lp := true, from := 0.0) -> void:
	act.play(ALT[a] if ALT.has(a) and not act.A.anims.has(a) else a,spd,lp,from)
func strike_anim(a: String, secs: float) -> void:
	## plays a blow so that the hand is there after so many seconds
	act.anim = ""
	mv(a,24.0,false)
	act.speed = act.nframes()*float(HITS.get(act.anim,.5))/maxf(.1,secs)
func phase() -> int:
	return clampi(full-hp,0,2)
func track() -> String:
	return "keeper1" if not last else ("keeper2" if hp >= 2 else "keeper3")
func stomp() -> void:
	Snd.at("keeper_step",position,2)
	FX.shake(clampf(.55-absf(w.pl.position.x-position.x)/2600.0,.1,.5))
	FX.burst("step",w.fxroot,position,6,16)
	if mode == "chase":
		Snd.at("ice_crack",position,-6)
func appear(p: Vector2) -> void:
	t = 0
	position = p
	mode = "none"          # drops a half-finished exit, or he would vanish in the middle of his own entrance
	guard = 10.0
	gr = 1.0
	grt = 1.0
	reset_physics_interpolation()
	visible = true
	active = true
	mv("cast",12)
	act.dissolve(1.0,0.0,1.3,Color(1,.25,.12))
	FX.burst("ice",w.fxroot,p,20,60)
	for n in Beat.SONG:
		Snd.st(n,true)
func chase() -> void:
	mode = "chase"
	t = 0
	qte_done = false
	act.play("walk",40)
func fight() -> void:
	active = true
	visible = true
	mode = "walk"
	t = 0
	full = 3
	# he tires of killing her: after each defeat he is a little slower and his hand a little lighter. Nobody is told
	mercy = clampf(float(G.d.get("ld" if last else "kd",0))/4.0,0,1)
	rage = lerpf(1.14 if last else 1.0,.90,mercy)
	guard = full_guard()
	anger = 0.0
	hp = clampi(int(G.d.get("lhp" if last else "khp",3)),1,3)   # the wounds you gave him last time have not closed
	G.main.hud.boss_hp(hp)
	verse(true)
	beat.play(track(),.4)
	gloom()
func verse(first := false) -> void:
	## how many blows until he sings: fewer when she has already failed once
	left_ = (3 if not last else 4) if first else 2
	nx = ""
	cd = 1.0+.4*mercy
	step_n = randi()%3
func gloom(k := 1.0) -> void:
	## every wound he takes, the night comes closer
	var q: Dictionary = World.ZN["black" if last else "lake"]
	var u := clampf(float(full-hp)/float(full),0,1)*.75
	var m := Color(1.0-.72*u,1.0-.74*u,1.0-.62*u)
	var tw := create_tween().set_ignore_time_scale(true)
	var a0: Color = w.get_meta("amb") if w.has_meta("amb") else q.amb
	tw.tween_method(func(z: float): var a: Color = a0.lerp(Color(q.amb.r*m.r*k,q.amb.g*m.g*k,q.amb.b*m.b*k),z); RenderingServer.global_shader_parameter_set("amb",a); w.set_meta("amb",a),0.0,1.0,1.2)
func speak() -> void:
	## her sister's voice, out of the wrong chest
	vt = randf_range(8.0,12.0)
	Snd.at("mimic_%d" % (vn%3),position,2,randf_range(.92,1.0))
	G.main.hud.say(VOICE[(vn+(3 if last else 0))%VOICE.size()],position+Vector2(0,-560),4.4,Color(.80,.88,1.0))
	vn += 1
func shoulder(i: int) -> Vector2:
	## 0 1 the upper pair, 2 3 the lower; the even ones on the left of the picture, whichever way he looks
	var q: Array = ["sh","shl"] if i < 2 else ["sh2","shl2"]
	if act.A.anims[act.anim].b[0].has(q[0]):
		var u := act.bone_g(q[0])
		var v := act.bone_g(q[1])
		return u if (u.x < v.x) == (i%2 == 0) else v
	var c := act.bone_g("chest")
	return c+Vector2((-1.0 if i%2 == 0 else 1.0)*(40.0 if i < 2 else 30.0),-22.0 if i < 2 else 34.0)*gr
func _process(dt: float) -> void:
	# no two pictures of him have the same bones: longer after every wound, and never quite still
	var rd := dt/maxf(.001,Engine.time_scale)
	var bent := float(full-hp)/float(full) if mode != "chase" and hp > 0 else 0.0
	var br := sin(FX.t*.83)*.018+sin(FX.t*2.1)*.008
	gr = lerpf(gr,grt,1.0-exp(-rd*5.0))
	jolt = jolt.lerp(Vector2.ZERO,1.0-exp(-rd*9.0))
	act.position = jolt
	act.scale = Vector2(1.0-.10*bent-br*.6+(.04*sin(FX.t*61.0) if lur > 0 else 0.0),1.0+.17*bent+br)*gr
	act.rotation = bent*.05*sin(FX.t*.57)
	act.face = lerpf(act.face,face,1.0-exp(-rd*9.0))
	if absf(act.face) < .1:
		act.face = .1*face
	var c := act.bone("chest")
	var o := Vector2(c.x*act.face, c.y+8)*gr+Vector2(12*act.face,0)
	orb.position = o
	ol.position = o
	var p := (1.0 if exposed else .42)*(1.0+.15*sin(FX.t*(11.0 if exposed else 4.0)))
	if mode == "song" and not exposed:
		p = .20+.25*beat.pulse()
	var there := active and mode != "gone" and not away
	orb.modulate = (Color(1,.42,.3,p) if exposed else Color(.6,.8,1,p)) if there else Color(0,0,0,0)
	orb.scale = Vector2.ONE*(1.9 if exposed else 1.15)
	ol.energy = 1.6*p if there else 0.0
	ol.color = Color(1,.45,.3) if exposed else Color(.6,.75,1)
	for l in arms:
		if is_instance_valid(l):
			l.root = shoulder(l.i)
			l.kk = lerpf(1.0,1.12,clampf((gr-1.0)*4.0,0,1))
	if mode in ["song","open","blow"]:
		# the camera lives in real time while the world does not
		w.focus = cam_to
		w.focus_w = minf(1.0,w.focus_w+rd*2.4)
		w.cam_pos = w.cam_pos.lerp(cam_to,1.0-exp(-rd*4.2))
		var base: float = maxf(maxf(1.45,w.view.y/1080.0),w.view.x/2500.0)
		w.cam_z = lerpf(w.cam_z,base*z_to/1.12,1.0-exp(-rd*4.2))
		w.cam_v = Vector2.ZERO
		w.z_v = 0.0
		w.zoom_t = z_to
		w.kick = maxf(0.0,w.kick-maxf(0.0,rd-dt)*.55)
		if mode == "song":
			act.speed = 9.0/maxf(.05,Engine.time_scale)
			give_arms()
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
var away := false            # he is somewhere in the dark
func _physics_process(dt: float) -> void:
	if not active or w.pl == null:
		return
	t += dt
	cd -= dt
	var pl = w.pl
	var dx = pl.position.x-position.x
	var ad := absf(dx)
	var ground: bool = pl.position.y > GY-96.0 and pl.st != "dash"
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
			walk(dt,ad)
			if cd <= 0:
				choose(ad)
		"gone":
			# he is not here. Where the embers gather, he will be
			if not hit and beat.pos >= go_at-.16:
				hit = true
				away = false
				face = signf(pl.position.x-position.x)
				mv("appear",28,false)
				act.dissolve(1.0,0.0,.22,Color(1,.25,.12))
				Snd.at("mask_crack",position,0,.5)
			if beat.pos >= go_at:
				start("sweep")
		"sweep":
			# both arms of one side, all the way over the ice. A small jump is enough, a step back is not
			if t > T-.05 and t < T+.20:
				position.x = clampf(position.x+dir*300*dt,X0,X1)
				var f: float = dx*dir
				if not hit and f > -150.0 and f < 440.0 and ground:
					hit = true
					pl.hurt(position,heavy())
				if not struck_:
					struck_ = true
					Snd.at("keeper_swipe",position,2)
					FX.shake(.35)
					FX.burst("ice",w.fxroot,position+Vector2(dir*230,0),12,30)
			if t > T+1.0:
				back(.55)
		"slam":
			# one, and a beat later two, a step further out
			var x1 := position.x+dir*185.0
			var x2 := position.x+dir*450.0
			if seq == 0 and t > T:
				seq = 1
				fall_on(x1,pl,190.0)
				if act.A.anims.has("slam"):
					act.speed = act.nframes()*(SECOND-float(HITS.slam))/beat.spb
				else:
					act.play("attack2",act.nframes()*.22/beat.spb,false,act.nframes()*.15)
			elif seq == 1 and t > T+beat.spb:
				seq = 2
				fall_on(x2,pl,180.0)
				if hp < full or last:
					wave(int(dir))
				if last and hp < 3:
					wave(-int(dir))
			if t > T+beat.spb+1.0:
				back(.5)
		"reach":
			# one arm, much longer than it was. Jump it, step through it, or be held and made to look
			if not hit and t > T and t < T+.24:
				position.x = clampf(position.x+dir*260*dt,X0,X1)
				if dx*dir > -30.0 and ad < 470 and pl.position.y > GY-150 and pl.inv <= 0 and pl.st != "dash":
					hit = true
					seize()
					return
			if t > T+1.05:
				back(.6)
		"held","song","open","blow","turn","dead":
			pass
		"summon":
			# his chest is open while he calls them. One hand after the other, in time, where she was and where she is going
			exposed = t > .25 and t < T+beat.spb*seqn+.5
			if seq < seqn and t > T+beat.spb*seq-.50:
				var hx: float = pl.position.x+(pl.velocity.x*.42 if seq%2 == 1 else 0.0)
				w.hand(clampf(hx,13060,14690))
				seq += 1
			if t > T+beat.spb*seqn+.6:
				back(.6)
		"charge":
			# head down, one long line across the ice. Jump over the antlers or step through him
			if t < T:
				position.x = clampf(position.x-dir*46.0*dt,X0-60,X1+60)
				face = dir
			elif t < T+.9:
				if not hit:
					hit = true
					Snd.play("keeper_roar",0,1.2)
					FX.shake(.6)
				position.x = clampf(position.x+dir*1180.0*rage*dt,13160,14620)
				if fposmod(t,.12) < dt:
					FX.burst("ice",w.fxroot,position,6,10)
				if not struck_ and absf(pl.position.x-position.x) < 130 and pl.position.y > GY-250 and pl.st != "dash":
					struck_ = true
					pl.hurt(position,heavy())
			elif t > T+1.5:
				back(.6)
		"rain":
			# he looks up, and the sky answers. One fall on every half beat
			var many := 5+(2 if mercy < .5 else 0)
			if seq < many and t > T-.80+seq*beat.spb*.5*(1.0 if beat.spb > .6 else 1.5):
				var x = pl.position.x+(pl.velocity.x*.35 if seq%2 == 0 else randf_range(-330,330))
				var s := Spear.new()
				s.w = w
				s.position = Vector2(clampf(x,13060,14690),GY)
				w.add_child(s)
				seq += 1
			if t > T+many*beat.spb*.5+.9:
				back(.5)
		"shrug":
			# all four arms, all the way round: jump it, or be somewhere else
			if not hit and t > T:
				hit = true
				Snd.play("keeper_swipe",2,.8)
				FX.shake(.5)
				G.main.wave(position+Vector2(0,-160))
				if ad < 400 and pl.position.y > GY-170:
					pl.hurt(position,heavy())
			if t > T+.8:
				back(.6)
		"stagger":
			# the guard is gone; he waits for the bar line like everybody else
			if t > .5 and beat.next(lead(),Beat.BAR)-beat.pos < lead()+.25:
				song()
func fall_on(x: float, pl: Player, r: float) -> void:
	Snd.at("ice_break",Vector2(x,GY),1,.92 if seq == 1 else .80)
	FX.shake(.7)
	FX.buzz(80,.9)
	FX.burst("ice",w.fxroot,Vector2(x,GY),12,44)
	Blade.bits(w,Vector2(x,GY-10),dir,4,"stone",1.4)
	if absf(pl.position.x-x) < r and pl.position.y > GY-130 and pl.st != "dash":
		pl.hurt(Vector2(x-dir*20.0,GY),heavy())
func walk(dt: float, ad: float) -> void:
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
	var hu := phase()
	var mul := 0.0 if fz > 0 or ad < 120.0 else (5.2 if lur > 0 and ad > 380 else 1.0)
	position.x = clampf(position.x+face*(130.0+hu*40.0)*rage*mul*dt,X0,X1)
	act.play("walk",22.0+hu*5.0)
	act.speed = 0.0 if fz > 0 else (90.0 if lur > 0 else 22.0+hu*5.0)
	vt -= dt
	if vt <= 0:
		speak()
	lt -= dt
	if lt <= 0 and hp < full and (lure == null or not is_instance_valid(lure)):
		lt = randf_range(16.0,22.0)
		var px: float = w.pl.position.x
		lure = Lure.new()
		lure.w = w
		lure.position = Vector2(clampf(px+(430.0 if px < 13870 else -430.0),13140,14640),GY)
		w.add_child(lure)
func lead() -> float:
	return maxf(1.55,2.0*beat.spb)
func moves() -> Array:
	## what his arms know in this third
	if not last:
		return [["sweep","slam","summon"],["slam","reach","sweep","summon"],["gone","summon","reach","slam"]][phase()]
	return [["sweep","summon","slam","reach"],["charge","gone","slam","rain","reach"],["gone","rain","slam","charge","summon"]][phase()]
func choose(ad: float) -> void:
	if left_ <= 0:
		# the verse is over. He waits for the bar line, then the light goes out of the world
		if w.pl.st in ["move","hurt"] and beat.next(lead(),Beat.BAR)-beat.pos < lead()+.12:
			song()
		return
	if nx == "":
		var M := moves()
		step_n += 1
		nx = M[step_n%M.size()]
		# an arm for every distance
		if nx == "sweep" and ad > 620.0:
			nx = "slam" if M.has("slam") else "reach"
		if nx == "reach" and ad > 560.0:
			nx = "sweep" if ad < 620.0 else ("rain" if last else "summon")
		if nx == "gone":
			vanish()
			return
		T = tell(nx)
		go_at = beat.next(T+.03,1.0)-T
	if beat.pos >= go_at:
		var m := nx
		nx = ""
		start(m)
func tell(m: String) -> float:
	## a warning is as long as it has to be, rounded up to the next half beat, so that the blow falls with the music
	var h := beat.spb*.5
	return ceilf(float(TELL[m])*(1.0+.30*mercy)/rage/h-.12)*h
func vanish() -> void:
	## he goes out like a coal, and glows up again on her other side
	mode = "gone"
	nx = ""
	t = 0
	hit = false
	away = true
	mv("vanish",24,false)
	act.dissolve(0.0,1.0,.26,Color(1,.25,.12))
	cinders(position+Vector2(0,-240),44,false)
	Snd.at("rise",position,-4,.55)
	var pl = w.pl
	var s := signf(pl.position.x-position.x)
	var x: float = pl.position.x+s*300.0
	if x < X0 or x > X1:
		x = pl.position.x-s*300.0
	T = tell("sweep")
	go_at = beat.next(maxf(.85,beat.spb)+T,1.0)-T
	await get_tree().create_timer(.30,false).timeout
	if mode != "gone":
		return
	position.x = clampf(x,X0,X1)
	reset_physics_interpolation()
	cinders(position+Vector2(0,-240),54,true,maxf(.4,go_at-beat.pos))
	mark(position.x,170.0,maxf(.4,go_at-beat.pos),Color(.8,.3,.2))
func cinders(p: Vector2, n: int, inward: bool, life := .9) -> void:
	var c := Cinder.new()
	c.position = p
	c.inward = inward
	c.life = life
	c.n = n
	w.fxroot.add_child(c)
var seqn := 3
var struck_ := false
func mark(x: float, r: float, s: float, c := Color(1,.30,.22)) -> void:
	var q := Mark.new()
	q.r = r
	q.T = s
	q.c = c
	q.position = Vector2(x,GY+4)
	w.add_child(q)
func start(m: String) -> void:
	if m != "shrug" and mode != "gone":
		T = tell(m)
	elif m == "shrug":
		T = TELL.shrug*(1.0+.3*mercy)
	mode = m
	away = false
	t = 0
	struck_ = false
	said_open = false
	seq = 0
	left_ -= 1
	dir = signf(w.pl.position.x-position.x) if absf(w.pl.position.x-position.x) > 10 else face
	face = dir
	hit = false
	match m:
		"charge":
			mv("cast",16)
			Snd.play("riser",-3,1.1)
			for i in 5:
				mark(position.x+dir*(170.0+i*210.0),120.0,T-.05+i*.05)
		"rain":
			mv("cast",9)
			Snd.play("gaze_warn",2)
		"summon":
			seqn = 3+phase()-(1 if mercy >= .5 and phase() > 0 else 0)
			mv("cast",12)
			Snd.at("keeper_roar",position,-6,.62)
			G.main.wave(position+Vector2(0,-300))
			G.main.hud.hint("His chest is open. The flare hurts him there.","flare")
		"reach":
			for i in 3:
				mark(position.x+dir*(130.0+i*140.0),95.0,T,Color(.62,.74,1.0))
			strike_anim("reach",T)
			Snd.play("breath",0,.8)
			Snd.at("mimic_1",position,0,.9)
		"shrug":
			mark(position.x,400.0,T,Color(1,.20,.16))
			strike_anim("attack2",T)
			Snd.play("gaze_warn",0,1.5)
		"sweep":
			for i in 3:
				mark(position.x+dir*(-60.0+i*200.0),130.0,T+i*.03)
			strike_anim("sweep",T)
			Snd.play("whoosh_heavy",-6,.6)
		"slam":
			mark(position.x+dir*185.0,190.0,T)
			mark(position.x+dir*450.0,180.0,T+beat.spb)
			strike_anim("slam",T)
			Snd.play("riser",-8,1.3)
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
		crack(4.0)
		if mode == "held":
			back(1.0)
	else:
		pl.hurt(position,heavy())
		back(1.2)
func heavy() -> int:
	return 2 if last and mercy < .5 else 1
func back(c: float) -> void:
	mode = "walk"
	t = 0
	cd = c+.5*mercy
	exposed = false
	nx = ""
	act.play("walk",24)
func wave(d: int) -> void:
	var g := FX.glow(Color(1,.35,.25,.8),70)
	g.scale = Vector2(.5,1.0)
	g.z_index = 12
	w.fxroot.add_child(g)
	waves.append({"x":position.x+d*130.0,"d":d,"l":2.4,"n":g})
func clear_waves() -> void:
	for q in waves:
		q.n.queue_free()
	waves.clear()
	for c in w.get_children():
		if c is Spear or c is Mark or c is World.Hand:
			c.queue_free()
	if lure and is_instance_valid(lure):
		lure.gone = true
		lure.end()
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
	if not active or mode in ["dead","song","open","blow","turn","gone"]:
		return
	var c := position+Vector2(0,-320)
	if exposed and absf(c.x-p.x) < r+330:
		# light into an open chest: the hands under the ice let go, and he has to hold himself together
		act.flash(Color(1,.95,.85),.25)
		Snd.at("mask_crack",c,2,.6)
		FX.burst("shard",w.fxroot,c,12,12)
		exposed = false
		seq = seqn
		crack(5.0)
	elif absf(c.x-p.x) < r:
		act.flash(Color(1,.9,.8))
		position.x -= face*60
## how he takes a blow depends on when it lands. While he walks he is stone, and he learns the hand that only repeats itself;
## while he draws back, or when his own blow has missed, he is open. No blow of the verse wounds him: it only breaks his guard,
## and then the song comes sooner and is easier to take from him
var anger := 0.0
var lastmv := ""
var same := 0
func opening() -> bool:
	match mode:
		"sweep","reach":
			return t > T+.25
		"slam":
			return t > T+beat.spb+.15
		"charge":
			return t > T+.93
		"rain":
			return seq > 3
		"summon":
			return exposed
	return false
func telling() -> bool:
	return mode in ["sweep","slam","reach"] and t < T-.12
func struck(d: int, _from: Vector2, _fin: bool, m := "one") -> bool:
	if not active or not mode in ["walk","sweep","slam","reach","charge","rain","summon","shrug","stagger"]:
		return false
	act.flash(Color(1,.8,.6),.10)
	same = same+1 if m == lastmv or m in ["one","two","three"] and lastmv in ["one","two","three"] else 0
	lastmv = m
	var k := .22
	if opening():
		k = 1.1 if same < 6 else .5
		if not said_open:
			said_open = true
			G.main.hud.pop("Open",position+Vector2(0,-430))
			Snd.at("parry",position,-2,.6)
	elif telling():
		k = 1.4
		G.main.hud.pop("Counter",position+Vector2(0,-430))
	elif m in ["heavy","thrust","launch"]:
		k = .6
	if k < .5:
		# he lets her tire herself out, and then he answers
		anger += 1.0+.25*same
		if anger > 5.0 and mode == "walk":
			anger = 0.0
			start("shrug")
			return true
	else:
		anger = maxf(0.0,anger-1.5)
	crack(d*k)
	return true
func crack(d: float) -> void:
	guard -= d
	if guard > 0 or not mode in ["walk","sweep","slam","charge","reach","rain","summon","held"]:
		return
	guard = full_guard()
	anger = 0.0
	edge = .15
	G.main.hud.pop("Guard broken",position+Vector2(0,-420))
	Snd.at("parry",position,3,.7)
	mode = "stagger"
	t = 0
	exposed = true
	act.anim = ""
	act.play("hit",9,false)
var said_open := false
func full_guard() -> float:
	return lerpf(13.0 if last else 11.0,8.0,mercy)
# ------------------------------------------------------------------ the song itself
func still(on: bool) -> void:
	## her body waits while the hands are busy
	var pl = w.pl
	G.main.hud.release_all()
	pl.ctl = not on
	pl.drop_charge()
	pl.att = 0
	pl.mv = ""
	pl.att_buf = 0
	pl.act.lan_over = null
	if on:
		pl.velocity = Vector2.ZERO
		pl.position.y = GY-1.0
		pl.set_state("hold")
		pl.act.play("idle",12)
	else:
		pl.set_state("move")
		pl.act.play("idle",12)
func song() -> void:
	mode = "song"
	t = 0
	exposed = false
	nx = ""
	miss_n = 0
	clear_waves()
	still(true)
	var st: Strophe = G.main.qte_ui.st
	var pl = w.pl
	var P: Array = Strophe.PAT["last" if last else "lake"][phase()]
	var notes := Strophe.read(P[tries%P.size()],(tries/P.size())%2 == 1)
	tries += 1
	var t0 := beat.pos+CombatReadability.phrase_lead(beat.spb) if OS.has_feature("mobile") else beat.next(lead(),Beat.BAR)
	var first: bool = not last and not G.flag("sung")
	st.hints = {"hold":not last and hp == 2}
	G.main.qte_ui.sing(w,beat,notes,t0,{"ease":1.0+.45*mercy,"need":.55-edge-.10*mercy,"ts":.15,"teach":first})
	edge = 0.0
	if not st.hit.is_connected(on_note):
		st.hit.connect(on_note)
	cam_to = Vector2(clampf(pl.position.x,13380,14360),GY-338.0)
	z_to = .84
	grow_arms(st,notes)
	# out like a coal, and there again behind her with every arm he has
	away = true
	act.dissolve(0.0,1.0,.30,Color(1,.25,.12)).set_ignore_time_scale(true)
	cinders(position+Vector2(0,-240),54,false)
	Snd.at("rise",position,-3,.5)
	var ok_: Array = [false,false]
	G.main.qte_ui.done.connect(func(ok): ok_[0] = ok; ok_[1] = true,CONNECT_ONE_SHOT)
	await real(.34)
	stand(0.0)
	await beat.until(t0-beat.spb)
	come()
	# he does not stay in one place while he sings
	var bars := int(ceil((float(notes[notes.size()-1].b)+.5)/Beat.BAR))
	if not st.swipe_mode and (phase() > 0 or last):
		for i in range(1,bars):
			await beat.until(t0+(i*Beat.BAR-.55)*beat.spb)
			if ok_[1] or mode != "song":
				break
			go()
			await real(.20)
			if ok_[1] or mode != "song":
				break
			stand([-250.0,250.0,0.0][(i+tries)%3])
			come()
	while not ok_[1]:
		await get_tree().process_frame
	G.set_flag("sung")
	if not active:
		return
	if ok_[0]:
		blow()
	else:
		closed()
func real(s: float) -> void:
	await get_tree().create_timer(s,false,false,true).timeout
func stand(o: float) -> void:
	position.x = clampf(w.pl.position.x+o,13120,14640)
	reset_physics_interpolation()
	face = 1.0 if o <= 0 else -1.0
	act.face = face
	grt = 1.24+.05*phase()
	gr = grt
	z_index = 2
	act.anim = ""
	mv("four",60.0)
func go() -> void:
	away = true
	act.dissolve(0.0,1.0,.18,Color(1,.25,.12)).set_ignore_time_scale(true)
	cinders(position+Vector2(0,-280),40,false,.7)
	Snd.at("whoosh_heavy",position,-6,.5)
func come() -> void:
	if mode != "song":
		return
	away = false
	act.dissolve(1.0,0.0,.24,Color(1,.25,.12)).set_ignore_time_scale(true)
	cinders(position+Vector2(0,-280),40,true,.45)
	Snd.at("keeper_step",position,3,.7)
	w.kick = maxf(w.kick,.035)
func grow_arms(st: Strophe, notes: Array) -> void:
	for l in arms:
		if is_instance_valid(l):
			l.queue_free()
	arms.clear()
	for i in 4:
		var l := Strophe.Limb.new()
		l.st = st
		l.i = i
		l.root = shoulder(i)
		l.h = l.rest()
		w.fxroot.add_child(l)
		arms.append(l)
	lane = {-1:0,0:0,1:0}
var lane := {}
func give_arms() -> void:
	## the next light belongs to the arm that is free and on its side
	var st: Strophe = G.main.qte_ui.st
	if not st.live:
		return
	for n in st.N:
		if st.swipe_mode and st.pending_swipe() != n:
			continue
		if n.q >= 0 or n.has("arm") or beat.pos < float(n.t)-beat.spb*2.1:
			continue
		var c := [0,2] if n.s < 0 else ([1,3] if n.s > 0 else [0,1,2,3])
		var k: int = lane[n.s]
		var b := -1
		for j in c.size():
			var l: Strophe.Limb = arms[c[(j+k)%c.size()]]
			if l.n.is_empty() or l.n.q >= 0 and beat.pos-float(l.n.get("at_t",0.0)) > beat.spb*.40:
				b = c[(j+k)%c.size()]
				break
		if b < 0:
			continue
		lane[n.s] = k+1
		n["arm"] = b
		arms[b].n = n
func on_note(n: Dictionary, q: int) -> void:
	if mode != "song" and mode != "open":
		return
	if n.is_empty():
		opened()
		return
	if n.has("fin"):
		return
	var st: Strophe = G.main.qte_ui.st
	var p := st.spot(n)
	var pl = w.pl
	var s = float(n.s) if n.s != 0 else pl.face
	if q >= 2:
		var hard := 1.0 if q == 3 else .6
		pl.face = s
		pl.act.face = s
		pl.act.anim = ""
		var id: String = ["one","two","launch","three","air"][int(n.i)%5] if n.k != "swipe" else "riposte"
		pl.swing_now(id)
		pl.velocity = Vector2.ZERO
		pl.att = 0
		act.flash(Color(.8,.9,1.0),.10)
		jolt = Vector2(-s*26.0,-10.0)*hard
		var f := Blade.Spark.new()
		f.position = p
		f.k = .85*hard+.25
		f.dir = s
		f.c = Color(.80,.90,1.0)
		w.fxroot.add_child(f)
		FX.burst("flare",w.fxroot,p,22,int(16+16*hard))
		Blade.bits(w,p,s,3,"bone",1.2)
		Snd.at("hit_bone_%d" % (randi()%3),p,-4.0+2.0*hard,.8)
		FX.shake(.16+.16*hard)
		w.kick = maxf(w.kick,.030+.035*hard)
		cam_to.x = clampf(pl.position.x,13380,14360)+s*34.0
	elif q == 0:
		sting(s)
func sting(s: float) -> void:
	## a hand that gets through: every second one takes a heart, none of them the last
	miss_n += 1
	var pl = w.pl
	Snd.play("hurt",-5,.9)
	Snd.play("hit_flesh_%d" % (randi()%3),-2,.8)
	FX.shake(.42)
	FX.buzz(60,.9)
	w.gore(pl.position+Vector2(0,-90),-s,8)
	pl.act.flash(Color(1,.35,.3))
	pl.act.anim = ""
	pl.act.play("hit",60,false)
	if miss_n%(2 if mercy < .5 else 3) == 0 and G.d.hp > 1:
		G.d.hp = int(G.d.hp)-1
		pl.lost.emit("a hand of the song")
		G.changed.emit()
		G.main.hurt_fx()
func opened() -> void:
	## the song came back to him. For a breath he is only the people he is made of
	mode = "open"
	var st: Strophe = G.main.qte_ui.st
	var pl = w.pl
	for l in arms:
		if is_instance_valid(l):
			l.n = {}
			l.drop = .01
	var s := 1.0 if pl.position.x < 13870 else -1.0
	act.dissolve(0.0,1.0,.16,Color(1,.25,.12)).set_ignore_time_scale(true)
	cinders(position+Vector2(0,-260),50,false,.8)
	Snd.play("keeper_hurt",0,.8)
	st.open(Vector2(pl.position.x+s*215.0,GY-235.0),["tap","swipe","hold"][phase()],">" if s > 0 else "<")
	await real(.22)
	if mode != "open":
		return
	position.x = pl.position.x+s*235.0
	reset_physics_interpolation()
	z_index = 3
	grt = 1.0
	face = -s
	act.face = face
	pl.face = s
	pl.act.face = s
	exposed = true
	away = false
	act.anim = ""
	mv("kneel",20.0/maxf(.05,Engine.time_scale)*.5,act.A.anims.has("kneel"))
	act.dissolve(1.0,0.0,.22,Color(1,.25,.12)).set_ignore_time_scale(true)
	cam_to = Vector2(pl.position.x+s*120.0,GY-250.0)
	z_to = 1.14
	st.fin["at"] = Vector2(position.x-s*10.0,GY-225.0)
	Snd.play("heartbeat",2,.8,0.0)
func closed() -> void:
	## the song broke. His hands meet, and she is between them
	var was := mode
	mode = "turn"
	end_song()
	var pl = w.pl
	z_index = 3
	grt = 1.0
	still(false)
	if was == "song":
		Snd.play("keeper_roar",-2,.7)
		FX.shake(.8)
		pl.inv = 0
		pl.hurt(Vector2(pl.position.x-pl.face*20.0,GY),heavy())
	var s := 1.0 if pl.position.x < 13870 else -1.0
	go_()
	await real(.4)
	if mode != "turn":
		return
	position.x = clampf(pl.position.x+s*430.0,X0,X1)
	reset_physics_interpolation()
	face = -s
	act.anim = ""
	mv("appear",24,false)
	act.dissolve(1.0,0.0,.4,Color(1,.25,.12))
	cinders(position+Vector2(0,-240),40,true,.4)
	away = false
	await get_tree().create_timer(.55,false).timeout
	if mode != "turn":
		return
	verse()
	back(.7)
func go_() -> void:
	away = true
	act.dissolve(0.0,1.0,.22,Color(1,.25,.12)).set_ignore_time_scale(true)
	cinders(position+Vector2(0,-240),44,false)
func end_song() -> void:
	exposed = false
	w.focus = null
	w.zoom_t = .96
	for l in arms:
		if is_instance_valid(l):
			l.n = {}
			if l.drop <= 0:
				l.drop = .01
			get_tree().create_timer(1.6,false).timeout.connect(l.queue_free)
	arms.clear()
func blow() -> void:
	## one step, through him, with everything the lantern has
	mode = "blow"
	var pl = w.pl
	var s := signf(position.x-pl.position.x)
	var c := Vector2(position.x,GY-250.0)
	FX.stop_t = 0.0
	Engine.time_scale = .30
	pl.face = s
	pl.act.face = s
	pl.swing_now("execute")
	pl.att = 0
	Snd.play("whoosh_thrust",0,.7)
	var x0: float = pl.position.x
	var x1 := clampf(position.x+s*200.0,13040.0,14700.0)
	var e := 0.0
	while e < 1.0:
		await get_tree().process_frame
		e = minf(1.0,e+get_process_delta_time()/maxf(.001,Engine.time_scale)/.17)
		pl.position.x = lerpf(x0,x1,1.0-pow(1.0-e,3.0))
		pl.pc = pl.position
		pl.pp = pl.position
		pl.ghost()
	z_to = 1.34
	cam_to = Vector2(position.x+s*70.0,GY-235.0)
	hp -= 1
	tries = 0
	G.d["lhp" if last else "khp"] = maxi(1,hp)
	G.main.hud.boss_hp(hp)
	G.main.flash(.7,.42)
	Blade.impact(w,c,"stone",4.4,s,"heavy")
	Snd.play("execute",1,1.0)
	Snd.play("keeper_hurt",3,.8)
	act.anim = ""
	act.play("hit",30,false)
	act.flash(Color(1,.95,.85),.5)
	Blade.bits(w,c,s,16,"stone",2.6)
	w.gore(c+Vector2(40*s,-30),s,50)
	w.blood(position+Vector2(s*120,0),30)
	cinders(c,70,false,1.3)
	G.main.lens.blood(.7)
	G.main.wave(c,1.4)
	FX.shake(1.0)
	FX.buzz(160,1.0)
	if G.d.hp < G.max_hp():
		for i in (2 if mercy >= .5 else 1):
			var em := Hunt.Ember.new()
			em.w = w
			em.position = c+Vector2(i*30,0)
			w.fxroot.add_child(em)
	# and the world stands still long enough to see it
	await real(.10)
	FX.stop_t = 0.0
	Engine.time_scale = .10
	await real(.75)
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		u += get_process_delta_time()/maxf(.001,Engine.time_scale)/.5
		Engine.time_scale = lerpf(.10,1.0,clampf(u,0,1))
	Engine.time_scale = 1.0
	end_song()
	if not active:
		return
	if hp <= 0:
		still(false)
		die()
		return
	turn()
func clip(n: String) -> bool:
	## a scene of this name: staged or shown by Cine (a function of that name), or rendered (res://clip/NAME.ogv)
	return G.main.cine.has_method(n) or Film.there(n)
func turn() -> void:
	## a third of him is gone. What is left stands up again, and it is not smaller
	mode = "turn"
	w.lock()
	w.pl.set_state("move")
	guard = full_guard()
	var pl = w.pl
	var n := "keeper%d" % (4-hp)
	var s := 1.0 if pl.position.x < 13870 else -1.0
	if last and clip(n):
		if G.main.cine.has_method(n):
			await G.main.cine.play(n)
		else:
			Snd.music("",.8)
			await Film.show_(n)
		if not is_instance_valid(self) or not active:
			return
		w.lock()
		away = true
		act.mat.set_shader_parameter("dissolve",1.0)
	else:
		await rise(s)
		if not active:
			return
	position.x = clampf(pl.position.x+s*470.0,X0,X1)
	reset_physics_interpolation()
	face = -s
	pl.face = s
	beat.play(track(),.4,0 if hp == 1 else (16 if last else 0))
	grt = 1.0
	z_index = 3
	if away:
		act.anim = ""
		mv("appear",20,false)
		act.dissolve(1.0,0.0,.5,Color(1,.25,.12))
		cinders(position+Vector2(0,-240),50,true,.5)
	away = false
	gloom()
	w.focus = null
	w.zoom_t = .96
	await get_tree().create_timer(.7,false).timeout
	w.lock(false)
	vt = 1.6
	lt = 6.0
	verse(true)
	back(1.0)
func rise(s: float) -> void:
	## without a rendered scene: the night closes, and the ones he is made of come and stand round her, one on every beat
	var pl = w.pl
	var long: bool = last
	go_()
	gloom(.30)
	Snd.play("breath",2,.7)
	w.focus = Vector2(pl.position.x+s*60.0,GY-290.0)
	w.zoom_t = 1.02
	await get_tree().create_timer(.7,false).timeout
	if long:
		beat.play(track(),1.0,0 if hp == 1 else 16)
		await get_tree().process_frame
	var F: Array = []
	var m := (7 if hp == 2 else 9) if long else 3
	var b0 := beat.next(.1,1.0)
	for i in m:
		await beat.until(b0+i*beat.spb)
		if not active:
			break
		var o := (1.0 if i%2 == 0 else -1.0)*(210.0+i*84.0)
		var f := Actor.new(["shade","watchman","weeper","corbeau","shade","bastien","listener","shade","watchman"][i] if i != 6 else "shade",.92+.06*(i%3))
		f.position = Vector2(pl.position.x+o,GY-6.0)
		f.z_index = 1
		w.add_child(f)
		f.mat.set_shader_parameter("gain",.20)
		f.mat.set_shader_parameter("rimk",.8)
		f.play("idle",3,true,randf()*9.0)
		f.face = -signf(o)
		f.dissolve(1.0,0.0,.7,Color(.8,.25,.14))
		Snd.at("keeper_step",f.position,-4,.55)
		F.append(f)
	await beat.until(beat.next(.05,1.0)+beat.spb)
	if long:
		G.main.hud.say(VOICE[5] if hp == 2 else VOICE[7],pl.position+Vector2(0,-330),4.0,Color(.80,.88,1.0))
		Snd.play("mimic_2",0,.9)
	else:
		speak()
	# they all go into him, and he stands where the last of them stood
	position.x = clampf(pl.position.x+s*300.0,X0,X1)
	reset_physics_interpolation()
	for f in F:
		f.dissolve(0.0,1.0,.8,Color(1,.30,.16))
		var c := Cinder.new()
		c.position = f.position+Vector2(0,-90)
		c.n = 20
		c.life = 1.1
		c.to = position+Vector2(0,-260)-c.position
		w.fxroot.add_child(c)
		get_tree().create_timer(1.0,false).timeout.connect(f.queue_free)
	await get_tree().create_timer(.75,false).timeout
	face = -s
	grt = 1.22 if long else 1.08
	act.anim = ""
	mv("four" if long else "appear",10,long)
	act.dissolve(1.0,0.0,.7,Color(1,.25,.12))
	away = false
	w.focus = position.lerp(pl.position,.4)+Vector2(0,-300)
	Snd.play("keeper_roar",0 if long else -4,.62)
	FX.shake(.8)
	G.main.wave(position+Vector2(0,-300))
	await get_tree().create_timer(1.5 if long else .6,false).timeout
func die() -> void:
	mode = "dead"
	exposed = false
	act.anim = ""
	act.play("death",9,false)
	Snd.play("keeper_roar",2,.8)
	Snd.music("",1.2)
	FX.shake(1.0)
	w.pl.ctl = false
	w.focus = position+Vector2(0,-220)
	Engine.time_scale = .45
	await real(1.4)
	Engine.time_scale = 1.0
	act.dissolve(0.0,1.0,3.4,Color(1,.4,.25))
	# the box plays it to the end, once, for everybody who was in him
	for i in 6:
		Snd.play("mbox_%d" % (int(Strophe.TUNE[i])+1),0.0,1.0,0.0)
		FX.burst("moth",w.fxroot,position+Vector2(randf_range(-160,160),-randf_range(60,480)),14,20)
		cinders(position+Vector2(randf_range(-90,90),-randf_range(60,360)),18,false,1.4)
		await get_tree().create_timer([.62,.32,.70,.40,.46,.9][i],false).timeout
	active = false
	w.focus = null
	w.pl.ctl = true
	await get_tree().create_timer(.8).timeout
	if last:
		w.last_done()
	else:
		w.boss_done()
	visible = false
class Eyes extends Node2D:
	## everybody who is in him looks out between the cloth. Never all at once, and more of them after every wound
	var k: Keeper
	var E: Array = []
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		material = FX.add_mat()
		light_mask = 0
		z_index = 1
		var r := RandomNumberGenerator.new()
		r.seed = 41
		for i in 17:
			var u := r.randf_range(-.12,1.25)
			E.append([u,r.randf_range(-1.0,1.0)*lerpf(26.0,58.0,clampf(u,0,1)),r.randf_range(2.6,5.4),r.randf()*9.0,r.randf_range(2.4,6.5),r.randf_range(5.0,10.0),r.randf_range(-.4,.4)])
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if k.away or not k.active:
			return
		var dis = k.act.mat.get_shader_parameter("dissolve")
		var a := 1.0-clampf(float(dis if dis != null else 0.0)*2.5,0.0,1.0)
		if a < .02:
			return
		var c := k.act.bone("chest")
		var p := k.act.bone("pelvis")
		var many := 6+5*k.phase() if k.mode != "chase" else 5
		if k.mode in ["song","open"]:
			many = E.size()
		var to: Vector2 = (k.w.pl.position+Vector2(0,-100)-k.position).normalized() if k.w.pl else Vector2.ZERO
		for i in mini(many,E.size()):
			var q: Array = E[i]
			var ph := fposmod(FX.t+q[3],float(q[4])+1.2)
			var o := smoothstep(0.0,.35,ph)*(1.0-smoothstep(float(q[4]),float(q[4])+.25,ph))     # open, for a while
			o *= 1.0-.9*float(fposmod(FX.t*.37+q[3],1.0) > .965)
			if k.mode == "song":
				o = maxf(o,.75)*(.55+.45*k.beat.pulse())
			if o < .02:
				continue
			var z: Vector2 = c.lerp(p,q[0])+Vector2(q[1],0)
			z.x *= k.act.face
			var s: float = q[2]
			for e in 2:
				var w := z+Vector2((e-.5)*float(q[5])*1.5,float(q[6])*(e-.5)*6.0)
				draw_set_transform(w,float(q[6])*.5,Vector2(1.0,.28+.42*o))
				UI.dot(self,Vector2.ZERO,s*3.6,Color(1.0,.62,.30,.20*o*a))
				UI.dot(self,to*1.2,s*1.15,Color(1.0,.90,.72,.85*o*a))
		draw_set_transform(Vector2.ZERO)
class Film extends Control:
	## a rendered scene, over the whole picture, as wide as the glass. A tap on "Skip" ends it
	signal done
	var v: VideoStreamPlayer
	var t := 0.0
	var a := 0.0
	var out := false
	static func there(n: String) -> bool:
		return ResourceLoader.exists("res://clip/%s.ogv" % n)
	static func show_(n: String) -> void:
		var m = G.main
		var f := Film.new()
		f.v = VideoStreamPlayer.new()
		f.v.stream = load("res://clip/%s.ogv" % n)
		m.cl(24).add_child(f)
		await f.done
		f.get_parent().queue_free()
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		v.expand = true
		v.bus = "SFX"
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.modulate.a = 0.0
		add_child(v)
		v.finished.connect(func(): out = true)
		G.main.cine.skip = false
		G.main.cine.on = true
		G.main.skip_btn.visible = true
		v.play()
	func _process(d: float) -> void:
		t += d/maxf(.001,Engine.time_scale)
		var T := v.get_stream_length() if v.get_stream_length() > 0 else 30.0
		if G.main.cine.skip or t > T+4.0 or G.bot and t > .3:
			out = true
		var tx := v.get_video_texture()
		var ar := 1.778
		if tx != null and tx.get_height() > 0:
			ar = float(tx.get_width())/tx.get_height()
		var h := maxf(size.y,size.x/ar)
		v.size = Vector2(h*ar,h)
		v.position = (size-v.size)*.5
		a = move_toward(a,0.0 if out else 1.0,d/maxf(.001,Engine.time_scale)*2.2)
		v.modulate.a = a if t > .15 or out else 0.0
		queue_redraw()
		if out and a <= 0.0:
			G.main.cine.on = false
			G.main.skip_btn.visible = false
			set_process(false)
			done.emit()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.004,.005,.010,minf(1.0,a*1.6)))
class Cinder extends Node2D:
	## what he leaves behind: black flakes that still burn at the edge. They can also come together
	var n := 40
	var inward := false
	var life := .9
	var to := Vector2.ZERO
	var P: Array = []
	var t := 0.0
	var g: Glow
	func _ready() -> void:
		z_index = 11
		light_mask = 0
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		material = CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		for i in n:
			var p := Vector2(randfn(0.0,52.0),randfn(0.0,120.0))
			P.append([p,p.normalized()*randf_range(60,300)+Vector2(randf_range(-60,60),-randf_range(30,190)),randf_range(5,17),randf()*TAU,randf_range(.55,1.0),randf_range(-4,4)])
		g = Glow.new()
		g.c = self
		add_child(g)
	func _process(d: float) -> void:
		t += d/maxf(.001,Engine.time_scale)
		if t > life:
			queue_free()
			return
		queue_redraw()
		g.queue_redraw()
	func at(q: Array) -> Vector2:
		var u := clampf(t/life/float(q[4]),0.0,1.0)
		if inward:
			u = 1.0-u
			u = u*u
		var z: Vector2 = (q[0] as Vector2)+(q[1] as Vector2)*life*(1.0-pow(1.0-u,2.2))*1.1
		if to != Vector2.ZERO:
			z = z.lerp(to+(q[0] as Vector2)*.4,u*u*u)
		return z+Vector2(sin(u*7.0+q[3])*18.0*u,cos(u*5.0+q[3])*9.0*u)
	func al(q: Array) -> float:
		var u := clampf(t/life/float(q[4]),0.0,1.0)
		return sin(PI*clampf(.12+u*.88,0,1)) if not inward else smoothstep(0.0,.3,u)*(1.0-smoothstep(.92,1.0,t/life))
	func _draw() -> void:
		var tx := FX.tex("smoke")
		var td := FX.tex("dot")
		for q in P:
			var z := at(q)
			var k := al(q)
			var r: float = q[2]
			draw_set_transform(z,float(q[3])+t*float(q[5]),Vector2(1.0,.55))
			draw_texture_rect(tx,Rect2(-r*2.6,-r*2.6,r*5.2,r*5.2),false,Color(.006,.005,.009,.50*k))
			draw_texture_rect(td,Rect2(-r,-r,r*2,r*2),false,Color(.004,.003,.006,.95*k))
		draw_set_transform(Vector2.ZERO)
	class Glow extends Node2D:
		var c: Cinder
		func _ready() -> void:
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			material = FX.add_mat()
			light_mask = 0
		func _draw() -> void:
			for i in c.P.size():
				if i%3 != 0:
					continue
				var q: Array = c.P[i]
				var k := c.al(q)*(.55+.45*sin(c.t*17.0+float(q[3])*5.0))
				var r: float = q[2]
				UI.dot(self,c.at(q)+Vector2(r*.5,-r*.2),r*.62,Color(1.0,.34,.12,.75*k))
				UI.dot(self,c.at(q),r*2.2,Color(1.0,.20,.08,.10*k))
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
