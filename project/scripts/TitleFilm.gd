class_name TitleFilm extends Stage
## The first picture of the game: a film (clip/title.ogv, made by source/art/bl) that runs in a loop, with fog and snow of the game
## in front of it and a little depth when the phone is tilted. It is shown inside the world's own picture, so the lens, the grain and
## the blur behind the menus are the same as everywhere. Without the film, or when it does not start, the living scene stands there.
const FILE := "res://clip/title.ogv"
const MID := Vector2(.655,.50)     # the girl and the moon: on a narrow screen they stand right of the name
const LENS := {"bloom":.30,"paint":.22,"lift":Vector3(.004,.006,.012),"grain":.026}
var was := {}
var film := false
var vid: VideoStreamPlayer
var scr: TextureRect
var fm: ShaderMaterial
var lay_: CanvasLayer
var fog: Array = []
var bits: Loader.Scene
var show_v := 0.0
var push_t := 0.0
var push_v := 0.0
var wait := 0.0
static func path() -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--film="):       # tests: any other film
			return "res://clip/%s.ogv" % x.substr(7)
	return FILE
static func make() -> Stage:
	return TitleFilm.new() if ResourceLoader.exists(path()) and DisplayServer.get_name() != "headless" and not G.bot and not "--living" in OS.get_cmdline_user_args() else Stage.new()
func build_title() -> void:
	view = G.main.lsize
	vid = VideoStreamPlayer.new()
	vid.stream = load(path())
	if vid.stream == null:
		super.build_title()
		return
	film = true
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	fxroot = Node2D.new()
	add_child(fxroot)
	lay_ = CanvasLayer.new()
	add_child(lay_)
	vid.loop = true
	vid.volume_db = -80.0
	vid.visible = false
	lay_.add_child(vid)
	scr = TextureRect.new()
	scr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scr.stretch_mode = TextureRect.STRETCH_SCALE
	scr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fm = FX.mat("front")
	scr.material = fm
	lay_.add_child(scr)
	# fog of the game over the fog of the film: three sheets, each a little nearer
	for q in [[.60,.30,.34,.7],[.80,.26,.40,1.2],[1.02,.30,.55,2.0]]:
		var c := ColorRect.new()
		c.material = FX.mat("lsmist",{"col":Color(.075,.10,.165),"k":q[2],"sp":q[3],"seed":q[0]*7.0})
		lay_.add_child(c)
		fog.append([c,q[0],q[1],q[3]])
	bits = Loader.Scene.new()
	lay_.add_child(bits)
	for k in ["snow","dust"]:
		var a := Loader.Air.new()
		a.kind = k
		a.sc = bits
		bits.add_child(a)
	for k in LENS:      # a film needs less of everything the lens does to a drawing
		was[k] = G.main.pm.get_shader_parameter(k)
		G.main.pm.set_shader_parameter(k,LENS[k])
	vid.play()
	scr.texture = vid.get_video_texture()
	quality()
func push() -> void:
	## the way into the game: the lens goes in, and the fog comes to meet it
	push_t = 1.0
func quality() -> void:
	if not film:
		super.quality()
		return
	# The video already contains light and fog; extra overlays on weak phones
	# need not consume three full-screen shader passes every frame.
	var overlays := int(Q.v("title_fog")) if OS.has_feature("mobile") else 3
	for i in fog.size():
		fog[i][0].visible = i < overlays
	if bits:
		for a in bits.get_children():
			a.visible = not OS.has_feature("mobile") or Q.n() >= 2 or a.kind == "snow"
			a.set_process(a.visible)
func fit() -> void:
	scr.size = view
	fm.set_shader_parameter("asp",view.x/view.y)
	var a := view.x/view.y
	var f := 16.0/9.0
	var s := Vector2(minf(1.0,a/f),minf(1.0,f/a))       # cover: the part of the film this screen can show
	var o := Vector2(clampf(MID.x-s.x*.70,0.0,1.0-s.x),clampf(MID.y-s.y*.5,0.0,1.0-s.y))
	fm.set_shader_parameter("crop",Vector4(o.x,o.y,s.x,s.y))
	bits.view = view
func _process(dt: float) -> void:
	if not film:
		super._process(dt)
		return
	var rd := minf(dt,.05)
	t += rd
	fit()
	if vid.stream_position > 0.0 or show_v > 0.0:
		show_v = move_toward(show_v,1.0,rd/2.2)
	else:
		wait += rd
		if wait > 4.0:                # this phone cannot play it: the living scene takes over
			give_up()
			return
	push_v = lerpf(push_v,push_t,1.0-exp(-rd*1.5))
	var tl: Vector2 = G.main.tilt
	bits.tilt = tl
	fm.set_shader_parameter("show",show_v)
	fm.set_shader_parameter("push",push_v)
	fm.set_shader_parameter("tilt",tl)
	var y := view.y
	for q in fog:
		if not q[0].visible:
			continue
		var h: float = y*q[2]*2.2*(1.0+.5*push_v)
		q[0].size = Vector2(view.x*1.30,h)
		q[0].position = Vector2(-view.x*.15+tl.x*22.0*q[3]+sin(t*.11*q[3])*view.x*.02,y*q[1]-h*.5+tl.y*7.0*q[3]-y*.10*push_v)
		q[0].modulate.a = show_v*(1.0+.8*push_v)
	bits.modulate.a = show_v
	G.main.ray_v = 0.0
	# the film is already the colour it should be: the lens only adds its glow and its grain
	G.main.pm.set_shader_parameter("expo",.98*float(G.cfg.bright))
func _exit_tree() -> void:
	if film:
		lens_back()
func lens_back() -> void:
	for k in was:
		if was[k] != null:
			G.main.pm.set_shader_parameter(k,was[k])
	was.clear()
	UI.apply()
func give_up() -> void:
	film = false
	lay_.queue_free()
	fog.clear()
	lens_back()
	super.build_title()
	super.quality()
