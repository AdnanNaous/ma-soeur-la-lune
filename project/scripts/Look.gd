extends "res://scripts/Main.gd"
## private bench of the environment artist: stays open, reads commands from a file, takes pictures. Not part of the game
var cmdf := ""
var out := ""
var Zs: PackedStringArray = []
class LW extends World:
	var Z: PackedStringArray = []
	func on(z: String) -> bool:
		return Z.is_empty() or z in Z
	func build(prog: Callable) -> void:
		seed(7)
		air = Wind.new()
		air.w = self
		add_child(air)
		fxroot = Node2D.new()
		add_child(fxroot)
		prints = Prints.new()
		prints.w = self
		prints.z_index = -2
		add_child(prints)
		sky_setup()
		build_ground()
		if on("out"): build_back()
		if on("village"): build_village()
		if on("house"): build_houses()
		if on("wood"): build_wood()
		if on("chapel"): build_chapel()
		if on("crypt"): build_crypt()
		if on("attic"):
			attic = Attic.new(); attic.w = self; add_child(attic); attic.build()
		deep = Deep.new(); deep.w = self; add_child(deep)
		if on("deep"): deep.build()
		cist = Cistern.new(); cist.w = self
		if on("cistern"): cist.build()
		dread = Dread.new(); dread.w = self; add_child(dread); dread.process_mode = Node.PROCESS_MODE_DISABLED
		if Z.is_empty(): dread.build()
		if Z.is_empty():
			seek = Seek.new(); seek.w = self; add_child(seek); seek.build()
		if on("under"):
			road = Road.new(); road.w = self; add_child(road); road.build()
		if on("keep"):
			keep = Keep.new(); keep.w = self; add_child(keep); keep.build()
		add_child(cist)
		if on("lake"): build_lake()
		if Z.is_empty():
			build_horror()
			doorsteps()
		elif on("village"):
			build_physics()
		cast_shadows()
		air.bake()
		safe_ground()
		if on("out"): build_grass(); build_front()
		cam = Camera2D.new()
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cam.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
		add_child(cam)
		cam.make_current()
		follow = Node2D.new()
		follow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(follow)
		for k in [["fire",Vector2(0,-60),8],["leaf",Vector2(300,-760),9],["dust",Vector2(0,-240),9],["snow",Vector2(500,-820),12],["bokeh",Vector2(0,-120),45]]:
			var p := FX.gparts(k[0])
			p.position = k[1]
			p.z_index = k[2]
			p.local_coords = false
			p.emitting = false
			follow.add_child(p)
			pfx[k[0]] = p
		pl = Player.new()
		pl.w = self
		pl.position = CP.start
		add_child(pl)
		gaze = Hunt.Gaze.new()
		gaze.w = self
		add_child(gaze)
		contact(pl.act,84.0)
		pl.act.wear(G.outfit())
		await prog.call(1.0,"")
	func sky_setup() -> void:
		sky = ColorRect.new()
		sky.z_index = -100
		skym = FX.mat("sky")
		sky.material = skym
		sky.light_mask = 0
		add_child(sky)
		moon_g = FX.glow(Color(.95,.24,.16,.26), 900)
		moon_g.z_index = -99
		add_child(moon_g)
		moon_s = Sprite2D.new()
		moon_s.texture = FX.tex("moon")
		moon_s.material = FX.mat("moon")
		moon_s.z_index = -99
		moon_s.light_mask = 0
		add_child(moon_s)
func boot() -> void:
	medic = Medic.new()
	medic.m = self
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cmd="): cmdf = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--z=") and a.length() > 4: Zs = a.substr(4).split(",")
	G.bot = true
	G.d = G.fresh()
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.d.flags["flare"] = true
	black(0.0,.01)
	print("T load ",Time.get_ticks_msec())
	var LWx := LW.new()
	LWx.Z = Zs
	world = LWx
	world.view = lsize
	vp.add_child(world)
	await world.build(func(_p,_t): await get_tree().process_frame)
	print("T built ",Time.get_ticks_msec())
	world.pl.ctl = false
	for i in world.pl.get_children():
		pass
	playing = true
	busy = false
	hud.visible = false
	lens.clear()
	idle(true)
	print("READY")
	loop()
func idle(b: bool) -> void:
	Engine.max_fps = 8 if b else 0
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if b else SubViewport.UPDATE_ALWAYS
	world.process_mode = Node.PROCESS_MODE_DISABLED if b else Node.PROCESS_MODE_INHERIT
	for c in chain:
		c.v.render_target_update_mode = vp.render_target_update_mode
	post.visible = not b
	set_process(not b)
var mt := {}
func reload() -> void:
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader") and not f.ends_with(".gdshaderinc"):
			continue
		var p := "res://shaders/"+f
		var s := FileAccess.get_file_as_string(p)
		if mt.get(f,"") != "" and mt[f] != s:
			var r = load(p)
			r.code = s
			print("reloaded ",f)
		mt[f] = s
func loop() -> void:
	reload()
	while true:
		await get_tree().process_frame
		if not FileAccess.file_exists(cmdf):
			OS.delay_msec(150)
			continue
		var c := FileAccess.get_file_as_string(cmdf)
		DirAccess.remove_absolute(cmdf)
		idle(false)
		reload()
		for l in c.split("\n",false):
			await run(l.strip_edges())
		idle(true)
		print("DONE")
func run(l: String) -> void:
	var a := l.get_slice(" ",0)
	var b := l.substr(a.length()+1)
	match a:
		"go":
			var xy := b.split(":")
			var x := float(xy[0])
			var y: float = float(xy[1]) if xy.size() > 1 else world.gy(x)-4.0
			world.pl.ctl = false
			world.pl.inv = 9999
			world.pl.place(Vector2(x,y))
			world.zone = ""
			world.set_zone(world.zone_at(x),true)
			world.snap_cam()
			world.gobo_v = world.gobo_t
		"f":
			for i in int(b):
				await get_tree().process_frame
		"q":
			G.cfg.quality = int(b)
			resize()
		"ex":
			var e := Expression.new()
			if e.parse(b,["W","M","FX","RS"]) != OK:
				print("EX ",e.get_error_text())
			else:
				print("= ",e.execute([world,self,FX,RenderingServer],self))
		"gd":
			var s := GDScript.new()
			s.source_code = FileAccess.get_file_as_string(b)
			var er := s.reload()
			if er != OK:
				print("GD error ",er)
			else:
				await s.new().run(world,self)
		"snap":
			var t0 := Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out+"/"+b+".png")
			print("SNAP ",b," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",Time.get_ticks_msec()-t0,"ms")
		"quit":
			get_tree().quit()
