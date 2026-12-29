extends Node
## The rooms that are real models (Set3.gd): stairs, floors one drops through, hide and seek, the chandelier, the table before the door, the
## drinkers, the sheet, the paintings, a room that is taken down and comes back, and every picture level while she stands inside.
var t
const INSIDE := {"house":[27000.0,29000.0],"inn":[30000.0,32000.0],"attic":[42000.0,43500.0]}
func room(z: String) -> bool:
	return t.w().zone == z
func feet(z: String) -> String:
	## she stands somewhere sensible in this room
	var p: Player = t.p()
	if not p.is_on_floor():
		return "not on the ground at %s" % p.position
	if p.position.x < INSIDE[z][0]-10.0 or p.position.x > INSIDE[z][1]+10.0:
		return "outside the room at %s" % p.position
	if absf(p.position.y) > 14.0 and absf(p.position.y+470.0) > 14.0 and not Input.is_action_pressed("down"):
		return "between the floors at %s" % p.position
	return ""
func evening(more := {}) -> bool:
	var f = ["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare","saw_mill"]+more.get("flags",[])
	var d := {"flags":f,"items":["key","musicbox","ribbon","letter"],"q":5,"cp":"house"}
	return await t.start(t.state("",d))
func run() -> void:
	for q in [["stairs",stairs],["floors",floors],["seek",hide],["chandelier",chandelier],["table",table],["drinkers",drinkers],["sheet",bed],["paintings",paint],["back again",again],["levels",levels]]:
		if t.skip(q[0]):
			continue
		await q[1].call()
	await t.title()
# ------------------------------------------------------------------
func stairs() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4","read_stone_6","inn_up"]})
	t.quiet_world()
	for q in [["house",28850.0,28400.0],["inn",30150.0,30600.0]]:
		var z: String = q[0]
		for i in 3:
			t.look()
			t.put(q[1]+signf(q[1]-q[2])*(40.0+i*50.0),-4.0)
			await t.secs(.3)
			await t.w().take_stairs(q[1],q[2],true)
			await t.secs(.3)
			var s := feet(z)
			t.ok("%s stairs up, %d" % [z,i],s == "" and t.p().position.y < -400.0,s if s != "" else str(t.p().position))
			await t.w().take_stairs(q[1],q[2],false)
			await t.secs(.3)
			s = feet(z)
			t.ok("%s stairs down, %d" % [z,i],s == "" and t.p().position.y > -60.0,s if s != "" else str(t.p().position))
			s = await t.sound_()
			t.ok("%s stairs, hands, %d" % [z,i],s == "",s)
			s = t.seen()
			t.ok("%s stairs, pictures, %d" % [z,i],s == "",s)
		# by herself, with the thumb: from the first step to the top, turning round in the middle, and jumping on the steps
		var d := signf(q[2]-q[1])
		t.put(q[1]-d*60.0,-4.0)
		await t.secs(.2)
		t.stick(d,7)
		await t.until(func(): return (t.p().position.x-q[2])*d > 60.0,6.0)
		t.finger(7,Vector2.ZERO,false)
		await t.secs(.6)
		var s := feet(z)
		t.ok(z+" stairs with the thumb",s == "",str(t.p().position)+" "+s)
		t.put(q[1]+d*200.0,-260.0)
		await t.secs(.8)
		for i in 8:
			t.stick(d if i%2 == 0 else -d,7)
			t.finger(8,t.m.hud.B.jump.p,true)
			await t.secs(.12)
			t.finger(8,Vector2.ZERO,false)
			await t.secs(.25)
			t.finger(7,Vector2.ZERO,false)
		await t.secs(1.2)
		var ps: Vector2 = t.p().position
		t.ok(z+" jumping on the stairs",t.p().is_on_floor() and ps.y > -480.0 and ps.y < 14.0,ps)
		# Exercise the bounded recovery's real collider checks on both floors.
		for up in [true,false]:
			t.ok(z+" valid recovery landing "+str(up),t.w().stairs_landing(q[1],q[2],up))
			await t.secs(.3)
			t.ok(z+" recovery settles "+str(up),feet(z) == "" and t.w().stairs_arrived(q[1],q[2],up),t.p().position)
func floors() -> void:
	## everywhere upstairs: hold the stick down and fall through; nobody gets stuck under the boards
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4","read_stone_6","inn_up"]})
	t.quiet_world()
	for q in [["house",27080.0,28380.0],["inn",30640.0,31940.0]]:
		var bad := []
		var n := 0
		var x: float = q[1]
		t.look()
		while x < q[2]:
			t.put(x,-474.0)
			await t.secs(.2)
			if t.p().position.y > -440.0:
				bad.append("no floor at %d" % int(x))
			else:
				Input.action_press("down",1.0)
				var ok_: bool = await t.until(func(): return t.p().position.y > -60.0 and t.p().is_on_floor(),2.0)
				Input.action_release("down")
				await t.secs(.1)
				n += 1
				if not ok_ or feet(q[0]) != "":
					bad.append("%d: %s" % [int(x),feet(q[0])])
			x += 87.0
		t.ok("%s: down through the floor in %d places" % [q[0],n],bad.is_empty(),", ".join(bad))
		var s: String = t.seen()
		t.ok(q[0]+": floors, pictures",s == "",s)
func hide() -> void:
	await evening({"flags":["letter_done","read_stone_1"]})
	t.look()
	t.put(28460.0,-474.0)
	Input.action_press("left")
	await t.until(func(): return G.flag("hide_on"),4.0)
	Input.action_release("left")
	t.ok("hide and seek begins",G.flag("hide_on"),t.p().position)
	await t.calm(20.0)
	for k in 3:
		# first the wrong places
		for i in t.w().inters.duplicate():
			if (String(i.id).begins_with("seekn") or i.id in t.w().seek.WRONG.map(func(z): return z[0])) and i.c.is_valid() and i.c.call():
				t.put(i.p.x,i.p.y-4.0)
				t.w().near = i
				t.w().use_near()
				await t.secs(1.0)
		await t.calm(20.0)
		if k == 1:      # out of the house and back in the middle of the game
			t.put(905.0)
			await t.secs(1.0)
			t.put(27200.0,-4.0)
			await t.secs(1.0)
			t.ok("the game goes on after a walk outside",t.w().seek.on() and t.w().seek.step() == 1 and room("house"),t.w().seek.step())
		for i in t.w().inters:
			if i.id == "seek%d" % k:
				t.ok("place %d can be opened" % k,i.c.call())
				t.put(i.p.x,i.p.y-4.0)
				t.w().near = i
				t.w().use_near()
				break
		await t.secs(.5)
		await t.calm(30.0)
	t.ok("hide and seek ends",G.flag("hide_done"),t.stuck())
	await t.secs(4.0)
	t.ok("the lamps come back",t.w().seek.dim < .05,t.w().seek.dim)
	var s: String = await t.sound_()
	t.ok("hands after the game",s == "",s)
	s = t.seen(["long dark","light of another"])
	t.ok("seek, pictures",s == "",s)
func chandelier() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4"]})
	t.look()
	t.put(27640.0,-4.0)
	G.d.hp = 5
	Input.action_press("right")
	await t.until(func(): return t.w().falls.any(func(f): return is_instance_valid(f) and f.tex_ == "chandelier"),3.0)
	await t.secs(.35)
	Input.action_release("right")
	var h: Set3 = Set3.here(t.w())
	t.ok("the chandelier falls",t.w().falls.any(func(f): return is_instance_valid(f) and f.tex_ == "chandelier"))
	await t.secs(2.5)
	await t.calm(20.0)
	var s: String = await t.sound_()
	t.ok("hands after the chandelier",s == "" and feet("house") == "",s+feet("house"))
	if h and h.parts.has("chand"):
		t.ok("it does not hang there any more",not h.parts.chand.visible)
		await away_and_back("house",27800.0)
		h = Set3.here(t.w())
		t.ok("it does not hang there after a long walk",h != null and not h.parts.chand.visible)
	s = t.seen()
	t.ok("chandelier, pictures",s == "",s)
func table() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4"]})
	t.look()
	await t.w().dread.below()
	var s := ""
	for x in [27080.0,27300.0,27900.0,28400.0]:
		t.put(x,-4.0)
		await t.secs(.2)
		s += feet("house")
	# past the table to the door and out
	t.put(27500.0,-4.0)
	Input.action_press("left")
	await t.until(func(): return t.p().position.x < 27130.0,4.0)
	Input.action_release("left")
	t.ok("she walks past the table to the door",t.p().position.x < 27140.0 and s == "",str(t.p().position)+s)
	var h: Set3 = Set3.here(t.w())
	if h and h.parts.has("table"):
		var at: Vector3 = h.parts.table.position
		await away_and_back("house",27300.0)
		h = Set3.here(t.w())
		t.ok("the table still stands there",h != null and h.parts.table.position.distance_to(at) < .01)
	for i in t.w().inters:
		if i.id == "home_out":
			t.put(i.p.x,-4.0)
			t.w().near = i
			t.w().use_near()
			break
	await t.secs(.5)
	await t.calm(20.0)
	t.ok("out of the door",room("village"),t.w().zone)
	s = t.seen()
	t.ok("table, pictures",s == "",s)
func drinkers() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4"],"q":5})
	t.look()
	t.put(31000.0,-4.0)
	await t.secs(.4)
	var n: int = t.w().watchers.size()
	Input.action_press("right")
	await t.until(func(): return t.w().inn_done,4.0)
	Input.action_release("right")
	t.ok("the drinkers turn round",t.w().inn_done and n == 4,n)
	await t.secs(2.4)
	t.ok("one of them gets up",t.w().watchers.size() == n-1 and t.w().enemies.any(func(e): return is_instance_valid(e) and e.alive and absf(e.position.x-31000.0) < 1000.0),t.w().watchers.size())
	for i in 3:
		var r = t.w().watchers.filter(func(a): return is_instance_valid(a) and a.is_visible_in_tree())
		if i == 0:
			t.ok("the others stay",r.size() == n-1,r.size())
		G.d.hp = 5
		await t.secs(.5)
	for e in t.w().enemies:
		if is_instance_valid(e) and e.alive and e.position.x > 30000.0 and e.position.x < 32000.0:
			e.die()
	await t.calm(20.0)
	for i in t.w().inters:
		if i.id == "patrons":
			t.put(i.p.x,-4.0)
			t.w().near = i
			t.w().use_near()
			break
	await t.secs(.4)
	t.ok("she can speak to them",t.m.dlg.live)
	await t.calm(20.0)
	await away_and_back("inn",31000.0)
	var s := feet("inn")
	t.ok("the inn after a long walk",s == "" and t.w().watchers.size() == n-1,s)
	s = t.seen()
	t.ok("drinkers, pictures",s == "",s)
func bed() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4"]})
	t.quiet_world()
	t.look()
	var h0: float = t.w().bed_sheet.get_rect().size.y*0.0+1.0
	for i in 2:
		t.put(31080.0,-474.0)
		await t.secs(.3)
		var y0: float = t.w().bed_sheet.scale.y
		if i == 0:
			h0 = y0
		t.w().sheet()
		await t.secs(.5)
		t.ok("the sheet, time %d: words" % (i+1),t.m.dlg.live)
		await t.calm(30.0)
		await t.secs(.2)
		t.ok("the sheet, time %d: flat" % (i+1),t.w().bed_sheet.scale.y < h0*.5,"%.2f of %.2f" % [t.w().bed_sheet.scale.y,h0])
	await away_and_back("inn",31080.0)
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4","sheet"]})
	t.put(31080.0,-474.0)
	await t.secs(.4)
	t.ok("the sheet is flat in a loaded game",t.w().bed_sheet.scale.y < h0*.5,"%.2f of %.2f" % [t.w().bed_sheet.scale.y,h0])
	var s: String = t.seen()
	t.ok("sheet, pictures",s == "",s)
func paint() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done"]})
	t.quiet_world()
	for q in [["p1",27880.0,-4.0,"house"],["p2",27560.0,-474.0,"house"],["p3",31560.0,-474.0,"inn"]]:
		t.look()
		t.put(q[1],q[2])
		await t.secs(.8)
		var z0: float = t.w().cam_z
		for i in t.w().inters:
			if i.id == q[0]:
				t.w().near = i
				t.w().use_near()
				break
		await t.until(func(): return t.m.dlg.live,3.0)
		await t.secs(1.6)
		var near: float = t.w().cam_z
		var u: Vector2 = t.w().to_uv(Vector2(q[1],q[2]-250.0))
		t.ok("painting %s: the lens goes to it" % q[0],near > z0*1.15 and u.x > .2 and u.x < .8 and u.y > .15 and u.y < .85,"%.2f -> %.2f at %s" % [z0,near,u])
		await t.calm(30.0)
		await t.secs(3.0)
		t.ok("painting %s: and comes back" % q[0],absf(t.w().cam_z/t.w().zoom_want()-1.0) < .05 and t.w().focus == null,"%.2f" % t.w().cam_z)
		var s := feet(q[3])
		s += t.seen()
		t.ok("painting %s: pictures" % q[0],s == "",s)
func away_and_back(z: String, x: float) -> void:
	## far away for so long that the room is taken down, and in again through the dark
	var w: World = t.w()
	t.put(12000.0,-484.0)
	await t.secs(.5)
	if w.rooms.R.has(z) and w.rooms.R[z].st == 2:
		w.rooms.R[z].down.call()
		w.rooms.R[z].st = 0
	await t.secs(.4)
	await t.m.wipe(func(): t.p().place(Vector2(x,-4.0)))
	await t.calm(20.0)
func again() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4","read_stone_6","inn_up"]})
	t.quiet_world()
	t.look()
	for z in INSIDE:
		var n := []
		for i in 4:
			await away_and_back(z,(INSIDE[z][0]+INSIDE[z][1])*.5)
			var h: Set3 = Set3.ALL.get(z)
			var c := 0
			for q in t.w().get_children():
				if q is TextureRect:
					c += 1
			n.append(c)
			var s := feet(z)
			if not t.w().rooms.ready(z):
				s += " the room is not there"
			if h.held.is_empty() and ResourceLoader.exists("res://set/%s.res" % z) and not h.up:
				s += " the model is missing"
			if h.up and not h.tb.visible:
				s += " nobody sees the model"
			t.ok("%s comes back, %d" % [z,i+1],s == "",s)
		t.ok(z+": nothing piles up",n[3] <= n[0],str(n))
	# out again while it is still being put up
	var w: World = t.w()
	t.put(12000.0,-484.0)
	w.rooms.R.house.down.call()
	w.rooms.R.house.st = 0
	w.rooms.want("house")
	await t.title()
	await t.secs(1.0)
	t.ok("left while a room goes up",await evening(),t.stuck())
	var s: String = t.seen()
	t.ok("back again, pictures",s == "",s)
func levels() -> void:
	await evening({"flags":["letter_done","hide_on","hide_done","read_stone_1","read_stone_4"]})
	t.quiet_world()
	var q0 := int(G.cfg.quality)
	for z in [["house",27900.0,-4.0],["inn",31080.0,-474.0],["attic",42700.0,-4.0],["keep",60300.0,-4.0]]:
		await away_and_back(z[0],z[1])
		t.put(z[1],z[2])
		await t.secs(.4)
		t.look()
		var e := []
		for i in [0,5,1,4,2,3]:
			t.stick(1.0 if i%2 == 0 else -1.0,7)
			t.m.set_quality(i)
			await t.secs(.35)
			t.finger(7,Vector2.ZERO,false)
			await t.secs(.15)
			if not t.p().is_on_floor():
				e.append("level %d: in the air" % i)
			if Set3.ALL.has(z[0]) and Set3.ALL[z[0]].up and Set3.ALL[z[0]].ql_ != i:
				e.append("level %d: the room did not follow" % i)
		await t.calm(10.0)
		var s: String = t.stuck()
		if s != "":
			e.append(s)
		s = t.seen()
		if s != "":
			e.append(s)
		t.ok("all levels in "+z[0],e.is_empty(),", ".join(e))
	t.m.set_quality(q0)
