extends Node
## Two hours of play: nothing may pile up. In and out of the game many times, then random hands in every part of the world, ten minutes each.
## Counts nodes, orphans, objects and memory in the same place before and after.   --secs=7200 (of play)
var t
func count() -> Dictionary:
	await t.frames(20)
	return {"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"mb":snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,.1)}
func grown(a: Dictionary, b: Dictionary, lim: Dictionary) -> String:
	var s := []
	for k in lim:
		if float(b[k])-float(a[k]) > float(lim[k]):
			s.append("%s %s -> %s" % [k,a[k],b[k]])
	return ", ".join(s)
func run() -> void:
	var all := 7200.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			all = float(a.substr(7))
	var home: Dictionary = t.state("lake",{"cp":"village"})
	# in and out
	if not t.skip("doors of the game"):
		for i in 3:
			await t.start(home)
			await t.title()
		await t.secs(2.0)
		var a := await count()
		for i in 10:
			await t.start(home)
			await t.secs(1.0)
			await t.title()
		await t.secs(2.0)
		var b := await count()
		var s := grown(a,b,{"nodes":10,"orphans":10,"objects":400,"resources":60,"mb":12.0})
		t.ok("in and out of the game, 10 times",s == "",s if s != "" else "%s then %s" % [a,b])
		print("LEAK in/out ",a," -> ",b)
		if int(b.orphans) > 0:
			Node.print_orphan_nodes()
	# walking through the same doors for a long time, in one world
	if not t.skip("rooms"):
		await t.start(home)
		await tour()
		var a := await count()
		for i in 6:
			await tour()
		await t.secs(6.0)
		var b := await count()
		var s := grown(a,b,{"nodes":40,"orphans":4,"objects":400,"resources":40,"mb":10.0})
		t.ok("through all rooms, 6 times",s == "",s if s != "" else "%s then %s" % [a,b])
		print("LEAK rooms ",a," -> ",b)
	# two hours of random hands
	if not t.skip("random hands"):
		await t.start(home)
		await t.secs(3.0)
		await t.title()
		await t.secs(2.0)
		var a := await count()
		var W = load("res://scripts/Wrong.gd")
		var L := ["crypt","cistern","wood","chapel","spirit","keep","castle","cliff","lake"]
		var each := all/12.0
		for i in 12:
			var f: String = L[i%L.size()]
			await t.start(t.state(f))
			var n0 := await count()
			var hands = W.new()
			hands.alone = false
			hands.lim = each
			hands.mode = "monkey"
			add_child(hands)
			hands.go(t.m)
			await hands.finished
			var bad: Dictionary = hands.bad
			hands.queue_free()
			t.release()
			await t.calm(40.0)
			await t.secs(8.0)
			var n1 := await count() if t.m.world != null else n0
			print("LEAK %4d min in %s: %s -> %s" % [int((i+1)*each/60.0),f,n0,n1])
			var s := grown(n0,n1,{"nodes":260,"orphans":6,"objects":2600,"mb":30.0})
			t.ok("%d s of random hands from %s" % [int(each),f],s == "",s)
			if not bad.is_empty():
				t.ok("rules of the world, from "+f,false,str(bad))
		await t.title()
		await t.secs(2.0)
		var b := await count()
		var s := grown(a,b,{"nodes":10,"orphans":10,"objects":700,"resources":80,"mb":24.0})
		t.ok("after %d minutes" % int(all/60.0),s == "",s if s != "" else "%s then %s" % [a,b])
		print("LEAK all ",a," -> ",b)
func tour() -> void:
	for cp in World.CP:
		var q: Vector2 = World.CP[cp]
		t.put(q.x,q.y)
		await t.secs(1.0)
		await t.calm(20.0)
	t.put(700.0)
	await t.calm(20.0)
	await t.secs(3.0)
