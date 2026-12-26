class_name Pics extends Control
## The films of the story (clip/NAME.ogv, made in Blender by source/art/bl/shots.py). One melts into the next, the last frame stays as long as the words need.
## When a film is missing, the old painting stands in: a stack of layers that drift apart as the lens moves.
const LOOP := ["s_last"]
const N := {"s_fall":2,"s_bed":2,"s_quarrel":3,"s_ice":3,"s_grave":3,"s_two":3,"s_rise":2,"s_last":2}
var cur: Pic
var back: ColorRect
static func film(n: String) -> String:
	var f := "res://clip/%s.ogv" % n
	return f if ResourceLoader.exists(f) else ""
## one quiet frame of a film, for menus. null when there is none
static func still(n: String) -> Texture2D:
	return FX.tex("still_"+n) if ResourceLoader.exists("res://tex/still_%s.webp" % n) else null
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
	var L: Array = []
	var top: Control
	var under: ColorRect
	var air: Air
	var vid: VideoStreamPlayer      # null: the old painting
	var scr: TextureRect
	var len := 0.0
	var late := 0.0
	const WET := ["s_ice","s_two"]
	const AIR := {"s_fall":"snow","s_bed":"dust","s_quarrel":"snow","s_ice":"bubble","s_two":"bubble","s_grave":"snow","s_rise":"snow","s_last":"ember"}
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		var b := ColorRect.new()
		under = b
		b.color = Color(.004,.005,.012)
		b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		if Pics.film(n) != "":
			roll()
		for i in (0 if vid else int(Pics.N.get(n,0))):
			var r := TextureRect.new()
			r.texture = FX.tex("%s_%d" % [n,i])
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			r.material = FX.mat("pic",{"idx":float(i),"rv":0.0,"water":1.0 if n in WET else 0.0,"seed":randf()*9.0+i})
			add_child(r)
			L.append(r)
		air = Air.new()
		air.kind = AIR.get(n,"dust")
		air.visible = vid == null      # a film has its own snow
		air.set_process(vid == null)
		add_child(air)
		top = Control.new()
		top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(top)
		if o.has("draw"):
			top.draw.connect(func(): o.draw.call(top,self))
		place()
	func roll() -> void:
		vid = VideoStreamPlayer.new()
		vid.stream = load(Pics.film(n))
		vid.loop = n in Pics.LOOP
		vid.visible = false
		vid.volume_db = -80.0
		add_child(vid)
		scr = TextureRect.new()
		scr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		scr.material = FX.mat("pic",{"film":1.0,"rv":0.0,"seed":randf()*9.0})
		add_child(scr)
		L.append(scr)
		vid.play()
		scr.texture = vid.get_video_texture()
		len = vid.get_stream_length()
	## a film stops on its last frame and waits for the words
	func hold() -> void:
		if vid and not vid.loop and len > 0.5 and not vid.paused and vid.stream_position > len-.10:
			vid.paused = true
	## where a point of the painting (1920x1080) lands on the screen, for a given layer
	func at(p: Vector2, i := 1) -> Vector2:
		var r: TextureRect = L[mini(i,L.size()-1)]
		return r.position+p*r.size.x/1920.0
	func k() -> float:
		return L[0].size.x/1920.0
	func place() -> void:
		if vid:      # the camera moves inside the film; here it only fills the glass, and breathes a little while it waits
			late += get_process_delta_time() if vid.paused else 0.0
			var f := maxf(size.x/1920.0,size.y/1080.0)*(1.01+.03*(1.0-exp(-late*.12)))
			scr.size = Vector2(1920,1080)*f
			scr.position = (size-scr.size)*.5
			return
		var u := t/float(o.get("dur",9.0))
		var e := u if u < 1.0 else 1.0+(u-1.0)*.35
		var z: float = lerpf(o.get("z0",1.05),o.get("z1",1.13),e)
		var p: Vector2 = (o.get("p0",Vector2.ZERO) as Vector2).lerp(o.get("p1",Vector2.ZERO),smoothstep(0,1,minf(1.0,u)))
		var c := maxf(size.x/1920.0,size.y/1080.0)*1.03
		for i in L.size():
			var d: float = [.45,1.0,1.7][i]
			var s := c*(1.0+(z-1.0)*d)
			var sz := Vector2(1920,1080)*s
			L[i].size = sz
			var off := p*c*d+Vector2(sin(t*.31+i)*3.0,cos(t*.23+i*2.0)*2.4)*d
			var q := (size-sz)*.5+off
			q.x = clampf(q.x,size.x-sz.x,0.0) if i == 0 else q.x
			q.y = clampf(q.y,size.y-sz.y,0.0) if i == 0 else q.y
			L[i].position = q
	func _process(d: float) -> void:
		# a painting begins when it is here, not before
		if vid:
			if a <= 0.0 and not dying and vid.stream_position <= 0.0 and t < 1.0 and DisplayServer.get_name() != "headless":
				t += d
				return
			hold()
		elif a <= 0.0 and not dying and not Stream.I.ready_for(range(L.size()).map(func(i): return "%s_%d" % [n,i])):
			return
		t += d
		a = move_toward(a,0.0 if dying else 1.0,d/maxf(.01,dt if dying else fade))
		# the old picture stays whole underneath while the new one comes through it
		var leaving: bool = dying and G.main.cine.pics.cur == null
		modulate.a = smoothstep(0,1,a) if leaving else 1.0
		under.color.a = smoothstep(.55,1.0,a) if not dying else 1.0
		air.modulate.a = a
		top.modulate.a = smoothstep(.3,1.0,a)
		if not dying:
			for i in L.size():   # the land first, then the people, then what is close to the glass
				(L[i].material as ShaderMaterial).set_shader_parameter("rv",a if vid else clampf(a*1.35-i*.17,0,1))
		if dying and a <= 0.0:
			queue_free()
			return
		place()
		top.queue_redraw()

class Air extends Control:
	## what hangs between the picture and the lens
	var kind := "dust"
	var P: Array = []
	var t := 0.0
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in (54 if kind == "snow" else 34):
			P.append([randf(),randf(),randf_range(.3,1.0),randf()*TAU])
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var k := size.y/1080.0
		for q in P:
			var z: float = q[2]
			var x: float = q[0]
			var y: float = q[1]
			match kind:
				"snow":
					y = fposmod(y+t*.035*z,1.0)
					x = fposmod(x-t*.012*z+sin(t*.6+q[3])*.012,1.0)
					UI.dot(self,Vector2(x*size.x,y*size.y),(3.0+7.0*z*z)*k,Color(.86,.91,1.0,.30+.35*z))
				"bubble":
					y = fposmod(y-t*.05*z,1.0)
					x += sin(t*1.1+q[3]+y*9.0)*.006
					var o := Vector2(x*size.x,y*size.y)
					UI.dot(self,o,(7.0+12.0*z)*k,Color(.60,.76,1.0,.10+.10*z))
					UI.dot(self,o+Vector2(-2,-3)*z*k,(2.0+2.2*z)*k,Color(.92,.97,1.0,.45*z))
				"ember":
					y = fposmod(y-t*.022*z,1.0)
					x = fposmod(x+sin(t*.5+q[3])*.02,1.0)
					UI.dot(self,Vector2(x*size.x,y*size.y),(3.0+4.0*z)*k,Color(1.0,.42,.26,.5*z*(.6+.4*sin(t*3.0+q[3]))))
				_:
					y = fposmod(y+sin(t*.2+q[3])*.02-t*.006*z,1.0)
					x = fposmod(x+t*.005*z,1.0)
					UI.dot(self,Vector2(x*size.x,y*size.y),(2.5+4.0*z)*k,Color(1.0,.86,.66,.22*z*(.7+.3*sin(t+q[3]))))
