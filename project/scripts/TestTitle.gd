extends Node
## The title: words that open, the back button, impatient double taps, in and out again; leaving the game from the menu in every kind of moment.
var t
func word(tx: String) -> Control:
	for b in t.m.tscreen.b:
		if b.text == tx:
			return b
	return null
func run() -> void:
	var m = t.m
	G.save_cfg()
	await t.start(t.state("wood"))
	await t.title()
	await t.secs(3.0)
	for n in ["Continue","New Game","Settings","How to play","Credits"]:
		if not t.ok("word "+n,word(n) != null,str(m.tscreen.b.map(func(c): return c.text))):
			return
	# a new game over an old one asks first, and "back" keeps the old one
	var nb := word("New Game")
	await t.click(nb.global_position+nb.size*.5)
	await t.secs(.5)
	t.ok("New Game asks before it throws a night away",m.tscreen.ask != null and is_instance_valid(m.tscreen.ask) and not m.tscreen.gone)
	t.back()
	await t.secs(.8)
	t.ok("back keeps the old night",not is_instance_valid(m.tscreen.ask) and not m.tscreen.gone and G.has_save())
	for n in ["Settings","How to play","Credits"]:
		var b := word(n)
		await t.click(b.global_position+b.size*.5)
		await t.secs(.6)
		var open: bool = m.tscreen.get_children().any(func(c): return c is Menu)
		t.ok(n+" opens",open)
		t.back()
		await t.secs(1.0)
		t.ok(n+": back closes it",not m.tscreen.get_children().any(func(c): return c is Menu))
	# five impatient fingers on Continue
	t.look()
	var b := word("Continue")
	for i in 5:
		await t.click(b.global_position+b.size*.5 if is_instance_valid(b) else Vector2(300,700))
	await t.loaded(func(): return m.playing)
	await t.calm()
	var worlds := 0
	for c in m.vp.get_children():
		if c is World and not c is Stage:
			worlds += 1
	t.ok("Continue tapped five times: one world",worlds == 1,worlds)
	var s: String = await t.sound_()
	t.ok("Continue tapped five times: plays",s == "" and m.world.zone == "wood",s)
	# out through the menu, by hand, and in again, three times
	for i in 3:
		m.open_menu()
		await t.secs(.8)
		var l: Control = m.menu.words["_t"]
		await t.click(l.global_position+Vector2(60,l.size.y*.5))
		if i == 1:
			await t.click(l.global_position+Vector2(60,l.size.y*.5) if is_instance_valid(l) else Vector2.ZERO)
			t.back()
		var out: bool = await t.until(func(): return is_instance_valid(m.tscreen) and m.tscreen != null and m.world == null and not m.ink.visible,12.0)
		t.ok("Leave, %d" % i,out and not get_tree().paused and not m.paused and m.title != null and not m.hud.shown,"paused %s world %s" % [get_tree().paused,m.world])
		var titles := 0
		for c in m.ui.get_children():
			if c.get_script() == m.tscreen.get_script() and not c.is_queued_for_deletion():
				titles += 1
		t.ok("one title, %d" % i,titles == 1,titles)
		await t.secs(1.0)
		m.start(true)
		await t.loaded(func(): return m.playing)
		await t.calm()
		s = await t.sound_()
		t.ok("in again, %d" % i,s == "",s)
	s = t.seen()
	t.ok("pictures",s == "",s)
	# leaving under the open eye of the moon, hurt, in the middle of an ambush: the title is clean
	t.put(700.0)
	m.world.gaze.ph = 2
	m.world.gaze.v = 1.0
	t.p().inv = 0
	m.world.siege("test",300.0,1300.0,[["shade"]])
	await t.secs(.3)
	t.p().hurt(t.p().position+Vector2(40,0))
	await t.frames(2)
	m.open_menu()
	await t.secs(.5)
	G.save()
	m.to_title()
	await t.until(func(): return is_instance_valid(m.tscreen) and m.tscreen != null and m.world == null and not m.ink.visible,12.0)
	await t.secs(.5)
	var left := []
	for k in ["gaze","burn"]:
		var v = m.pm.get_shader_parameter(k)
		if v != null and float(v) > .01:
			left.append("%s %.2f" % [k,v])
	if m.darkv > .01 or m.memt > 0 or m.hurtv > .01 or absf(Engine.time_scale-1.0) > .01 or absf(Snd.hushed) > .1 or get_tree().paused:
		left.append("dark %.2f mem %.2f hurt %.2f time %.2f hush %.1f" % [m.darkv,m.memt,m.hurtv,Engine.time_scale,Snd.hushed])
	t.ok("nothing of the night on the title",left.is_empty(),", ".join(left))
	# phone away while it loads
	await t.title()
	m.start(true)
	await t.secs(.4)
	t.back()
	await t.away(.2)
	t.back()
	await t.screen(1200,1080)
	await t.loaded(func(): return m.playing)
	await t.calm()
	s = await t.sound_()
	t.ok("away and folded while loading",s == "",s)
	await t.screen(1920,1080)
	await t.title()
