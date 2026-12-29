class_name Keep extends Node2D
## The Stair of Nine Nights: a castle built in real three dimensions behind and in front of her.
## One metre there is a hundred pixels here, and the glass of the 3D camera sits exactly where the 2D camera sits,
## so her feet stand on real steps, and the lantern in her hand throws the shadow of every pillar on the far wall.
const K0 := 60000.0
const BACK := -7.4          # the far wall, in metres
const LAND := -500.0
const LOW := -100.0
const GL := [[-60.0,0.0],[900.0,0.0],[1900.0,-500.0],[3500.0,-500.0],[4300.0,-100.0],[5900.0,-100.0],[6700.0,-500.0],[7560.0,-500.0]]
const FOV := 32.0
var w: World
var vb: SubViewport
var vf: SubViewport
var cb: Camera3D
var cf: Camera3D
var root: Node3D
var tb: TextureRect
var tf: TextureRect
var lamp: OmniLight3D
var env: Environment
var sun_: DirectionalLight3D
var mats := {}
var wins: Array = []         # window glass that changes with the night
var hours: Array = [null,null,null]
var candles: Array = []
var glow: Array = []
var hand: Node3D
var gate: Node3D
var gate_b: StaticBody2D
var ivy: Array = []          # colliders that only exist when the seed was watered
var sta: Array = []
var cart: Cart
var cartl: OmniLight3D
var cartm: Node3D
var ready_ := false
var t := 0.0
var gy_ := 0.0
var seal: MeshInstance3D
# ------------------------------------------------------------------ helpers
func hour() -> int:
	return clampi(int(G.d.get("hour",2)),0,2)
func gyk(x: float) -> float:
	for i in GL.size()-1:
		if x <= GL[i+1][0]:
			return lerpf(GL[i][1],GL[i+1][1],clampf((x-GL[i][0])/(GL[i+1][0]-GL[i][0]),0,1))
	return GL[GL.size()-1][1]
func tx(n: String) -> Texture2D:
	var p := "res://tex3/"+n
	return load(p) if ResourceLoader.exists(p) else null
func mat(n: String, sc := .5, tint := Color(1,1,1), rough := 1.0, bump := 1.0, own := false) -> ShaderMaterial:
	var k := "%s|%s|%s|%s|%s" % [n,sc,tint,rough,own]
	if mats.has(k):
		return mats[k]
	var o := {"alb_t":tx(n+"_d.jpg"),"nrm_t":tx(n+"_n.jpg"),"rgh_t":tx(n+"_r.jpg"),"tint":tint,"sc":sc,"rough":rough,"bump":bump*1.25}
	match n:
		"dark_paneled_wood": o.merge({"wood":1.0,"moss":0.0,"wet":.2})
		"monastery_stone_floor": o.merge({"moss":.42,"wet":1.0})
		"castle_wall_slates": o.merge({"moss":.62,"wet":.8})
		"medieval_blocks_05": o.merge({"moss":.55,"wet":.6})
	if own:
		o.merge({"local":1.0,"moss":.35},true)
	mats[k] = FX.mat("stone3",o)
	return mats[k]
var hull: StandardMaterial3D
func toon(m: StandardMaterial3D, _line := true) -> void:
	## it was a printed page once. Now light falls on it the way it falls on real things
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.metallic_specular = .40
	m.next_pass = null
func plain(c: Color, rough := .6, metal := 0.0, em := Color(0,0,0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if em.r+em.g+em.b > 0:
		m.emission_enabled = true
		m.emission = em
	toon(m,em.r+em.g+em.b <= 0)
	return m
func mi(mesh: Mesh, m: Material, p: Vector3, par: Node3D = null, near := false) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = m
	o.position = p
	o.layers = 2 if near else 1
	(par if par else root).add_child(o)
	if near:
		near_x.append(p.x)
	return o
func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: Material, par: Node3D = null, near := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = Vector3(absf(x1-x0),absf(y1-y0),absf(z1-z0))
	return mi(b,m,Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),par,near)
func cyl(p: Vector3, r0: float, r1: float, h: float, m: Material, par: Node3D = null, near := false, seg := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return mi(c,m,p+Vector3(0,h*.5,0),par,near)
func tube(pts: Array, r: float, m: Material, par: Node3D = null, near := false, seg := 8) -> MeshInstance3D:
	## a bent bar: ribs of the vault, rails, chains, ivy
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in n:
		var d: Vector3 = (pts[mini(i+1,n-1)]-pts[maxi(i-1,0)]).normalized()
		var s := d.cross(Vector3(0.02,.03,1)).normalized()
		var u := s.cross(d)
		for k in seg:
			var a := TAU*k/seg
			var o := s*cos(a)+u*sin(a)
			st.set_normal(o)
			st.set_uv(Vector2(float(k)/seg,float(i)*.3))
			st.add_vertex(pts[i]+o*r)
	for i in n-1:
		for k in seg:
			var a := i*seg+k
			var b := i*seg+(k+1)%seg
			for q in [a,a+seg,b,b,a+seg,b+seg]:
				st.add_index(q)
	return mi(st.commit(),m,Vector3.ZERO,par,near)
func model(n: String, p: Vector3, sc: float, ry := 0.0, par: Node3D = null, over: Material = null, near := false) -> Node3D:
	var f := "res://m3/"+n
	if not ResourceLoader.exists(f):
		push_warning("no model "+n)
		var e := Node3D.new()
		(par if par else root).add_child(e)
		return e
	var o: Node3D = load(f).instantiate()
	o.position = p
	o.scale = Vector3.ONE*sc
	o.rotation.y = ry
	(par if par else root).add_child(o)
	for q in o.find_children("*","MeshInstance3D",true,false):
		q.layers = 2 if near else 1
		if over:
			q.material_override = over
		else:
			for i in q.mesh.get_surface_count():
				var mm = q.mesh.surface_get_material(i)
				if mm is StandardMaterial3D and mm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					toon(mm)
	return o
func picture(n: String, p: Vector3, s: Vector2, em := 1.0, add := false, par: Node3D = null) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tx(n)
	m.albedo_color = Color(em,em,em)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = s
	return mi(q,m,p,par)
func candle(p: Vector3, h := .26, par: Node3D = null, light := 0.0) -> void:
	cyl(p,.028,.026,h,plain(Color(.80,.74,.62),.7),par)
	var f := mi(SphereMesh.new(),plain(Color(1,.7,.3),.5,0.0,Color(1,.62,.24)*2.6),p+Vector3(0,h+.05,0),par)
	f.scale = Vector3(.032,.075,.032)
	var ha := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2.ONE*(1.9 if light > 0 else 1.0)
	ha.mesh = hq
	ha.material_override = halo3()
	ha.position = f.position+Vector3(0,.02,.10)
	(par if par else root).add_child(ha)
	candles.append([f,randf()*9.0,null])
	if light > 0:
		var l := OmniLight3D.new()
		l.light_color = Color(1,.62,.30)
		l.light_energy = light
		l.omni_range = 5.2
		l.omni_attenuation = 1.3
		l.position = p+Vector3(0,h+.18,.12)
		(par if par else root).add_child(l)
		candles[candles.size()-1][2] = l
		l.set_meta("e",light)
var _h3: StandardMaterial3D
func halo3() -> StandardMaterial3D:
	if _h3 == null:
		_h3 = StandardMaterial3D.new()
		_h3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_h3.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_h3.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_h3.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_h3.albedo_texture = FX.tex("dot")
		_h3.albedo_color = Color(1.0,.50,.20,.34)
		_h3.no_depth_test = false
	return _h3
# ------------------------------------------------------------------ the building
func build() -> void:
	## the ground, the walls and what can be touched are always there. The building itself comes when she is near (Rooms.gd)
	collide()
	things()
	w.rooms.add("keep",raise,raze)
## everything the stone is made of is read in another thread first
var held: Array = []
func fetch() -> void:
	var L: Array = []
	for f in DirAccess.get_files_at("res://tex3"):
		var n := "res://tex3/"+f.trim_suffix(".import").trim_suffix(".remap")
		if not n in L and (n.ends_with(".png") or n.ends_with(".jpg")):
			L.append(n)
	for d in DirAccess.get_directories_at("res://m3"):
		L.append("res://m3/%s/%s.gltf" % [d,d])
	L.append_array(["res://m3/statue_margaux.glb","res://m3/statue_elodie.glb"])
	L = L.filter(func(n): return ResourceLoader.exists(n))
	for n in L:
		ResourceLoader.load_threaded_request(n)
	for n in L:
		while ResourceLoader.load_threaded_get_status(n) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await w.get_tree().process_frame
		held.append(ResourceLoader.load_threaded_get(n))
		await breath()
func breath() -> void:
	await w.rooms.breath("keep")
func raze() -> void:
	ready_ = false
	for q in [tb,tf,vb,vf]:
		q.queue_free()
	tb = null
	tf = null
	for L in [wins,candles,glow,sta,held,near_x]:
		L.clear()
	mats.clear()
	hull = null
	hours = [null,null,null]
	ql_ = -1
func raise() -> void:
	await fetch()
	vb = SubViewport.new()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vb.own_world_3d = true
	vb.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vb.msaa_3d = Viewport.MSAA_2X
	vb.positional_shadow_atlas_size = 2048
	add_child(vb)
	root = Node3D.new()
	vb.add_child(root)
	cb = Camera3D.new()
	cb.fov = FOV
	cb.near = .3
	cb.far = 60
	cb.cull_mask = 1
	root.add_child(cb)
	cb.current = true
	vf = SubViewport.new()
	vf.transparent_bg = true
	vf.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vf)
	vf.world_3d = vb.world_3d
	vb.add_to_group("eye3")
	vf.add_to_group("eye3")
	cf = Camera3D.new()
	cf.fov = FOV
	cf.near = .3
	cf.far = 30
	cf.cull_mask = 2
	vf.add_child(cf)
	cf.current = true
	for q in [[vb,-45],[vf,34]]:
		var r := TextureRect.new()
		r.texture = q[0].get_texture()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.z_index = q[1]
		r.light_mask = 0
		r.material = CanvasItemMaterial.new()
		r.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		if q[0] == vf:
			r.material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		r.visible = false
		r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		w.add_child(r)
		if q[0] == vb:
			tb = r
		else:
			tf = r
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(.006,.007,.014)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.30,.36,.62)
	env.ambient_light_energy = .24
	env.fog_enabled = true
	env.fog_light_color = Color(.05,.055,.11)
	env.fog_density = .030
	we.environment = env
	root.add_child(we)
	sun_ = DirectionalLight3D.new()
	sun_.light_color = Color(.55,.66,1.0)
	sun_.light_energy = .34
	sun_.rotation_degrees = Vector3(-38,-32,0)
	root.add_child(sun_)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0,.66,.36)
	lamp.light_energy = 3.2
	lamp.omni_range = 10.5
	lamp.omni_attenuation = 1.15
	lamp.shadow_enabled = true
	lamp.shadow_bias = .04
	lamp.light_size = .1
	root.add_child(lamp)
	await shell()
	await breath()
	await night_rooms()
	await breath()
	chapel()
	await breath()
	ready_ = true
	show_hour(true)
func shell() -> void:
	var wall_ := mat("castle_wall_slates",.36,Color(.62,.64,.74))
	var block := mat("medieval_blocks_05",.55,Color(.46,.50,.64))
	var flo := mat("monastery_stone_floor",.42,Color(.58,.58,.66),.85)
	var wood := mat("dark_paneled_wood",.6,Color(.55,.45,.42),.7)
	var red := FX.mat("rag3",{"alb_t":tx("velour_velvet_d.jpg"),"tint":Color(.34,.022,.040)})
	var gold := plain(Color(.44,.32,.15),.5,.4)
	var iron := plain(Color(.10,.105,.125),.45,.8)
	var X0 := K0/100.0
	# floors and steps, all the way to the far wall and out to the glass
	for i in GL.size()-1:
		await breath()
		var a: Array = GL[i]
		var b: Array = GL[i+1]
		var x0: float = X0+a[0]/100.0
		var x1: float = X0+b[0]/100.0
		var y0: float = -a[1]/100.0
		var y1: float = -b[1]/100.0
		if is_equal_approx(y0,y1):
			var n := maxi(1,int(ceil((x1-x0)/8.0)))
			for k in n:
				var u0 := lerpf(x0,x1,float(k)/n)
				var u1 := lerpf(x0,x1,float(k+1)/n)
				box(u0,u1,y0-1.6,y0-.07,BACK-.3,3.4,block)
				box(u0,u1,y0-9.0,y0-1.6,2.6,3.4,block)
			flags(x0,x1,y0)
			sheet_(x0,x1,y0+.016,red)
		else:
			var st := int(round((x1-x0)/.5))
			for k in st:
				await breath()
				var u0 := x0+k*.5
				var top := lerpf(y0,y1,(k+(1.0 if y1 > y0 else 0.0))/st)
				box(u0,u0+.52,minf(y0,y1)-1.6,top-.10,BACK-.3,2.6,block)
				# worn slabs, none of them level any more
				tread(u0,top)
				sheet_(u0-.005,u0+.505,top+.014,red)
				if y1 > y0:
					box(u0-.014,u0-.010,top-.26,top+.01,-1.35,1.35,red)
				box(u0,u0+.5,minf(y0,y1)-9.0,top-.2,2.6,2.84,block)
			# banister on the far side: posts, and a rail that bends with the flight
			var rail: Array = []
			# it was pulled down in places. What fell still lies there
			var hole := [int(st*.30)+i%3,int(st*.30)+i%3+3]
			for k in range(0,st+1,1):
				var ux := x0+k*.5
				var uy := lerpf(y0,y1,float(k)/st)
				if k > hole[0] and k < hole[1]:
					if rail.size() > 1:
						rail[-1] += Vector3(.10,-.22,.16)
						tube(rail,.06,gold)
					rail = []
					if k%2 == 0:
						var br: MeshInstance3D = cyl(Vector3(ux+.2,uy+.06,-2.7),.045,.035,.9,iron,null,false,8)
						br.rotation = Vector3(1.35,.4*k,.2)
					continue
				rail.append(Vector3(ux+rf(-.02,.02),uy+1.02+rf(-.025,.02),-3.1+rf(-.03,.03)))
				if k%2 == 0 and rf(0,1) > .10:
					var ps: MeshInstance3D = cyl(Vector3(ux,uy-.1,-3.1),.045,.035,1.1,iron,null,false,8)
					ps.rotation = Vector3(rf(-.05,.05),0,rf(-.06,.06))
			if rail.size() > 1:
				tube(rail,.06,gold)
			var fx_: float = x0+(hole[0]+1.5)*.5
			var fy_: float = lerpf(y0,y1,(hole[0]+1.5)/st)
			tube([Vector3(fx_-.7,fy_+.10-.7*signf(y1-y0)*(1.0/1.6),-2.35),Vector3(fx_+.1,fy_+.16,-2.2),Vector3(fx_+.8,fy_+.10+.8*signf(y1-y0)*(1.0/1.6),-2.5)],.06,gold)
			var lo := minf(y0,y1)
			var up := y1 > y0
			for k in 3:   # blind arches, deeper where the stair is higher
				var w0 := 1.9
				var cx := (x0+x1)*.5+(k-1)*2.9+(1.2 if up else -1.2)
				var h := lerpf(y0,y1,clampf((cx-x0)/(x1-x0),0,1))-lo-1.05
				if h > .5:
					box(cx-w0*.5,cx+w0*.5,lo-9.0,lo+h*.62,2.84,2.90,plain(Color(.012,.014,.026),1.0))
					var A: Array = []
					for z in 13:
						var u := z/12.0
						A.append(Vector3(cx+(u*2.0-1.0)*w0*.5,lo+h*.62+h*.34*(1.0-pow(absf(u*2.0-1.0),1.7)),2.88))
					A.push_front(Vector3(cx-w0*.5,lo-9.0,2.88))
					A.push_back(Vector3(cx+w0*.5,lo-9.0,2.88))
					tube(A,.085,block)
			for k in range(2,st,6):   # candles on the steps, against the rail
				candle(Vector3(x0+k*.5+.25,lerpf(y0,y1,(k+(1.0 if up else 0.0))/st)+.01,-2.75),.22,null,.7 if k%12 == 2 else 0.0)
	ruin()
	# the far wall, bay by bay, with a window in every second one
	var bays := int(ceil((GL[GL.size()-1][0]+120.0)/480.0))
	for i in range(-1,bays+1):
		await breath()
		var cx := X0+i*4.8+2.4
		var gyw := -gyk(clampf(i*480.0+240.0,0.0,7500.0))/100.0
		box(cx-2.4,cx+2.4,gyw-3.0,gyw+13.0,BACK-.8,BACK,wall_)
		box(cx-2.4,cx+2.4,gyw-3.0,gyw+.55,BACK,BACK+.16,block)
		box(cx-2.4,cx+2.4,gyw+.55,gyw+.66,BACK,BACK+.24,block)
		if i%2 == 0:
			window(cx,gyw+1.35)
		# column in front of the joint, on the ground it stands on
		var kx := X0+i*4.8
		var gyc := -gyk(clampf(i*480.0,0.0,7500.0))/100.0
		column(Vector3(kx,gyc,-4.7),block,1.0)
		var P: Array = []
		var y2 := gyc+6.6
		for k in 11:   # pointed ribs from column to column
			var u := k/10.0
			P.append(Vector3(kx+4.8*u,lerpf(y2,-gyk(clampf((i+1)*480.0,0.0,7500.0))/100.0+6.6,u)+2.3*(1.0-pow(absf(u*2.0-1.0),1.55)),-4.7))
		tube(P,.17,block)
		tube([Vector3(kx,y2,-4.7),Vector3(kx,y2+1.2,-5.4),Vector3(kx,y2+2.0,-6.4),Vector3(kx,y2+2.3,BACK)],.14,block)
	box(X0-6,X0+80,16.0,16.5,BACK,4.0,wall_)
	# three pillars between us and her, and chains
	for q in [560.0,2760.0,5040.0,6900.0]:
		var gx := -gyk(q)/100.0
		column(Vector3(X0+q/100.0,gx-.6,3.7),mat("medieval_blocks_05",.55,Color(.16,.17,.23)),1.12,true)
	# the door she came through, and the one she leaves by
	model("large_castle_door/large_castle_door.gltf",Vector3(X0-.1,0,-1.0),1.25,PI*.5)
	model("large_castle_door/large_castle_door.gltf",Vector3(X0+73.6,5.0,BACK+.42),1.25)
	for q in [[5.2,0.0],[26.0,5.0],[50.5,1.0],[70.0,5.0]]:
		await breath()
		var c := model("Chandelier_01/Chandelier_01.gltf",Vector3(X0+q[0],q[1]+4.9,-1.9),1.5)
		tube([c.position+Vector3(0,.9,0),c.position+Vector3(0,9,0)],.03,iron)
		var l := OmniLight3D.new()
		l.light_color = Color(1,.64,.34)
		l.light_energy = 1.5
		l.omni_range = 8.0
		l.position = c.position+Vector3(0,.4,.5)
		l.set_meta("e",1.5)
		root.add_child(l)
		candles.append([null,randf()*9.0,l])
	for q in [[7.6,0.0,-5.6],[20.2,5.0,-5.6],[33.8,5.0,-5.6],[57.5,1.0,-5.6]]:
		await breath()
		model("gothic_statue/gothic_statue.gltf",Vector3(X0+q[0],q[1],q[2]),1.5,0.2)
	for q in [[3.4,0.0],[44.6,1.0],[57.0,1.0],[68.2,5.0]]:
		await breath()
		model("brass_candleholders/brass_candleholders.gltf",Vector3(X0+q[0],q[1]+.85,-3.6),2.2)
		box(X0+q[0]-.7,X0+q[0]+.7,q[1],q[1]+.85,-3.95,-3.3,wood)
		for k in 3:
			candle(Vector3(X0+q[0]-.45+.45*k,q[1]+.85,-3.45),.18+.08*(k%2),null,.8 if k == 1 else 0.0)
	for q in [45.8,47.2,48.6]:
		model("wooden_bookshelf_worn/wooden_bookshelf_worn.gltf",Vector3(X0+q,1.0,BACK+.55),1.55)
func column(p: Vector3, m: Material, k := 1.0, near := false) -> void:
	cyl(p,.52*k,.46*k,.35,m,null,near,8)
	cyl(p+Vector3(0,.35,0),.30*k,.28*k,5.7,m,null,near,16)
	for a in 4:
		var o := Vector3(cos(a*PI*.5+PI*.25),0,sin(a*PI*.5+PI*.25))*.27*k
		cyl(p+o+Vector3(0,.35,0),.095*k,.09*k,5.7,m,null,near,10)
	cyl(p+Vector3(0,6.05,0),.33*k,.56*k,.40,m,null,near,8)
	cyl(p+Vector3(0,6.45,0),.60*k,.60*k,.18,m,null,near,8)
func window(cx: float, y: float) -> void:
	var g := picture("win_a.png",Vector3(cx,y+2.5,BACK+.02),Vector2(2.2,4.95),.95)
	wins.append(g)
	var stone := mat("medieval_blocks_05",.55,Color(.60,.61,.70))
	box(cx-1.30,cx+1.30,y-.12,y+.04,BACK,BACK+.42,stone)
	var P: Array = []
	for k in 15:
		var u := k/14.0
		var a := absf(u*2.0-1.0)
		P.append(Vector3(cx+(u*2.0-1.0)*1.16,y+3.05+2.1*(1.0-pow(a,1.7)),BACK+.14))
	P.push_front(Vector3(cx-1.16,y,BACK+.14))
	P.push_back(Vector3(cx+1.16,y,BACK+.14))
	tube(P,.11,stone)
	var l := OmniLight3D.new()
	l.light_color = Color(1,.30,.24)
	l.light_energy = 1.1
	l.omni_range = 5.0
	l.position = Vector3(cx,y+2.6,BACK+1.3)
	root.add_child(l)
	glow.append(l)
	# what falls through the glass: beams standing in the dust, and a pool on the floor
	var s := shaft_mesh(Vector3(cx,y+2.4,BACK+.1),Vector3(cx+1.9,y-1.30,-1.0),1.0,1.5)
	glow.append(s)
	var fl := picture("win_a.png",Vector3(cx+1.7,y-1.30,-1.6),Vector2(2.6,4.2),.13,true)
	fl.rotation = Vector3(-PI*.5,0,-.22)
	fl.position.y = y-1.32
	wins.append(fl)
func shaft_mesh(a: Vector3, b: Vector3, r0: float, r1: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:   # five sheets one behind the other make a body
		var o := (k-2)*.34
		var kk: float = [.45,.8,1.0,.8,.45][k]
		var A0 := a+Vector3(-r0*kk,1.9-.35*absf(k-2),o*.3)
		var A1 := a+Vector3(r0*kk,1.9-.35*absf(k-2),o*.3)
		var B0 := b+Vector3(-r1*kk+o*.5,0,o)
		var B1 := b+Vector3(r1*kk+o*.5,0,o)
		for q in [[A0,.62,0.0],[A1,.62,1.0],[B0,.0,0.0],[A1,.62,1.0],[B1,.0,1.0],[B0,.0,0.0]]:
			st.set_color(Color(1,1,1,q[1]))
			st.set_uv(Vector2(q[2],0))
			st.add_vertex(q[0])
	return mi(st.commit(),FX.mat("beam3",{"power":.30}),Vector3.ZERO)
# ------------------------------------------------------------------ what time did to it
var rn := RandomNumberGenerator.new()
func rf(a: float, b: float) -> float:
	return rn.randf_range(a,b)
var worn_: Array = []
func worn(i: int) -> ArrayMesh:
	## a block whose edges have been rubbed away for three hundred years; no two sides are straight
	if worn_.is_empty():
		for v in 4:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var nz := FastNoiseLite.new()
			nz.seed = v*7+3
			nz.frequency = 1.1
			var rv := func(p: Vector3) -> Vector3:
				var h := Vector3(.5,.5,.5)
				var rr := .10
				var inn := p.clamp(-h+Vector3.ONE*rr,h-Vector3.ONE*rr)
				var d := (p-inn)
				var q := inn+d.normalized()*rr if d.length() > .001 else p
				var ch: float = nz.get_noise_3dv(p*2.3)
				return q*(1.0+.045*ch)-d*maxf(0.0,ch-.12)*2.4
			var N := 5
			for f in 6:
				var ax: Vector3 = [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD][f]
				var u := Vector3(ax.y,ax.z,ax.x)
				var w_ := ax.cross(u)
				var P: Array = []
				for y in N+1:
					for x in N+1:
						P.append(rv.call(ax*.5+u*(float(x)/N-.5)+w_*(float(y)/N-.5)))
				for y in N:
					for x in N:
						var a := y*(N+1)+x
						for q in [a,a+N+1,a+1,a+1,a+N+1,a+N+2]:
							st.add_vertex(P[q])
			st.index()
			st.generate_normals()
			worn_.append(st.commit())
	return worn_[i%4]
const CHUNK := 8.0
var near_x: Array = []       # where something stands between her and the lens
var heap := {}               # material, side, part of the building -> [transforms per shape]
func block_at(m: Material, t: Transform3D, near := false) -> void:
	if near:
		near_x.append(t.origin.x)
	var k := [m,near,int(floorf(t.origin.x/CHUNK))]     # every eight metres a heap of its own: what the lens and the lamp do not reach is not drawn
	if not heap.has(k):
		heap[k] = [[],[],[],[]]
	heap[k][rn.randi()%4].append(t)
func pour() -> void:
	## hundreds of stones in a handful of draw calls
	for k in heap:
		for i in 4:
			var L: Array = heap[k][i]
			if L.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = worn(i)
			mm.instance_count = L.size()
			for j in L.size():
				mm.set_instance_transform(j,L[j])
			var o := MultiMeshInstance3D.new()
			o.multimesh = mm
			o.material_override = k[0]
			o.layers = 2 if k[1] else 1
			root.add_child(o)
	heap.clear()
func turned(p: Vector3, s: Vector3, r := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r)*Basis.from_scale(s),p)
func flags(x0: float, x1: float, y: float) -> void:
	## flagstones: laid by hand, sunk since then, some of them gone
	var m := mat("monastery_stone_floor",.42,Color(.58,.58,.66),.85)
	var z := BACK-.2
	while z < 3.3:
		var dz := rf(.7,1.25)
		var x := x0-rf(0,.5)
		while x < x1:
			var dx := rf(.75,1.7)
			var mid := z > -2.2 and z < 1.6
			if rf(0,1) > (.02 if mid else .09):
				block_at(m,turned(Vector3(x+dx*.5,y-.10-(rf(0,.012) if mid else absf(rn.randfn(0,.026))),z+dz*.5),Vector3(dx*1.03,.20,dz*1.03),Vector3(rf(-.010,.010),rf(-.012,.012),rf(-.008,.008))*(.4 if mid else 1.6)))
			x += dx
		z += dz
func tread(u0: float, top: float) -> void:
	var m := mat("monastery_stone_floor",.42,Color(.58,.58,.66),.85)
	var z := BACK-.1
	while z < 2.75:
		var dz := rf(.8,1.7)
		var mid := z > -2.0 and z < 1.4
		block_at(m,turned(Vector3(u0+.25+rf(-.02,.02),top-.12-(0.0 if mid else absf(rn.randfn(0,.018))),z+dz*.5),Vector3(rf(.56,.62),.27,dz*1.02),Vector3(rf(-.012,.012),rf(-.03,.03),rf(-.02,.02))*(.5 if mid else 1.3)))
		z += dz
func sheet_(x0: float, x1: float, y: float, m: Material) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(x1-x0,2.7)
	mi(p,m,Vector3((x0+x1)*.5,y,0))
func web(p: Vector3, s: float, r: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(s,s)
	q.center_offset = Vector3(s*.5,-s*.5,0)
	q.subdivide_width = 5
	q.subdivide_depth = 5
	mi(q,FX.mat("web3",{"seed":rf(0,9)}),p,null).rotation = r
func rubble_at(p: Vector3, wd: float, n: int, big: float, m: Material, near := false) -> void:
	## what came down stays where it fell: one or two large ones, many small ones round them
	for i in n:
		var s: float = big*(1.0 if i == 0 else pow(rf(.18,.85),1.6))
		var o := Vector3(rn.randfn(0,wd*.5),0,rn.randfn(0,wd*.32))*(0.0 if i == 0 else 1.0)
		var q := p+o
		q.y = -gyk((q.x-K0/100.0)*100.0)/100.0+s*.22+(p.y+gyk((p.x-K0/100.0)*100.0)/100.0)
		block_at(m,turned(q,Vector3(s*rf(.8,1.5),s*rf(.5,.9),s*rf(.7,1.2)),Vector3(rf(-.6,.6),rf(0,6.0),rf(-.6,.6))),near)
func ruin() -> void:
	rn.seed = 77
	var X := K0/100.0
	var wall_ := mat("castle_wall_slates",.36,Color(.62,.64,.74))
	var block := mat("medieval_blocks_05",.55,Color(.46,.50,.64))
	var dark := plain(Color(.006,.007,.012),1.0)
	var fr := func(x: float) -> float: return -gyk(clampf((x-X)*100.0,0.0,7500.0))/100.0
	# the wall: stones pushed out by frost, holes where others were, and the ones that fell under them
	var x := X-1.0
	while x < X+76.0:
		var g: float = fr.call(x)
		var h := g+rf(1.0,7.8)
		for i in 2+rn.randi()%6:
			var p := Vector3(x+rn.randfn(0,.7),h+rn.randfn(0,.5),BACK+rf(-.12,-.04))
			block_at(wall_ if rf(0,1) < .6 else block,turned(p,Vector3(rf(.35,.85),rf(.22,.42),rf(.30,.46)),Vector3(rf(-.05,.05),rf(-.08,.08),rf(-.07,.07))))
		if rf(0,1) < .42:
			var hx := x+rf(-.5,.5)
			var hy := g+rf(1.2,5.5)
			for i in 3+rn.randi()%4:
				var d: MeshInstance3D = mi(worn(i),dark,Vector3(hx+rf(-.4,.4),hy+rf(-.25,.25),BACK-.02))
				d.scale = Vector3(rf(.3,.7),rf(.2,.36),.10)
			for i in 7:
				var a := TAU*i/7.0
				block_at(wall_,turned(Vector3(hx+cos(a)*rf(.55,.8),hy+sin(a)*rf(.36,.52),BACK+rf(-.08,.0)),Vector3(rf(.3,.5),rf(.18,.3),.34),Vector3(rf(-.1,.1),rf(-.1,.1),rf(-.4,.4))))
			rubble_at(Vector3(hx+rf(-.3,.3),fr.call(hx),BACK+rf(.6,1.3)),1.5,9+rn.randi()%8,rf(.34,.62),wall_)
		x += rf(1.1,3.0)
	# at the feet of the pillars, on the stairs, and close to the glass
	for q in [[2.3,-4.0,1.0,8,.4],[9.7,-3.7,1.4,10,.5],[12.6,1.9,1.0,9,.42],[15.4,-3.8,.9,7,.36],[24.4,-4.2,1.3,12,.55],[29.6,2.1,1.2,9,.45],[36.4,-3.6,1.2,10,.5],[39.4,2.0,.8,8,.36],[43.4,-4.4,1.2,10,.52],[47.6,2.2,1.4,11,.5],[58.2,-3.9,1.4,12,.6],[61.8,1.9,.9,8,.4],[64.6,-3.7,1.0,8,.4],[69.4,2.1,1.2,9,.46],[72.0,-4.2,1.0,9,.4]]:
		rubble_at(Vector3(X+q[0],fr.call(X+q[0]),q[1]),q[2],q[3],q[4],block)
	for q in [[4.6,1.3,9,.5],[18.4,1.6,10,.6],[31.2,1.3,9,.5],[49.4,1.5,10,.55],[66.0,1.2,8,.5]]:
		rubble_at(Vector3(X+q[0],fr.call(X+q[0])-.35,3.5),q[1],q[2],q[3],mat("medieval_blocks_05",.55,Color(.16,.17,.23)),true)
	pour()
	# mist on the floor, sheet behind sheet, down every stair
	for i in GL.size()-1:
		var a: Array = GL[i]
		var b: Array = GL[i+1]
		for q in [[-6.6,1.5,.62],[-4.9,1.2,.50],[-2.6,.95,.36],[1.7,.8,.30]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var A := Vector3(X+a[0]/100.0-1.2,-a[1]/100.0-.1,q[0])
			var B := Vector3(X+b[0]/100.0+1.2,-b[1]/100.0-.1,q[0])
			var U := Vector3(0,q[1],0)
			for v in [[A,Vector2(0,1)],[B,Vector2(1,1)],[A+U,Vector2(0,0)],[B,Vector2(1,1)],[B+U,Vector2(1,0)],[A+U,Vector2(0,0)]]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
			mi(st.commit(),FX.mat("mist3",{"power":q[2]}),Vector3.ZERO)
	# dust that only shows where light is
	motes = CPUParticles3D.new()
	var dq := QuadMesh.new()
	dq.size = Vector2(.030,.030)
	motes.mesh = dq
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.albedo_texture = FX.tex("dot")
	dm.vertex_color_use_as_albedo = true
	motes.material_override = dm
	motes.amount = 110
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(9.0,3.2,3.6)
	motes.gravity = Vector3(.02,-.03,0)
	motes.initial_velocity_min = .02
	motes.initial_velocity_max = .16
	motes.spread = 180.0
	motes.scale_amount_min = .4
	motes.scale_amount_max = 1.7
	motes.color = Color(1.0,.78,.58,.8)
	motes.color_ramp = FX.ramp([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,.3),Color(1,1,1,1),Color(1,1,1,0)],[0,.2,.45,.7,1])
	root.add_child(motes)
var motes: CPUParticles3D
# ------------------------------------------------------------------ the landing: one room, three nights
func night_rooms() -> void:
	var X := K0/100.0
	var iron := plain(Color(.11,.115,.135),.45,.8)
	var rust := plain(Color(.30,.13,.07),.95,.2)
	var wood := mat("dark_paneled_wood",.6,Color(.55,.45,.42),.7)
	var stone := mat("medieval_blocks_05",.55,Color(.60,.61,.70))
	# the clock that has nine hours
	model("vintage_grandfather_clock_01/vintage_grandfather_clock_01.gltf",Vector3(X+21.0,5.0,-1.75),1.55)
	var f := picture("clock9.png",Vector3(X+21.0,8.05,-1.28),Vector2(.86,.86),.72)
	hand = Node3D.new()
	hand.position = f.position+Vector3(0,0,.03)
	root.add_child(hand)
	var hb := BoxMesh.new()
	hb.size = Vector3(.030,.31,.012)
	mi(hb,plain(Color(.06,.03,.04)),Vector3(0,.14,0),hand)
	# a shelf no ladder reaches
	box(X+22.9,X+25.1,7.52,7.64,-2.3,.55,wood)
	for q in [23.1,24.9]:
		tube([Vector3(X+q,7.52,.3),Vector3(X+q,7.1,-1.2),Vector3(X+q,6.7,-2.3)],.05,iron)
	box(X+22.7,X+25.3,5.0,7.5,-2.75,-2.35,stone)
	# the pot under the window
	cyl(Vector3(X+26.1,5.0,-.55),.24,.36,.52,plain(Color(.40,.20,.13),.9))
	cyl(Vector3(X+26.1,5.47,-.55),.32,.32,.04,plain(Color(.07,.05,.04),1.0))
	# the gate and its winch
	gate = Node3D.new()
	root.add_child(gate)
	model("large_iron_gate/large_iron_gate.gltf",Vector3(X+33.7,5.0,0),1.05,PI*.5,gate)
	for k in 9:
		box(X+33.62,X+33.70,5.0,9.4,-3.0+.75*k-.03,-3.0+.75*k+.03,iron,gate)
	for y in [5.7,7.0,8.4]:
		box(X+33.60,X+33.72,y,y+.09,-3.1,3.1,iron,gate)
	box(X+33.3,X+34.1,9.4,14.0,BACK,3.2,stone)
	for z in [-3.3,3.1]:
		box(X+33.3,X+34.1,5.0,9.4,z-.35,z+.35,stone)
	for h in 3:
		await breath()
		var n := Node3D.new()
		root.add_child(n)
		hours[h] = n
		var mt: Material = iron if h == 0 else (plain(Color(.20,.12,.09),.8,.5) if h == 1 else rust)
		cyl(Vector3(X+32.2,5.0,-1.15),.09,.09,1.05,mt,n)
		var dr := cyl(Vector3(X+32.2,6.05,-1.35),.24,.24,.42,mt,n)
		dr.rotation.x = PI*.5
		dr.position = Vector3(X+32.2,6.05,-1.15)
		tube([Vector3(X+32.2,6.2,-1.15),Vector3(X+33.0,8.6,-1.15),Vector3(X+33.66,9.3,-1.15)],.028,mt,n)
		# how much of the candle is left
		for k in 3:
			candle(Vector3(X+28.6+.34*k,5.86,-2.2),[.52,.24,.05][h]*(1.0+.12*k),n,(.9 if k == 1 else 0.0) if h < 2 else 0.0)
		box(X+28.2,X+29.7,5.0,5.86,-2.6,-1.85,wood,n)
	# first night: two dolls. fifth night: one, and the bowl under the leak. ninth night: nobody
	for q in [[0,30.4],[0,30.85],[1,30.4]]:
		var d := Node3D.new()
		d.position = Vector3(X+q[1],5.0,-1.9)
		hours[q[0]].add_child(d)
		cyl(Vector3.ZERO,.15,.05,.34,plain(Color(.55,.60,.75) if q[1] < 30.6 else Color(.12,.17,.40),.9),d)
		mi(SphereMesh.new(),plain(Color(.80,.72,.70),.5),Vector3(0,.41,0),d).scale = Vector3.ONE*.16
	cyl(Vector3(X+29.95,5.0,-.5),.13,.26,.14,plain(Color(.52,.55,.60),.3,.7),hours[1])
	cyl(Vector3(X+29.95,5.115,-.5),.235,.235,.012,plain(Color(.10,.16,.26),.05,.4),hours[1])
	# the ivy, if anybody ever watered the seed
	var iv := Node3D.new()
	iv.name = "ivy"
	hours[2].add_child(iv)
	var leaf := plain(Color(.055,.13,.075),.6)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	var sm := SphereMesh.new()
	sm.radial_segments = 6
	sm.rings = 3
	for b in 6:
		var P: Array = []
		for k in 15:
			var u := k/14.0
			P.append(Vector3(X+26.1-1.7*u+sin(u*7.0+b)*.20,5.5+2.25*u+sin(u*4.0+b*2.0)*.10,-.55+.10*b-.25+sin(u*9.0+b)*.12))
		await breath()
		tube(P,.030+.006*(b%3),plain(Color(.09,.07,.05),.95),iv,false,6)
		for p in P:
			for z in 5:
				var lf := mi(sm,leaf,p+Vector3(rnd.randf_range(-.16,.16),rnd.randf_range(-.10,.14),rnd.randf_range(-.14,.16)),iv)
				lf.scale = Vector3(rnd.randf_range(.10,.17),rnd.randf_range(.05,.09),rnd.randf_range(.03,.05))
				lf.rotation = Vector3(rnd.randf()*2.0,rnd.randf()*3.0,rnd.randf()*2.0)
	# the handle, lying where a child hid it
	var cr := Node3D.new()
	cr.name = "crank"
	cr.position = Vector3(X+23.7,7.68,-.2)
	root.add_child(cr)
	tube([Vector3(-.26,0,0),Vector3(.10,.03,0),Vector3(.12,.03,.22),Vector3(.30,.03,.22)],.032,plain(Color(.62,.50,.28),.3,.9),cr)
func show_hour(now := false) -> void:
	if not ready_:
		return
	var h := hour()
	for i in 3:
		hours[i].visible = i == h
	hours[2].get_node("ivy").visible = G.flag("kseed")
	root.get_node("crank").visible = not G.flag("kcrank")
	var on := h == 2 and G.flag("kseed")
	for b in ivy:
		b.collision_layer = 1 if on else 0
	hand.rotation.z = -TAU*[0.0,4.0,8.0][h]/9.0
	var W: String = ["win_c.png","win_c.png","win_a.png"][h]
	for i in wins.size():
		var m: StandardMaterial3D = wins[i].material_override
		m.albedo_texture = tx(W if not (h == 2 and i%8 in [4,5]) else "win_b.png")
	var lc: Color = [Color(.62,.78,1.0),Color(.30,.42,.80),Color(.95,.30,.26)][h]
	for i in glow.size():
		if glow[i] is Light3D:
			glow[i].light_color = lc
			glow[i].light_energy = [1.2,.6,.75][h]
		else:
			glow[i].material_override.set_shader_parameter("col",lc)
			glow[i].material_override.set_shader_parameter("power",[.42,.20,.34][h])
	env.ambient_light_color = [Color(.46,.50,.62),Color(.24,.34,.58),Color(.24,.30,.52)][h]
	env.ambient_light_energy = [.40,.22,.22][h]
	env.fog_light_color = [Color(.075,.090,.125),Color(.028,.048,.085),Color(.036,.040,.075)][h]
	if now:
		gy_ = 3.6 if G.flag("kgate") else 0.0
# ------------------------------------------------------------------ below: two stone girls and one lamp
## one stands near the lamp, the other a long way behind her: that is why their shadows are not the same size,
## and why they pass each other when the lamp moves. Nothing here is a trick, the wall is calculated the way light does it
const STA := [Vector2(50.60,-2.2),Vector2(52.40,-4.6)]      # x and depth of the two plinths
const HAND := Vector2(-.14,.34)                             # the outstretched hand, seen from above
const LZ := 1.0                                             # the lamp's depth, and the wall's
const WALLZ := BACK+.05
func chapel() -> void:
	var X := K0/100.0
	var stone := mat("castle_wall_slates",.9,Color(.70,.72,.80))
	# plaster, so the shadows have something to be drawn on, and the outline of what used to be painted there
	box(X+48.6,X+56.6,1.6,7.4,BACK,BACK+.05,plain(Color(.42,.40,.42),.95))
	for i in 2:
		var p := Node3D.new()
		p.position = Vector3(X+STA[i].x,1.0,STA[i].y)
		root.add_child(p)
		cyl(Vector3.ZERO,.42,.36,.42,stone,p,false,8)
		var s := model("statue_%s.glb" % ["margaux","elodie"][i],Vector3(0,.42,0),.74,0.0,p,mat("castle_wall_slates",.9,Color(.70,.72,.80),1.0,1.0,true))
		sta.append(s)
	cartm = Node3D.new()
	root.add_child(cartm)
	var iron := plain(Color(.12,.12,.14),.4,.8)
	cyl(Vector3(0,0,1.0),.30,.24,.16,iron,cartm)
	cyl(Vector3(0,.16,1.0),.05,.04,1.05,iron,cartm)
	cyl(Vector3(0,1.20,1.0),.20,.24,.10,iron,cartm)
	cartl = OmniLight3D.new()
	cartl.light_color = Color(1,.74,.46)
	cartl.light_energy = 3.0
	cartl.omni_range = 13.0
	cartl.omni_attenuation = .8
	cartl.shadow_enabled = true
	cartl.shadow_bias = .03
	cartl.position = Vector3(0,1.42,1.0)
	cartm.add_child(cartl)
	var fl := mi(SphereMesh.new(),plain(Color(1,.8,.5),.5,0.0,Color(1,.7,.36)*3.0),Vector3(0,1.40,1.0),cartm)
	fl.scale = Vector3(.09,.18,.09)
	box(X+47.6,X+56.4,1.0,1.03,.90,1.10,iron)
	seal = picture("clock9.png",Vector3(X+73.6,7.0,BACK+.95),Vector2(1.5,1.5),.5)
# ------------------------------------------------------------------ what a body can touch
func seg(a: Vector2, b: Vector2, thin := false) -> StaticBody2D:
	var s := StaticBody2D.new()
	s.collision_layer = 1
	var c := CollisionPolygon2D.new()
	var h := 420.0 if not thin else 14.0
	c.polygon = PackedVector2Array([a,b,b+Vector2(0,h),a+Vector2(0,h)])
	if thin:
		c.one_way_collision = true
		c.one_way_collision_margin = 12
		s.set_meta("thin",true)
	s.add_child(c)
	w.add_child(s)
	return s
func collide() -> void:
	var P := PackedVector2Array()
	for q in GL:
		P.append(Vector2(K0+q[0],q[1]))
	for i in P.size()-1:
		seg(P[i],P[i+1])
	w.grounds.append({"pts":P,"x0":P[0].x,"x1":P[P.size()-1].x,"kind":"stone"})
	w.wall(K0-10,-2200,200)
	w.wall(K0+7560,-2200,0)
	gate_b = w.wall(K0+3366,-1500,-480,36)
	seg(Vector2(K0+2290,-764),Vector2(K0+2510,-764),true)
	w.grounds.append({"pts":PackedVector2Array([Vector2(K0+2290,-764),Vector2(K0+2510,-764)]),"x0":K0+2290,"x1":K0+2510,"kind":"stone"})
	for q in [[2560,2650,-590],[2495,2585,-676]]:
		ivy.append(seg(Vector2(K0+q[0],q[2]),Vector2(K0+q[1],q[2]),true))
		ivy[-1].collision_layer = 0
	cart = Cart.new()
	cart.k = self
	cart.position = Vector2(K0+5470,LOW)
	w.add_child(cart)
class Cart extends StaticBody2D:
	## the lamp on its rail
	var k: Keep
	var locked := false
	var snd := 0.0
	func _ready() -> void:
		collision_layer = 1
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(54,104)
		c.shape = r
		c.position = Vector2(0,-52)
		add_child(c)
	func shove(d: float, dt: float) -> void:
		if G.flag("kshadow"):
			return
		# the nearer the two hands are on the wall, the heavier the lamp gets
		var sl := clampf(.30+absf(k.gap())*.55,.30,1.0)
		position.x = clampf(position.x+d*120.0*sl*dt,K0+4790,K0+5610)
		snd -= dt
		if snd < 0:
			snd = .5
			Snd.at("drag",position,-14,1.5)
func things() -> void:
	var L := Vector2(0,LAND)
	w.inter("kclock",Vector2(K0+2100,LAND),92,"Turn the hands",func(): await turn_clock())
	w.inter("kbowl",Vector2(K0+2995,LAND),62,"Take the water",func(): await take("kwater","kwater"),func(): return hour() == 1 and not G.flag("kwater"))
	w.inter("kpot",Vector2(K0+2700,LAND),62,"Look",func(): await pot(),func(): return not (hour() == 2 and G.flag("kseed")))
	w.inter("kcrank",Vector2(K0+2380,-764),80,"Take",func(): await take("kcrank","kcrank"),func(): return not G.flag("kcrank"))
	w.inter("kwinch",Vector2(K0+3205,LAND),78,"Turn",func(): await winch(),func(): return not G.flag("kgate"))
	w.inter("kst0",Vector2(K0+5060,LOW),70,"Turn her",func(): await spin(0),func(): return not G.flag("kshadow"))
	w.inter("kst1",Vector2(K0+5240,LOW),70,"Turn her",func(): await spin(1),func(): return not G.flag("kshadow"))
	w.inter("kdoor",Vector2(K0+7360,LAND),100,"Open",func(): await leave(),func(): return G.flag("kshadow") and G.flag("siege_keep"))
	w.inter("kdoor0",Vector2(K0+7360,LAND),100,"Look",func(): await w.read_note("k_seal" if not G.flag("kshadow") else "k_seal2"),func(): return not G.flag("kshadow") or not G.flag("siege_keep"))
	w.trig("kg0",K0+3240,K0+3330,func(): await w.read_note("k_gate"),func(): return not G.flag("kgate") and w.pl.position.y > -560)
	w.trig("siege_keep",K0+4620,K0+5640,func(): w.siege("keep",K0+4560,K0+5700,[["shade","shade"],["listener","crawler"]]),func(): return G.flag("kshadow") and not G.flag("siege_keep") and w.fight == null and not G.main.busy)
	w.trig("kg1",K0+4700,K0+4800,func(): await w.read_note("k_stat"),func(): return not G.flag("kshadow"))
func take(f: String, note: String) -> void:
	w.lock()
	w.pl.act.play("interact",26,false)
	Snd.play("jingle_item",-8)
	await get_tree().create_timer(.05 if G.bot else .5).timeout
	G.set_flag(f)
	show_hour()
	await G.main.dlg.play(note)
	w.lock(false)
	G.save()
func turn_clock() -> void:
	w.lock()
	w.pl.act.play("interact",22,false)
	Snd.play("clock9",-4)
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	# the night folds: white, then another evening
	G.main.flash(.9,.75)
	Snd.play("dread",-4,1.3)
	FX.shake(.3)
	G.main.wave(w.pl.position+Vector2(0,-120))
	await get_tree().create_timer(.05 if G.bot else .12).timeout
	G.d["hour"] = [1,2,0][hour()]
	show_hour()
	G.main.hud.area(["The first night","The fifth night","The ninth night"][hour()])
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	if not G.flag("kclock"):
		G.set_flag("kclock")
		await G.main.dlg.play("k_clock")
	w.lock(false)
func pot() -> void:
	if hour() == 0 and G.flag("kwater") and not G.flag("kseed"):
		await take("kseed","k_pour")
	else:
		await w.read_note(["k_pot0","k_pot1","k_pot2"][hour()])
func winch() -> void:
	if hour() != 0 or not G.flag("kcrank"):
		await w.read_note(["k_win0","k_win1","k_win2"][hour()])
		return
	w.lock()
	w.pl.act.play("push",18)
	for i in 5:
		Snd.play("ring_turn",-3,.7)
		FX.shake(.12)
		await get_tree().create_timer(.05 if G.bot else .45).timeout
	G.set_flag("kgate")
	Snd.play("gate",-2)
	w.pl.act.play("idle",12)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	await G.main.dlg.play("k_open")
	w.lock(false)
	G.shard("keep1")
	G.save()
var help := Pz.Help.new([func(): br = 1.0,
	func(): G.main.hud.say("Do not look at them. Look at the wall.",Vector2(K0+5300.0,-560),4.8),
	func(): G.set_flag("kst_told"); Pz.want("Make their shadows hold hands: turn them to each other, then move the lamp.")],[6.0,13.0,24.0])
var br := 0.0
var near_ := 9.0
func turns() -> Array:
	if not G.d.has("kturn"):
		G.d["kturn"] = [5,1]
	return G.d.kturn
func spin(i: int) -> void:
	var T := turns()
	T[i] = (int(T[i])+1)%8
	help.step()
	Snd.at("drag",Vector2(K0+5150,LOW),-6,1.2)
	w.pl.act.play("interact",30,false)
	await get_tree().create_timer(.05 if G.bot else .35).timeout
func palm(i: int) -> Vector2:
	## where the hand of a stone girl is: x and depth, in metres
	var an := PI*.5+float(turns()[i])*PI*.25
	return STA[i]+Vector2(HAND.x*cos(an)+HAND.y*sin(an),-HAND.x*sin(an)+HAND.y*cos(an))
func grow_(i: int) -> float:
	return (LZ-WALLZ)/(LZ-palm(i).y)
func gap() -> float:
	## metres between the two hands on the wall. 9 when they are not reaching for each other
	var T := turns()
	if not PuzzleRules.shadow_turns_match(T):
		return 9.0
	var l: float = (cart.position.x-K0)/100.0
	return (l+(palm(1).x-l)*grow_(1))-(l+(palm(0).x-l)*grow_(0))
func best() -> float:
	## where the lamp has to stand for them to touch, as they are turned now
	return K0+100.0*clampf((palm(0).x*grow_(0)-palm(1).x*grow_(1))/(grow_(0)-grow_(1)),47.9,56.1)
func aligned() -> bool:
	return absf(gap()) < .20
func solved() -> void:
	G.set_flag("kshadow")
	w.lock()
	Pz.want("")
	create_tween().tween_property(cart,"position:x",best(),.6).set_trans(Tween.TRANS_SINE)
	Snd.play("hum",-4)
	Snd.music("memory",2.0)
	w.focus = Vector2(K0+5300.0,-420)
	w.zoom_t = .92
	await get_tree().create_timer(.05 if G.bot else 3.6).timeout
	await G.main.dlg.play("k_hands")
	Snd.play("flare_empty",0,.6)
	create_tween().tween_property(cartl,"light_energy",0.0,.5)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	w.focus = null
	w.zoom_t = 1.12
	w.lock(false)
	G.shard("keep2")
	G.save()
func leave() -> void:
	w.lock()
	Snd.play("gate",-2)
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	G.d.cp = "castle"
	await G.main.wipe(func(): w.pl.place(Vector2(Deep.C0+120,-4)); w.pl.face = 1.0)
	G.set_flag("keep_done")
	await get_tree().create_timer(.05 if G.bot else .5).timeout
	w.lock(false)
	G.save()
func enter() -> void:
	## called with the picture already dark
	G.d["hour"] = 2
	show_hour(true)
	w.pl.place(Vector2(K0+150,-4))
	w.pl.face = 1.0
var ql_ := -1
var at_ := -1
func _process(dt: float) -> void:
	if not ready_:
		return
	var here: bool = w.visible and w.zone == "keep"
	var md := SubViewport.UPDATE_ALWAYS if here else SubViewport.UPDATE_DISABLED
	if vb.render_target_update_mode != md:
		vb.render_target_update_mode = md
		tb.visible = here
	# the second eye only opens where something really stands between her and the lens: four pillars and five heaps in the whole building
	var cl := false
	if here and not PuzzleRules.shadow_view_needed(w.pl.position.x-K0,G.flag("kshadow") and not G.main.busy):
		var reach: float = w.view.x/w.cam.zoom.x/200.0+1.6
		for x in near_x:
			if absf(x-w.cam.position.x/100.0) < reach:
				cl = true
				break
	var mf := SubViewport.UPDATE_ALWAYS if cl else SubViewport.UPDATE_DISABLED
	if vf.render_target_update_mode != mf:
		vf.render_target_update_mode = mf
	tf.visible = cl
	if not here:
		return
	t += dt
	# best: every pixel the screen has, smoother edges, finer shadows. Low: less of everything, the same room
	# (two levels may have the same size, so the level itself is remembered too)
	var ql := Q.n()
	var sz: Vector2i = Vector2i((Vector2(G.main.vp.size)*float(Q.v("k3"))).max(Vector2(64,64)))
	if vb.size != sz or ql != ql_:
		ql_ = ql
		vb.size = sz
		vf.size = Vector2i((Vector2(sz)*float(Q.v("k3f"))).max(Vector2(32,32)))
		vb.msaa_3d = int(Q.v("k3aa")) as Viewport.MSAA
		vf.msaa_3d = int(Q.v("k3aa")) as Viewport.MSAA
		lamp.shadow_enabled = int(Q.v("k3sh")) > 0
		lamp.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if ql >= 4 else OmniLight3D.SHADOW_DUAL_PARABOLOID      # six pictures of the room, or two
		cartl.omni_shadow_mode = lamp.omni_shadow_mode
		at_ = -1
		for i in candles.size():
			if candles[i][2]:
				candles[i][2].visible = Q.keep(i,"k3l")
	# the lamp on the rail throws the shadows of the riddle. Everywhere else it need not burn
	var by := absf(w.cam.position.x-cart.position.x) < 2100.0
	# Puzzle silhouettes remain enabled even at the lowest general shadow setting.
	cartl.shadow_enabled = by
	cartl.visible = by
	var at := maxi(int(Q.v("k3sh")),1024 if by else 0)
	if at != at_:
		at_ = at
		vb.positional_shadow_atlas_size = at
	var z: float = w.cam.zoom.x
	var s = w.view/z
	var c: Vector2 = w.cam.position
	for r in [tb,tf]:
		r.size = s
		r.pivot_offset = s*.5
		r.position = c-s*.5
		r.rotation = w.cam.rotation
	var hm = s.y/100.0
	for q in [cb,cf]:
		q.position = Vector3(c.x/100.0,-c.y/100.0,hm*.5/tan(deg_to_rad(FOV*.5)))
		q.rotation.z = -w.cam.rotation
	var p: Vector2 = w.pl.act.lan.global_position if w.pl.act.lan else w.pl.position+Vector2(0,-90)
	motes.position = Vector3(c.x/100.0,-c.y/100.0,-1.6)
	motes.emitting = Wind.q() > .3
	lamp.position = Vector3(p.x/100.0,-p.y/100.0-.25,.75)
	lamp.light_energy = lerpf(lamp.light_energy,(1.75+.15*sin(t*11.0)+.12*sin(t*17.0)) if w.pl.act.lantern_on else 0.0,1.0-exp(-dt*8.0))
	for q in candles:
		var f := 1.0+.10*sin(t*9.0+q[1])+.06*sin(t*21.0+q[1]*3.0)
		if q[0]:
			q[0].scale.y = .075*f
		if q[2]:
			q[2].light_energy = float(q[2].get_meta("e"))*f*([1.0,.7,.75][hour()])
	gy_ = move_toward(gy_,3.6 if G.flag("kgate") else 0.0,dt*1.1)
	gate.position.y = gy_
	gate_b.collision_layer = 0 if gy_ > 2.4 else 1
	var T := turns()
	for i in 2:
		sta[i].rotation.y = lerp_angle(sta[i].rotation.y,PI*.5+float(T[i])*PI*.25,1.0-exp(-dt*7.0))
	cart.collision_layer = 0 if G.flag("kshadow") else 1
	cartm.position = Vector3(cart.position.x/100.0,1.0,0)
	seal.visible = not G.flag("kshadow")
	if not G.flag("kshadow"):
		var gp := absf(gap())
		var close := G.flag("kgate") and PuzzleRules.shadow_view_needed(w.pl.position.x-K0,false)
		help.run(dt,close)
		# Textual directional feedback means missing GPU shadows cannot soft-lock the puzzle.
		if close and (ql <= 2 or G.flag("kst_told")):
			Pz.want(PuzzleRules.shadow_hint(T,cart.position.x,best(),aligned()))
		elif Pz.goal.begins_with("Shadows:"):
			Pz.want("")
		cartl.light_energy = lerpf(cartl.light_energy,3.0+2.2*clampf(1.0-gp,0.0,1.0)+br*(.8+.8*sin(t*3.2)),1.0-exp(-dt*5.0))
		if gp < 1.2 and gp < near_-.18:
			# every hand's width closer sounds
			near_ = gp
			Snd.play("mbox_%d" % clampi(5-int(gp*4.0),1,5),-9,1.0,0.0)
			help.step()
		elif gp > near_+.35:
			near_ = gp
	if not G.flag("kshadow") and aligned() and w.pl.ctl and not G.main.busy and w.pl.is_on_floor():
		solved()
