extends Node
## Wind field, camera trauma, hit-stop, haptics, shared textures and particles.
var wind := 0.0
var wind_base := 0.35
var gust := 0.0
var t := 0.0
var cam := Vector2.ZERO
var trauma := 0.0
var fear := 0.0
var tex_cache := {}
var stop_t := 0.0
var windy: Array = []
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += minf(dt, 0.05)
	gust = maxf(0, gust - dt*0.5)
	var w := sin(t*0.37)*0.30 + sin(t*0.83+1.3)*0.20 + sin(t*1.9+0.4)*0.10 + pow(maxf(0, sin(t*0.21)), 6.0)*0.75
	wind = lerpf(wind, -(wind_base*(0.75+w) + gust), 1.0-exp(-dt*2.2))
	RenderingServer.global_shader_parameter_set("wind", wind)
	trauma = maxf(0, trauma - dt*1.35)
	for i in range(windy.size()-1, -1, -1):
		var p = windy[i]
		if not is_instance_valid(p):
			windy.remove_at(i)
			continue
		if p is GPUParticles2D:
			var pm: ParticleProcessMaterial = p.process_material
			var gx: float = p.get_meta("w")*wind
			if absf(pm.gravity.x-gx) > 2.0:
				pm.gravity = Vector3(gx,pm.gravity.y,0)
		else:
			p.gravity.x = p.get_meta("w")*wind
	if stop_t > 0:
		stop_t -= dt/maxf(0.05, Engine.time_scale)
		if stop_t <= 0:
			Engine.time_scale = 1.0
func local_wind(x: float) -> float:
	return wind*(1.0+0.45*sin(t*2.3+x*0.006)+0.2*sin(t*5.1+x*0.017))
func shake(a: float) -> void:
	trauma = minf(1.0, maxf(trauma, a)) if G.cfg.shake else 0.0
func hitstop(s := 0.06, scale := 0.05) -> void:
	Engine.time_scale = scale
	stop_t = s
var felt := 0               # milliseconds of vibration asked for (tests)
func buzz(ms := 18, amp := 0.4) -> void:
	if G.cfg.haptics:
		felt += ms
	if G.cfg.haptics and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amp)
	if G.cfg.haptics:
		Desk.rumble(ms,amp)
func tex(n: String) -> Texture2D:
	var t0 = tex_cache.get(n)
	if t0 != null:
		if Stream.I:
			Stream.I.hot[n] = true
		return t0
	if Stream.I:      # most pictures are shells whose pixels come and go (Stream.gd)
		t0 = Stream.I.tex(n)
		if t0 != null:
			return t0
	if tex_cache.get(n) == null:
		var compact := Stream.compact_fallback(n)
		if compact != null:
			tex_cache[n] = compact
			return compact
		var p := "res://tex/%s.png" % n
		if ResourceLoader.exists(p):
			tex_cache[n] = load(p)
		else:
			push_warning("missing art: "+n)
			tex_cache[n] = blank()
	return tex_cache[n]
var _blank: Texture2D
func blank() -> Texture2D:
	## stands in for art that is not rendered yet, so nothing downstream ever meets a null texture
	if _blank == null:
		_blank = ImageTexture.create_from_image(Image.create(4,4,false,Image.FORMAT_RGBA8))
	return _blank
func shader(n: String) -> Shader:
	if not tex_cache.has("s_"+n):
		tex_cache["s_"+n] = load("res://shaders/%s.gdshader" % n)
		Q.dress(tex_cache["s_"+n])
	return tex_cache["s_"+n]
func mat(n: String, u := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(n)
	for k in u:
		m.set_shader_parameter(k, u[k])
	return m
var addm: CanvasItemMaterial
func add_mat() -> CanvasItemMaterial:
	if addm == null:
		addm = CanvasItemMaterial.new()
		addm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		addm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return addm
func ramp(cols: Array, offs: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	return g
func curve(pts: Array) -> Curve:
	var c := Curve.new()
	for p in pts:
		c.add_point(p)
	return c
func parts(kind: String, amount := 0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	if OS.has_feature("editor") and "--frame-pacing-visual-proof" in OS.get_cmdline_user_args():
		p.use_fixed_seed = true
		p.seed = hash(kind)
	var U := CanvasItemMaterial.new()
	U.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	p.material = U
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	match kind:
		"fire": # fireflies
			p.texture = tex("dot")
			p.amount = 34
			p.lifetime = 7
			p.preprocess = 7
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(1300,330)
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 8
			p.initial_velocity_max = 34
			p.spread = 180
			p.angular_velocity_min = -90
			p.angular_velocity_max = 90
			p.orbit_velocity_min = -0.02
			p.orbit_velocity_max = 0.02
			p.scale_amount_min = 0.03
			p.scale_amount_max = 0.09
			p.color_ramp = ramp([Color(1,.75,.35,0),Color(1,.7,.3,1),Color(1,.55,.2,.2),Color(1,.75,.35,1),Color(1,.6,.2,0)],[0,.2,.45,.7,1])
			p.material = add_mat()
		"leaf":
			p.texture = tex("leaf")
			p.amount = 44
			p.lifetime = 9
			p.preprocess = 9
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(1500,60)
			p.gravity = Vector2(0,26)
			p.set_meta("w", 190.0)
			windy.append(p)
			p.direction = Vector2(-1,.4)
			p.spread = 40
			p.initial_velocity_min = 20
			p.initial_velocity_max = 90
			p.angular_velocity_min = -190
			p.angular_velocity_max = 190
			p.angle_max = 360
			p.damping_min = 4
			p.damping_max = 10
			p.scale_amount_min = .16
			p.scale_amount_max = .5
			p.color = Color(.16,.085,.07)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,1),Color(1,1,1,0)],[0,.08,.85,1])
			p.tangential_accel_min = -34
			p.tangential_accel_max = 34
		"dust":
			p.texture = tex("dot")
			p.amount = 60
			p.lifetime = 8
			p.preprocess = 8
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(1300,560)
			p.gravity = Vector2(0,-3)
			p.set_meta("w", 26.0)
			windy.append(p)
			p.initial_velocity_min = 4
			p.initial_velocity_max = 20
			p.spread = 180
			p.scale_amount_min = .008
			p.scale_amount_max = .03
			p.color = Color(.95,.55,.45,.55)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)],[0,.5,1])
			p.material = add_mat()
		"bokeh":
			p.texture = tex("dot")
			p.amount = 16
			p.lifetime = 10
			p.preprocess = 10
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(1200,480)
			p.gravity = Vector2(0,-4)
			p.set_meta("w",70.0)
			windy.append(p)
			p.initial_velocity_min = 5
			p.initial_velocity_max = 24
			p.spread = 180
			p.scale_amount_min = .07
			p.scale_amount_max = .24
			p.color = Color(1.0,.62,.45,.10)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)],[0.0,.5,1.0])
		"splash":
			p.texture = tex("dot")
			p.amount = 9
			p.lifetime = .45
			p.one_shot = true
			p.explosiveness = 1.0
			p.gravity = Vector2(0,1100)
			p.direction = Vector2(0,-1)
			p.spread = 62
			p.initial_velocity_min = 70
			p.initial_velocity_max = 230
			p.scale_amount_min = .012
			p.scale_amount_max = .030
			p.color = Color(.95,.55,.55,.75)
		"snow":
			p.texture = tex("dot")
			p.amount = 170
			p.lifetime = 7
			p.preprocess = 7
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(1900,30)
			p.gravity = Vector2(0,30)
			p.set_meta("w", 260.0)
			windy.append(p)
			p.direction = Vector2(-.6,1)
			p.spread = 24
			p.initial_velocity_min = 90
			p.initial_velocity_max = 220
			p.scale_amount_min = .015
			p.scale_amount_max = .06
			p.color = Color(.80,.72,.78,.8)
			p.tangential_accel_min = -24
			p.tangential_accel_max = 24
		"ember":
			p.texture = tex("dot")
			p.amount = 20
			p.lifetime = 2.4
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 9
			p.gravity = Vector2(0,-60)
			p.set_meta("w", 120.0)
			windy.append(p)
			p.initial_velocity_min = 8
			p.initial_velocity_max = 44
			p.spread = 60
			p.direction = Vector2(0,-1)
			p.scale_amount_min = .012
			p.scale_amount_max = .04
			p.color_ramp = ramp([Color(1,.85,.5,1),Color(1,.45,.12,1),Color(.8,.1,.05,0)],[0,.5,1])
			p.material = add_mat()
		"step":
			p.texture = tex("smoke")
			p.amount = 7
			p.lifetime = .6
			p.one_shot = true
			p.explosiveness = .92
			p.gravity = Vector2(0,-30)
			p.direction = Vector2(0,-1)
			p.spread = 80
			p.initial_velocity_min = 20
			p.initial_velocity_max = 80
			p.damping_min = 90
			p.damping_max = 120
			p.scale_amount_min = .06
			p.scale_amount_max = .2
			p.scale_amount_curve = curve([Vector2(0,.4),Vector2(1,1)])
			p.color = Color(.42,.36,.40,.34)
			p.color_ramp = ramp([Color(1,1,1,1),Color(1,1,1,0)],[0,1])
		"flare":
			p.texture = tex("dot")
			p.amount = 60
			p.lifetime = 1.0
			p.one_shot = true
			p.explosiveness = .98
			p.gravity = Vector2(0,-40)
			p.spread = 180
			p.initial_velocity_min = 160
			p.initial_velocity_max = 700
			p.damping_min = 500
			p.damping_max = 900
			p.scale_amount_min = .02
			p.scale_amount_max = .08
			p.color_ramp = ramp([Color(1,1,.9,1),Color(1,.72,.38,1),Color(1,.35,.15,0)],[0,.35,1])
			p.material = add_mat()
		"shard":
			p.texture = tex("shard")
			p.amount = 16
			p.lifetime = 1.3
			p.one_shot = true
			p.explosiveness = 1.0
			p.gravity = Vector2(0,1100)
			p.direction = Vector2(0,-1)
			p.spread = 80
			p.initial_velocity_min = 160
			p.initial_velocity_max = 540
			p.angular_velocity_min = -700
			p.angular_velocity_max = 700
			p.scale_amount_min = 0.050
			p.scale_amount_max = 0.210
			p.color = Color(.85,.82,.88)
			p.color_ramp = ramp([Color(1,1,1,1),Color(1,1,1,1),Color(1,1,1,0)],[0,.7,1])
		"wisp":
			p.texture = tex("dot")
			p.amount = 16
			p.lifetime = 1.1
			p.one_shot = true
			p.explosiveness = .9
			p.gravity = Vector2(0,-260)
			p.spread = 180
			p.initial_velocity_min = 60
			p.initial_velocity_max = 420
			p.damping_min = 240
			p.damping_max = 520
			p.tangential_accel_min = -240
			p.tangential_accel_max = 240
			p.scale_amount_min = .04
			p.scale_amount_max = .20
			p.color = Color(.62,.80,1.0)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,.9),Color(.6,.7,1,0)],[0,.12,1])
			p.material = add_mat()
		"moth":
			p.texture = tex("moth_a")
			p.amount = 16
			p.lifetime = .9
			p.one_shot = true
			p.explosiveness = .8
			p.gravity = Vector2(0,-160)
			p.spread = 180
			p.initial_velocity_min = 60
			p.initial_velocity_max = 330
			p.damping_min = 160
			p.damping_max = 260
			p.angle_max = 360
			p.angular_velocity_min = -200
			p.angular_velocity_max = 200
			p.scale_amount_min = .07
			p.scale_amount_max = .2
			p.color_ramp = ramp([Color(.8,.88,1,1),Color(.7,.8,1,.9),Color(.6,.7,1,0)],[0,.6,1])
		"smoke":
			p.texture = tex("smoke")
			p.amount = 16
			p.lifetime = 1.5
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(18,60)
			p.gravity = Vector2(0,-50)
			p.set_meta("w", 110.0)
			windy.append(p)
			p.initial_velocity_min = 4
			p.initial_velocity_max = 26
			p.spread = 180
			p.angle_max = 360
			p.angular_velocity_min = -40
			p.angular_velocity_max = 40
			p.scale_amount_min = .16
			p.scale_amount_max = .42
			p.scale_amount_curve = curve([Vector2(0,.4),Vector2(1,1)])
			p.color = Color(.012,.010,.02,.85)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)],[0,.25,1])
		"blood":
			p.texture = tex("drop")
			p.amount = 20
			p.lifetime = 1.0
			p.one_shot = true
			p.explosiveness = .96
			p.gravity = Vector2(0,1500)
			p.initial_velocity_min = 140
			p.initial_velocity_max = 640
			p.scale_amount_min = .10
			p.scale_amount_max = .42
			p.particle_flag_align_y = true
			p.color = Color(.40,.012,.014)
			p.color_ramp = ramp([Color(1,1,1,1),Color(1,1,1,1),Color(1,1,1,0)],[0,.75,1])
		"ice":
			p.texture = tex("shard")
			p.amount = 34
			p.lifetime = 1.2
			p.one_shot = true
			p.explosiveness = .95
			p.gravity = Vector2(0,1500)
			p.direction = Vector2(0,-1)
			p.spread = 50
			p.initial_velocity_min = 260
			p.initial_velocity_max = 900
			p.angular_velocity_min = -600
			p.angular_velocity_max = 600
			p.scale_amount_min = 0.042
			p.scale_amount_max = 0.275
			p.color = Color(.72,.70,.82,.95)
			p.color_ramp = ramp([Color(1,1,1,1),Color(1,1,1,0)],[.5,1])
		"beam":
			p.texture = tex("dot")
			p.amount = 16
			p.lifetime = 6
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(120,320)
			p.gravity = Vector2(0,4)
			p.initial_velocity_min = 3
			p.initial_velocity_max = 14
			p.spread = 180
			p.scale_amount_min = .010
			p.scale_amount_max = .028
			p.color = Color(1,.72,.62,.7)
			p.color_ramp = ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)],[0,.5,1])
			p.material = add_mat()
		"page":
			p.texture = tex("page")
			p.amount = 8
			p.lifetime = 1.5
			p.one_shot = true
			p.explosiveness = .9
			p.gravity = Vector2(0,110)
			p.direction = Vector2(0,-1)
			p.spread = 90
			p.initial_velocity_min = 70
			p.initial_velocity_max = 330
			p.damping_min = 120
			p.damping_max = 220
			p.angular_velocity_min = -420
			p.angular_velocity_max = 420
			p.angle_max = 360
			p.scale_amount_min = .10
			p.scale_amount_max = .24
			p.color_ramp = ramp([Color(.86,.88,1,1),Color(.72,.78,1,1),Color(.5,.6,1,0)],[0,.6,1])
		"petal":
			p.texture = tex("leaf")
			p.amount = 14
			p.lifetime = 1.6
			p.one_shot = true
			p.explosiveness = .9
			p.gravity = Vector2(0,60)
			p.direction = Vector2(0,-1)
			p.spread = 80
			p.initial_velocity_min = 60
			p.initial_velocity_max = 230
			p.damping_min = 60
			p.damping_max = 100
			p.angular_velocity_min = -260
			p.angular_velocity_max = 260
			p.scale_amount_min = .1
			p.scale_amount_max = .3
			p.color = Color(.7,.82,1)
			p.color_ramp = ramp([Color(1,1,1,1),Color(1,1,1,0)],[.4,1])
			p.material = add_mat()
	if amount > 0:
		p.amount = amount
	p.set_meta("base",p.amount)
	p.amount = maxi(1,int(p.amount*float(Q.v("parts"))))
	return p
func gparts(kind: String, amount := 0) -> GPUParticles2D:
	## ambient emitters simulated on the GPU: same look as parts(), no per-frame CPU cost
	var c := parts(kind,amount)
	windy.erase(c)
	var p := GPUParticles2D.new()
	if OS.has_feature("editor") and "--frame-pacing-visual-proof" in OS.get_cmdline_user_args():
		p.use_fixed_seed = true
		p.seed = hash(kind)
	var m := ParticleProcessMaterial.new()
	p.texture = c.texture
	p.material = c.material
	p.amount = c.amount
	p.set_meta("base",c.get_meta("base",c.amount))
	p.lifetime = c.lifetime
	p.preprocess = 0.0
	p.randomness = .4
	p.visibility_rect = Rect2(-2600,-1800,5200,3600)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.particle_flag_disable_z = true
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(c.emission_rect_extents.x,c.emission_rect_extents.y,1)
	m.direction = Vector3(c.direction.x,c.direction.y,0)
	m.spread = c.spread
	m.gravity = Vector3(c.gravity.x,c.gravity.y,0)
	m.initial_velocity_min = c.initial_velocity_min
	m.initial_velocity_max = c.initial_velocity_max
	m.angular_velocity_min = c.angular_velocity_min
	m.angular_velocity_max = c.angular_velocity_max
	m.angle_min = 0
	m.angle_max = c.angle_max
	m.damping_min = c.damping_min
	m.damping_max = c.damping_max
	m.scale_min = c.scale_amount_min
	m.scale_max = c.scale_amount_max
	m.tangential_accel_min = c.tangential_accel_min
	m.tangential_accel_max = c.tangential_accel_max
	m.color = c.color
	if c.color_ramp:
		var gt := GradientTexture1D.new()
		gt.gradient = c.color_ramp
		gt.width = 64
		m.color_ramp = gt
	p.process_material = m
	if c.has_meta("w"):
		p.set_meta("w",c.get_meta("w"))
		windy.append(p)
	c.free()
	return p
func burst(kind: String, parent: Node, pos: Vector2, z := 20, amount := 0) -> void:
	var p := parts(kind, amount)
	p.position = pos
	p.z_index = z
	parent.add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime*1.6+0.3, false).timeout.connect(p.queue_free)
var lt: Texture2D
func light(col: Color, energy: float, radius: float, shadow := false) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = tex("light")
	l.color = col
	l.energy = energy
	l.texture_scale = radius/256.0
	l.height = 60
	l.shadow_enabled = shadow
	l.range_z_min = -1024
	l.range_z_max = 1024
	l.range_item_cull_mask = 1
	if shadow:
		l.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		l.shadow_filter_smooth = 3.0
		l.shadow_color = Color(0,0,0,.55)
	return l
func glow(col: Color, radius: float, tx := "dot") -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(tx)
	s.material = add_mat()
	s.modulate = col
	s.scale = Vector2.ONE*radius/128.0*(0.5 if tx=="ring" else 1.0)
	s.light_mask = 0
	return s
