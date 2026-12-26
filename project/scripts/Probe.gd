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
func settings() -> void:
	## old settings files, and what becomes of them
	for q in [[{"quality":3.0,"auto":false,"cv":2.0,"hz":true},4,120],[{"quality":0.0,"cv":2.0,"hz":false},1,60],[{"quality":1.0,"cv":2.0},2,120],[{"quality":0.0},4,120],[{"quality":2.0,"auto":false},3,120],[{"quality":5.0,"cv":3.0,"fps":30.0,"auto":false},5,30],[{"quality":0.0,"cv":3.0,"fps":60.0,"auto":false},0,60]]:
		var cfg := {"quality":int(q[0].get("quality",0)),"fps":int(q[0].get("fps",60)),"auto":false,"cv":int(q[0].get("cv",1))}
		Q.migrate(q[0],cfg)
		print("SETTINGS ","OK  " if cfg.quality == q[1] and cfg.fps == q[2] and cfg.cv == 3 else "FAIL",q[0]," -> ",cfg)
	for q in [["Adreno (TM) 750",11.0,4],["Adreno (TM) 830",15.0,4],["Adreno (TM) 840",15.0,4],["Adreno (TM) 740",7.4,4],["Adreno (TM) 730",7.4,3],["Adreno (TM) 810",7.4,2],["Adreno (TM) 710",7.4,2],["Adreno (TM) 660",7.4,3],["Adreno (TM) 619",5.6,1],["Adreno (TM) 610",3.7,0],["Adreno (TM) 506",2.8,0],["Mali-G925-Immortalis MC12",15.0,4],["Mali-G715-Immortalis MC11",11.0,4],["Mali-G78",7.4,3],["Mali-G57 MC2",3.7,1],["Mali-G52",3.7,0],["Mali-T830",2.0,0],["Samsung Xclipse 940",11.0,4],["PowerVR Rogue GE8320",2.8,0],["PowerVR D-Series DXT-48-1536 MC1",11.0,3],["Something New",0.0,2]]:
		var l := Q.rate(q[0],q[1])
		print("SETTINGS ","OK  " if l == q[2] else "FAIL",q[0]," with ",q[1]," GB -> ",Q.NAMES[l])
	print("SETTINGS here: level ",G.cfg.quality," fps ",G.cfg.fps," auto ",G.cfg.auto," cv ",G.cfg.cv)
func go(m_) -> void:
	m = m_
	settings()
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
	if "--memory" in OS.get_cmdline_user_args():
		await memory(L)
		get_tree().quit()
		return
	if "--fill" in OS.get_cmdline_user_args():
		await fill(L)
		get_tree().quit()
		return
	if "--cpu" in OS.get_cmdline_user_args():
		for k in L:
			dress(k)
			await put(k)
			m.busy = false
			await cpu(k)
		get_tree().quit()
		return
	if "--cross" in OS.get_cmdline_user_args():
		await cross()
		get_tree().quit()
		return
	if "--levels" in OS.get_cmdline_user_args():
		await levels(L)
		get_tree().quit()
		return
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

## --probe=village,keep --levels : every pair of picture levels, while the game runs, in the menu, in a cutscene
func put(k: String) -> void:
	var W: World = m.world
	var p: Vector2 = PTS[k]
	if p.y == 0:
		p.y = W.gy(p.x)-4.0
	W.pl.inv = 9999
	W.pl.place(p)
	W.zone = ""
	W.set_zone(W.zone_at(p.x),true)
	W.snap_cam()
	await m.settle()
func light() -> Vector2:
	## how bright the whole picture is, and how much there is in it
	if DisplayServer.get_name() == "headless":
		return Vector2.ONE
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(48,22,Image.INTERPOLATE_TRILINEAR if im.has_mipmaps() else Image.INTERPOLATE_BILINEAR)
	var a := 0.0
	var b := 0.0
	for y in 22:
		for x in 48:
			var v := im.get_pixel(x,y).get_luminance()
			a += v
			b += v*v
	a /= 1056.0
	return Vector2(a,sqrt(maxf(0,b/1056.0-a*a)))
func go_to(i: int) -> void:
	if m.has_method("set_quality"):
		m.set_quality(i)
	else:
		G.cfg.quality = i
		m.resize()
func levels(L: Array) -> void:
	var n := 6 if m.has_method("set_quality") else 4
	for k in L:
		await put(k)
		m.busy = false
		var ref := {}
		var badn := 0
		for a in n:
			for b in n:
				if a == b:
					continue
				go_to(a)
				await w(2)
				go_to(b)
				await w(1)
				var q: Vector2 = await light()
				await w(2)
				var q2: Vector2 = await light()
				if not ref.has(b):
					ref[b] = q2
				var r: Vector2 = ref[b]
				var ok: bool = q.x > r.x*.45 and q2.x > r.x*.6 and q2.x < r.x*1.7 and q2.y > r.y*.5
				if not ok:
					badn += 1
					print("LEVEL BAD %s %d>%d first %s then %s, usual %s" % [k,a,b,q,q2,r])
		print("LEVEL %s pairs done, bad %d, light per level %s" % [k,badn,ref])
	if n == 4:
		return
	# in the menu: the picture behind it is new when it closes
	m.set_quality(1)
	await w(3)
	m.busy = false
	m.world.pl.ctl = true
	m.open_menu()
	await get_tree().create_timer(1.0,true,false,true).timeout
	await w(6)
	print("LEVEL menu: world off ",m.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED,"  max_fps ",Engine.max_fps)
	m.set_quality(5)
	await w(6)
	var s0: Vector2i = m.vp.size
	m.menu.close()
	await get_tree().create_timer(1.0,true,false,true).timeout
	await w(4)
	print("LEVEL menu closed: world on ",m.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS,"  size ",s0," light ",await light(),"  paused ",get_tree().paused,"  max_fps ",Engine.max_fps)
	# in a cutscene
	m.cine.play("memory1")
	await get_tree().create_timer(1.6,true,false,true).timeout
	for i in 6:
		m.set_quality(i)
		await w(2)
		print("LEVEL cutscene ",i," light ",await light())
	m.cine.skip = true
	await get_tree().create_timer(2.0,true,false,true).timeout
	print("LEVEL after it ",await light())
	# the setting is kept, and it is the hand's
	m.set_quality(5)
	var c = JSON.parse_string(FileAccess.get_file_as_string(G.CFG))
	print("LEVEL saved ",c.quality," auto ",c.auto," fps ",c.fps)
	# asleep and back
	var gt: float = G.d.time
	m.background(true)
	await w(5)
	print("LEVEL asleep: drawn ",m.vp.render_target_update_mode != SubViewport.UPDATE_DISABLED," paused ",get_tree().paused," scale ",Engine.time_scale," mute ",AudioServer.is_bus_mute(0))
	m.background(false)
	await w(8)
	print("LEVEL awake: menu ",m.paused," scale ",Engine.time_scale," mute ",AudioServer.is_bus_mute(0)," time jumped ",snappedf(G.d.time-gt,.01))

const WHITE := ["keep","castle","roof","lake"]
func dress(k: String) -> void:
	for f in [["woke",true],["attic",k != "attic"],["white",k in WHITE]]:
		if f[1]:
			G.d.flags[f[0]] = true
		else:
			G.d.flags.erase(f[0])
	m.world.pl.act.wear(G.outfit())
func mb(b: float) -> int:
	return roundi(b/1048576.0)
## --probe --memory: megabytes of pictures on every level in every place: what must be there, what is there after a while, the most at one time
func memory(L: Array) -> void:
	var lv := [0,1,2,3,4,5]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			lv = [int(a.substr(8))]
	var st: Stream = m.stream
	for q in lv:
		m.set_quality(q)
		await get_tree().create_timer(1.0,true,false,true).timeout
		st.peak = 0
		var row := ""
		for k in L:
			dress(k)
			m.busy = true
			var t := Time.get_ticks_msec()
			await put(k)
			t = Time.get_ticks_msec()-t
			await get_tree().create_timer(1.5,true,false,true).timeout
			await w(10)
			var nb := 0.0
			for p in st.need:
				nb += p.bytes
			var coats := 0
			var keeper := 0.0
			var big: Array = []
			for n in st.P:
				var p = st.P[n]
				if p and p.cut >= 0 and p.bytes > 0:
					if n in ["ch_margaux","ch_margaux_g","ch_margaux_w"]:
						coats += 1
					if n.begins_with("ch_keeper"):
						keeper += p.bytes
					big.append([p.bytes,n])
			big.sort_custom(func(a,b): return a[0] > b[0])
			print("MEMORY %-8s %-8s needs %4d  holds %4d  of %4d  most %4d MB  wait %4d ms  coats %d  keeper %3d MB  chip %4d MB  largest %s" % [Q.NAMES[q],k,mb(nb),mb(st.have),mb(st.limit()),mb(st.peak),t,coats,mb(keeper),mb(Stream.real())," ".join(big.slice(0,5).map(func(b): return "%s:%d" % [b[1],mb(b[0])]))])
			row += "%d/%d " % [mb(nb),mb(st.have)]
## --probe --cross: she runs from the first house to the ice, and every frame that takes too long is named
func cross() -> void:
	var W: World = m.world
	var st: Stream = m.stream
	dress("village")
	for e in W.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	W.enemies.clear()
	for f in ["gate","siege_street","siege_clearing","siege_graves","bells"]:
		G.d.flags[f] = true
	for z in [["out",500.0,16000.0],["crypt",20100.0,24500.0],["cistern",34100.0,38700.0],["castle",52100.0,54600.0]]:
		dress(z[0] if z[0] != "out" else "village")
		W.pl.inv = 9999
		m.busy = false
		W.pl.place(Vector2(z[1],W.gy(z[1])-4))
		W.zone = ""
		W.set_zone(W.zone_at(z[1]),true)
		await m.settle()
		W.pl.set_physics_process(false)
		var x: float = z[1]
		var r0 := st.reads
		var s0 := st.sync_
		var T: Array = []
		var slow: Array = []
		var late := 0
		var frames := 0
		var last_ := Time.get_ticks_usec()
		while x < z[2]:
			x += 560.0/60.0
			W.pl.position = Vector2(x,W.gy(x)-4.0)
			W.pl.pc = W.pl.position
			W.pl.pp = W.pl.position
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var d := (now-last_)/1000.0
			# at the pace of a real phone: a frame lasts at least a sixtieth of a second
			if d < 16.6:
				OS.delay_usec(int((16.6-d)*1000))
			last_ = Time.get_ticks_usec()
			T.append(d)
			frames += 1
			if d > 12.0:
				slow.append("%d:%.0fms" % [int(x),d])
			for q in st.around(W.cam_pos.x,1100.0):
				if q.cut < 0:
					late += 1
					break
		T.sort()
		W.pl.set_physics_process(true)
		print("CROSS %-8s %d frames, middle %.1f ms, 99 of 100 under %.1f, worst %.1f; %d pictures read, %d of them in the middle of a frame; %d frames with a picture missing in view; slow: %s" % [z[0],frames,T[T.size()/2],T[int(T.size()*.99)],T[-1],st.reads-r0,st.sync_-s0,late," ".join(slow.slice(0,14))])

## --probe=village,crypt --cpu: what the thinking of one frame costs, and which script it is (headless, so nothing is drawn)
func calm_ms(n := 60) -> float:
	var T: Array = []
	for i in n:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		T.append((Time.get_ticks_usec()-t)/1000.0)
	T.sort()
	return T[int(n*.25)]
func each(n: Node, out: Dictionary) -> void:
	if not n.can_process():
		return
	if (n.is_processing() or n.is_physics_processing()) and n != self:
		var sc: Script = n.get_script()
		var k: String = n.get_class() if sc == null else (sc.get_global_name() if sc.get_global_name() != &"" else sc.resource_path.get_file())
		if sc and k == "":
			for c in [World,Hunt,Deep,Road,Dread,Seek,Actor,Player,Keep,Cistern,Hud]:
				for q in c.get_script_constant_map():
					if c.get_script_constant_map()[q] == sc:
						k = q
			if k == "":
				k = "in "+str(n.get_path()).get_file()
		if not out.has(k):
			out[k] = []
		out[k].append(n)
	for c in n.get_children():
		each(c,out)
func cpu(k: String) -> void:
	await w(30)
	var all := await calm_ms()
	var g := {}
	each(get_tree().root,g)
	print("CPU %s: a frame %.2f ms, %d nodes think" % [k,all,g.values().reduce(func(a,b): return a+b.size(),0)])
	var R: Array = []
	for n in g:
		var st: Array = []
		for c in g[n]:
			st.append([c.is_processing(),c.is_physics_processing()])
			c.set_process(false)
			c.set_physics_process(false)
		var t := await calm_ms(40)
		for i in g[n].size():
			if is_instance_valid(g[n][i]):
				g[n][i].set_process(st[i][0])
				g[n][i].set_physics_process(st[i][1])
		R.append([all-t,n,g[n].size()])
	R.sort_custom(func(a,b): return a[0] > b[0])
	for q in R.slice(0,14):
		print("CPU    %.2f ms  %s x%d" % [q[0],q[1],q[2]])

## --probe=village,keep --fill [--level=3]: how often every pixel of the screen is painted, by which shader; every pass and its size; in a window also draw calls
func area(c: CanvasItem) -> float:
	## the part of the picture this thing covers, 1 = all of it. Meshes and polygons count with their box
	var r := Rect2()
	if c is Sprite2D:
		if c.texture == null:
			return 0.0
		r = c.get_rect()
	elif c is Control:
		r = Rect2(Vector2.ZERO,c.size)
	elif c is MeshInstance2D and c.mesh:
		var b: AABB = c.mesh.get_aabb()
		r = Rect2(b.position.x,b.position.y,b.size.x,b.size.y)
	elif c is Polygon2D and c.polygon.size() > 2:
		r = Rect2(c.polygon[0],Vector2.ZERO)
		for q in c.polygon:
			r = r.expand(q)
	else:
		return 0.0
	var W: World = m.world
	var t := c.get_global_transform()
	var o := PackedVector2Array([t*r.position,t*Vector2(r.end.x,r.position.y),t*r.end,t*Vector2(r.position.x,r.end.y)])
	var v := W.view/W.cam.zoom
	var a := W.cam.position-v*.5
	var sc := PackedVector2Array([a,a+Vector2(v.x,0),a+v,a+Vector2(0,v.y)])
	var s := 0.0
	for q in Geometry2D.intersect_polygons(o,sc):
		for i in q.size():
			var n: Vector2 = q[(i+1)%q.size()]
			s += q[i].x*n.y-n.x*q[i].y
	return absf(s)*.5/(v.x*v.y)
func paint(n: Node, out: Dictionary) -> void:
	if n is SubViewport:
		return
	if n is CanvasItem:
		if not n.visible or n.process_mode == Node.PROCESS_MODE_DISABLED:
			return
		if n.modulate.a > .003 and n.self_modulate.a > .003:
			var a := area(n)
			if a > .0005:
				var k := "plain "+n.get_class()
				if n.material is ShaderMaterial and n.material.shader:
					k = n.material.shader.resource_path.get_file().get_basename()
				elif n.material is CanvasItemMaterial and n.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
					k = "glow (add)"
				if not out.has(k):
					out[k] = [0,0.0]
				out[k][0] += 1
				out[k][1] += a
	for c in n.get_children():
		paint(c,out)
func passes_() -> Array:
	var L: Array = []
	for v in get_tree().root.find_children("*","SubViewport",true,false):
		if v.render_target_update_mode == SubViewport.UPDATE_ALWAYS or v.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE:
			L.append(v)
	return L
func fill(L: Array) -> void:
	var lv := [0,1,3,5]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			lv = [int(a.substr(8))]
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(2400,1080)      # the glass of a usual phone
		await w(3)
	for k in L:
		dress(k)
		await put(k)
		m.busy = false
		for q in lv:
			m.set_quality(q)
			await w(12 if DisplayServer.get_name() == "headless" else 4)
			var o := {}
			paint(m.world,o)
			var K: Array = o.keys()
			K.sort_custom(func(a,b): return o[a][1] > o[b][1])
			var all := 0.0
			for z in o:
				all += o[z][1]
			var row := ""
			for z in K.slice(0,9):
				row += "%s %.1f (%d)  " % [z,o[z][1],o[z][0]]
			var full: float = m.vp.size.x*m.vp.size.y
			print("FILL %-8s %-8s the world is painted %.1f times: %s" % [k,Q.NAMES[q],all,row])
			var px := 0.0
			var ps := ""
			var n3 := ""
			for v in passes_():
				var a: float = v.size.x*v.size.y
				px += a
				var nm := "?"
				for c in m.chain:
					if c.v == v:
						nm = c.n
				if v == m.vp:
					nm = "world"
				elif v == m.post_v:
					nm = "lens"
				elif not v.disable_3d:
					nm = "3D "+("back" if v.own_world_3d else "front")
				ps += "%s %dx%d%s  " % [nm,v.size.x,v.size.y," x%d" % [1,2,4,8][v.msaa_3d] if v.msaa_3d > 0 else ""]
				if DisplayServer.get_name() != "headless":
					var r: RID = v.get_viewport_rid()
					var g := func(ty,i): return RenderingServer.viewport_get_render_info(r,ty,i)
					if not v.disable_3d:
						n3 += "%s: %d draws, %d k triangles, for shadows %d draws, %d k;  " % [nm,g.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),g.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)/1000,g.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),g.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)/1000]
					elif v == m.vp:
						n3 += "world: %d draws;  " % g.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			print("PASS %-8s %-8s %d passes, %.2f worlds of pixels: %s %s" % [k,Q.NAMES[q],passes_().size(),px/full,ps,n3])
