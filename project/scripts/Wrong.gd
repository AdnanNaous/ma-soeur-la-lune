extends Node
## A player who does everything except play: presses at random, climbs what is not a road, hides, leaves in the middle of a fight,
## and tries the cheap way to win. It prints every rule of the world that breaks. Not part of the exported game.
##   --wrong=monkey [--from=..]   random hands for --secs (default 240)
##   --wrong=pogo                 only falls on the Keeper    --wrong=mash  only taps     --wrong=corner  hides in the corner
var m
var w: World
var p: Player
var mode := "monkey"
var T := 0.0
var lim := 240.0
var held := {}
var nxt := 0.0
var bias := 0.0
var seen := {}
var maxy := 0.0
var bad := {}
var lost := 0
var php := 0
var kh0 := -1
var hits := 0
var last_hurt := 0.0
var safe_t := 0.0
var zones := {}
var alone := true           # false: a test holds this hand, sets lim and mode itself and goes on afterwards
signal finished
func say(s: String) -> void:
	print("WRONG %6.1fs %s" % [T,s])
func flag_(k: String, s: String) -> void:
	if not bad.has(k):
		bad[k] = 0
		say("BROKEN %s: %s" % [k,s])
	bad[k] += 1
func hold(a: String, on: bool, v := 1.0) -> void:
	if on:
		Input.action_press(a,v)
	elif held.get(a,false):
		Input.action_release(a)
	held[a] = on
func press(a: String) -> void:
	for on in [true,false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = on
		if on:
			Input.parse_input_event(e)
		else:
			Input.parse_input_event.call_deferred(e)
func go(mm) -> void:
	m = mm
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50
	set_physics_process(false)
	for a in (OS.get_cmdline_user_args() if alone else PackedStringArray()):
		if a.begins_with("--wrong="):
			mode = a.substr(8)
		if a.begins_with("--secs="):
			lim = float(a.substr(7))
		if a.begins_with("--seed="):
			seed(int(a.substr(7)))
	while not m.playing:
		await get_tree().process_frame
	w = m.world
	p = w.pl
	while m.busy or not p.ctl:
		if m.dlg.live:
			m.dlg.typing = false
			m.dlg.next_.emit()
		await get_tree().process_frame
	p.lost.connect(func(_y): hits += 1; last_hurt = T)
	php = G.d.hp
	if mode in ["pogo","mash","corner"]:
		for i in ["brooch","feather"]:      # whoever stands on this ice has them: she was put here, she did not walk
			G.give(i,false)
		p.place(Vector2(13350,-482))
		G.set_flag("chased")
		await get_tree().create_timer(1.0).timeout
	say("start %s" % mode)
	set_physics_process(true)
const NEED := {"house":["key","item"],"mill":["millopen","flag"],"crypt":["race","flag"],"cistern":["brooch","item"],"spirit":["feather","item"],"keep":["white","flag"],"castle":["keep_done","flag"],"roof":["candles","flag"],}
var wedge := 0
var wedge_all := 0
var wedge_max := 0
func rules() -> void:
	## what must always be true, whoever is playing
	var z := w.zone
	zones[z] = zones.get(z,0.0)+get_physics_process_delta_time()
	if NEED.has(z) and w.zlock == "" and not m.busy:
		var q: Array = NEED[z]
		if not (G.has(q[0]) if q[1] == "item" else G.flag(q[0])):
			flag_("order "+z,"inside %s without %s at %s" % [z,q[0],p.position])
	if z == "lake" and p.position.x > 8900.0 and not G.has("feather"):
		flag_("order lake","up the cliff without the feather at %s" % p.position)
	if z == "wood" and p.position.x > 3560 and not G.has("brooch"):
		flag_("order wood","over the village gate at %s" % p.position)
	if p.position.y < -2400.0 or p.position.y > 2600.0:
		flag_("height %s" % z,str(p.position))
	if w.fight != null and w.fight.i >= 0 and (p.position.x < w.fight.x0-40 or p.position.x > w.fight.x1+40):
		flag_("arena "+w.fight.id,"outside the ring at %s" % p.position)
	if p.is_on_floor() and p.test_move(p.global_transform,Vector2(4,0)) and p.test_move(p.global_transform,Vector2(-4,0)) and p.test_move(p.global_transform,Vector2(0,-6)):
		# settling at the edge of a stone takes a few frames (measured: 1 to 8). Caught is who does not come out again
		wedge += 1
		wedge_all += 1
		wedge_max = maxi(wedge_max,wedge)
		if wedge == 1:
			say("WEDGE at %s" % p.position)
		if wedge == 15:
			flag_("inside stone "+z,str(p.position))
	else:
		wedge = 0
	if is_nan(p.position.x):
		flag_("nan","position")
	if G.d.hp > G.max_hp():
		flag_("hp","more life than there is: %s" % G.d.hp)
	if p.light > 1.001 or p.light < -.001:
		flag_("light",str(p.light))
func _physics_process(dt: float) -> void:
	if not is_instance_valid(w) or w != m.world or p == null:
		return
	T += dt/maxf(.05,Engine.time_scale)
	if T > lim or G.flag("finished"):
		done()
		return
	if m.dlg.live:
		if not m.dlg.ch.is_empty():
			m.dlg.chosen.emit(randi()%m.dlg.ch.size())
		else:
			m.dlg.typing = false
			m.dlg.next_.emit()
		return
	if m.qte_ui.live:
		# the song is played in real time: a hand that only hammers, or one that does not listen
		var r := dt/maxf(.001,Engine.time_scale) if m.qte_ui.st.live else dt
		if randf() < r*(2.2 if not m.qte_ui.st.live else {"mash":9.0,"pogo":4.0,"corner":3.0}.get(mode,2.2)):
			m.qte_ui.hit()
		return
	for c in m.ui.get_children():
		if c is LetterPz:
			c.finish()
		elif c is Moonlock:
			c.solve()
		elif is_instance_of(c,load("res://scripts/Main.gd").Ability):
			c.end = true
	rules()
	match mode:
		"monkey":
			monkey(dt)
		_:
			boss(dt)
func monkey(dt: float) -> void:
	nxt -= dt
	if nxt < 0:
		nxt = randf_range(.08,.9)
		if randf() < .06:
			bias = [-1.0,1.0,0.0][randi()%3]
		var d = bias if randf() < .72 else [-1.0,0.0,1.0][randi()%3]
		hold("left",d < 0)
		hold("right",d > 0)
		hold("down",randf() < .08)
		hold("up",randf() < .10)
	hold("jump",held.get("jump",false) if randf() < .93 else randf() < .55)
	if randf() < dt*3.2:
		press("jump")
	if randf() < dt*2.4:
		press("strike")
	if randf() < dt*1.6:
		press("dash")
	if randf() < dt*.35:
		press("flare")
	if randf() < dt*1.1:
		press("use")
	if randf() < dt*.03 and not m.busy and m.menu == null:
		m.open_menu()
	if m.menu != null and is_instance_valid(m.menu) and randf() < dt*3.0:
		m.menu.close()
	if randf() < dt*.02 and p.ctl and not m.busy:
		G.save()
func boss(dt: float) -> void:
	var k: Keeper = w.keeper
	if k == null or not is_instance_valid(k) or not k.active:
		hold("right",p.position.x < 13400)
		hold("left",p.position.x > 13460)
		return
	if kh0 < 0:
		kh0 = k.hp
		say("the Keeper stands, wounds left %d, hearts %d" % [k.hp,G.d.hp])
	var dx := k.position.x-p.position.x
	hold("jump",false)
	match mode:
		"pogo":
			hold("left",dx < -26)
			hold("right",dx > 26)
			hold("down",not p.is_on_floor())
			if p.is_on_floor() and absf(dx) < 260:
				press("jump")
				hold("jump",true)
			elif not p.is_on_floor() and randf() < dt*20:
				press("strike")
		"mash":
			hold("left",dx < -120)
			hold("right",dx > 120)
			if randf() < dt*9:
				press("strike")
		"corner":
			hold("right",p.position.x < 14735)
			hold("left",false)
			if absf(dx) < 260 and randf() < dt*8:
				p.face = signf(dx)
				press("strike")
	safe_t = maxf(safe_t,T-last_hurt)
	if k.hp < kh0:
		say("wound! left %d after %d hits taken" % [k.hp,hits])
		kh0 = k.hp
	if G.flag("boss"):
		say("THE KEEPER FELL to '%s' with %d hits taken in %.0f s" % [mode,hits,T])
		done()
func done() -> void:
	set_physics_process(false)
	for a in held:
		Input.action_release(a)
	var z := []
	for q in zones:
		z.append("%s %ds" % [q,int(zones[q])])
	say("END %s: %d rules broken, hits taken %d, deaths %d, longest time untouched %.0f s, wedged %d frames in all, longest %d, places %s" % [mode,bad.size(),hits,int(G.d.get("deaths",0)),safe_t,wedge_all,wedge_max,", ".join(z)])
	for q in bad:
		say("  %s x%d" % [q,bad[q]])
	finished.emit()
	if alone:
		get_tree().quit()
