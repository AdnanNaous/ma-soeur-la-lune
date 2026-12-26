extends Node
## What can be heard where: every room has its own air (two layers) and nothing of it stays behind on the title, at the end or in the letter.
var t
func air() -> String:
	## the second layer of the air, when it can be heard
	if not Snd.bed.playing or Snd.bed.volume_db < -45.0 or Snd.bed.stream == null:
		return ""
	return Snd.bed.stream.resource_path.get_file().get_basename() if Snd.bed.stream.resource_path != "" else "something"
func run() -> void:
	# the title before anything was played
	t.ok("title: its own music",Snd.cur == "title" and Snd.cur_amb == "amb_wood","%s, %s" % [Snd.cur,Snd.cur_amb])
	t.ok("title: no room behind it",air() == "",air())
	# while the loading screen walks through every room nobody hears them
	var heard := {}
	G.d = t.state("crypt")
	G.save()
	t.m.start(true)
	while not t.m.playing:
		if Snd.cur != "title" and Snd.cur != "" and not (t.m.world != null and t.m.world.visible and not t.m.world.touring):
			heard[Snd.cur] = true
		if air() != "":
			heard["air "+air()] = true
		await get_tree().process_frame
	t.ok("loading: quiet",heard.is_empty(),str(heard.keys()))
	await t.calm()
	await t.secs(5.0)
	t.ok("a room has its second layer",air() != "" and Snd.cur_bed == Snd.SPACE.crypt[5],"%s %s" % [air(),Snd.cur_bed])
	# back to the title: at once, and just after a door, when the next layer was about to begin
	for wait in [4.0,.1]:
		t.put(700.0)
		await t.secs(wait)
		await t.title()
		await t.secs(4.0)
		t.ok("title after %.1f s in another room" % wait,air() == "" and Snd.cur == "title" and Snd.cur_amb == "amb_wood","air '%s', music '%s', wind '%s'" % [air(),Snd.cur,Snd.cur_amb])
		await t.start(t.state("wood"))
	# in and out and in again within a second: one start, not two
	var n0: int = Snd.bed_n
	t.put(20600.0)
	await t.secs(.3)
	t.put(700.0)
	await t.secs(.3)
	t.put(20600.0)
	await t.secs(4.0)
	t.ok("doors in a hurry",air() != "" and Snd.cur_bed == Snd.SPACE.crypt[5] and Snd.bed_n > n0,air())
	# the letter and the end: silence is silence
	t.watch.off = true
	var e := Epilogue.new()
	var l: CanvasLayer = t.m.cl(70)
	l.add_child(e)
	e.letter(true)
	await t.secs(3.0)
	t.ok("the letter: no room",air() == "" and Snd.cur_amb == "",air()+" "+Snd.cur_amb)
	e.sheet.closing = true
	await t.secs(3.0)
	l.queue_free()
	Snd.set_space("lake")
	await t.secs(4.0)
	Snd.cur_amb = "x"
	Snd.ambience("",1.0)
	await t.secs(3.0)
	t.ok("the end: no room",air() == "",air())
	Snd.set_space("lake")
	await t.secs(.5)
	Snd.ambience("",1.0)
	await t.secs(4.0)
	t.ok("the end: a layer about to begin stays away",air() == "",air())
	await t.title()
	t.watch.off = false
