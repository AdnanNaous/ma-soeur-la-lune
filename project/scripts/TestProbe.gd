extends Node
## A place to look at one thing closely while hunting a fault.  --test=probe
var t
func pr(s: String) -> void:
	var p: Player = t.p()
	var w: World = t.w()
	print("PROBE ",s," at ",p.position.round()," v ",p.velocity.round()," floor ",p.is_on_floor()," st ",p.st," ",p.act.anim," busy ",t.m.busy," ctl ",p.ctl," cam ",w.cam_pos.round()," want ",w.cam_target().round()," uv ",w.to_uv(p.position)," ink ",snappedf(t.watch.ink_v(),.01)," blk ",snappedf(t.m.blkv,.01))
func run() -> void:
	await t.start(t.state("lake",{"cp":"village","items":["ribbon"],"flags":["crack","road_in"]}))
	t.quiet_world()
	var p: Player = t.p()
	p.place(Vector2(700,-4))
	t.stick(-1.0,7)
	t.finger(8,t.m.hud.B.jump.p,true)
	t.finger(9,t.m.hud.B.strike.p,true)
	await t.secs(1.4)
	for i in [7,8,9]:
		t.finger(i,t.down.get(i,Vector2.ZERO),false)
	await t.secs(.5)
	pr("held")
	for d in [1.0,-1.0]:
		var o: Vector2 = t.stick(d)
		await t.secs(.5)
		pr("push %s inp %s" % [d,p.inp])
		for i in p.get_slide_collision_count():
			var c := p.get_slide_collision(i)
			var o2 = c.get_collider()
			print("PROBE   hits ",o2," ",o2.get_class()," ",o2.position," n ",c.get_normal()," ",o2.get_script().resource_path if o2.get_script() else "")
		t.finger(7,o,false)
		await t.secs(.2)
	t.put(28400.0,-474.0)
	t.w().take_stairs(28850.0,28400.0,false)
	for i in 16:
		await t.secs(.1)
		pr("stairs")
	await t.calm()
	t.put(Road.CRACK+50.0)
	t.w().road.go_in()
	for i in 40:
		await t.secs(.1)
		if i == 7:
			t.stick(-1.0,7)
			t.finger(8,t.m.hud.B.jump.p,true)
			t.finger(9,t.m.hud.B.strike.p,true)
		if i == 21:
			for j in [7,8,9]:
				t.finger(j,t.down.get(j,Vector2.ZERO),false)
		pr("road")
