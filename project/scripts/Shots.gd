extends Node
## dev only: --at=x[:y],... saves frames to user://shots
var out := "user://shots/"
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out+n+".png")
	print("SHOT ",n," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," vram=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576)
func w(f: int) -> void:
	for i in f:
		await get_tree().process_frame
func go(m) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
	var pts := []
	var N := 8
	var ex := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--at="):
			pts.append_array(x.substr(5).split(","))
		elif x.begins_with("--frames="):
			N = int(x.substr(9))
		elif x.begins_with("--do="):
			ex = x.substr(5)
	while not m.playing:
		await get_tree().process_frame
	await w(3)
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.d.flags["flare"] = true
	G.changed.emit()
	if ex == "audit":
		audit(m.world)
		get_tree().quit()
		return
	if ex.begins_with("cine:"):
		# --do=cine:memory1 : one picture every --frames frames while the scene plays
		G.bot = false
		m.busy = true
		m.cine.play(ex.substr(5))
		await get_tree().create_timer(1.0).timeout
		for i in 6:
			await w(N)
			await snap("at_cine_%s_%d" % [ex.substr(5),i])
		get_tree().quit()
		return
	for q in pts:
		var xy: PackedStringArray = q.split(":")
		var x := float(xy[0])
		var y = float(xy[1]) if xy.size() > 1 else m.world.gy(x)-4.0
		m.busy = false
		m.world.pl.ctl = true
		m.world.pl.inv = 9999
		m.world.pl.place(Vector2(x,y))
		m.world.zone = ""
		m.world.set_zone(m.world.zone_at(x),true)
		m.world.snap_cam()
		if ex == "clean":
			m.hud.visible = false   # pictures for the front page
		if ex == "gaze":
			m.world.gaze.ph = 2
			m.world.gaze.v = 1.0
		elif ex == "siege":
			m.world.siege("t",x-420,x+420,[["shade","crawler"]])
		elif ex == "strike":
			m.world.enemy(x+150,x-300,x+400,"shade")
		await w(N)
		if ex == "bench":
			await bench(m,q)
			continue
		if ex == "strike":
			m.world.pl.att_buf = .2
			await w(3)
		await snap("at_%s%s" % [q.replace(":","_"),ex])
	get_tree().quit()

## --do=audit: every standing prop whose lowest pixel does not reach the ground under it
func audit(W: World) -> void:
	for c in W.get_children():
		if not (c is Sprite2D and c.texture is CanvasTexture):
			continue
		var n: String = c.texture.diffuse_texture.resource_path.get_file().get_basename()
		var q: Dictionary = W.meta(n)
		if not q.has("fb"):
			continue
		var held := false
		for h in W.hangs:
			held = held or h[0] == c
		var y: float = c.position.y+float(q.fb)*absf(c.scale.y)
		var g := W.gy(c.position.x,y)
		if not held and y < g-12.0:
			print("AUDIT %s x=%d foot is %d above the ground (y=%d, z=%d)" % [n,c.position.x,int(g-y),y,c.z_index])

## --do=bench: average frame time here, then again with one group hidden at a time, to see what a picture costs
func ms(n := 4) -> float:
	await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
	return (Time.get_ticks_usec()-t)/1000.0/n
func bench(m, q: String) -> void:
	var W: World = m.world
	W.process_mode = Node.PROCESS_MODE_DISABLED
	var all := await ms()
	print("BENCH ",q," all ",int(all))
	var g := {"fog":W.fogs,"foreground":W.layers.filter(func(l): return l.n.z_index >= 30).map(func(l): return l.n),"backdrop":W.layers.filter(func(l): return l.n.z_index < 0).map(func(l): return l.n),
		"near blur plane":W.layers.filter(func(l): return l.f > 1.6).map(func(l): return l.n),"weeds plane":W.layers.filter(func(l): return absf(l.f-1.1) < .01).map(func(l): return l.n),
		"shafts":W.get_children().filter(func(c): return c is ColorRect and c.material is ShaderMaterial and c.material.shader.resource_path.ends_with("shaft.gdshader")),
		"lights":W.find_children("*","PointLight2D",true,false),"ground+grass":W.get_children().filter(func(c): return c is MeshInstance2D),"hud":[m.hud],"world":[W]}
	for k in g:
		var on: Array = g[k].filter(func(n): return n.visible)
		for n in on:
			n.visible = false
		print("BENCH   without ",k," saves ",int(all-(await ms())))
		for n in on:
			n.visible = true
	W.process_mode = Node.PROCESS_MODE_INHERIT
