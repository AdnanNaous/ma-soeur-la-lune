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
var mat: ShaderMaterial
var parts := {}                  # name -> MeshInstance3D
var pins: Array = []             # [node, place at the wall, depth in metres, its own scale]
var fires: Array = []
var warm := 1.0
var cold := 1.0
var up := false
var ql_ := -1
var t := 0.0
var held: Array = []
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
func pin(n: CanvasItem, z := WALL) -> CanvasItem:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pins.append([n,n.position,z,n.scale])
	return n
func unpin(n: CanvasItem) -> void:
	pins = pins.filter(func(q): return q[0] != n)
func part(n: String, on: bool) -> void:
	if parts.has(n):
		parts[n].visible = on
func raise() -> void:
	var L := ["res://set/%s.res" % id,"res://set/%s_c.webp" % id,"res://set/%s_w.webp" % id,"res://set/%s_a.webp" % id,"res://shaders/set3.gdshader"]
	for n in L:
		ResourceLoader.load_threaded_request(n)
	held.clear()
	for n in L:
		while ResourceLoader.load_threaded_get_status(n) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await w.get_tree().process_frame
		held.append(ResourceLoader.load_threaded_get(n))
		await w.rooms.breath(id)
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
	mat.shader = held[4]
	mat.set_shader_parameter("cold_tex",held[1])
	mat.set_shader_parameter("warm_tex",held[2])
	mat.set_shader_parameter("alb_tex",held[3])
	var M: ArrayMesh = held[0]
	var names: Array = M.get_meta("parts")
	for i in M.get_surface_count():
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,M.surface_get_arrays(i))
		var m := MeshInstance3D.new()
		m.mesh = one
		m.material_override = mat
		m.position.x = x0/100.0
		if names[i] == "front":
			m.layers = 2
		root.add_child(m)
		parts[names[i]] = m
		await w.rooms.breath(id)
	held.clear()
	up = true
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
	mat = null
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
		lamp.shadow_enabled = ql >= 2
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
	var dim: float = 1.0-.62*float(w.seek.dim if w.seek and w.zone == "house" else 0.0)
	mat.set_shader_parameter("k",Vector3(cold*dim,warm*dim*(1.0+.05*sin(t*7.3)+.035*sin(t*17.9+1.0)+.02*sin(t*31.0)),1.0))
