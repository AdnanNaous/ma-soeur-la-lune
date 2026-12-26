extends "res://scripts/Main.gd"
## private bench of the environment artist: stays open, reads commands from a file, takes pictures. Not part of the game
var cmdf := ""
var out := ""
func boot() -> void:
	medic = Medic.new()
	medic.m = self
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cmd="): cmdf = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
	G.bot = true
	G.d = G.fresh()
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.d.flags["flare"] = true
	lscreen = Loading.new()
	ui.add_child(lscreen)
	RenderingServer.render_loop_enabled = false
	await load_world()
	lscreen.queue_free()
	hide_world(false)
	lens.clear()
	lens.frost_on = false
	begin()
	world.pl.ctl = false
	hud.modulate.a = 0.0
	black(0.0,.01)
	for e in world.trigs:
		e["done"] = true
	idle(true)
	print("T built ",Time.get_ticks_msec())
	print("READY")
	loop()
func idle(b: bool) -> void:
	RenderingServer.render_loop_enabled = not b
	world.process_mode = Node.PROCESS_MODE_DISABLED if b else Node.PROCESS_MODE_INHERIT
var mt := {}
func reload() -> void:
	var inc := false
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader") and not f.ends_with(".gdshaderinc"):
			continue
		var p := "res://shaders/"+f
		var s := FileAccess.get_file_as_string(p)
		if mt.get(f,"") != "" and mt[f] != s:
			var r = load(p)
			if r is Shader:
				r.set_meta("src",s)
				r.code = s
				Q.dress(r)
			else:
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
		reload()
		world.process_mode = Node.PROCESS_MODE_INHERIT
		for l in c.split("\n",false):
			await run(l.strip_edges())
		idle(true)
		print("DONE")
func fr(n: int, draw := true) -> void:
	RenderingServer.render_loop_enabled = draw
	for i in n:
		await get_tree().process_frame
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
			await world.rooms.want(world.zone_at(x))
			world.snap_cam()
			world.gobo_v = world.gobo_t
			stream.wide = true
			stream.at(world.cam_pos.x,true)
			var t0 := Time.get_ticks_msec()
			while stream.share() < .9999 and Time.get_ticks_msec()-t0 < 30000:
				await fr(1,false)
			await fr(24,false)
		"f":
			await fr(int(b))
		"n":
			await fr(int(b),false)
		"run":     # she runs: direction, frames
			world.pl.ctl = true
			Input.action_press(b.get_slice(" ",0))
			await fr(int(b.get_slice(" ",1)),false)
		"halt":
			for k in ["left","right","jump"]:
				Input.action_release(k)
			world.pl.ctl = false
		"q":
			set_quality(int(b))
		"audit":
			audit()
		"cost":
			await cost(int(b))
		"ex":
			var e := Expression.new()
			if e.parse(b,["W","M","FX","RS"]) != OK:
				print("EX ",e.get_error_text())
			else:
				print("= ",e.execute([world,self,FX,RenderingServer],self))
		"snap":
			var t0 := Time.get_ticks_msec()
			await fr(1)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out+"/"+b+".png")
			print("SNAP ",b," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",Time.get_ticks_msec()-t0,"ms")
			RenderingServer.render_loop_enabled = false
		"quit":
			get_tree().quit()
func cpu() -> int:
	## processor time this process has used, in ms: does not care how busy the machine is
	var s := FileAccess.open("/proc/self/stat",FileAccess.READ).get_line().split(" ")
	return (int(s[13])+int(s[14]))*10
func drawn(n := 2) -> float:
	await fr(1)
	await RenderingServer.frame_post_draw
	var t := cpu()
	for i in n:
		await fr(1)
		await RenderingServer.frame_post_draw
	var r := float(cpu()-t)/n
	RenderingServer.render_loop_enabled = false
	return r
func cost(q: int) -> void:
	set_quality(q)
	await fr(2)
	var all := await drawn(3)
	print("COST level ",q," all ",roundi(all)," ms cpu  world ",vp.size)
	var G_ := {}
	var walk := func(n: Node, me: Callable) -> void:
		for c in n.get_children():
			if c is CanvasItem and c.visible:
				var k := ""
				if c.material is ShaderMaterial and c.material.shader:
					k = "sh:"+str(c.material.shader.resource_path.get_file())
				elif c is GPUParticles2D or c is CPUParticles2D:
					k = "particles"
				elif c is PointLight2D:
					k = "lights"
				if k != "":
					G_[k] = G_.get(k,[])+[c]
				if k != "lights" or true:
					me.call(c,me)
	walk.call(world,walk)
	for lay in world.layers:
		if lay.n.visible:
			var k := "plane %s f%.2f" % [str(lay.z),lay.f]
			G_[k] = G_.get(k,[])+[lay.n]
	for c in get_children():
		if c is CanvasLayer and c.visible:
			G_["layer %d" % c.layer] = [c]
	var R := []
	for k in G_:
		for c in G_[k]:
			c.visible = false
		var ms := await drawn(1)
		for c in G_[k]:
			c.visible = true
		R.append([all-ms,k,G_[k].size()])
	R.sort_custom(func(x,y): return x[0] > y[0])
	for r in R:
		if r[0] > all*.015:
			print("COST   ",r[1]," x",r[2]," saves ",roundi(r[0])," ms")

func audit() -> void:
	## every picture of a thing, wherever it hangs in the tree: does its lowest pixel reach the ground, or a plank, or what it hangs from?
	var P := []
	for c in world.get_children():
		if c is World.Plat:
			P.append(c)
	var L := [world]
	while not L.is_empty():
		var n: Node = L.pop_back()
		for c in n.get_children():
			L.append(c)
			if not (c is Sprite2D and c.texture is CanvasTexture) or n in world.layers.map(func(q): return q.n):
				continue
			var t = c.texture.diffuse_texture
			var nm := ""
			for k in FX.tex_cache:
				if FX.tex_cache[k] == t:
					nm = k
			if nm == "" or not world.meta(nm).has("fb") or nm in Land.HANGS:
				continue
			var m: Dictionary = world.meta(nm)
			var g: Transform2D = c.global_transform
			var y: float = g.origin.y+float(m.fb)*absf(g.get_scale().y)
			var x: float = g.origin.x
			var best: float = world.gy(x,y)-y
			for p in P:
				if absf(p.position.x-x) < p.hw+20.0 and absf(p.position.y-y) < absf(best):
					best = p.position.y-y
			if best > 12.0:
				print("= AUDIT ",nm," x=",int(x)," y=",int(y)," foot is ",int(best)," above ground, z=",c.z_index," in ",n.name if n != world else "world")
