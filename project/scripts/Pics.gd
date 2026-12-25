class_name Pics extends Control
## Painted cutscene pictures. Each is a stack of layers that drift apart as the lens moves; one picture melts into the next.
const N := {"s_fall":2,"s_bed":2,"s_quarrel":3,"s_ice":3,"s_grave":3,"s_two":3,"s_rise":2,"s_last":2}
var cur: Pic
var back: ColorRect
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
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		modulate.a = 0.0
		var b := ColorRect.new()
		b.color = Color(.004,.005,.012)
		b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		for i in Pics.N[n]:
			var r := TextureRect.new()
			r.texture = FX.tex("%s_%d" % [n,i])
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(r)
			L.append(r)
		top = Control.new()
		top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(top)
		if o.has("draw"):
			top.draw.connect(func(): o.draw.call(top,self))
		place()
	## where a point of the painting (1920x1080) lands on the screen, for a given layer
	func at(p: Vector2, i := 1) -> Vector2:
		var r: TextureRect = L[mini(i,L.size()-1)]
		return r.position+p*r.size.x/1920.0
	func k() -> float:
		return L[0].size.x/1920.0
	func place() -> void:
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
		t += d
		a = move_toward(a,0.0 if dying else 1.0,d/maxf(.01,dt if dying else fade))
		# the old picture stays whole underneath while the new one comes through it
		modulate.a = smoothstep(0,1,a) if not dying or G.main.cine.pics.cur == null else 1.0
		if dying and a <= 0.0:
			queue_free()
			return
		place()
		top.queue_redraw()
