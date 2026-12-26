extends Node
## The Keeper, disturbed: in every one of his moves and in the middle of his song the phone is put away, folded, drummed on, or she dies.
## The fight must go on or begin again cleanly, his bar must be right, and both fights must end when his last light is taken.
var t
var rnd := RandomNumberGenerator.new()
func k() -> Keeper:
	var q = t.w().keeper
	return q if q != null and is_instance_valid(q) else null
func arena(last: bool) -> bool:
	var f := ["chased","boss_seen","march","sung"]+(["boss","last"] if last else [])
	if not await t.start(t.state("lake",{"flags":f,"q":12})):
		await t.calm(30.0)
	if not last:
		t.put(13400.0,-484.0)
	return await t.until(func(): return k() != null and k().active and k().mode == "walk" and t.p().ctl,20.0)
func run() -> void:
	rnd.seed = t.sd
	var m = t.m
	var D := {
		"phone away":func(): await t.away(.4),
		"back":func(): t.back(); await t.secs(.4); t.back(),
		"fold":func(): await t.screen(1200,1080); await t.secs(.3); await t.screen(1920,1080),
		"drumming":func(): await drum(),
		"death":func(): await t.until(func(): return t.p().ctl and not m.busy,12.0); G.d.hp = 1; t.p().inv = 0; t.p().hurt(t.p().position+Vector2(50,0))}
	for last in [false,true]:
		var nm := "last ice" if last else "lake"
		if t.skip(nm):
			continue
		if not await arena(last):
			t.ok(nm+": he stands up",false,"%s, %s" % [t.stuck(),k().mode if k() else "nobody"])
			continue
		for a in ["walk","sweep","slam","charge","reach","rain","summon","vanish","song","seize"]:
			for b in D:
				var n := "%s, %s x %s" % [nm,a,b]
				if t.skip(n):
					continue
				rnd.seed = hash(n)+t.sd
				t.look()
				G.d.hp = G.max_hp()
				t.p().inv = 0.0 if a != "walk" else .5
				if k() == null or not k().active or not k().mode in ["walk"]:
					await t.until(func(): return k() != null and k().active and k().mode == "walk" and t.p().ctl,20.0)
				if k() == null or not k().active:
					t.ok(n,false,"he is not there")
					await arena(last)
					continue
				match a:
					"walk":
						pass
					"song":
						k().song()
					"vanish":
						k().vanish()
					"seize":
						k().seize()
					_:
						k().start(a)
				await t.secs(rnd.randf_range(.05,2.4 if a == "song" else 1.2))
				await D[b].call()
				t.release()
				# the fight goes on by itself: he walks again and she is free. A patient hand plays along
				var good: bool = await t.until(func():
					t.answer()
					# after a death she walks back to him
					var go: bool = k() != null and not k().active and t.p().ctl and not m.busy
					if go != Input.is_action_pressed("right"):
						if go:
							Input.action_press("right")
						else:
							Input.action_release("right")
					return k() != null and k().active and k().mode == "walk" and t.p().ctl and not m.busy and not m.paused and not m.qte_ui.live and t.p().st == "move" and not m.loader.live and not m.away,40.0)
				Input.action_release("right")
				var s := ""
				await t.until(func(): return FX.stop_t <= 0.0,1.0)
				if not good:
					s = "he: %s %s; she: %s" % [k().mode if k() else "gone",k().active if k() else "",t.stuck()]
				elif not m.hud.bosson:
					s = "his lights are not shown"
				elif absf(Engine.time_scale-1.0) > .05:
					s = "time runs at %.2f" % Engine.time_scale
				elif k().position.x < 13000.0 or k().position.x > 14800.0 or absf(k().position.y-Keeper.GY) > 40.0:
					s = "he stands at %s" % k().position
				elif t.p().position.x < 12960.0 or t.p().position.x > 14780.0:
					s = "she left the ring: %s" % t.p().position
				t.ok(n,s == "",s)
				var z: String = t.seen(["long dark"])
				if z != "":
					t.ok(n+": pictures",false,z)
				if s != "":
					await arena(last)
		# and he can be finished
		if not t.skip(nm+" ends"):
			k().hp = 1
			var hp0 := 1
			k().song()
			var won: bool = await t.until(func():
				t.answer()
				play()
				return G.flag("finished") or m.cine.on or (G.flag("boss") and not last) or k() == null,90.0)
			t.ok(nm+": ends when the last light is taken",won,"hp %s mode %s" % [k().hp if k() else "-",k().mode if k() else "-"])
			if not last:
				t.ok(nm+": free afterwards",await t.calm(30.0),t.stuck())
	m.cine.skip = true
	await t.secs(3.0)
	# the end has begun: do not follow it here (suite "cuts" does)
	m.playing = false
func play() -> void:
	## a perfect hand for his song
	var st: Strophe = t.m.qte_ui.st
	if not st.live:
		return
	for n in st.all_():
		if n.q < 0 and st.beat.pos >= float(n.t)-.01:
			st.poke(3)
			break
func drum() -> void:
	var s: Vector2 = t.m.hud.size
	for i in 12:
		var q := Vector2(rnd.randf_range(20,s.x-20),rnd.randf_range(20,s.y-20))
		t.finger(3,q,true)
		await t.frames(2)
		t.finger(3,q,false)
		await t.frames(1+rnd.randi()%4)
