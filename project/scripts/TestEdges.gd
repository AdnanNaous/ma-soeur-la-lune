extends Node
## She dies on the very step where something begins: at both edges of every trigger, while its scene has just started, and in every ambush.
## Afterwards she must stand at her shrine with free hands, nothing half begun, and the same place must work the second time.
var t
func from_for(x: float) -> String:
	## a point of the story where this place is open
	for q in [[19000,26000,"cistern"],[26000,33000,"cistern"],[33500,40600,"cistern"],[41500,44500,""],[45500,50500,"spirit"],[51500,55440,"castle"],[55440,58500,"castle"],[59900,67700,"keep"],[69900,75700,"cistern"],[3500,6700,"wood"],[6700,8640,"chapel"],[8640,17000,"lake"]]:
		if x >= q[0] and x < q[1]:
			return q[2]
	return "crypt"
func run() -> void:
	var L := {}          # preset -> [trigger ids]
	await t.start(t.state("crypt"))
	for z in t.w().trigs:
		var f := from_for((z.x0+z.x1)*.5)
		if not L.has(f):
			L[f] = []
		L[f].append(z.id)
	for f in L:
		if not L[f].any(func(i): return not t.skip(i)):
			continue
		var more := {}
		if f == "":
			more = {"flags":["woke","lan"]}
		if f == "castle":
			more = {"flags":["candles"]}
		await t.start(t.state(f,more))
		for id in L[f]:
			if t.skip(id):
				continue
			for late in [false,true]:
				await one(f,id,late,more)
	await t.title()
func one(f: String, id: String, late: bool, more: Dictionary) -> void:
	var w: World = t.w()
	var z = null
	for q in w.trigs:
		if q.id == id:
			z = q
	if z == null:
		return
	t.look()
	for q in w.trigs:
		q.done = q != z
	var x: float = z.x0-6.0 if not late else z.x0+4.0
	var y := INF
	for h in [-474.0]:   # upstairs in the houses
		if id in ["hide"]:
			y = h
	if id.begins_with("roof"):
		y = -1470.0
	t.put(x,y)
	await t.frames(3)
	w.trigs.map(func(q): if q != z: q.done = true)
	Input.action_press("right")
	await t.frames(4 if not late else 9)
	Input.action_release("right")
	var p: Player = t.p()
	var d0 := int(G.d.get("deaths",0))
	# the blow falls whenever a blow can fall: not in the middle of a talk
	var hit := false
	for i in 240:
		if p.st == "dead":       # the place itself did it
			hit = true
			break
		if p.ctl and not t.m.busy:
			G.d.hp = 1
			p.inv = 0
			p.hurt(p.position+Vector2(40,0))
			hit = p.st == "dead"
			if hit:
				break
		t.answer()
		if t.m.cine.on:
			t.m.cine.skip = true
		await get_tree().process_frame
	if not hit:
		t.ok("%s, %s" % [id,"inside" if late else "edge"],false,"nothing could hurt her: "+t.stuck())
		await t.start(t.state(f,more))
		return
	var good: bool = await t.calm(40.0)
	var s: String = t.stuck() if not good else ""
	if s == "" and int(G.d.get("deaths",0)) != d0+1:
		s = "died %d times" % (int(G.d.deaths)-d0)
	if s == "" and w.fight != null and w.fight.i < 0 and w.fight.t < .5:
		s = "the ambush began again at the shrine"
	if s == "":
		s = await t.sound_()
	t.ok("%s, %s" % [id,"inside" if late else "edge"],s == "",s)
	# the hands come out of the holes in the ice: put down there she falls, that is the place and not the game
	var e: String = t.seen(["long dark"]+(["in the air","wrong pose"] if id.substr(1).is_valid_int() else []))
	if e != "":
		t.ok("%s, %s: pictures" % [id,"inside" if late else "edge"],false,e)
	if s != "":
		await t.start(t.state(f,more))
