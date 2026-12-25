extends Node
## dev only (--probe[=x,x:y,...]): what the game costs. Prints time, memory, nodes and draw calls while it loads and in every area
var m
var t0 := 0
var last := ""
var worst := 0.0
var on := true
const PTS := {"attic":Vector2(42700,-4),"village":Vector2(900,0),"house":Vector2(28040,-4),"inn":Vector2(31300,-4),"crypt":Vector2(21400,-4),"under":Vector2(70300,-4),"cistern":Vector2(36200,-4),"wood":Vector2(4500,0),"chapel":Vector2(7430,0),"spirit":Vector2(46300,-4),"keep":Vector2(60900,-4),"castle":Vector2(53200,-4),"roof":Vector2(56300,-1466),"lake":Vector2(12000,-484)}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func stat(n: String) -> void:
	var tm := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0
	print("PROBE %-22s t=%6.2f static=%4d MB  tex=%4d MB  nodes=%5d  objects=%6d  res=%5d  draws=%4d  %s" % [n,(Time.get_ticks_msec()-t0)/1000.0,OS.get_static_memory_usage()/1048576,tm,Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),""])
func _process(dt: float) -> void:
	worst = maxf(worst,dt)
	if on and m.lscreen and is_instance_valid(m.lscreen) and m.lscreen.msg != last:
		last = m.lscreen.msg
		stat("> "+last)
func w(f: int) -> void:
	for i in f:
		await get_tree().process_frame
func go(m_) -> void:
	m = m_
	t0 = Time.get_ticks_msec()
	stat("boot")
	while not m.playing:
		await get_tree().process_frame
	await w(3)
	on = false
	stat("playing")
	var L: Array = PTS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			L = Array(a.substr(8).split(","))
	var W: World = m.world
	for t in W.trigs:
		t.done = true
	for k in L:
		var p: Vector2 = PTS[k]
		if p.y == 0:
			p.y = W.gy(p.x)-4.0
		var a := Time.get_ticks_msec()
		W.pl.inv = 9999
		m.busy = true
		W.pl.place(p)
		W.zone = ""
		W.set_zone(W.zone_at(p.x),true)
		W.snap_cam()
		await m.settle()
		var b := Time.get_ticks_msec()
		await w(20)
		stat("%s (%d ms)" % [k,b-a])
	get_tree().quit()
