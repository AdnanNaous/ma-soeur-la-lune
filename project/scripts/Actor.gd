class_name Actor extends Node2D
## Visual puppet: rendered 3D-to-2D animation atlas + verlet cape, scarf, hair and a swinging lantern.
static var atlases := {}
var who := ""
var A := {}
var spr: Sprite2D
var mat: ShaderMaterial
var anim := ""
var fi := 0.0
var speed := 24.0
var loop := true
var finished := false
var face := 1.0
var k := 1.0           # sprite px -> world px
var cloth := false
var cape: Cloth
var lantern_on := false
var lan: Node2D
var lan_spr: Sprite2D
var lan_light: PointLight2D
var lan_glow: Sprite2D
var lan_ang := 0.0
var lan_v := 0.0
var lan_power := 1.0
var lan_radius := 430.0
var hide_lantern := false
var lan_over = null          # local position while the lantern is swung as a weapon
var squash := Vector2.ONE
var prev_pos := Vector2.ZERO
var vel := Vector2.ZERO
signal ended(a)
signal frame(a, i)
var _li := -1
static var _fab := {}
static func fab(n: String) -> CanvasTexture:
	if not _fab.has(n):
		var c := CanvasTexture.new()
		c.diffuse_texture = FX.tex(n)
		c.normal_texture = FX.tex(n+"_n")
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_fab[n] = c
	return _fab[n]
static func data(w: String) -> Dictionary:
	if not atlases.has(w):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/ch_%s.json" % w))
		var ct := CanvasTexture.new()
		ct.diffuse_texture = load("res://tex/ch_%s.png" % w)
		ct.normal_texture = load("res://tex/ch_%s_n.png" % w)
		j["tex"] = ct
		if w == "margaux":
			# in the air she leaps like a runner instead of hanging with her arms out
			var r = j.anims.run
			var c = j.anims.climb
			for q in [["jump",r,[18,19,20,21,22,23,24,25]],["air",r,[25,26,27,0,1,0,27,26]],["djump",c,[4,5,6,7,8,9,10]]]:
				var n := {}
				for key in q[1]:
					n[key] = q[1][key] if not q[1][key] is Array else q[2].map(func(i): return q[1][key][i])
				j.anims[q[0]] = n
		atlases[w] = j
	return atlases[w]
func _init(w := "margaux", scale_k := 1.0) -> void:
	who = w
	A = data(w)
	k = 100.0/float(A.ppm)*scale_k
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if who == "margaux":
		cloth = true
		cape = Cloth.new(self)
		add_child(cape)
	spr = Sprite2D.new()
	spr.centered = false
	spr.region_enabled = true
	spr.texture = A.tex
	mat = FX.mat("lit", {"gain":1.25,"ink":.45,"wet":1.4 if who in ["margaux","weeper","crawler"] else .4,"rimk":1.0 if who == "margaux" else .55,"rimc":Color(.62,.74,1.0) if who in ["margaux","elodie"] else Color(1.0,.42,.36)})
	spr.material = mat
	spr.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if who == "margaux":
		mat.set_shader_parameter("rimk",.8)
		mat.set_shader_parameter("own",.12)
	add_child(spr)
	if cloth:
		cape.front = Cloth.Front.new()
		cape.front.c = cape
		add_child(cape.front)
	prev_pos = global_position
	play("idle")
## 0 the nightgown she wakes in, 1 the coat and the scarf, 2 the white dress they buried in an empty box
func wear(n: int) -> void:
	if who != "margaux":
		return
	mat.set_shader_parameter("dress",[Color(.62,.68,.84,1),Color(0,0,0,0),Color(.86,.83,.84,1)][n])
	if cape:
		cape.visible = n != 0
func add_lantern(lit := true) -> void:
	lan = Node2D.new()
	lan.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(lan)
	lan_spr = Sprite2D.new()
	lan_spr.texture = FX.tex("lantern")
	lan_spr.material = FX.mat("lit", {"use_nrm":0.0,"gain":1.6})
	lan_spr.scale = Vector2.ONE*0.27*151.0/lan_spr.texture.get_width()   # sized in the world, whatever the resolution of the art
	lan_spr.offset = Vector2(0, .445*lan_spr.texture.get_height())
	lan.add_child(lan_spr)
	var e := Sprite2D.new()
	e.texture = FX.tex("lantern_e")
	e.material = FX.mat("glow", {"power":2.2,"flick":0.12})
	e.scale = lan_spr.scale
	e.offset = lan_spr.offset
	lan.add_child(e)
	lan_glow = FX.glow(Color(1,.52,.2,.5), 95)
	lan_glow.position = Vector2(0,34)
	lan.add_child(lan_glow)
	lan_light = FX.light(Color(1.0,.62,.32), 1.5, lan_radius, false)
	lan_light.position = Vector2(0,34)
	lan.add_child(lan_light)
	lantern_on = lit
func play(a: String, spd := 24.0, lp := true, from := 0.0) -> void:
	if a == anim and lp and loop:
		speed = spd
		return
	if not A.anims.has(a):
		return
	anim = a
	speed = spd
	loop = lp
	fi = from
	finished = false
	_li = -1
	_show()
func nframes(a := "") -> int:
	return A.anims[a if a != "" else anim].f.size()
var ip: Node2D = null
func xf() -> Transform2D:
	var x := global_transform
	if ip != null:
		x.origin = ip.ipos()+position
	return x
func _show() -> void:
	var F = A.anims[anim].f
	var i := clampi(int(fi), 0, F.size()-1)
	if i == _li:
		return
	_li = i
	var f = F[i]
	spr.region_rect = Rect2(f[0], f[1], f[2], f[3])
	spr.offset = Vector2(f[4], f[5])
	frame.emit(anim, i)
func bone(b: String) -> Vector2:
	var B = A.anims[anim].b
	var n: int = B.size()
	var i := clampi(int(fi), 0, n-1)
	var p = B[i][b]
	var v := Vector2(p[0], p[1])
	if loop or i < n-1:
		var q = B[(i+1) % n][b]
		v = v.lerp(Vector2(q[0], q[1]), fi-floorf(fi))
	return v*k
func bone_g(b: String) -> Vector2:
	return xf()*(bone(b)*Vector2(face*squash.x, squash.y))
func _process(dt: float) -> void:
	if not visible or not is_visible_in_tree():
		return
	var n := nframes()
	fi += dt*speed
	if fi >= n:
		if loop:
			fi = fmod(fi, n)
		else:
			fi = n-0.001
			if not finished:
				finished = true
				ended.emit(anim)
	_show()
	squash = squash.lerp(Vector2.ONE, 1.0-exp(-dt*13.0))
	spr.scale = Vector2(face*k*squash.x, k*squash.y)
	var gp := xf().origin
	var sdt := maxf(dt, 0.0001)
	var nv := (gp-prev_pos)/sdt
	if nv.length() > 4000:
		nv = Vector2.ZERO
		if cape:
			cape.reset()
	vel = vel.lerp(nv, 1.0-exp(-dt*18.0))
	prev_pos = gp
	if cape:
		cape.sim(minf(dt, 0.033))
	if lan:
		var h := bone_g("hand")
		lan.position = bone("hand")*Vector2(face*squash.x, squash.y)
		var lw := FX.local_wind(h.x)
		var acc := -sin(lan_ang)*46.0 - lan_v*2.6 + (-vel.x*0.012 - lw*2.0)*cos(lan_ang)*3.0
		lan_v += acc*minf(dt,.03)
		lan_ang = clampf(lan_ang + lan_v*minf(dt,.03), -1.3, 1.3)
		lan.rotation = -lan_ang
		if lan_over != null:
			lan.position = lan_over
			lan.rotation = atan2(lan_over.y+92.0,lan_over.x)-PI/2
			lan_ang = 0.0
			lan_v = signf(face)*3.0
		lan.visible = lantern_on and not hide_lantern
		var fl := 1.0 + 0.05*sin(FX.t*11.0) + 0.04*sin(FX.t*17.3+1.0)
		lan_light.energy = 1.45*lan_power*fl
		lan_light.texture_scale = lan_radius/256.0*(0.96+0.04*fl)
		lan_glow.modulate.a = 0.42*lan_power*fl
func flash(c: Color, t := 0.16) -> void:
	c.a = .85
	mat.set_shader_parameter("flash", c)
	var w := create_tween()
	w.tween_method(func(a): mat.set_shader_parameter("flash", Color(c.r,c.g,c.b,a)), .85, 0.0, t)
func dissolve(from: float, to: float, t: float, edge := Color(.9,.25,.2)) -> Tween:
	mat.set_shader_parameter("edge", edge)
	var w := create_tween()
	w.tween_method(func(a): mat.set_shader_parameter("dissolve", a); if cape: cape.fade = 1.0-a, from, to, t)
	return w

class Cloth extends Node2D:
	## Position-based verlet cloth in world space: 5x9 cape grid, 2 scarf tails, 6 hair strands.
	const CW := 5
	const CH := 9
	var a: Actor
	var front: Front
	var P := PackedVector2Array()
	var Q := PackedVector2Array()
	var S: Array = []   # strands: {p,q,len,w0,w1,col,col2}
	var acc := 0.0
	var ready_ := false
	var fade := 1.0
	var rid2: RID
	func _init(ac: Actor) -> void:
		a = ac
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		material = FX.mat("lit", {"gain":1.25,"own":.50})
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		P.resize(CW*CH)
		Q.resize(CW*CH)
		for i in 2:
			S.append({"n":12,"seg":10.5-i*1.5,"w0":13.0-i*2,"w1":7.0,"c":Color(1.45,.05,.07),"c2":Color(.86,.025,.045),"k":"neck","off":Vector2(-3-i*4,2+i*3),"front":i==0,"drag":2.7,"g":.62})
		for i in 6:
			S.append({"n":8,"seg":[9.5,10.5,9.0,8.0,7.0,9.8][i],"w0":[9.0,10.0,9.0,8.0,7.0,8.0][i],"w1":1.5,"c":Color(1.05,1.08,1.2)*[1.0,.9,.8,.95,.85,.72][i],"c2":Color(.74,.78,.95)*[1.0,.9,.8,.95,.85,.72][i],"k":"skull","off":[Vector2(-13,-6),Vector2(-9,-1),Vector2(-14,-13),Vector2(-5,2),Vector2(3,1),Vector2(-11,-3)][i],"front":i in [3,4],"drag":1.6,"g":.85})
		for s in S:
			s["p"] = PackedVector2Array()
			s["q"] = PackedVector2Array()
			s.p.resize(s.n)
			s.q.resize(s.n)
	func anchor(i: int) -> Vector2:
		var nk := a.bone("neck")
		var ch := a.bone("chest")
		var u := float(i)/(CW-1)
		var up := (nk-ch).normalized()
		var bk := Vector2(-absf(up.y) if up.y < 0 else absf(up.y), up.x*signf(up.y)*-1.0)
		bk = Vector2(up.y, -up.x)   # perpendicular toward the back
		var p := nk + up*(-2.0) + bk*(2.0+u*17.0) - up*u*u*13.0
		return a.xf()*(p*Vector2(a.face*a.squash.x, a.squash.y))
	func sanchor(s: Dictionary) -> Vector2:
		var b := a.bone(s.k)
		var o: Vector2 = s.off
		if s.k == "skull":
			var hd := a.bone("head")
			var up := (hd-b).normalized()
			var bk := Vector2(up.y, -up.x)
			o = bk*(-s.off.x)+up*(-s.off.y+9.0)
		return a.xf()*((b+o)*Vector2(a.face*a.squash.x, a.squash.y))
	func reset() -> void:
		ready_ = false
	func init_pose() -> void:
		for i in CW:
			var t := anchor(i)
			for j in CH:
				P[j*CW+i] = t+Vector2(-a.face*j*1.2, j*13.0)
				Q[j*CW+i] = P[j*CW+i]
		for s in S:
			var t := sanchor(s)
			for j in s.n:
				s.p[j] = t+Vector2(-a.face*j*2.0, j*s.seg)
				s.q[j] = s.p[j]
		ready_ = true
	func sim(dt: float) -> void:
		if not ready_:
			init_pose()
		acc = minf(acc+dt, 0.05)
		var h := 1.0/60.0
		while acc >= h:
			acc -= h
			step(h)
		inv = a.xf().affine_inverse()
		queue_redraw()
		if front:
			front.queue_redraw()
	func step(h: float) -> void:
		var hh := h*h
		var org := a.xf().origin
		var ground := org.y - 3.0
		var wx := FX.local_wind(org.x)*640.0
		var t := FX.t
		var N := CW*CH
		var fc := signf(a.face)
		for id in range(CW, N):
			var j := id/CW
			var i := id%CW
			var p := P[id]
			var v := p-Q[id]
			var w := wx*(0.75+0.55*sin(t*3.3+j*0.75+i*1.1)+0.30*sin(t*7.9+i*2.0-j*0.4))
			var k := 1.15+j*0.10
			Q[id] = p
			P[id] = p + v*0.968 + Vector2((w-v.x/h)*k, 1500.0+(sin(t*4.7+j*0.9+i*0.6)*wx*0.35-v.y/h)*k)*hh
		for i in CW:
			P[i] = anchor(i)
			Q[i] = P[i]
		for it in 3:
			for j in range(0, CH-1):
				var o := j*CW
				var rx := 4.6+j*1.75
				for i in CW:
					var e := P[o+CW+i]-P[o+i]
					var l := e.length()
					if l > 0.01:
						var c := e*((l-12.9)/l)
						if j == 0:
							P[o+CW+i] -= c
						else:
							P[o+i] += c*0.5
							P[o+CW+i] -= c*0.5
					if i < CW-1:
						e = P[o+CW+i+1]-P[o+CW+i]
						l = e.length()
						var r2 := rx+1.75
						if l > 0.01:
							var c2 := e*((l-r2)/l)*0.5
							P[o+CW+i] += c2
							P[o+CW+i+1] -= c2
		for id in range(CW*2, N):
			var i := id%CW
			var lx := (P[id].x-org.x)*fc
			var lim := 11.0 - i*4.5
			if lx > lim:
				P[id].x = lerpf(P[id].x, org.x+lim*fc, 0.55)
			if P[id].y > ground:
				P[id].y = ground
				Q[id].x = lerpf(Q[id].x, P[id].x, 0.5)
		for s in S:
			var n: int = s.n
			var sp: PackedVector2Array = s.p
			var sq: PackedVector2Array = s.q
			var seg: float = s.seg
			var dr: float = s.drag
			var gg: float = 1500.0*s.g
			for j in range(1, n):
				var p := sp[j]
				var v := p-sq[j]
				var w := wx*(0.95+0.65*sin(t*4.9+j*0.62+seg)+0.35*sin(t*9.7+j*1.05))
				sq[j] = p
				sp[j] = p+v*0.965+Vector2((w-v.x/h)*dr, gg+(sin(t*6.1-j*0.8+seg)*wx*0.55-v.y/h)*dr)*hh
			sp[0] = sanchor(s)
			sq[0] = sp[0]
			for it in 4:
				for j in range(0, n-1):
					var e := sp[j+1]-sp[j]
					var l := e.length()
					if l < 0.01:
						continue
					var c := e*((l-seg)/l)
					if j == 0:
						sp[1] -= c
					else:
						sp[j] += c*0.5
						sp[j+1] -= c*0.5
			for j in n:
				if sp[j].y > ground:
					sp[j].y = ground
			s.p = sp
			s.q = sq
	var inv := Transform2D()
	func ribbon(ci: RID, s: Dictionary) -> void:
		var n: int = s.n
		var v := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		var uv := PackedVector2Array()
		var pts: PackedVector2Array = inv*(s.p as PackedVector2Array)
		var hair: bool = s.k == "skull"
		var len := 0.0
		for j in n:
			var d := (pts[mini(j+1,n-1)]-pts[maxi(j-1,0)]).normalized()
			var nr := Vector2(-d.y,d.x)
			var u := float(j)/(n-1)
			var tw := 1.0 if hair else 0.62+0.38*cos(u*7.0-FX.t*3.4+s.seg)
			var w: float = lerpf(s.w0, s.w1, u)*0.5*tw
			if hair:
				w *= sin(minf(1.0,(1.0-u)*1.6+0.05)*PI*0.5)
			var sh := (0.70+0.45*absf(nr.y))*(1.0 if hair else 0.62+0.55*tw)
			var c0: Color = s.c*sh
			var c1: Color = s.c2*sh
			var cm: Color = (c0+c1)*0.62
			c0.a = fade
			c1.a = fade
			cm.a = fade
			v.append(pts[j]+nr*w)
			v.append(pts[j])
			v.append(pts[j]-nr*w)
			c.append(c0)
			c.append(cm)
			c.append(c1)
			uv.append(Vector2(0.0,len))
			uv.append(Vector2(0.11,len))
			uv.append(Vector2(0.22,len))
			len += s.seg/62.0
			if j < n-1:
				var b := j*3
				idx.append_array([b,b+1,b+3,b+1,b+4,b+3,b+1,b+2,b+4,b+2,b+5,b+4])
		RenderingServer.canvas_item_add_triangle_array(ci, idx, v, c, uv, PackedInt32Array(), PackedFloat32Array(), (Actor.fab("fab_wool") if hair else Actor.fab("fab_knit")).get_rid())
	func _draw() -> void:
		if not ready_ or fade <= 0.02:
			return
		var ci := get_canvas_item()
		for s in S:
			if not s.front and s.k == "neck":
				ribbon(ci, s)
		var v := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		var uv := PackedVector2Array()
		var base := Color(.30,.33,.56)
		var lin := Color(.62,.07,.10)
		var Pl: PackedVector2Array = inv*P
		for j in CH:
			for i in CW:
				var id := j*CW+i
				v.append(Pl[id])
				uv.append(Vector2(i*0.16, j*0.115))
				var dx := absf(Pl[id+1].x-Pl[id].x) if i < CW-1 else absf(Pl[id].x-Pl[id-1].x)
				var fold := clampf(dx/(4.0+j*1.6), 0.0, 1.45)
				var pleat := 0.72+0.42*sin(i*2.6+j*0.22+FX.t*0.7)
				var col := base*(0.35+0.62*fold)*pleat
				if i == 0:
					col = col.lerp(lin*(0.5+0.5*fold), .6)
				if j == CH-1:
					col = col*0.75
				col.a = fade
				c.append(col)
				if j < CH-1 and i < CW-1:
					idx.append_array([id,id+1,id+CW,id+1,id+CW+1,id+CW])
		RenderingServer.canvas_item_add_triangle_array(ci, idx, v, c, uv, PackedInt32Array(), PackedFloat32Array(), Actor.fab("fab_wool").get_rid())
		for s in S:
			if not s.front and s.k == "skull":
				ribbon(ci, s)
	class Front extends Node2D:
		var c: Cloth
		func _ready() -> void:
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			material = FX.mat("lit", {"gain":1.15})
			texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		func _draw() -> void:
			if c == null or not c.ready_ or c.fade <= 0.02:
				return
			for s in c.S:
				if s.front:
					c.ribbon(get_canvas_item(), s)
