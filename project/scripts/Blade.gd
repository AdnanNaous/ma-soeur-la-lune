class_name Blade extends RefCounted
## Every blow of the lantern: how long, how far, how heavy, how it looks and sounds, and what it does to flesh, bone, ghosts and stone.
const WARM := Color(1,.62,.28)
const COLD := Color(.62,.78,1.0)
const WHITE := Color(1,.90,.76)
## T length, on/off active window, x reach, hw/hh half box, d damage, wt weight (hit-stop, shake, push), a arc, R radius
const MV := {
	"one":{"T":.27,"on":.05,"off":.20,"x":80.0,"hw":84.0,"hh":92.0,"d":1,"wt":1.0,"push":210.0,"an":"atk1","sp":34.0,"a":[-2.2,1.05],"R":106.0,"snd":"whoosh_0","pit":1.0,"c":WARM},
	"two":{"T":.27,"on":.05,"off":.20,"x":80.0,"hw":84.0,"hh":92.0,"d":1,"wt":1.0,"push":210.0,"an":"atk2","sp":31.0,"a":[1.25,-2.15],"R":108.0,"snd":"whoosh_1","pit":1.08,"c":WARM},
	"three":{"T":.36,"on":.07,"off":.24,"x":92.0,"hw":100.0,"hh":96.0,"d":2,"wt":2.0,"push":330.0,"an":"atk3","sp":38.0,"a":[-2.7,2.1],"R":130.0,"snd":"whoosh_2","pit":.86,"c":WHITE,"fin":true},
	"heavy":{"T":.50,"on":.13,"off":.34,"x":106.0,"hw":124.0,"hh":130.0,"d":4,"wt":3.4,"push":420.0,"an":"heavy","sp":23.0,"a":[-2.95,1.35],"R":160.0,"snd":"whoosh_heavy","pit":1.0,"c":WHITE,"fin":true,"slam":true},
	"launch":{"T":.34,"on":.06,"off":.22,"x":84.0,"hw":88.0,"hh":118.0,"d":1,"wt":1.8,"push":120.0,"an":"atk2","sp":25.0,"a":[2.0,-2.1],"R":132.0,"snd":"whoosh_1","pit":.78,"c":COLD,"up":820.0},
	"air":{"T":.26,"on":.04,"off":.20,"x":76.0,"hw":92.0,"hh":110.0,"d":1,"wt":1.2,"push":0.0,"an":"airatk","sp":32.0,"a":[-2.8,1.7],"R":116.0,"snd":"whoosh_0","pit":1.22,"c":WARM},
	"plunge":{"T":1.2,"on":.05,"off":1.1,"x":18.0,"hw":70.0,"hh":90.0,"d":2,"wt":2.8,"push":0.0,"an":"plunge","sp":14.0,"a":[1.5,1.62],"R":118.0,"snd":"whoosh_heavy","pit":1.25,"c":COLD,"fin":true},
	"thrust":{"T":.30,"on":.03,"off":.20,"x":128.0,"hw":150.0,"hh":70.0,"d":2,"wt":2.0,"push":640.0,"an":"thrust","sp":32.0,"a":[-.16,.10],"R":172.0,"snd":"whoosh_thrust","pit":1.0,"c":COLD,"fin":true},
	"riposte":{"T":.40,"on":9.0,"off":9.0,"x":100.0,"hw":0.0,"hh":0.0,"d":4,"wt":3.6,"push":520.0,"an":"airatk","sp":22.0,"a":[2.4,-2.7],"R":166.0,"snd":"whoosh_heavy","pit":1.2,"c":COLD,"fin":true},
	"execute":{"T":.46,"on":9.0,"off":9.0,"x":100.0,"hw":0.0,"hh":0.0,"d":9,"wt":4.5,"push":380.0,"an":"execute","sp":27.0,"a":[-3.1,2.6],"R":178.0,"snd":"whoosh_heavy","pit":.8,"c":WHITE,"fin":true}}
static var _bk := {}
static func of(id: String) -> Dictionary:
	## with the book in her hand every blow is wider, colder and a little slower, and it is made of paper
	if not MV.has(id):
		id = "one"
	if not (G.flag("book_on") and G.has("book")):
		return MV[id]
	if not _bk.has(id):
		var q: Dictionary = MV[id].duplicate()
		q.T *= 1.10
		q.R *= 1.24
		q.hw *= 1.16
		q.hh *= 1.10
		q.sp *= .92
		q["c"] = Color(.78,.74,1.0)
		q["book"] = true
		_bk[id] = q
	return _bk[id]
const MAT := {"shade":"spirit","crawler":"flesh","weeper":"flesh","listener":"bone","keeper":"stone","bird":"flesh"}
static func impact(w: World, p: Vector2, mat: String, wt: float, dir: float, mv := "") -> void:
	## one blow, felt in four places: ear, thumb, eye and ground
	var k := clampf(wt/3.0,.3,1.5)
	Snd.at("hit_%s_%d" % [mat,randi()%3],p,-3.0+3.0*k,randf_range(.93,1.08)*(1.10-.10*k))
	if wt >= 1.8:
		Snd.at("land_heavy",p,-2.0+3.0*k,randf_range(.66,.82))
	FX.hitstop(.040+.034*wt,.03)
	FX.shake(.16+.15*wt)
	FX.buzz(int(18+16*wt),1.0)
	w.kick = maxf(w.kick,.022*wt)
	Water.drop(p,.42*k,230.0+190.0*k,.75,20.0+8.0*k,.5 if mat == "flesh" else .1)
	var f := Spark.new()
	f.position = p
	f.k = k
	f.dir = dir
	f.c = {"flesh":Color(1,.62,.46),"bone":Color(1,.94,.84),"spirit":Color(.62,.80,1.0),"stone":Color(.86,.93,1.0)}.get(mat,WHITE)
	f.rot = {"two":-.7,"launch":-1.2,"heavy":.9,"three":.3,"thrust":0.0,"plunge":1.57}.get(mv,.55)*dir
	w.fxroot.add_child(f)
	match mat:
		"flesh":
			w.gore(p,dir,int(8+7*wt))
		"bone":
			FX.burst("shard",w.fxroot,p,21,int(5+4*wt))
			bits(w,p,dir,int(1+wt),"bone",wt)
		"spirit":
			FX.burst("wisp",w.fxroot,p,21,int(8+6*wt))
			w.gore(p,dir,int(3+2*wt))
		"stone":
			FX.burst("ice",w.fxroot,p,21,int(8+6*wt))
			bits(w,p,dir,int(1+wt),"stone",wt)
static func bits(w: World, p: Vector2, dir: float, n: int, kind: String, power := 1.0) -> void:
	var b := Bits.new()
	b.w = w
	b.kind = kind
	b.hy = w.pl.position.y if w.pl else p.y
	b.z_index = 5
	w.fxroot.add_child(b)
	for i in n:
		b.add(p,Vector2(dir*randf_range(80,360)*(.6+.35*power)+randf_range(-120,120),-randf_range(160,560)*(.7+.2*power)))
class Spark extends Node2D:
	## the instant of contact: one long cut, a hard star, needles thrown along the blow, and a splash of ink behind them.
	## Real time, so it lives through the hit-stop
	var t := 0.0
	var k := 1.0
	var c := Color.WHITE
	var dir := 1.0
	var rot := .5
	var N: Array = []
	var B: Array = []
	var blot: Blot
	func _ready() -> void:
		z_index = 22
		light_mask = 0
		material = FX.add_mat()
		rotation = rot+randf_range(-.18,.18)
		for i in int(7+6*k):
			N.append([randf_range(-.75,.75)+(0.0 if randf() < .72 else PI),randf_range(60,210)*k,randf_range(.5,1.0),randf_range(1.6,3.4)])
		blot = Blot.new()
		blot.k = k
		blot.dir = dir
		add_child(blot)
	func _process(dt: float) -> void:
		t += dt/maxf(.05,Engine.time_scale)
		if t > .30:
			queue_free()
		blot.t = t
		blot.queue_redraw()
		queue_redraw()
	func needle(a: float, r0: float, r1: float, h: float, col: Color) -> void:
		if h < .35 or absf(r1-r0) < 2.0:
			return
		var d := Vector2.from_angle(a)
		var n := Vector2(-d.y,d.x)*h
		UI.poly(self,PackedVector2Array([d*r0,d*lerpf(r0,r1,.35)+n,d*r1,d*lerpf(r0,r1,.35)-n]),col)
	func _draw() -> void:
		var u := t/.30
		var a := pow(1.0-u,1.6)
		UI.dot(self,Vector2.ZERO,(60.0+110.0*u)*k,Color(c.r,c.g,c.b,.60*a))
		if OS.has_feature("mobile"):
			# A pulse of lantern light, not a drawn sword slash. The same hit still lands.
			for i in 4:
				needle(PI*.25+i*PI*.5,0.0,(36.0+28.0*u)*k,(2.0*(1.0-u)+.6)*k,Color(c.r,c.g,c.b,.65*a))
			return
		# the cut itself crosses the whole body
		var L := (150.0+190.0*(1.0-pow(1.0-u,3.0)))*k
		var h := (9.0*(1.0-u)+.6)*k
		needle(0.0,-L*.15,L,h,Color(1,.98,.94,a))
		needle(PI,-L*.15,L*.8,h,Color(1,.98,.94,a))
		if u < .55:
			for i in 4:
				needle(PI*.25+i*PI*.5,0.0,(54.0+40.0*u)*k,(5.0*(1.0-u))*k,Color(c.r,c.g,c.b,.9*a))
		for q in N:
			var r: float = q[1]*(1.0-pow(1.0-u,2.6))*(1.0 if dir > 0 else 1.0)
			needle(q[0] if dir > 0 else PI-float(q[0]),r*.55,r+26.0*q[2]*(1.0-u),q[3]*(1.0-u),Color(1,.88,.70,a))
	class Blot extends Node2D:
		var t := 0.0
		var k := 1.0
		var dir := 1.0
		var S: Array = []
		func _ready() -> void:
			show_behind_parent = true
			light_mask = 0
			for i in 9:
				S.append([randf_range(-.9,.9),randf_range(30,120),randf_range(5,15)])
		func _draw() -> void:
			var u := t/.30
			for q in S:
				var a: float = q[0] if dir > 0 else PI-float(q[0])
				var p := Vector2.from_angle(a)*float(q[1])*k*(1.0-pow(1.0-u,3.0))
				draw_circle(p,float(q[2])*k*(1.0-u*.9),Color(.010,.012,.026,.85*(1.0-u*u)))
class Bits extends Node2D:
	## pieces with weight: they fly, turn, hit the ground, hop, slide and lie still before the night takes them
	var w: World
	var kind := "bone"
	var hy := 0.0
	var L: Array = []
	var t := 0.0
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func add(p: Vector2, v: Vector2, sz := 0.0) -> void:
		var s := sz if sz > 0 else randf_range(5,13)
		var n := randi_range(3,5)
		if kind == "cloth":
			n = 4
			s = randf_range(12,26)
		var P := PackedVector2Array()
		var a0 := randf()*TAU
		for i in n:
			P.append(Vector2.from_angle(a0+TAU*i/n+randf_range(-.3,.3))*s*randf_range(.55,1.1)*Vector2(1.0,.7))
		L.append({"p":p,"v":v,"a":randf()*TAU,"w":randf_range(-14,14),"P":P,"g":randf_range(.75,1.1),"n":0,"y":INF})
	func _process(dt: float) -> void:
		t += dt
		var g := 420.0 if kind == "cloth" else 1900.0
		for q in L:
			if q.n > 90:
				continue
			q.v.y += g*dt
			if kind == "cloth":
				q.v = q.v.lerp(Vector2(sin(t*4.0+q.g*9.0)*60.0,130),1.0-exp(-dt*2.4))
			q.p += q.v*dt
			q.a += q.w*dt
			var y = w.gy(q.p.x,hy)-3.0
			if q.p.y > y and q.v.y > 0:
				q.p.y = y
				if absf(q.v.y) > 130 and kind != "cloth":
					if q.n < 2:
						Snd.at("mask_crack" if kind == "bone" else "ice_crack",q.p,-20,randf_range(1.2,1.9))
					q.v.y *= -.36
					q.v.x *= .62
					q.w *= -.5
					q.n += 1
				else:
					q.v = Vector2.ZERO
					q.n = 99
		if t > LanternFxBudget.bits_life(OS.has_feature("mobile")):
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var life := LanternFxBudget.bits_life(OS.has_feature("mobile"))
		var al := 1.0-smoothstep(life-1.3,life,t)
		var c0: Color = {"bone":Color(.70,.70,.76),"stone":Color(.20,.23,.33),"cloth":Color(.055,.06,.085),"feather":Color(.05,.05,.07)}.get(kind,Color(.6,.6,.7))
		for q in L:
			draw_set_transform(q.p,q.a,Vector2.ONE)
			var lit := .55+.45*sin(q.a+1.0)
			UI.poly(self,q.P,Color(c0.r*q.g*lit,c0.g*q.g*lit,c0.b*q.g*lit,al))
			for i in 2:
				draw_line(q.P[i],q.P[(i+1)%q.P.size()],Color(c0.r*1.6,c0.g*1.7,c0.b*1.9,al*.55*lit),1.4,true)
		draw_set_transform(Vector2.ZERO)
class Swing extends Node2D:
	## the lantern on its chain. The stroke is a painted crescent with a hard bright edge, wide where the blow is heavy,
	## and it breaks up along its bristles. It also moves the real lantern light through the arc
	const W := {"one":.44,"two":.44,"three":.60,"heavy":.80,"launch":.52,"air":.50,"plunge":.42,"thrust":.34,"riposte":.62,"execute":.86}
	var pl: Player
	var m: Dictionary
	var id := "one"
	var t := 0.0
	var f := 1.0
	var tr: Array = []
	var sm: ShaderMaterial
	var gl: Tip
	var born := Vector2.ZERO
	var gone := 0.0
	var bk: Sprite2D
	func _ready() -> void:
		var tome: bool = m.has("book")
		var slash_seed := randf()*9.0 # keep the existing random sequence on both platforms
		if not OS.has_feature("mobile"):
			sm = FX.mat("slash",{"col":m.c,"seed":slash_seed,"heat":0.0 if tome else (1.0 if id in ["heavy","execute","three"] else .35),"core":Color(.90,.95,1.0) if m.c == COLD or tome else Color(1,.97,.91)})
		if tome:
			bk = Sprite2D.new()
			bk.texture = pl.w.ctex("pr_book_shut" if id in ["heavy","plunge","three","execute"] else "pr_book_open")
			bk.material = FX.mat("lit",{"gain":1.5,"cel":1.0,"own":.35,"rimk":1.0})
			bk.z_index = 1
			add_child(bk)
			Snd.play("page_%d" % (randi()%3),-4,randf_range(.85,1.15))
			if id in ["heavy","plunge","execute"]:
				Snd.play("book_slam",-3,randf_range(.9,1.05))
		material = FX.add_mat() if OS.has_feature("mobile") else sm
		light_mask = 0
		z_index = 7
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		gl = Tip.new()
		gl.s = self
		add_child(gl)
	func tip(u: float) -> Vector2:
		u = clampf(u,0,1)
		# held back, let go, carried through
		var e := (smoothstep(0.0,.26,u)*-.09 if id in ["heavy","execute"] else 0.0)+(1.0-pow(1.0-u,2.8))
		if id == "thrust":
			return Vector2((30.0+142.0*(1.0-pow(1.0-u,3.0)))*f,-84.0+4.0*sin(u*PI))
		var a := lerpf(m.a[0],m.a[1],e)
		var R: float = m.R*(.70+.30*sin(u*PI))
		return Vector2(cos(a)*R*f,sin(a)*R*.84)+Vector2(20*f,-86)
	func _process(dt: float) -> void:
		t += dt
		position = pl.ipos()
		var T: float = m.T*.78
		var u := t/T
		var alive: bool = u < 1.0 or (id == "plunge" and pl.mv == "plunge")
		if alive:
			for s in 3:   # three points a frame: the stroke stays round when it is fast
				tr.append(tip(u-(1.0-(s+1)/3.0)*dt/T))
			if bk:
				var z := (.30+.24*float(m.wt)*.5)*(.55+.65*sin(clampf(u,0,1)*PI))*1.25
				bk.position = tip(u)
				bk.scale = Vector2(f,1)*z
				bk.rotation = (tip(u)-Vector2(16*f,-90)).angle()+PI*.5
				FX.burst("page",pl.w.fxroot,position+tip(u),12,1)
			else:
				pl.act.lan_over = tip(u)-Vector2(0,20)
			if bk == null and randf() < (.9 if id in ["heavy","execute","riposte","three"] else .35):
				FX.burst("ember",pl.w.fxroot,position+tip(u),21,1)
		else:
			gone += dt/(.22 if id not in ["heavy","execute","riposte"] else .34)
			if pl.swing == self:
				pl.act.lan_over = null
			if bk:
				bk.modulate.a = 1.0-gone
				bk.scale *= 1.0-dt*3.0
		while tr.size() > LanternFxBudget.trail_samples(OS.has_feature("mobile"),id == "plunge"):
			tr.pop_front()
		if sm != null:
			sm.set_shader_parameter("age",clampf(gone,0,1))
		queue_redraw()
		gl.queue_redraw()
		if gone >= 1.0:
			queue_free()
	func _draw() -> void:
		var n := tr.size()
		if n < 4:
			return
		if OS.has_feature("mobile"):
			# Connected lantern light, not a sword crescent. Two bounded draw calls
			# replace the five dim disconnected pools; the tip still uses its glow.
			var style := LanternFxBudget.trail_style(tr,m.c,gone,float(m.wt))
			if style.points.size() >= 2:
				draw_polyline_colors(style.points,style.glow,style.outer_width,true)
				draw_polyline_colors(style.points,style.core,style.inner_width,true)
			return
		var hub := Vector2(16*f,-90)
		var wd: float = W.get(id,.45)
		var P := PackedVector2Array()
		var C := PackedColorArray()
		var U := PackedVector2Array()
		var I := PackedInt32Array()
		var len := 0.0
		for i in n:
			var k := float(i)/(n-1)
			var p: Vector2 = tr[i]
			var o: Vector2
			var q: Vector2
			if id == "thrust" or id == "plunge":   # a lance: both edges burn, the point is at the flame
				var d: Vector2 = Vector2(f,0) if id == "thrust" else Vector2(0,1)
				var nr := Vector2(-d.y,d.x)
				var h := (30.0 if id == "thrust" else 44.0)*sin(minf(1.0,k*1.15)*PI)*.9+2.0
				o = p+nr*h+d*(26.0*k)
				q = p-nr*h*.55+d*(26.0*k)
			else:
				var r := (p-hub)
				o = hub+r*(1.10+.06*sin(k*PI))
				q = hub+r*(1.10-wd*(.35+.65*sin(minf(1.0,k*1.05)*PI)))
			P.append(o)
			P.append(q)
			U.append(Vector2(k,0))
			U.append(Vector2(k,1))
			C.append(Color(1,1,1,1))
			C.append(Color(1,1,1,1))
			if i < n-1:
				var b := i*2
				I.append_array([b,b+1,b+2,b+1,b+3,b+2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,P,C,U)
	class Tip extends Node2D:
		var s: Swing
		func _ready() -> void:
			material = FX.add_mat()
			light_mask = 0
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		func _draw() -> void:
			if s.tr.is_empty() or s.gone > .3:
				return
			var p: Vector2 = s.tr[s.tr.size()-1]
			var c: Color = s.m.c
			var k := 1.0+.28*float(s.m.wt)
			UI.dot(self,p,30.0*k,Color(c.r,c.g,c.b,.45))
			UI.dot(self,p,9.0*k,Color(1,.97,.92,.9))
class Gather extends Node2D:
	## the flame drinking the dark while the hand waits
	var pl: Player
	var u := 0.0
	var S: Array = []
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		z_index = 8
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in 14:
			S.append([randf()*TAU,randf(),randf_range(70,150)])
	func _process(_d: float) -> void:
		position = pl.ipos()+Vector2(-26.0*pl.face,-128.0)
		queue_redraw()
	func _draw() -> void:
		for q in S:
			var z := fposmod(q[1]-FX.t*1.5,1.0)
			var p = Vector2.from_angle(q[0]+z*1.6)*q[2]*z
			UI.dot(self,p,3.0+7.0*(1.0-z),Color(1,.80,.55,sin(z*PI)*u*.9))
		UI.dot(self,Vector2.ZERO,40.0+70.0*u,Color(1,.66,.36,.55*u))
		UI.dot(self,Vector2.ZERO,12.0+18.0*u,Color(1,.95,.86,u*(.8+.2*sin(FX.t*38.0))))
class Ring extends Node2D:
	## the ground passes the blow on
	var t := 0.0
	var R := 260.0
	var c := Color(1,.86,.66)
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		z_index = 6
	func _process(d: float) -> void:
		t += d
		if t > .42:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var u := 1.0-pow(1.0-t/.42,2.2)
		var a := pow(1.0-t/.42,1.4)
		UI.dot(self,Vector2.ZERO,R*u*1.3,Color(c.r,c.g,c.b,.55*a),26.0+18.0*u)
		for s in [-1.0,1.0]:
			UI.dot(self,Vector2(s*R*u,-10),40,Color(c.r,c.g,c.b,.8*a),64)

# ------------------------------------------------------------------ cut apart
class Halves extends Node2D:
	## the drawing of a body, cut along the last blow. Both parts keep their weight, fall their own way, and burn from the cut outward
	var w: World
	var P: Array = []
	var t := 0.0
	var hy := 0.0
	var life := 1.5
	var ac := 0.0
	static func make(wd: World, act: Actor, at: Vector2, ang: float, dir: float, floor_y: float) -> Halves:
		var h := Halves.new()
		h.w = wd
		h.hy = floor_y
		h.z_index = 5
		var x := act.global_transform
		var c := x.affine_inverse()*at
		for s in [1.0,-1.0]:
			var piv := Node2D.new()
			var sp := Sprite2D.new()
			sp.centered = false
			sp.region_enabled = true
			sp.texture = act.spr.texture
			sp.region_rect = act.spr.region_rect
			sp.offset = act.spr.offset
			sp.scale = act.spr.scale
			var m: ShaderMaterial = act.mat.duplicate()
			# the line of the cut in the pixels of the drawing
			var n = Vector2.from_angle(ang+PI*.5)*s
			var o := c/sp.scale
			var nl = (n*sp.scale).normalized()
			m.set_shader_parameter("cut",Vector3(nl.x,nl.y,nl.dot(o)))
			m.set_shader_parameter("cut_on",1.0)
			m.set_shader_parameter("flash",Color(1,1,1,0))
			m.set_shader_parameter("dissolve",0.0)
			m.set_shader_parameter("edge",Color(1.0,.46,.14))
			sp.material = m
			sp.position = -c
			sp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			piv.add_child(sp)
			piv.position = at
			piv.rotation = act.global_rotation
			h.add_child(piv)
			var up = n.y > 0   # the kept side lies against the normal
			h.P.append({"n":piv,"m":m,"v":Vector2(dir*(randf_range(230,330) if up else randf_range(40,110)),-randf_range(240,360) if up else -40.0),"w":dir*(randf_range(2.2,4.4) if up else randf_range(.5,1.2)),"y":at.y+(8.0 if up else 0.0),"up":up,"rest":0.0})
		return h
	func _process(dt: float) -> void:
		t += dt
		ac += dt*46.0
		var u := smoothstep(.22,life,t)
		for q in P:
			var n: Node2D = q.n
			q.v.y += 1500.0*dt
			n.position += q.v*dt
			n.rotation += q.w*dt
			var fl = w.gy(n.position.x,hy)-(26.0 if q.up else minf(120.0,hy-q.y if hy-q.y > 20.0 else 40.0)*(1.0 if absf(n.rotation) < .6 else .45))
			if n.position.y > fl:
				n.position.y = fl
				if absf(q.v.y) > 220:
					Snd.at("land",n.position,-9,.75)
					FX.burst("step",w.fxroot,Vector2(n.position.x,w.gy(n.position.x,hy)),6,5)
				q.v.y *= -.18
				q.v.x *= exp(-dt*9.0)
				q.w *= exp(-dt*8.0)
			q.m.set_shader_parameter("dissolve",u)
			while ac > 1.0 and t < life:
				ac -= 1.0
				FX.burst("ember",w.fxroot,n.position+Vector2(randf_range(-46,46),randf_range(-70,40)),21,1)
		if t > life+.1:
			queue_free()
class Wound extends Node2D:
	## the mark a blow leaves: a glowing line that cools down into the drawing
	var L: Array = []
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func add(p: Vector2, ang: float, l: float) -> void:
		L.append([p,ang,l,0.0])
		if L.size() > 6:
			L.pop_front()
	func _process(dt: float) -> void:
		for i in range(L.size()-1,-1,-1):
			L[i][3] += dt
			if L[i][3] > 3.2:
				L.remove_at(i)
		queue_redraw()
	func _draw() -> void:
		for q in L:
			var u: float = q[3]/3.2
			var d := Vector2.from_angle(q[1])*float(q[2])
			var n := Vector2(-d.y,d.x).normalized()*lerpf(5.0,1.5,sqrt(u))
			var c := Color(1,.86,.62).lerp(Color(.85,.10,.06),smoothstep(0.0,.35,u))
			c.a = pow(1.0-u,1.3)
			UI.poly(self,PackedVector2Array([q[0]-d,q[0]+n,q[0]+d,q[0]-n]),c)
