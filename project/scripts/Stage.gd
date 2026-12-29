class_name Stage extends World
## Small dioramas made from the same world pieces: title, loading, intro, memories.
var A: Dictionary = {}
var zc := 1.0
var t := 0.0
var pan := Vector2.ZERO
var pan_v := Vector2.ZERO
var zv := 0.0
var baseo := Vector2(0,-300)
var scroll_v := 0.0
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func base(muv: Vector2, ms: float, z: String) -> void:
	var q = ZN[z]
	sky = ColorRect.new()
	sky.z_index = -100
	skym = FX.mat("sky",{"top":q.sky[0],"mid":q.sky[1],"low":q.sky[2]})
	sky.material = skym
	sky.light_mask = 0
	add_child(sky)
	moon_uv = muv
	moon_size = ms
	moon_g = FX.glow(Color(.95,.24,.16,.30),900)
	moon_g.z_index = -99
	add_child(moon_g)
	moon_s = Sprite2D.new()
	moon_s.texture = FX.tex("moon")
	moon_s.material = FX.mat("moon")
	moon_s.z_index = -99
	moon_s.light_mask = 0
	add_child(moon_s)
	RenderingServer.global_shader_parameter_set("amb",q.amb)
	RenderingServer.global_shader_parameter_set("moon",q.moon)
	RenderingServer.global_shader_parameter_set("moon_dir",Vector2(.5 if muv.x > .5 else -.5,.7))
	RenderingServer.global_shader_parameter_set("lan",Vector3.ZERO)
	fxroot = Node2D.new()
	add_child(fxroot)
	cam = Camera2D.new()
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	add_child(cam)
	cam.make_current()
	follow = Node2D.new()
	add_child(follow)
func forest(n0 := -2, sd := 4, dens := 1.0, bare := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var L := layer(.04,-90,.03)
	for i in range(n0,3):
		bgs(L,"mount",i*2040.0,190,1.0,{"fog":.86,"bright":.14,"fog_col":Color(.158,.209,.303)})
	L = layer(.10,-84,.06)
	for i in range(n0,3):
		bgs(L,"conif_b",i*2044.0-300,200,1.0,{"fog":.80,"bright":.12,"fog_col":Color(.131,.173,.251),"sway":.002})
	fogq(L,-4000,5000,220,460,.6,Color(.057,.076,.109),Color(.105,.135,.205),.6)
	L = layer(.2,-78,.15)
	for i in range(n0,3):
		bgs(L,"conif_a",i*2040.0-700,215,1.0,{"fog":.68,"bright":.12,"fog_col":Color(.106,.140,.203),"sway":.004})
	fogq(L,-4000,5000,260,520,.6,Color(.050,.067,.097),Color(.105,.135,.205),.9)
	var T := ["fir_a","tree_b","fir_c","tree_d","fir_b","tree_a","tree_e","tree_c"]
	for q in [[.42,-66,.7,.28,.26,24],[.70,-56,1.0,.10,.30,16]]:
		L = layer(q[0],q[1],q[0]*.8)
		for i in int(q[5]*dens):
			var x: float = -2600.0+i*(5200.0/(q[5]*dens))+rng.randf_range(-70,70)
			if absf(x) < bare*q[0]:
				continue
			bgs(L,T[rng.randi()%8],x,95+rng.randf_range(0,30),q[2]*rng.randf_range(.85,1.15),{"fog":q[3],"bright":q[4],"fog_col":Color(.029,.038,.055),"sway":.010,"rim":.9},rng.randf()<.5)
		fogq(L,-4000,4000,200,380,.62,Color(.052,.069,.100),Color(.105,.135,.205),1.3)
func hill(kind := "forest", w := 3000.0, y := 0.0) -> void:
	ground(kind,[Vector2(-w,y+30),Vector2(-w*.4,y+10),Vector2(0,y),Vector2(w*.4,y+12),Vector2(w,y+34)],false,false,.6)
func ice(y := 0.0, w := 4000.0) -> void:
	var q := ColorRect.new()
	q.position = Vector2(-w,y-60)
	q.size = Vector2(w*2,560)
	q.material = FX.mat("ice",{"len":w*2,"scr":G.main.blur_tex()})
	q.z_index = -2
	q.light_mask = 0
	add_child(q)
	grounds.append({"pts":PackedVector2Array([Vector2(-w,y),Vector2(w,y)]),"x0":-w,"x1":w,"kind":"ice"})
	A["ice"] = q
func actor(id: String, sheet: String, x: float, f: float, an: String, fps := 12.0, lan_ := false, z := 5) -> Actor:
	var a := Actor.new(sheet)
	a.position = Vector2(x,gy(x))
	a.face = f
	a.z_index = z
	add_child(a)
	if lan_:
		a.add_lantern(true)
	a.play(an,fps)
	A[id] = a
	return a
func fx(k: String, p := Vector2.ZERO, z := 9) -> void:
	var q := FX.gparts(k)
	q.position = p
	q.z_index = z
	q.local_coords = false
	q.emitting = true
	follow.add_child(q)
func start_cam(p: Vector2, z: float) -> void:
	cam_pos = p
	zc = z
	frame(0)
func frame(dt: float) -> void:
	t += dt
	# moves breathe in and out instead of starting like a machine
	var e := smoothstep(0.0,1.6,t)
	cam_pos += pan_v*dt*e+Vector2(cos(t*.61)*2.2,sin(t*.83)*1.6)*dt*e
	zc += zv*dt*e*(1.0+.35*sin(t*.5))
	var fit := maxf(1.0,maxf(view.y/1080.0, view.x/2560.0))
	cam_z = zc*fit
	update_view(dt)
	var L = A.get("lan")
	if L and is_instance_valid(L) and L.lan:
		RenderingServer.global_shader_parameter_set("lan",Vector3(L.lan.global_position.x,L.lan.global_position.y+30,1.0 if L.lantern_on else 0.0))
	for l in amb_l:
		l.offset = Vector2(sin(FX.t*7)*3,cos(FX.t*9)*3)
func _process(dt: float) -> void:
	frame(dt)
static func title() -> Stage:
	var s := Stage.new()
	s.set_meta("k","title")
	return s
func build_title() -> void:
	view = G.main.lsize
	base(Vector2(.66,.36),560,"lake")
	forest(-2,9,1.0,700)
	hill()
	prop("tree_b",-980,18,1.15,-6,false,.010)
	prop("tree_e",1180,20,1.0,-6,true,.010)
	prop("grave_a",-420,0,.9,-4)
	prop("rocks_a",-250,6,.49,-4,true)
	prop("rocks_a",620,14,.8,-3)
	prop("rocks_b",840,14,.42,-4)
	grass(-2200,2200,42,30,92,4,-2,5,.3,.9)
	sod(-2300,2300,44,11)
	grass(-2200,2200,30,40,120,12,44,6,.3,.55)
	A["lan"] = actor("m","margaux",190,1,"idle",11,true)
	shaft(self,350,-1150,560,1400,.36,.8,-5)
	shaft(self,-500,-1150,480,1400,.36,.55,7)
	fogq(self,-3000,3000,120,360,.62,Color(.052,.069,.100),Color(.105,.135,.205),1.5,7)
	var L := layer(1.35,40,1.1)
	for x in [-1500,-820,1050,1700]:
		bgs(L,"fg_grass",x,300,1.1,{"fog":0.0,"bright":.03,"lod":2.0,"sway":.05})
		bgs(L,"tree_c",-1500,420,2.0,{"fog":0.0,"bright":.02,"lod":3.0,"sway":.01})
		bgs(L,"shrub",1500,330,2.0,{"fog":0.0,"bright":.02,"lod":3.0,"sway":.02})
	fx("leaf",Vector2(300,-560))
	fx("dust",Vector2(0,-120))
	fx("fire",Vector2(0,60),8)
	start_cam(Vector2(60,-250),1.06)
