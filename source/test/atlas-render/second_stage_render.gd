extends SceneTree
## Actual authored art proof in a real GL framebuffer, not synthetic colors.
## The source files stay untouched. This models Godot 4.6 cubic size-limit
## import plus the existing Stream logical-size override and normal-map UVs.
const ACTORS := ["ch_bastien","ch_corbeau","ch_crawler","ch_elodie"]
const NORMALS := ["wallcrypt","iwall","mill","fg_canopy_a","fg_canopy_b","fg_branch_a","fg_branch_b","spire_a","spire_b","arch_street","archway","fg_trunk","rootsv","rocks_b","battle","tent","laundry_pole"]
const PANEL := Vector2i(300,360)
var asset_root := ""
var viewport: SubViewport
var sprite_shader: Shader
var normal_shader: Shader
var checks := 0
var failures := 0
var actors_checked := 0
var normals_checked := 0
func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Actual GL framebuffer required")
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):
			asset_root=arg.trim_prefix("--asset-root=")
	if asset_root.is_empty():
		push_error("Missing authored project root")
		quit(2)
		return
	call_deferred("run")
func art(name_: String) -> Image:
	return Image.load_from_file(asset_root+"/tex/"+name_+".png")
func texture(image_: Image, logical: Vector2i) -> ImageTexture:
	var t := ImageTexture.create_from_image(image_)
	t.set_size_override(logical)
	return t
func shrink(image_: Image, bound: int) -> Image:
	var im := image_.duplicate() as Image
	var w := im.get_width()
	var h := im.get_height()
	if maxi(w,h)>bound:
		if w>=h:
			h=maxi(1,int(float(h)*bound/w))
			w=bound
		else:
			w=maxi(1,int(float(w)*bound/h))
			h=bound
		im.resize(w,h,Image.INTERPOLATE_CUBIC)
	return im
func material(shader_: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=shader_
	return m
func canvas(albedo: Image, normal: Image, half: bool) -> CanvasTexture:
	var c := CanvasTexture.new()
	var a := shrink(albedo,maxi(albedo.get_width(),albedo.get_height())/2) if half else albedo
	var b := shrink(normal,maxi(normal.get_width(),normal.get_height())/2) if half else normal
	c.diffuse_texture=texture(a,albedo.get_size())
	c.normal_texture=texture(b,normal.get_size())
	c.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	return c
func actor(tex: CanvasTexture, frame: Rect2, side: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered=false
	s.region_enabled=true
	s.region_rect=frame
	s.region_filter_clip_enabled=true
	s.texture=tex
	s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var k := minf(250.0/frame.size.x,320.0/frame.size.y)
	s.scale=Vector2.ONE*k
	s.position=Vector2(side*PANEL.x,0)+Vector2(PANEL)*.5-frame.size*k*.5
	s.material=material(sprite_shader)
	viewport.add_child(s)
	return s
func compare(label: String, max_mean: float, max_alpha_drift: float) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := viewport.get_texture().get_image()
	if im==null or im.is_empty():
		push_error("Missing framebuffer: "+label)
		return false
	var count := 0
	var difference := 0.0
	var old_area := 0
	var new_area := 0
	for y in range(0,PANEL.y,2):
		for x in range(0,PANEL.x,2):
			var a := im.get_pixel(x,y)
			var b := im.get_pixel(x+PANEL.x,y)
			if a.a>.12:
				old_area+=1
			if b.a>.12:
				new_area+=1
			if maxf(a.a,b.a)<.08:
				continue
			# Compare premultiplied visible color and alpha, not transparent RGB.
			difference+=(absf(a.r*a.a-b.r*b.a)+absf(a.g*a.a-b.g*b.a)+absf(a.b*a.a-b.b*b.a)+absf(a.a-b.a))*.25
			count+=1
	var mean := difference/maxf(1.0,count)
	var drift := absf(old_area-new_area)/maxf(1.0,old_area)
	var ok := count>64 and old_area>64 and mean<=max_mean and drift<=max_alpha_drift
	checks+=1
	if not ok:
		failures+=1
		push_error("Actual art comparison failed: %s mean=%0.4f silhouette=%0.4f visible=%d" % [label,mean,drift,count])
	print("ACTUAL_ART %s mean=%0.4f silhouette=%0.4f visible=%d result=%s"%[label,mean,drift,count,"ok" if ok else "fail"])
	return ok
func run() -> void:
	viewport=SubViewport.new()
	viewport.size=Vector2i(PANEL.x*2,PANEL.y)
	viewport.disable_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	sprite_shader=Shader.new()
	sprite_shader.code="""shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec4 a=texture(TEXTURE,UV); vec3 n=normalize(texture(NORMAL_TEXTURE,UV).rgb*2.0-1.0);
	float l=.72+.28*max(0.0,dot(n,normalize(vec3(.35,-.4,.85))));
	COLOR=vec4(a.rgb*l,a.a);
}"""
	normal_shader=Shader.new()
	normal_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D diffuse_map: source_color, filter_linear;
uniform sampler2D normal_map: filter_linear;
void fragment(){
	vec4 a=texture(diffuse_map,UV); vec3 n=normalize(texture(normal_map,UV).rgb*2.0-1.0);
	float l=.65+.35*max(0.0,dot(n,normalize(vec3(.35,-.4,.85))));
	COLOR=vec4(a.rgb*l,a.a);
}"""
	for name_ in ACTORS:
		var a := art(name_)
		var n := art(name_+"_n")
		var meta = JSON.parse_string(FileAccess.get_file_as_string(asset_root+"/data/"+name_+".json"))
		if a==null or n==null or a.is_empty() or n.is_empty() or not meta is Dictionary:
			failures+=1
			push_error("Missing actual NPC art "+name_)
			continue
		var original := canvas(a,n,false)
		var compact := canvas(a,n,true)
		for anim in meta["anims"]:
			var frames: Array=meta["anims"][anim]["f"]
			var indices := [0,frames.size()/2] if frames.size()>1 else [0]
			for idx in indices:
				var f: Array=frames[int(idx)]
				var frame := Rect2(f[0],f[1],f[2],f[3])
				var l := actor(original,frame,0)
				var r := actor(compact,frame,1)
				if l.get_rect().size!=r.get_rect().size or l.get_rect().size!=frame.size:
					failures+=1
				await compare(name_+"/"+str(anim)+"/"+str(idx),.045,.06)
				l.queue_free()
				r.queue_free()
				await process_frame
				actors_checked+=1
	for name_ in NORMALS:
		var a := art(name_)
		var n := art(name_+"_n")
		if a==null or n==null or a.is_empty() or n.is_empty():
			failures+=1
			push_error("Missing decorative normal art "+name_)
			continue
		if maxi(n.get_width(),n.get_height())<=1024:
			continue
		var smaller := shrink(n,1024)
		var size_ := Vector2(a.get_size())*minf(250.0/a.get_width(),320.0/a.get_height())
		var diffuse_tex := ImageTexture.create_from_image(a)
		var sprites: Array[ColorRect]=[]
		for side in 2:
			var c := ColorRect.new()
			c.size=size_
			c.position=Vector2(side*PANEL.x,0)+Vector2(PANEL)*.5-size_*.5
			var m := material(normal_shader)
			m.set_shader_parameter("diffuse_map",diffuse_tex)
			m.set_shader_parameter("normal_map",ImageTexture.create_from_image(n if side==0 else smaller))
			c.material=m
			viewport.add_child(c)
			sprites.append(c)
		await compare("normal/"+name_,.025,.005)
		for c in sprites:
			c.queue_free()
		await process_frame
		normals_checked+=1
	if actors_checked<20 or normals_checked<10:
		failures+=1
		push_error("Incomplete actual art check coverage")
	print("SECOND_STAGE_ACTUAL_FRAMEBUFFER_CHECKS=%d ACTOR_FRAMES=%d NORMAL_MAPS=%d FAILURES=%d"%[checks,actors_checked,normals_checked,failures])
	quit(0 if failures==0 else 2)
