class_name Birds extends Node2D
## A few crows that turn in front of the moon, very far away. Now and then one of them leaves the circle and comes down over the roofs.
## crow() draws one drawing of the sheet tex/crow.png (source/art/crow.py) for everybody who has birds: 0..7 one beat of the wings, 8..11 at rest
static func crow(ci: CanvasItem, p: Vector2, s: float, f: float, n: int, rot := 0.0, m := Color(1,1,1)) -> void:
	## p is where its feet are at rest, or the middle of the body in the air. s: 1 is a bird a metre long
	var c := Vector2(n%8,n/8)*256.0
	ci.draw_set_transform(p,rot*f,Vector2(f,1.0)*s*.56)
	ci.draw_texture_rect_region(FX.tex("crow"),Rect2(-128,-178 if n >= 8 else -146,256,256),Rect2(c,Vector2(256,256)),m)
	ci.draw_set_transform(Vector2.ZERO)
static func beat(t: float) -> int:
	## the wing comes down fast and goes up slowly
	var u := fposmod(t,1.0)
	return int(u*1.35*5.0) if u < .74 else 5+int((u-.74)/.26*3.0)
var w: World
var B: Array = []
func _ready() -> void:
	light_mask = 0
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	z_index = -91
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var r := RandomNumberGenerator.new()
	r.seed = 19
	for i in 7:
		B.append({"a":r.randf()*TAU,"r":r.randf_range(.75,1.9),"v":r.randf_range(.07,.13),"h":r.randf_range(-.5,.4),"p":r.randf()*9.0,"s":r.randf_range(.10,.17),"e":r.randf_range(.22,.42)})
func _process(_dt: float) -> void:
	visible = w.moon_s != null and w.moon_s.visible and w.zone in ["village","wood","chapel","roof"]
	if visible:
		queue_redraw()
func _draw() -> void:
	var o := w.moon_s.position
	var R := w.moon_size*.5/w.cam_z
	for q in B:
		var a: float = q.a+FX.t*q.v+.3*sin(FX.t*.11+q.p)
		var p := o+Vector2(cos(a)*R*q.r,(sin(a)*float(q.e)+float(q.h))*R+sin(FX.t*.4+q.p)*6.0)
		var glide := sin(FX.t*.37+q.p*3.0) > .25
		var n := 2 if glide else beat(FX.t*1.7+q.p)
		var k: float = q.s*(1.0+.25*sin(a))/w.cam_z*1.5
		crow(self,p,k,-signf(sin(a)+.001)*1.0,n,-.12*cos(a),Color(1.6,1.0,1.2,.92))
