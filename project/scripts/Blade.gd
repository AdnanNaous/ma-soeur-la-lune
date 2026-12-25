class_name Blade extends RefCounted
## Every blow of the lantern: how long, how far, how heavy, how it looks and sounds, and what it does to flesh, bone, ghosts and stone.
const WARM := Color(1,.62,.28)
const COLD := Color(.62,.78,1.0)
const WHITE := Color(1,.90,.76)
## T length, on/off active window, x reach, hw/hh half box, d damage, wt weight (hit-stop, shake, push), a arc, R radius
const MV := {
	"one":{"T":.27,"on":.05,"off":.20,"x":80.0,"hw":84.0,"hh":92.0,"d":1,"wt":1.0,"push":210.0,"an":"cast","sp":34.0,"a":[-2.2,1.05],"R":106.0,"snd":"whoosh_0","pit":1.0,"c":WARM},
	"two":{"T":.27,"on":.05,"off":.20,"x":80.0,"hw":84.0,"hh":92.0,"d":1,"wt":1.0,"push":210.0,"an":"interact","sp":62.0,"a":[1.25,-2.15],"R":108.0,"snd":"whoosh_1","pit":1.08,"c":WARM},
	"three":{"T":.36,"on":.07,"off":.24,"x":92.0,"hw":100.0,"hh":96.0,"d":2,"wt":2.0,"push":330.0,"an":"cast","sp":30.0,"a":[-2.7,2.1],"R":130.0,"snd":"whoosh_2","pit":.86,"c":WHITE,"fin":true},
	"heavy":{"T":.50,"on":.13,"off":.34,"x":106.0,"hw":124.0,"hh":130.0,"d":4,"wt":3.4,"push":420.0,"an":"cast","sp":20.0,"a":[-2.95,1.35],"R":160.0,"snd":"whoosh_heavy","pit":1.0,"c":WHITE,"fin":true,"slam":true},
	"launch":{"T":.34,"on":.06,"off":.22,"x":84.0,"hw":88.0,"hh":118.0,"d":1,"wt":1.8,"push":120.0,"an":"interact","sp":46.0,"a":[2.0,-2.1],"R":132.0,"snd":"whoosh_1","pit":.78,"c":COLD,"up":820.0},
	"air":{"T":.26,"on":.04,"off":.20,"x":76.0,"hw":92.0,"hh":110.0,"d":1,"wt":1.2,"push":0.0,"an":"cast","sp":36.0,"a":[-2.8,1.7],"R":116.0,"snd":"whoosh_0","pit":1.22,"c":WARM},
	"plunge":{"T":1.2,"on":.05,"off":1.1,"x":18.0,"hw":70.0,"hh":90.0,"d":2,"wt":2.8,"push":0.0,"an":"dash","sp":10.0,"a":[1.5,1.62],"R":118.0,"snd":"whoosh_heavy","pit":1.25,"c":COLD,"fin":true},
	"thrust":{"T":.30,"on":.03,"off":.20,"x":128.0,"hw":150.0,"hh":70.0,"d":2,"wt":2.0,"push":640.0,"an":"dash","sp":22.0,"a":[-.16,.10],"R":172.0,"snd":"whoosh_thrust","pit":1.0,"c":COLD,"fin":true},
	"riposte":{"T":.40,"on":9.0,"off":9.0,"x":100.0,"hw":0.0,"hh":0.0,"d":4,"wt":3.6,"push":520.0,"an":"cast","sp":26.0,"a":[2.4,-2.7],"R":166.0,"snd":"whoosh_heavy","pit":1.2,"c":COLD,"fin":true},
	"execute":{"T":.46,"on":9.0,"off":9.0,"x":100.0,"hw":0.0,"hh":0.0,"d":9,"wt":4.5,"push":380.0,"an":"cast","sp":16.0,"a":[-3.1,2.6],"R":178.0,"snd":"whoosh_heavy","pit":.8,"c":WHITE,"fin":true}}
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
	## the instant of contact: a soft star along the line of the blow. Real time, so it lives through the hit-stop
	var t := 0.0
	var k := 1.0
	var c := Color.WHITE
	var dir := 1.0
	var rot := .5
	func _ready() -> void:
		z_index = 22
		light_mask = 0
		material = FX.add_mat()
		rotation = rot+randf_range(-.18,.18)
	func _process(dt: float) -> void:
		t += dt/maxf(.05,Engine.time_scale)
		if t > .26:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var u := t/.26
		var a := pow(1.0-u,1.6)
		UI.dot(self,Vector2.ZERO,(70.0+120.0*u)*k,Color(c.r,c.g,c.b,.75*a))
		UI.dot(self,Vector2.ZERO,(200.0+170.0*u)*k,Color(1,1,1,a),(11.0-8.0*u)*k)
		UI.dot(self,Vector2.ZERO,(8.0-5.0*u)*k,Color(c.r,c.g,c.b,.8*a),(90.0+60.0*u)*k)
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
			var y := w.gy(q.p.x,hy)-3.0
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
		if t > 5.5:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var al := 1.0-smoothstep(4.2,5.5,t)
		var c0: Color = {"bone":Color(.70,.70,.76),"stone":Color(.20,.23,.33),"cloth":Color(.055,.06,.085),"feather":Color(.05,.05,.07)}.get(kind,Color(.6,.6,.7))
		for q in L:
			draw_set_transform(q.p,q.a,Vector2.ONE)
			var lit := .55+.45*sin(q.a+1.0)
			draw_colored_polygon(q.P,Color(c0.r*q.g*lit,c0.g*q.g*lit,c0.b*q.g*lit,al))
			for i in 2:
				draw_line(q.P[i],q.P[(i+1)%q.P.size()],Color(c0.r*1.6,c0.g*1.7,c0.b*1.9,al*.55*lit),1.4,true)
		draw_set_transform(Vector2.ZERO)
class Swing extends Node2D:
	## the lantern on its chain, drawn as a burning crescent; also moves the real lantern light through the arc
	var pl: Player
	var m: Dictionary
	var id := "one"
	var t := 0.0
	var f := 1.0
	var tr: Array = []
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		z_index = 7
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
			for s in 2:   # twice a frame: the line stays round when it is fast
				tr.append(tip(u-(.5-.5*s)*dt/T))
			pl.act.lan_over = tip(u)-Vector2(0,20)
			if id in ["heavy","execute","riposte","three"] and randf() < .7:
				FX.burst("ember",pl.w.fxroot,position+tip(u),21,1)
		elif not tr.is_empty():
			for s in 3:
				if not tr.is_empty():
					tr.pop_front()
			if pl.swing == self:
				pl.act.lan_over = null
		while tr.size() > (30 if id in ["heavy","execute","riposte"] else 22):
			tr.pop_front()
		queue_redraw()
		if not alive and tr.is_empty():
			queue_free()
	func _draw() -> void:
		var n := tr.size()
		if n < 2:
			return
		var hub := Vector2(16*f,-90)
		var c: Color = m.c
		var wd: float = .30+.10*float(m.wt)
		for ly in 2:
			var P := PackedVector2Array()
			var C := PackedColorArray()
			var I := PackedInt32Array()
			for i in n:
				var k := float(i)/(n-1)
				var p: Vector2 = tr[i]
				var o := p+(p-hub).normalized()*(8.0 if ly == 0 else 2.0)
				P.append(o)
				P.append(p.lerp(hub,(.08+wd*k) if ly == 0 else .05*k+.02))
				var cc := c if ly == 0 else Color(1,.96,.90)
				C.append(Color(cc.r,cc.g,cc.b,k*k*(.70 if ly == 0 else .95)))
				C.append(Color(c.r*.7,c.g*.3,c.b*.3,0))
				if i < n-1:
					var b := i*2
					I.append_array([b,b+1,b+2,b+1,b+3,b+2])
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,P,C)
		UI.dot(self,tr[n-1],26.0+10.0*float(m.wt),Color(c.r,c.g,c.b,.55))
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
