class_name Shots extends Node
## dev only: drives the game and saves frames
var list := []
var out := "/home/claude/work/shots/"
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	i.save_png(out+n+".png")
func w(f: int) -> void:
	for i in f:
		await get_tree().process_frame
func go(m) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
	var a := OS.get_cmdline_user_args()
	var pts := []
	for x in a:
		if x.begins_with("--at="):
			for q in x.substr(5).split(","):
				pts.append(q)
	while not m.playing:
		await get_tree().process_frame
	await w(20)
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.d.flags["flare"] = true
	G.changed.emit()
	m.world.pl.inv = 9999
	for q in pts:
		var xy: PackedStringArray = q.split(":")
		var x := float(xy[0])
		var y = float(xy[1]) if xy.size() > 1 else m.world.gy(x)-4.0
		m.busy = false
		m.world.pl.ctl = true
		m.world.pl.place(Vector2(x,y))
		m.world.zone = ""
		m.world.set_zone(m.world.zone_at(x),true)
		await w(26)
		await snap("at_%s" % q.replace(":","_"))
	get_tree().quit()
