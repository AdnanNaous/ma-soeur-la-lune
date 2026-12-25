class_name Shots extends Node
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
		if ex == "gaze":
			m.world.gaze.ph = 2
			m.world.gaze.v = 1.0
		elif ex == "siege":
			m.world.siege("t",x-420,x+420,[["shade","crawler"]])
		elif ex == "strike":
			m.world.enemy(x+150,x-300,x+400,"shade")
		await w(N)
		if ex == "strike":
			m.world.pl.att_buf = .2
			await w(3)
		await snap("at_%s%s" % [q.replace(":","_"),ex])
	get_tree().quit()
