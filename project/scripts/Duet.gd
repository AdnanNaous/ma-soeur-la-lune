class_name Duet extends Node2D
## The lullaby has two halves. Her sister sings the first three notes from the ice, every few breaths, and waits.
## The bells she sings move by themselves. The other three belong to Margaux.
## She waits for a single answer. A wrong note is a clue, not another fight.
var w: World
var ph := 0                 # 0 not begun, 1 she sings and waits, 3 done
var i := 0                  # how many notes of this half are right
var t := 0.0                # until she sings again
var sing := -1              # which note she is singing, -1 when she is quiet
var st := 0.0
var called := 0             # how often she has sung her half
var far_l: PointLight2D
var far_g: Sprite2D
var glow := 0.0
var help: Pz.Help
var br := 0.0
const HER := Vector2(8850.0,-760.0)
func build() -> void:
	far_l = w.lamp_light(HER.x,HER.y,520,0.0,Color(1,.72,.40),false,true)
	far_g = FX.glow(Color(1,.76,.46,0.0),150)
	far_g.position = HER
	far_g.z_index = -9
	w.add_child(far_g)
	fresh()
func fresh() -> void:
	help = Pz.Help.new([func(): br = 1.0,
		func(): G.main.hud.say("Four, five, three … answer: one, two, three.",HER+Vector2(-260,90),4.6),
		func(): Pz.want("Ring the glowing bells: one, two, three. Wrong notes do not erase your answer.")],[5.0,10.0,18.0])
func done() -> bool:
	return G.flag("bells")
func half() -> Array:
	return World.MEL.slice(3,6)
func reset() -> void:
	## after a death the song begins again, nothing worse
	if done():
		return
	ph = mini(ph,1)
	i = 0
	t = 3.0
	sing = -1
	called = 0
	br = 0.0
	Pz.want("")
	fresh()
func bell(k: int, v: float) -> void:
	var b = w.bells[k]
	b.v += v
	b.g.pulse()
func voice(k: int, own := false) -> void:
	## a voice a long way off, and the bell that knows it
	Snd.at("mbox_%d" % (k+1),Vector2(w.pl.position.x+700.0,-500.0),2,.5)
	Snd.at("bell_%d" % (k+1),Vector2(w.bells[k].x,w.bells[k].y-240.0),-9 if not own else -4,1.0)
	bell(k,2.6)
	glow = 1.0
	FX.burst("moth",w.fxroot,Vector2(w.bells[k].x,w.bells[k].y-240.0),6,5)
func dots() -> void:
	G.main.hud.notes(3+i,World.MEL.size())
func rung(k: int) -> void:
	## Margaux rings once her sister has finished the call.
	if ph == 0:
		begin()
		return
	if ph == 3 or done() or sing >= 0 or called == 0:
		return
	var next_i := PuzzleRules.bell_next(half(),i,k)
	if next_i == i:
		# Keep every correct note; illuminate the next bell instead of spawning a foe.
		br = 1.0
		w.bells[k].g.wrong()
		Snd.play("ui_error",-8)
		dots()
		return
	i = next_i
	help.step()
	br = 1.0
	dots()
	if i >= half().size():
		Pz.want("")
		await finish_()
func begin() -> void:
	ph = 1
	t = 1.6
	w.dread.silence(60.0)
func finish_() -> void:
	ph = 3
	w.lock()
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	for q in 3:   # the answer echoes over the ice
		voice(World.MEL[3+q],true)
		G.main.hud.notes(4+q,World.MEL.size())
		await get_tree().create_timer(.05 if G.bot else .52).timeout
	await w.open_veil()
func _process(dt: float) -> void:
	if w.pl == null:
		return
	var here: bool = w.zone == "chapel" and not done() and w.pl.position.x > 6760.0
	glow = move_toward(glow,0.0,dt*.7)
	var g := 0.0
	if here and ph > 0:
		g = .30+.12*sin(FX.t*1.6)+glow*.7 if ph == 1 else 1.0
	far_l.energy = lerpf(far_l.energy,g*1.1,1.0-exp(-dt*3.0))
	far_g.modulate.a = lerpf(far_g.modulate.a,g*.8,1.0-exp(-dt*3.0))
	if not here or w.fight != null or w.pl.st == "dead":
		return
	if ph == 0:
		if w.pl.position.x > 6900.0 and not G.main.busy:
			begin()
			if not G.flag("duet"):
				G.set_flag("duet")
				t = 5.0
		return
	if G.main.busy or w.gaze.ph > 0:
		return
	help.run(dt,w.pl.position.x < 8300.0)
	# the next bell breathes, once she is really stuck
	for q in 5:
		w.bells[q].g.lit = .7+(br*(.8+.8*sin(FX.t*4.0)) if q == half()[mini(i,2)] and sing < 0 else 0.0)
	if ph != 1:
		return
	if sing >= 0:
		st -= dt
		if st <= 0:
			if sing > 2:
				sing = -1
				called += 1
				t = 11.0
				br = 1.0
				dots()
				if not G.flag("duet_said"):
					G.set_flag("duet_said")
					Pz.note(w,"duet0")
				return
			voice(World.MEL[sing])
			G.main.hud.notes(sing+1,World.MEL.size())
			sing += 1
			st = .62 if sing < 3 else 1.0
		return
	t -= dt
	if t <= 0 and i == 0:
		i = 0
		sing = 0
		st = 0.0
