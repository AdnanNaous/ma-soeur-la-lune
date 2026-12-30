extends Node
static var pg := ""
## dev only: --at=x[:y],... saves frames to user://shots
var out := "user://shots/"
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out+n+".png")
	print("SHOT ",n," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," vram=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576)
func w(f: int, render_tail := 7) -> void:
	# nothing is drawn while time passes, only the last frames before the picture. Many times faster without a graphics card
	for i in f:
		RenderingServer.render_loop_enabled = f-i <= render_tail
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
func go(m) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
	var pts := []
	var N := 8
	var ex := ""
	var proof := "--second-stage-scene-proof" in OS.get_cmdline_user_args()
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--at="):
			pts.append_array(x.substr(5).split(","))
		elif x.begins_with("--frames="):
			N = int(x.substr(9))
		elif x.begins_with("--do="):
			ex = x.substr(5)
	RenderingServer.render_loop_enabled = false
	while not m.playing:
		await get_tree().process_frame
	print("PLAYING after ",Time.get_ticks_msec()," ms")
	# Startup is already checked by the game. Do not spend GL frames on disposable startup in the proof mode.
	await w(3,0 if proof else 7)
	# Let non-authored shader warm-up bursts expire naturally in both paired stills.
	if "--frame-pacing-visual-proof" in OS.get_cmdline_user_args():
		await w(240,0)
	G.d.items = ["lantern","ribbon","key","musicbox","brooch","feather"]
	G.d.flags["flare"] = true
	G.changed.emit()
	if ex == "stairs":
		for q in [[28600.0,28850.0,28400.0],[30400.0,30150.0,30600.0]]:
			m.busy = false
			m.world.pl.place(Vector2(q[0],-4))
			await w(20)
			await m.world.take_stairs(q[1],q[2],true)
			print("STAIRS up -> ",m.world.pl.position)
			await m.world.take_stairs(q[1],q[2],false)
			print("STAIRS down -> ",m.world.pl.position)
		get_tree().quit()
		return
	if ex.begins_with("blows"):
		# one picture of every blow at the moment it lands. The world runs at a fixed step while the camera is slow
		var W: World = m.world
		var ids: Array = Blade.MV.keys() if ex == "blows" else Array(ex.substr(6).split(","))
		var x := float(pts[0]) if pts.size() > 0 else 4400.0
		for id in ids:
			m.busy = false
			for e in W.enemies.duplicate():
				if is_instance_valid(e) and e.temp:
					e.queue_free()
			W.pl.ctl = true
			W.pl.inv = 9999
			W.pl.place(Vector2(x,W.gy(x)-(4.0 if not id in ["air","plunge"] else 170.0)))
			W.zone = ""
			W.set_zone(W.zone_at(x),true)
			W.snap_cam()
			W.pl.face = 1.0
			var kd: String = {"two":"crawler","launch":"shade","heavy":"listener","air":"crawler","thrust":"weeper","execute":"listener"}.get(id,"shade")
			var e = W.enemy(x+(96.0 if id != "plunge" else 24.0),x-300,x+400,kd)
			e.temp = true
			e.st = "chase"
			e.cd = 9.0
			e.hp = 9
			await w(3)
			W.pl.slammed = false
			W.pl.swing_now(id)
			Engine.time_scale = .10
			if id in ["riposte","execute"]:
				Blade.impact(W,e.position+Vector2(0,-110),Blade.MAT[kd],4.0,1.0,"heavy")
				e.v = 400.0
				e.toss(640.0)
			await w(N)
			await snap("at_blow_"+id)
			Engine.time_scale = 1.0
			FX.stop_t = 0.0
		get_tree().quit()
		return
	if ex == "medic":
		await medic_test(m)
		get_tree().quit()
		return
	if ex == "words":
		var wd = load("res://scripts/Words.gd").new()
		add_child(wd)
		await wd.go(m,self)
		get_tree().quit()
		return
	if ex == "touch":
		await touch_test(m)
		get_tree().quit()
		return
	if ex in ["walkers","seek"]:
		var W: World = m.world
		G.bot = false
		if ex == "walkers":
			W.pl.place(Vector2(6300,W.gy(6300)-4))
			W.zone = ""
			W.set_zone("wood",true)
			W.snap_cam()
			await w(2)
			W.dread.funeral()
			for c in W.get_children():
				if c is Dread.Walkers:
					c.t = 13.0
					c.a = 1.0
		else:
			G.set_flag("letter_done")
			G.set_flag("hide_on")
			G.d["hide_i"] = 2
			W.pl.place(Vector2(27960,-474))
			W.zone = ""
			W.set_zone("house",true)
			W.snap_cam()
			W.seek.dim = 1.0
		await w(N)
		await snap("at_"+ex)
		get_tree().quit()
		return
	if ex == "dread":
		var W: World = m.world
		G.bot = false
		W.pl.place(Vector2(Deep.S0+300.0,-4))
		W.zone = ""
		W.set_zone("spirit",true)
		W.snap_cam()
		for i in 2:
			W.dread.again()
			await get_tree().create_timer(3.4).timeout
			W.pl.place(Vector2(Deep.S0+300.0,-4))
			await w(3)
			await snap("at_dread_%d" % i)
		m.scare("weeper")
		await get_tree().create_timer(2.0).timeout
		await snap("at_dread_2")
		get_tree().quit()
		return
	if ex == "keeper":
		var W: World = m.world
		G.bot = false
		for f in ["chased","boss_seen"]:
			G.set_flag(f)
		W.pl.place(Vector2(13700,-484))
		W.zone = ""
		W.set_zone("lake",true)
		W.snap_cam()
		W.pl.inv = 9999
		var K: Keeper = W.keeper
		K.appear(Vector2(14150,-480))
		G.d["khp"] = 1
		m.hud.boss(true)
		K.fight()
		K.act.mat.set_shader_parameter("dissolve",0.0)
		K.cd = 99.0
		K.vt = .2
		K.lt = .1
		if "--nohud" in OS.get_cmdline_user_args():
			m.hud.modulate.a = 0.0
		await w(N)
		await snap("at_keeper_0")
		K.start("reach")
		await w(int(N*.5))
		await snap("at_keeper_1")
		W.pl.inv = 0
		W.pl.place(Vector2(K.position.x-260.0,-484))
		K.face = -1
		K.seize()
		await w(N)
		await snap("at_keeper_2")
		get_tree().quit()
		return
	if ex.begins_with("song:") or ex.begins_with("moves"):
		# --do=song:2:last:-.5,1.0,f1,f3  the rhythm moment of the second third, the numbers are beats of the phrase; --do=moves:sweep,slam
		await load("res://scripts/BossShots.gd").new().go(self,m,ex)
		get_tree().quit()
		return
	if ex == "last":
		m.world.last_fight()
		for i in 3:
			await w(N)
			await snap("at_last_%d" % i)
		get_tree().quit()
		return
	if ex == "wake":
		G.bot = false
		m.opening()
		for i in 5:
			await w(N)
			await snap("at_wake_%d" % i)
		get_tree().quit()
		return
	if ex.begins_with("pz:"):
		var z = load("res://scripts/PzShots.gd").new()
		add_child(z)
		await z.go(self,m,ex.substr(3),N)
		return
	if ex == "audit":
		audit(m.world)
		get_tree().quit()
		return
	if ex.begins_with("ui:"):
		# --do=ui:dlg_wake,menu_help,menu_bag,letter,roll,crt,last,title : one picture of each screen
		G.bot = false
		for k in ex.substr(3).split(","):
			var z: Array = k.split("_",true,1)
			if z[0] != "dlg":
				m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED   # the world behind stands still: pictures come faster
			if z[0] == "dlg":
				m.busy = true
				m.dlg.play(z[1])
				await w(12)
				for i in 2:
					m.dlg.typing = false
					m.dlg.tx.visible_characters = -1
					await w(N)
					await snap("ui_%s_%d" % [k,i])
					m.dlg.next_.emit()
					await w(6)
				m.dlg.live = false
			elif z[0] == "qte":
				m.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				m.qte_ui.start(3,"Tear free",30.0,m.world.pl.position,z[1])
				m.qte_ui.t = 12.0
				m.qte_ui.kind = {"any":"tap"}.get(z[1],m.qte_ui.kind)
				await w(N)
				await snap("ui_"+k)
				m.qte_ui.live = false
				Engine.time_scale = 1.0
				await w(3)
			elif z[0] == "menu":
				if z.size() > 1 and ":" in z[1]:
					pg = z[1].get_slice(":",1)
					z[1] = z[1].get_slice(":",0)
				m.menu = Menu.new()
				m.ui.add_child(m.menu)
				if pg != "":
					m.menu.part = pg
				m.menu.show_tab(z[1])
				await w(N)
				await snap("ui_"+k)
				m.menu.queue_free()
				await w(2)
			else:
				var e := Epilogue.new()
				m.cl(70).add_child(e)
				match k:
					"letter":
						e.letter()
						await w(4)
						e.sheet.t = 62.0
						e.sheet.a = 1.0
					"last":
						e.last()
						await w(2)
						e.t = 9.0
						e.pics.cur.a = 1.0
					"crt":
						e.credits()
						await w(2)
						e.pics.cur.a = 1.0
						e.y = 900.0
						await w(4)
						e.crt()
					_:
						e.credits()
						await w(2)
						e.pics.cur.a = 1.0
						e.y = 700.0
				await w(N if k != "crt" else 5)
				await snap("ui_"+k)
				e.get_parent().queue_free()
				await w(2)
		get_tree().quit()
		return
	if ex.begins_with("cine:"):
		# --do=cine:memory1 : one picture every --frames frames while the scene plays
		G.bot = false
		m.busy = true
		m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		m.cine.play(ex.substr(5))
		await get_tree().create_timer(1.0).timeout
		for i in 8:
			await w(N)
			await snap("at_cine_%s_%d" % [ex.substr(5),i])
		get_tree().quit()
		return
	for q in pts:
		# Render no disposable transition frames on software Mesa. Actual room/texture readiness is still required.
		if proof:
			RenderingServer.render_loop_enabled = false
			print("SCENE_BEGIN ",q)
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
		await m.arrive()          # the 3D room and its pictures
		if ex == "frame-pacing":
			if not await frame_pacing_walk(m,q,N):
				get_tree().quit(1)
				return
			continue
		if proof:
			var zone: String = m.world.zone_at(x)
			if not proof_ready(m,zone,x):
				proof_fail(q,"after_arrive",proof_state(m,zone,x))
				get_tree().quit(1)
				return
			# Advance exactly the same simulation time; the capture helper then
			# photographs that state, waiting only for real full-detail texture uploads.
			await w(N,0)
			if not await proof_snap(m,q,zone,x):
				get_tree().quit(1)
				return
			RenderingServer.render_loop_enabled = false
			continue
		if ex == "clean":
			m.hud.visible = false   # pictures for the front page
		if ex == "traces":   # late in the story, and with a flare in the Dark
			G.set_flag("wood_in")
			m.world.deep.reveal = 9.0
			for e in m.world.enemies.duplicate():
				e.queue_free()
			m.world.enemies.clear()
		if ex == "gaze":
			m.world.gaze.ph = 2
			m.world.gaze.v = 1.0
		elif ex == "siege":
			m.world.siege("t",x-420,x+420,[["shade","crawler"]])
		elif ex == "strike":
			m.world.enemy(x+150,x-300,x+400,"shade")
		if ex.begins_with("cost"):     # what one drawn frame costs on every picture level, and which part of it (cost:3 only that level)
			await cost(m,ex.substr(5))
			continue
		if ex == "go":     # she runs to the right by herself; a picture every few frames
			G.bot = false
			Input.action_press("right")
			for i in 5:
				await w(9 if i > 0 else 34)
				await snap("at_%s_go%d" % [q.replace(":","_"),i])
			Input.action_release("right")
			await w(5)
			await snap("at_%s_go5" % q.replace(":","_"))
			continue
		await w(N)
		if ex == "bench":
			await bench(m,q)
			continue
		if ex == "waves":        # rings in the air: a flare, a listening ear, a blow, each a few pictures later
			for z in ["flare","ear","blow"]:
				Water.clear()
				var p: Vector2 = m.world.pl.position+Vector2(150,-150)
				match z:
					"flare": m.world.flare_light(p,1.0); m.wave(p)
					"ear": Water.drop(p,.55,330.0,1.9,20.0)
					"blow": Blade.impact(m.world,p,"spirit",3.0,1.0,"three")
				for i in 3:
					await w(9)
					await snap("at_%s_%s%d" % [q.replace(":","_"),z,i])
				Water.clear()
				await w(40)
			continue
		if ex == "strike":
			m.world.pl.att_buf = .2
			await w(3)
		await snap("at_%s%s" % [q.replace(":","_"),ex])
	get_tree().quit()

## CI-only full-world visual proof. Keep every real readiness predicate and expose
## the exact failed one. The renderer may request an actor/texture on its first draw.
func proof_state(m, zone: String, x: float) -> Dictionary:
	var previous_wide: bool = m.stream.wide
	m.stream.wide = true
	var full_textures: bool = m.stream.ready_now()
	var share_: float = m.stream.share()
	var missing: Array[String] = []
	if not full_textures:
		for q in m.stream.need:
			if not m.stream.here(q):
				missing.append("%s cut=%d requested=%d" % [q.n,q.cut,m.stream.cut_of(q)])
		for q in m.stream.open_:
			if not m.stream.need.has(q) and q.pr >= 4.0 and not m.stream.here(q):
				missing.append("%s pending cut=%d requested=%d" % [q.n,q.cut,m.stream.cut_of(q)])
	m.stream.wide = previous_wide
	return {"playing":m.playing,"world_visible":m.world.visible,"arriving":m.arriving,
		"loader_live":m.loader.live,"menu_paused":m.paused,"zone":m.world.zone,"wanted_zone":zone,
		"room_ready":m.world.rooms.ready(zone),"textures_ready":full_textures,"texture_share":share_,
		"pending_bytes":m.stream.pending_read_bytes,"missing_count":missing.size(),"missing":missing.slice(0,20),
		"x":m.world.pl.position.x,"wanted_x":x,"quality":Q.n()}

func proof_issues(state: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	if not state.playing: bad.append("not_playing")
	if not state.world_visible: bad.append("world_hidden")
	if state.arriving: bad.append("arriving")
	if state.loader_live: bad.append("loader_live")
	if state.menu_paused: bad.append("menu_paused")
	if state.zone != state.wanted_zone: bad.append("wrong_zone")
	if not state.room_ready: bad.append("room_not_ready")
	if not state.textures_ready: bad.append("textures_not_ready")
	if absf(float(state.x)-float(state.wanted_x)) > 128.0: bad.append("wrong_location")
	var expected_quality := 2 if "--mobile-perf-test" in OS.get_cmdline_user_args() else (1 if "--lite-proof-low" in OS.get_cmdline_user_args() else 4)
	if state.quality != expected_quality: bad.append("wrong_quality")
	return bad

func proof_ready(m, zone: String, x: float) -> bool:
	return proof_issues(proof_state(m,zone,x)).is_empty()

func proof_fail(q: String, phase: String, state: Dictionary, reason := "") -> void:
	print("SCENE_PROOF_FAIL ",q," phase=",phase," reason=",reason," issues=",JSON.stringify(proof_issues(state))," state=",JSON.stringify(state))

func proof_texture_only(issues: Array[String]) -> bool:
	return issues.size() == 1 and issues[0] == "textures_not_ready"

## Only wait on texture residency. Every other failed predicate stays a hard failure.
func proof_wait_full(m, zone: String, x: float, deadline: int) -> Dictionary:
	var state := proof_state(m,zone,x)
	while proof_texture_only(proof_issues(state)) and Time.get_ticks_msec() < deadline and get_tree().paused:
		await get_tree().process_frame
		state = proof_state(m,zone,x)
	return state

## Real software-rendered frames may be expensive. Preserve a cumulative
## 45s residency-wait budget independently of drawing, never replenishing it.
## The overall real-wall deadline and outer per-chunk process timeout remain
## hard bounds. Readiness thresholds and every actual frame predicate stay strict.
func proof_wait_window(m, zone: String, x: float, wait_left: int, wall_deadline: int) -> Dictionary:
	var begin := Time.get_ticks_msec()
	var state := proof_state(m,zone,x)
	if proof_texture_only(proof_issues(state)) and wait_left > 0 and begin < wall_deadline:
		state = await proof_wait_full(m,zone,x,mini(begin+wait_left,wall_deadline))
	var elapsed := Time.get_ticks_msec()-begin
	return {"state":state,"elapsed_ms":elapsed,"left_ms":maxi(0,wait_left-elapsed),"expired":elapsed >= wait_left or Time.get_ticks_msec() >= wall_deadline}

## Diagnostics are editor-only and emitted only at wait boundaries. A completed
## worker is not equivalent to resident art; the latter is still required.
func proof_queue_snapshot(m) -> Dictionary:
	var stream = m.stream
	var active := []
	for pic in stream.jobs:
		var task: int = stream.jobs[pic]
		active.append({"name":pic.n,"worker_complete":WorkerThreadPool.is_task_completed(task),"stage":pic.st,"goal":pic.goal,"priority":pic.pr})
		if active.size() == 20:
			break
	stream.mx.lock()
	var completed: int = stream.done_.size()
	stream.mx.unlock()
	return {"active_limit20":active,"flying":stream.flying,"queued":stream.line.size(),"done_waiting_upload":completed,"read_count":stream.reads,"pending_bytes":stream.pending_read_bytes}

func proof_snap(m, q: String, zone: String, x: float) -> bool:
	if DisplayServer.get_name() == "headless":
		print("SCENE_PROOF_FAIL ",q," reason=headless")
		return false
	var state := proof_state(m,zone,x)
	var issues := proof_issues(state)
	if not issues.is_empty() and not proof_texture_only(issues):
		proof_fail(q,"before_capture",state)
		return false
	# This is a still photograph, after all eight fixed simulation frames.
	# Pause only the photographed state; the actual Stream child inherits Main's
	# PROCESS_MODE_ALWAYS and continues its real disk reads/uploads. Suspend Medic
	# only during the intentional snapshot pause so its normal unpause watchdog
	# does not change the snapshot. Restore every temporarily changed setting.
	var previous_pause := get_tree().paused
	var previous_scale := Engine.time_scale
	if previous_pause:
		proof_fail(q,"before_capture",state,"already_paused")
		return false
	var previous_medic: int = m.medic.process_mode
	var previous_wide: bool = m.stream.wide
	var previous_render := RenderingServer.render_loop_enabled
	var player_pos: Vector2 = m.world.pl.position
	var camera_pos: Vector2 = m.world.cam_pos
	m.medic.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = true
	Engine.time_scale = 0.0  # also stop scaled timers/FX while the real Stream continues
	m.stream.wide = true
	var wall_start := Time.get_ticks_msec()
	# CI run 52579616522 needed 102.773s of true Mesa drawing at x28040;
	# texture uploads themselves took 5ms. Permit 180s real wall time here,
	# without changing the separate 45s residency cap or the three real frames.
	var wall_deadline := wall_start+(240000 if "--lite-tail-preview-test" in OS.get_cmdline_user_args() else 180000)
	var wait_left := 45000
	var ok := false
	var reason := "strict_ready_deadline"
	var drawn_frames := 0
	for attempt in 3:
		RenderingServer.render_loop_enabled = false
		state = proof_state(m,zone,x)
		issues = proof_issues(state)
		if proof_texture_only(issues):
			print("SCENE_PROOF_WAIT ",q," attempt=",attempt+1," wait_left_ms=",wait_left," queue=",JSON.stringify(proof_queue_snapshot(m))," state=",JSON.stringify(state))
			var waited := await proof_wait_window(m,zone,x,wait_left,wall_deadline)
			state = waited.state
			wait_left = waited.left_ms
			print("SCENE_PROOF_WAIT_DONE ",q," elapsed_ms=",waited.elapsed_ms," wait_left_ms=",wait_left," queue=",JSON.stringify(proof_queue_snapshot(m)))
			if waited.expired:
				reason = "strict_wall_deadline" if Time.get_ticks_msec() >= wall_deadline else "strict_ready_deadline"
				break
		issues = proof_issues(state)
		if not get_tree().paused or Engine.time_scale > .001 or m.world.pl.position.distance_to(player_pos) > .01 or m.world.cam_pos.distance_to(camera_pos) > .01 or not m.stream.wide:
			reason = "snapshot_changed"
			break
		if not issues.is_empty() or Time.get_ticks_msec() >= wall_deadline:
			reason = "strict_wall_deadline" if Time.get_ticks_msec() >= wall_deadline else "strict_ready_deadline"
			break
		RenderingServer.render_loop_enabled = true
		drawn_frames = 0
		var draw_start := Time.get_ticks_msec()
		for frame in 3:
			await RenderingServer.frame_post_draw
			state = proof_state(m,zone,x)
			issues = proof_issues(state)
			if not issues.is_empty() or Time.get_ticks_msec() >= wall_deadline:
				break
			drawn_frames += 1
		print("SCENE_PROOF_DRAW_TIME ",q," elapsed_ms=",Time.get_ticks_msec()-draw_start," wall_elapsed_ms=",Time.get_ticks_msec()-wall_start," completed_frames=",drawn_frames)
		if Time.get_ticks_msec() >= wall_deadline:
			reason = "strict_wall_deadline"
			break
		if not get_tree().paused or Engine.time_scale > .001 or m.world.pl.position.distance_to(player_pos) > .01 or m.world.cam_pos.distance_to(camera_pos) > .01 or not m.stream.wide:
			reason = "snapshot_changed"
			break
		if drawn_frames == 3 and issues.is_empty():
			var image: Image = get_viewport().get_texture().get_image()
			var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if image == null or image.is_empty() or image.get_height() < 360 or image.get_width() < 640 or draws <= 0:
				reason = "invalid_frame draws=%d" % draws
				break
			var name := "at_"+q.replace(":","_")
			if image.save_png(out+name+".png") != OK:
				reason = "save_failed"
				break
			if Time.get_ticks_msec() >= wall_deadline:
				reason = "strict_wall_deadline"
				break
			print("SHOT ",name," draws=",draws," vram=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576)
			print("SCENE_PROOF ",name," zone=",zone," quality=",Q.n()," room=ready stream=ready width=",image.get_width()," height=",image.get_height()," draws=",draws)
			if "--mobile-perf-test" in OS.get_cmdline_user_args():
				print("MOBILE_VILLAGE_RENDER ",name," world_height=",m.vp.size.y," world_width=",m.vp.size.x)
				var intermediate: bool = m.post.material == m.blit
				var post_dims: Vector2i = m.post_v.size if intermediate else image.get_size()
				print("MOBILE_POST_RENDER ",name," intermediate=",intermediate," post_width=",post_dims.x," post_height=",post_dims.y," output_width=",image.get_width()," output_height=",image.get_height())
			ok = true
			break
		if not proof_texture_only(issues):
			reason = "non_texture_state_changed"
			break
		print("SCENE_PROOF_DRAW_RECHECK ",q," attempt=",attempt+1," state=",JSON.stringify(state))
	m.stream.wide = previous_wide
	get_tree().paused = previous_pause
	Engine.time_scale = previous_scale
	m.medic.process_mode = previous_medic
	RenderingServer.render_loop_enabled = previous_render
	if not ok:
		print("SCENE_PROOF_QUEUE_FINAL ",q," elapsed_ms=",Time.get_ticks_msec()-wall_start," wait_left_ms=",wait_left," queue=",JSON.stringify(proof_queue_snapshot(m)))
		proof_fail(q,"capture",state,reason)
	return ok

## --do=medic: break things on purpose and see whether the game lets go of them by itself
func medic_test(m) -> void:
	var W: World = m.world
	var P: Player = W.pl
	G.bot = false
	for t in W.trigs:
		t.done = true
	P.place(Vector2(700,W.gy(700)-4))
	W.zone = ""
	W.set_zone("village",true)
	await w(60)
	var M: Medic = m.medic
	P.inv = 99999
	for z in [["endless moment",func(): m.qte_ui.start(1,"Test",99.0,P.position)],["slow time",func(): Engine.time_scale = .2],["held scene",func(): m.busy = true; P.ctl = false],["no controls",func(): P.ctl = false],["dark screen",func(): m.dark(1.0,.1)],["frozen body",func(): P.set_state("hold")],["lost body",func(): P.position = Vector2(NAN,0)]]:
		M.fixed.clear()
		z[1].call()
		var t := 0.0
		while not z[0] in M.fixed and t < 20.0:
			await get_tree().create_timer(.25,true,false,true).timeout
			t += .25
		await w(20)
		say("repairs: "+z[0],z[0] in M.fixed and P.ctl and not m.busy and absf(Engine.time_scale-1.0) < .7,"%.1f s" % t)
		Engine.time_scale = 1.0
	G.save()
	G.d.pts = 7
	G.save()
	var f := FileAccess.open(G.SAVE,FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	say("a broken save comes back from its copy",G.load_save() and G.d.has("cp"))
	G.wipe_save()
	say("a wiped save stays wiped",not G.has_save())
## --do=touch: real fingers on the glass (headless is fine). Prints OK or FAIL for every control
func finger(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*p
	e.pressed = on
	Input.parse_input_event(e)
func slide(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*p
	e.relative = rel
	Input.parse_input_event(e)
func say(n: String, ok: bool, x = "") -> void:
	print("TOUCH ","OK   " if ok else "FAIL ",n,"  ",x)
func touch_test(m) -> void:
	var W: World = m.world
	var H: Hud = m.hud
	var P: Player = W.pl
	G.bot = false
	for t in W.trigs:
		t.done = true
	for e in W.enemies.duplicate():
		e.queue_free()
	W.enemies.clear()
	P.place(Vector2(700,W.gy(700)-4))
	W.zone = ""
	W.set_zone("village",true)
	W.snap_cam()
	W.near = {}
	await w(30)
	var s := H.size
	# the stick comes to the thumb, wherever it lands
	var o := Vector2(s.x*.30,s.y*.55)
	var x0 := P.position.x
	finger(0,o,true)
	await w(2)
	slide(0,o+Vector2(90,0),Vector2(90,0))
	await w(40)
	say("stick right, away from its place",P.position.x > x0+120,int(P.position.x-x0))
	slide(0,o+Vector2(-90,0),Vector2(-180,0))
	x0 = P.position.x
	await w(40)
	say("stick left",P.position.x < x0-120,int(P.position.x-x0))
	finger(0,o,false)
	await w(20)
	say("stick let go",absf(P.velocity.x) < 20,int(P.velocity.x))
	# every button, hit beside the picture and not in the middle (between two buttons the nearer one wins)
	var rim := Vector2(.3,1.35)
	finger(1,H.B.jump.p+rim*H.B.jump.r*.8,true)
	await w(6)
	say("jump",P.velocity.y < -100,int(P.velocity.y))
	finger(1,H.B.jump.p,false)
	await w(70)
	for k in ["strike"]:
		P.n_used = {}
		finger(1,H.B[k].p+Vector2(-1.1,.7)*H.B[k].r,true)
		await w(3)
		finger(1,H.B[k].p,false)
		await w(40)
		say("lantern tap",P.n_used.has("one"),P.n_used)
		P.n_used = {}
		finger(1,H.B[k].p,true)
		await w(80)
		finger(1,H.B[k].p,false)
		await w(40)
		say("lantern hold",P.n_used.has("heavy"),P.n_used)
		P.n_used = {}
		finger(0,o,true)
		await w(2)
		slide(0,o+Vector2(4,-95),Vector2(4,-95))
		await w(4)
		finger(1,H.B[k].p,true)
		await w(3)
		finger(1,H.B[k].p,false)
		await w(30)
		finger(0,o,false)
		say("lantern with stick up",P.n_used.has("launch"),P.n_used)
		await w(20)
		P.n_used = {}
		finger(0,o,true)
		await w(1)
		finger(2,H.B.jump.p,true)
		await w(12)
		slide(0,o+Vector2(3,95),Vector2(3,95))
		await w(3)
		finger(1,H.B[k].p,true)
		await w(3)
		finger(1,H.B[k].p,false)
		finger(2,H.B.jump.p,false)
		await w(60)
		finger(0,o,false)
		say("lantern falling",P.n_used.has("plunge"),P.n_used)
	var l0 := P.light
	finger(1,H.B.flare.p,true)
	await w(4)
	say("flare",P.light < l0-.1,P.light)
	finger(1,H.B.flare.p,false)
	await w(50)
	finger(1,H.B.dash.p,true)
	await w(4)
	say("moth step",P.st == "dash" or absf(P.velocity.x) > 600,P.st)
	finger(1,H.B.dash.p,false)
	await w(50)
	# the slow moment: tap, hold, swipe
	for z in ["tap","hold","left"]:
		m.qte_ui.start(1,"Test",3.0,P.position,z)
		await w(12)
		var q: QTE = m.qte_ui
		var r := [false]
		q.done.connect(func(ok): r[0] = ok,CONNECT_ONE_SHOT)
		finger(1,q.o+Vector2(60,40),true)
		await w(4)
		if z == "left":
			for i in 6:
				slide(1,q.o-Vector2(30*i,0),Vector2(-30,0))
				await w(1)
		elif z == "hold":
			await get_tree().create_timer(.8,true,false,true).timeout
		finger(1,q.o,false)
		await w(4)
		say("slow moment: "+z,r[0])
		if q.live:
			q.finish(false)
		await get_tree().create_timer(.7,true,false,true).timeout
	# the menu, and out again
	finger(1,H.B.menu.p,true)
	await w(2)
	finger(1,H.B.menu.p,false)
	await w(50)
	var open: bool = m.menu != null and is_instance_valid(m.menu)
	say("menu opens",open)
	if open:
		m.menu.show_tab("set")
		await w(50)
		var b: Control = m.menu.words["_x"]
		var c := InputEventMouseButton.new()
		c.button_index = MOUSE_BUTTON_LEFT
		c.position = get_viewport().get_screen_transform()*(b.global_position+Vector2(80,b.size.y*.5))
		c.global_position = c.position
		c.pressed = true
		Input.parse_input_event(c)
		await w(4)
		var c2 := c.duplicate()
		c2.pressed = false
		Input.parse_input_event(c2)
		await w(60)
		say("Continue closes it",m.menu == null or not is_instance_valid(m.menu))
	say("world runs at full speed",absf(Engine.time_scale-1.0) < .01 and not get_tree().paused,Engine.time_scale)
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
		var g = W.gy(c.position.x,y)
		if c.position.x < 17000.0 and c.z_index <= -12:
			g += W.yard_y(c.z_index)-24.0      # it stands on the ground that runs back behind the road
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
func drawn(n := 2) -> float:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec()-t)/1000.0/n
	RenderingServer.render_loop_enabled = false
	return ms
func cost(m, lv: String) -> void:
	var L: Array = [int(lv)] if lv != "" else [0,1,2,3,4,5]
	for q in L:
		m.set_quality(q)
		await w(4)
		var all: float = await drawn()
		print("COST level ",q," ",Q.NAMES[q]," all ",roundi(all)," ms  world ",m.vp.size)
		if lv == "":
			continue
		var W: World = m.world
		var groups := {}
		for c in W.get_children():
			if c is CanvasItem and c.visible:
				var k: String = c.get_class()
				if c is CanvasItem and c.material is ShaderMaterial and c.material.shader:
					k = "sh:"+str(c.material.shader.resource_path.get_file())
				groups[k] = groups.get(k,[])+[c]
		for lay in W.layers:
			if lay.n.visible:
				groups["plane %s f%.2f" % [str(lay.z),lay.f]] = groups.get("plane %s f%.2f" % [str(lay.z),lay.f],[])+[lay.n]
		for c in m.get_children():
			if c is CanvasLayer and c.visible:
				groups["layer %d" % c.layer] = [c]
		for k in groups:
			for c in groups[k]:
				c.visible = false
			var ms: float = await drawn(1)
			for c in groups[k]:
				c.visible = true
			if all-ms > all*.02:
				print("COST   without ",k," x",groups[k].size()," saves ",roundi(all-ms)," ms")

## Editor-only paired real-input traversal. Every measured sample is a real
## completed render, not the simulated fixed-FPS dt or a skipped render.
func frame_pacing_walk(m, q: String, count: int) -> bool:
	if not OS.has_feature("editor") or not FramePacing.mobile_policy() or count < 100 or count > 300 or DisplayServer.get_name() == "headless":
		push_error("frame pacing fixture requires 100..300 real editor renders")
		return false
	var W: World = m.world
	var zone: String = W.zone_at(W.pl.position.x)
	if zone != "village" or not W.rooms.ready(zone) or not m.stream.ready_now() or m.stream.wide or Q.n()!=2:
		push_error("frame pacing initial scene/readiness failed")
		return false
	G.bot = false
	m.busy = false
	W.pl.ctl = true
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var start_x := W.pl.position.x
	var start_draws := Engine.get_frames_drawn()
	var start_reads: int = m.stream.reads
	var start_hits: int = m.stream.hits
	var start_misses: int = m.stream.misses
	var start_sync: int = m.stream.sync_
	var start_upload_yields: int = m.stream.upload_budget_yields
	var start_eviction_yields: int = m.stream.eviction_budget_yields
	var start_sent_ms: float = m.stream.sent_ms
	m.stream.max_batch_upload_ms = 0.0
	var samples: Array[Dictionary] = []
	var last := Time.get_ticks_usec()
	Input.action_press("right")
	for i in count:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var readiness := -1.0
		if i % 10 == 0 or i == count-1:
			readiness = m.stream.share()
		samples.append({"ms":float(now-last)/1000.0,"x":W.pl.position.x,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"texture_share":readiness,"resident_bytes":m.stream.have,"pending_bytes":m.stream.pending_read_bytes})
		last = now
		if W.zone != zone or not W.visible or m.arriving or m.loader.live or m.paused or m.busy or not RenderingServer.render_loop_enabled:
			Input.action_release("right")
			push_error("frame pacing interrupted by scene/load/menu state")
			return false
	Input.action_release("right")
	var advance := W.pl.position.x-start_x
	var actual_draws := Engine.get_frames_drawn()-start_draws
	if advance < 80.0 or actual_draws < count-1:
		push_error("frame pacing requires movement and actual draws")
		return false
	var values := PackedFloat32Array()
	for row in samples:
		values.append(row.ms)
	var summary := FramePacing.percentiles(values)
	var report := {"point":q,"frame_count":count,"actual_draws":actual_draws,"quality":Q.n(),"world_size":[m.vp.size.x,m.vp.size.y],"post_size":[m.post_v.size.x,m.post_v.size.y],"start_x":start_x,"end_x":W.pl.position.x,"advance":advance,"zone":zone,"reference":not FramePacing.new_policy_enabled(),"metrics":summary,"reads":m.stream.reads-start_reads,"sync_reads":m.stream.sync_-start_sync,"hits":m.stream.hits-start_hits,"misses":m.stream.misses-start_misses,"upload_yields":m.stream.upload_budget_yields-start_upload_yields,"eviction_yields":m.stream.eviction_budget_yields-start_eviction_yields,"upload_ms":m.stream.sent_ms-start_sent_ms,"max_upload_batch_ms":m.stream.max_batch_upload_ms,"samples":samples}
	var file := FileAccess.open(out+"frame-pacing.json",FileAccess.WRITE)
	if not file:
		push_error("frame pacing evidence could not be written")
		return false
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("FRAME_PACING_WALK ",q," ","draws=",actual_draws," moved=",advance," median=",summary.median," p95=",summary.p95," p99=",summary.p99)
	RenderingServer.render_loop_enabled = false
	return true
