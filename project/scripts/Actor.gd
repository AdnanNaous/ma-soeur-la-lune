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
var sk := 1.0
## what to do with a movement this figure never learned
const INSTEAD := {"sprint":"run","push":"walk","dash":"run","climb":"jump","djump":"jump","atk1":"cast","atk2":"cast","atk3":"cast","heavy":"cast","execute":"cast","thrust":"cast","airatk":"cast","plunge":"air","knock":"hit","getup":"idle","run":"walk","walk":"talk","talk":"idle","attack2":"attack","reach":"attack","lantern":"idle","hit":"idle","attack":"talk"}
var cloth := false
var aura: Aura
var drip: Drip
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
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/ch_%s.json" % w.get_slice("~",0)))   # "keeper~2" is the same figure, far away: its sheet twice halved
		var ct := CanvasTexture.new()
		ct.diffuse_texture = FX.tex("ch_%s" % w)
		ct.normal_texture = FX.tex("ch_%s_n" % w)
		j["tex"] = ct
		# a large figure may need more than one sheet: no picture is larger than a phone can hold
		j["page"] = [ct]
		for i in range(1,int(j.get("pages",1))):
			var c2 := CanvasTexture.new()
			c2.diffuse_texture = FX.tex("ch_%s_p%d" % [w,i])
			c2.normal_texture = FX.tex("ch_%s_p%d_n" % [w,i])
			j.page.append(c2)
		if w.begins_with("margaux"):
			# in the air she leaps like a runner instead of hanging with her arms out
			var r = j.anims.run
			var c = j.anims.climb
			for q in [["jump",r,[18,19,20,21,22,23,24,25]],["air",r,[25,26,27,0,1,0,27,26]],["djump",c,[4,5,6,7,8,9,10]]]:
				var n := {}
				for key in q[1]:
					if not q[1][key] is Array:
						n[key] = q[1][key]
						continue
					var src: Array = q[1][key]
					var out := []
					var su: int = j.get("sub",1) if key == "f" else 1
					for i in q[2]:
						for h in su:
							out.append(src[mini(i*su+h,src.size()-1)])
					n[key] = out
				j.anims[q[0]] = n
		atlases[w] = j
	return atlases[w]
func _init(w := "margaux", scale_k := 1.0) -> void:
	who = w.get_slice("~",0)
	A = data(w)
	sk = scale_k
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
	mat = FX.mat("soul" if A.has("sub") else "lit", {"gain":1.30,"cel":1.0,"relief":1.0,"rimk":1.0 if who == "margaux" else .55,"rimc":Color(.62,.74,1.0) if who in ["margaux","elodie"] else Color(1.0,.42,.36)})
	spr.material = mat
	spr.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if who == "margaux":
		mat.set_shader_parameter("rimk",.7)
		mat.set_shader_parameter("own",.10)
	add_child(spr)
	aura = Aura.new()
	aura.a = self
	add_child(aura)
	if cloth:
		cape.front = Cloth.Front.new()
		cape.front.c = cape
		add_child(cape.front)
	if who.begins_with("margaux"):
		drip = Drip.new(self)
		add_child(drip)
	prev_pos = global_position
	play("idle")
	if Stream.I:
		Stream.I.figure(self)
## 0 the nightgown she wakes in, 1 the coat and the scarf, 2 the white dress they buried in an empty box
func wear(n: int) -> void:
	if who != "margaux":
		return
	var s: String = ["margaux_g","margaux","margaux_w"][n]
	var there := ResourceLoader.exists("res://tex/ch_%s.png" % s)
	for q in ["margaux_g","margaux","margaux_w"]:   # one dress at a time in memory
		if q != s and there:
			atlases.erase(q)
			if Stream.I:
				Stream.I.let(Stream.I.sheets(q))
	A = data(s if there else "margaux")
	k = 100.0/float(A.ppm)*sk
	spr.texture = A.tex
	mat.set_shader_parameter("dress",Color(0,0,0,0) if there else [Color(.62,.68,.84,1),Color(0,0,0,0),Color(.86,.83,.84,1)][n])
	_li = -1
	fi = 0.0
	if not A.anims.has(anim):
		anim = "idle"
	_show()
	if cape:
		cape.visible = n != 0
		if cape.front:
			cape.front.visible = n != 0
func add_lantern(lit := true) -> void:
	lan = Node2D.new()
	lan.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(lan)
	lan_spr = Sprite2D.new()
	lan_spr.texture = FX.tex("lantern")
	lan_spr.material = FX.mat("lit", {"use_nrm":0.0,"gain":.75})
	lan_spr.scale = Vector2.ONE*0.225*151.0/lan_spr.texture.get_width()   # sized in the world, whatever the resolution of the art
	lan_spr.offset = Vector2(0, .445*lan_spr.texture.get_height())
	lan.add_child(lan_spr)
	var e := Sprite2D.new()
	e.texture = FX.tex("lantern_e")
	e.material = FX.mat("glow", {"power":2.2,"flick":0.12})
	e.scale = lan_spr.scale
	e.offset = lan_spr.offset
	lan.add_child(e)
	lan_glow = FX.glow(Color(1,.52,.2,.34), 70)
	lan_glow.position = Vector2(0,34)
	lan.add_child(lan_glow)
	lan_light = FX.light(Color(1.0,.62,.32), 1.5, lan_radius, false)
	lan_light.position = Vector2(0,34)
	lan.add_child(lan_light)
	lantern_on = lit
func play(a: String, spd := 24.0, lp := true, from := 0.0) -> void:
	var g := 0
	while not A.anims.has(a) and INSTEAD.has(a) and g < 4:
		a = INSTEAD[a]
		g += 1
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
	return A.anims[a if a != "" else anim].f.size()/int(A.get("sub",1))
var ip: Node2D = null
func xf() -> Transform2D:
	var x := global_transform
	if ip != null:
		x.origin = ip.ipos()+position
	return x
func _show() -> void:
	var F = A.anims[anim].f
	var su: int = A.get("sub",1)          # drawings per beat of the movement: events count beats, the eye sees every drawing
	var i := clampi(int(fi*su), 0, F.size()-1)
	if i == _li:
		return
	var lb := _li/su if _li >= 0 else -1
	_li = i
	var f = F[i]
	spr.region_rect = Rect2(f[0], f[1], f[2], f[3])
	spr.offset = Vector2(f[4], f[5])
	var pg: int = f[6] if f.size() > 6 else 0
	if spr.texture != A.page[pg]:
		spr.texture = A.page[pg]
	if i/su != lb or su == 1:
		frame.emit(anim, i/su)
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
		lan_glow.modulate.a = 0.30*lan_power*fl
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

class Aura extends Node2D:
	## what the faces are made of: a little night that keeps leaking out, and two lights that leave a trace when they move fast
	const EYE := {"margaux":Color(.80,.92,1.0),"elodie":Color(.70,.88,1.0),"watchman":Color(1.0,.62,.25),"bastien":Color(1.0,.84,.60),"corbeau":Color(.92,.90,.78),"shade":Color(.94,.94,1.0),"weeper":Color(1.0,.34,.28),"crawler":Color(.95,.94,1.0),"keeper":Color(1.0,.93,.80)}
	const AMT := {"margaux":.42,"elodie":.35,"bastien":.40,"corbeau":.55,"watchman":.65,"shade":1.0,"weeper":.8,"crawler":.9,"keeper":1.15}
	var a: Actor
	var P: Array = []
	var T: Array = []
	var ac := 0.0
	var gl: Glow
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		gl = Glow.new()
		gl.u = self
		add_child(gl)
	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		var kk: float = AMT.get(a.who,.6)
		var f := a.bone_g("face" if a.A.anims[a.anim].b[0].has("face") else "head")
		ac += dt*(9.0+minf(14.0,a.vel.length()*.02))
		while ac > 1.0:
			ac -= 1.0
			if P.size() < 16:
				var s := a.sk
				P.append([f+Vector2(randf_range(-9,9),randf_range(-10,8))*s,Vector2(randf_range(-10,10)-a.face*8.0,randf_range(-46,-20))*s+a.vel*.10,0.0,randf_range(.8,1.5),randf_range(7,12)*s,randf()*TAU])
		for i in range(P.size()-1,-1,-1):
			var q: Array = P[i]
			q[2] += dt
			q[0] += (q[1]+Vector2(FX.local_wind(q[0].x)*60.0+sin(q[2]*5.0+q[5])*14.0,0))*dt
			if q[2] > q[3]:
				P.remove_at(i)
		T.push_front(f)
		if T.size() > 9:
			T.pop_back()
		modulate.a = kk
		queue_redraw()
		gl.queue_redraw()
	func _draw() -> void:
		var x := a.xf().affine_inverse()
		var tx := FX.tex("smoke")
		for q in P:
			var u: float = q[2]/q[3]
			var r: float = q[4]*(1.0+1.9*u)
			draw_set_transform(x*(q[0] as Vector2),q[5]+u*1.2,Vector2.ONE)
			draw_texture_rect(tx,Rect2(-r,-r,r*2,r*2),false,Color(.008,.010,.020,.62*sin(PI*pow(u,.6))))
		draw_set_transform(Vector2.ZERO)
	class Glow extends Node2D:
		var u: Aura
		func _ready() -> void:
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			material = FX.add_mat()
			light_mask = 0
		func _draw() -> void:
			var a := u.a
			if u.T.size() < 2:
				return
			var c: Color = EYE.get(a.who,Color.WHITE)
			var x := a.xf().affine_inverse()
			var f: Vector2 = x*(u.T[0] as Vector2)
			var g: float = a.mat.get_shader_parameter("gain") if a.mat.get_shader_parameter("gain") != null else 1.0
			var m := clampf(g,.35,1.2)*a.sk
			UI.dot(self,f,34.0*m,Color(c.r,c.g,c.b,.16))
			UI.dot(self,f,13.0*m,Color(c.r,c.g,c.b,.20))
			var sp := clampf((a.vel.length()-260.0)/500.0,0.0,1.0)
			if sp > .02:
				for i in u.T.size()-1:
					var k := 1.0-float(i)/(u.T.size()-1)
					draw_line(x*(u.T[i] as Vector2),x*(u.T[i+1] as Vector2),Color(c.r,c.g,c.b,.30*sp*k*k),(3.4*k+.4)*a.sk,true)

class Cloth extends Node2D:
	## the two ends of the scarf, alive in the wind (position-based verlet in world space)
	var a: Actor
	var front: Front
	var S: Array = []   # strands: {p,q,len,w0,w1,col,col2}
	var acc := 0.0
	var ready_ := false
	var fade := 1.0
	var rid2: RID
	func _init(ac: Actor) -> void:
		a = ac
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		material = FX.mat("lit", {"gain":1.0,"own":.16,"cel":1.0,"use_nrm":0.0})
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		for i in 2:
			S.append({"n":12-i*0 if i == 1 else 9,"seg":9.6-i*1.0,"w0":10.5-i*1.5,"w1":13.5-i*2.0,"c":Color(.80,.055,.075),"c2":Color(.40,.020,.040),"k":"neck","off":Vector2(-3-i*4,2+i*3),"front":i==0,"drag":2.7,"g":.62})
		for s in S:
			s["p"] = PackedVector2Array()
			s["q"] = PackedVector2Array()
			s.p.resize(s.n)
			s.q.resize(s.n)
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
		band(ci,s,true)
		band(ci,s,false)
	func band(ci: RID, s: Dictionary, line: bool) -> void:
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
			if line:
				w = w*signf(w+.001)+1.25
			var sh := (0.70+0.45*absf(nr.y))*(1.0 if hair else 0.62+0.55*tw)
			var c0: Color = s.c*sh
			var c1: Color = s.c2*sh
			var cm: Color = (c0+c1)*0.62
			if line:
				c0 = Color(.02,.022,.04)
				c1 = c0
				cm = c0
			else:   # two flat tones and a hard step between them
				cm = c0 if tw > .60 else c1
				c1 = s.c2*(1.0 if tw > .60 else .8)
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
		RenderingServer.canvas_item_add_triangle_array(ci, idx, v, c, uv, PackedInt32Array(), PackedFloat32Array(), RID())
	func _draw() -> void:
		if not ready_ or fade <= 0.02:
			return
		var ci := get_canvas_item()
		for s in S:
			if not s.front and s.k == "neck":
				ribbon(ci, s)
	class Front extends Node2D:
		var c: Cloth
		func _ready() -> void:
			physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			material = FX.mat("lit", {"gain":1.0,"own":.16,"cel":1.0,"use_nrm":0.0})
			texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		func _draw() -> void:
			if c == null or not c.ready_ or c.fade <= 0.02:
				return
			for s in c.S:
				if s.front:
					c.ribbon(get_canvas_item(), s)
