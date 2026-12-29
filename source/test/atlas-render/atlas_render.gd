extends SceneTree
## Real offscreen framebuffer test. Run on Xvfb/Mesa, not --headless.
## Models Actor.gd: an authored pixel RegionRect on Sprite2D with CanvasTexture
## composed of diffuse and normal ImageTextures with logical-size overrides.
const LOGICAL := Vector2i(128,96)
const FRAME := Rect2(32,24,64,48)
const COLS := [Color(1,0,0),Color(0,1,0),Color(0,0,1),Color(1,1,0)]
const NORMS := [Color(.25,.5,1),Color(.75,.5,1),Color(.5,.25,1),Color(.5,.75,1)]
var vp: SubViewport
var shader: Shader
func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Real renderer required; headless dummy is not evidence")
		quit(2)
		return
	call_deferred("verify")
func patterned(size_: Vector2i, colors: Array) -> Image:
	var im := Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
	im.fill(Color(.09,.09,.09))
	# Four quadrants *within* the central authored frame; surrounding pixels
	# are a different colour so incorrect UV remapping cannot falsely pass.
	for i in 4:
		var x := size_.x/4+(i%2)*size_.x/4
		var y := size_.y/4+(i/2)*size_.y/4
		im.fill_rect(Rect2i(x,y,size_.x/4,size_.y/4),colors[i])
	return im
func texture(im: Image, logical: Vector2i) -> ImageTexture:
	var t := ImageTexture.create_from_image(im)
	t.set_size_override(logical)
	return t
func canvas(shrink: bool) -> CanvasTexture:
	var c := CanvasTexture.new()
	var dc := LOGICAL/2 if shrink else LOGICAL
	var nc := LOGICAL/4 if shrink else LOGICAL/2
	c.diffuse_texture = texture(patterned(dc,COLS),LOGICAL)
	c.normal_texture = texture(patterned(nc,NORMS),LOGICAL/2)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return c
func actor(tex: CanvasTexture, p: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.region_enabled = true
	s.region_rect = FRAME
	s.offset = Vector2(-7,-11)
	s.position = p
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = shader
	s.material = m
	vp.add_child(s)
	return s
func verify() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(160,120)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	shader = Shader.new()
	shader.code = """shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec4 albedo=texture(TEXTURE,UV);
	vec4 normal_=texture(NORMAL_TEXTURE,UV);
	COLOR=vec4(albedo.rgb*0.7+normal_.rgb*0.3,1.0);
}"""
	var original := actor(canvas(false),Vector2(11,16))
	var reduced := actor(canvas(true),Vector2(91,16))
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	if im == null or im.is_empty():
		push_error("No rendered framebuffer")
		quit(2)
		return
	var failures := 0
	var checks := 0
	# Rect equality catches physical-size leak; pixels prove source atlas region UVs.
	if original.get_rect() != reduced.get_rect() or original.get_rect().size != FRAME.size:
		failures += 1
	for i in 4:
		var x := 4+16+(i%2)*32
		var y := 5+12+(i/2)*24
		var a := im.get_pixel(x,y)
		var b := im.get_pixel(x+80,y)
		var expected: Color = COLS[i]*0.7+NORMS[i]*0.3
		checks += 1
		if a.to_rgba32() != b.to_rgba32() or absf(a.r-expected.r) > .03 or absf(a.g-expected.g) > .03 or absf(a.b-expected.b) > .03:
			push_error("Frame quadrant %d differs: full %s small %s expected %s" % [i,a,b,expected])
			failures += 1
	print("ATLAS_RENDER_CHECKS=%d FAILURES=%d backend=%s" % [checks,failures,RenderingServer.get_current_rendering_method()])
	var set_failures: int = await verify_set3()
	quit(failures+set_failures)

## Set3.gd uses a spatial sampler at normalized UV and separately validates
## the logical texture width. Two quads exercise precisely that contract.
func set_quad(world: SubViewport, tex: ImageTexture, shader_: Shader, x: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.2,1.2)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.x = x
	var mat := ShaderMaterial.new()
	mat.shader = shader_
	mat.set_shader_parameter("atlas",tex)
	node.material_override = mat
	world.add_child(node)
	return node
func verify_set3() -> int:
	var world := SubViewport.new()
	world.size = Vector2i(160,120)
	world.own_world_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.4
	camera.position = Vector3(0,0,3)
	world.add_child(camera)
	camera.make_current()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas: source_color, filter_nearest;
void fragment() { ALBEDO = texture(atlas,UV).rgb; }
"""
	var a := texture(patterned(LOGICAL,COLS),LOGICAL)
	var b := texture(patterned(LOGICAL/2,COLS),LOGICAL)
	set_quad(world,a,sh,-.8)
	set_quad(world,b,sh,.8)
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image_ := world.get_texture().get_image()
	var failures := 0
	# Logical width must match the authored Set3 mesh metadata even though
	# the backing image is half size.
	if a.get_width() != LOGICAL.x or b.get_width() != LOGICAL.x:
		failures += 1
	if image_ == null or image_.is_empty():
		push_error("No spatial framebuffer")
		return failures+1
	var seen: Dictionary = {}
	for dy in [-8,8]:
		for dx in [-8,8]:
			var va := image_.get_pixel(40+dx,60+dy)
			var vb := image_.get_pixel(120+dx,60+dy)
			seen[va.to_rgba32()] = true
			if va.to_rgba32() != vb.to_rgba32() or maxf(va.r,maxf(va.g,va.b)) < .7:
				push_error("Set3 normalized UV mismatch: %s vs %s" % [va,vb])
				failures += 1
	if seen.size() != 4:
		failures += 1
	print("SET3_RENDER_CHECKS=4 FAILURES=%d" % failures)
	return failures
