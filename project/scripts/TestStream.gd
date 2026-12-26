extends Node
## Pictures that can not be read.  Files are damaged on purpose, readings fail on purpose: nobody may ever be told "ready" for a picture
## that is not there, nothing waits for ever, and somebody who can hurt her is always seen.  --test=stream
var t
var st: Stream
func fresh(n: String) -> Stream.Pic:
	## as if it had never been read
	var q := st.pic(n)
	if q.cut >= 0:
		st.drop(q)
	q.hurt = 0
	q.fails = 0
	st.trouble.erase(n)
	return q
func done(q: Stream.Pic, lim := 9.0) -> float:
	var a := Time.get_ticks_msec()
	while (q.cut < 0 or st.open_.has(q)) and Time.get_ticks_msec()-a < lim*1000.0:
		await get_tree().process_frame
	return (Time.get_ticks_msec()-a)/1000.0
func damaged(q: Stream.Pic, how: String) -> void:
	## a copy of the file with something wrong in it
	var b := FileAccess.get_file_as_bytes(q.path)
	match how:
		"cut off": b = b.slice(0,b.size()/2)
		"not a picture": b[0] = 65
		"other size": b.encode_u16(40,64)
		"empty": b = PackedByteArray()
	var p := "user://damaged.ctex"
	var f := FileAccess.open(p,FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	q.path = p
func run() -> void:
	st = t.m.stream
	t.m.set_quality(3)
	await t.start(t.state("village" if false else "wood"))
	# the sums are right for every file of the game: what is read is exactly what the picture says it is
	var wrong: Array = []
	var n0 := 0
	for f in DirAccess.get_files_at("res://tex"):
		if not f.ends_with(".png.import"):
			continue
		var n := f.trim_suffix(".png.import")
		var q := st.pic(n)
		if q == null:
			continue
		n0 += 1
		if Stream.chain_bytes(q.real.x,q.real.y,q.mips,q.fmt) != q.full:
			wrong.append([n,q.real,q.mips,q.fmt,q.full])
	t.ok("%d files hold exactly what they say" % n0,wrong.is_empty(),wrong.slice(0,5))
	# a reading that goes wrong once or twice is only late
	for c in [1,2]:
		var q := fresh("tree_b")
		st.broke["tree_b"] = c
		st.ask(q,9.0)
		await t.frames(2)
		var early: bool = q.cut >= 0 or st.ready_for(["tree_b"]) or st.share() >= .9999
		var s: float = await done(q)
		t.ok("%d bad reading%s: late, but whole" % [c,"s" if c > 1 else ""],not early and q.cut == st.cut_of(q) and q.sub == "" and q.hurt == 0 and st.ready_for(["tree_b"]),"%.2f s" % s)
	# it never works: smaller, then a relative
	var q := fresh("tree_b")
	st.broke["tree_b"] = -1
	st.ask(q,9.0)
	await t.frames(2)
	var told := st.ready_for(["tree_b"]) or q.cut >= 0
	var s2: float = await done(q,14.0)
	t.ok("a file that never works: nothing false is shown, and nobody waits for ever",not told and q.sub == "-" and q.cut >= 0 and s2 < 12.0,"%.1f s, %s" % [s2,st.trouble.get("tree_b")])
	st.broke.clear()
	q = fresh("po_elodie_sad")
	st.broke["po_elodie_sad"] = -1
	st.ask(q,9.0)
	await done(q,14.0)
	t.ok("a face that can not be read: the same person, calm",q.sub == "po_elodie",q.sub)
	st.broke.clear()
	q = fresh("p_wood")
	t.ok("something she can stand on is never invisible",Stream.drawn(q).get_pixel(8,8).a > .9)
	# drawings and sheets belong together: no figure is cut out of the wrong place
	var off: Array = []
	for f in DirAccess.get_files_at("res://data"):
		if f.begins_with("ch_") and f.ends_with(".json"):
			var n := f.trim_suffix(".json")
			var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+f))
			for an in j.anims:
				for g in j.anims[an].f:
					var pg := int(g[6]) if g.size() > 6 else 0
					var z := st.pic(n+("_p%d" % pg if pg > 0 else ""))
					var zn := st.pic(n+("_p%d_n" % pg if pg > 0 else "_n"))
					if z == null or zn == null or g[0] < 0 or g[1] < 0 or g[0]+g[2] > z.size.x+1 or g[1]+g[3] > z.size.y+1:
						if not n+" "+an in off:
							off.append(n+" "+an)
	t.ok("every drawing lies inside its sheet",off.is_empty(),off.slice(0,8))
	# the front of the file is gone but the small copies at its end are whole
	for how in ["cut off","not a picture","other size","empty"]:
		q = fresh("house_a")
		var was := q.path
		damaged(q,how)
		st.ask(q,9.0)
		await done(q,14.0)
		t.ok("a damaged file (%s) is noticed" % how,st.trouble.has("house_a") and q.sub != "" and q.cut >= 0,st.trouble.get("house_a"))
		q.path = was
	q = fresh("house_a")
	st.ask(q,9.0)
	await done(q)
	t.ok("and it comes back when the file can be read again",q.sub == "" and q.cut == st.cut_of(q))
	# whoever can hurt her is seen
	q = fresh("ch_shade")
	st.broke["ch_shade"] = -1
	st.ask(q,9.0)
	await done(q,14.0)
	var im := Stream.drawn(q)
	var dark := 0
	for y in im.get_height():
		for x in im.get_width():
			dark += 1 if im.get_pixel(x,y).a > .5 else 0
	t.ok("an enemy without a sheet is a dark shape, not nothing",q.sub == "-" and dark > 200,[im.get_size(),dark])
	q = fresh("ch_shade_n")
	st.broke["ch_shade_n"] = -1
	st.ask(q,9.0)
	await done(q,14.0)
	t.ok("relief that can not be read is flat",q.cut >= 0 and q.sub == "-")
	st.broke.clear()
	fresh("ch_shade")
	fresh("ch_shade_n")
	# the relatives exist and can be read
	var lost: Array = []
	for f in DirAccess.get_files_at("res://tex"):
		if f.ends_with(".png.import"):
			for k in Stream.kin(f.trim_suffix(".png.import")):
				if ResourceLoader.exists("res://tex/%s.png" % k):
					var z := st.pic(k)
					if z and st.read(z,st.cut_of(z))[0] == null and not k in lost:
						lost.append(k)
				elif not k in lost:
					lost.append(k)
	t.ok("every picture that may stand in can be read",lost.is_empty(),lost)
	# a door into a place whose pictures do not come: it opens late, and it opens
	for n in ["wallcrypt","pillar","g_crypt"]:
		fresh(n)
		st.broke[n] = -1
	var a := Time.get_ticks_msec()
	await t.m.wipe(func(): t.w().pl.place(Vector2(20350,-4)))
	await t.calm()
	var wait_ := (Time.get_ticks_msec()-a)/1000.0
	t.ok("a place with broken pictures still opens",t.w().zone == "crypt" and st.pic("wallcrypt").cut >= 0 and wait_ < 30.0,"%.1f s" % wait_)
	st.broke.clear()
	# in a hurry: a very large picture asked for in the middle of the game comes small at first, and whole when she stands still
	t.put(4500.0)
	await t.secs(1.0)
	q = fresh("ch_keeper")
	st.ask(q,9.0)
	var first := -1
	var b := Time.get_ticks_msec()
	while Time.get_ticks_msec()-b < 9000 and not (q.cut == st.cut_of(q) and q.cut >= 0):
		await get_tree().process_frame
		if first < 0 and q.cut >= 0:
			first = q.cut
	t.ok("a very large picture comes small first, then whole",first > st.cut_of(q) and q.cut == st.cut_of(q),[first,q.cut])
	# memory: what the budget says is kept, and a phone that runs dry gets some back
	for z in ["ch_keeper","ch_keeper_n","ch_keeper_p1","ch_margaux_w","ch_margaux_g"]:
		st.ask(st.pic(z),3.0)
	await t.secs(2.0)
	st.squeeze = .25
	for i in 12:
		st.extra.clear()
		for z in st.P:
			if st.P[z]:
				st.P[z].used -= 60000
		st.look()
	var need := 0
	for z in st.P:
		if st.P[z] and st.P[z].cut >= 0 and (st.need.has(st.P[z])):
			need += st.P[z].bytes
	t.ok("memory is given back when the phone runs dry",st.have <= maxi(st.limit(),need+320*1048576) and st.pic("ch_keeper").cut < 0,"%d MB of %d" % [st.have/1048576,st.limit()/1048576])
	st.squeeze = 1.0
	print("TEST NOTE ",st.report())
