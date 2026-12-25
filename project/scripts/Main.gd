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
var lens: Lens
var qte_ui: QTE
var cine: Cine
var menu: Menu
var ui: CanvasLayer
var top: CanvasLayer
var playing := false
var busy := false
var paused := false
var tilt := Vector2.ZERO
var memv := 0.0
var memt := 0.0
var wv := 0.0
var wr := 9.0
var wc := Vector2(.5,.5)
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
var slow_n := 0
var fps_t := 0.0
func _ready() -> void:
	G.main = self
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
	get_viewport().size_changed.connect(resize)
	resize()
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
	var q: float = [.60,.80,1.0,1.4][int(G.cfg.quality)]
	var s := minf(k,q)
	vp.size_2d_override = Vector2i(lsize)
	vp.size = Vector2i(lsize*s)
	for c in chain:
		c.v.size = Vector2i((lsize*s/c.d).max(Vector2(16,16)))
		c.r.size = Vector2(c.v.size)
		c.m.set_shader_parameter("px",Vector2.ONE/Vector2(c.s.size)*(1.0 if c.m.get_shader_parameter("dir") == null else 1.0))
	RenderingServer.global_shader_parameter_set("lq",[0.0,1.0,2.0,2.0][int(G.cfg.quality)])
	pm.set_shader_parameter("asp",lsize.x/lsize.y)
	(ink.material as ShaderMaterial).set_shader_parameter("asp",lsize.x/lsize.y)
	if world:
		world.view = lsize
		world.lite(G.cfg.quality < 1.5)
	if title:
		title.view = lsize
	if cine and cine.st:
		cine.st.view = lsize
	if hud:
		hud.layout()
		skip_btn.position = Vector2(lsize.x-hud.sf.z-170,hud.sf.y+8)
func boot() -> void:
	if OS.has_feature("editor"):
		if "--pilot" in OS.get_cmdline_user_args():
			var pi = load("res://scripts/Pilot.gd").new()
			add_child(pi)
			pi.go(self)
		for x in OS.get_cmdline_user_args():
			if x == "--play":
				var pb = load("res://scripts/Play.gd").new()
				add_child(pb)
				pb.go(self)
			if x.begins_with("--at="):
				var sh = load("res://scripts/Shots.gd").new()
				add_child(sh)
				sh.go(self)
	lscreen = Loading.new()
	ui.add_child(lscreen)
	black(1.0,.01)
	await get_tree().process_frame
	await lscreen.preload_all(false)
	title = Stage.new()
	vp.add_child(title)
	title.build_title()
	if "--fast" in OS.get_cmdline_user_args():
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	await get_tree().process_frame
	Snd.music("title",1.5)
	Snd.ambience("amb_wood",2.0)
	black(0.0,1.6)
	lscreen.fade()
	if G.bot or "--pilot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(.4).timeout
		start(OS.has_feature("editor") and load("res://scripts/Pilot.gd").preset())
		return
	show_title()
func show_title() -> void:
	tscreen = TitleUI.new()
	tscreen.m = self
	ui.add_child(tscreen)
func start(cont: bool) -> void:
	if cont:
		if not G.load_save():
			G.d = G.fresh()
			cont = false
	else:
		G.d = G.fresh()
	if tscreen:
		tscreen.out()
	await wipe_in()
	if title and not cont:
		pass
	lscreen = Loading.new()
	lscreen.full = true
	lscreen.m = self
	ui.add_child(lscreen)
	await get_tree().process_frame
	inkoff()
	await get_tree().create_timer(.05 if G.bot else .6).timeout
	await load_world()
	Snd.music("",1.2)
	if not cont and not G.bot_skip_intro():
		var fs := lscreen
		await cover()
		fs.queue_free()
		if title:
			title.queue_free()
			title = null
		inkoff()
		hide_world(true)
		await cine.play("intro")
		hide_world(false)
		await titlecard()
		await opening()
	else:
		await cover()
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
		begin()
		inkoff()
func load_world() -> void:
	await lscreen.preload_all(true)
	world = World.new()
	world.view = lsize
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world.visible = false
	vp.add_child(world)
	await world.build(func(p,t): lscreen.goal(.30+p*.45,t); await get_tree().process_frame)
	# render every zone once behind the loading screen so shaders, meshes and textures are already on the GPU
	world.pl.ctl = false
	world.touring = true
	world.visible = true
	if title:
		title.visible = false
		title.process_mode = Node.PROCESS_MODE_DISABLED
	world.cam.make_current()
	var keep := [world.pl.position,world.zone]
	var pts := [-200,700,1700,2700,3300,4300,5500,6400,7400,8300,8900,10300,12000,14000,15600,20400,21700,23200,24400,27500,28500,30600,31600,34600,36400,38200,39400]
	if "--fast" in OS.get_cmdline_user_args():
		pts = [900]
	for k in ["blood","flare","shard","moth","ice","petal","step","smoke"]:
		FX.burst(k,world.fxroot,Vector2(0,0),20)
	var i := 0
	for x in pts:
		var y := -560 if x > 8700 and x < 17000 else (-420 if x > 26000 else -200)
		world.zone = ""
		world.set_zone(world.zone_at(x),true)
		world.cam_pos = Vector2(x,y)
		world.cam_z = .8
		FX.burst(["blood","flare","shard","moth","ice","petal","smoke"][i%7],world.fxroot,Vector2(x,y),20)
		world.update_view(0)
		i += 1
		lscreen.goal(.78+.20*i/pts.size(),"Walking the road ahead of you")
		await get_tree().process_frame
		await get_tree().process_frame
	world.touring = false
	world.set_zone(keep[1],true)
	world.cam_z = 1.12
	world.snap_cam()
	world.visible = false
	if title:
		title.visible = true
		title.process_mode = Node.PROCESS_MODE_INHERIT
		title.cam.make_current()
	lscreen.goal(1.0,"Ready")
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
	world.zone = ""
	world.set_zone("village",true)
	world.zoom_t = 1.5
	world.cam_z = 1.6
	world.snap_cam()
	playing = true
	hud.shown = true
	world.pl.act.play("wake",0,false)
	black(0.0,2.0)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	world.pl.act.speed = 11
	Snd.play("sob",-8)
	await get_tree().create_timer(.05 if G.bot else 2.9).timeout
	world.pl.act.play("idle",12)
	await dlg.play("wake")
	world.zoom_t = 1.12
	begin()
	hud.area("Saint-Lune")
	await get_tree().create_timer(2.0).timeout
	hud.hint("Slide your left thumb to walk, further to run. The lantern swings.","strike")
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
	dlg.caption("The shrine remembers you.",1.6)
	G.d.hp = G.max_hp()
	G.d["deaths"] = int(G.d.get("deaths",0))+1
	var k: Keeper = world.keeper
	if k and is_instance_valid(k):
		k.active = false
		k.visible = false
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
	var p: Vector2 = World.CP.get(G.d.cp,World.CP.start)
	if G.flag("chased") and not G.flag("boss"):
		p = Vector2(13150,-481)
	var pl := world.pl
	pl.act.mat.set_shader_parameter("dissolve",0.0)
	pl.act.cape.fade = 1.0
	pl.act.lantern_on = true
	pl.act.play("idle",12)
	pl.place(p)
	pl.ctl = true
	pl.inv = 1.5
	pl.light = 1.0
	lens.clear()
	G.changed.emit()
	world.zone = ""
	Snd.cur = "x"
	world.set_zone(world.zone_at(p.x),true)
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	busy = false
	inkoff()
func to_title() -> void:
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
	lens.clear()
	lens.frost_on = false
	mem(0)
	title = Stage.new()
	vp.add_child(title)
	title.build_title()
	Snd.cur = "x"
	Snd.music("title")
	Snd.ambience("amb_wood")
	black(0,.01)
	await get_tree().process_frame
	inkoff()
	show_title()
func open_menu() -> void:
	if paused or busy or not playing or qte_ui.live or world.pl.st == "dead":
		return
	paused = true
	hud.release_all()
	get_tree().paused = true
	Snd.duck = 1.0
	menu = Menu.new()
	ui.add_child(menu)
	menu.closed.connect(func(): paused = false; get_tree().paused = false; Snd.duck = 0.0)
# --------------------------------------------------------------- modal helpers
func qte(n: int, label: String, w: float, p: Vector2, pat := "") -> bool:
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
	c.t = t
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
	var k: int = await z.done
	black(1.0,.05)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	lens.clear()
	lens.frost_on = false
	fl.queue_free()
	G.set_flag("finished")
	G.d.cp = "lake"
	G.save()
	var cr := Credits.new()
	cr.k = k
	ui.add_child(cr)
	await cr.done
	cr.queue_free()
	to_title()
func scare(kind: String) -> void:
	var t: String = {"weeper":"po_weeper","mask":"po_weeper"}[kind]
	if kind == "mask":
		Snd.play("sting",3)
		Snd.play("shade_attack",0,1.6)
	scarei.texture = FX.tex(t)
	scarei.visible = true
	scarei.modulate = Color(1.25,1.0,1.0,1)
	scarei.pivot_offset = lsize/2
	FX.shake(1.0)
	FX.buzz(260,1.0)
	lens.smear(true)
	var e := 0.0
	var T := .62 if kind == "weeper" else .34
	while e < T:
		scarei.scale = Vector2.ONE*(1.05+e*1.1)+Vector2.ONE*randf()*.05
		scarei.position = Vector2(randf_range(-26,26),randf_range(-18,18))
		scarei.modulate.a = 1.0 if int(e*28)%4 != 3 else .25
		await get_tree().process_frame
		e += get_process_delta_time()
	scarei.visible = false
	dark(1.0,.01)
	await get_tree().create_timer(.16).timeout
	dark(0.0,.25)
func dark(v: float, s: float) -> void:
	darkt = v
	darks = s
func black(v: float, s: float) -> void:
	blkt = v
	blks = maxf(.001,s)
func mem(v: float) -> void:
	memt = v
func hurt_fx() -> void:
	hurtv = 1.0
	lens.blood(.5)
func wave(p: Vector2, k := 1.0) -> void:
	if world:
		wc = world.to_uv(p)
		wr = 0.0
		wv = k
func wipe_in() -> void:
	inkv = 0
	ink.visible = true
	var t := create_tween()
	t.tween_method(func(v): ink.material.set_shader_parameter("t",v),0.0,1.0,.05 if G.bot else .7)
	await t.finished
func inkoff() -> void:
	var t := create_tween()
	t.tween_method(func(v): ink.material.set_shader_parameter("t",v),1.0,0.0,.05 if G.bot else .9)
	t.tween_callback(func(): ink.visible = false)
func cover() -> void:
	await wipe_in()
func wipe(cb: Callable) -> void:
	busy = true
	await wipe_in()
	cb.call()
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	inkoff()
	await get_tree().create_timer(.05 if G.bot else .5).timeout
func blink(cb: Callable) -> void:
	busy = true
	world.pl.set_state("hold")
	black(1.0,.12)
	await get_tree().create_timer(.2).timeout
	cb.call()
	await get_tree().process_frame
	busy = false
	black(0.0,.35)
func _process(dt: float) -> void:
	var rd := dt/maxf(.05,Engine.time_scale)
	var g := Input.get_accelerometer() if G.cfg.tilt and OS.has_feature("mobile") else Vector3.ZERO
	tilt = tilt.lerp(Vector2(clampf(g.x/6.0,-1,1),clampf((g.y+5.0)/7.0,-1,1)) if g != Vector3.ZERO else Vector2(sin(FX.t*.23),cos(FX.t*.31))*.25,1.0-exp(-rd*3.0))
	memv = lerpf(memv,memt,1.0-exp(-rd*2.5))
	wr += rd*1.5
	wv = maxf(0,wv-rd*1.3)
	hurtv = maxf(0,hurtv-rd*1.4)
	FX.fear = maxf(0,FX.fear-rd*.55)
	darkv = move_toward(darkv,darkt,rd/maxf(.01,darks))
	blkv = move_toward(blkv,blkt,rd/blks)
	blk.modulate.a = blkv
	blk.visible = blkv > .002
	var ps := pm
	ps.set_shader_parameter("mem",memv)
	ps.set_shader_parameter("wave_c",wc)
	ps.set_shader_parameter("wave_r",wr)
	ps.set_shader_parameter("wave_a",wv)
	ps.set_shader_parameter("fear",clampf(FX.fear+hurtv*.6,0,1))
	ps.set_shader_parameter("ab",hurtv*hurtv*.006+wv*.002)
	ps.set_shader_parameter("black",darkv)
	var cur: World = world if world and world.visible else (cine.st if cine.st else title)
	if cur and is_instance_valid(cur) and cur.moon_s:
		var mu := cur.moon_screen()
		find_c("ray").m.set_shader_parameter("moon_uv",mu)
		ray_v = (.80 if cur.moon_size > 5 and mu.x > -.5 and mu.x < 1.5 else 0.0)
	if world and world.visible and world.pl:
		ps.set_shader_parameter("focus",world.to_uv(world.pl.position+Vector2(0,-90)))
		lens.frost_on = world.zone == "lake" and playing and not busy
	if playing and not paused and not busy:
		G.d.time += dt
		auto_quality(rd)
	passes()
func passes() -> void:
	## switch off every render pass nobody is looking at
	var q := int(G.cfg.quality)
	var glass: bool = (menu != null and is_instance_valid(menu)) or dlg.a > .001 or (tscreen != null and is_instance_valid(tscreen)) or (world != null and world.visible and world.zone == "lake")
	var moonlit := ray_v > .01 and q > 0
	for c in chain:
		var on := true
		if c.n in ["g1","g2","g2v"]:
			on = glass
		elif c.n == "ray":
			on = moonlit
		var md := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if c.v.render_target_update_mode != md:
			c.v.render_target_update_mode = md
	pm.set_shader_parameter("ray",ray_v if moonlit else 0.0)
var ray_v := 0.0
func auto_quality(rd: float) -> void:
	## average frame time over three seconds: step down when a phone cannot hold 60, creep up only after a long calm stretch
	if not G.cfg.auto or rd > .25:
		return
	fps_t += rd
	slow_n += 1
	if fps_t < 3.0:
		return
	var ms := fps_t/slow_n*1000.0
	fps_t = 0
	slow_n = 0
	var hz := maxf(50.0,minf(60.0,DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate() > 0 else 60.0))
	if ms > 1000.0/hz*1.12:
		calm = 0
		bad += 1
		if bad >= 2 and G.cfg.quality > 0:
			bad = 0
			G.cfg.quality -= 1
			dropped = true
			resize()
			G.save_cfg()
	else:
		bad = 0
		calm += 1
		if calm > 40 and not dropped and G.cfg.quality < 2:
			calm = 0
			G.cfg.quality += 1
			resize()
var bad := 0
var calm := 0
var dropped := false
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu and is_instance_valid(menu):
			menu.close()
		elif playing and not busy:
			open_menu()
	elif w == NOTIFICATION_APPLICATION_PAUSED:
		if playing:
			G.save()
			G.save_cfg()
class TitleCard extends Control:
	var t := 0.0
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
		Main_title.draw(self,Vector2(size.x/2,size.y*.47),1.35,a)
		UI.orn(self,Vector2(size.x/2,size.y*.60),260*a,Color(.9,.3,.28,a))
		var s := "Chapter I  —  The Hollow Wood"
		draw_string(UI.fi,Vector2(size.x/2-UI.fi.get_string_size(s,0,-1,46).x/2,size.y*.70),s,0,-1,46,Color(.9,.9,.95,a))
class Main_title:
	static func draw(ci: Control, o: Vector2, k: float, a: float, left := false) -> void:
		var f := UI.ft
		var s1 := "Ma Sœur,"
		var s2 := "la Lune"
		var z := int(122*k)
		var w1 := f.get_string_size(s1,0,-1,z).x
		var w2 := UI.fi.get_string_size(s2,0,-1,z).x
		var g := 34*k
		var x := o.x if left else o.x-(w1+w2+g)/2
		for q in [[Vector2(0,5),Color(0,0,0,.6*a)],[Vector2.ZERO,Color(.95,.94,.97,a)]]:
			ci.draw_string(f,Vector2(x,o.y)+q[0],s1,0,-1,z,q[1])
			ci.draw_string(UI.fi,Vector2(x+w1+g,o.y)+q[0],s2,0,-1,z,q[1] if q[1].r < .1 else Color(.92,.20,.18,a))
class TitleUI extends Control:
	var m: Node
	var t := 0.0
	var b: Array = []
	var gone := false
	var a := 0.0
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var L := []
		if G.has_save():
			L.append(["Continue",func(): m.start(true)])
		L.append(["New Game",func(): m.start(false)])
		L.append(["Settings",func(): var q := Menu.new(); q.title = true; add_child(q)])
		for q in L:
			var c := UI.Btn.new(q[0],"",44)
			c.f = UI.fi
			c.al = 0
			add_child(c)
			b.append(c)
			var f: Callable = q[1]
			c.tapped.connect(func(): if not gone: f.call())
		resized.connect(lay)
		lay()
	func lay() -> void:
		var sf: Vector4 = m.hud.sf
		var n := b.size()
		for i in n:
			b[i].size = Vector2(400,88)
			b[i].position = Vector2(sf.x+70,size.y-sf.w-60-(n-i)*104)
	func out() -> void:
		gone = true
	func _process(d: float) -> void:
		t += d
		a = move_toward(a,0.0 if gone else 1.0,d*(2.5 if gone else 1.0))
		modulate.a = a
		for i in b.size():
			b[i].modulate.a = smoothstep(.7+i*.15,1.2+i*.15,t)
		queue_redraw()
		if gone and a <= 0:
			queue_free()
	func _draw() -> void:
		var sf: Vector4 = m.hud.sf
		var k := maxf(.3,minf(1.25,size.x/1700.0))
		Main_title.draw(self,Vector2(sf.x+70,sf.y+190*k),1.25*k,a,true)
		draw_string(UI.fi,Vector2(sf.x+78,sf.y+250*k),"Chapter I  —  The Hollow Wood",0,-1,int(40*k),Color(.88,.88,.94,a))
		var s := "18+  ·  blood, horror, sudden scares  ·  headphones"
		draw_string(UI.fn,Vector2(size.x-sf.z-UI.fn.get_string_size(s,0,-1,25).x-20,size.y-sf.w-16),s,0,-1,25,Color(.8,.8,.88,.75*a))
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
	func _process(d: float) -> void:
		u += d
		a = move_toward(a,0.0 if end and u > .1 else 1.0,d*2.5)
		queue_redraw()
		if end and a <= 0:
			done.emit()
			queue_free()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.008,.018,.82*a))
		var o := Vector2(size.x/2,size.y*.38)
		for i in 24:
			var g := i*TAU/24+FX.t*.12
			draw_line(o+Vector2.from_angle(g)*150,o+Vector2.from_angle(g)*(180+26*sin(FX.t*2+i*1.7)),Color(1,.5,.4,.5*a),2,true)
		draw_circle(o,126,Color(.35,.04,.05,.5*a),true,-1,true)
		draw_arc(o,126,0,TAU,90,Color(1,.85,.8,a),2.5,true)
		UI.icon(self,ic,o,92,Color(1,.96,.94,a),5)
		draw_string(UI.ftw,Vector2(size.x/2-UI.ftw.get_string_size(n,0,-1,74).x/2,size.y*.64),n,0,-1,74,Color(1,.93,.9,a))
		var w := minf(size.x*.7,1000)
		draw_multiline_string(UI.fb,Vector2(size.x/2-w/2,size.y*.72),t,HORIZONTAL_ALIGNMENT_CENTER,w,36,3,Color(.85,.86,.93,a))
		if u > 1.2:
			draw_string(UI.fi,Vector2(size.x/2-UI.fi.get_string_size("tap to continue",0,-1,38).x/2,size.y*.92),"tap to continue",0,-1,38,Color(1,.6,.55,a*(.6+.4*sin(FX.t*3))))
class Credits extends Control:
	signal done
	const LINK := "https://linktr.ee/VC351"
	var k := 0
	var t := 0.0
	var st := 0
	var a := 0.0
	var y0 := 0.0
	var btn: UI.Btn
	var bk: UI.Btn
	const L := [["t","End of Chapter One"],["i","The mask is on. The light above has not stopped calling."],["",""],["t","Ma Sœur, la Lune"],["h","A game by"],["n","VC351"],["n","Adnan Naous"],["",""],["h","Models and textures"],["n","Poly Haven, CC0"],["h","Characters and motion"],["n","Quaternius, CC0"],["h","Portrait base"],["n","MakeHuman, CC0"],["h","Moon map"],["n","NASA Scientific Visualization Studio"],["h","Sound library"],["n","GAME STUDIO DEV KIT, SFXMint, CC0"],["h","Score"],["n","Original, built on one lullaby in A minor"],["h","Typefaces"],["n","Cormorant Garamond, EB Garamond, OFL"],["h","Engine"],["n","Godot"],["",""],["i","Élodie will come back tomorrow night."]]
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		btn = UI.Btn.new("linktr.ee/VC351","",40)
		btn.tapped.connect(func(): OS.shell_open(LINK))
		add_child(btn)
		bk = UI.Btn.new("Back to the title","",36)
		bk.tapped.connect(func(): st = 2)
		add_child(bk)
		btn.modulate.a = 0
		bk.modulate.a = 0
		btn.visible = false
		bk.visible = false
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and t > 3.0 and st == 0:
			st = 1
	func _process(d: float) -> void:
		t += d*(60.0 if G.bot else 1.0)
		queue_redraw()
		if st == 0 and t > 6.0 and y0 < -40:
			st = 1
		if st >= 1:
			a = minf(1.0,a+d*1.1)
			btn.visible = true
			bk.visible = true
			btn.modulate.a = a
			bk.modulate.a = a
			var w := minf(size.x*.36,640.0)
			btn.size = Vector2(w,96)
			btn.position = Vector2(size.x*.5-w/2,size.y*.70)
			bk.size = Vector2(w,84)
			bk.position = Vector2(size.x*.5-w/2,size.y*.70+116)
		if st == 2 or (G.bot and a >= 1.0):
			set_process(false)
			done.emit()
	func line(f: Font, s: String, y: float, z: int, c: Color) -> void:
		draw_string(f,Vector2(size.x/2-f.get_string_size(s,0,-1,z).x/2,y),s,0,-1,z,c)
	func stat(x: float, y: float, v: String, n: String) -> void:
		var f: Font = UI.ftw
		var c := Color(.95,.94,.97,a)
		draw_string(f,Vector2(x-f.get_string_size(v,0,-1,76).x/2,y),v,0,-1,76,c)
		draw_string(UI.fi,Vector2(x-UI.fi.get_string_size(n,0,-1,30).x/2,y+46),n,0,-1,30,Color(.9,.36,.34,a))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.004,.005,.01))
		if st == 0:
			var y := size.y*.45-maxf(0,t-4.0)*62.0
			for i in L.size():
				var kd: String = L[i][0]
				var s: String = L[i][1]
				if i == 1 and k == 1:
					s = "The ice is open. Two hands are holding on, and only one is hers."
				var f: Font = {"t":UI.ftw,"h":UI.fi,"i":UI.fi}.get(kd,UI.fb)
				var z: int = {"t":80,"h":32,"i":38}.get(kd,38)
				var c := Color(.9,.36,.34) if kd == "h" else Color(.95,.94,.97)
				c.a = smoothstep(-40,160,y)*smoothstep(size.y+40,size.y-160,y)*minf(1,t)
				if s != "":
					line(f,s,y,z,c)
				y += {"t":104,"h":46,"i":70,"":46}.get(kd,64)
			y0 = y
			return
		# the card that stays: her nights in numbers, and who made this
		var o := Vector2(size.x/2,size.y*.15)
		World.draw_moon(self,o,46,4,Color(1,.36,.28,a))
		line(UI.ftw,"Ma Sœur, la Lune",size.y*.33,72,Color(.95,.94,.97,a))
		line(UI.fi,"A game by VC351, Adnan Naous",size.y*.33+52,36,Color(.88,.84,.90,a))
		var mn := int(G.d.time/60.0)
		var g := minf(size.x*.19,330.0)
		var y2 := size.y*.52
		stat(size.x/2-g*1.5,y2,"%d:%02d" % [mn,int(G.d.time)%60],"time in the Hollow")
		stat(size.x/2-g*.5,y2,str(int(G.d.get("deaths",0))),"times the lake took you")
		stat(size.x/2+g*.5,y2,"%d / 16" % G.d.shards.size(),"memories returned")
		stat(size.x/2+g*1.5,y2,"Mask" if k == 0 else "Ice","your choice")
