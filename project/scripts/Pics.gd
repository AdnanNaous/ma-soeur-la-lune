class_name Pics extends Control
## The films of the story (clip/NAME.ogv, made in Blender by source/art/bl/shots.py). One melts into the next, the last frame stays as long as the words need.
## When a film is missing or this device cannot play it, one frame of it stands in (tex/still_NAME.webp).
const LOOP := ["s_last"]
var cur: Pic
var back: ColorRect
static func film(n: String) -> String:
	var f := "res://clip/%s.ogv" % n
	return f if ResourceLoader.exists(f) else ""
## one quiet frame of a film, for menus. null when there is none
static func still(n: String) -> Texture2D:
	var f := "res://tex/still_%s.webp" % n
	return load(f) if ResourceLoader.exists(f) else null
func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# black behind the pictures, so nothing older ever shows through the first one
	back = ColorRect.new()
	back.color = Color(.004,.005,.012)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.visible = false
	add_child(back)
func open(n: String, o := {}) -> Pic:
	var p := Pic.new()
	p.n = n
	p.o = o
	p.fade = o.get("fade",1.4)
	if cur and is_instance_valid(cur):
		cur.dying = true
		cur.dt = p.fade
	cur = p
	back.visible = true
	add_child(p)
	return p
func close(s := 1.0) -> void:
	if cur and is_instance_valid(cur):
		cur.dying = true
		cur.dt = s
	cur = null
	back.visible = false
class Pic extends Control:
	var n := ""
	var o := {}
	var t := 0.0
	var a := 0.0
	var fade := 1.4
	var dying := false
	var dt := 1.0
	var top: Control
	var under: ColorRect
	var vid: VideoStreamPlayer      # null: only the still
	var scr: TextureRect
	var len := 0.0
	var late := 0.0
	var ran := false                # its first picture has come
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		under = ColorRect.new()
		under.color = Color(.004,.005,.012)
		under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(under)
		scr = TextureRect.new()
		scr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		scr.material = FX.mat("pic",{"rv":0.0,"crt":1.0 if G.cfg.get("crt",true) else 0.0})
		add_child(scr)
		roll()
		top = Control.new()
		top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(top)
		if o.has("draw"):
			top.draw.connect(func(): o.draw.call(top,self))
		place()
	func roll() -> void:
		var st: VideoStream = load(Pics.film(n)) if Pics.film(n) != "" else null
		if st == null:
			scr.texture = Pics.still(n)
			return
		vid = VideoStreamPlayer.new()
		vid.stream = st
		vid.loop = n in Pics.LOOP
		vid.visible = false
		vid.volume_db = -80.0
		add_child(vid)
		vid.play()
		scr.texture = vid.get_video_texture()
		len = vid.get_stream_length()
	## a film stops on its last frame and waits for the words. One that never starts gives way to its still
	func hold() -> void:
		ran = ran or vid.stream_position > 0.0
		if not ran and DisplayServer.get_name() != "headless":
			vid.queue_free()
			vid = null
			scr.texture = Pics.still(n)
		elif not vid.loop and len > 0.5 and not vid.paused and vid.stream_position > len-.10:
			vid.paused = true
	## where a point of the picture (1920x1080) lands on the screen
	func at(p: Vector2, _i := 1) -> Vector2:
		return scr.position+p*scr.size.x/1920.0
	func k() -> float:
		return scr.size.x/1920.0
	func place() -> void:
		# the camera moves inside the film; here it only fills the glass, and breathes a little while it waits
		late += get_process_delta_time() if vid == null or vid.paused else 0.0
		var f := maxf(size.x/1920.0,size.y/1080.0)*(1.03+.03*(1.0-exp(-late*.12)))
		scr.size = Vector2(1920,1080)*f
		scr.position = (size-scr.size)*.5
		(scr.material as ShaderMaterial).set_shader_parameter("asp",size.x/maxf(1.0,size.y))
	func _process(d: float) -> void:
		if vid:
			if a <= 0.0 and not dying and not ran and vid.stream_position <= 0.0 and t < 1.0 and DisplayServer.get_name() != "headless":
				t += minf(d,.1)      # the first picture is still on its way; one long hiccup is no reason to give up
				return
			hold()
		t += d
		a = move_toward(a,0.0 if dying else 1.0,d/maxf(.01,dt if dying else fade))
		# the old picture stays whole underneath while the new one comes through it
		var leaving: bool = dying and G.main.cine.pics.cur == null
		modulate.a = smoothstep(0,1,a) if leaving else 1.0
		under.color.a = smoothstep(.55,1.0,a) if not dying else 1.0
		top.modulate.a = smoothstep(.3,1.0,a)
		if not dying:
			(scr.material as ShaderMaterial).set_shader_parameter("rv",a)
		if dying and a <= 0.0:
			queue_free()
			return
		place()
		top.queue_redraw()
