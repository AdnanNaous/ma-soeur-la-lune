extends SceneTree
## Run in a disposable Godot 4.6.3 project containing LanternFxBudget.gd.
## Real framebuffer proof of the exact two draw calls, not full-game/device FPS.
class Stroke extends Node2D:
	func _draw() -> void:
		var samples: Array = []
		for i in 18:
			samples.append(Vector2(20.0+i*12.0,100.0))
		var style := LanternFxBudget.trail_style(samples,Color(1,.55,.2),0.0,1.0)
		draw_polyline_colors(style.points,style.glow,style.outer_width,true)
		draw_polyline_colors(style.points,style.core,style.inner_width,true)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(280,200)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stroke := Stroke.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	stroke.material = add
	stroke.light_mask = 0
	vp.add_child(stroke)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	var count := 0
	if image != null and not image.is_empty():
		for x in range(140,210):
			var c := image.get_pixel(x,100)
			if c.r > .30 and c.g > .15:
				count += 1
	print("MOBILE_TRAIL_REAL_FRAMEBUFFER_PIXELS=",count," FAILURES=",0 if count>=60 else 1)
	quit(0 if count>=60 else 1)
