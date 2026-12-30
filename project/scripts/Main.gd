extends Node
## Boot, render pipeline (world -> bloom -> god rays -> grade), title, streamed loading with shader warm-up, game flow.
var vp: SubViewport
var chain: Array = []
var post: ColorRect
var pm: ShaderMaterial
var lsize := Vector2(1920,1080)
var world: World
var title: Stage
var hud: Hud
var dlg: Dlg
var post_v: SubViewport      # for small phones: the lens is worked out here and only laid on the screen (Q "lens")
var post_r: ColorRect
var blit: ShaderMaterial
var lens: Lens
var qte_ui: QTE
var cine: Cine
var menu: Menu
var loader: Loader          # the scene between two places: open(place, progress), close()
var ui: CanvasLayer
var top: CanvasLayer
var playing := false
var busy := false
var paused := false
var tilt := Vector2.ZERO
var memv := 0.0
var memt := 0.0
var wv := 0.0
var hurtv := 0.0
var darkv := 0.0
var darkt := 0.0
var darks := .2
var blk: ColorRect
var blkt := 1.0
var blks := .5
var blkv := 1.0
var ink: ColorRect
var inkv := 0.0
var skip_btn: UI.Btn
var f_it: Font
var tscreen: Control
var lscreen: Loading
var scarei: TextureRect
var warm: Node
var stream: Stream
var updates: UpdateCheck
var hd_backgrounds: HDBackgroundRuntime
var title_update_poll := false
var update_notice_version := ""
## the loading scene between two places. Main asks it to open("crypt",progress) and close(); without one the dark does the work
func _ready() -> void:
	G.main = self
	G.language_changed.connect(_language_changed)
	updates = UpdateCheck.new()
	add_child(updates)
	hd_backgrounds = HDBackgroundRuntime.new()
	add_child(hd_backgrounds)
	stream = Stream.new()
	add_child(stream)
	cool = Cool.new()
	cool.m = self
	add_child(cool)
	UI.setup()
	f_it = UI.fi
	get_tree().quit_on_go_back = false
	Input.use_accumulated_input = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	vp.size_2d_override_stretch = true
	vp.handle_input_locally = false
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	vp.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vp)
	# name, divisor, source, params
	for q in [["d1",4,"w",{"thr":.50}],["b1",4,"d1",{"dir":Vector2(1,0)}],["b1v",4,"b1",{"dir":Vector2(0,1)}],["d2",12,"b1v",{}],["b2",12,"d2",{"dir":Vector2(1,0)}],["b2v",12,"b2",{"dir":Vector2(0,1)}],["ray",4,"d1",{"rays":true}],["g1",6,"w",{}],["g2",12,"g1",{"dir":Vector2(1,0)}],["g2v",12,"g2",{"dir":Vector2(0,1)}]]:
		var v := SubViewport.new()
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.disable_3d = true
		v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		add_child(v)
		var r := ColorRect.new()
		var src: SubViewport = vp if q[2] == "w" else find_c(q[2]).v
		var mt := FX.mat("rays" if q[3].has("rays") else "down")
		mt.set_shader_parameter("src",src.get_texture())
		for k in q[3]:
			if k != "rays":
				mt.set_shader_parameter(k,q[3][k])
		r.material = mt
		v.add_child(r)
		chain.append({"n":q[0],"v":v,"r":r,"m":mt,"d":q[1],"s":src})
	var c0 := cl(0)
	post = ColorRect.new()
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	pm = FX.mat("post",{"world":vp.get_texture(),"b1":find_c("b1v").v.get_texture(),"b2":find_c("b2v").v.get_texture(),"rays":find_c("ray").v.get_texture()})
	post.material = pm
	c0.add_child(post)
	post_v = SubViewport.new()
	post_v.disable_3d = true
	post_v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(post_v)
	post_r = ColorRect.new()
	post_v.add_child(post_r)
	blit = FX.mat("blit",{"src":post_v.get_texture()})
	lens = Lens.new()
	cl(5).add_child(lens)
	hud = Hud.new()
	hud.m = self
	cl(10).add_child(hud)
	qte_ui = QTE.new()
	cl(12).add_child(qte_ui)
	top = cl(18)
	scarei = TextureRect.new()
	scarei.set_anchors_preset(Control.PRESET_FULL_RECT)
	scarei.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scarei.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scarei.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scarei.visible = false
	top.add_child(scarei)
	blk = ColorRect.new()
	blk.color = Color(.004,.005,.010)
	blk.set_anchors_preset(Control.PRESET_FULL_RECT)
	blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl(16).add_child(blk)
	dlg = Dlg.new()
	cl(20).add_child(dlg)
	ui = cl(30)
	ink = ColorRect.new()
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.material = FX.mat("ink")
	ink.visible = false
	cl(60).add_child(ink)
	skip_btn = UI.Btn.new("Skip","",30)
	skip_btn.f = UI.fi
	skip_btn.size = Vector2(150,68)
	skip_btn.visible = false
	skip_btn.modulate.a = .75
	skip_btn.tapped.connect(func(): cine.skip = true)
	cl(25).add_child(skip_btn)
	cine = Cine.new()
	cine.m = self
	add_child(cine)
	loader = Loader.new()
	loader.m = self
	cl(55).add_child(loader)
	get_viewport().size_changed.connect(resize)
	resize()
	UI.apply()
	boot()
func cl(n: int) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = n
	add_child(c)
	return c
func find_c(n: String) -> Dictionary:
	for q in chain:
		if q.n == n:
			return q
	return {}
func blur_tex() -> Texture2D:
	return find_c("g2v").v.get_texture()
func resize() -> void:
	lsize = get_viewport().get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	var k: float = maxf(.4,win.y/lsize.y)
	var s := minf(k*float(Q.v("over")),float(Q.v("lines"))/1080.0)*float(G.cfg.sharp)*cool_k
	var mobile_render := OS.has_feature("mobile") or (OS.has_feature("editor") and "--mobile-perf-test" in OS.get_cmdline_user_args())
	s = TransitionBudget.medium_world_scale(mobile_render,Q.n(),lsize.y,s)
	if OS.has_feature("mobile") and cool != null:
		s *= cool.village_scale()
	if OS.has_feature("windows") and not OS.has_feature("mobile"):
		s = DesktopQuality.bound_world_scale(s,lsize)
	vp.size_2d_override = Vector2i(lsize)
	vp.size = Vector2i((lsize*s).max(Vector2(32,32)))
	# the glow is worked out on small pictures of a fixed height, so it is equally wide at every level
	for c in chain:
		var h: float = (float(Q.v("glow_h")) if c.n != "g1" and not c.n.begins_with("g2") else 270.0)*4.0/c.d
		c.v.size = Vector2i((Vector2(lsize.x/lsize.y,1.0)*minf(h,lsize.y*s)).max(Vector2(16,16)))
		c.r.size = Vector2(c.v.size)
		var step = 1.0 if c.m.get_shader_parameter("dir") == null or c.m.get_shader_parameter("dir") == Vector2.ZERO else c.v.size.y/(270.0*4.0/c.d)
		c.m.set_shader_parameter("px",Vector2.ONE/Vector2(c.s.size)*step)
	# Existing render-to-texture path for the final grade, not a new shader.
	# The test-only editor switch reproduces the original direct native pass.
	var post_height := float(Q.v("lens"))
	var native_reference := OS.has_feature("editor") and "--mobile-native-post-reference" in OS.get_cmdline_user_args()
	if not native_reference:
		post_height = TransitionBudget.mobile_post_height(mobile_render,Q.n(),post_height)
	var small: bool = win.y > post_height*1.05
	post_v.size = Vector2i((Vector2(lsize.x/lsize.y,1.0)*post_height).max(Vector2(32,32))) if small else Vector2i(16,16)
	post_r.size = Vector2(post_v.size)
	post_r.material = pm if small else null
	post.material = blit if small else pm
	pace()
	wake()
	RenderingServer.global_shader_parameter_set("lq",float(Q.n()))
	pm.set_shader_parameter("asp",lsize.x/lsize.y)
	pm.set_shader_parameter("crt",1.0 if G.cfg.crt else 0.0)
	(ink.material as ShaderMaterial).set_shader_parameter("asp",lsize.x/lsize.y)
	if world:
		world.view = lsize
		world.quality()
		if world.pl and world.zone != "":      # folded or turned: the lens stands right at once
			world.cam_z = world.zoom_want()
			world.z_v = 0.0
	if title:
		title.view = lsize
		title.quality()
	if cine and cine.st:
		cine.st.view = lsize
	if hud:
		hud.layout()
		skip_btn.position = Vector2(lsize.x-hud.sf.z-170,hud.sf.y+8)
## the player has chosen: from now on nobody else touches it
func set_quality(i: int) -> void:
	G.cfg.quality = clampi(i,0,Q.NAMES.size()-1)
	G.cfg.auto = false
	G.cfg.cool = false         # whoever chooses by hand gets what they chose; "Keep it cool" can be switched on again
	Q.ease = 0
	cool.fresh_start()
	G.save_cfg()
	level()
func level() -> void:
	for k in FX.tex_cache:
		if k.begins_with("s_"):
			Q.dress(FX.tex_cache[k])
	stream.again()
	resize()
func set_fps(n: int) -> void:
	# Clear the temporary thermal reduction, but keep the player's saved quality and cooling preference.
	var restore_level := Q.ease != 0
	var restore_scale := not is_equal_approx(cool_k, 1.0) or cool.village_rung != 0
	G.cfg.fps = n
	Q.ease = 0
	cool.fresh_start()
	G.save_cfg()
	Q.screen(cool.fps())
	if restore_level:
		level()
	elif restore_scale:
		resize()
	else:
		pace()
func pace() -> void:
	if away:
		Engine.max_fps = 4
	elif under_menu():
		Engine.max_fps = 30
	else:
		Q.pace(cool.fps())
func boot() -> void:
	medic = Medic.new()
	medic.m = self
	add_child(medic)
	Gauge.begin(self)      # only when somebody has switched measuring on
	if OS.has_feature("editor"):
		if "--pilot" in OS.get_cmdline_user_args():
			var pi = load("res://scripts/Pilot.gd").new()
			add_child(pi)
			pi.go(self)
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--wrong="):
				var wr = load("res://scripts/Wrong.gd").new()
				add_child(wr)
				wr.go(self)
			if x.begins_with("--probe"):
				var pr = load("res://scripts/Probe.gd").new()
				add_child(pr)
				pr.go(self)
			if x.begins_with("--trick="):
				var tk = load("res://scripts/Tricks.gd").new()
				add_child(tk)
				tk.go(self)
			if x == "--play":
				var pb = load("res://scripts/Play.gd").new()
				add_child(pb)
				pb.go(self)
			if x.begins_with("--test=") or x == "--watch":
				var te = load("res://scripts/%s.gd" % ("TestWatch" if x == "--watch" else "Test")).new()
				add_child(te)
				te.go(self)
			if x.begins_with("--ui="):
				var us = load("res://scripts/UiShots.gd").new()
				add_child(us)
				us.go(self)
			if x.begins_with("--at="):
				var sh = load("res://scripts/Shots.gd").new()
				add_child(sh)
				sh.go(self)
	lscreen = Loading.new()
	ui.add_child(lscreen)
	black(1.0,.01)
	await get_tree().process_frame
	if G.cfg.ended and not G.bot and not "--pilot" in OS.get_cmdline_user_args():
		cine.pics.open("s_last",{"dur":60.0,"z0":1.0,"z1":1.10,"fade":4.0})
	else:
		title = TitleFilm.make()
		vp.add_child(title)
		Stream.lazy += 1
		title.build_title()
		Stream.lazy -= 1
		title.quality()
		await gather(title,"Gathering the night")
	Q.screen(cool.fps())
	if "--fast" in OS.get_cmdline_user_args():
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	await get_tree().process_frame
	Snd.music("title",1.5)
	Snd.ambience("amb_wood",2.0)
	black(0.0,1.6)
	lscreen.fade()
	if G.bot or "--pilot" in OS.get_cmdline_user_args() or " ".join(OS.get_cmdline_user_args()).contains("--wrong=") or " ".join(OS.get_cmdline_user_args()).contains("--trick="):
		await get_tree().create_timer(.4).timeout
		start(OS.has_feature("editor") and load("res://scripts/Pilot.gd").preset())
		return
	show_title()
func _language_changed(_language: String) -> void:
	# Keep authored geometry and action IDs; refresh visible localized labels
	# already created in the world and remeasure title controls.
	for node in get_tree().get_nodes_in_group("localized_labels"):
		if node is Label and node.has_meta("source_text") and node.has_meta("source_font"):
			UI.set_label_text(node,str(node.get_meta("source_text")),node.get_meta("source_font") as Font)
	if is_instance_valid(tscreen) and tscreen.has_method("lay"):
		tscreen.lay()
	if is_instance_valid(hud):
		hud.layout()
	if is_instance_valid(dlg):
		dlg.layout()
func show_title() -> void:
	tscreen = TitleUI.new()
	tscreen.m = self
	ui.add_child(tscreen)
	# A real launch can acknowledge unseen notes exactly once. Desk tests
	# exercise the intended title independently of the notes modal.
	var launch := TitleLaunchPolicy.actions(OS.has_feature("android"),OS.has_feature("windows"),OS.has_feature("mobile_preview"),OS.has_feature("windows_preview"),OS.get_cmdline_user_args(),G.bot,updates.has_unseen_notes(str(G.cfg.updates_seen)))
	if launch.poll:
		title_update_poll = true
		updates.auto_check.call_deferred(bool(G.cfg.updates_auto))
	if launch.notes:
		tscreen.page.call_deferred("updates")
func start(cont: bool) -> void:
	# Do not carry optional network transfers into gameplay.
	if is_instance_valid(hd_backgrounds) and is_instance_valid(hd_backgrounds.download):
		hd_backgrounds.download.cancel()
	if cont:
		if not G.load_save():
			G.d = G.fresh()
			cont = false
	else:
		G.d = G.fresh()
	if tscreen:
		tscreen.out()
	# from the title into the game there is no cut: the lens goes into the picture, fog comes up, and the first place stands in it
	var fog: bool = not loader.quick() and (title != null or cine.pics.cur != null)
	if fog:
		loader.come = 1.5
		if title and title.has_method("push"):
			title.push()
	else:
		await wipe_in()
		cine.pics.close(.01)
	lscreen = Loading.new()
	lscreen.full = true
	lscreen.m = self
	ui.add_child(lscreen)      # opens the loading scene
	await get_tree().create_timer(.05 if G.bot else (1.7 if fog else .6)).timeout
	cine.pics.close(.01)
	await hd_backgrounds.prepare(OS.has_feature("android") and Q.n() >= 3)
	await load_world()
	Snd.music("",1.2)
	if not cont and not G.bot_skip_intro():
		var fs := lscreen
		await cover()
		loader.drop()
		fs.queue_free()
		if title:
			title.queue_free()
			title = null
		inkoff()
		hide_world(true)
		await cine.play("intro")
		black(1.0,.01)       # under the name there is only the dark: the next thing anybody sees is her bed
		hide_world(false)
		await titlecard()
		await opening()
	else:
		lscreen.queue_free()
		if title:
			title.queue_free()
			title = null
		hide_world(false)
		lens.clear()
		lens.frost_on = false
		world.zone = ""
		world.set_zone(world.zone_at(world.pl.position.x),true)
		world.snap_cam()
		await settle()
		await loader.close()
		begin()
		inkoff()
		if G.flag("last"):
			world.last_fight(true)
		else:
			world.resume()
## everything a scene shows is on the graphics chip before anybody sees it
func gather(n: Node, say: String, from := 0.0, to := 1.0) -> void:
	var L := {}
	stream.pics_of(n,L)
	for q in L:
		stream.ask(q,8.0)
	stream.wide = true
	still = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec()-t0 < 30000:
		var k := stream.share_of(L)
		if lscreen and is_instance_valid(lscreen):
			lscreen.goal(lerpf(from,to,k),say)
		if k >= .9999:
			break
		await get_tree().process_frame
	stream.wide = false
	still = false
func warm_up(from: float, to: float) -> void:
	## every shader is compiled once in a corner nobody sees, in the shapes it will be used in, so nothing stutters later
	var L: Array = []
	for f in DirAccess.get_files_at("res://shaders"):
		var n := f.trim_suffix(".remap").trim_suffix(".uid").trim_suffix(".gdshader")
		if not n in L and ResourceLoader.exists("res://shaders/%s.gdshader" % n):
			L.append(n)
	if DisplayServer.get_name() == "headless":
		return
	var v := SubViewport.new()
	v.size = Vector2i(64,64)
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var l := FX.light(Color(1,1,1),.5,90)
	v.add_child(l)
	var i := 0
	for n in L:
		if FX.shader(n).get_mode() != Shader.MODE_CANVAS_ITEM:
			continue
		var m := FX.mat(n)
		var s := Sprite2D.new()
		s.texture = FX.tex("dot")
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(0,0),Vector2(40,0),Vector2(0,40)])
		for q in [s,p]:
			q.material = m
			v.add_child(q)
		i += 1
		if i%4 == 0:
			lscreen.goal(lerpf(from,to,float(i)/L.size()),"Lighting the lantern")
			await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	v.queue_free()
func load_world() -> void:
	await warm_up(.02,.10)
	world = World.new()
	world.touring = true
	world.view = lsize
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world.visible = false
	vp.add_child(world)
	Stream.lazy += 1
	await world.build(func(p,t): Stream.lazy -= 1; lscreen.goal(.10+p*.45,t); await get_tree().process_frame; Stream.lazy += 1)
	Stream.lazy -= 1
	stream.scan(world)
	world.quality()
	stream.wide = true
	await world.rooms.want(world.zone_at(world.pl.position.x))
	# only the place she stands in is read now. Everything else comes when she walks there (Stream.gd)
	world.pl.ctl = false
	world.cam_z = 1.12
	world.snap_cam()
	stream.wide = true
	stream.at(world.cam_pos.x,true)
	gather(world.pl,"")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec()-t0 < 40000:
		var k := stream.share()
		lscreen.goal(.56+.38*k,"Walking the road ahead of you")
		if k >= .9999:
			break
		await get_tree().process_frame
	# and drawn a few times behind the dark
	black(1.0,.25)
	await get_tree().create_timer(.05 if G.bot else .3).timeout
	if title:
		title.visible = false
		title.process_mode = Node.PROCESS_MODE_DISABLED
	world.visible = true
	world.cam.make_current()
	for k in ["blood","flare","shard","moth","ice","petal","step","smoke"]:
		FX.burst(k,world.fxroot,world.cam_pos,20)
	for i in 4:
		world.update_view(0)
		await get_tree().process_frame
	stream.wide = false
	world.touring = false
	if OS.get_cmdline_user_args().is_empty():
		randomize()      # the world is always built the same; what happens in it is not
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--seed="):
			seed(int(x.substr(7)))
	world.snap_cam()
	world.visible = false
	if title:
		title.visible = true
		title.process_mode = Node.PROCESS_MODE_INHERIT
		title.cam.make_current()
	black(0.0,.4)
	lscreen.goal(1.0,"Ready")
	stream.songs()
	await get_tree().create_timer(.05 if G.bot else .9).timeout
func hide_world(h: bool) -> void:
	if world == null:
		return
	world.visible = not h
	world.process_mode = Node.PROCESS_MODE_DISABLED if h else Node.PROCESS_MODE_INHERIT
	if not h:
		world.cam.make_current()
		restore_zone()
func restore_zone() -> void:
	var q = World.ZN[world.zone_at(world.pl.position.x)]
	RenderingServer.global_shader_parameter_set("amb",q.amb)
	RenderingServer.global_shader_parameter_set("moon",q.moon)
	RenderingServer.global_shader_parameter_set("moon_dir",q.md)
func titlecard() -> void:
	busy = true
	var t := TitleCard.new()
	ui.add_child(t)
	await get_tree().create_timer(.05 if G.bot else 3.6).timeout
	if is_instance_valid(t):
		t.queue_free()
func opening() -> void:
	busy = true
	world.pl.ctl = false
	lens.clear()
	lens.frost_on = false
	Snd.duck = 0
	var pl = world.pl
	pl.place(Vector2(Attic.BED.x,-2))
	G.set_flag("woke")
	G.d.cp = "attic"
	pl.act.wear(0)
	pl.act.lantern_on = false
	world.zone = ""
	world.set_zone("attic",true)
	world.zoom_t = 1.75
	world.cam_z = 2.0
	world.snap_cam(false)
	playing = true
	hud.shown = true
	# she lies on the bed; her body is lifted off the floor until she puts her feet down
	pl.act.position = Vector2(-20,Attic.BED.y)
	pl.act.play("wake",0,false)
	if pl.act.cape:
		pl.act.cape.reset()
	await settle()
	black(0.0,3.0)
	Snd.play("heartbeat",-2)
	await get_tree().create_timer(.05 if G.bot else 3.0).timeout
	Snd.play("drip",0)
	pl.act.speed = 9
	await get_tree().create_timer(.05 if G.bot else 1.7).timeout
	var tw := create_tween()
	tw.tween_property(pl.act,"position",Vector2.ZERO,.05 if G.bot else 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(.05 if G.bot else 1.9).timeout
	pl.act.position = Vector2.ZERO
	pl.act.play("idle",12)
	await dlg.play("wake")
	world.zoom_t = 1.12
	begin()
	hud.area("Your room")
	await get_tree().create_timer(2.5).timeout
	if not G.flag("lan"):
		hud.hint("Left thumb: walk. Go to the lantern and tap the eye.","use")
func begin() -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	playing = true
	busy = false
	hud.shown = true
	world.pl.ctl = true
	if not world.pl.died.is_connected(on_death):
		world.pl.died.connect(on_death)
	G.save()
func on_death() -> void:
	busy = true
	await wipe_in()
	loader.open("death",nearly)
	G.d.hp = G.max_hp()
	G.d["deaths"] = int(G.d.get("deaths",0))+1
	if G.flag("last"):
		G.d["ld"] = int(G.d.get("ld",0))+1
	elif G.flag("chased") and not G.flag("boss"):
		G.d["kd"] = int(G.d.get("kd",0))+1
	var k: Keeper = world.keeper
	if k and is_instance_valid(k):
		k.active = false
		k.visible = false
		if k.lure and is_instance_valid(k.lure):
			k.lure.queue_free()
		k.mode = "none"
		k.act.mat.set_shader_parameter("dissolve",1.0)
		for q in k.waves:
			q.n.queue_free()
		k.waves.clear()
		hud.boss(false)
	for q in world.lk.get("wa",[]):
		q.queue_free()
	world.lk.erase("wa")
	for t in world.trigs:
		if (t.id == "chase" and not G.flag("chased")) or (t.id == "arena" and not G.flag("boss")) or t.id.begins_with("siege") or t.id == "flood" or (t.id.begins_with("h") and t.id.substr(1).is_valid_int()):
			t.done = false
	world.pl.sprint = false
	world.cam_off = Vector2.ZERO
	world.zoom_t = 1.12
	world.focus = null
	for e in world.enemies:
		if is_instance_valid(e):
			e.reset()
	world.rearm()
	if G.flag("last"):
		pl_up()
		world.last_fight(true)
		await get_tree().create_timer(.05 if G.bot else .7).timeout
		await loader.close()
		busy = false
		inkoff()
		return
	var p: Vector2 = World.CP.get(G.d.cp,World.CP.start)
	if G.flag("chased") and not G.flag("boss"):
		p = Vector2(13150,-481)
	var pl = world.pl
	pl.act.mat.set_shader_parameter("dissolve",0.0)
	pl.act.cape.fade = 1.0
	pl.act.lantern_on = true
	pl.act.play("idle",12)
	pl.place(p)
	pl.ctl = false       # she stands still until somebody can see her
	pl.inv = 1.5
	pl.light = 1.0
	lens.clear()
	G.changed.emit()
	world.zone = ""
	Snd.cur = "x"
	world.set_zone(world.zone_at(p.x),true)
	await get_tree().create_timer(.05 if G.bot else .5).timeout
	await settle()
	await loader.close()
	busy = false
	pl.ctl = true
	pl.inv = maxf(pl.inv,1.2)
	inkoff(false)
func pl_up() -> void:
	var pl = world.pl
	pl.act.mat.set_shader_parameter("dissolve",0.0)
	pl.act.cape.fade = 1.0
	pl.act.lantern_on = true
	pl.inv = 1.5
	pl.light = 1.0
	lens.clear()
	G.changed.emit()
var leaving := false
func to_title() -> void:
	if leaving:      # two quick taps on Leave are one
		return
	leaving = true
	await wipe_in()
	paused = false
	get_tree().paused = false
	playing = false
	busy = false
	hud.shown = false
	hud.boss(false)
	if world:
		world.queue_free()
		world = null
		stream.clear()
	# nothing of the night stays on the glass
	lens.clear()
	lens.frost_on = false
	mem(0)
	dark(0.0,.01)
	for k in ["gaze","burn","xf"]:
		pm.set_shader_parameter(k,0.0)
	FX.fear = 0.0
	FX.trauma = 0.0
	hurtv = 0.0
	Snd.hush(0.0)
	Engine.time_scale = 1.0
	if G.cfg.ended:
		cine.pics.open("s_last",{"dur":60.0,"z0":1.0,"z1":1.10,"fade":2.0})
	else:
		title = TitleFilm.make()
		vp.add_child(title)
		Stream.lazy += 1
		title.build_title()
		Stream.lazy -= 1
		title.quality()
		await gather(title,"")
	Snd.cur = "x"
	Snd.still(.8)
	Snd.music("title")
	Snd.ambience("amb_wood")
	black(0,.01)
	await get_tree().process_frame
	dlg.quit()
	inkoff()
	leaving = false
	show_title()
var wish := 0.0              # somebody asked for the menu in a moment that cannot be stopped: it opens as soon as it can
func open_menu() -> void:
	if paused or not playing or world == null:
		return
	if busy or loader.live or cine.on or qte_ui.live or world.pl.st == "dead" or (not world.pl.ctl and not dlg.live):
		wish = 2.5
		return
	wish = 0.0
	paused = true
	hud.release_all()
	get_tree().paused = true
	Snd.duck = 1.0
	menu = Menu.new()
	ui.add_child(menu)
	menu.closed.connect(func(): paused = false; get_tree().paused = false; Snd.duck = 0.0)
func unpaused() -> bool:
	## no scene begins behind the open menu. False when the player has left the game in the meantime
	if not paused:
		return true
	while paused:
		await get_tree().process_frame
	return playing
# --------------------------------------------------------------- modal helpers
func qte(n: int, label: String, w: float, p: Vector2, pat := "") -> bool:
	if not await unpaused():
		return false
	hud.release_all()
	world.pl.ctl = false
	world.pl.velocity = Vector2.ZERO
	qte_ui.start(n,label,w,p,pat)
	var ok: bool = await qte_ui.done
	if world and world.pl.st != "dead":
		world.pl.ctl = true
	return ok
func moonlock() -> bool:
	var z := Moonlock.new()
	ui.add_child(z)
	var ok: bool = await z.done
	var t := create_tween()
	t.tween_property(z,"modulate:a",0.0,.4)
	t.tween_callback(z.queue_free)
	return ok
func letter() -> void:
	var z := LetterPz.new()
	ui.add_child(z)
	await z.done
	var t := create_tween()
	t.tween_property(z,"modulate:a",0.0,.6)
	await t.finished
	z.queue_free()
func ability(n: String, t: String, ic: String) -> void:
	Snd.play("jingle_power",0)
	FX.buzz(120,.7)
	var c := Ability.new()
	c.n = n
	c.t = Desk.words(t)
	c.ic = ic
	ui.add_child(c)
	await c.done
func finale() -> void:
	busy = true
	hud.shown = false
	await wipe_in()
	hide_world(true)
	lens.clear()
	lens.frost_on = true
	lens.frost(.9)
	var z := Finale.new()
	var fl := cl(3)
	fl.add_child(z)
	inkoff()
	z.truth.connect(func(): lens.frost_on = false; lens.clear(); await cine.play("ice"); lens.frost_on = true; hide_world(true); black(0.0,.6); z.back.emit())
	var k: int = await z.done
	black(1.0,.05)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	lens.clear()
	lens.frost_on = false
	fl.queue_free()
	G.d.cp = "lake"
	G.d.hp = G.max_hp()
	G.changed.emit()
	hide_world(false)
	black(0.0,1.6)
	await world.last_fight()
	busy = false
func true_end() -> void:
	## the last picture, the credits, the dark screen, the page, the moon. Then the game puts itself out
	busy = true
	playing = false
	hud.shown = false
	await wipe_in()
	hide_world(true)
	inkoff()
	await cine.play("end")
	# the story is over here: whoever closes the game during the credits has finished it
	G.set_flag("finished")
	G.cfg["ended"] = true
	G.save_cfg()
	G.wipe_save()
	var e := Epilogue.new()
	cl(70).add_child(e)
	if OS.has_feature("mobile"):
		# The boss is the climax. Let a phone player read the important page
		# immediately instead of waiting through the credits first.
		await e.letter()
		await e.credits()
		await e.crt()
	else:
		await e.credits()
		await e.crt()
		await e.letter()
	await e.last()
	print("THE END")
	if OS.has_feature("editor"):
		print("STREAM ",stream.report(),"\nSTREAM doors (place, MB needed, MB missing when the curtain fell) ",stream.doors_)
	black(1.0,.01)
	await get_tree().create_timer(.05 if G.bot else .8).timeout
	if "--stay" in OS.get_cmdline_user_args():
		return
	get_tree().quit()
func scare(_kind: String) -> void:
	## she has caught you. No scream: the light goes, the sound goes, and very slowly you see how close she is standing
	var pl = world.pl
	pl.inv = 2.6
	pl.ctl = false
	hud.release_all()
	Snd.hush(-40.0)
	dark(1.0,.08)
	FX.buzz(60,.6)
	await get_tree().create_timer(.05 if G.bot else .5).timeout
	Snd.play("breath",5,.9)
	scarei.texture = FX.tex("po_weeper")
	scarei.visible = true
	scarei.pivot_offset = lsize/2
	scarei.position = Vector2.ZERO
	var e := 0.0
	var T := .05 if G.bot else 1.9
	while e < T:
		var u := e/T
		scarei.scale = Vector2.ONE*(1.02+.07*u)
		scarei.modulate = Color(.55,.62,.80,.34*smoothstep(0.0,1.0,u))
		await get_tree().process_frame
		e += get_process_delta_time()
	scarei.visible = false
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	Snd.hush(0.0)
	dark(0.0,1.2)
	if world and world.pl.st != "dead" and not busy:
		world.pl.ctl = true
func dark(v: float, s: float) -> void:
	darkt = v
	darks = s
func black(v: float, s: float) -> void:
	blkt = v
	blks = maxf(.001,s)
func flash(s: float, k := 1.0) -> void:
	## the whole picture goes white, then lets go
	var r := ColorRect.new()
	r.color = Color(.90,.95,1.0)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	top.add_child(r)
	var tw := create_tween()
	tw.tween_property(r,"modulate:a",k,.10)
	tw.tween_property(r,"modulate:a",0.0,s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.queue_free)
func mem(v: float) -> void:
	memt = v
func hurt_fx() -> void:
	hurtv = 1.0
	lens.blood(.5)
func wave(p: Vector2, k := 1.0) -> void:
	wv = k
	Water.drop(p,k,1250.0,1.5,78.0)
## the rooms and the pictures of the place she is in now. Short waits happen in the dark; a longer one gets its own scene
func arrive() -> void:
	if world == null or not world.visible or world.pl == null:
		if cine and cine.st and is_instance_valid(cine.st):
			await gather(cine.st,"")
		return
	if world.focus == null:
		world.snap_cam()
	stream.at(world.cam_pos.x,true)
	var z := world.zone_at(world.pl.position.x)
	stream.wide = true        # behind the curtain only whole pictures count
	stream.arrived(z)
	cool.curtain()
	if world.rooms.ready(z) and stream.ready_now():
		stream.wide = false
		return
	world.rooms.want(z)
	# Local log only: correlate transition stalls with destination, adapter and pressure.
	if OS.has_feature("mobile"):
		print("TRANSITION begin ",z," gpu=",RenderingServer.get_video_adapter_name()," quality=",Q.n()," free=",stream.low," resident=",stream.have," pending=",stream.pending_read_bytes)
	arriving = true
	var t0 := Time.get_ticks_msec()
	var shown := false
	var here := world
	var best := -1.0
	var since := 0
	var beats := 0
	while world == here and is_instance_valid(here) and not (world.rooms.ready(z) and stream.ready_now()):      # the player may leave the game while it comes
		var ms := Time.get_ticks_msec()-t0
		var far: float = stream.share()+world.rooms.share(z)
		beats += 1
		if far > best+.0001:          # something has arrived: a slow phone is not a broken one
			best = far
			since = ms
			beats = 0
		if ms > 350 and not loader.live and not shown:
			shown = true
			await loader.open(loader.place_for(world.pl.position.x,world.zone) if loader.has_method("place_for") else world.zone,func(): return stream.share()*.5+world.rooms.share(z)*.5)
		if ms-since > 25000 and beats > 120 or ms > 180000:      # nothing new for a long time, and not because the pictures are slow
			var miss := []
			for q in stream.need:
				if not stream.here(q):
					miss.append("%s cut %d of %d st %d" % [q.n,q.cut,stream.cut_of(q),q.st])
			print("REPAIR a place that never came: %s at %s, room %s, pictures %.4f, missing %s" % [z,world.pl.position,world.rooms.R.get(z),stream.share(),miss.slice(0,12)])
			break
		await get_tree().process_frame
	stream.wide = false
	waited = Time.get_ticks_msec()-t0
	if OS.has_feature("mobile"):
		print("TRANSITION end ",z," ms=",waited," ready=",stream.ready_now()," resident=",stream.have," pending=",stream.pending_read_bytes)
	if shown:
		await loader.close()
	arriving = false
var waited := 0
var arriving := false
## nothing is shown before it is true: she stands on the ground in a real pose, the camera has arrived, every picture the
## room needs has been drawn once behind the curtain, and the last frames came on time
var settled := 0
func settle(most := 48) -> void:
	await arrive()
	var ok := 0
	var n := 0
	var last := Time.get_ticks_usec()
	var need := 2 if G.bot else 5
	while n < most and ok < need:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var calm: bool = now-last < 42000 or G.bot or n > 30
		last = now
		n += 1
		var firm := true
		if world and world.visible and world.pl:
			var p = world.pl
			firm = p.is_on_floor() or p.st in ["hold","dead","climb","kneel","wake"] or n > 24
			if firm and p.st not in ["dead","kneel","wake"] and p.act.anim in ["air","jump","djump","land"]:
				p.act.play("idle",12)
			p.act.prev_pos = p.global_position
			p.act.vel = Vector2.ZERO
			if world.focus == null:
				world.snap_cam(false)
		if cine and cine.st and is_instance_valid(cine.st) and cine.st.has_method("ready_now"):
			firm = firm and cine.st.ready_now()
		ok = ok+1 if calm and firm else 0
	settled = n
func wipe_in() -> void:
	inkv = 0
	ink.visible = true
	var t := create_tween()
	t.tween_method(func(v): ink.material.set_shader_parameter("t",v),0.0,1.0,.05 if G.bot else .7)
	await t.finished
func inkoff(first := true) -> void:
	if first:
		await settle()
	var t := create_tween()
	t.tween_method(func(v): ink.material.set_shader_parameter("t",v),1.0,0.0,.05 if G.bot else .9)
	t.tween_callback(func(): ink.visible = false)
func cover() -> void:
	await wipe_in()
func wipe(cb: Callable) -> void:
	busy = true
	var was := Loader.place_for(world.pl.position.x)
	await wipe_in()
	cb.call()
	if world:
		world.rooms.wake(world.zone_at(world.pl.position.x))   # her feet need the floor in this very moment
	var to := Loader.place_for(world.pl.position.x,world.zone if world.zlock != "" else "")
	if to != was and not loader.quick():
		await loader.open(to,nearly)
		await settle()
		await loader.close()
		busy = false
		return
	await settle()
	busy = false
	inkoff(false)
	await get_tree().create_timer(.05 if G.bot else .5).timeout
func nearly() -> float:
	## how much of the new place is there already (Stream.gd, when the game has one)
	var s = get("stream")
	return s.share() if s else 1.0
func blink(cb: Callable) -> void:
	busy = true
	var pl = world.pl
	var had: bool = pl.ctl
	pl.ctl = false       # a thumb that still pushes must not walk her off the edge again in the dark
	pl.set_state("hold")
	black(1.0,.12)
	await get_tree().create_timer(.2).timeout
	cb.call()
	await settle()
	black(0.0,.35)
	await get_tree().create_timer(.14).timeout
	busy = false
	if is_instance_valid(pl) and pl.st != "dead":
		pl.ctl = pl.ctl or had
func _process(dt: float) -> void:
	if away:
		if coming > 0:
			coming -= 1
			if coming == 0:
				come_back()
		passes()
		return
	if title_update_poll and not playing and not busy and is_instance_valid(tscreen) and tscreen.visible:
		updates.auto_check(bool(G.cfg.updates_auto))
		if OS.has_feature("android") and tscreen.has_method("maybe_offer_update"):
			tscreen.maybe_offer_update()
	var rd := dt/maxf(.05,Engine.time_scale)
	var g := Input.get_accelerometer() if G.cfg.tilt and OS.has_feature("mobile") else Vector3.ZERO
	tilt = tilt.lerp(Vector2(clampf(g.x/6.0,-1,1),clampf((g.y+5.0)/7.0,-1,1)) if g != Vector3.ZERO else Vector2(sin(FX.t*.23),cos(FX.t*.31))*.25,1.0-exp(-rd*3.0))
	memv = lerpf(memv,memt,1.0-exp(-rd*2.5))
	wv = maxf(0,wv-rd*1.3)
	hurtv = maxf(0,hurtv-rd*1.4)
	FX.fear = maxf(0,FX.fear-rd*.55)
	darkv = move_toward(darkv,darkt,rd/maxf(.01,darks))
	blkv = move_toward(blkv,blkt,rd/blks)
	blk.modulate.a = blkv
	blk.visible = blkv > .002
	var ps := pm
	ps.set_shader_parameter("mem",memv)
	Water.pass_(world if world and world.visible else (title if title and is_instance_valid(title) and title.visible else null),ps,rd,int(Q.v("rings")))
	ps.set_shader_parameter("fear",clampf(FX.fear+hurtv*.6,0,1))
	ps.set_shader_parameter("ab",hurtv*hurtv*.006+wv*.002)
	ps.set_shader_parameter("black",darkv)
	var cur: World = world if world and world.visible else (cine.st if cine.st else title)
	if cur and is_instance_valid(cur) and cur.moon_s:
		var mu = cur.moon_screen()
		find_c("ray").m.set_shader_parameter("moon_uv",mu)
		ray_v = (.80 if cur.moon_size > 5 and mu.x > -.5 and mu.x < 1.5 else 0.0)
	if world and world.visible and world.pl:
		ps.set_shader_parameter("focus",world.to_uv(world.pl.position+Vector2(0,-90)))
		lens.frost_on = world.zone == "lake" and playing and not busy
		if playing:
			stream.at(world.cam_pos.x)
			ahead -= rd
			if ahead < 0:
				ahead = .4
				stream.doors(world)
	if wish > 0.0:
		wish -= rd
		if wish > 0.0 and not paused:
			var w0 := wish
			open_menu()
			if not paused:
				wish = w0
	if playing and not paused and not busy:
		G.d.time += dt
	passes()
var ahead := 0.0
func passes() -> void:
	## switch off every render pass nobody is looking at
	var under := under_menu()
	if under != was_under:
		was_under = under
		pace()
		if under:
			wake(3)
	fresh = maxi(0,fresh-1)
	var idle := away or under and fresh <= 0
	var hid: bool = under and fresh <= 0 and over().opaque
	if idle != blind:       # the 3D rooms draw into pictures of their own (Keep, Set3): nobody sees those either
		blind = idle
		for v in get_tree().get_nodes_in_group("eye3"):
			if idle:
				v.set_meta("md",v.render_target_update_mode)
				v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			elif v.has_meta("md"):
				v.render_target_update_mode = v.get_meta("md")
	post.visible = not hid
	hud.visible = not hid and hud_on
	var wm := SubViewport.UPDATE_DISABLED if idle or still else SubViewport.UPDATE_ALWAYS
	if vp.render_target_update_mode != wm:
		vp.render_target_update_mode = wm
	var pmd := SubViewport.UPDATE_ALWAYS if post.material == blit and not hid and not away else SubViewport.UPDATE_DISABLED
	if post_v.render_target_update_mode != pmd:
		post_v.render_target_update_mode = pmd
	var glass: bool = (menu != null and is_instance_valid(menu)) or dlg.a > .001 or (tscreen != null and is_instance_valid(tscreen)) or (world != null and world.visible and world.zone == "lake")
	var moonlit := ray_v > .01 and int(Q.v("rays")) > 0
	var wide := int(Q.v("glow")) > 1
	for c in chain:
		var on := true
		if c.n in ["g1","g2","g2v"]:
			on = glass
		elif c.n == "ray":
			on = moonlit
		elif c.n in ["d2","b2","b2v"]:
			on = wide
		on = on and not idle
		var md := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if c.v.render_target_update_mode != md:
			c.v.render_target_update_mode = md
	pm.set_shader_parameter("ray",ray_v if moonlit else 0.0)
var ray_v := 0.0
var fresh := 0             # frames the world must still be drawn although a menu lies over it (new size, new level)
var was_under := false
var blind := false
var still := false         # tests switch the world off
var hud_on := true
func over() -> Menu:
	## the menu that lies over the game, or over the title
	if menu != null and is_instance_valid(menu):
		return menu if paused else null
	if tscreen != null and is_instance_valid(tscreen) and tscreen.get("sub") and is_instance_valid(tscreen.sub):
		return tscreen.sub
	return null
func under_menu() -> bool:
	var o := over()
	return o != null and o.a >= 1.0 and not o.closing
func wake(n := 4) -> void:
	fresh = maxi(fresh,n)
var cool_k := 1.0          # lowered for a tired or hot phone (Medic, Cool), never saved
var medic: Medic
var cool: Cool
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu and is_instance_valid(menu):
			menu.back()
			return
		if tscreen and is_instance_valid(tscreen) and not tscreen.gone:
			tscreen.back()
			return
		for c in ui.get_children():   # a puzzle one can walk away from
			if c.has_method("back"):
				c.back()
				return
		if playing and not busy:
			open_menu()
	elif w == NOTIFICATION_APPLICATION_PAUSED:
		background(true)
	elif w == NOTIFICATION_APPLICATION_RESUMED or w == NOTIFICATION_APPLICATION_FOCUS_IN:
		background(false)
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT and not testing():
		background(true)
func testing() -> bool:
	return TitleLaunchPolicy.testing(OS.get_cmdline_user_args())
## somebody took the phone away, or looks at another window: everything stops where it is, nothing is drawn, nothing sounds,
## and what she has done is kept. When they come back the game stands in the menu, and no time has passed
var away := false
var was_scale := 1.0
var coming := 0
func background(on: bool) -> void:
	if on:
		coming = 0
		if away or hud == null:
			return
		away = true
		if playing and G.d.size() > 0:
			G.save()
		G.save_cfg()
		hud.release_all()
		if playing and not paused:
			open_menu()
		get_tree().paused = true
		was_scale = Engine.time_scale
		Engine.time_scale = 0.0
		AudioServer.set_bus_mute(0,true)
		pace()
	elif away and coming == 0:
		coming = 4     # the first frames after the sleep carry all the time that was slept: they are thrown away
func come_back() -> void:
	away = false
	for a in ["left","right","up","down","jump","strike","flare","dash","use","menu"]:
		Input.action_release(a)
	hud.release_all()
	Engine.time_scale = was_scale if was_scale > 0.0 else 1.0
	get_tree().paused = paused      # the menu may have been closed in these few frames: then nothing else may hold the world
	AudioServer.set_bus_mute(0,false)
	wake(4)
	pace()
class TitleCard extends Control:
	var t := 0.0
	var logo: Logo
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		Snd.play("sting",-4)
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.004,.005,.01,minf(1,(3.6-t)*2)))
		var a := smoothstep(0,.9,t)*smoothstep(3.5,2.8,t)
		if logo == null:
			logo = Logo.make(minf(size.x*.62,size.y*1.35),.75)
			add_child(logo)
		logo.position = (size-logo.size)*.5+Vector2(0,-size.y*.04)
		logo.scale = Vector2.ONE*(1.0+.02*t)
		logo.pivot_offset = logo.size*.5
		logo.out_ = t > 2.7
		UI.dot(self,Vector2(size.x*.5,size.y*.46),size.y*(.80+.03*t),Color(.55,.07,.06,.16*a))
		UI.spaced(self,"Nine Nights",Vector2(size.x/2,size.y*.86),40,Color(.86,.90,1.0,a*.9),12.0-6.0*smoothstep(0.0,3.0,t))
class TitleUI extends Control:
	## a picture first, and only then a menu: the name above, a few words low in the grass, and the rest is left alone
	var m: Node
	var t := 0.0
	var b: Array = []
	var home: Array = []
	var gone := false
	var a := 0.0
	var sub: Menu
	var ask: Menu.Ask
	var reading := false
	var logo: Logo
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var L := []
		if G.has_save():
			L.append(["Continue",func(): m.start(true),kept()])
		if G.cfg.ended:
			L.append(["Read the letter",func(): read(),""])
		L.append(["New Game" if not G.cfg.ended else "Wake up again",anew,""])
		L.append(["Settings",func(): page("set"),""])
		L.append(["How to play",func(): page("help"),""])
		L.append(["Credits",func(): page("about"),""])
		if OS.has_feature("android") or OS.has_feature("windows"):
			L.append(["Updates",func(): page("updates"),""])
		if Desk.pc and not Desk.lock:
			L.append(["Quit",func(): m.get_tree().quit(),""])
		for q in L:
			var c := Menu.Word.new(q[0],54,1)
			c.base = Color(.90,.92,1.0,.94)
			c.sub = ""
			c.set_meta("kept",q[2])
			add_child(c)
			b.append(c)
			var f: Callable = q[1]
			c.tapped.connect(func(): if not gone and not reading: f.call())
			if q[0] == "Updates":
				refresh_update_word(c)
				m.updates.changed.connect(func():
					if is_instance_valid(c):
						refresh_update_word(c)
						lay())
		b[0].base = Color(1,1,1,1)
		resized.connect(lay)
		lay()
		if UI.keys:
			b[0].grab_focus.call_deferred()
	func refresh_update_word(c: Menu.Word) -> void:
		c.text = "Update available" if m.updates.state == "available" else "Updates"
		c.sub = m.updates.title_offer_summary() if OS.has_feature("android") else ""
	func maybe_offer_update() -> void:
		# Only the quiet title screen can display this once per version per
		# session. Never interrupt play, a letter, notes, or another modal.
		if gone or reading or not visible or (sub and is_instance_valid(sub)) or (ask and is_instance_valid(ask)):
			return
		var version: String = m.updates.pending_notice_version(m.update_notice_version,bool(G.cfg.updates_auto),true)
		if version.is_empty(): return
		m.update_notice_version = version
		ask = Menu.Ask.new(m.updates.notice_text(),"Update now","Later",func(): page("updates"))
		add_child(ask)
	func kept() -> String:
		## where she kneeled last, and how much of the night has passed
		var d := G.read_save(G.SAVE)
		if d.is_empty():
			d = G.read_save(G.SAVE+".bak")
		if d.is_empty():
			return ""
		var p: Vector2 = World.CP.get(d.cp,World.CP.start)
		var n := ""
		for k in World.ZN:
			if p.x >= World.ZN[k].x[0] and p.x < World.ZN[k].x[1]:
				n = I18n.tr_text(World.ZN[k].n)
				break
		return n+"  ·  "+UI.clock(float(d.get("time",0.0)))
	func anew() -> void:
		if not G.has_save():
			m.start(false)
			return
		ask = Menu.Ask.new("Begin again? The night you are in will be lost.","Begin again","Keep it",func(): m.start(false))
		add_child(ask)
	func page(k: String) -> void:
		if sub and is_instance_valid(sub):
			return
		# A direct visit to the update page has already exposed the offer.
		if OS.has_feature("android") and k == "updates" and m.updates.state == "available":
			m.update_notice_version = str(m.updates.available.version)
		sub = Menu.new()
		sub.title = true
		sub.tab = "set"
		sub.part = "pic" if k == "set" else k
		add_child(sub)
		sub.closed.connect(func():
			if UI.keys and not b.is_empty() and is_instance_valid(b[0]):
				b[0].grab_focus()
				if Desk.pc and not Desk.lock and Desk.mode != "touch":
					Desk.pick(b[0],false))
	func back() -> void:
		## the back gesture on the title
		if reading:
			if letter and is_instance_valid(letter) and letter.sheet and is_instance_valid(letter.sheet):
				letter.sheet.closing = true
		elif ask and is_instance_valid(ask):
			ask.no()
		elif sub and is_instance_valid(sub):
			sub.back()
		elif not gone and not reading:
			ask = Menu.Ask.new("Leave the game?","Leave","Stay",func(): G.save_cfg(); get_tree().quit())
			add_child(ask)
	func lay() -> void:
		var sf: Vector4 = m.hud.sf
		var x0 := sf.x+30.0
		var w := 0.0
		var W := []
		for c in b:
			var q: float = LocalizedDraw.measure(UI.fi,c.text,0,-1,UI.z(c.sz)).x+76.0
			W.append(q)
			w += q
		var room := size.x-sf.x-sf.z-60.0
		var rows := 1 if w <= room else 2
		var gap := minf(26.0,maxf(0.0,(room-w)/maxf(1.0,b.size()-1))) if rows == 1 else 14.0
		var y := size.y-sf.w-(172.0 if rows == 1 else 292.0)
		var x := x0
		for i in b.size():
			if rows == 2 and i == int(ceil(b.size()/2.0)):
				x = x0
				y += 124.0
			b[i].size = Vector2(W[i],124)
			b[i].position = Vector2(x,y)
			x += W[i]+gap
			if home.size() <= i:
				home.append(Vector2.ZERO)
			home[i] = b[i].position
	func _input(e: InputEvent) -> void:
		UI.sense(e)
		if e.is_action_pressed("ui_cancel") and not (sub and is_instance_valid(sub)):
			back()
			get_viewport().set_input_as_handled()
		elif UI.keys and get_viewport().gui_get_focus_owner() == null and not (sub and is_instance_valid(sub)) and not (ask and is_instance_valid(ask)) and (e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_down")):
			b[0].grab_focus()
			get_viewport().set_input_as_handled()
	func out() -> void:
		gone = true
	var letter: Epilogue
	func read() -> void:
		## the letter stays on the menu for whoever finished the story
		if reading:
			return
		reading = true
		var e := Epilogue.new()
		letter = e
		var l: CanvasLayer = m.cl(70)
		l.add_child(e)
		await e.letter(true)
		l.queue_free()
		Snd.cur = "x"
		Snd.music("title",2.0)
		Snd.ambience("amb_lake",2.0)
		reading = false
	func over() -> float:
		## how much something else lies over the title
		if sub and is_instance_valid(sub):
			return sub.a*(0.0 if sub.closing and sub.a < .5 else 1.0)
		return 0.0
	func _process(d: float) -> void:
		t += d
		a = move_toward(a,0.0 if gone else 1.0,d*(2.5 if gone else 1.0))
		modulate.a = a
		if "--poster" in OS.get_cmdline_user_args():   # the picture for the front letter of the project
			for q in b:
				q.visible = false
			queue_redraw()
			return
		var ov := over()
		for i in b.size():
			# the words come up out of the fog one after another, and lean a little with the phone
			var e := UI.soft((t-1.3-i*.14)/.9)
			b[i].modulate.a = e*(1.0-ov)
			b[i].visible = b[i].modulate.a > .01
			b[i].position = home[i]+Vector2(m.tilt.x*(5.0+i*.6),(1.0-e)*34.0+m.tilt.y*3.0)
		if logo:
			logo.modulate.a = 1.0-ov
		queue_redraw()
		if gone and a <= 0:
			queue_free()
	func _draw() -> void:
		var sf: Vector4 = m.hud.sf
		var k := maxf(.3,minf(1.18,minf(size.x/1780.0,size.y/900.0)))
		if logo == null:
			logo = Logo.make(980.0*k,.36)
			add_child(logo)
			move_child(logo,0)
		var tl: Vector2 = m.tilt
		var ov := over()
		logo.size = Vector2(980,490)*k
		logo.position = Vector2(sf.x+34*k,sf.y+8*k)+tl*Vector2(-9,-6)
		logo.out_ = gone
		var au := smoothstep(1.6,2.6,t)
		var subtitle := "NINE NIGHTS" if not G.cfg.ended else "They are both home now"
		var rtl := I18n.contains_arabic(I18n.tr_text(subtitle))
		var x := logo.position.x+logo.size.x*.5 if rtl else sf.x+86*k
		var z := LocalizedDraw.fit_size(UI.fn,subtitle,maxi(int(35*k),UI.read(36,2.5)),logo.size.x-32.0) if rtl else int(27*k)
		UI.spaced(self,subtitle,Vector2(x,sf.y+528*k),z,Color(.82,.88,1.0,.95*a*au*(1.0-ov)) if rtl else Color(.74,.82,.98,.85*a*au*(1.0-ov)),lerpf(22.0,9.0,au)*k if not G.cfg.ended else 2.0,not rtl)
		if "--poster" in OS.get_cmdline_user_args():
			return
		# the ground under the words is a little darker than the rest of the night
		var y0: float = home[0].y+62.0
		draw_texture_rect(FX.tex("dot"),Rect2(-size.x*.35,y0-150.0,size.x*1.7,size.y-y0+420.0),false,Color(.004,.006,.014,.72*au*(1.0-ov)))
		var ke: String = b[0].get_meta("kept","")
		if ke != "":
			LocalizedDraw.line(self,UI.fn,b[0].position+Vector2(40.0,136.0),ke,0,-1,UI.read(36,2.5),Color(.76,.83,.98,.9*b[0].modulate.a))
		var s := "18+   ·   blood and horror   ·   headphones"
		var sa := smoothstep(2.0,3.2,t)*smoothstep(14.0,11.0,t)*(1.0-ov)
		if sa > .01:
			LocalizedDraw.line(self,UI.fn,Vector2(size.x-sf.z-LocalizedDraw.measure(UI.fn,s,0,-1,UI.z(30)).x-26,sf.y+48.0),s,0,-1,UI.z(30),Color(.80,.84,.94,.75*a*sa))
class Ability extends Control:
	signal done
	var n := ""
	var t := ""
	var ic := ""
	var a := 0.0
	var u := 0.0
	var end := false
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		if G.bot:
			end = true
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and u > 1.0:
			end = true
	func _input(e: InputEvent) -> void:
		UI.sense(e)
		if u > 1.0 and (e.is_action_pressed("ui_accept") or e.is_action_pressed("use") or e.is_action_pressed("jump")):
			end = true
			get_viewport().set_input_as_handled()
	func _process(d: float) -> void:
		u += d
		a = move_toward(a,0.0 if end and u > .1 else 1.0,d*2.5)
		queue_redraw()
		if end and a <= 0:
			done.emit()
			queue_free()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.008,.018,.80*a))
		var tl: Vector2 = G.main.tilt
		var o := Vector2(size.x/2,size.y*.36)+Vector2(0,(1.0-UI.soft(u/.9))*50.0)
		var br := 1.0+.05*sin(FX.t*1.6)
		UI.dot(self,o,440*br,Color(.36,.48,.90,.20*a))
		UI.dot(self,o,230*br,Color(.62,.74,1.0,.32*a))
		for i in 7:       # slow light turning behind it
			var an := FX.t*.16+i*TAU/7.0
			UI.dot(self,o+Vector2(cos(an),sin(an))*150.0,210.0,Color(.56,.70,1.0,.055*a))
		UI.icon(self,ic,o+Vector2(10,16)+tl*9.0,108,Color(0,0,.01,.42*a))
		UI.icon(self,ic,o-tl*9.0,104,Color(1,1,1,a))
		var z := UI.z(74)
		UI.spaced(self,n,Vector2(size.x/2,size.y*.63),z,Color(.95,.96,1.0,a),lerpf(18.0,6.0,UI.soft(u/1.8)),false,UI.ft)
		var w := minf(size.x*.72,1040.0)
		var zz := UI.z(37)
		var tw := minf(w,LocalizedDraw.measure(UI.fb,t,0,-1,zz).x)
		UI.ink(self,UI.fb,t,Vector2(size.x/2-tw/2,size.y*.72),w,zz,Color(.86,.88,.95,a),(u-.7)*52.0)
		if u > 1.2:
			var tt := Desk.words("tap to continue")
			UI.txtc(self,UI.fi,Vector2(size.x/2,size.y*.93),tt,UI.z(36),Color(.80,.87,1.0,a*(.50+.25*sin(FX.t*2.2))),0)
