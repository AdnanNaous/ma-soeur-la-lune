class_name Drip extends Node2D
## The dark that runs off her. It is water, and it is black: it pulls away from the hem, the hair and the fingers in threads, breaks, falls, spreads on the ground and sinks in.
## Drops are round lights in a small picture of their own; the shader turns everything above a threshold into one body of liquid.
const W := Vector2(1040,560)      # world pixels the picture covers
const G_ := 1500.0
var a: Actor
var vp: SubViewport
var ink: Blobs
var quad: Sprite2D
var P: Array = []                 # {p,v,r,t,l,s: 0 falls 1 lies, a}
var E: Array = []                 # threads that are pouring: {k,o,t,l,ac}
var o := Vector2.ZERO
var amt := 1.0
var ac := 0.0
var air := false
var res := .5
var floor_y := 0.0
var seen := 0.0
static func q() -> float:
	return G.q() if G.has_method("q") else clampf(int(G.cfg.quality)/3.0,0.0,1.0)
func _init(ac_: Actor, k := 1.0) -> void:
	a = ac_
	amt = k
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	z_as_relative = true
	res = lerpf(.34,.72,q())
	vp = SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(W*res)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	ink = Blobs.new()
	ink.d = self
	ink.material = FX.add_mat()
	vp.add_child(ink)
	quad = Sprite2D.new()
	quad.texture = vp.get_texture()
	quad.scale = Vector2.ONE/res
	quad.material = FX.mat("drip",{})
	quad.light_mask = 0
	quad.visible = false
	add_child(quad)
func ground(x: float, y: float) -> float:
	var w = G.main.world if G.main else null
	if w and is_instance_valid(w) and w.is_ancestor_of(self) and not w.grounds.is_empty():
		var g: float = w.gy(x,floor_y)
		if absf(g-floor_y) < 170.0:
			return g
		return 1e9
	return floor_y
func anchor(k: int, u: float) -> Vector2:
	var pel := a.bone_g("pelvis")
	var fl := a.bone_g("footl")
	var fr := a.bone_g("footr")
	match k:
		0: # the hem
			var m := pel.lerp((fl+fr)*.5,.70)
			return m+Vector2(lerpf(-34,30,u)*a.sk-a.face*14.0*clampf(a.vel.length()/400.0,0,1),4*sin(u*9.0))
		1: # the hair
			return a.bone_g("neck")+Vector2(-a.face*lerpf(10,46,u),lerpf(4,30,u))*a.sk
		2:
			return a.bone_g("handl" if u < .5 else "hand")+Vector2(0,6)
		3:
			return (fl if u < .5 else fr)+Vector2(0,-6)
	return pel
func drop(p: Vector2, v: Vector2, r: float, l := 2.0) -> void:
	if P.size() < int(lerpf(34,110,q())):
		P.append({"p":p,"v":v,"r":r,"t":0.0,"l":l,"s":0,"w":randf()*TAU})
## a burst: she lands, she dashes, she is hit
func splash(n: int, p: Vector2, sp: float) -> void:
	for i in int(n*lerpf(.4,1.0,q())*amt):
		var an := randf_range(-PI*.92,-PI*.08)
		drop(p+Vector2(randf_range(-16,16),-4),Vector2.from_angle(an)*randf_range(.35,1.0)*sp+a.vel*.25,randf_range(3.0,7.5)*a.sk)
func _process(dt: float) -> void:
	if a == null or not is_instance_valid(a):
		return
	dt = minf(dt,.04)
	var on := a.is_visible_in_tree() and a.modulate.a > .3 and amt > 0.0 and q() > .05
	var sp := a.vel.length()
	var pl = a.get_parent()
	var grounded: bool = pl.is_on_floor() if pl is CharacterBody2D else true
	var gp := a.xf().origin
	if grounded:
		if air and on:
			splash(15,gp,330)
		floor_y = gp.y
	air = not grounded
	if on:
		# threads: one place pours for a moment, so the drops hang together like syrup
		ac += dt*amt*(.55 if sp < 30 else (2.6 if sp < 230 else (5.2 if sp < 520 else 8.0)))*(1.4 if air else 1.0)
		while ac > 1.0 and E.size() < 7:
			ac -= randf_range(.8,1.2)
			var rr := randf()
			E.append({"k":0 if rr < .56 else (1 if rr < .78 else (2 if rr < .92 else 3)),"u":randf(),"t":0.0,"l":randf_range(.10,.30) if sp > 60 else randf_range(.03,.07),"ac":0.0,"r":randf_range(4.6,8.6)*a.sk})
		ac = minf(ac,2.0)
	for i in range(E.size()-1,-1,-1):
		var e: Dictionary = E[i]
		e.t += dt
		e.ac += dt*(70.0 if sp > 230 else 44.0)
		while e.ac > 1.0:
			e.ac -= 1.0
			var u: float = e.t/e.l
			drop(anchor(e.k,e.u)+Vector2(randf_range(-1.5,1.5),0),a.vel*randf_range(.40,.62)+Vector2(randf_range(-14,14),randf_range(-10,50)),e.r*(1.0-.62*u)*randf_range(.75,1.1))
		if e.t > e.l or not on:
			E.remove_at(i)
	for i in range(P.size()-1,-1,-1):
		var d: Dictionary = P[i]
		d.t += dt
		if d.s == 0:
			d.v.y += G_*dt
			d.v.x *= exp(-dt*1.7)
			d.v.x += FX.local_wind(d.p.x)*46.0*dt
			d.p += d.v*dt
			var g := ground(d.p.x,d.p.y)
			if d.p.y > g-2.0 and d.v.y > 0.0:
				d.s = 1
				d.t = 0.0
				d.l = randf_range(.55,1.25)
				d.p.y = g+1.0
				if d.v.y > 420.0 and d.r > 4.0 and randf() < .45:
					for j in 2:
						drop(d.p+Vector2(0,-5),Vector2(randf_range(-90,90),randf_range(-190,-80)),d.r*.42)
				d.v = Vector2(d.v.x*.10,0)
			elif d.t > d.l:
				P.remove_at(i)
		else:
			d.p.x += d.v.x*dt
			d.v.x *= exp(-dt*5.0)
			if d.t > d.l:
				P.remove_at(i)
	var live := not P.is_empty()
	quad.visible = live
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if live:
		o = (gp+Vector2(-a.face*150.0*clampf(sp/400.0,0,1),-120)).round()
		global_position = o
		modulate.a = a.modulate.a
		ink.queue_redraw()
class Blobs extends Node2D:
	var d: Drip
	func _draw() -> void:
		var tx := FX.tex("light")
		draw_set_transform(Vector2(d.vp.size)*.5,0,Vector2.ONE*d.res)
		for q in d.P:
			var p: Vector2 = q.p-d.o
			if q.s == 0:
				# it stretches along the way it falls
				var v: Vector2 = q.v
				var st := clampf(v.length()/620.0,0.0,1.5)
				var r: float = q.r*2.35*minf(1.0,.45+q.t*9.0)
				draw_set_transform(Vector2(d.vp.size)*.5+p*d.res,v.angle(),Vector2.ONE*d.res)
				draw_texture_rect(tx,Rect2(-r*(1.0+st*1.05),-r*(1.0-st*.24),r*2.0*(1.0+st*.85),r*2.0*(1.0-st*.24)),false,Color(1,1,1,.92))
			else:
				var u: float = q.t/q.l
				var w: float = q.r*(3.0+4.4*(1.0-pow(1.0-u,3.0)))
				var h: float = q.r*(1.75-1.0*u)
				draw_set_transform(Vector2(d.vp.size)*.5+p*d.res,0,Vector2.ONE*d.res)
				draw_texture_rect(tx,Rect2(-w,-h,w*2.0,h*2.0),false,Color(1,1,1,.98*(1.0-smoothstep(.45,1.0,u)*.72)))
