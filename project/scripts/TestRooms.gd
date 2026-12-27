extends Node
## Every 3D room, as the game really loads it: is it there, does it stand where she walks, and do its surfaces look like the ones that were rendered?
## A room whose model and pictures do not belong together fails here, long before anybody sees it.
var t: Node
func run() -> void:
	await t.start(t.state("crypt"))
	var w: World = t.m.world
	t.ok("there are rooms",Set3.ALL.size() >= 5,Set3.ALL.keys())
	for id in Set3.ALL:
		if t.skip(id):
			continue
		var s: Set3 = Set3.ALL[id]
		w.rooms.want(id)
		var n := 0
		while not w.rooms.ready(id) and n < 1800:
			n += 1
			await get_tree().process_frame
		t.ok(id+" stands",s.up and s.parts.size() > 0,"%d frames, parts %s" % [n,s.parts.keys()])
		if not s.up:
			continue
		t.ok(id+" has its pictures",s.whole)
		var M: ArrayMesh = load("res://set/%s.res" % id)
		var box: AABB = M.get_meta("box",M.get_aabb())
		t.ok(id+" is as long as its floor",box.position.x < .6 and box.end.x > s.len_/100.0-.6,box)
		for k in 3:
			var c: String = ["c","w","a"][k]
			var path: String = M.get_meta("pics",{}).get(c,"")
			t.ok("%s %s carries the stamp" % [id,c],path.contains(str(M.get_meta("stamp","?"))) and ResourceLoader.exists(path),path)
			if not ResourceLoader.exists(path):
				continue
			# not packed for the graphics chip: looks the same, and takes four times the memory of a phone
			t.ok("%s %s is packed and streamed" % [id,c],Stream.I.pic(path) != null and load(path).get_image().is_compressed())
			var i: Image = load(path).get_image()
			if i.is_compressed():
				i.decompress()
			var bad := 0
			var P: Array = M.get_meta("probe",[])
			var r := maxi(2,int(8.0*i.get_width()/float(M.get_meta("size",4096))))
			for q in P:
				var o := Vector2i(int(q[0]*i.get_width()),int(q[1]*i.get_height()))
				var sum := Vector3.ZERO
				for y in range(-r,r):
					for x in range(-r,r):
						var z := i.get_pixel(clampi(o.x+x,0,i.get_width()-1),clampi(o.y+y,0,i.get_height()-1))
						sum += Vector3(z.r,z.g,z.b)
				sum /= float(r*r*4)
				var want := Vector3(q[2+k][0],q[2+k][1],q[2+k][2])
				if (sum-want).abs().length() > .07:
					bad += 1
			t.ok("%s %s looks as it was rendered" % [id,c],P.size() > 100 and bad <= P.size()/40,"%d of %d samples differ" % [bad,P.size()])
