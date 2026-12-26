extends Node
## Every painted scene, skipped at random moments: with the button, twice, with the phone put away, while the words are still coming.
## And the whole beginning and the whole end, with every skip a player can press. Afterwards the picture, the sound and the hands are right.
var t
var rnd := RandomNumberGenerator.new()
func run() -> void:
	rnd.seed = t.sd*7+1
	var m = t.m
	await t.start(t.state("lake",{"cp":"village"}))
	t.quiet_world()
	for n in ["memory1","memory2","memory3"]:
		for i in 6:
			var k := "%s, %d" % [n,i]
			if t.skip(k):
				continue
			t.look()
			var at = [0.0,.05,.35,rnd.randf_range(.5,3.0),rnd.randf_range(3.0,9.0),99.0][i]
			t.put(700.0)
			t.w().lock()
			var over := [false]
			(func(): await m.cine.play(n); t.w().lock(false); over[0] = true).call()
			var e := 0.0
			while e < at and not over[0]:
				await get_tree().process_frame
				e += get_process_delta_time()
			if not over[0]:
				if i%2 == 0:
					m.skip_btn.tapped.emit()
				else:
					var b: Control = m.skip_btn
					await t.click(b.global_position+b.size*.5)
					await t.away(.1)
					m.skip_btn.tapped.emit()
			var good: bool = await t.until(func(): return over[0],8.0 if at < 90.0 else 60.0)
			t.ok(k+": ends",good,"skipped at %.2f s" % at)
			await t.calm(10.0)
			var s: String = await t.sound_()
			t.ok(k+": plays",s == "" and Snd.cur == "village" and not m.skip_btn.visible and m.memt == 0.0,s+" music "+Snd.cur)
			s = t.seen()
			t.ok(k+": pictures",s == "",s)
	# a new game, with the first scene skipped at different moments
	for i in 4:
		var k := "beginning, %d" % i
		if t.skip(k):
			continue
		await t.title()
		t.look()
		var at = [0.0,rnd.randf_range(.2,2.0),rnd.randf_range(2.0,14.0),99.0][i]
		m.start(false)
		await t.loaded(func(): return m.cine.on)
		var e := 0.0
		while e < at and m.cine.on:
			await get_tree().process_frame
			e += get_process_delta_time()
		m.cine.skip = true
		t.ok(k+": wakes",await t.until(func(): return m.dlg.live,30.0),"skipped at %.2f s" % at)
		await t.calm(40.0)
		var s: String = await t.sound_()
		t.ok(k+": plays",s == "" and t.w().zone == "attic" and G.outfit() == 0 and not t.p().act.lantern_on,s+" "+t.w().zone)
		s = t.seen()
		t.ok(k+": pictures",s == "",s)
	# from the last ice to the closing of the game, twice: patient, and with everything skipped
	for i in 2:
		var k: String = ["the end","the end in a hurry"][i]
		if t.skip(k):
			continue
		await t.start(t.state("lake",{"flags":["chased","boss_seen","boss"],"q":13}))
		t.look()
		t.put(15300.0,-484.0)
		await ending(k,i == 1)
	G.cfg.ended = false
	G.save_cfg()
func find_(c) -> Node:
	for l in t.m.get_children():
		if l is CanvasLayer:
			for z in l.get_children():
				if is_instance_of(z,c) and not z.is_queued_for_deletion():
					return z
	return null
func ending(k: String, fast: bool) -> void:
	var m = t.m
	m.hud.release_all()
	# the last steps
	m.world.ending()
	var phases := {}
	var e := 0.0
	var fin := false
	var last := false
	while e < 900.0 and not fin:
		await get_tree().process_frame
		e += get_process_delta_time()/maxf(.02,Engine.time_scale)
		var F = find_(Finale)
		if F != null:
			phases["finale"] = true
			F.down = true
			F.fp = F.p
			if not F.ch.is_empty():
				F.pick(0 if fast else 1)
		if m.cine.on:
			phases["cine"] = true
			if fast:
				m.cine.skip = true
		if m.dlg.live and int(e*10)%3 == 0:
			t.answer()
		if m.world != null and G.flag("last") and not last and m.world.keeper != null and m.world.keeper.active and m.world.keeper.mode == "walk" and t.p().ctl:
			# the fight itself is tested elsewhere: his last wound
			last = true
			phases["last fight"] = true
			m.world.keeper.hp = 1
			m.world.keeper.song()
		if m.qte_ui.live and m.qte_ui.st.live:
			for n in m.qte_ui.st.all_():
				if n.q < 0 and m.qte_ui.st.beat.pos >= float(n.t)-.01:
					m.qte_ui.st.poke(3)
					break
		elif m.qte_ui.live:
			m.qte_ui.hit()
		var E = find_(Epilogue)
		if E != null:
			phases[E.ph] = true
			if E.ph == "roll" and fast:
				E.fast = true
			if E.ph == "letter" and E.sheet and is_instance_valid(E.sheet) and (fast or e > 700.0):
				E.sheet.closing = true
			if E.ph == "last" and E.t > 5.0:
				fin = true
	for q in ["finale","last fight","roll","letter","last"]:
		t.ok(k+": "+q,phases.has(q),str(phases.keys()) if not phases.has(q) else "")
	var s: String = t.seen(["long dark"])
	t.ok(k+": pictures",s == "",s)
	# not to the very end: that closes the game. Away with it, and back to the title by hand
	var E = find_(Epilogue)
	if E:
		E.get_parent().free()
	m.cine.pics.close(.01)
	await t.frames(3)
	m.playing = false
	await t.title()
