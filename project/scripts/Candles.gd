class_name Candles extends Node2D
## A family of wax candles that has been burning for a long time: every one has its own height, its own drips and its own nerves.
## The flames lean with the draught, and bow when somebody runs past.
var w: World
var C: Array = []
var fl: Node2D
var lean := 0.0
var lit := true:              # wax without fire
	set(v):
		lit = v
		if fl:
			fl.visible = v
		queue_redraw()
static func at(w: World, x: float, y: float, n: int, sd: int, light := .5, z := -5, wide := 0.0) -> Candles:
	var c := Candles.new()
	c.w = w
	c.position = Vector2(x,y)
	c.z_index = z
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var span := wide if wide > 0.0 else 9.0*n
	for i in n:
		var u := (i+.5)/n
		c.C.append({"x":(u-.5)*span+r.randf_range(-3,3),"y":r.randf_range(-3,5),"h":r.randf_range(9,40)*(1.0-.5*absf(u*2.0-1.0)),"b":r.randf_range(3.4,6.2),"p":r.randf()*9.0,"d":r.randf_range(-1,1)})
	c.C.sort_custom(func(a,b): return a.y < b.y)
	w.add_child(c)
	if light > 0.0:
		w.lamp_light(x,y-34.0,190.0+26.0*n,light,Color(1,.56,.26),false)
	return c
func _ready() -> void:
	light_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	fl = Node2D.new()
	fl.light_mask = 0
	fl.material = FX.add_mat()
	fl.draw.connect(flames)
	fl.visible = lit
	add_child(fl)
func _process(dt: float) -> void:
	if absf(global_position.x-FX.cam.x) > 1300.0:
		return
	var to := FX.local_wind(global_position.x)*.25
	if w and w.pl:
		var d: Vector2 = w.pl.global_position-global_position
		if absf(d.x) < 110.0 and absf(d.y) < 160.0:
			to += clampf(w.pl.velocity.x/420.0,-1.2,1.2)*(1.0-absf(d.x)/110.0)
	lean = lerpf(lean,to,1.0-exp(-dt*9.0))
	fl.queue_redraw()
func _draw() -> void:
	for q in C:
		var b: float = q.b
		var o := Vector2(q.x,q.y)
		var h: float = q.h
		var gl := 1.0 if lit else .16
		# wax lets the light through near the flame and is only a dark shape at its foot
		draw_polygon(PackedVector2Array([o+Vector2(-b,2),o+Vector2(-b*.86,-h*.55),o+Vector2(-b*.80,-h),o+Vector2(b*.80,-h+q.d),o+Vector2(b*.86,-h*.5),o+Vector2(b,2)]),PackedColorArray([Color(.13,.075,.055),Color(.36,.20,.12),Color(.92,.58,.32)*gl+Color(0,0,.02,1.0-gl),Color(.88,.52,.28)*gl+Color(0,0,.02,1.0-gl),Color(.28,.15,.09),Color(.10,.055,.045)]))
		for k in 3:   # drips that ran down and stayed
			var x: float = lerpf(-b*.9,b*.9,(k+.5)/3.0)
			var l: float = h*(.25+.5*absf(sin(q.p*3.0+k*2.1)))
			draw_line(o+Vector2(x,-h+1.5),o+Vector2(x*1.12,-h+l),Color(.66*gl,.40*gl,.24*gl),2.1,true)
			draw_circle(o+Vector2(x*1.12,-h+l),1.7,Color(.60*gl,.35*gl,.20*gl),true,-1.0,true)
		draw_colored_polygon(PackedVector2Array([o+Vector2(-b*1.7,3),o+Vector2(-b*.7,-1.5),o+Vector2(b*.8,-1.2),o+Vector2(b*1.8,3.5)]),Color(.12,.07,.05))
func flames() -> void:
	var tx := FX.tex("dot")
	for q in C:
		var f: float = 1.0+.13*sin(FX.t*9.0+q.p*5.0)+.09*sin(FX.t*21.0+q.p*11.0)+.05*sin(FX.t*37.0+q.p)
		var a := lean*(.8+.3*sin(FX.t*6.0+q.p))+.05*sin(FX.t*3.1+q.p*2.0)
		var o := Vector2(q.x,q.y-q.h-1.0)
		for s in [[4.6,11.5,Color(1.0,.36,.08,.55),.55],[3.0,8.6,Color(1.0,.68,.26,.95),.50],[1.7,5.0,Color(1.0,.95,.75,1.0),.42]]:
			fl.draw_set_transform(o,a,Vector2(1,1))
			fl.draw_texture_rect(tx,Rect2(Vector2(-s[0]*1.5,-s[1]*2.0*f*(1.0-.0)),Vector2(s[0]*3.0,s[1]*2.3*f)),false,s[2])
		fl.draw_set_transform(o+Vector2(0,-7),0.0,Vector2.ONE)
		fl.draw_texture_rect(tx,Rect2(-22,-22,44,44),false,Color(1.0,.42,.14,.16*f))
	fl.draw_set_transform(Vector2.ZERO)
