extends Node
## Saves and settings that are cut off, empty, old, from the future or full of nonsense: the game must open, keep what can be kept and go on.
var t
func write(p: String, s: String) -> void:
	var f := FileAccess.open(p,FileAccess.WRITE)
	f.store_string(s)
	f.close()
func run() -> void:
	var good: Dictionary = t.state("wood",{"pts":3})
	var js := JSON.stringify(good)
	var old := good.duplicate(true)
	old.v = 2
	var cases := {
		"empty file":["",false],
		"cut in half":[js.left(js.length()/2),false],
		"not a save":["hello",false],
		"a list":["[1,2,3]",false],
		"null":["null",false],
		"zeros":[String.chr(1).repeat(400),false],
		"older version":[JSON.stringify(old),false],
		"unknown shrine":[JSON.stringify(ch(good,{"cp":"moonbase"})),true],
		"flags are a list":[JSON.stringify(ch(good,{"flags":[1,2]})),true],
		"items are a number":[JSON.stringify(ch(good,{"items":5})),true],
		"items nobody knows":[JSON.stringify(ch(good,{"items":["lantern","sword","brooch",7]})),true],
		"skills nobody knows":[JSON.stringify(ch(good,{"skills":["zz","l1",3]})),true],
		"life of a cat":[JSON.stringify(ch(good,{"hp":-4})),true],
		"life is a word":[JSON.stringify(ch(good,{"hp":"full"})),true],
		"quest is text":[JSON.stringify(ch(good,{"q":"main"})),true],
		"quest too far":[JSON.stringify(ch(good,{"q":{"main":99}})),true],
		"quest below nothing":[JSON.stringify(ch(good,{"q":{"main":-3}})),true],
		"quest is a word":[JSON.stringify(ch(good,{"q":{"main":"home"}})),true],
		"lamps nobody lit":[JSON.stringify(ch(good,{"lamps":["moon",4]})),true],
		"memories nobody has":[JSON.stringify(ch(good,{"shards":["zz","m1",9,"m2","m3","a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p"]})),true],
		"numbers are words":[JSON.stringify(ch(good,{"deaths":"many","crows":"three","time":"night","pts":"x","hour":"late","hide_i":"x","khp":"x","lhp":[],"kd":null})),true],
		"everything is null":[JSON.stringify(ch(good,{"hp":null,"flags":null,"items":null,"q":null,"skills":null,"lamps":null,"shards":null})),true],
		"flags are words":[JSON.stringify(ch(good,{"flags":{"plate":"yes","beam":0,"bells":null,"woke":true,"attic":true}})),true],
		"half a save":[JSON.stringify({"v":3,"cp":"chapel"}),true]}
	await t.title()
	for k in cases:
		if t.skip(k):
			continue
		t.look()
		G.wipe_save()
		write(G.SAVE,cases[k][0])
		var offered := G.has_save()
		t.ok(k+": offered",offered == cases[k][1],"Continue on the title: %s" % offered)
		await go(k)
		# the same broken file with a good copy beside it: the copy counts when the first cannot be read
		if not cases[k][1]:
			write(G.SAVE,cases[k][0])
			write(G.SAVE+".bak",js)
			G.d = {}
			var up := G.load_save()
			t.ok(k+": comes back from the copy",up and G.d.cp == "woodin" and int(G.d.pts) == 3)
	if not t.skip("settings"):
		await settings()
	G.wipe_save()
	await t.title()
func ch(d: Dictionary, c: Dictionary) -> Dictionary:
	var x := d.duplicate(true)
	for k in c:
		x[k] = c[k]
	return x
func go(k: String) -> void:
	## Continue. Then the menu with all its pages, a prayer and a save, because the damage may sleep there
	var up: bool = await t.start({},false) if G.has_save() else true
	if not G.has_save():
		return
	var s: String = t.stuck() if not up else await t.sound_()
	t.ok(k+": plays",s == "",s)
	if not up:
		return
	t.m.open_menu()
	await t.secs(.5)
	for tab in ["bag","quest","set"]:
		if t.m.menu:
			t.m.menu.show_tab(tab)
			await t.secs(.2)
	if t.m.menu:
		t.m.menu.close()
	await t.secs(.6)
	t.w().kneel("village")
	await t.calm()
	var g := G.goal()
	G.save()
	t.ok(k+": saves again",not G.read_save(G.SAVE).is_empty() and g != "")
	await t.title()
	var z: String = t.seen()
	t.ok(k+": pictures",z == "",z)
func settings() -> void:
	var keep: Dictionary = G.cfg.duplicate()
	var c := {
		"empty":"","cut":"{\"music\":0.","a list":"[]","null":"null",
		"words":JSON.stringify({"cv":2,"music":"loud","sfx":null,"quality":"best","auto":"no","haptics":7,"scale":"big","crt":[],"hz":{},"ended":"no"}),
		"too much":JSON.stringify({"cv":2,"music":900.0,"sfx":-3.0,"quality":99,"scale":40.0}),
		"too little":JSON.stringify({"cv":2,"music":-1.0,"quality":-5,"scale":0.0})}
	for k in c:
		G.cfg = keep.duplicate()
		write(G.CFG,c[k])
		G.load_cfg()
		Snd.volumes()
		t.m.resize()
		t.m.hud.layout()
		var e := []
		for z in keep:
			if typeof(G.cfg[z]) != typeof(keep[z]) and not (typeof(keep[z]) in [TYPE_INT,TYPE_FLOAT] and typeof(G.cfg[z]) in [TYPE_INT,TYPE_FLOAT]):
				e.append("%s is %s" % [z,G.cfg[z]])
		if int(G.cfg.quality) < 0 or int(G.cfg.quality) > 5:
			e.append("quality %s" % G.cfg.quality)
		if float(G.cfg.scale) < .5 or float(G.cfg.scale) > 1.6:
			e.append("buttons of size %s" % G.cfg.scale)
		if float(G.cfg.music) < 0.0 or float(G.cfg.music) > 1.0 or float(G.cfg.sfx) < 0.0 or float(G.cfg.sfx) > 1.0:
			e.append("volume %s %s" % [G.cfg.music,G.cfg.sfx])
		t.ok("settings, "+k,e.is_empty(),", ".join(e))
	G.cfg = keep
	G.save_cfg()
	G.load_cfg()
	t.ok("settings survive a restart",G.cfg == keep,"")
	t.m.resize()
