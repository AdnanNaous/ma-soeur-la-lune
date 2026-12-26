class_name Set3 extends Node2D
## A room that is a real model with rendered surfaces (made by source/art/bl/setkit.py). A camera with a real lens looks into it, her lantern lights it and throws the shadows of the furniture.
## She walks on the plane z = 0. What stands deeper in the room and is still drawn flat (a picture, a cobweb) is pinned with pin(): it shrinks and slides exactly like the wall it hangs on.
const FOV := 32.0
const WALL := -3.52
static var ALL := {}             # zone -> Set3
var w: World
var id := ""
var x0 := 0.0                    # where the left end of the room stands in the world
var len_ := 2000.0
var vb: SubViewport
var vf: SubViewport
var cb: Camera3D
var cf: Camera3D
var tb: TextureRect
var tf: TextureRect
var lamp: OmniLight3D
var body: Node3D
var mat: ShaderMaterial
var mats: Array = []
var parts := {}                  # name -> MeshInstance3D
var pins: Array = []             # [node, place at the wall, depth in metres, its own scale]
var fires: Array = []
var warm := 1.0
var cold := 1.0
var up := false
var whole := false               # model and pictures belong together and are all there
var ql_ := -1
var t := 0.0
var held: Array = []
var pics: Array = []
var wall_z := WALL
var gates: Array = []            # [piece, how high it hangs (a callable)]
var air := Color(.010,.013,.024) # the dark that lies in front of what is far away
var pools: Array = []            # black water: [left, right, height, far edge, near edge, how restless], metres in the room
var rail := Vector4.ZERO         # foot x, top x, foot y, top y of the stairs
static func put(w_: World, id_: String, x: float, l := 2000.0) -> Set3:
	var s := Set3.new()
	s.w = w_
	s.id = id_
	s.x0 = x
	s.len_ = l
	s.name = "Set_"+id_
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w_.add_child(s)
	ALL[id_] = s
	w_.rooms.add(id_,s.raise,s.raze)
	return s
static func here(w_: World) -> Set3:
	var s = ALL.get(w_.zone)
	return s if is_instance_valid(s) and s.up else null
## how much smaller something at this depth looks
func far(z: float) -> float:
	var d := w.view.y/w.cam.zoom.x/100.0*.5/tan(deg_to_rad(FOV*.5))
	return d/(d-z)
func pin(n: CanvasItem, z := INF) -> CanvasItem:
	if z == INF:
		z = wall_z
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pins.append([n,n.position,z,n.scale])
	return n
func flat(n: CanvasItem, k: float) -> void:
	for q in pins:
		if q[0] == n:
			q[3].y *= k
func unpin(n: CanvasItem) -> void:
	pins = pins.filter(func(q): return q[0] != n)
## the story takes away, moves or turns a piece of the room. It stays that way, also when the room has been taken down and put up again
var told := {}
func part(n: String, on: bool) -> void:
	told[n+":there"] = part.bind(n,on)
	if parts.has(n):
		parts[n].visible = on
func shift(n: String, d: Vector3) -> void:
	told[n+":place"] = shift.bind(n,d)
	if parts.has(n):
		parts[n].position = Vector3(x0/100.0,0,0)+d
func turn(n: String, c: Vector3, a: float) -> void:
	told[n+":place"] = turn.bind(n,c,a)
	if parts.has(n):
		var o := Vector3(x0/100.0,0,0)
		parts[n].transform = Transform3D(Basis(Vector3(0,0,1),a),o+c)*Transform3D(Basis(),-c)
# ------------------------------------------------------------------ what is still drawn flat
func light(x: float, y: float, r: float, en: float, z: float, col := Color(1,.58,.28), orb := true) -> PointLight2D:
	## the light on people. The room has its own
	var l := w.lamp_light(x,y,r,en,col,orb)
	pin(l,z)
	pin(l.get_meta("g"),z)
	return l
func fire(x: float, y: float, wd: float, h: float, z: float) -> void:
	var r := ColorRect.new()
	r.size = Vector2(wd,h)
	r.position = Vector2(x-wd*.5,y-h)
	r.material = FX.mat("blaze",{"seed":fposmod(x*.0137,1.0)})
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.light_mask = 0
	r.z_index = -9
	w.add_child(r)
	pin(r,z)
func cold_shaft(x: float, y: float, wd: float, z: float, pw: float) -> void:
	w.shaft(w,x-wd*.5,y,wd*1.5,420,.28,pw,-7,Color(.55,.68,1.0))
	pin(w.get_child(-1),z*.55)
func web(x: float, y: float, s: float, fx: float, z := -3.3) -> void:
	Land.web(w,x,y,s,fx,1.0,-8,.9)
	pin(w.dress(x).get_child(-1),z)
	if rail != Vector4.ZERO:
		pins[-1].append(0 if y > -470.0 else 1)
func guest(x: float, y: float, who: String) -> void:
	var g := Guest.new()
	g.s = self
	g.who = who
	g.position = Vector2(x,y)
	g.z_index = -9
	w.add_child(g)
	pin(g,-4.5)
class Guest extends Node2D:
	## somebody stands in the room behind the wall. Comes and goes while nobody looks
	var s: Set3
	var who := ""
	var a: Actor
	var o := 0.0
	var seen := 0.0
	func _ready() -> void:
		o = position.x
		a = Actor.new(who,1.0)
		add_child(a)
		a.play("idle",0.001)
		a.mat.set_shader_parameter("gain",.16)
		a.mat.set_shader_parameter("rimk",.9)
		a.visible = false
	func _process(d: float) -> void:
		var dx := s.w.cam_pos.x-o
		if absf(dx) > 1500.0:
			a.visible = G.flag("letter_done") and seen < 1.0 and int(o+G.d.time*.05)%2 == 0
			return
		if a.visible:
			a.face = signf(s.w.pl.position.x-o)
			seen += d*(1.0 if absf(dx) < 420.0 else 0.0)
			if seen > 2.6 and absf(dx) > 700.0:
				a.visible = false
# ------------------------------------------------------------------ up and down
func read(n: String) -> Resource:
	## in the second thread, up to three times
	for i in 3:
		if n == "" or not ResourceLoader.exists(n):
			return null
		if ResourceLoader.load_threaded_request(n) == OK:
			while ResourceLoader.load_threaded_get_status(n) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await w.get_tree().process_frame
			var r := ResourceLoader.load_threaded_get(n)
			await w.rooms.breath(id)
			if r != null:
				return r
		await w.get_tree().create_timer(.2).timeout
	return null
var failed := 0
func bare() -> ArrayMesh:
	## no model at all: a floor, a ceiling and a wall in the dark, so that nobody ever stands in nothing
	var st := SurfaceTool.new()
	var L := len_/100.0
	for q in [[Vector3(L+2.0,.3,6.0),Vector3(L*.5,-.15,-.6)],[Vector3(L+2.0,12.0,.3),Vector3(L*.5,5.0,wall_z-.15)],[Vector3(L+2.0,.3,4.0),Vector3(L*.5,4.55,wall_z+2.0)]]:
		var b := BoxMesh.new()
		b.size = q[0]
		st.append_from(b,0,Transform3D(Basis(),q[1]))
	var a := st.commit()
	a.set_meta("parts",["room"])
	return a
func raise() -> void:
	# the model knows by name which pictures belong to it: older or newer ones can never slip under it
	held.clear()
	var M: ArrayMesh = await read("res://set/%s.res" % id)
	whole = true
	if M == null:
		failed += 1
		if failed < 3:                   # Rooms.gd asks again in a moment. Until then the door stays shut
			return
		push_error("no model for the room "+id)
		M = bare()
		whole = false
	failed = 0
	# the three pictures come through Stream.gd: counted in the memory, halved on the two lowest levels, read again when a reading goes wrong
	pics = ["c","w","a"].map(func(k): return M.get_meta("pics",{}).get(k,""))
	var T: Array = await Stream.I.fetch(pics) if M.has_meta("pics") else [null,null,null]
	for k in ["c","w","a"]:
		var q: Texture2D = T[held.size()]
		if q == null or (k == "c" and q.get_width() != int(M.get_meta("size",0))):
			if M.has_meta("pics"):
				push_error("the room %s has no picture %s" % [id,k])
			whole = false
			q = null
		held.append(q)
	held.append(await read("res://shaders/set3.gdshader"))
	vb = SubViewport.new()
	vb.own_world_3d = true
	vb.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vb)
	var root := Node3D.new()
	vb.add_child(root)
	cb = eye(vb,1)
	vf = SubViewport.new()
	vf.transparent_bg = true
	vf.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vf)
	vf.world_3d = vb.world_3d
	vb.add_to_group("eye3")
	vf.add_to_group("eye3")
	cf = eye(vf,2)
	tb = pane(vb,-45)
	tf = pane(vf,3)
	(tf.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0,0,0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	we.environment = e
	root.add_child(we)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0,.66,.36)
	lamp.omni_range = 7.5
	lamp.omni_attenuation = 1.2
	lamp.shadow_bias = .05
	lamp.light_specular = .0
	root.add_child(lamp)
	mat = ShaderMaterial.new()
	mat.shader = held[3]
	mat.set_shader_parameter("plain",0.0 if whole else 1.0)      # without its pictures it is still a room: bare walls in the dark
	if whole:
		mat.set_shader_parameter("cold_tex",held[0])
		mat.set_shader_parameter("warm_tex",held[1])
		mat.set_shader_parameter("alb_tex",held[2])
	mat.set_shader_parameter("back",wall_z)
	mat.set_shader_parameter("fog",Vector3(air.r,air.g,air.b))
	var names: Array = M.get_meta("parts")
	for i in names.size():
		var one: ArrayMesh = M.get_meta("pieces")[i] if M.has_meta("pieces") else M
		var m := MeshInstance3D.new()
		m.mesh = one
		m.material_override = mat
		if names[i] == "cloth":              # curtains move a little in the draught
			var mc := mat.duplicate()
			mc.set_shader_parameter("sway",1.0)
			m.material_override = mc
			mats.append(mc)
		m.position.x = x0/100.0
		if names[i] == "front":
			m.layers = 2
		root.add_child(m)
		if not parts.has(names[i]):      # the room itself comes in several pieces, all called "room"
			parts[names[i]] = m
		await w.rooms.breath(id)
	mats.append(mat)
	for q in pools:
		var pm := PlaneMesh.new()
		pm.size = Vector2(q[1]-q[0],q[4]-q[3])
		var m := MeshInstance3D.new()
		m.mesh = pm
		m.material_override = FX.mat("pool3",{"back":wall_z,"stir":q[5]})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(x0/100.0+(q[0]+q[1])*.5,q[2],(q[3]+q[4])*.5)
		root.add_child(m)
	# she throws a shadow on the walls too: nobody sees the shape itself, only what it takes from the light
	body = Node3D.new()
	root.add_child(body)
	for q in [[.17,.08,.80,.86],[.12,.12,.24,1.36]]:
		var c := CylinderMesh.new()
		c.bottom_radius = q[0]
		c.top_radius = q[1]
		c.height = q[2]
		c.radial_segments = 10
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = q[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		body.add_child(m)
	held.clear()
	up = true
	for k in told.keys():
		told[k].call()
func eye(v: SubViewport, layer: int) -> Camera3D:
	var c := Camera3D.new()
	c.fov = FOV
	c.near = .3
	c.far = 60
	c.cull_mask = layer
	v.add_child(c)
	c.current = true
	return c
func pane(v: SubViewport, z: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = v.get_texture()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.z_index = z
	r.light_mask = 0
	r.material = CanvasItemMaterial.new()
	r.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	r.visible = false
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.add_child(r)
	return r
func raze() -> void:
	up = false
	for q in [tb,tf,vb,vf]:
		if is_instance_valid(q):
			q.queue_free()
	parts.clear()
	mats.clear()
	mat = null
	Stream.I.let(pics)
	ql_ = -1
func climbing() -> bool:
	if rail == Vector4.ZERO or w.pl == null:
		return false
	var p := w.pl.position
	var u := (p.x-rail.x)/(rail.y-rail.x)
	return u > -.10 and u < 1.12 and p.y < -14.0 and absf(p.y-lerpf(rail.z,rail.w,clampf(u,0.0,1.0))) < 46.0
func _process(dt: float) -> void:
	var here_: bool = w.visible and w.cam_pos.x > x0-1500.0 and w.cam_pos.x < x0+len_+1500.0
	if here_ and not pins.is_empty():
		var cp: Vector2 = w.cam.position
		for i in range(pins.size()-1,-1,-1):
			var q: Array = pins[i]
			if not is_instance_valid(q[0]):
				pins.remove_at(i)
				continue
			var k := far(q[2])
			q[0].position = cp+(q[1]-cp)*k
			if q.size() > 4:             # the upper floor hides what hangs under it, when she is upstairs
				q[0].visible = (q[4] == 0) == (cp.y > -345.0)
			q[0].scale = q[3]*k
	if not up:
		return
	var md := SubViewport.UPDATE_ALWAYS if here_ else SubViewport.UPDATE_DISABLED
	var cl := here_ and climbing()
	var mf := SubViewport.UPDATE_ALWAYS if cl else SubViewport.UPDATE_DISABLED
	if vb.render_target_update_mode != md:
		vb.render_target_update_mode = md
		tb.visible = here_
	if vf.render_target_update_mode != mf:
		vf.render_target_update_mode = mf
	tf.visible = cl
	# the near rail belongs to the room as long as nobody is on the steps
	cb.cull_mask = 1 if cl else 3
	if not here_:
		return
	t += dt
	var ql := Q.n()
	var sz: Vector2i = Vector2i((Vector2(G.main.vp.size)*float(Q.v("k3"))).max(Vector2(64,64)))
	if vb.size != sz or ql != ql_:
		ql_ = ql
		vb.size = sz
		vf.size = sz
		vb.msaa_3d = int(Q.v("k3aa")) as Viewport.MSAA
		vf.msaa_3d = int(Q.v("k3aa")) as Viewport.MSAA
		vb.positional_shadow_atlas_size = int(Q.v("k3sh"))
		lamp.shadow_enabled = int(Q.v("k3sh")) > 0
		lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID if ql < 4 else OmniLight3D.SHADOW_CUBE
	var z: float = w.cam.zoom.x
	var s := w.view/z
	var c: Vector2 = w.cam.position
	for r in [tb,tf]:
		r.size = s
		r.pivot_offset = s*.5
		r.position = c-s*.5
		r.rotation = w.cam.rotation
	var d := s.y/100.0*.5/tan(deg_to_rad(FOV*.5))
	for q in [cb,cf]:
		q.position = Vector3(c.x/100.0,-c.y/100.0,d)
		q.rotation.z = -w.cam.rotation
	var lan = w.pl.act.lan
	var p: Vector2 = lan.global_position if lan else w.pl.position+Vector2(0,-90)
	lamp.position = Vector3(p.x/100.0,-p.y/100.0,.55)
	lamp.light_energy = lerpf(lamp.light_energy,(1.5+.12*sin(t*11.0)+.09*sin(t*17.0)) if w.pl.act.lantern_on else 0.0,1.0-exp(-dt*8.0))
	for g in gates:
		if parts.has(g[0]):
			parts[g[0]].position.y = -float(g[1].call())/100.0
	body.position = Vector3(w.pl.position.x/100.0,-w.pl.position.y/100.0,0.0)
	var dim: float = 1.0-.62*float(w.seek.dim if w.seek and w.zone == "house" else 0.0)
	var kk := Vector3(cold*dim,warm*dim*(1.0+.05*sin(t*7.3)+.035*sin(t*17.9+1.0)+.02*sin(t*31.0)),1.0)
	for q in mats:
		q.set_shader_parameter("k",kk)
