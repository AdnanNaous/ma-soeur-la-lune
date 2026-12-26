class_name Crypt extends Node2D
## Two riddles under the village, and both of them are about what she is.
## A stone in the floor that does not feel her: she has to find things that weigh something.
## A beam of moonlight that wants to reach an eye, and an empty plinth in the middle of its way. The one who left it walks about and cries.
const PLATE := 21660.0
const PLINTH := 23260.0
const BEAM_Y := -112.0
var w: World
var her: Shade
var held := false              # the weeping woman stands on her stone again
var stone: Hanger
var load_ := 0
var gate_y := 0.0
var foot: Sprite2D             # the glow of the empty plinth
var cue := 0.0
var stand := 0.0
var told := false
var h_plate: Pz.Help
var h_beam: Pz.Help
var br_crate := 0.0
var br_stone := 0.0
var br_foot := 0.0
var br_mir := 0.0
var on_plinth := 0.0
func build() -> void:
	stone = Hanger.new()
	stone.w = w
	stone.position = Vector2(PLATE,-412)
	w.add_child(stone)
	w.inter("plate",Vector2(PLATE,0),90,"Look",func(): await Pz.note(w,"plate%d" % mini(load_,1)),func(): return not w.plate_on)
	w.inter("plinth",Vector2(PLINTH,0),80,"Look",func(): await Pz.note(w,"plinth"),func(): return not held)
	foot = FX.glow(Color(.60,.78,1.0,0.0),120)
	foot.position = Vector2(PLINTH,-40)
	foot.scale.y *= .5
	foot.z_index = 1
	w.add_child(foot)
	reset_help()
func reset_help() -> void:
	h_plate = Pz.Help.new([func(): (func(): br_crate = 1.0 if load_ == 0 or not crate_there() else 0.0; br_stone = 1.0 if crate_there() else 0.0).call(),
		func(): G.main.hud.say("It needs weight. You have none." if load_ == 0 else ("Look up." if crate_there() else "It wants one thing more."),Vector2(PLATE,-240),4.6),
		func(): Pz.want("Push the crate onto the stone in the floor." if not crate_there() else "Shake the loose stone down. A heavy blow shakes the ground.")],[20.0,38.0,62.0])
	h_beam = Pz.Help.new([func(): (func(): br_foot = 1.0 if lit() else 0.0; br_mir = 0.0 if lit() else 1.0).call(),
		func(): G.main.hud.say("She used to stand there." if lit() else "Follow the light.",Vector2(PLINTH,-300) if lit() else Vector2(22600,-260),4.6),
		func(): Pz.want("Turn your back and let her walk to the empty stone. Then look at her." if lit() and not held else "Turn the mirrors until the light reaches the eye.")],[24.0,48.0,78.0])
func crate_there() -> bool:
	return w.crate.locked
# ------------------------------------------------------------------ the stone that does not feel her
func weigh() -> void:
	## the crate has slid over the edge of the plate
	if w.plate_on or w.crate.locked:
		return
	var near := 46.0 if stone.st < 3 else 112.0
	if absf(w.crate.position.x-PLATE) < near and w.crate.position.y > -40.0:
		w.crate.locked = true
		w.crate.velocity = Vector2.ZERO
		if stone.st < 3:
			create_tween().tween_property(w.crate,"position:x",PLATE,.18)
		add(1)
func add(n: int) -> void:
	load_ += n
	br_crate = 0.0
	br_stone = 0.0
	h_plate.step()
	Snd.play("lever",-2,.8)
	FX.shake(.25)
	FX.buzz(50,.7)
	w.lk.plate.position.y += 7
	w.crate.position.y += 0.0
	if load_ >= 2:
		Pz.want("")
		w.press_plate()
	else:
		Snd.at("gate",Vector2(21900,-100),-6,1.2)
		create_tween().tween_property(w.crypt_gate,"position:y",-104.0,.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func shaken(p: Vector2, k: float) -> void:
	## something heavy happened near the loose stone
	if absf(p.x-stone.position.x) < 330.0 and p.y > -520.0:
		stone.loosen(k,p)
func struck(c: Vector2, half: Vector2, mv: String) -> bool:
	## or the lantern reached its chain
	if stone.st == 0 and absf(stone.position.x-c.x) < half.x+50.0 and absf(stone.position.y-c.y) < half.y+70.0:
		Blade.impact(w,stone.position,"stone",1.6,w.pl.face,mv)
		stone.loosen(1.0 if mv in ["heavy","three","launch","plunge","thrust"] else .55,c)
		return true
	return false
func landed_() -> void:
	add(1)
	if load_ < 2 and not crate_there():
		h_plate.step()
# ------------------------------------------------------------------ the woman who left her place
func lit() -> bool:
	return w.mirrors[0].k == World.MSOL[0]
func in_place() -> bool:
	return her != null and is_instance_valid(her) and her.alive and absf(her.position.x-PLINTH) < 76.0 and her.up <= 0 and her.lie <= 0
func take_place(inst := false) -> void:
	held = true
	G.set_flag("her_stone")
	if her == null or not is_instance_valid(her):
		return
	her.alive = false
	her.gone = true
	her.st = "stone"
	w.enemies.erase(her)
	her.visible = true
	her.hang = false
	her.act.mat.set_shader_parameter("dissolve",0.0)
	her.act.position = Vector2.ZERO
	her.act.rotation = 0.0
	her.act.play("idle",0.0,false)
	her.act.speed = 0.0
	her.smoke.emitting = false
	her.eye.visible = false
	her.act.face = -1.0
	her.act.aura.visible = false
	her.act.mat.set_shader_parameter("rimk",1.6)
	her.act.mat.set_shader_parameter("gain",.95)
	her.z_index = 1
	if inst:
		her.position = Vector2(PLINTH,-32)
		her.act.spr.modulate = Color(.66,.76,.92)
		return
	h_beam.step()
	Pz.want("")
	var tw := create_tween().set_parallel()
	tw.tween_property(her,"position",Vector2(PLINTH,-32),.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(her.act.spr,"modulate",Color(.66,.76,.92),1.6)
	Snd.at("stone",her.position,2,.7)
	Snd.at("sob",her.position,-2,.7)
	FX.shake(.25)
	FX.buzz(120,.6)
	w.dread.silence(40.0)
	w.lock()
	w.focus = Vector2(PLINTH,-260)
	await get_tree().create_timer(.05 if G.bot else 1.5).timeout
	Snd.play("mirror",0,.8)
	FX.burst("petal",w.fxroot,Vector2(PLINTH,BEAM_Y),21,16)
	w.redraw_beam()
	await get_tree().create_timer(.05 if G.bot else .9).timeout
	if not G.flag("beam"):
		await Pz.tell("her")
		w.focus = null
		w.lock(false)
	G.save()
func restore() -> void:
	## after loading
	if w.plate_on:
		load_ = 2
		stone.lie(-112.0)
	if G.flag("beam") or G.flag("her_stone"):
		take_place(true)
		w.redraw_beam()
func rearm() -> void:
	if not w.plate_on:
		load_ = 0
		w.crate.locked = false
		w.crypt_gate.position.y = 0.0
		w.lk.plate.position.y = 14.0
		stone.reset()
	Pz.want("")
	reset_help()
	br_crate = 0.0
	br_stone = 0.0
	br_foot = 0.0
	br_mir = 0.0
func _process(dt: float) -> void:
	if w.pl == null or w.zone != "crypt" or not is_instance_valid(w.crate):
		return
	var x: float = w.pl.position.x
	var t := FX.t
	if not w.plate_on:
		h_plate.run(dt,x > 20450.0 and x < 21900.0 and w.fight == null)
		var g := 1.0+br_crate*(.35+.35*sin(t*3.4))
		w.crate.modulate = w.crate.modulate.lerp(Color(g,g,g*1.05),1.0-exp(-dt*5.0))
		stone.br = br_stone
		# she stands on it, and it does not know
		if load_ == 0 and w.pl.is_on_floor() and absf(x-PLATE) < 60.0 and w.pl.ctl and not G.main.busy:
			stand += dt
			if stand > .45 and not told and not G.flag("no_weight"):
				told = true
				G.set_flag("no_weight")
				Pz.note(w,"plate0")
		else:
			stand = 0.0
	elif not G.flag("beam"):
		h_beam.run(dt,x > 22420.0 and x < 24060.0 and w.fight == null)
	if G.flag("beam"):
		return
	# mirrors: whoever bends the light the right way holds a little of it
	for i in [0,2,3]:
		var m: Dictionary = w.mirrors[i]
		var g := 1.0
		if br_mir > 0 and m.k != World.MSOL[i]:
			g = 1.15+.5*sin(t*4.0)
		m.s.modulate = (m.s.modulate as Color).lerp(Color(g,g,g*1.08),1.0-exp(-dt*6.0))
	var L := lit()
	foot.modulate.a = move_toward(foot.modulate.a,0.0 if held else ((.20 if L else .06)+br_foot*(.30+.25*sin(t*3.2))+cue*.6),dt*1.5)
	cue = maxf(0.0,cue-dt*1.6)
	if held or her == null or not is_instance_valid(her):
		return
	if her.alive:
		# the light lies heavily on her: she walks slowly through it
		her.pace = .40
		if L and in_place():
			if on_plinth <= 0.0:
				Snd.at("mirror",her.position,0,.7)
				cue = 1.0
			on_plinth = .25
			var look: bool = signf(w.pl.face) == signf(her.position.x-w.pl.position.x) and w.pl.st != "dead"
			if look and w.pl.ctl and not G.main.busy and her.st == "stalk" and her.seen:
				take_place()
		else:
			on_plinth = maxf(0.0,on_plinth-dt)
class Hanger extends Node2D:
	## a block of the vault that came down once already and was caught by its chain
	var w: World
	var st := 0                # 0 hangs, 1 lets go, 2 falls, 3 lies
	var s: Sprite2D
	var ln: Line2D
	var loose := 0.0
	var a := 0.0
	var v := 0.0
	var t := 0.0
	var vy := 0.0
	var y0 := 0.0
	var hit := false
	var br := 0.0
	func _ready() -> void:
		y0 = position.y
		z_index = 2
		s = w.prop("rocks_a",-6,40,.40,0,false,0.0,1.5,true,self)
		ln = Line2D.new()
		ln.width = 12.0
		ln.texture = FX.tex("chainlink")
		ln.texture_mode = Line2D.LINE_TEXTURE_TILE
		ln.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ln.points = PackedVector2Array([Vector2(0,-900),Vector2(0,-8)])
		ln.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.2})
		add_child(ln)
	func reset() -> void:
		st = 0
		loose = 0.0
		position.y = y0
		s.rotation = 0.0
		ln.visible = true
		hit = false
	func lie(y: float) -> void:
		st = 3
		position.y = y-30.0
		ln.visible = false
	func loosen(k: float, p: Vector2) -> void:
		if st != 0:
			return
		loose += k
		v += (1.2+1.6*k)*signf(position.x-p.x+.01)
		Snd.at("creak",position,0,1.3)
		FX.burst("step",w.fxroot,position+Vector2(0,20),20,8)
		if loose >= 1.0:
			st = 1
			t = 0.0
			Snd.at("ice_crack",position,0,.6)
			FX.buzz(40,.6)
	func _process(dt: float) -> void:
		if w.zone != "crypt":
			return
		match st:
			0,1:
				v += (-a*22.0-v*.9)*dt
				a += v*dt
				s.rotation = a*.5
				ln.rotation = a*.06
				s.position.x = -6.0-sin(a)*10.0
				var g := 1.0+br*(.35+.35*sin(FX.t*3.4))
				s.modulate = Color(g,g,g)
				# dust, always from the same place: somebody looks up sooner or later
				if absf(w.pl.position.x-position.x) < 700.0 and randf() < dt*(1.2+10.0*br+(24.0 if st == 1 else 0.0)):
					FX.burst("step",w.fxroot,position+Vector2(randf_range(-40,40),30),4,2)
				if st == 1:
					t += dt
					if t > .55:
						st = 2
						vy = 120.0
						ln.visible = false
						Snd.at("trap",position,0,.7)
			2:
				vy += 3200.0*dt
				position.y += vy*dt
				var p := w.pl
				if not hit and absf(p.position.x-position.x) < 66.0 and position.y > p.position.y-150.0 and position.y < p.position.y+10.0:
					hit = true
					p.hurt(position)
				for e in w.enemies.duplicate():
					if is_instance_valid(e) and e.alive and not e.hang and absf(e.position.x-position.x) < 76.0 and position.y > e.position.y-170.0:
						e.damage(4,position)
				var fl := -30.0
				if absf(w.crate.position.x-position.x) < 84.0:
					fl = -146.0
				if position.y >= fl:
					position.y = fl
					st = 3
					Snd.at("rockfall",position,3)
					Snd.at("slam",position,0,.8)
					FX.shake(.7)
					FX.buzz(110,1.0)
					FX.burst("shard",w.fxroot,position,7,14)
					FX.burst("step",w.fxroot,position+Vector2(0,30),20,24)
					w.noise(position,900)
					w.crypt.landed_()
