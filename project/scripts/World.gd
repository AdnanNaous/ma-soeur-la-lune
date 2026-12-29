class_name World extends Node2D
## Builds and runs the chapter: layered 2.5D backdrop, lit play plane, reactive grass, interactables, puzzles.
var pl: Player
var cam: Camera2D
var view := Vector2(1920,1080)
var layers: Array = []           # {n:Node2D, f:float, fy:float}
var grounds: Array = []          # {pts, x0, x1}
var inters: Array = []           # interactables
var trigs: Array = []
var enemies: Array = []
var fxroot: Node2D
var sky: ColorRect
var skym: ShaderMaterial
var moon_s: Sprite2D
var moon_g: Sprite2D
var zone := ""
var look := 0.0
var cam_pos := Vector2(600,-220)
var cam_z := 1.12
var zoom_t := 1.12
var focus = null
var focus_w := 0.0
var cam_off := Vector2.ZERO
var moon_uv := Vector2(.68,.30)
var near: Dictionary = {}
var flowers: Array = []
var lamps := {}
var bells: Array = []
var mirrors: Array = []
var eye := {}
var beam_nodes: Array = []
var beam_t := 0.0
var gate_d: Sprite2D
var gate_b: StaticBody2D
var veil: Sprite2D
var keeper: Keeper
var attic: Attic
var deep: Deep
var dread: Dread
var seek: Seek
var keep: Keep
var rooms: Rooms             # places that are only put up when she comes near
var road: Road
var kbar := false
var crypt_gate: Node2D
var crypt_gate_b: StaticBody2D
var crate: Crate
var plate_on := false
var crypt: Crypt
var duet: Duet
var race: Race
var march: March
var flame: Flame
var lk := {}
var npcs := {}
var amb_l: Array = []
var fight: Node2D = null     # the ambush in progress
var gaze: Hunt.Gaze
var cist: Cistern
var traps: Array = []
var falls: Array = []
var still_t := 0.0
var touring := false         # true while the loading screen renders every zone
var follow: Node2D           # particles following the camera
var pfx := {}
const ZN := {
	"village":{"n":"Saint-Lune","x":[-9000.0,3500.0],"sky":[Color(.006,.010,.024),Color(.018,.030,.062),Color(.052,.074,.118)],"amb":Color(0.300,0.375,0.540),"moon":Color(.600,.690,.980),"mus":"village","am":"amb_village","moon_s":470.0,"muv":Vector2(.43,.17),"md":Vector2(.5,.75),"gobo":.85,"cam":[-330.0,16150.0]},
	"wood":{"n":"The Hollow Wood","x":[3500.0,6700.0],"sky":[Color(.004,.009,.020),Color(.013,.027,.050),Color(.040,.066,.096)],"amb":Color(0.232,0.315,0.450),"moon":Color(.520,.680,.950),"mus":"wood","am":"amb_wood","moon_s":520.0,"muv":Vector2(.66,.24),"md":Vector2(.5,.75),"gobo":1.0,"cam":[-330.0,16150.0]},
	"chapel":{"n":"The Drowned Chapel","x":[6700.0,8640.0],"sky":[Color(.006,.009,.024),Color(.020,.030,.064),Color(.060,.076,.122)],"amb":Color(0.285,0.345,0.510),"moon":Color(.660,.720,1.020),"mus":"chapel","am":"amb_village","moon_s":560.0,"muv":Vector2(.36,.24),"md":Vector2(-.4,.75),"gobo":.8,"cam":[-330.0,16150.0]},
	"lake":{"n":"Lac des Oubliés","x":[8640.0,17000.0],"sky":[Color(.007,.009,.022),Color(.022,.024,.052),Color(.076,.060,.098)],"amb":Color(0.300,0.330,0.495),"moon":Color(.640,.690,1.000),"mus":"wood","am":"amb_lake","moon_s":860.0,"muv":Vector2(.62,.28),"md":Vector2(.3,.85),"gobo":.25,"cam":[-330.0,16150.0]},
	"crypt":{"n":"Beneath Saint-Lune","x":[19000.0,26000.0],"sky":[Color(.004,.005,.010),Color(.006,.008,.014),Color(.012,.014,.022)],"amb":Color(.34,.40,.56),"moon":Color(.330,.400,.580),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.1,.9),"gobo":.0,"cam":[19860.0,24610.0]},
	"house":{"n":"Maison Aubert","x":[26000.0,29500.0],"sky":[Color(.003,.004,.008),Color(.003,.004,.008),Color(.003,.004,.008)],"amb":Color(.34,.31,.42),"moon":Color(.460,.560,.860),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(-.5,.6),"gobo":.35,"cam":[27000.0,29000.0]},
	"cistern":{"n":"The Drowned Stair","x":[33500.0,40600.0],"sky":[Color(.004,.005,.010),Color(.006,.008,.014),Color(.012,.014,.022)],"amb":Color(.36,.44,.60),"moon":Color(.360,.450,.660),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.1,.9),"gobo":.0,"cam":[34010.0,39710.0]},
	"attic":{"n":"Your Room","x":[41500.0,44500.0],"sky":[Color(.003,.004,.008),Color(.003,.004,.008),Color(.003,.004,.008)],"amb":Color(.20,.24,.38),"moon":Color(.460,.560,.860),"mus":"","am":"amb_wood","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(-.5,.6),"gobo":.35,"cam":[42000.0,43500.0]},
	"spirit":{"n":"The Dark","x":[45500.0,50500.0],"sky":[Color(.002,.003,.006),Color(.002,.003,.006),Color(.002,.003,.006)],"amb":Color(.012,.016,.030),"moon":Color(.03,.04,.07),"mus":"","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(-.4,.7),"gobo":.0,"cam":[46000.0,49760.0]},
	"castle":{"n":"The Red House","x":[51500.0,55440.0],"sky":[Color(.010,.004,.010),Color(.014,.006,.012),Color(.030,.010,.018)],"amb":Color(.34,.27,.38),"moon":Color(.70,.40,.46),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.4,.7),"gobo":.0,"cam":[52000.0,55420.0]},
	"keep":{"n":"The Stair of Nine Nights","x":[59900.0,67700.0],"sky":[Color(.004,.005,.010),Color(.006,.008,.014),Color(.012,.014,.022)],"amb":Color(.40,.38,.52),"moon":Color(.62,.50,.62),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.4,.7),"gobo":.0,"cam":[59960.0,67540.0]},
	"under":{"n":"The Road Under the Road","x":[69900.0,75700.0],"sky":[Color(.004,.005,.010),Color(.006,.008,.014),Color(.012,.014,.022)],"amb":Color(.34,.46,.64),"moon":Color(.38,.52,.80),"mus":"memory","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.2,.9),"gobo":.0,"cam":[70010.0,75560.0]},
	"roof":{"n":"Above the Red House","x":[55440.0,58500.0],"sky":[Color(.007,.008,.020),Color(.020,.022,.050),Color(.074,.054,.084)],"amb":Color(.27,.29,.44),"moon":Color(.640,.620,.900),"mus":"crypt","am":"amb_lake","moon_s":760.0,"muv":Vector2(.60,.30),"md":Vector2(.3,.8),"gobo":.0,"cam":[55470.0,57400.0]},
	"black":{"n":"The Black Ice","x":[9e8,9.1e8],"sky":[Color(.008,.004,.012),Color(.028,.008,.016),Color(.090,.016,.024)],"amb":Color(.17,.15,.23),"moon":Color(1.05,.26,.22),"mus":"keeper2","am":"amb_lake","moon_s":820.0,"muv":Vector2(.5,.34),"md":Vector2(.1,.8),"gobo":.0,"cam":[12800.0,15000.0]},
	"mill":{"n":"Under the Mill","x":[77000.0,84000.0],"sky":[Color(.004,.005,.010),Color(.006,.008,.014),Color(.012,.014,.022)],"amb":Color(.33,.40,.56),"moon":Color(.360,.450,.660),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.1,.9),"gobo":.0,"cam":[78010.0,83690.0]},
	"inn":{"n":"L'Auberge du Croissant","x":[29500.0,33000.0],"sky":[Color(.003,.004,.008),Color(.003,.004,.008),Color(.003,.004,.008)],"amb":Color(.33,.29,.38),"moon":Color(.460,.540,.820),"mus":"crypt","am":"amb_crypt","moon_s":0.0,"muv":Vector2(.5,-.2),"md":Vector2(.5,.6),"gobo":.35,"cam":[30000.0,32000.0]}}
const CP := {"attic":Vector2(42560,-4),"mill":Vector2(78130,-4),"start":Vector2(520,-20),"village":Vector2(790,14),"house":Vector2(27900,-2),"wood":Vector2(3650,-160),"crypt":Vector2(20350,-2),"chapel":Vector2(6790,28),"lake":Vector2(8990,-554),"cistern":Vector2(34200,-2),"woodin":Vector2(3950,-62),"spirit":Vector2(46110,-4),"castle":Vector2(52240,-4),"keep":Vector2(60200,-4),"under":Vector2(70260,-4),"roof":Vector2(55650,-1464)}
const MEL := [3,4,2,0,1,2]
signal ready_world
# ------------------------------------------------------------------ helpers
var _ct := {}
func ctex(n: String) -> CanvasTexture:
	if not _ct.has(n):
		var c := CanvasTexture.new()
		c.diffuse_texture = FX.tex(n)
		_ct[n] = c
		if ResourceLoader.exists("res://tex/%s_n.png" % n):
			c.normal_texture = FX.tex(n+"_n")
	return _ct[n]
static var META := {}
func meta(n: String) -> Dictionary:
	if META.is_empty():
		META = JSON.parse_string(FileAccess.get_file_as_string("res://data/env.json"))
	return META.get(n, {"ox":0,"oy":0,"ppm":100,"w":100,"h":100})
var _mats := {}
var par: Array = []
var fgs: Array = []
var drapes: Array = []
func litm(sway: float, gain: float, haze := 0.0) -> ShaderMaterial:
	var k := "%.3f_%.2f_%.2f" % [sway, gain, haze]
	if not _mats.has(k):
		_mats[k] = FX.mat("env", {"sway":sway,"gain":gain,"wet":1.0,"haze":haze})
	return _mats[k]
var air: Wind
var chunks := {}                 # dressing, kept in pieces of the road so what is far away costs nothing
func dress(x: float) -> Node2D:
	var k := int(floor(x/1200.0))
	if not chunks.has(k):
		var n := Node2D.new()
		n.name = "dress%d" % k
		add_child(n)
		move_child(n,0)      # builders ask for the last child: that must stay the thing they have just made
		chunks[k] = n
	return chunks[k]
var solids: Array = []           # what stands between the moon and the road: [left, right, how dark, how soft]
const CROWN := {"tree_a":[.50,150.0],"tree_b":[.55,170.0],"tree_c":[.50,150.0],"tree_d":[.45,140.0],"tree_e":[.50,150.0],"fir_a":[.62,120.0],"fir_b":[.62,120.0],"fir_c":[.60,120.0]}
func shades(n: String, x: float, sc: float) -> void:
	var m := meta(n)
	if n.begins_with("house") or n in ["chapel","mill","gate","arch_street","tent"]:
		var k: float = 100.0/m.ppm*sc
		solids.append([x+float(m.get("fl",-300.0))*k-50.0,x+float(m.get("fr",300.0))*k-90.0,(.55 if n in ["gate","arch_street"] else .92),80.0])
	elif CROWN.has(n):
		solids.append([x-90.0-CROWN[n][1]*sc,x-90.0+CROWN[n][1]*sc*.4,CROWN[n][0],190.0*sc])
func prop(n: String, x: float, y: float, sc := 1.0, z := -10, flip := false, sway := 0.0, gain := 1.15, own := false, parent: Node = null) -> Sprite2D:
	var m := meta(n)
	var s := Sprite2D.new()
	s.texture = ctex(n)
	s.centered = false
	s.offset = -Vector2(m.ox, m.oy)
	var k: float = 100.0/m.ppm*sc
	s.scale = Vector2(-k if flip else k, k)
	s.position = Vector2(x,y)
	s.z_index = z
	var hz := 0.0
	if parent == null and z <= -9 and not (self is Stage):
		hz = [.03,.03,.04,.05,.06,.09,.14,.19,.25,.30][clampi(-9-z,0,9)]
		if z <= -12 and x < 17000:
			shades(n,x,sc)
	s.material = FX.mat("env",{"sway":sway,"gain":gain,"wet":1.0,"haze":hz}) if own else litm(sway,gain,hz)
	if float(m.get("deep",0.0)) > 0.0 and parent == null:
		s.material = FX.mat("env",{"sway":0.0,"gain":gain,"wet":1.0,"haze":hz,"aged":.35,"deep":Vector3(float(m.get("ex",0.0))*100.0*sc*(-1.0 if flip else 1.0),float(m.deep),.24)})
	(parent if parent else self).add_child(s)
	if parent == null and z <= -12 and x < 17000 and x > -9000 and not (self is Stage):
		par.append([s,x,yard_par(z)])
	elif parent == null and z > -12 and m.has("fl") and not (self is Stage):
		Land.stand(self,s,n,x,y,z)
	return s
func emis(n: String, base: Sprite2D, power := 1.0, flick := 0.15) -> Sprite2D:
	var e := Sprite2D.new()
	e.texture = FX.tex(n+"_e")
	e.centered = false
	e.offset = base.offset
	e.material = FX.mat("glow", {"power":power*.62,"flick":flick,"seed":randf()*9.0})
	e.light_mask = 0
	base.add_child(e)
	return e
func lamp_light(x: float, y: float, r: float, en: float, col := Color(1,.58,.28), orb := true, essential := false) -> PointLight2D:
	## orb: the visible flame. Leave it out when the light comes from a window, or it reads as a ball hanging in the air
	var l := FX.light(col, en, r)
	l.position = Vector2(x,y)
	add_child(l)
	var g := FX.glow(Color(col.r,col.g,col.b,.34 if orb else 0.0), r*.13)
	g.position = l.position
	g.z_index = 7
	add_child(g)
	l.set_meta("g", g)
	l.set_meta("e", en)
	l.set_meta("r", r)
	l.set_meta("presentation_essential",essential)
	amb_l.append(l)
	if orb or col.r > col.b*1.3:   # cold light that comes from nowhere has no lamp, so it has no glow in the air either
		halo(l,r*(.95 if orb else .80),en*(.27 if orb else .20),col,6 if orb else 4)
	return l
func halo(par_: Node, r: float, pw: float, col := Color(1,.56,.26), z := 6) -> ColorRect:
	## fog that hangs round a lamp and drifts through its light
	var h := ColorRect.new()
	h.size = Vector2(r,r)*2.0
	h.position = -h.size*.5
	h.material = FX.mat("halo",{"col":col,"power":pw,"seed":randf()})
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.light_mask = 0
	h.z_index = z
	par_.add_child(h)
	return h
var lay_z := ""
func layer(f: float, z: int, fy := -1.0) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	layers.append({"n":n,"f":f,"fy":(f if fy < 0 else fy),"z":lay_z})
	return n
static var mobile_bg_sizes: Dictionary = {}
static var mobile_bg_read := false
static func background_scale(name_: String, actual: Vector2) -> Vector2:
	# The preview's approved import limits reduce Godot's logical dimensions.
	# Restore the authored parallax geometry; never alter a character atlas.
	if not mobile_bg_read:
		mobile_bg_read = true
		var file := "res://data/mobile_background_sizes.json"
		if OS.has_feature("mobile") and FileAccess.file_exists(file):
			var data = JSON.parse_string(FileAccess.get_file_as_string(file))
			if data is Dictionary:
				mobile_bg_sizes = data
	var original = mobile_bg_sizes.get(name_)
	if original is Array and original.size() == 2 and actual.x > 0 and actual.y > 0:
		return Vector2(original[0],original[1])/actual
	return Vector2.ONE
func bgs(L: Node2D, n: String, x: float, y: float, sc: float, u: Dictionary, flip := false) -> Sprite2D:
	var s := Sprite2D.new()
	# out-of-focus things in front of the lens use a baked soft copy at a quarter the size
	var soft: bool = u.get("blur",0.0) > 2.0 and ResourceLoader.exists("res://tex/%s_b.png" % n)
	var hd: Texture2D = null
	if not soft and OS.has_feature("android") and Q.n() >= 3 and G.main and is_instance_valid(G.main.hd_backgrounds):
		hd = G.main.hd_backgrounds.image_texture(n)
	s.texture = hd if hd != null else FX.tex(n+"_b" if soft else n)
	s.centered = false
	var m := meta(n)
	if soft:
		u["blur"] = 0.0
		u["lod"] = maxf(0.0,u.get("lod",0.0)-2.2)
		u["rim"] = 0.0
	elif u.has("blur"):
		u["blur"] = 0.0
		u["lod"] = u.get("lod",0.0)+.6
	if META.has(n):
		var kx: float = float(m.w)/s.texture.get_width() if soft else 1.0
		s.offset = -Vector2(m.ox, m.oy)/kx
		s.scale = Vector2.ONE*(100.0/m.ppm*sc)*kx
	else:
		s.offset = Vector2(0,-s.texture.get_height())
		s.scale = background_scale(n,s.texture.get_size())*sc if not soft else Vector2.ONE*sc
	if flip:
		s.scale.x *= -1
	if u.get("rim",0.0) > 0.0:
		u["nrm"] = FX.tex(n+"_n")
	s.position = Vector2(x,y)
	u["seed"] = fposmod(x*.0137+y*.0071,7.0)
	s.material = FX.mat("bg", u)
	s.light_mask = 0
	L.add_child(s)
	return s
func fogq(L: Node, x0: float, x1: float, y: float, h: float, den: float, col: Color, col2 := Color(.12,.15,.22), sp := 1.0, z := 0) -> ColorRect:
	var r := ColorRect.new()
	r.position = Vector2(x0, y-h)
	r.size = Vector2(x1-x0, h)
	r.material = FX.mat("fog", {"density":den,"col":col,"col2":col2,"speed":sp})
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.light_mask = 0
	r.z_index = z
	L.add_child(r)
	fogs.append(r)
	return r
var fogs: Array = []
func thin(n, on: bool) -> void:
	## shows again only what it has hidden itself
	if not is_instance_valid(n) or on == not n.has_meta("thin"):
		return
	n.visible = on
	if on:
		n.remove_meta("thin")
	else:
		n.set_meta("thin",true)
func quality() -> void:
	## the picture level (Q.gd) decides how many sheets of fog, planes and trees are shown, and how many leaves fly
	casts = int(Q.v("casts"))
	for i in fogs.size():
		thin(fogs[i],Q.keep(i,"fog"))
	for i in mists.size():
		thin(mists[i],Q.keep(i,"mist"))
	for i in shafts.size():
		thin(shafts[i],Q.keep(i,"shaft"))
	for L in layers:
		if L.f > 1.0:   # what stands closest to the lens is the first thing a slow phone can lose
			L["off"] = L.f > float(Q.v("front"))
		elif L.f < 1.0 and L.n.get_child_count() > 14:
			var i := 0
			for c in L.n.get_children():
				i += 1
				if c is Sprite2D:
					thin(c,Q.keep(i,"far"))
	for k in pfx:
		pfx[k].amount = maxi(1,int(float(pfx[k].get_meta("base",pfx[k].amount))*float(Q.v("parts"))))
var lamp_r := 1e9
var casts := 2               # shadows: 0 none, 1 on the ground, 2 on the walls and in the puddles too
var mists: Array = []
var shafts: Array = []
func shaft(L: Node, x: float, y: float, wd: float, ln: float, rot: float, pw: float, z := 0, col := Color(.58,.70,1.0)) -> void:
	var r := ColorRect.new()
	r.size = Vector2(wd, ln)
	r.position = Vector2(x,y)
	r.rotation = rot
	r.material = FX.mat("shaft", {"power":pw*.72,"seed":randf()*4.0,"col":col,"asp":ln/wd})
	shafts.append(r)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.light_mask = 0
	r.z_index = z
	L.add_child(r)
func gy(x: float, ny := INF) -> float:
	var best := 0.0
	var bd := 1e9
	var found := false
	for g in grounds:
		if x >= g.x0 and x <= g.x1:
			var p: PackedVector2Array = g.pts
			var lo := 0
			var hi := p.size()-1
			while hi-lo > 1:
				var m := (lo+hi)/2
				if p[m].x <= x:
					lo = m
				else:
					hi = m
			var y := lerpf(p[lo].y, p[hi].y, clampf((x-p[lo].x)/maxf(1.0,p[hi].x-p[lo].x),0,1))
			if ny == INF:
				return y
			if absf(y-ny) < bd:
				bd = absf(y-ny)
				best = y
				found = true
	return best if found else (0.0 if ny == INF else ny)
func smooth(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n-1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i+1]
		var st := maxi(1, int((b.x-a.x)/40.0))
		for j in st:
			var t := float(j)/st
			var u := t*t*(3.0-2.0*t)
			out.append(Vector2(lerpf(a.x,b.x,t), lerpf(a.y,b.y,u)))
	out.append(pts[n-1])
	return out
func ground(kind: String, pts: Array, cut0 := true, cut1 := true, wet := 0.4, deep := 1500.0, bare := false) -> void:
	var p := smooth(pts)
	grounds.append({"pts":p,"x0":p[0].x,"x1":p[p.size()-1].x,"kind":kind})
	var V := PackedVector2Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var rows := [[-95.0,0.0,.40,.080],[-45.0,50.0/440.0,.55,.036],[0.0,95.0/440.0,.64,0.0],[40.0,135.0/440.0,.60,-.030],[190.0,285.0/440.0,.42,-.048],[345.0,1.0,.05,-.058]]
	var n := p.size()
	for i in n:
		var ea := 1.0
		var d0 := p[i].x-p[0].x
		var d1 := p[n-1].x-p[i].x
		if cut0:
			ea = minf(ea, d0/70.0)
		if cut1:
			ea = minf(ea, d1/70.0)
		var th := 1.0+.16*sin(p[i].x*.0046+pts[0].x)+.09*sin(p[i].x*.0131)
		for r in rows:
			V.append(Vector2(p[i].x, p[i].y+r[0]*(th if r[0] > 100 else 1.0)))
			U.append(Vector2(p[i].x/1280.0, r[1]))
			C.append(Color(r[2],r[3]+.5,clampf((40.0-r[0])/60.0,0,1),clampf(ea,0,1)))
	for i in n-1:
		for j in 5:
			var a := i*6+j
			I.append_array([a,a+6,a+1,a+6,a+7,a+1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var V3 := PackedVector3Array()
	for v in V:
		V3.append(Vector3(v.x,v.y,0))
	arr[Mesh.ARRAY_VERTEX] = V3
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance2D.new()
	mi.mesh = me
	mi.material = FX.mat("ground", {"tex":FX.tex("g_"+kind),"nrm":FX.tex("g_"+kind+"_n"),"wet":wet,"expo":{"village":.72,"lake":.66,"forest":1.15,"crypt":1.15}.get(kind,1.0)})
	mi.z_index = -2
	mi.visible = not bare
	add_child(mi)
	var poly := Polygon2D.new()
	var pp := PackedVector2Array()
	for v in p:
		pp.append(Vector2(v.x, v.y+(24 if bare else 235)))   # tucked well under the textured strip, whose depth varies
	var bite := clampf((p[n-1].x-p[0].x)/420.0,0.0,1.0)      # a narrow floe loses less, or the two sides would meet
	for k in 9:      # it breaks off in steps, never along a ruler
		pp.append(Vector2(p[n-1].x-((12.0+34.0*absf(sin(k*2.7+p[0].x*.01))+k*7.0)*bite if cut1 else 0.0),p[n-1].y+260.0+k*150.0))
	pp.append(Vector2(p[n-1].x-(90.0*bite if cut1 else 0.0),2600))
	pp.append(Vector2(p[0].x+(90.0*bite if cut0 else 0.0),2600))
	for k in range(8,-1,-1):
		pp.append(Vector2(p[0].x+((12.0+34.0*absf(sin(k*2.1+p[0].x*.013))+k*7.0)*bite if cut0 else 0.0),p[0].y+260.0+k*150.0))
	poly.polygon = pp
	poly.color = Color(.006,.007,.013)
	poly.z_index = -3
	poly.visible = not bare
	var um := CanvasItemMaterial.new()
	um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	poly.material = um
	add_child(poly)
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_meta("k", kind)
	for i in n-1:
		var c := CollisionPolygon2D.new()
		c.polygon = PackedVector2Array([p[i], p[i+1], Vector2(p[i+1].x,p[i+1].y+deep), Vector2(p[i].x,p[i].y+deep)])
		b.add_child(c)
	add_child(b)
func wall(x: float, y0: float, y1: float, wd := 60.0) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(wd, y1-y0)
	c.shape = s
	b.position = Vector2(x,(y0+y1)/2)
	b.add_child(c)
	add_child(b)
	return b
func chain(x: float, y0: float, y1: float, z := -2, w := 11.0, shine := 1.1) -> void:
	var l := Line2D.new()
	l.width = w
	l.texture = FX.tex("chainlink")
	l.texture_mode = Line2D.LINE_TEXTURE_TILE
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.points = PackedVector2Array([Vector2(x,y0),Vector2(x,y1)])
	l.z_index = z
	l.material = FX.mat("env",{"use_nrm":0.0,"gain":shine})
	add_child(l)
func post(x: float, y0: float, y1: float, z := -3, sc := .5) -> void:
	## a timber leg from a platform down to the ground
	var n := int(ceil((y1-y0)/(340.0*sc)))
	for i in n:
		prop("post",x,y0+(i+1)*340.0*sc,sc,z,i%2==1,0.0,1.3)
func column(x: float, y0: float, sc: float, z := -3, gain := 1.35, foot := INF) -> void:
	## a broken pillar carrying a slab: its head sits right under the stone. Its foot is buried in earth, or stands on a paved floor (foot)
	var s := prop("pillar",x,y0+530.0*sc if foot == INF else foot,sc,z,false,0.0,gain)
	if foot != INF:
		s.scale.y *= (foot-y0)/(530.0*sc)
func plat(n: String, x: float, y: float, hw: float, flip := false) -> Plat:
	var p := Plat.new()
	p.position = Vector2(x,y)
	p.hw = hw
	add_child(p)
	p.spr = prop(n, 0, 0, 1.0, -1, flip, 0.0, 1.55, true, p)
	p.spr.material.set_shader_parameter("rimk",.55)
	return p
func grass(x0: float, x1: float, dens: float, h0: float, h1: float, z: int, row: float, seed_: int, dry := 0.25, dark := 1.0, knot := 0) -> void:
	## every blade is real geometry, bent on the GPU by wind fronts and by the player's body
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var x := x0
	while x < x1:
		var xe := minf(x+640.0, x1)
		var n := int((xe-x)*dens/100.0*float(Q.v("grass")))
		var V := PackedVector3Array()
		var U := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		var ph := rng.randf()*50.0
		var cx := x
		var ky := 0.0
		var ks := 1.0
		for i in n:
			var bx := rng.randf_range(x, xe)
			var off := 0.0
			if knot > 0:
				# grass between paving stones grows as whole tufts fanning out of one crack, in a pad of moss
				if i%knot == 0:
					cx = rng.randf_range(x+40.0,xe-40.0)
					ky = rng.randf_range(-7,5)
					ks = rng.randf_range(.65,1.25)
					if touch(cx) < 60.0:
						moss(Vector2(cx,gy(cx)+row+ky+1.0),rng.randf_range(60,96)*ks,z)
				off = clampf(rng.randfn(0,.5),-1.2,1.2)
				bx = cx+off*15.0*ks
			var clump := 0.55+0.45*sin(bx*0.011+ph)*sin(bx*0.027+1.7)
			if knot == 0 and rng.randf() > 0.45+clump*0.7:
				continue
			var sp := sin(bx*.0047+ph*2.0)+sin(bx*.0131+ph)
			var kind := 0 if sp < -.35 else (1 if sp < .9 else 2)
			if rng.randf() < .16:
				kind = rng.randi()%3
			var h: float = rng.randf_range(h0,h1)*(0.45+0.75*clump)*[.55,1.0,1.45][kind]
			var by := gy(bx)+row+rng.randf_range(-9,9)
			if knot > 0:
				h = rng.randf_range(h0,h1)*ks*(1.0-.38*absf(off))
				by = gy(bx)+row+ky+rng.randf_range(-2,3)
			var wd: float = rng.randf_range(1.7,3.4)*[1.4,1.0,.6][kind]
			var ln: float = rng.randf_range(-.25,.25)*h*[2.4,1.0,1.5][kind]
			if knot > 0:
				ln = (off*.85+rng.randf_range(-.18,.18))*h
			var r := rng.randf()
			var c: Color = (Color(.20,.175,.13) if rng.randf() < dry else Color(.085,.125,.115))*rng.randf_range(.7,1.35)*dark
			c.a = clampf(h/160.0, 0.02, 1.0)
			var b := V.size()
			# eight joints: a smooth taper and a real curve, no hard shard
			for s in 8:
				var t := s/8.0
				var w := wd*(1.0-pow(t,1.7))+.25
				var ox := ln*t*t
				V.append(Vector3(bx+ox-w,by-h*t,0))
				V.append(Vector3(bx+ox+w,by-h*t,0))
				U.append(Vector2(r,t))
				U.append(Vector2(r,t))
				C.append(c)
				C.append(c)
				if s < 7:
					var q := b+s*2
					I.append_array([q,q+1,q+2,q+1,q+3,q+2])
			V.append(Vector3(bx+ln,by-h,0))
			U.append(Vector2(r,1))
			C.append(c)
			I.append_array([b+14,b+15,b+16])
			if kind == 2 and rng.randf() < .55:
				var c2 := Color(.15,.115,.085,c.a)*dark
				c2.a = c.a
				for z2 in 3:
					var o := V.size()
					var sy := by-h+z2*7.0
					var sx := bx+ln*(1.0-z2*.07)
					V.append(Vector3(sx,sy-7,0))
					V.append(Vector3(sx+3.4,sy,0))
					V.append(Vector3(sx,sy+7,0))
					V.append(Vector3(sx-3.4,sy,0))
					for z3 in 4:
						U.append(Vector2(r,1))
						C.append(c2)
					I.append_array([o,o+1,o+2,o,o+2,o+3])
		if V.size() > 0:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = V
			arr[Mesh.ARRAY_TEX_UV] = U
			arr[Mesh.ARRAY_COLOR] = C
			arr[Mesh.ARRAY_INDEX] = I
			var me := ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance2D.new()
			mi.mesh = me
			mi.material = grass_m(row)
			mi.z_index = z
			add_child(mi)
		x = xe
func touch(x: float) -> float:
	return absf(gy(x+30.0)-gy(x-30.0))
func sod(x0: float, x1: float, row: float, z: int, k := .92) -> void:
	## the turf itself: a dark mat of roots and moss along the foot of a row, so no blade ever ends against bare ground
	var V := PackedVector3Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var x := x0
	var n := 0
	while x <= x1:
		var y := gy(x)+row
		var e := smoothstep(0.0,120.0,minf(x-x0,x1-x))
		var b := 24.0+sin(x*.031)*6.0+sin(x*.083+1.0)*5.0+sin(x*.19)*3.0
		for q in [[-30.0,0.0],[-11.0,.85],[5.0,1.0],[5.0+b*.45,.72],[5.0+b,0.0]]:
			V.append(Vector3(x,y+q[0],0))
			C.append(Color(.016,.022,.024,q[1]*k*e))
		n += 1
		x += 14.0
	for i in n-1:
		for j in 4:
			var a := i*5+j
			I.append_array([a,a+5,a+1,a+5,a+6,a+1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mi := MeshInstance2D.new()
	mi.mesh = me
	mi.z_index = z
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mi.material = m
	add_child(mi)
func moss(p: Vector2, w: float, z: int) -> void:
	for q in [[1.0,Color(.006,.008,.012,.62),2.0],[.72,Color(.060,.082,.066,.80),0.0]]:
		var s := Sprite2D.new()
		s.texture = FX.tex("smoke")
		s.modulate = q[1]
		s.position = p+Vector2(0,q[2])
		s.scale = Vector2(w*q[0]/float(s.texture.get_width()),w*q[0]*.20/float(s.texture.get_height()))*1.9
		s.rotation = atan2(gy(p.x+30.0)-gy(p.x-30.0),60.0)
		s.z_index = z
		add_child(s)
func grass_m(row: float) -> ShaderMaterial:
	var k := "g%d" % int(row)
	if not _mats.has(k):
		_mats[k] = FX.mat("grass", {"pk":-row*.0011 if row < 0 else -row*.0008})
	return _mats[k]
func inter(id: String, pos: Vector2, r: float, label: String, cb: Callable, cond := Callable()) -> Dictionary:
	var d := {"id":id,"p":pos,"r":r,"l":label,"cb":cb,"c":cond}
	inters.append(d)
	return d
func trig(id: String, x0: float, x1: float, cb: Callable, cond := Callable(), once := true) -> void:
	trigs.append({"id":id,"x0":x0,"x1":x1,"cb":cb,"c":cond,"once":once,"in":false})
# ------------------------------------------------------------------ build
func build(prog: Callable) -> void:
	y_sort_enabled = false
	seed(7)
	rooms = Rooms.new()
	rooms.w = self
	air = Wind.new()
	air.w = self
	add_child(air)
	fxroot = Node2D.new()
	fxroot.z_index = 0
	add_child(fxroot)
	prints = Prints.new()
	prints.w = self
	prints.z_index = -2
	add_child(prints)
	sky = ColorRect.new()
	sky.z_index = -100
	skym = FX.mat("sky")
	sky.material = skym
	sky.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sky.light_mask = 0
	add_child(sky)
	moon_g = FX.glow(Color(.95,.24,.16,.26), 900)
	moon_g.z_index = -99
	moon_g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(moon_g)
	moon_s = Sprite2D.new()
	moon_s.texture = FX.tex("moon")
	moon_s.material = FX.mat("moon")
	moon_s.z_index = -99
	moon_s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	moon_s.light_mask = 0
	add_child(moon_s)
	var bz := Birds.new()
	bz.w = self
	add_child(bz)
	await prog.call(.05, "Raising the moon")
	build_ground()
	await prog.call(.14, "Laying the roads of Saint-Lune")
	build_back()
	await prog.call(.32, "Growing the Hollow Wood")
	build_village()
	await prog.call(.42, "Lighting the windows")
	build_houses()
	await prog.call(.48, "Setting the table at the inn")
	build_wood()
	await prog.call(.56, "Growing the thorns")
	build_chapel()
	await prog.call(.62, "Hanging the bells")
	build_crypt()
	attic = Attic.new()
	attic.w = self
	add_child(attic)
	attic.build()
	deep = Deep.new()
	deep.w = self
	add_child(deep)
	deep.build()
	cist = Cistern.new()
	cist.w = self
	cist.build()
	dread = Dread.new()
	dread.w = self
	add_child(dread)
	dread.build()
	seek = Seek.new()
	seek.w = self
	add_child(seek)
	seek.build()
	road = Road.new()
	road.w = self
	add_child(road)
	road.build()
	race = Race.new()
	race.w = self
	add_child(race)
	race.build()
	march = March.new()
	march.w = self
	add_child(march)
	flame = Flame.new()
	flame.w = self
	add_child(flame)
	keep = Keep.new()
	keep.w = self
	add_child(keep)
	keep.build()
	add_child(cist)
	await prog.call(.70, "Opening the crypt")
	build_lake()
	march.build()
	flame.build()
	build_horror()
	doorsteps()
	cast_shadows()
	air.bake()
	safe_ground()
	await prog.call(.78, "Freezing the lake")
	build_grass()
	await prog.call(.84, "Sowing the grass")
	build_front()
	cam = Camera2D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	add_child(cam)
	cam.make_current()
	follow = Node2D.new()
	follow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(follow)
	for k in [["fire",Vector2(0,-60),8],["leaf",Vector2(300,-760),9],["dust",Vector2(0,-240),9],["snow",Vector2(500,-820),12],["bokeh",Vector2(0,-120),45]]:
		var p := FX.gparts(k[0])
		p.position = k[1]
		p.z_index = k[2]
		p.local_coords = false
		p.emitting = false
		follow.add_child(p)
		pfx[k[0]] = p
	pl = Player.new()
	pl.w = self
	pl.position = CP.get(G.d.cp, CP.start)
	add_child(pl)
	add_child(Pickups.new(self))
	build_hunt()
	apply_state()
	await prog.call(.88, "Lighting your lantern")
	rooms.sort_()
	snap_cam()
	zone = ""
	set_zone(zone_at(pl.position.x), true)
# ------------------------------------------------------------------ hunting ground
func build_hunt() -> void:
	gaze = Hunt.Gaze.new()
	gaze.w = self
	add_child(gaze)
	for q in [3830,4120,4700,6030,6250,7090,7520,7900,20930,22520,23330]:
		var tp = Hunt.Trap.new()
		tp.w = self
		tp.position = Vector2(q,gy(q))
		add_child(tp)
		traps.append(tp)
	for q in [21240,22700,23050,23640]:
		falling(q,0.0,"rocks_a",.42,640)
	# someone is always at the window
	for q in [[1010,"house_a",Vector2(132,-219),"watchman"],[1760,"house_b",Vector2(-240,-220),"corbeau"],[2690,"house_c",Vector2(-80,-217),"weeper"]]:
		var sh := Hunt.Shape.new()
		sh.w = self
		sh.sheet = q[3]
		sh.position = Vector2(q[0],gy(q[0])-14+yard_y(-14))+q[2]
		add_child(sh)
		par.append([sh,sh.position.x,yard_par(-14)])
	if not G.flag("siege_clearing"):
		ghost(4980,"elodie",620)
	enemy(31250,30760,31840,"listener").place_on(-470.0)
	enemy(7650,6960,8150,"listener")
	trig("hum0",230,420,func(): Snd.play("hum",-9),func(): return not G.has("key"))
	trig("hum1",4800,4960,func(): Snd.play("hum",-6))
	trig("hum2",7000,7200,func(): Snd.play("hum",-7,.94))
	trig("knock",27420,27700,func(): knock(),func(): return pl.position.y < -200)
	trig("whisp",20560,20700,func(): Snd.play("whisper_0",-2))
	trig("hint_strike",560,760,func(): G.main.hud.hint("Swing the lantern. Strike as their eyes flare to throw them back.","strike"),func(): return G.flag("flare"))
	trig("siege_street",1360,1760,func(): siege("street",1090,1980,[["crawler"],["shade","crawler"],["shade","shade","crawler"]]),func(): return G.flag("inn_up") and not G.flag("siege_street") and fight == null)
	trig("siege_ossuary",21300,21700,func(): siege("ossuary",20520,21860,[["crawler","crawler"],["shade","crawler"]]),func(): return plate_on and not G.flag("siege_ossuary") and fight == null)
	trig("siege_clearing",4180,4480,func(): siege("clearing",4090,4890,[["crawler","crawler"],["shade","shade"],["crawler","shade","crawler"]]),func(): return not G.flag("siege_clearing") and fight == null)
	trig("siege_graves",7200,8060,func(): siege("graves",7120,8180,[["crawler","crawler","crawler"],["shade","listener"],["shade","shade","crawler"]] if not G.flag("salted") else [["crawler","shade"],["shade","listener"]]),func(): return G.flag("bells") and not G.flag("siege_graves") and not G.has("feather") and fight == null)
	trig("chand",27680,27860,func(): drop_chandelier(),func(): return G.flag("letter_done") and pl.position.y > -200)
func falling(x: float, y: float, t: String, sc: float, top: float) -> Hunt.Fall:
	var r = Hunt.Fall.new()
	r.w = self
	r.tex_ = t
	r.sc = sc
	r.top = top
	r.position = Vector2(x,y)
	add_child(r)
	falls.append(r)
	return r
func drop_chandelier() -> void:
	if Set3.here(self):
		Set3.here(self).part("chand",false)
	var r = falling(27760,0,"chandelier",1.0,300)
	r.again = false
	r.st = 1
	Snd.play("creak",3,1.4)
	FX.buzz(60,.8)
func ghost(x: float, sheet: String, reach: float) -> void:
	var g = Hunt.Ghost.new()
	g.w = self
	g.sheet = sheet
	g.reach = reach
	g.position = Vector2(x,gy(x)-6)
	add_child(g)
func knock() -> void:
	Snd.play("knock",2)
	FX.buzz(50,.6)
	await get_tree().create_timer(2.2).timeout
	if zone == "house":
		Snd.play("whisper_1",1)
		FX.fear = maxf(FX.fear,.6)
func siege(id: String, x0: float, x1: float, waves: Array, fin := Callable()) -> void:
	if fight != null:
		return
	var q = Hunt.Siege.new()
	q.w = self
	q.id = id
	q.x0 = x0
	q.x1 = x1
	q.waves = waves
	q.fin = fin
	add_child(q)
func noise(p: Vector2, r: float) -> void:
	## anything loud enough for the blind to hear
	for e in enemies:
		if is_instance_valid(e) and e.kind == "listener" and e.position.distance_to(p) < r:
			e.hear(p)
func alive_near(x: float, r: float) -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive and absf(e.position.x-x) < r and not (e.hang and not e.wake):
			n += 1
	return n
var last_atk := 0.0          # when somebody last raised an arm, and who
var last_by: Shade = null
func my_turn(me: Shade) -> bool:
	## two at once at the most, never in the same breath, and only one when she is almost out
	if last_by != me and FX.t-last_atk < (.55 if G.d.hp > 2 else .85) and FX.t >= last_atk:
		return false
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e != me and e.alive and e.st == "attack":
			n += 1
	return n < (2 if G.d.hp > 2 else 1)
var rip_cd := 6.0            # the next chance to throw a blow back in slow time
func strike(who: Player, c: Vector2, half: Vector2, dmg: int, fin: bool, mv := "one") -> bool:
	var got := false
	var m: Dictionary = Blade.of(mv)
	for e in enemies.duplicate():
		if not is_instance_valid(e) or not e.alive or e.hang or e.st in ["drop","grab"]:
			continue
		var b: Vector2 = e.position+Vector2(0,(-34 if e.kind == "crawler" else -84)-e.up)
		if absf(b.x-c.x) < half.x+(46 if e.kind == "crawler" else 30) and absf(b.y-c.y) < half.y+(24 if e.kind == "crawler" else 60):
			var dir := signf(e.position.x-who.position.x+.01)
			Blade.impact(self,b+Vector2(-dir*16.0,-10),Blade.MAT[e.kind],m.wt,dir,mv)
			e.struck(dmg,who.position,fin,mv)
			got = true
	if keeper and is_instance_valid(keeper) and absf(keeper.position.x-c.x) < half.x+120 and who.position.y > Keeper.GY-430.0 and keeper.struck(dmg,who.position,fin,mv):
		if mv == "plunge":
			who.slip(signf(who.position.x-keeper.position.x+.01))
		Blade.impact(self,Vector2(clampf(c.x,keeper.position.x-90,keeper.position.x+90),c.y-40),"stone",m.wt,who.face,mv)
		got = true
	if zone == "chapel":   # a bell is a bell, whatever hits it
		for i in bells.size():
			if absf(bells[i].x-c.x) < half.x+34.0 and absf(bells[i].y-215.0-c.y) < half.y+70.0 and absf(bells[i].v) < 2.0:
				ring(i,false)
				got = true
	for q in traps:
		if not q.shut and absf(q.position.x-c.x) < half.x and absf(q.position.y-who.position.y) < 60:
			q.snap(false)
	if road.strike(c,half,mv,float(m.wt)) or (zone == "crypt" and crypt.struck(c,half,mv)):
		got = true
	if deep.strike(c,half):
		Blade.impact(self,c,"flesh",m.wt,who.face,mv)
		got = true
	if got:
		who.light = minf(1.0,who.light+.07)
	return got
func quake(p: Vector2, r: float, dmg: int, who: Player) -> void:
	## everything with its feet on this ground is thrown off them
	if zone == "crypt":
		crypt.shaken(p,1.0)
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive and not e.hang and not e.st in ["drop","grab"] and e.up <= 0 and absf(e.position.x-p.x) < r and absf(e.position.y-p.y) < 70:
			e.struck(dmg,who.position,false,"quake")
func rearm() -> void:
	## after a death or a prayer the ground is dangerous again
	for q in traps:
		if q.shut:
			q.set_open(true)
	for q in falls:
		q.rearm()
	if crate and not plate_on:
		crate.position = Vector2(20800,-1)
		crate.velocity = Vector2.ZERO
	crypt.rearm()
	duet.reset()
	race.reset(true)
	march.reset()
	flame.reset()
	if fight != null:
		fight.close_()
	gaze.stop()
	cist.calm()
	still_t = 0
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
func stillness(dt: float) -> void:
	rip_cd = maxf(0.0,rip_cd-dt)
	## the ground learns the weight of anyone who stands on it too long
	var ok: bool = zone in ["wood","crypt","chapel","cistern"] and pl.ctl and not G.main.busy and fight == null and gaze.ph == 0 and near.is_empty() and pl.is_on_floor() and absf(pl.velocity.x) < 24 and pl.surf != "wood" and absf(gy(pl.position.x,pl.position.y)-pl.position.y) < 14
	if not ok:
		still_t = 0
		return
	var o := still_t
	still_t += dt
	if o < 8.0 and still_t >= 8.0:
		Snd.play("rockfall",-10,.6)
		FX.shake(.22)
		FX.buzz(90,.5)
	if still_t > 8.0 and randf() < dt*14:
		FX.burst("step",fxroot,pl.position+Vector2(randf_range(-46,46),0),6,3)
	if still_t > 9.7:
		still_t = 0
		hand(pl.position.x,pl.position.y)
func build_ground() -> void:
	# the street rolls: high at the barricade, sinks to the square, climbs to the wood gate
	ground("village", [Vector2(-420,-215),Vector2(-180,-196),Vector2(110,-126),Vector2(400,-34),Vector2(690,12),Vector2(1010,28),Vector2(1380,18),Vector2(1700,-8),Vector2(1990,-12),Vector2(2280,14),Vector2(2520,-18),Vector2(2800,-74),Vector2(3010,-84),Vector2(3190,-166),Vector2(3480,-178)], false, false, 1.0)
	ground("forest", [Vector2(3440,-178),Vector2(3700,-150),Vector2(3940,-60),Vector2(4180,-6),Vector2(4400,-52),Vector2(4640,-66),Vector2(4830,-36),Vector2(5000,0)], false, true)
	ground("forest", [Vector2(5900,-8),Vector2(6120,-70),Vector2(6330,-48),Vector2(6560,22),Vector2(6800,30),Vector2(7050,2),Vector2(7300,-34),Vector2(7600,-20),Vector2(7900,-46),Vector2(8180,-30),Vector2(8450,-62),Vector2(8700,-60)], true, false)
	ground("lake", [Vector2(8690,-560),Vector2(8980,-552),Vector2(9200,-590),Vector2(9420,-560),Vector2(9660,-508),Vector2(9960,-484)], true, false, .9)
	ground("crypt", [Vector2(19850,0),Vector2(20350,0),Vector2(20560,34),Vector2(20760,34),Vector2(20960,0),Vector2(22000,0)], false, true, 1.0, 1500.0, true)
	ground("crypt", [Vector2(22270,0),Vector2(24700,0)], true, false, 1.0, 1500.0, true)
	wall(-330,-1600,200)
	wall(8750,-520,60,110)
	wall(19900,-1400,200)
	wall(24640,-1400,100)
	# the cliff under the lake road: boulders stacked from the foot to the lip
	for q in [[8960,90,1.5,true],[8800,120,1.35,false],[8900,-70,1.35,false],[8770,-40,1.15,true],[8880,-210,1.25,true],[8765,-180,1.05,false],[8860,-340,1.1,false],[8775,-310,1.0,true],[8760,-430,.9,false],[9060,-190,1.3,false],[9080,10,1.5,true]]:
		prop("rocks_b", q[0]+20, q[1]+30, q[2], -1, q[3],0.0,1.15 if q[0] < 8850 else .7)
	cliff(5000,-1.0,418.0)
	cliff(5900,1.0,410.0)
	prop("rootsv", 8700, -545, .8, -1,false,0.0,1.15,true).material.set_shader_parameter("topf",.34)
	for e in [[5000,1],[5900,-1]]:
		prop("rootsv", e[0]-e[1]*110, 26, .62, -1, e[1]<0,0.0,1.15,true).material.set_shader_parameter("topf",.34)
		prop("rocks_a", e[0]-e[1]*120, 118, .75, -1, e[1]>0)
func build_back() -> void:
	var fc := Color(.10,.055,.075)
	lay_z = "out"
	var L := layer(.03,-90,.02)
	for i in range(-1,3):
		bgs(L,"mount",i*2040.0,150,1.0,{"fog":.66,"bright":.62,"fog_col":Color(.110,.150,.235)})
	L = layer(.07,-84,.04)
	for i in range(-1,3):
		bgs(L,"conif_b",i*2044.0-300,140,1.0,{"fog":.56,"bright":.55,"fog_col":Color(.098,.134,.206),"sway":.002})
	fogq(L,-3000,5200,240,620,.80,Color(.132,.175,.254),Color(.105,.135,.205),.6)
	L = layer(.13,-78,.08)
	for i in range(-1,4):
		bgs(L,"conif_a",i*2040.0-700,170,1.0,{"fog":.42,"bright":.52,"fog_col":Color(.080,.110,.170),"sway":.004})
	fogq(L,-3000,6000,300,680,.78,Color(.111,.147,.212),Color(.105,.135,.205),.8)
	# village roofs + houses in depth
	L = layer(.24,-72,.16)
	for i in range(0,2):
		bgs(L,"roofs",-900+i*2040.0,360,.95,{"fog":.34,"bright":.60,"fog_col":Color(.072,.098,.150)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var firs := ["fir_a","fir_b","fir_c","fir_a","tree_d","fir_b"]
	for i in 40:
		var x := -1600.0+i*150.0+rng.randf_range(-60,60)
		if x > -350 and x < 1300:
			continue
		bgs(L,firs[rng.randi()%6],x,265+rng.randf_range(0,30),rng.randf_range(.50,.78),{"fog":.58,"bright":.24,"fog_col":Color(.082,.109,.157),"sway":.008,"lod":.6}, rng.randf()<.5)
	fogq(L,-4000,5400,300,600,.80,Color(.090,.119,.173),Color(.105,.135,.205),1.0)
	L = layer(.42,-64,.30)
	var tr := ["tree_a","tree_b","fir_c","tree_c","tree_d","fir_a","tree_e","fir_b"]
	for i in 32:
		var x := -1500.0+i*175.0+rng.randf_range(-70,70)
		if x > -420 and x < 1760:
			continue
		if x > 4000:
			continue
		bgs(L,tr[rng.randi()%8],x,215+rng.randf_range(0,40),rng.randf_range(.72,1.02),{"fog":.42,"fog_low":.20,"bright":.30,"fog_col":Color(.063,.083,.121),"sway":.010,"rim":.5}, rng.randf()<.5)
	for h in [["house_b",-400,.82],["house_c",700,.86],["house_a",1060,.80],["house_b",1440,.84]]:
		var s := bgs(L,h[0],h[1],196,h[2],{"fog":.42,"fog_low":.22,"bright":.34,"fog_col":Color(.063,.083,.121),"rim":.4})
		var e := emis(h[0],s,.55,.10)
	shaft(L,300,-900,520,1250,.42,.55)
	shaft(L,1900,-900,640,1300,.40,.75)
	shaft(L,2700,-950,520,1300,.44,.65)
	shaft(L,-300,-900,620,1250,.40,.6)
	fogq(L,-5200,5200,260,480,.80,Color(.074,.098,.143),Color(.105,.135,.205),1.2)
	L = layer(.68,-54,.55)
	for i in 30:
		var x := -1300.0+i*255.0+rng.randf_range(-90,90)
		if x > -420 and x < 2620:
			continue
		if x > 6150:
			continue
		bgs(L,tr[rng.randi()%8],x,150+rng.randf_range(0,30),rng.randf_range(.92,1.2),{"fog":.22,"fog_low":.22,"bright":.36,"fog_col":Color(.046,.061,.089),"sway":.011,"rim":.95}, rng.randf()<.5)
		if i%2 == 0:
			bgs(L,["shrub","rocks_a","bush_a","log"][rng.randi()%4],x+150,72,rng.randf_range(.8,1.1),{"fog":.24,"bright":.30,"fog_col":Color(.046,.061,.089),"sway":.010})
	for x in [2550,3300,4100,5000]:
		shaft(L,x,-1000,560,1400,.42,.85)
	shaft(L,5300,-1000,620,1400,-.36,.8)
	fogq(L,-5600,6400,215,360,.80,Color(.065,.086,.124),Color(.105,.135,.205),1.5)
	# plane .80: the yards just behind the houses
	L = layer(.80,-40,.72)
	for q in [["fence",-260,.9],["lamppost",130,.86],["cart",330,.9],["grave_a",470,.9],["fence",620,1.0],["tree_c",1395,.86],["barrels",1470,.95],["fence",1560,1.0],["lamppost",2080,.88],["well",2150,.8],["tree_a",2380,.80],["fence",2440,1.0],["rocks_a",3010,.55],["tree_e",3080,.86],["fence",3170,1.0]]:
		var s := bgs(L,q[0],q[1]*.80,gy(q[1])*.72+34,q[2],{"fog":.24,"fog_low":.30,"bright":.40,"fog_col":Color(.055,.073,.106),"rim":.8,"sway":.008 if q[0].begins_with("tree") else 0.0},int(q[1])%3==0)
		if q[0] == "lamppost":
			emis("lamppost",s,.6,.2)
	for i in 14:
		var x := 3650.0+i*225.0+rng.randf_range(-60,60)
		if x < 4900 or x > 6000:
			bgs(L,["fir_a","tree_b","shrub","fern","fir_c","log"][i%6],x*.80,gy(x)*.72+30,rng.randf_range(.8,1.05),{"fog":.18,"fog_low":.30,"bright":.38,"fog_col":Color(.046,.061,.088),"rim":.9,"sway":.010},i%2==0)
	fogq(L,-700*.8,9400*.8,190,330,.85,Color(.069,.091,.132),Color(.105,.135,.205),1.7)
	# crypt backdrop
	lay_z = "crypt"
	L = layer(.55,-60,.5)
	for i in 5:
		bgs(L,"wallcrypt",11000.0*.0+19400*.55+i*1278.0,150,1.0,{"fog":.30,"bright":.62,"fog_col":Color(.016,.020,.032)}).position.y = -200
	for i in 7:
		bgs(L,"pillar",19500*.55+i*520.0,190,1.35,{"fog":.16,"bright":.62,"fog_col":Color(.014,.018,.030),"rim":.0})
	fogq(L,19000*.55-400,26000*.55,220,420,.5,Color(.05,.065,.095),Color(.050,.066,.095),.7)
	lay_z = ""
func mist(x0: float, x1: float, h: float, den: float, z: int, col := Color(.17,.21,.31), dy := 34.0) -> void:
	## low mist in overlapping sheets that follow the slope of the ground
	var x := x0
	while x < x1:
		var r := ColorRect.new()
		var y := maxf(gy(x),gy(minf(x1,x+900.0)))
		r.size = Vector2(1080,h)
		r.position = Vector2(x-90.0,y+dy-h)
		r.material = FX.mat("mist",{"density":den,"col":col})
		mists.append(r)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.light_mask = 0
		r.z_index = z
		add_child(r)
		x += 640.0
func ao(p: Vector2, sz: Vector2, dir: Vector2, a: float, z: int) -> void:
	var r := ColorRect.new()
	r.position = p
	r.size = sz
	r.material = FX.mat("grad",{"dir":dir,"col":Color(.0,.0,.012,a)})
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.light_mask = 0
	r.z_index = z
	add_child(r)
func mist_mid() -> void:
	for q in [[-420.0,3520.0,190.0,.62],[3520.0,4960.0,240.0,.80],[5930.0,8640.0,230.0,.76]]:
		mist(q[0],q[1],q[2],q[3],6)
		mist(q[0]-200.0,q[1]+200.0,q[2]*1.5,q[3]*.8,-3,Color(.13,.165,.25),-30.0)
	mist(20000,24600,170,.55,6,Color(.10,.13,.20))
	mist(34040,39600,190,.62,6,Color(.10,.14,.21))
	## the thin sheet of mist that lies between the houses and the street
	for q in [[-400,3500],[3500,5000],[5900,8700]]:
		fogq(self,q[0],q[1],gy((q[0]+q[1])/2.0)+40,300,.46,Color(.075,.099,.143),Color(.105,.135,.205),1.3,-12)
## how far up the picture the ground lies for things that stand behind the road (Land.yard)
func yard_y(z: int) -> float:
	return -[0.0,16.0,44.0,54.0,68.0,86.0,104.0,118.0][clampi(-11-z,0,7)]
func yard_par(z: int) -> float:
	## and how much of the way of the camera it goes along with, so that it keeps standing on its own piece of ground
	return .012+.105*clampf((-yard_y(z)-12.0)/150.0,0.0,1.0)
func gprop(n: String, x: float, dy := -6.0, sc := 1.0, z := -8, flip := false, sway := 0.0, gain := 1.15) -> Sprite2D:
	dy += yard_y(z)
	return prop(n,x,gy(x)+dy,sc,z,flip,sway,gain)
func build_village() -> void:
	# barricade at the west end
	gprop("cart",-190,-8,1.05,-5)
	gprop("fence",-300,-6,1.0,-4)
	gprop("rubble",-265,0,1.0,3)
	gprop("tree_e",-210,-20,.9,-16,false,.010)
	gprop("fence",70,-10,1.0,-8,true)
	gprop("tree_c",250,-14,.86,-15,true,.010)
	gprop("house_a",1010,-14,1.0,-14,false,0.0,1.45)
	emis("house_a",get_child(-1),1.75)
	lamp_light(1182,-200,330,.55,Color(1,.66,.36),false)
	gprop("house_b",1760,-16,1.0,-14,false,0.0,1.45)
	emis("house_b",get_child(-1),1.75)
	lamp_light(1564,-240,330,.5,Color(1,.66,.36),false)
	gprop("house_c",2690,6,1.0,-14,false,0.0,1.45)
	emis("house_c",get_child(-1),1.75)
	lamp_light(2651,-290,330,.5,Color(1,.66,.36),false)
	gprop("tree_a",2210,-20,.82,-16,false,.010)
	gprop("tree_e",3130,-18,.86,-16,true,.010)
	gprop("tree_d",520,-20,.72,-17,false,.010)
	gprop("arch_street",3330,-10,1.0,-9)
	gprop("well",2300,-4,.86,-6)
	gprop("barrels",1420,-6,1.0,-6)
	gprop("crate",1330,-4,.7,-6)
	gprop("shrub",330,4,.7,-7,false,.012)
	gprop("rocks_a",600,-8,.44,-9)
	gprop("cart",2060,-6,.9,-9,true)
	gprop("stairs_stone",3075,2,.95,-1)
	gprop("rubble",3210,0,.9,-5)
	for x in [390,1390,2130]:
		var s := gprop("lamppost",x,-8,1.0,-5)
		emis("lamppost",s,1.2,.2)
		lamp_light(x-14,gy(x)-355,520,.95)
	lamp("village",2470,gy(2470)-8)
	shrine("village",770)
	# balconies and planks: the high road between the two houses
	balcony("bal1",1128,-332)
	plat("p_wood",1480,-392,150)
	plat("p_wood",1850,-462,150,true)
	plat("p_branch",2190,-420,170)
	balcony("bal2",2590,-436)
	# scaffold legs and brackets: every plank of the high road is carried by something
	for q in [[1365,-380],[1595,-380],[1735,-450],[1965,-450]]:
		post(q[0],q[1],gy(q[0])-30,-6)
	for q in [[1365,1595,-200],[1735,1965,-250]]:
		beam_(q[0],q[2]-120,q[1],q[2]+90,-6)
	laundry(1225,1500,-560,3)
	laundry(2030,2470,-600,4)
	if not G.has("ribbon"):
		var r := Ribbon.new()
		r.position = Vector2(70,gy(70)-112)
		r.z_index = 3
		add_child(r)
		lk["ribbon"] = r
		inter("ribbon", Vector2(70,gy(70)), 95, "Take", func(): await pick(func(): r.queue_free(); G.give("ribbon"); await G.main.dlg.play("ribbon")), func(): return not G.has("ribbon"))
	npc("watchman","vautrin",2010,-1,"idle")
	npc("bastien","bastien",2560,-1,"idle")
	inter("vautrin", Vector2(2010,gy(2010)), 130, "Speak", func(): await talk("vautrin"))
	inter("bastien", Vector2(2560,gy(2560)), 105, "Speak", func(): await talk("bastien"))
	inter("well", Vector2(2300,gy(2300)), 90, "Look", func(): await read_note("well"))
	inter("home", Vector2(905,gy(905)), 80, "Enter", func(): await enter_home())
	inter("innd", Vector2(2765,gy(2765)), 80, "Enter", func(): G.set_flag("inn_seen"); await door_to(Vector2(31000,-2),1,"door_inn"))
	inter("b1", Vector2(1100,-332), 80, "Go in", func(): await door_to(Vector2(27150,-472),1),func(): return G.flag("home_in"))
	inter("b2", Vector2(2600,-436), 80, "Go in", func(): await door_to(Vector2(31850,-472),-1))
	gprop("gate",3500,8,1.0,-7)
	emis("gate",get_child(-1),1.0,.05)
	Land.village(self)
	gate_d = prop("gate_door",3500,gy(3490)-6,.98,-8,false,0.0,1.2,true)
	gate_b = wall(3500,-600,-140,40)
	inter("gate", Vector2(3440,gy(3440)), 80, "Try the gate", func(): await read_note("gate_locked"), func(): return not G.flag("gate"))
	inter("gate2", Vector2(3580,gy(3580)), 90, "Unbar", func(): await open_gate(), func(): return not G.flag("gate"))
func balcony(_id: String, x: float, y: float) -> void:
	var p := plat("balcony",x,y,158)
	p.still = true
func beam_(x0: float, y0: float, x1: float, y1: float, z: int) -> void:
	var l := Line2D.new()
	l.width = 11
	l.points = PackedVector2Array([Vector2(x0,y0),Vector2(x1,y1)])
	l.default_color = Color(.085,.080,.095)
	l.z_index = z
	l.material = FX.mat("env",{"use_nrm":0.0,"gain":1.0})
	add_child(l)
func laundry(x0: float, x1: float, y: float, n: int) -> void:
	## sheets on a line between the roofs, each a small cloth simulation
	var l := Line2D.new()
	l.width = 2.5
	l.default_color = Color(.05,.045,.05)
	l.z_index = -6
	for i in 15:
		var u := i/14.0
		l.add_point(Vector2(lerpf(x0,x1,u),y+sin(u*PI)*34))
	l.light_mask = 0
	add_child(l)
	for i in n:
		var u := (i+.6)/(n+.2)
		drape(lerpf(x0,x1,u)-38,y+sin(u*PI)*34,76+i*9,120+(i*37)%50,[Color(.62,.60,.64),Color(.50,.42,.42),Color(.40,.42,.52)][i%3],-6)
func drape(x: float, y: float, w: float, h: float, c: Color, z: int, par_: Node = null, col := true) -> Drape:
	var d := Drape.new()
	d.W = w
	d.H = h
	d.c = c
	d.position = Vector2(x,y)
	d.z_index = z
	d.wl = self
	d.hit = col
	(par_ if par_ else self).add_child(d)
	drapes.append(d)
	return d
func bare(x0: float, x1: float, up0: float, up1: float) -> void:
	## two storeys to walk on. What they look like is a matter of the 3D set
	ground("crypt",[Vector2(x0-60,0),Vector2(x1+60,0)],false,false,.8,1500.0,true)
	var fl := Plat.new()
	fl.position = Vector2((up0+up1)/2,-470)
	fl.hw = (up1-up0)/2
	fl.still = true
	add_child(fl)
	grounds.append({"pts":PackedVector2Array([Vector2(up0,-470),Vector2(up1,-470)]),"x0":up0,"x1":up1,"kind":"wood"})
	wall(x0+10,-1500,60,60)       # her whole figure stays inside the picture
	wall(x1+24,-1500,60,60)      # the stairs of the house begin close to it
var shadows: Array = []
func room_shadows(x0: float, x1: float) -> void:
	shadows.append(Vector2(x0,x1))
func cast_shadows() -> void:
	## every piece of furniture throws its own shadow on the wall, and it slides as the lantern passes
	for c in get_children():
		if not (c is Sprite2D and c.texture is CanvasTexture) or c.z_index < -12 or c.z_index > -4 or c.region_enabled:
			continue
		var inside := false
		for q in shadows:
			inside = inside or (c.position.x > q.x and c.position.x < q.y)
		if inside or (c.position.x > 19900 and c.position.x < 24700) or c.position.x > 34000:
			var w := WallShadow.new()
			w.src = c
			w.w = self
			add_child(w)
func steps(foot: float, top: float) -> void:
	## one-way flight: walk under it freely, climb it from its foot, hold down to drop
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var c := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	var a := Vector2(foot,0)
	var t := Vector2(top,-470)
	var d := t-a
	sh.size = Vector2(d.length()+6,14)
	c.shape = sh
	c.one_way_collision = true
	c.one_way_collision_margin = 12
	c.rotation = d.angle() if d.x > 0 else d.angle()+PI
	var up := Vector2(0,-1).rotated(c.rotation)
	c.position = (a+t)/2-up*7.0
	b.add_child(c)
	b.set_meta("thin",true)
	add_child(b)
	stair_doors(foot,top)
func stair_doors(foot: float, top: float) -> void:
	inter("up%d" % int(foot),Vector2((foot*2.0+top)/3.0,0),absf(foot-top)*.42,"Go up",func(): await take_stairs(foot,top,true),func(): return pl.position.y > -60)
	inter("dn%d" % int(foot),Vector2(top,-470),96,"Go down",func(): await take_stairs(foot,top,false),func(): return pl.position.y < -400)
func stairs_arrived(foot: float, top: float, up: bool) -> bool:
	var d := signf(top-foot)
	return pl.is_on_floor() and ((absf(pl.position.y+470.0) < 14.0 and (pl.position.x-top)*d >= 30.0) if up else (absf(pl.position.y) < 14.0 and (pl.position.x-foot)*d <= -20.0))
func stairs_landing(foot: float, top: float, up: bool) -> bool:
	# Only the two authored house/inn flights have these walkable endpoints.
	# The fallback is accepted only if the player's own collider fits AND
	# finds a floor just below it. Never place the body inside an obstacle.
	var d := signf(top-foot)
	var dest := Vector2(top+d*64.0,-474.0) if up else Vector2(foot-d*64.0,-4.0)
	if not landing_clear(dest):
		return false
	pl.place(dest)
	pl.face = d if up else -d
	return true
func landing_clear(dest: Vector2) -> bool:
	var xf := pl.global_transform
	xf.origin += dest-pl.position
	var col := KinematicCollision2D.new()
	if pl.test_move(xf,Vector2.ZERO,null,pl.safe_margin,true):
		return false
	if not pl.test_move(xf,Vector2.DOWN*12.0,col,pl.safe_margin,true) or col.get_normal().y > -.75:
		return false
	return true
func take_stairs(foot: float, top: float, up: bool) -> void:
	## she walks the same flight as before, but a blocked body cannot spend
	## nine seconds marching in place and give the player the wrong floor.
	if G.main.busy or not pl.ctl or pl.st != "move" or pl.root > 0:
		return
	lock()
	pl.clear_motion_requests()
	var d := signf(top-foot)
	var t := 0.0
	if up:
		while absf(pl.position.x-(foot-d*26.0)) > 14.0 and t < 4.0 and G.main.busy and pl.st == "move":
			pl.auto_x = signf(foot-d*26.0-pl.position.x)*.55
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
	t = 0.0
	var stuck := 0.0
	var last := pl.position
	while not stairs_arrived(foot,top,up) and t < 9.0 and stuck < .9 and G.main.busy and pl.st == "move":
		pl.auto_x = d*.75 if up else -d*.75
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		stuck = stuck+dt if pl.position.distance_to(last) < 1.0 else 0.0
		last = pl.position
	pl.auto_x = 0.0
	if G.main.busy and pl.st == "move" and not stairs_arrived(foot,top,up):
		if not stairs_landing(foot,top,up):
			G.main.hud.hint("The stairs are blocked. Try again from the landing.","")
	# A dying player must stay locked. If the stair motion was interrupted
	# by a transient animation, return control rather than locking forever.
	if G.main.busy and pl.st != "dead" and G.main.world == self:
		lock(false)
func build_houses() -> void:
	# ---------------- Maison Aubert. What there is to see is a model (Set3); here is what can be touched, and the light that falls on people
	var U := -470.0
	var H := Set3.put(self,"house",27000.0)
	H.rail = Vector4(28850,28400,0,-470)
	bare(27000,29000,27000,28400)
	steps(28850,28400)
	H.light(27760,-295,520,.95,-1.6)
	H.light(27775,-130,300,.55,-1.7)
	H.light(28040,-45,430,1.25,-3.1,Color(1,.42,.16),false)
	H.light(28325,U-118,330,.9,-2.65)
	H.fire(28040,0,126,122,-3.05)
	H.cold_shaft(27400,-335,110,-3.4,.8)
	H.cold_shaft(27740,U-310,100,-3.4,.55)
	lk["door_glow"] = FX.glow(Color(.6,.75,1,0),200)
	lk.door_glow.position = Vector2(28290,-142)
	lk.door_glow.z_index = -6
	add_child(lk.door_glow)
	H.pin(lk.door_glow)
	H.pin(Candles.at(self,27325,U-211,3,1,.34,-7),-3.2)
	H.web(27000,-440,200,1.0)
	H.web(29000,-440,180,-1.0)
	H.web(27000,-906,230,1.0)
	H.web(29000,-906,200,-1.0)
	H.guest(28690,-520,"elodie")
	inter("home_out", Vector2(27110,0), 80, "Leave", func(): await door_to(Vector2(905,gy(905)-2),1))
	inter("bal_out", Vector2(27110,U), 80, "Balcony", func(): await door_to(Vector2(1120,-334),1))
	inter("hearth", Vector2(28040,0), 90, "Kneel", func(): await kneel("house"))
	shr["house"] = 28040.0
	inter("p1", Vector2(27880,0), 62, "Look", func(): await painting(1))
	inter("p2", Vector2(27560,U), 80, "Look", func(): await painting(2))
	inter("bed", Vector2(28040,U), 85, "Look", func(): await read_note("bed"))
	inter("desk", Vector2(28310,U), 80, "Read", func(): await desk())
	inter("cellar", Vector2(28290,0), 85, "Examine", func(): await mill_door())
	inter("clock", Vector2(27590,0), 60, "Look", func(): await read_note("clock"))
	# ---------------- L'Auberge du Croissant
	var N := Set3.put(self,"inn",30000.0)
	N.rail = Vector4(30150,30600,0,-470)
	bare(30000,32000,30600,32000)
	steps(30150,30600)
	N.light(31330,-45,380,.9,-3.1,Color(1,.38,.15),false)
	N.light(31640,-122,360,.75,-1.75)
	N.light(30760,-122,360,.75,-1.75)
	N.light(31220,-305,440,.7,-1.6)
	N.light(31305,U-232,300,.5,-3.2)
	N.fire(31330,0,116,112,-3.05)
	N.cold_shaft(31545,-320,100,-3.4,.6)
	N.cold_shaft(31720,U-300,100,-3.4,.5)
	N.web(30000,-906,230,1.0)
	N.web(32000,-906,210,-1.0)
	N.web(32000,-440,190,-1.0)
	N.guest(30320,-520,"watchman")
	for q in [["watchman",31545,1],["corbeau",31735,-1],["bastien",30668,1],["watchman",30862,-1]]:
		var a := Actor.new(q[0],1.04)
		a.position = Vector2(q[1],-2)
		a.face = q[2]
		a.z_index = -4
		add_child(a)
		a.play("idle",0.001)
		watchers.append(a)
		N.pin(a,-1.0)
	inter("inn_out", Vector2(31000,0), 80, "Leave", func(): await door_to(Vector2(2765,gy(2765)-2),1))
	inter("patrons", Vector2(31640,0), 80, "Speak", func(): await read_note("patrons"))
	inter("p3", Vector2(31560,U), 80, "Look", func(): await painting(3))
	inter("inn_bal", Vector2(31880,U), 80, "Balcony", func(): await door_to(Vector2(2590,-438),-1))
	inter("sheet", Vector2(31080,U), 80, "Look", func(): await sheet())
	prop("corpse_sheet",31080,U-54,.9,-8,false,0.0,1.75)
	bed_sheet = get_child(-1)
	N.pin(bed_sheet,-1.75)
	fogq(self,26900,29100,70,190,.45,Color(.06,.06,.085),Color(.058,.076,.111),.6,6)
	fogq(self,29900,32100,70,190,.45,Color(.050,.066,.095),Color(.062,.082,.119),.6,6)
var watchers: Array = []
var bed_sheet: Sprite2D
var shr := {}
func build_chapel() -> void:
	gprop("chapel",8290,-12,.94,-15,false,0.0,1.4)
	emis("chapel",get_child(-1),.62,.06)
	lamp_light(8290,-680,700,.6,Color(.55,.72,1.0),false,true)
	lamp_light(8290,-150,360,.7,Color(.55,.72,1.0),false,true)
	Land.graves(self)
	gprop("statue",8010,-8,.95,-8)
	gprop("statue",8560,-8,.9,-8,true)
	gprop("tree_b",7180,-16,.86,-16,false,.009)
	gprop("tree_e",7640,-18,.8,-17,true,.009)
	gprop("fir_a",6900,-16,.85,-18,false,.009)
	shrine("chapel",6790)
	Land.chapel(self)
	lamp("chapel",6660,gy(6660)-8)
	var by := [0.0,-165.0,-325.0,-165.0,0.0]
	var ph := [1,2,3,4,6]
	for i in 5:
		var x := 6980.0+i*225.0
		var y0 = gy(x)+by[i]
		if by[i] < 0:
			plat("p_stone_s" if i != 2 else "p_stone",x,y0,92.0 if i != 2 else 150.0)
			for dx in ([0.0] if i != 2 else [-82.0,82.0]):
				column(x+dx,y0+18,.72,-7,2.3)
				# rubble banked against each foot, so the eye reads the weight going into the ground
				prop("rocks_a",x+dx-34,gy(x)-2,.40,-5,int(dx) > 0,0.0,1.7)
				prop("rocks_b",x+dx+30,gy(x)+8,.24,-5,i == 1,0.0,1.7)
			if i != 2:
				# the low slabs lie on a cairn of boulders
				prop("rocks_b",x-14,gy(x)+26,.60,-4,i == 1,0.0,1.9)
				prop("rocks_a",x+26,gy(x)+10,.56,-4,i == 3,0.0,1.9)
		var f := prop("bellframe",x,y0-6,.80,-6)
		var piv := Node2D.new()
		piv.position = Vector2(x,y0-262)
		piv.z_index = -5
		add_child(piv)
		prop("bell",0,92,.88,0,false,0.0,1.4,true,piv)
		var g := Glyph.new()
		g.phase = ph[i]
		g.position = Vector2(x,y0-302)
		g.r = 14
		g.z_index = -4
		add_child(g)
		bells.append({"n":piv,"v":0.0,"g":g,"x":x,"y":y0})
		f.z_index = -6
		var ii := i
		inter("bell%d" % i, Vector2(x,y0), 92, "Ring", func(): await ring(ii))
	duet = Duet.new()
	duet.w = self
	add_child(duet)
	duet.build()
	veil = FX.glow(Color(.5,.7,1.0,.8), 400, "smoke")
	veil.position = Vector2(8290,gy(8290)-140)
	veil.z_index = 6
	add_child(veil)
	gprop("altar",8290,2,.86,-5)
	emis("altar",get_child(-1),1.0)
	lamp_light(8290,gy(8290)-200,340,.8)
	inter("altar", Vector2(8290,gy(8290)), 130, "Take", func(): await feather(), func(): return G.flag("bells") and not G.has("feather"))
	inter("altar0", Vector2(8290,gy(8290)), 130, "Look", func(): await Pz.note(self,"veil"), func(): return not G.flag("bells"))
	inter("name", Vector2(8010,gy(8010)), 80, "Read", func(): await read_note("statue"))
	inter("cliff", Vector2(8620,-60), 80, "Look", func(): await read_note("cliff"), func(): return not G.has("feather"))
	if OS.has_feature("mobile"):
		# The five-hundred-unit cliff remains traversable by double jump, but
		# touch players can also use the authored rock face after returning.
		inter("cliff_climb",Vector2(8620,gy(8620)),118,"Climb",func(): await climb_lake_cliff(),func(): return can_climb_lake_cliff(true))
func can_climb_lake_cliff(mobile: bool) -> bool:
	return mobile and is_instance_valid(pl) and G.has("feather") and G.flag("castle_done") and fight == null and pl.ctl and pl.st == "move" and pl.position.x >= 8502.0 and pl.position.x <= 8700.0 and absf(pl.position.y-gy(pl.position.x,pl.position.y)) < 24.0 and pl.position.y > -180.0
func lake_cliff_landing() -> Vector2:
	# Above the wall at x8750 and before the lake shrine. The lower road
	# overlaps the upper road horizontally, so select the upper elevation.
	var x := 8870.0
	return Vector2(x,gy(x,-560.0)-4.0)
func climb_lake_cliff() -> void:
	if not can_climb_lake_cliff(OS.has_feature("mobile")) or G.main.busy or not pl.is_on_floor():
		return
	var dest := lake_cliff_landing()
	if not landing_clear(dest):
		G.main.hud.hint("Hold jump, then jump again near the cliff.","jump")
		return
	lock()
	pl.clear_motion_requests()
	pl.act.play("climb",24,false)
	await get_tree().create_timer(.2).timeout
	await G.main.wipe(func(): pl.place(dest); pl.face = 1.0; look = 110.0; snap_cam())
	if pl.st != "dead":
		lock(false)
		G.save()
func build_wood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var T := ["tree_a","tree_b","tree_c","tree_d","tree_e","fir_a","fir_b","fir_c"]
	var x := 3720.0
	while x < 6700:
		if (x < 4960 or x > 5960):
			gprop(T[rng.randi()%8],x,-14-rng.randf()*10,rng.randf_range(.74,1.0),-15-rng.randi()%4,rng.randf()<.5,.011,1.0)
		x += rng.randf_range(140,220)
	for i in 30:
		var px := rng.randf_range(3650,6750)
		if px > 4930 and px < 5980:
			continue
		gprop(["fern","shrub","rocks_a","fern","stump","log","fern","bush_a"][rng.randi()%8],px,-6,rng.randf_range(.6,.95),-9,rng.randf()<.5,.014 if i%2==0 else .006,1.0)
	gprop("stump",3930,0,1.6,-5)
	shrine("wood",3660)
	lamp("wood",4780,gy(4780)-8)
	for q in [[5235,46],[5625,-22]]:
		var f := Flower.new()
		f.position = Vector2(q[0],q[1])
		f.w = self
		add_child(f)
		flowers.append(f)
		var st := Line2D.new()
		for k in 14:
			st.add_point(Vector2(q[0]+sin(k*.55)*k*2.6,q[1]+92+k*52.0))
		st.width = 13
		st.width_curve = FX.curve([Vector2(0,.7),Vector2(1,2.2)])
		st.default_color = Color(.055,.13,.12)
		st.z_index = -2
		st.joint_mode = Line2D.LINE_JOINT_ROUND
		st.material = FX.mat("env",{"use_nrm":0.0,"gain":1.1})
		add_child(st)
	fogq(self,4900,6000,560,620,1.0,Color(.054,.071,.103),Color(.105,.135,.205),1.4,-1)
	enemy(6350,6110,6620)
	enemy(6180,6110,6620,"crawler",true)
	gprop("tent",6560,-8,.9,-9)
	emis("tent",get_child(-1),.62,.25)
	lamp_light(6560,gy(6560)-110,380,.8,Color(1,.5,.25),false)
	npc("corbeau","corbeau",6450,1,"idle")
	inter("corbeau", Vector2(6450,gy(6450)), 110, "Speak", func(): await talk("corbeau"))
	Land.wood(self)
	shaft(self,4250,-1050,460,1300,.42,.55,-4)
	shaft(self,6250,-1050,520,1300,.40,.6,-4)
	shaft(self,7050,-1200,420,1300,.42,.55,6)
	shaft(self,8000,-1050,520,1300,.40,.5,-4)
func build_crypt() -> void:
	# what it looks like is a model (Set3): an arcade of vaults with the dead of Saint-Lune in them
	var V := Set3.put(self,"crypt",19800.0,5000.0)
	V.wall_z = -5.35
	V.gates = [["gate1",func(): return crypt_gate.position.y],["gate2",func(): return lk.cgate2.position.y]]
	for q in [[20120,-1.0,.5],[21680,-3.4,.75],[22700,-2.7,.65],[24170,-.5,.5],[24420,-3.2,.65],[20940,-1.5,.45],[23660,-3.2,.35]]:
		V.light(q[0],-45,330,q[2],q[1],Color(1,.56,.24))
	V.cold_shaft(20110,-430,210,-4.2,.7)
	V.cold_shaft(23290,-540,240,-2.7,1.0)
	lamp_light(20110,-330,560,.55,Color(.55,.70,1.0),false)
	lamp_light(23290,-300,620,.9,Color(.55,.70,1.0),false)
	for q in [[20516,-286,150,1.0],[21414,-286,140,1.0],[22436,-286,150,1.0],[23604,-286,140,1.0]]:
		V.web(q[0],q[1],q[2],q[3],-1.05)
	shrine("crypt",20350)
	lamp("crypt",22860,-4)
	enemy(21100,20480,21690,"crawler",true)
	crypt = Crypt.new()
	crypt.w = self
	add_child(crypt)
	crypt.her = enemy(23350,22420,23960,"weeper")
	crypt.her.undying = true
	crate = Crate.new()
	crate.position = Vector2(20800,-1)
	crate.w = self
	add_child(crate)
	var pr := prop("p_brick",21660,-7,.50,-1)     # a worn slab that stands a finger's breadth above the others
	pr.scale.y *= .30
	lk["plate"] = pr
	crypt_gate = Node2D.new()
	crypt_gate.position = Vector2(21900,0)
	crypt_gate.z_index = -4
	add_child(crypt_gate)
	crypt_gate_b = wall(21900,-1400,30,36)
	fogq(self,21900,22400,420,460,1.0,Color(.05,.06,.09),Color(.044,.059,.085),1.0,-1)
	# moonbeam and mirrors
	plat("p_brick",23130,-345,150)
	column(23060,-323,0.72,-8,1.35,5.0)
	column(23200,-323,0.72,-8,1.35,5.0)
	plat("p_brick",23510,-300,150)
	column(23440,-278,0.72,-8,1.35,5.0)
	column(23580,-278,0.72,-8,1.35,5.0)
	plat("p_brick",23900,-345,150)
	column(23830,-323,0.72,-8,1.35,5.0)
	column(23970,-323,0.72,-8,1.35,5.0)
	plat("p_stone_s",22820,-190,88)
	column(22820,-168,0.62,-8,1.35,5.0)
	var init := [3,3,0,2]
	var pos := [Vector2(22600,-112),Vector2(23260,-112),Vector2(23260,-470),Vector2(23800,-470)]
	for i in 4:
		prop("mirror_base",pos[i].x,pos[i].y+(118 if pos[i].y > -200 else 122),1.0,-1,false,0.0,1.9)
		var m := prop("mirror",pos[i].x,pos[i].y,.80,0,false,0.0,1.7,true)
		m.offset = -Vector2(meta("mirror").w,meta("mirror").h)*.5
		mirrors.append({"s":m,"k":init[i],"p":pos[i],"a":init[i]*45.0})
		m.rotation_degrees = init[i]*45.0+90.0
		var ii := i
		if i == 1:   # nobody stands here: she left (Crypt)
			m.visible = false
			continue
		inter("mir%d" % i, Vector2(pos[i].x-20*(1 if i>1 else 0),0 if pos[i].y > -200 else -345), 100, "Turn", func(): turn_mirror(ii), func(): return not G.flag("beam"))
	var eg := FX.glow(Color(.55,.75,1,.35),120)
	eg.position = Vector2(23800,-96)
	eg.z_index = 5
	add_child(eg)
	var ey := Glyph.new()
	ey.phase = 4
	ey.r = 30
	ey.position = Vector2(23800,-96)
	ey.z_index = 5
	add_child(ey)
	eye = {"g":eg,"y":ey}
	prop("mirror_base",23800,6,1.0,-1,false,0.0,1.9)
	beam_nodes = []
	for i in 7:
		var b := Beam.new()
		b.z_index = 4
		b.visible = false
		add_child(b)
		beam_nodes.append(b)
	lk["cgate2"] = Node2D.new()
	lk.cgate2.position = Vector2(24060,0)
	lk.cgate2.z_index = -4
	add_child(lk.cgate2)
	lk["cgate2b"] = wall(24060,-1400,30,36)
	prop("altar",24290,2,.86,-6)
	emis("altar",get_child(-1),1.0)
	lamp_light(24290,-200,420,.9,Color(1,.62,.32),false,true)
	inter("brooch", Vector2(24290,0), 120, "Take", func(): await brooch(), func(): return G.flag("beam") and not G.has("brooch"))
	inter("lift", Vector2(24470,0), 110, "Go down", func(): await go_cistern(), func(): return G.has("brooch"))
	crypt.build()
	redraw_beam()
func rng_(i: int, a: float, b: float) -> float:
	return lerpf(a,b,fposmod(sin(i*12.9898)*43758.5453,1.0))
func build_lake() -> void:
	shrine("lake",8990)
	Land.lake(self)
	for q in [["fir_a",8900,.8],["tree_c",9180,.85],["tree_a",9480,.8],["fir_c",9700,.7]]:
		prop(q[0],q[1],gy(q[1])-14+yard_y(-16),q[2],-16,false,.010,.95)
	prop("rocks_b",9760,-470,.9,-8)
	prop("boat",9560,gy(9560)-4,1.0,-6)
	prop("pier",10060,-486,1.0,-6)
	# the ice, broken by black water
	var seg := [[9900.0,10900.0],[11120.0,11620.0],[11860.0,12280.0],[12520.0,16400.0]]
	for s in seg:
		var L: Array = []
		var x: float = s[0]
		while x < s[1]-1.0:
			L.append(Vector2(x,-480))
			x += 160.0
		L.append(Vector2(s[1],-480))
		ground("lake",L,s[0] > 9950,s[1] < 16300,1.0)
		for e in [[s[0],1.0],[s[1],-1.0]]:
			if e[0] > 9950 and e[0] < 16300:
				cliff(e[0],e[1])
	for i in seg.size()-1:
		chasm(seg[i][1],seg[i+1][0])
	var wt := ColorRect.new()
	wt.position = Vector2(9800,-455)
	wt.size = Vector2(7000,1800)
	wt.color = Color(.016,.024,.042)
	wt.z_index = -4
	wt.light_mask = 0
	wt.material = CanvasItemMaterial.new()
	wt.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(wt)
	Land.ice(self)
	fogq(self,9150,16800,-330,420,.75,Color(.078,.092,.142),Color(.15,.080,.115),2.2,-7)
	fogq(self,9150,16800,-250,300,.5,Color(.078,.090,.135),Color(.14,.076,.108),2.6,11)
	for x in [9400,10600,11700,12900,14000,15100]:
		shaft(self,x,-1650,640,1500,.24,.55,-9)
	wall(16200,-1600,0)
	# The ending still reveals Margaux's scarf and name, but uses an in-world
	# moon memorial rather than a religious statue. No collision or trigger changes.
	var memorial := prop("stone_1",15560,-492,1.25,-5)
	lk["cross"] = memorial
	var scarf := Polygon2D.new()
	scarf.polygon = PackedVector2Array([Vector2(-126,-420),Vector2(110,-399),Vector2(112,-369),Vector2(-121,-388)])
	scarf.color = Color(.49,.055,.083)
	scarf.z_index = 1
	memorial.add_child(scarf)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(76,-400),Vector2(110,-392),Vector2(123,-208),Vector2(76,-233)])
	tail.color = Color(.38,.042,.067)
	tail.z_index = 1
	memorial.add_child(tail)
	keeper = Keeper.new()
	keeper.w = self
	keeper.position = Vector2(9700,-480)
	keeper.visible = false
	add_child(keeper)
	trig("chase",10330,10700,func(): await start_chase(),func(): return not G.flag("chased"))
	trig("arena",13250,13600,func(): await start_boss(),func(): return G.flag("chased") and not G.flag("boss"))
	trig("end",15380,15700,func(): await ending(),func(): return G.flag("boss"))
func cliff(x: float, d: float, dy := 0.0) -> void:
	## the broken edge of solid ground: boulders wedged into it, all the way down
	for i in 9:
		var sc: float = [.26,.34,.30,.38,.34,.42,.38,.44,.46][i]
		var s := prop("rocks_b",x+d*(sc*250.0-16.0+18.0*(i%2)),dy-408.0+i*66.0,sc,-1,(i%2 == 0) == (d > 0),0.0,1.15-.09*i)
		if dy == 0.0:      # out on the lake every stone has a skin of ice
			s.modulate = Color(.66,.82,1.12)
	prop("rocks_a",x+d*66.0,dy-452,.24,-1,d > 0,0.0,1.4)
func chasm(x0: float, x1: float) -> void:
	## what you see when you look down: the far wall of the rift, wet rock going down into mist
	var c := (x0+x1)*.5
	for i in 4:
		for k in [-1.0,1.0]:
			prop("rocks_b",c+k*(70.0+30.0*(i%2)),-20.0+i*150.0,1.1,-4,k > 0,0.0,.50-.09*i)
	fogq(self,x0-160.0,x1+160.0,90,420,1.0,Color(.060,.085,.135),Color(.13,.17,.25),1.6,-3)
	fogq(self,x0-220.0,x1+220.0,40,250,.9,Color(.050,.072,.115),Color(.12,.15,.23),2.2,3)
func build_grass() -> void:
	for r in [[3500,4980,21.0,.2],[5930,8690,21.0,.24]]:
		grass(r[0],r[1],r[2]*2.2,26,78,-1,-30,int(r[0]),r[3],.8)
		grass(r[0],r[1],r[2]*1.8,30,96,4,-10,int(r[0])+1,r[3],1.0)
		sod(r[0]-40.0,minf(r[1]+30.0,8686.0),13,9)
		Land.turf(self,r[0],r[1],int(r[0])+3)
		grass(r[0],r[1],r[2]*2.0,34,100,10,13,int(r[0])+2,r[3],.80)
	grass(-320,3440,20.0,20,52,-1,-50,77,.40,1.25,26)
	grass(-320,3440,7.0,16,34,4,-6,78,.35,1.35,22)
	grass(-320,420,34.0,26,80,4,-8,79,.35,1.0,18)
	grass(8740,9900,26.0,20,54,-1,-26,90,.8,1.1,22)
	grass(8740,9900,18.0,18,42,4,-6,91,.8,1.2,20)
func fg(L: Node2D, f: float, n: String, wx: float, y: float, sc: float, flip := false, sway := .014, lod := 1.6, br := .05, solid := true) -> Sprite2D:
	## a real object between the camera and the street; it dims when it would hide Margaux
	var s := bgs(L,n,wx*f,y,sc,{"fog":.34,"fog_col":Color(.021,.028,.041),"bright":br*1.5,"lod":lod,"sway":sway,"rim":.16,"blur":3.0+lod*2.2},flip)
	fgs.append({"s":s,"x":wx*f,"f":f,"L":L,"w":float(meta(n).w)/float(meta(n).ppm)*50.0*sc,"o":float(meta(n).ox)/maxf(1.0,float(meta(n).w)),"solid":solid,"a":1.0})
	return s
## Banks: strips of real earth nearer to the lens than the street. Whatever grows in front of Margaux grows out of them.
var banks := {}
var hangs: Array = []
func bank(L: Node2D, f: float, x0: float, x1: float, off: float, fy: float, tex_: String, dark: float, soft: float) -> void:
	var V := PackedVector3Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var x := x0
	var n := 0
	while x <= x1:
		var y := bank_y(x,off,fy)
		var e := clampf(minf(x-x0,x1-x)/160.0,0,1)
		for r in [[-46.0,.03,1.0],[0.0,.16,1.0],[70.0,.30,.80],[260.0,.62,.34],[620.0,.98,0.0],[1500.0,.99,0.0]]:
			V.append(Vector3(x*f,y+r[0]+(1.0-e)*150.0,0))
			U.append(Vector2(x*f/1100.0,r[1]))
			C.append(Color(r[2],0,0,smoothstep(0,.5,e)))
		n += 1
		x += 44.0
	for i in n-1:
		for j in 5:
			var a := i*6+j
			I.append_array([a,a+6,a+1,a+6,a+7,a+1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mi := MeshInstance2D.new()
	mi.mesh = me
	mi.light_mask = 0
	mi.material = FX.mat("bank",{"tex":FX.tex(tex_),"nrm":FX.tex(tex_+"_n"),"dark":dark,"soft":soft})
	L.add_child(mi)
func bank_y(x: float, off: float, fy: float) -> float:
	return gy(x)*fy+off+sin(x*.0061)*16.0+sin(x*.0173+1.3)*7.0+sin(x*.0023+2.0)*20.0
func hang(s: Node2D, L, y: float) -> void:
	## things that hang from above are carried by the top of the picture, so their cut end can never come into view
	hangs.append([s,L,y])
func build_front() -> void:
	mist_mid()
	var L := layer(1.22,34,1.10)
	var M := layer(1.42,40,1.22)
	var N := layer(1.10,31,1.06)
	var rg := RandomNumberGenerator.new()
	rg.seed = 40
	# plane 1.10: the near verge, with weeds, stones and old graves standing in it
	for i in 62:
		var x := -380.0+i*150.0+rg.randf_range(-60,60)
		if x < 4850 or x > 6060:
			var n: String = ["fern","rocks_a","shrub","stump","fern","bush_a","rubble"][rg.randi()%(7 if x < 3500 else 6)]
			var sc: float = rg.randf_range(.55,.85)*{"rocks_a":.42,"stump":.60,"rubble":.62}.get(n,1.0)
			root(N,1.10,n,x,bank_y(x,Land.NB,1.06),sc,{"fog":.05,"fog_col":Color(.040,.048,.072),"bright":.38,"lod":.3,"rim":.35,"tint":Vector3(.84,.90,1.06),"sway":.014 if n in ["fern","shrub","bush_a"] else 0.0},rg.randf()<.5)
	for q in [[-900.0,3520.0,"g_forest"],[3440.0,4930.0,"g_forest"],[5990.0,8600.0,"g_forest"]]:
		bank(N,1.10,q[0],q[1],Land.NB,1.06,q[2],.34,1.0)
	Land.front(self,N,L)
	# plane 1.22: fence, barrels, a cart left where it broke
	for q in [["fg_fence",-60,1.15],["fg_fence",1080,1.15],["barrels",1960,1.3],["grave_a",560,1.3],["fg_fence",2360,1.15],["cart",3080,1.25],["rubble",2700,1.3]]:
		var s := fg(L,1.22,q[0],q[1],bank_y(q[1],292,1.10)+seat(q[0],q[2]),q[2],int(q[1])%2==0,0.0)
	for q in [3700,4100,4420,4760,6180,6520,6900,7300,7960,8420]:
		var n: String = ["shrub","fern","bush_a","log","fern"][(q/20)%5]
		fg(L,1.22,n,q,bank_y(q,292,1.10)+seat(n,1.35),1.35,q%40==0,.016)
	for q in [[-900.0,3520.0,"g_forest"],[3440.0,4900.0,"g_forest"],[6020.0,8600.0,"g_forest"]]:
		bank(L,1.22,q[0],q[1],292,1.10,q[2],.17,2.4)
	# (no bare trunk ever crosses the picture here: cut off top and bottom it reads as a dark slab)
	# everything overhead hangs from the top of the frame
	for q in [["fg_branch_a",180,-640],["fg_branch_b",860,-600],["fg_branch_a",1650,-690],["fg_branch_b",2560,-700],["fg_branch_a",3280,-760],["fg_branch_b",3760,-700],["fg_branch_a",4360,-620],["fg_branch_b",5100,-600],["fg_branch_a",6000,-640],["fg_branch_b",6700,-600],["fg_branch_a",7460,-660],["fg_branch_b",8160,-660],["fg_branch_a",9300,-1130],["fg_branch_b",10900,-1140],["fg_branch_a",12900,-1130],["fg_branch_b",14700,-1140]]:
		hang(fg(L,1.22,q[0],q[1],q[2],1.15,int(q[1])%3==0,.030),L,q[2])
	for q in [[-330,"a",.9],[3150,"a",.9],[3900,"b",1.1],[4640,"a",1.05],[6260,"b",1.0],[7080,"a",.95],[7820,"b",1.05]]:
		hang(fg(M,1.42,"fg_canopy_"+q[1],q[0],-880,q[2]*1.1,int(q[0])%4==0,.016,2.2,.16),M,-880)
	var Z := layer(1.75,44,1.4)
	for i in 13:
		hang(bgs(Z,["fg_branch_a","fg_branch_b"][i%2],(-200.0+i*730.0)*1.75,-1010,1.5,{"fog":.45,"fog_col":Color(.030,.036,.055),"bright":.06,"lod":3.2,"blur":9.0,"sway":.045},i%3==0),Z,-1010)
	fogq(Z,-900,16000,520,420,.34,Color(.075,.09,.13),Color(.11,.12,.17),3.2)
	# the lake: nothing stands in front of the ice; a dark shape there reads as something hovering
	# crypt: chains only, hung from above the frame
	var F := layer(1.10,30,1.0)
	fogq(F,-900,9800,250,330,.40,Color(.075,.085,.12),Color(.12,.13,.18),2.0)
	fogq(F,19000*1.10,27400,240,300,.45,Color(.045,.055,.08),Color(.07,.075,.10),1.2)
func seat(n: String, sc: float) -> float:
	## how far to drop a prop so its lowest pixel sits a hand's breadth inside the earth
	var m := meta(n)
	return 14.0-float(m.get("fb",0.0))*100.0/float(m.ppm)*sc
func root(L: Node2D, f: float, n: String, x: float, y: float, sc: float, u: Dictionary, flip := false) -> Sprite2D:
	return bgs(L,n,x*f,y+seat(n,sc),sc,u,flip)
# ------------------------------------------------------------------ blood and scares
var decals: Array = []
func gore(p: Vector2, dir: float, n := 18) -> void:
	n = LanternFxBudget.blood_particles(OS.has_feature("mobile"),n)
	var q := FX.parts("blood",n)
	q.position = p
	q.z_index = 21
	q.direction = Vector2(dir,-.7)
	q.spread = 48 if dir != 0 else 180
	fxroot.add_child(q)
	q.emitting = true
	get_tree().create_timer(2.0,false).timeout.connect(q.queue_free)
	Snd.at("gore",p,-4,randf_range(.85,1.2))
	for i in int(n/5.0):
		blood_drop(p+Vector2(dir*randf_range(20,190)+randf_range(-50,50),0))
func blood_drop(p: Vector2) -> void:
	blood(Vector2(p.x,gy(p.x)),1)
func blood(p: Vector2, n := 6) -> void:
	var mobile := OS.has_feature("mobile")
	n = LanternFxBudget.splats(mobile,n)
	for i in n:
		var s := Sprite2D.new()
		s.texture = FX.tex("splat%d" % (randi()%4))
		s.material = blood_m()
		var x := p.x+randf_range(-1,1)*(14+n*7)
		s.position = Vector2(x,gy(x)+randf_range(-12,26))
		s.scale = Vector2(randf_range(.12,.42),randf_range(.05,.13))*(1.0+n*.02)
		s.z_index = -1
		s.modulate = Color(1,1,1,randf_range(.7,1))
		add_child(s)
		decals.append(s)
		if mobile:
			var fade := s.create_tween()
			fade.tween_interval(1.2)
			fade.tween_property(s,"modulate:a",0.0,.8)
			fade.tween_callback(func():
				decals.erase(s)
				s.queue_free())
	while decals.size() > (24 if mobile else 90):
		var d = decals.pop_front()
		if is_instance_valid(d):
			d.queue_free()
var _bm: ShaderMaterial
func blood_m() -> ShaderMaterial:
	if _bm == null:
		_bm = FX.mat("lit",{"gain":.55,"wet":1.2})
	return _bm
func smear(x: float, y: float, sc: float, rot := 0.0, z := -4) -> void:
	var s := Sprite2D.new()
	s.texture = FX.tex("splat%d" % (randi()%4))
	s.material = blood_m()
	s.position = Vector2(x,y)
	s.scale = Vector2(sc,sc)
	s.rotation = rot
	s.z_index = z
	add_child(s)
const POOLS := [[20660.0,150.0],[22780.0,90.0],[23900.0,80.0]]
func shine(x: float) -> float:
	## how much the ground under somebody gives back. Only what is wet or polished does
	match zone:
		"village": return .42         # but only where water stands between the stones (dry, below)
		"lake","black": return .32
		"cistern": return .26
		"castle": return .34          # marble
		"crypt":
			for q in POOLS:
				if absf(x-q[0]) < q[1]:
					return .34*smoothstep(q[1],q[1]*.6,absf(x-q[0]))
	return 0.0
func writing(x: float, y: float, txt: String, sz := 44, rot := 0.0) -> void:
	var l := Label.new()
	UI.set_label_text(l,txt,G.main.f_it)
	l.add_theme_font_size_override("font_size", sz)
	# Muted rose/silver remains part of the environment, with a dark edge
	# surviving variable scene lighting; no location or clue changes.
	l.add_theme_color_override("font_color",Color(.84,.62,.59))
	l.add_theme_color_override("font_outline_color",Color(.035,.020,.030,.93))
	l.add_theme_constant_override("outline_size",4)
	l.add_theme_color_override("font_shadow_color",Color(.018,.012,.022,.8))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.position = Vector2(x,y)
	l.rotation = rot
	l.z_index = -4
	l.material = FX.mat("lit",{"use_nrm":0.0,"gain":2.4})
	add_child(l)
func behind() -> void:
	if fight != null or G.main.busy or gaze.ph > 0:
		return
	var b := Hunt.Behind.new()
	b.w = self
	add_child(b)
func hand(x: float, y := -480.0) -> void:
	## arms burst through the ice and close on whatever stands there
	var h := Hand.new()
	h.w = self
	h.position = Vector2(x,y)
	h.ice = y == -480.0
	h.z_index = 6
	add_child(h)
func run_shadow(x0: float, x1: float, y: float, t: float) -> void:
	## the Keeper crossing behind the trees
	var a := Actor.new("keeper~2",1.7)
	a.position = Vector2(x0,y)
	a.face = signf(x1-x0)
	a.z_index = -53
	add_child(a)
	a.mat.set_shader_parameter("gain",.5)
	a.play("walk",34)
	var g := FX.glow(Color(1,.3,.2,.7),110)
	g.position = Vector2(20*a.face,-230)
	a.add_child(g)
	var tw := create_tween()
	tw.tween_property(a,"position:x",x1,t)
	tw.tween_callback(a.queue_free)
	Snd.play("keeper_step",-6)
	Snd.play("creak",-2,.7)
	FX.shake(.35)
	FX.buzz(70,.6)
	FX.gust = 1.2
var prints: Prints
var amb_next := 5.0
var near_e := 0.0
func far_sound() -> void:
	## the village is never quite silent
	amb_next = randf_range(7.0,15.0)
	var c := cam_pos.x+randf_range(500,1100)*(1.0 if randf() < .5 else -1.0)
	var p := Vector2(c,-100)
	match zone:
		"village":
			Snd.at(["creak","creak","child","crow","whisper"][randi()%5],p,-9,randf_range(.72,1.0))
		"house","inn","attic":
			Snd.at(["creak","creak","giggle","step_wood_1","whisper"][randi()%5],p,-7,randf_range(.62,.95))
		"wood":
			Snd.at(["owl","creak","child","whisper"][randi()%4],p,-9,randf_range(.75,1.0))
		"chapel":
			Snd.at(["child","creak","bell_3","whisper"][randi()%4],p,-13,randf_range(.5,.9))
		"crypt","cistern":
			Snd.at(["drip","drip","stone","whisper"][randi()%4],p,-8,randf_range(.7,1.0))
func build_physics() -> void:
	for q in [[1030,-318,46,1],[1226,-318,40,0],[2490,-422,44,1],[2690,-422,40,0],[1035,-318,30,1],[2738,-318,30,1],[1772,-318,28,0],[3330,-420,90,1],[4180,-1500,1130,1],[6560,-1500,1090,0]]:
		var y: float = q[1] if q[0] != 4180 and q[0] < 3300 and q[1] < -300 else gy(q[0])+q[1]
		var s := Swing.new()
		s.w = self
		s.position = Vector2(q[0],y)
		s.len = q[2]
		s.lit = q[3] == 1
		s.arm = q[0] in [1035,1772,2738]
		s.z_index = -3
		add_child(s)
	for q in [["crate",470,.46],["barrels",1290,.0],["crate",1405,.52],["crate",1440,.40],["crate",2210,.48],["rocks_a",3110,.0],["crate",2860,.44],["crate",4620,.42]]:
		if q[2] > 0:
			var b := Loose.new()
			b.w = self
			b.sc = q[2]
			b.position = Vector2(q[1],gy(q[1])-60)
			add_child(b)
	for x in [260,560,1150,1650,2230,3000,3850,4360,4720,6050,6500,6880,7540,8080]:
		var p := Pile.new()
		p.w = self
		p.position = Vector2(x,gy(x))
		p.z_index = 3
		add_child(p)
func build_threats() -> void:
	build_physics()
	for q in [[1142,-472,60,100,1],[2613,-213,76,102,-1],[1792,-463,60,98,1],[1140,-215,84,106,-1]]:
		if q[1] > -300:
			threat_n += 1
			continue
		var f := WinFig.new()
		f.w = self
		f.r = Rect2(q[0]-q[2]/2.0+q[2]/2.0,q[1],q[2],q[3])
		f.dirn = q[4]
		f.wake = [560,520,420,250][threat_n]
		threat_n += 1
		f.z_index = -13
		var h: Array = [[1010,-14],[2690,6],[1760,-16],[1010,-14]][threat_n-1]
		f.base = Vector2(h[0],gy(h[0])+h[1]+yard_y(-14))
		add_child(f)
	var d := SlowDoor.new()
	d.w = self
	d.position = Vector2(1846,gy(1760)-16-42+yard_y(-14))
	par.append([d,1846.0,yard_par(-14)])
	d.z_index = -12
	add_child(d)
	for q in [[-60,-12,4],[640,-12,3],[1560,-404,4],[2660,-12,3],[4460,-12,4],[7060,-12,4],[8130,-12,4]]:
		var c := Crows.new()
		c.w = self
		c.position = Vector2(q[0],(q[1] if q[1] < -300 else gy(q[0])+q[1]))
		c.n = q[2]
		c.z_index = -4 if q[0] != 3330 else -8
		add_child(c)
	for q in [[1560,"weeper"],[4150,"weeper"],[7760,"elodie"],[6000,"weeper"]]:
		var f := FogFig.new()
		f.w = self
		f.who = q[1]
		f.position = Vector2(q[0],gy(q[0])-10)
		f.z_index = -12
		add_child(f)
var threat_n := 0
func build_horror() -> void:
	build_threats()
	for x in [3160,6060,21400,23200]:
		blood(Vector2(x,0),3)
	writing(1235,-190,"she looked up",38,-.04)
	writing(20995,-355,"DON'T LOOK AWAY",42,-.03)
	Set3.ALL.crypt.pin(get_child(-1),-2.18)
	writing(22460,-345,"she only moves when you turn",34,.02)
	Set3.ALL.crypt.pin(get_child(-1),-5.3)
	writing(7010,-420,"she sings first      I sing last",34,.03)
	writing(27232,-776,"it still has her face",32,-.03)
	Set3.ALL.house.pin(get_child(-1))
	trig("lights",1120,1500,func(): lights_out())
	trig("shadow0",560,760,func(): run_shadow(pl.position.x+1500,pl.position.x-1500,-40,3.2); await get_tree().create_timer(.5).timeout; Snd.play("sting",-5))
	trig("shadow1",4020,4200,func(): run_shadow(pl.position.x-1300,pl.position.x+1700,-40,3.0))
	trig("dark",22480,22700,func(): await weeper_intro(),func(): return not G.flag("weeper"))
	trig("inn1",31200,31500,func(): inn_wakes(),func(): return pl.position.y > -200)
	trig("inn2",30300,30700,func(): inn_wakes(),func(): return pl.position.y > -200)
	trig("behind1",2920,3080,func(): behind(),func(): return G.has("key") and G.flag("home_in"))
	trig("behind2",6000,6160,func(): behind())
	trig("behind3",20900,21060,func(): behind())
	trig("behind4",37560,37700,func(): behind())
	trig("behind5",48960,49060,func(): behind())
	for x in [10560,11350,12020,12380,12700]:
		var xx: float = x
		trig("h%d" % x,x-190,x+60,func(): hand(xx+60),func(): return keeper != null and keeper.mode == "chase")
var inn_done := false
func inn_wakes() -> void:
	## the drinkers were not drinking
	if inn_done:
		return
	inn_done = true
	Snd.play("sting",0)
	FX.shake(.4)
	FX.gust = 1.2
	for a in watchers:
		a.face = signf(pl.position.x-a.position.x)
	await get_tree().create_timer(1.6).timeout
	if zone != "inn":
		return
	var a: Actor = null
	for q in watchers:
		if absf(q.position.x-pl.position.x) > 160 and (a == null or absf(q.position.x-pl.position.x) < absf(a.position.x-pl.position.x)):
			a = q
	if a == null:
		return
	watchers.erase(a)
	var x := a.position.x
	Snd.play("mask_crack",2)
	gore(a.position+Vector2(0,-150),0,30)
	a.queue_free()
	var e := enemy(x,30210,31790,"shade")
	e.position.y = -2
	e.hy = 0.0
	e.st = "chase"
	Snd.play("shade_alert",2)
	FX.burst("shard",fxroot,Vector2(x,-150),20,18)
func sheet() -> void:
	lock()
	if G.flag("sheet"):
		await G.main.dlg.play("sheet2")
		lock(false)
		return
	G.set_flag("sheet")
	G.shard("s_sheet")
	await G.main.dlg.play("sheet")
	dread.silence(30.0)
	if Set3.ALL.has("inn"):
		Set3.ALL.inn.flat(bed_sheet,.34)   # there is only a sheet now, and the place somebody left in it
	await G.main.dlg.play("sheet3")
	Snd.play("breath",-2,.9)
	lock(false)
func lights_out() -> void:
	Snd.play("riser",-6)
	FX.gust = 1.4
	for l in amb_l:
		if l.position.x > 1100 and l.position.x < 1700 and l.position.y > -250:
			var q: PointLight2D = l
			Snd.play("flare_empty",-4)
			q.energy = 0.0
			q.get_meta("g").visible = false
			await get_tree().create_timer(.35).timeout
	Snd.play("sting",-6)
func bang() -> void:
	Snd.play("bang",3)
	FX.shake(.75)
	FX.buzz(120,1.0)
	smear(1905,-150,.55,.4,-12)
	blood(Vector2(1860,0),12)
	await get_tree().create_timer(.35).timeout
	Snd.play("bang",0,.9)
	FX.shake(.5)
func weeper_intro() -> void:
	G.set_flag("weeper")
	lock()
	pl.act.lantern_on = false
	Snd.play("flare_empty",0)
	Snd.duck = 1.0
	G.main.dark(1.0,.15)
	await get_tree().create_timer(1.1).timeout
	Snd.play("sob",4)
	await get_tree().create_timer(1.4).timeout
	await G.main.dlg.play("weeper")
	pl.act.lantern_on = true
	Snd.play("lamp")
	G.main.dark(0.0,.12)
	Snd.duck = 0.0
	focus = Vector2(23250,-200)
	zoom_t = 1.5
	FX.buzz(140,1.0)
	await get_tree().create_timer(1.2).timeout
	focus = null
	zoom_t = 1.12
	lock(false)
	G.main.hud.hint("She moves only when you turn your back. Face her.","")
# ------------------------------------------------------------------ touching the world itself
func touch_world(uv: Vector2) -> bool:
	if pl == null or cam == null or not pl.ctl or G.main.busy:
		return false
	var p := cam.position+(uv-Vector2(.5,.5))*view/cam_z
	if zone == "crypt" and not G.flag("beam"):
		for i in 4:
			if i != 1 and mirrors[i].p.distance_to(p) < 150 and pl.position.distance_to(mirrors[i].p) < 430:
				turn_mirror(i)
				FX.burst("petal",fxroot,mirrors[i].p,20,8)
				return true
	if zone == "chapel":
		for i in bells.size():
			if Vector2(bells[i].x,bells[i].y-215).distance_to(p) < 150 and pl.position.distance_to(Vector2(bells[i].x,bells[i].y)) < 260:
				ring(i)
				return true
	# what the finger is on comes first (mirrors, bells). Otherwise a tap on the thing itself, or on its word, is the same as the button
	if not near.is_empty() and Rect2(near.p+Vector2(-150,-300),Vector2(300,330)).has_point(p):
		use_near()
		return true
	for f in flowers.size():
		if flowers[f].position.distance_to(p) < 150 and not flowers[f].o:
			FX.burst("petal",fxroot,flowers[f].position,20,6)
			Snd.play("flower",-10,1.5)
			return true
	for id in lamps:
		if lamps[id].p.distance_to(p) < 80:
			Snd.play("ui_tap",-8,1.4)
			FX.burst("ember",fxroot,lamps[id].p,20,6)
			return true
	return false
# ------------------------------------------------------------------ builders for objects
func shrine(id: String, x: float) -> void:
	var y := gy(x)
	var s := prop("shrine",x,y+14,.92,-1,false,0.0,1.55)
	emis("shrine",s,1.2,.25)
	var l := lamp_light(x,y-175,430,1.05,Color(1,.58,.28),true,true)
	var e := FX.parts("ember")
	e.position = Vector2(x,y-178)
	e.z_index = 6
	add_child(e)
	shr[id] = x
	inter("shrine_"+id, Vector2(x,y), 105, "Rest", func(): await kneel(id), func(): return fight == null)
func lamp(id: String, x: float, y: float) -> void:
	var s := prop("lamppost",x,y,1.0,-5)
	var e := emis("lamppost",s,1.2,.2)
	var l := lamp_light(x-14,y-347,560,0.0,Color(1,.58,.28),true,true)
	lamps[id] = {"p":Vector2(x,y-300),"e":e,"l":l}
	var on: bool = id in G.d.lamps
	e.visible = on
	l.energy = 1.2 if on else 0.0
	l.get_meta("g").visible = on
func light_lamp(id: String) -> void:
	if id in G.d.lamps:
		return
	G.d.lamps.append(id)
	var L = lamps[id]
	L.e.visible = true
	L.l.get_meta("g").visible = true
	Snd.play("lamp",0)
	create_tween().tween_property(L.l,"energy",1.2,.7).set_trans(Tween.TRANS_ELASTIC)
	FX.burst("flare",fxroot,L.p,12,24)
	G.toast.emit("item","A lamp wakes","%d of 4, the Hollow grows slower" % G.d.lamps.size())
	if G.d.lamps.size() >= 4:
		G.quest("lamps",1)
	G.shard("lamp_"+id)
	G.save()
func read_note(id: String) -> void:
	lock()
	await G.main.dlg.play(id)
	lock(false)
func painting(n: int) -> void:
	lock()
	focus = Vector2(pl.position.x,pl.position.y-250)
	zoom_t = 1.7
	await G.main.dlg.play("paint%d" % n)
	G.set_flag("read_"+["stone_1","stone_4","stone_6"][n-1])
	focus = null
	zoom_t = 1.12
	lock(false)
	var k := 0
	for q in ["stone_1","stone_4","stone_6"]:
		if G.flag("read_"+q):
			k += 1
	G.main.hud.hint("Élodie's paintings: %d of 3" % k,"")
	G.save()
	if n == 3 and not G.flag("inn_up"):
		G.set_flag("inn_up")
		await get_tree().create_timer(.5).timeout
		var e := enemy(clampf(pl.position.x-330,30850,31750),30800,31790,"crawler",true)
		e.hy = -470.0
		e.position.y = -1370
		Snd.play("creak",0)
func desk() -> void:
	lock()
	if G.flag("letter_done"):
		await G.main.dlg.play("letter")
		lock(false)
		return
	await G.main.dlg.play("desk")
	await G.main.letter()
	G.set_flag("letter_done")
	G.give("letter",false)
	G.shard("m2")
	G.quest("main",5)
	await G.main.cine.play("memory2")
	await G.main.dlg.play("letter")
	G.main.hud.hint("Hold the stick down to drop through stairs and floors.","down")
	lock(false)
	G.save()
	await get_tree().create_timer(.8).timeout
	Snd.play("sting",0)
	var e := enemy(27820,27210,28200,"shade",true)
	e.hy = -470.0
	e.position.y = -1370
	e.hang = true
func door_to(p: Vector2, f: float, snd := "creak") -> void:
	lock()
	pl.act.play("interact",34,false)
	Snd.play("creak" if snd != "door_inn" else "creak",-2)
	await get_tree().create_timer(.18).timeout
	await G.main.wipe(func(): pl.place(p); pl.face = f; look = f*110; snap_cam())
	lock(false)
	G.save()
func enter_home() -> void:
	if not G.has("key"):
		lock()
		Snd.play("lever",-4)
		await G.main.dlg.play("home_locked")
		lock(false)
		return
	await door_to(Vector2(27150,-2),1)
	if not G.flag("home_in"):
		G.set_flag("home_in")
		G.quest("main",3)
		lock()
		await get_tree().create_timer(.7).timeout
		Snd.play("bang",2)
		FX.shake(.6)
		FX.buzz(90,1.0)
		pl.face = -1
		await get_tree().create_timer(.7).timeout
		await G.main.dlg.play("home_in")
		lock(false)
func npc(sheet: String, id: String, x: float, f: int, an: String) -> void:
	var a := Actor.new(sheet, 1.06 if sheet != "elodie" else 1.0)
	a.position = Vector2(x, gy(x)-2)
	a.face = f
	a.z_index = -3
	contact(a)
	add_child(a)
	a.play(an, 12)
	npcs[id] = a
func doorsteps() -> void:
	## a warm patch of light on every doorstep: what opens can be seen from across the street
	for i in inters:
		if i.l in ["Enter","Leave","Go in","Balcony","Go down"] and not i.id.begins_with("dn"):
			lamp_light(i.p.x,i.p.y-120,300,.62,Color(1,.70,.40),false,true)
func safe_ground() -> void:
	## nothing walks, waits or wakes within 420 steps of a shrine
	for e in enemies:
		for k in shr:
			var s: float = shr[k]
			if absf(e.hy-gy(s)) > 300.0 or e.x1 < s-420.0 or e.x0 > s+420.0:
				continue
			if e.home < s:
				e.x1 = minf(e.x1,s-420.0)
				if e.home > e.x1-40.0:
					e.home = maxf(e.x0,e.x1-60.0)
			else:
				e.x0 = maxf(e.x0,s+420.0)
				if e.home < e.x0+40.0:
					e.home = minf(e.x1,e.x0+60.0)
			e.position.x = e.home
func enemy(x: float, x0: float, x1: float, kind := "shade", hang := false) -> Shade:
	var e := Shade.new()
	e.w = self
	e.kind = kind
	e.hang = hang
	e.x0 = x0
	e.x1 = x1
	e.hy = gy(x)
	e.position = Vector2(x, e.hy)
	e.home = x
	add_child(e)
	enemies.append(e)
	return e
# ------------------------------------------------------------------ state
func contact(n: Node2D, w := 74.0, y := 3.0) -> void:
	var s := Sprite2D.new()
	s.texture = FX.tex("dot")
	s.modulate = Color(0,0,0,.72)
	s.scale = Vector2(w/110.0,.085)
	s.position.y = y
	s.z_index = -1
	s.light_mask = 0
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	s.material = m
	n.add_child(s)
	n.move_child(s,0)
	var a: Actor = n if n is Actor else (n.act if "act" in n else null)
	if a:
		var c := Cast.new()
		c.a = a
		c.w = self
		c.dot = s
		n.add_child(c)
		n.move_child(c,0)
		if n is Shade:
			var fs := FoeShadow.new()
			fs.a = a
			fs.w = self
			add_child(fs)
			n.tree_exited.connect(func(): if is_instance_valid(fs): fs.queue_free())
func apply_state() -> void:
	if G.flag("gate"):
		gate_d.modulate.a = 0
		gate_b.collision_layer = 0
	if G.flag("bells"):
		veil.visible = false
	if G.flag("plate"):
		crate.position.x = 21660
		open_crypt_gate(true)
	if G.flag("beam"):
		var sol := [1,3,3,1]
		for i in 4:
			mirrors[i].k = sol[i]
			mirrors[i].a = sol[i]*45.0
			mirrors[i].s.rotation_degrees = mirrors[i].a+90.0
		redraw_beam()
		lk.cgate2.position.y = -330
		lk.cgate2b.collision_layer = 0
	crypt.restore()
	if G.flag("millopen"):
		lk.door_glow.modulate.a = .8
	if G.flag("sheet"):
		inn_done = true
		if Set3.ALL.has("inn") and is_instance_valid(bed_sheet):
			Set3.ALL.inn.flat(bed_sheet,.34)
	for i in flowers.size():
		if G.flag("flower%d" % i):
			flowers[i].open(true)
	if G.flag("boss"):
		keeper.queue_free()
		keeper = null
	contact(pl.act,84.0)
	pl.act.wear(G.outfit())
	pl.act.lantern_on = G.flag("lan") or G.flag("attic") or not G.flag("woke")   # before that it still stands on the desk
func resume() -> void:
	## the phone closed the game in the middle of a scene that leads somewhere else: the story takes her there now
	if G.has("feather") and not G.flag("spirit_in") and G.d.cp == "chapel":
		await deep.enter_dark()
func kill_y(p: Vector2) -> float:
	return (-160.0 if p.x > 8800 and p.x < 17000 else 520.0)
func is_safe(p: Vector2) -> bool:
	for g in grounds:
		if p.x > g.x0+80 and p.x < g.x1-80 and absf(gy(p.x,p.y)-p.y) < 14:
			return true
	return false
func breathe(p: Vector2) -> void:
	## whoever was chasing loses a few steps while you climb out
	if keeper and is_instance_valid(keeper) and keeper.mode == "chase":
		keeper.position.x = minf(keeper.position.x,p.x-620.0)
	if cist.rising:
		cist.wy = maxf(cist.wy,p.y+420.0)
	race.reset()
func recover(p: Vector2) -> Vector2:
	return p
const INDOOR := ["crypt","house","inn","cistern","attic","spirit","castle","keep","under","mill"]
var zlock := ""
# the moon rule: white only before the ice broke (memories) and after the end. In every one of the nine nights it is red
const BLOOD := {"village":.80,"wood":.82,"chapel":.86,"lake":.94,"black":1.0,"spirit":.0,"castle":.90,"roof":.95}
var moon_red := .80
var kick := 0.0      # the lens jumps toward a blow that lands
func zone_at(x: float) -> String:
	if zlock != "":
		return zlock
	for k in ZN:
		if x >= ZN[k].x[0] and x < ZN[k].x[1]:
			return k
	return zone if zone != "" else "village"
func set_zone(z: String, instant := false) -> void:
	if z == zone:
		return
	var first := zone == ""
	zone = z
	if rooms:
		rooms.wake(z)
	var q = ZN[z]
	var t := .01 if instant else 2.2
	if not touring:      # the loading screen walks through every room without a sound
		Snd.set_space(z)
	pl.surf = {"village":"stone","crypt":"stone","cistern":"stone","lake":"snow","black":"snow","house":"wood","inn":"wood","attic":"wood","mill":"wood","spirit":"stone","castle":"stone","roof":"stone","keep":"stone","under":"stone"}.get(z,"grass")
	gobo_t = q.gobo
	if air:
		air.mood(z)
	shk = 1.0 if q.moon_s >= 5 else .55
	shdir = .55*signf(q.md.x+.001)
	if not touring and not (keeper and is_instance_valid(keeper) and keeper.active):
		Snd.region_music(q.mus)
		Snd.ambience(q.am)
	var tw := create_tween().set_parallel(true)
	var a0: Color = get_meta("amb") if has_meta("amb") else q.amb
	var m0: Color = get_meta("moon") if has_meta("moon") else q.moon
	var d0: Vector2 = get_meta("md") if has_meta("md") else q.md
	tw.tween_method(func(u): var a = a0.lerp(q.amb,u); RenderingServer.global_shader_parameter_set("amb",a); set_meta("amb",a); var m = m0.lerp(q.moon,u); RenderingServer.global_shader_parameter_set("moon",m); set_meta("moon",m); var d = d0.lerp(q.md,u); RenderingServer.global_shader_parameter_set("moon_dir",d); set_meta("md",d), 0.0, 1.0, t)
	skym.set_shader_parameter("top",q.sky[0])
	skym.set_shader_parameter("mid",q.sky[1])
	skym.set_shader_parameter("low",q.sky[2])
	skym.set_shader_parameter("stars", 0.0 if q.moon_s < 5 else 1.0)
	skym.set_shader_parameter("glow", 0.0 if q.moon_s < 5 else 1.0)
	tw.tween_property(self,"moon_uv",q.muv,t).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self,"moon_size",q.moon_s,t).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self,"moon_red",BLOOD.get(z,.80),t)
	pfx.fire.emitting = z in ["wood","chapel"]
	pfx.leaf.emitting = z in ["wood","village","chapel"]
	pfx.snow.emitting = z in ["lake","black"]
	pfx.dust.emitting = true
	pfx.bokeh.emitting = true
	FX.wind_base = {"lake":.62,"crypt":.05,"wood":.38,"village":.34,"chapel":.40,"house":.10,"inn":.08,"cistern":.05,"attic":.06,"black":.8,"spirit":.0,"castle":.05,"roof":.7,"under":.10,"keep":.04}.get(z,.1)
	if z == "chapel" and G.qstep("main") == 8 and not touring and G.main.playing:
		G.quest("main",9)
	if not first and G.main.playing:
		G.main.hud.area(q.n)
var moon_size := 400.0
var shk := 1.0
var shdir := .55
var gobo_t := 0.0
var gobo_v := 0.0
# ------------------------------------------------------------------ frame
func zoom_want(z := "") -> float:
	## how close the lens stands when it has arrived
	if z == "":
		z = zone
	var base := maxf(maxf(1.76 if z == "attic" else (1.52 if z in ["house","inn"] else 1.45), view.y/1080.0), view.x/2500.0)
	return base*zoom_t/1.12*lerpf(z_auto,1.0,focus_w)
func snap_cam(near_too := true) -> void:
	## the lens is where it belongs, at once. near_too: also as close as it belongs (not when a scene moves it on purpose)
	if near_too and pl:
		var z := zone_at(pl.position.x)
		z_auto = .90 if z in ["keep","spirit"] else 1.0
		if focus == null:
			focus_w = 0.0
		cam_z = zoom_want(z)
	look = pl.face*90 if pl else 0.0
	if pl:
		foc = pl.ipos()
		gfoc = foc.y
	foc_v = 0.0
	lead = 0.0
	cam_v = Vector2.ZERO
	z_v = 0.0
	cam_pos = cam_target()
	update_view(0)
# ------------------------------------------------------------------ the camera
## It watches a point, not the girl. She can move a little inside the frame before the point follows;
## it looks ahead only when she really goes somewhere; it holds its height through a jump and settles when she lands;
## it comes closer when she is still or fighting one, and steps back when there are many or the room is large.
var foc := Vector2.ZERO
var gfoc := 0.0
var foc_v := 0.0
var lead := 0.0
var cam_v := Vector2.ZERO
var z_v := 0.0
var z_auto := 1.0
var calm_t := 0.0
var duel := Vector2.ZERO
const DEAD := Vector2(38,26)
static func damp(x: float, to: float, v: float, st: float, dt: float) -> Vector2:
	## a spring that never overshoots: returns the new value and its speed
	var om := 2.0/maxf(st,.0001)
	var e := om*dt
	var ex := 1.0/(1.0+e+.48*e*e+.235*e*e*e)
	var c := x-to
	var tm := (v+om*c)*dt
	return Vector2(to+(c+tm)*ex,(v-om*tm)*ex)
func watch(dt: float) -> void:
	var p := pl.ipos()
	var v := pl.velocity
	var was := foc
	foc.x = clampf(foc.x,p.x-DEAD.x,p.x+DEAD.x)
	var fl := pl.is_on_floor() or pl.st in ["climb","hang","hold"]
	if fl:
		gfoc = p.y
	# a normal jump does not move the picture; leaving the ledge, or a long climb, does
	if p.y < gfoc-170.0:
		gfoc = p.y+170.0
	elif p.y > gfoc+DEAD.y:
		gfoc = p.y
	# down a stair or into a shaft the lens goes ahead of her, or she would walk out of the picture
	var vy := pl.get_real_velocity().y if fl else v.y
	var to := gfoc+(clampf(vy-160.0,0.0,900.0)*.24 if p.y > foc.y-20.0 else 0.0)
	var fy := damp(foc.y,to,foc_v,.16 if p.y > foc.y+90.0 else .30,dt)
	foc.y = fy.x
	foc_v = fy.y
	var going := absf(v.x) > 90.0 and signf(foc.x-was.x) == signf(v.x)
	var want := pl.face*(70.0+clampf(absf(v.x),0,620)*.21) if going else pl.face*70.0
	lead = lerpf(lead,1.0 if going else .35,1.0-exp(-dt*2.2))
	look = lerpf(look,want,1.0-exp(-dt*(.9+1.7*lead)))
	calm_t = calm_t+dt if absf(v.x) < 20.0 and fl else 0.0
	# who is she fighting
	var n := 0
	var mid := 0.0
	var far := 0.0
	for e in enemies:
		if is_instance_valid(e) and e.visible and e.alive and e.st not in ["idle","drop","dead"] and absf(e.position.y-p.y) < 260.0 and absf(e.position.x-p.x) < 620.0:
			n += 1
			mid += e.position.x-p.x
			far = maxf(far,absf(e.position.x-p.x))
	duel = duel.lerp(Vector2(clampf(mid/maxf(1,n)*.30,-120,120),0) if n > 0 else Vector2.ZERO,1.0-exp(-dt*1.8))
	var zt := 1.0
	if n == 1:
		zt = 1.09 if far < 330.0 else 1.02
	elif n > 1:
		zt = clampf(1.02-(n-1)*.03-maxf(0.0,far-380.0)*.0003,.88,1.04)
	elif zone in ["keep","spirit"]:
		zt = .90
	elif absf(v.x) > 430.0:
		zt = .955
	elif calm_t > 2.5:
		zt = 1.045
	z_auto = lerpf(z_auto,zt,1.0-exp(-dt*(1.5 if n > 0 else .75)))
func cam_target() -> Vector2:
	var p := foc if foc != Vector2.ZERO else pl.ipos()
	var t := p + Vector2(look+duel.x, -228) + cam_off
	var q = ZN[zone_at(p.x)]
	var hw := view.x/cam_z/2
	var lo: float = q.cam[0]
	var hi: float = q.cam[1]
	if zone == "cistern" and cist.rising:
		t.y = p.y-150+cam_off.y
	if p.x < 17000:
		t.y = p.y*.55+gy(clampf(t.x,-300,16000),p.y)*.45-228.0+cam_off.y if absf(gy(clampf(t.x,-300,16000),p.y)-p.y) < 240 else t.y
	if p.x < 8700:
		t.y = minf(t.y,-172.0)
	t.x = clampf(t.x, lo+hw, hi-hw) if hi-lo > hw*2 else (lo+hi)/2
	return t
var was_at := Vector2.ZERO
func _process(dt: float) -> void:
	if pl == null or cam == null:
		return
	var pz := zone_at(pl.position.x)
	if pz != zone and pl.st != "dead":
		set_zone(pz,pl.position.distance_to(was_at) > 700.0)   # through a door: the light of the new room is there with the first picture
	was_at = pl.position
	if use_t > 0.0:
		use_t -= dt
		if near.is_empty() or not pl.ctl:
			use_t = 0.0
		elif pl.is_on_floor() or use_t <= 0.0:
			use_t = maxf(use_t,.001)
			use_near()
			use_t = 0.0
	watch(dt)
	var t := cam_target()
	if focus != null:
		focus_w = minf(1.0, focus_w+dt*1.1)
	else:
		focus_w = maxf(0.0, focus_w-dt*1.4)
	if focus != null:
		lk["fp"] = focus
	if focus_w > 0 and lk.has("fp"):
		t = t.lerp(lk.fp, smoothstep(0,1,focus_w))
	var air := absf(t.y-cam_pos.y)
	var cx := damp(cam_pos.x,t.x,cam_v.x,.17 if focus == null else .34,dt)
	var cy := damp(cam_pos.y,t.y,cam_v.y,clampf(.34-air*.0007,.12,.34),dt)
	cam_pos = Vector2(cx.x,cy.x)
	cam_v = Vector2(cx.y,cy.y)
	var zz := damp(cam_z,zoom_want(),z_v,.48,dt)
	cam_z = zz.x
	z_v = zz.y
	update_view(dt)
	update_inter()
	update_trigs()
	stillness(dt)
	RenderingServer.global_shader_parameter_set("lan", Vector3(pl.act.lan.global_position.x, pl.act.lan.global_position.y+30, 1.0 if pl.act.lantern_on else 0.0))
	ambient_presentation()
	gobo_v = lerpf(gobo_v,gobo_t,1.0-exp(-dt*1.5))
	RenderingServer.global_shader_parameter_set("gobo",gobo_v)
	for a in watchers:
		if zone == "inn" and inn_done:
			a.face = lerpf(a.face,signf(pl.position.x-a.position.x),1.0-exp(-dt*2.0))
			if absf(a.face) < .15:
				a.face = .15*signf(pl.position.x-a.position.x)
	for b in bells:
		b.v += (-b.n.rotation*70.0-b.v*1.1+FX.local_wind(b.x)*.35)*dt
		b.n.rotation += b.v*dt
	if lk.has("wheel"):
		lk.wheel.rotation += dt*(.35 if G.flag("millopen") else .02*sin(FX.t))
	beam_t += dt
	if G.main.playing and not G.main.busy:
		amb_next -= dt
		if amb_next < 0:
			far_sound()
	var ne := 0.0
	for e in enemies:
		if is_instance_valid(e) and e.visible and e.st != "dead" and absf(e.position.y-pl.position.y) < 300:
			ne = maxf(ne,1.0-absf(e.position.x-pl.position.x)/1100.0)
	if keeper and is_instance_valid(keeper) and keeper.active:
		ne = maxf(ne,1.0-absf(keeper.position.x-pl.position.x)/1500.0)
	near_e = lerpf(near_e,clampf(ne,0,1),1.0-exp(-dt*2.5))
	Snd.near = near_e
	for m in mirrors:
		m.s.rotation = lerp_angle(m.s.rotation, deg_to_rad(m.a+90.0), 1.0-exp(-dt*12.0))
	if veil and veil.visible:
		veil.modulate.a = .55+.25*sin(FX.t*1.7)
		veil.rotation += dt*.1
	if crate and not plate_on:
		crypt.weigh()
func ambient_presentation() -> void:
	# The mobile renderer budgets *the current view*, not the previous frame's
	# horizontal threshold. It leaves world simulation and light energy alone.
	var mobile := OS.has_feature("mobile")
	var selected := {}
	if mobile:
		var candidates: Array = []
		var half_view := view/maxf(.1,cam.zoom.x)*.5
		var center := cam.position
		for i in amb_l.size():
			var light = amb_l[i]
			if not is_instance_valid(light) or light.energy <= 0.0:
				continue
			var position_: Vector2 = light.global_position
			var radius := float(light.get_meta("r",330.0))
			# Build sortable records only for lights that can touch this frame.
			if CameraPresentationBudget.intersects(center,half_view,position_,Vector2.ONE*radius):
				candidates.append({"id":i,"position":position_,"radius":radius,"energy":light.energy,"essential":light.get_meta("presentation_essential",false)})
		selected = CameraPresentationBudget.select_lights(candidates,center,half_view,int(Q.v("lights")))
	var near_l: Array = []
	for i in amb_l.size():
		var l = amb_l[i]
		if not is_instance_valid(l):
			continue
		var c := selected.has(i) if mobile else (absf(l.position.x-cam_pos.x) < lamp_r and absf(l.position.x-cam_pos.x) < view.x/cam_z*.5+float(l.get_meta("r",330.0))+80.0 and absf(l.position.y-cam_pos.y) < view.y/cam_z*.5+float(l.get_meta("r",330.0))+80.0)
		l.visible = c
		if not mobile and absf(l.position.x-cam_pos.x) < 2200.0 and l.energy > 0:
			near_l.append(absf(l.position.x-cam_pos.x)+1.0)
		if c and l.energy > 0:
			var fl := 1.0+.07*sin(FX.t*9.0+i*3.0)+.05*sin(FX.t*21.0+i)
			l.offset = Vector2(sin(FX.t*7+i)*3,cos(FX.t*9+i)*3)
			var glow_node = l.get_meta("g",null)
			if is_instance_valid(glow_node):
				glow_node.scale = glow_node.scale.lerp(Vector2.ONE*l.texture_scale*256.0*.15/128.0*fl,.5)
	if not mobile:
		near_l.sort()
		lamp_r = near_l[int(Q.v("lights"))-1] if near_l.size() > int(Q.v("lights")) else 1e9
func update_view(_dt: float) -> void:
	var sh := Vector2.ZERO
	var rot := 0.0
	if FX.trauma > 0:
		var q := FX.trauma*FX.trauma
		sh = Vector2(sin(FX.t*71.0)+sin(FX.t*43.0+2.0), sin(FX.t*83.0+1.0)+sin(FX.t*51.0))*q*17.0
		rot = sin(FX.t*61.0)*q*.012
	var c = cam_pos+sh+Vector2(sin(FX.t*.41)*5.0, sin(FX.t*.53)*4.0) + G.main.tilt*Vector2(26,14)
	cam.position = c
	cam.rotation = rot
	cam.ignore_rotation = false
	kick = maxf(0.0,kick-_dt*.55)
	cam.zoom = Vector2.ONE*cam_z*(1.0+kick)
	FX.cam = c
	RenderingServer.global_shader_parameter_set("camx", c.x)
	for q in par:
		if absf(q[1]-c.x) < 2000:
			q[0].position.x = q[1]+(c.x-q[1])*q[2]
	var ins := zone in INDOOR
	for k in chunks:
		chunks[k].visible = absf(k*1200.0+600.0-c.x) < 600.0+view.x/cam_z*.5+500.0
	sky.visible = not ins
	var solid3 := Set3.here(self) != null       # behind the picture of a 3D room nothing can be seen: it is not painted
	for L in layers:
		L.n.visible = not L.get("off",false) and not (solid3 and L.n.z_index < -45) and (L.z == "" or (L.z == "out" and not ins) or L.z == zone)
		L.n.position = Vector2(c.x*(1.0-L.f) - G.main.tilt.x*46.0*(1.0-L.f), (c.y+200.0)*(1.0-L.fy))
	var vs := view/cam_z
	sky.position = c-vs*.55
	sky.size = vs*1.1
	skym.set_shader_parameter("asp", vs.x/vs.y)
	skym.set_shader_parameter("moon_uv", moon_uv)
	skym.set_shader_parameter("scroll", c.x*.00006)
	var mp := sky.position+sky.size*moon_uv
	moon_s.position = mp
	moon_s.scale = Vector2.ONE*moon_size/1024.0/cam_z*1.1
	moon_s.visible = moon_size > 5
	moon_g.position = mp
	moon_g.scale = Vector2.ONE*moon_size*3.3/256.0/cam_z
	moon_g.visible = moon_s.visible
	moon_g.modulate = Color(.34,.46,.80,.16).lerp(Color(.80,.14,.09,.06),moon_red)
	skym.set_shader_parameter("red",moon_red)
	if lk.has("icem"):
		lk.icem.set_shader_parameter("moonx",mp.x)
		lk.icem.set_shader_parameter("mooncol",Color(.62,.74,1.0).lerp(Color(1.0,.30,.14),moon_red))
	skym.set_shader_parameter("disc",moon_size*1.1*.952*.5/maxf(1.0,view.y*1.1))
	moon_s.material.set_shader_parameter("red",moon_red)
	if follow:
		follow.position = c
	var top = c.y-vs.y*.5-14.0
	for h in hangs:
		var ly: float = h[1].position.y if h[1] else 0.0
		h[0].position.y = minf(h[2],top-ly)
	if pl:
		var ps: Vector2 = pl.ipos()
		for g in fgs:
			var sx: float = g.x+g.L.position.x
			var cx: float = sx+g.w*(1.0-2.0*g.o)*(1.0 if g.s.scale.x > 0 else -1.0)
			var was_visible: bool = g.s.visible
			var show_ := CameraPresentationBudget.foreground_visible(c.x,view.x/maxf(.1,cam.zoom.x)*.5,cx,g.w) if OS.has_feature("mobile") else absf(sx-c.x) < 2400.0
			if OS.has_feature("mobile") and not show_:
				g.s.visible = false
				continue
			var d := absf(cx-ps.x)
			var tg := 1.0
			if g.solid and d < g.w+150.0:
				tg = lerpf(.10,.94,clampf((d-g.w*.8)/190.0,0,1)) if absf(g.s.position.y+g.L.position.y-ps.y) < 520 or g.w > 200 else 1.0
			g.a = lerpf(g.a,tg,1.0-exp(-_dt*6.0)) if _dt > 0 and (was_visible or not OS.has_feature("mobile")) else tg
			g.s.modulate.a = g.a
			g.s.visible = show_
func moon_screen() -> Vector2:
	return (moon_s.position-cam.position)*cam_z/view+Vector2(.5,.5) if moon_s and moon_size > 5 else Vector2(.5,-.4)
func to_uv(p: Vector2) -> Vector2:
	return (p-cam.position)*cam_z/view+Vector2(.5,.5)
func update_inter() -> void:
	var best := {}
	var bd := 1e9
	if pl.ctl and not G.main.busy:
		for i in inters:
			var d := Vector2(i.p.x-pl.position.x, (i.p.y-pl.position.y)*.9)
			var L := d.length()
			if absf(d.x) < i.r and absf(d.y) < 90 and L < bd and (not i.c.is_valid() or i.c.call()):
				bd = L
				best = i
	near = best
func update_trigs() -> void:
	if not pl.ctl or G.main.busy:
		return
	for t in trigs:
		if pl.position.x > t.x0 and pl.position.x < t.x1 and not t.get("done",false) and (not t.c.is_valid() or t.c.call()):
			t["done"] = t.once
			t.cb.call()
			return
# ------------------------------------------------------------------ actions
var use_t := 0.0
func use_near() -> void:
	if near.is_empty() or G.main.busy:
		return
	if not pl.is_on_floor() and pl.st == "move" and use_t <= 0.0:
		use_t = .5       # she lands first
		return
	var n := near
	near = {}
	pl.idle_t = 0
	Snd.play("ui_tap",-6)
	FX.buzz(12,.3)
	pl.face = signf(n.p.x-pl.position.x) if absf(n.p.x-pl.position.x) > 8 else pl.face
	await n.cb.call()
func lock(b := true) -> void:
	pl.ctl = not b
	G.main.busy = b
	if b:
		pl.velocity.x = 0
		pl.inp = 0
func pick(cb: Callable) -> void:
	lock()
	pl.act.play("interact", 26, false)
	await get_tree().create_timer(.32).timeout
	Snd.play("shard",-2)
	await cb.call()
	lock(false)
func talk(id: String) -> void:
	lock()
	var a: Actor = npcs[id]
	a.face = signf(pl.position.x-a.position.x)
	pl.face = signf(a.position.x-pl.position.x)
	a.play("talk", 12)
	focus = (a.position+pl.position)/2+Vector2(0,-150)
	zoom_t = 1.42
	await G.main.dlg.play(id)
	focus = null
	zoom_t = 1.12
	a.play("idle", 12)
	lock(false)
	G.save()
func kneel(id: String) -> void:
	lock()
	pl.act.play("kneel", 22, false)
	zoom_t = 1.3
	await get_tree().create_timer(.55).timeout
	Snd.play("save",-1)
	G.d.cp = id
	G.d.hp = G.max_hp()
	pl.saved_once = false
	pl.light = 1.0
	G.changed.emit()
	FX.burst("moth",fxroot,pl.position+Vector2(pl.face*30,-90),8,14)
	G.main.wave(pl.position+Vector2(0,-120))
	for e in enemies:
		if is_instance_valid(e):
			e.reset()
	rearm()
	if id == "house" and not G.flag("flare"):
		await get_tree().create_timer(.4).timeout
		await G.main.dlg.play("hearth")
		await G.main.cine.play("memory1")
		G.set_flag("flare")
		G.give("musicbox",false)
		G.quest("main",4)
		G.shard("m1")
		await G.main.ability("Moon Flare","Your lantern wakes up. It burns the dead, lights cold lamps and opens sleeping flowers.","flare")
		zoom_t = 1.12
		lock(false)
		G.save()
		Snd.play("clock9",0)
		await get_tree().create_timer(1.2).timeout
		Snd.play("sting",0)
		var e := enemy(27420,27210,28300,"crawler",true)
		e.position.y = -900
		return
	await teach(id)
	await G.main.hud.saved()
	G.save()
	zoom_t = 1.12
	lock(false)
## each shrine gives something once, the first time she kneels there
const GIFTS := {"village":["l1","Wider Light","Your lantern reaches further into the dark.","lantern"],"crypt":["m1","A Stronger Heart","You can take one more hit.","lantern"],"cistern":["o2,o3","Long Step","Moth Step goes further, and nothing can touch you while you do it.","dash"],"wood":["o1,l2","Quiet Feet","The dead hear you later. The Moon Flare costs less light.","left"],"chapel":["m4,m2","Her Hand in Mine","If you fall, Élodie catches you. Once, between two shrines.","hand"],"castle":["m3","Steady Hands","You keep one more breath of light in the lantern.","hand"],"lake":["l3,l4","Eclipse","The Moon Flare is wider, burns twice as hard, and stays on the ground.","flare"]}
func teach(id: String) -> void:
	var q = GIFTS.get(id)
	if q == null or G.skill(String(q[0]).split(",")[0]):
		return
	for s in String(q[0]).split(","):
		if not G.skill(s):
			G.d.skills.append(s)
	pl.refresh()
	G.d.hp = G.max_hp()
	G.changed.emit()
	await get_tree().create_timer(.05 if G.bot else .5).timeout
	await G.main.ability(q[1],q[2],q[3])
func open_gate() -> void:
	lock()
	pl.act.play("interact", 26, false)
	await get_tree().create_timer(.4).timeout
	Snd.play("lever")
	await get_tree().create_timer(.4).timeout
	Snd.play("gate")
	FX.shake(.2)
	G.set_flag("gate")
	gate_b.collision_layer = 0
	var t := create_tween().set_parallel()
	t.tween_property(gate_d,"scale:x",gate_d.scale.x*.12,1.3).set_trans(Tween.TRANS_QUAD)
	t.tween_property(gate_d,"modulate",Color(.5,.5,.6,1),1.3)
	await t.finished
	lock(false)
	G.save()
	G.main.hud.hint("A way back to the village","")
func flare_light(p: Vector2, k: float) -> void:
	var l := FX.light(Color(1,.70,.42), 3.4, 900*k)
	l.position = p
	add_child(l)
	Water.drop(p,1.0*k,760.0*k,1.3,56.0,.8)
	var g := FX.glow(Color(1,.74,.45,.9), 420*k)
	g.position = p
	g.z_index = 21
	add_child(g)
	var t := create_tween().set_parallel()
	t.tween_property(g,"modulate:a",0.0,.6)
	t.tween_property(l,"energy",0.0,1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(func(): l.queue_free(); g.queue_free())
	FX.gust = maxf(FX.gust,.5)
	if G.skill("l3"):
		var d := Dawn.new()
		d.position = Vector2(p.x, pl.position.y)
		d.w = self
		d.z_index = 5
		add_child(d)
func flare_at(p: Vector2, r: float, dmg: int) -> void:
	for i in flowers.size():
		if flowers[i].position.distance_to(p) < r+220:
			flowers[i].open()
			G.set_flag("flower%d" % i)
	for id in lamps:
		if Vector2(lamps[id].p.x-p.x,(lamps[id].p.y-p.y)*.5).length() < r:
			light_lamp(id)
	hit_enemies(p,r,dmg*2,pl)
	for e in enemies:   # whatever is left of them runs from the light
		if is_instance_valid(e) and e.alive and (e.position+Vector2(0,-80)).distance_to(p) < r*1.5:
			e.scare(p)
	deep.flared(p,r)
	flame.flared(p,r)
	if zone == "crypt":
		crypt.shaken(p,.5)
	if keeper and is_instance_valid(keeper):
		keeper.flared(p,r)
func hit_enemies(p: Vector2, r: float, dmg: int, _src) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.alive and (e.position+Vector2(0,-80)).distance_to(p) < r:
			e.damage(dmg,p)
func drip(p: Vector2) -> void:
	var s := FX.glow(Color(.7,.8,1,.8), 5)
	s.position = p
	s.z_index = 6
	fxroot.add_child(s)
	var g := gy(p.x) if pl.is_on_floor() else p.y+70
	var t := create_tween()
	t.tween_property(s,"position:y",pl.position.y,.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func(): s.queue_free(); Snd.play("drip",-16,1.3))
func mill_door() -> void:
	if not G.flag("flare"):
		Snd.play("lever",-6)
		G.main.hud.hint("Too dark to read the rings. Warm the lantern at the hearth first.","")
		return
	if G.flag("millopen"):
		await go_mill()
		return
	lock()
	pl.act.play("interact",26,false)
	await Pz.tell("mill" if not G.flag("saw_mill") else ("mill2" if G.flag("read_stone_1") and G.flag("read_stone_4") and G.flag("read_stone_6") else "mill0"))
	G.set_flag("saw_mill")
	if G.qstep("main") >= 3:
		G.quest("main",5)
	var ok: bool = await G.main.moonlock()
	if ok:
		G.set_flag("millopen")
		Snd.play("mill")
		FX.shake(.5)
		FX.buzz(120,.6)
		create_tween().tween_property(lk.door_glow,"modulate:a",.8,1.6)
		await get_tree().create_timer(1.4).timeout
		lock(false)
		G.save()
		await go_mill()
		return
	lock(false)
func go_mill() -> void:
	## the first time the way down goes over the mill race. After that the boards are gone, and somebody has left a rope
	if G.flag("race"):
		await go_crypt()
		return
	lock()
	Snd.play("stone",-4)
	await G.main.wipe(func(): race.enter(); G.d.cp = "mill")
	lock()
	if not G.flag("race_in"):
		G.set_flag("race_in")
		await Pz.tell("race_in")
	lock(false)
	G.save()
func go_crypt() -> void:
	lock()
	Snd.play("stone",-4)
	await G.main.wipe(func(): pl.place(Vector2(20230,-2)); pl.face = 1; if G.d.cp != "crypt" and not G.has("brooch"): G.d.cp = "crypt")
	G.quest("main",6)
	lock(true)
	if not G.flag("crypt_in"):
		G.set_flag("crypt_in")
		await G.main.dlg.play("crypt_in")
	lock(false)
	G.save()
func press_plate() -> void:
	plate_on = true
	crate.locked = true
	G.set_flag("plate")
	await get_tree().create_timer(.3).timeout
	open_crypt_gate(false)
	G.save()
func open_crypt_gate(inst: bool) -> void:
	plate_on = true
	crate.locked = true
	crypt_gate_b.collision_layer = 0
	if inst:
		crypt_gate.position.y = -330
		return
	Snd.play("gate")
	create_tween().tween_property(crypt_gate,"position:y",-330.0,1.7).set_trans(Tween.TRANS_BACK)
func turn_mirror(i: int) -> void:
	mirrors[i].k = (mirrors[i].k+1)%4
	mirrors[i].a += 45.0
	Snd.play("mirror",-3,1.0+i*.05)
	pl.act.play("interact",34,false)
	FX.buzz(14,.4)
	crypt.h_beam.t = minf(crypt.h_beam.t,20.0)
	redraw_beam()
const MSOL := [1,3,3,1]
func redraw_beam() -> void:
	var p := Vector2(22600,-760)
	var d := Vector2(0,1)
	var used := []
	var n := 0
	var hit := false
	for b in beam_nodes:
		b.visible = false
	while n < 7:
		var best := 1e9
		var bi := -2
		for i in 4:
			if (i in used and i == used[-1]) or (i == 1 and not crypt.held):
				continue
			var r: Vector2 = mirrors[i].p-p
			var t := r.dot(d)
			if t > 5 and (r-d*t).length() < 12 and t < best:
				best = t
				bi = i
		var er := Vector2(23800,-96)-p
		var et := er.dot(d)
		if et > 5 and (er-d*et).length() < 14 and et < best:
			best = et
			bi = 9
		var L := best if bi > -2 else 620.0
		if d.x > .5 and bi == -2 and p.y > -200.0:
			L = 840.0   # over the empty plinth and into the dark
		if d.y > .5 and bi == -2:
			L = minf(L, maxf(20.0, -p.y))
		beam_nodes[n].set_seg(p, p+d*L, bi == -2)
		n += 1
		if bi == 9:
			hit = true
			break
		if bi == -2:
			break
		used.append(bi)
		p = mirrors[bi].p
		var na := deg_to_rad(mirrors[bi].k*45.0)
		var nn := Vector2(cos(na),-sin(na))
		var nd := (d-2.0*d.dot(nn)*nn)
		if nd.dot(d) < -.9 or absf(d.dot(nn)) < .1:
			break
		d = Vector2(roundf(nd.x*2)/2, roundf(nd.y*2)/2).normalized()
	if eye.has("g"):
		eye.g.modulate.a = 1.0 if hit else .25
		eye.y.lit = 1.0 if hit else .35
	if hit and not G.flag("beam") and G.main and G.main.playing:
		beam_done()
func beam_done() -> void:
	G.set_flag("beam")
	lock()
	await get_tree().create_timer(.5).timeout
	focus = Vector2(23900,-240)
	Snd.play("jingle_item",-4)
	FX.shake(.3)
	FX.burst("flare",fxroot,Vector2(23800,-96),22,70)
	await get_tree().create_timer(.7).timeout
	Snd.play("gate")
	lk.cgate2b.collision_layer = 0
	var t := create_tween()
	t.tween_property(lk.cgate2,"position:y",-330.0,1.6).set_trans(Tween.TRANS_BACK)
	await t.finished
	focus = null
	lock(false)
	G.save()
func brooch() -> void:
	lock()
	pl.act.play("kneel",22,false)
	await get_tree().create_timer(.6).timeout
	await G.main.dlg.play("brooch")
	G.give("brooch",false)
	G.shard("m3b")
	await G.main.ability("Moth Step","For one breath you are not really here. Step through danger, on the ground or in the air.","dash")
	lock(false)
	G.save()
func go_cistern() -> void:
	lock()
	Snd.play("stone",-4)
	await G.main.wipe(func(): pl.place(Vector2(34120,-2)); pl.face = 1; G.d.cp = "cistern")
	lock(true)
	if not G.flag("cist_in"):
		G.set_flag("cist_in")
		G.quest("main",7)
		await G.main.dlg.play("cist_in")
	lock(false)
	G.save()
func trap_at(x: float, y: float) -> void:
	var tp := Hunt.Trap.new()
	tp.w = self
	tp.position = Vector2(x,y)
	add_child(tp)
	traps.append(tp)
func go_wood() -> void:
	lock()
	pl.act.play("climb",16,false)
	await G.main.wipe(func(): pl.place(Vector2(3950,gy(3950)-2)); pl.face = 1; if G.d.cp in ["crypt","house","village","start","cistern"]: G.d.cp = "woodin")
	lock(true)
	if not G.flag("wood_in"):
		G.set_flag("wood_in")
		G.quest("main",8)
		await G.main.dlg.play("wood_in")
	lock(false)
	G.save()
func ring(i: int, hand_ := true) -> void:
	var b = bells[i]
	Snd.play("bell_%d" % (i+1),1.0,1.0,0.0)
	noise(Vector2(b.x,b.y),1500)
	b.v += 5.2*pl.face
	b.g.pulse()
	FX.shake(.10)
	FX.buzz(30,.5)
	FX.burst("flare",fxroot,Vector2(b.x,b.y-240),6,10)
	G.main.wave(Vector2(b.x,b.y-240),.5)
	if hand_:
		pl.act.play("interact",34,false)
	if G.flag("bells"):
		return
	await duet.rung(i)
func open_veil() -> void:
	## the song is whole: the light over the chapel door folds up (called by Duet with the controls held)
	G.set_flag("bells")
	focus = Vector2(8290,-330)
	Snd.play("jingle_item",-2)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	Snd.play("stone",-4)
	create_tween().tween_property(veil,"scale",Vector2.ZERO,1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(.05 if G.bot else 1.8).timeout
	veil.visible = false
	focus = null
	await G.main.dlg.play("bells")
	lock(false)
	G.save()
func feather() -> void:
	lock()
	pl.act.play("kneel",22,false)
	await get_tree().create_timer(.6).timeout
	await G.main.dlg.play("feather")
	await G.main.cine.play("memory3")
	G.give("feather",false)
	G.shard("m3")
	G.quest("main",10)
	await G.main.ability("Silver Feather","Press jump again in the air.","jump")
	await deep.enter_dark()
# ------------------------------------------------------------------ finale
func start_chase() -> void:
	lock()
	G.d.cp = "lake"
	G.quest("main",11)
	FX.shake(.4)
	Snd.play("ice_crack")
	await get_tree().create_timer(.7).timeout
	focus = Vector2(pl.position.x-520,-700)
	zoom_t = 1.0
	keeper.appear(Vector2(pl.position.x-800,-480))
	Snd.music("boss",.4)
	Snd.play("keeper_roar")
	FX.shake(.9)
	FX.buzz(200,1.0)
	await get_tree().create_timer(1.5).timeout
	await G.main.dlg.play("chase")
	focus = null
	zoom_t = .96
	lock(false)
	pl.sprint = true
	cam_off = Vector2(-140,0)
	keeper.chase()
	G.main.hud.big("Run.")
func chase_done() -> void:
	pl.sprint = false
	cam_off = Vector2.ZERO
	G.set_flag("chased")
	G.save()
	zoom_t = 1.0
func start_boss() -> void:
	lock()
	G.quest("main",12)
	pl.sprint = false
	cam_off = Vector2.ZERO
	zoom_t = .96
	var a := wall(12980,-1500,-300)
	var b := wall(14760,-1500,-300)
	lk["wa"] = [a,b]
	keeper.position = Vector2(14350,-480)
	keeper.appear(Vector2(14350,-480))
	keeper.act.face = -1
	focus = Vector2(14000,-740)
	Snd.play("keeper_roar")
	FX.shake(.8)
	await get_tree().create_timer(1.2 if not G.flag("boss_seen") else .5).timeout
	if not G.flag("boss_seen"):
		# the talk is only for the first time; after that he is simply waiting
		await G.main.dlg.play("boss")
		G.set_flag("boss_seen")
	focus = null
	lock(false)
	kbar = true
	G.main.hud.boss(true)
	keeper.fight()
func boss_done() -> void:
	G.set_flag("boss")
	G.main.hud.boss(false)
	G.quest("main",13)
	for q in lk.get("wa",[]):
		q.collision_layer = 0
	zoom_t = 1.12
	Snd.music("memory",3.0)
	await get_tree().create_timer(1.0).timeout
	lock()
	await G.main.dlg.play("boss_after")
	lock(false)
	G.save()
func last_fight(again := false) -> void:
	## the real end: the same warden, on black ice, with every drowned hand behind him
	G.set_flag("last")
	G.save()
	zlock = "black"
	zone = ""
	for q in lk.get("wa",[]):
		q.queue_free()
	if keeper and is_instance_valid(keeper):
		for q in keeper.waves:
			q.n.queue_free()
		keeper.queue_free()
	keeper = Keeper.new()
	keeper.w = self
	keeper.last = true
	add_child(keeper)
	pl.act.play("idle",12)
	pl.place(Vector2(13460,-481))
	pl.face = 1.0
	set_zone("black",true)
	zoom_t = .96
	focus = null
	snap_cam()
	lock()
	lk["wa"] = [wall(12980,-1500,-300),wall(14760,-1500,-300)]
	G.main.hud.shown = true
	G.main.playing = true
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	focus = Vector2(14000,-760)
	keeper.appear(Vector2(14220,-480))
	keeper.act.face = -1
	keeper.face = -1
	Snd.play("keeper_roar",3,.75)
	FX.shake(1.0)
	G.main.wave(Vector2(14220,-760))
	await get_tree().create_timer(.05 if G.bot else 1.5).timeout
	if not again:
		await G.main.dlg.play("last")
	focus = null
	lock(false)
	G.main.hud.boss(true)
	keeper.fight()
func last_done() -> void:
	G.main.hud.boss(false)
	lock()
	Snd.music("",2.0)
	focus = pl.position+Vector2(0,-150)
	zoom_t = 1.5
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	await G.main.dlg.play("last_after")
	pl.act.play("kneel",18,false)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	focus = null
	G.main.true_end()
func ending() -> void:
	lock()
	Snd.music("",2.0)
	pl.auto_x = .5
	await get_tree().create_timer(.8).timeout
	pl.auto_x = 0.0
	focus = Vector2(15560,-640)
	zoom_t = 1.5
	await G.main.dlg.play("cross")
	pl.act.play("kneel",18,false)
	await get_tree().create_timer(.8).timeout
	await G.main.finale()
# ================================================================== small node types
class Hand extends Node2D:
	var w: World
	var t := 0.0
	var s: Array = []
	var did := false
	var ice := true
	func _ready() -> void:
		Snd.at("ice_crack" if ice else "stone",position,0,1.2)
		for i in 3:
			var a := Sprite2D.new()
			a.texture = FX.tex("arm")
			a.centered = false
			a.offset = Vector2(-64,-360)
			a.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.5})
			a.scale = Vector2(.40,.0)
			a.position.x = (i-1)*34
			a.rotation = (i-1)*.22
			add_child(a)
			s.append(a)
	func _process(dt: float) -> void:
		t += dt
		if t < .42:
			if randf() < .3:
				FX.burst("ice" if ice else "step",w.fxroot,position,7,3)
		elif not did:
			did = true
			Snd.at("ice_break" if ice else "rockfall",position,0,1.3)
			FX.burst("ice" if ice else "shard",w.fxroot,position,20,34)
			w.gore(position+Vector2(0,-20),0,14)
			FX.shake(.35)
		var u := clampf((t-.42)/.12,0,1)*clampf((1.5-t)/.25,0,1)
		for i in 3:
			s[i].scale.y = .40*u*(1.0+.08*sin(FX.t*19+i*2))
			s[i].rotation = (i-1)*.22+sin(FX.t*13+i)*.10*u
		if u > .6 and absf(w.pl.position.x-position.x) < 52 and w.pl.position.y > position.y-90:
			w.pl.hurt(position)
		if t > 1.55:
			queue_free()
class Plat extends AnimatableBody2D:
	var still := false
	var hw := 150.0
	var spr: Sprite2D
	var dip := 0.0
	var on := 0.0
	var base := 0.0
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		sync_to_physics = false
		base = position.y
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(hw*2,16)
		c.shape = s
		c.position = Vector2(0,8)
		c.one_way_collision = true
		c.one_way_collision_margin = 10
		add_child(c)
	func stood(_p) -> void:
		on = .1
	func no_ledge() -> void:
		pass
	func _process(dt: float) -> void:
		if spr == null or still:
			return
		on -= dt
		dip = lerpf(dip, 5.0 if on > 0 else 0.0, 1.0-exp(-dt*9.0))
		spr.position.y = dip+sin(FX.t*.9+position.x)*1.2
class Flower extends AnimatableBody2D:
	var w: World
	var o := false
	var bud: Sprite2D
	var op: Sprite2D
	var c: CollisionShape2D
	var l: PointLight2D
	var dip := 0.0
	var on := 0.0
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		sync_to_physics = false
		c = CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(236,16)
		c.shape = s
		c.position = Vector2(0,8)
		c.one_way_collision = true
		c.disabled = true
		add_child(c)
		bud = w.prop("flower_bud",0,98,1.05,-1,false,.02,1.4,false,self)
		w.emis("flower_bud",bud,1.2,.3)
		op = w.prop("flower_open",0,98,1.05,-1,false,0.0,1.5,false,self)
		w.emis("flower_open",op,1.1,.1)
		op.visible = false
		l = FX.light(Color(.5,.7,1),.35,240)
		l.position.y = -20
		add_child(l)
	func no_ledge() -> void:
		pass
	func open(inst := false) -> void:
		if o:
			return
		o = true
		op.visible = true
		bud.visible = false
		c.set_deferred("disabled", false)
		var k := op.scale
		if inst:
			l.energy = 1.0
			return
		op.scale = k*Vector2(.15,.5)
		Snd.play("flower",0,randf_range(.9,1.15))
		FX.burst("petal",w.fxroot,position,22,26)
		var t := create_tween().set_parallel()
		t.tween_property(op,"scale",k,.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		t.tween_property(l,"energy",1.0,.7)
	func stood(_p) -> void:
		on = .1
	func _process(dt: float) -> void:
		on -= dt
		dip = lerpf(dip, 9.0 if on > 0 else 0.0, 1.0-exp(-dt*7.0))
		op.position.y = 98+dip+sin(FX.t*1.1+position.x)*2.0
		op.rotation = FX.wind*.03
class Crate extends CharacterBody2D:
	var w: World
	var locked := false
	var push := 0.0
	var snd := 0.0
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 1
		z_index = 3
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(112,116)
		c.shape = s
		c.position = Vector2(0,-58)
		add_child(c)
		w.prop("crate",0,2,1.0,0,false,0.0,1.3,false,self)
	func shove(d: float, _dt: float) -> void:
		if not locked and (d > 0 or position.x > 20500):
			push = d
	func _physics_process(dt: float) -> void:
		velocity.x = move_toward(velocity.x, push*165.0 if not locked else 0.0, 1400*dt)
		velocity.y = minf(velocity.y+2400*dt, 900)
		push = 0
		move_and_slide()
		snd -= dt
		if absf(velocity.x) > 40 and snd < 0:
			snd = .42
			Snd.play("stone",-20,1.7)
			FX.burst("step",w.fxroot,position+Vector2(-signf(velocity.x)*50,-4),6)
class Glyph extends Node2D:
	var phase := 1
	var r := 18.0
	var lit := .7
	var p := 0.0
	var bad := 0.0
	var col := Color(.65,.82,1)
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
	func pulse() -> void:
		p = 1.0
	func wrong() -> void:
		bad = 1.0
	func _process(dt: float) -> void:
		p = maxf(0,p-dt*1.1)
		bad = maxf(0,bad-dt*1.4)
		queue_redraw()
	func _draw() -> void:
		var c := col.lerp(Color(1,.25,.2),bad)
		var a := clampf(lit*(.65+.12*sin(FX.t*2.0+phase))+p*1.2,0,2.0)
		c = c*a
		c.a = 1
		UI.dot(self,Vector2.ZERO,r*2.6,Color(c.r*.6,c.g*.7,c.b,.40))
		World.draw_moon(self,Vector2.ZERO,r,phase,c)
		if p > 0:
			UI.dot(self,Vector2.ZERO,r*(1.8+(1.0-p)*4.0),Color(c.r,c.g,c.b,p*.7))
static func draw_moon(ci: CanvasItem, o: Vector2, r: float, ph: int, c: Color) -> void:
	Liquid.moon(ci,o,r,float(posmod(ph,8)),c)
class WallShadow extends Sprite2D:
	var src: Sprite2D
	var w: World
	var m: ShaderMaterial
	func _ready() -> void:
		texture = (src.texture as CanvasTexture).diffuse_texture
		centered = false
		offset = src.offset
		scale = src.scale*1.03
		z_index = -18
		light_mask = 0
		m = FX.mat("shade",{"k":.5,"soft":2.4})
		material = m
	func _process(_dt: float) -> void:
		if not is_instance_valid(src):
			queue_free()
			return
		visible = w.casts > 1 and absf(src.position.x-w.cam_pos.x) < 1300 and w.pl != null
		if not visible:
			return
		var l: Vector2 = w.pl.act.lan.global_position if w.pl.act.lan else w.pl.position
		var d := src.position+Vector2(0,-90)-l
		var on := 1.0 if w.pl.act.lantern_on else .25
		var k := clampf(1.0-d.length()/760.0,0,1)*on
		position = src.position+Vector2(lerpf(16.0,clampf(d.x*.16,-58,58),k),lerpf(4.0,clampf(d.y*.05,-14,14),k))
		m.set_shader_parameter("k",lerpf(.46,.74,k))
		m.set_shader_parameter("soft",lerpf(3.0,2.0,k))
class FoeShadow extends Sprite2D:
	## whatever hunts her is thrown huge on the wall by her own lantern before it reaches her
	var a: Actor
	var w: World
	var m: ShaderMaterial
	func _ready() -> void:
		texture = a.A.tex.diffuse_texture
		centered = false
		region_enabled = true
		z_index = -17
		light_mask = 0
		m = FX.mat("shade",{"k":0.0,"soft":2.0})
		material = m
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func _process(_dt: float) -> void:
		visible = w.casts > 1 and w.zone in World.INDOOR and a.is_visible_in_tree() and w.pl != null and w.pl.act.lantern_on
		if not visible:
			return
		var l: Vector2 = w.pl.act.lan.global_position
		var d := a.global_position-l
		var k := clampf(1.0-absf(d.x)/620.0,0,1)
		if k <= .02:
			visible = false
			return
		texture = a.spr.texture.diffuse_texture
		region_rect = a.spr.region_rect
		offset = a.spr.offset
		var g := 1.12+.42*k
		scale = a.spr.scale*g
		global_position = a.global_position+Vector2(clampf(d.x*.42,-190,190),10.0)
		m.set_shader_parameter("k",.70*smoothstep(0.0,.35,k))
class Beam extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var fade := false
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
	func set_seg(p: Vector2, q: Vector2, f: bool) -> void:
		a = p
		b = q
		fade = f
		visible = true
		queue_redraw()
	func _process(_dt: float) -> void:
		if visible:
			queue_redraw()
	func _draw() -> void:
		# a soft round shaft, not a ruled line
		var n := (b-a).normalized().orthogonal()
		var w := 1.0+.05*sin(FX.t*1.7)
		var tx := FX.tex("light")
		for q in [[210.0,.07],[96.0,.17],[38.0,.34],[11.0,.62]]:
			var c := Color(.56,.74,1.0,1.0)*float(q[1])
			var e := Color(0,0,0,0) if fade else c
			draw_polygon(PackedVector2Array([a+n*q[0]*w,b+n*q[0]*w,b-n*q[0]*w,a-n*q[0]*w]),PackedColorArray([c,e,e,c]),PackedVector2Array([Vector2(.5,.02),Vector2(.5,.02),Vector2(.5,.98),Vector2(.5,.98)]),tx)
		for i in 9:
			var t := fposmod(i*.111+FX.t*.05*(1+i%3),1.0)
			var p := a.lerp(b,t)+n*sin(FX.t+i*2.0)*12.0
			UI.dot(self,p,5.0+3.0*sin(i*2.7),Color(.8,.9,1,.65*(1.0-t if fade else 1.0)))
		# the light gathers where it touches glass
		UI.dot(self,a,120.0*w,Color(.56,.74,1.0,.34))
		if not fade:
			UI.dot(self,b,150.0*w,Color(.56,.74,1.0,.42))
			UI.dot(self,b,46.0,Color(.92,.97,1.0,.70))
class Cast extends Sprite2D:
	## the figure's own animated silhouette, thrown on the ground by the moon; it slides and fades as she leaves the floor
	var a: Actor
	var w: World
	var dot: Sprite2D
	var m: ShaderMaterial
	var rf: Sprite2D
	func _ready() -> void:
		centered = false
		region_enabled = true
		texture = a.A.tex.diffuse_texture
		m = FX.mat("cast",{"hgt":maxf(120.0,float(a.A.anims.values()[0].f[0][3]))})
		material = m
		z_index = -1
		light_mask = 0
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func _process(_dt: float) -> void:
		var p := a.global_position
		if absf(p.x-w.cam_pos.x) > 1500:
			visible = false
			return
		var g := w.gy(p.x,p.y)
		var h := g-p.y
		var f := clampf(1.0-h/320.0,0,1)*w.shk
		visible = w.casts > 0 and f > .02 and a.is_visible_in_tree()
		if rf and not visible:
			rf.visible = false
		dot.position.y = h+3.0
		dot.modulate.a = .72*clampf(1.0-h/260.0,0,1)
		if not visible:
			return
		texture = a.spr.texture.diffuse_texture
		region_rect = a.spr.region_rect
		offset = a.spr.offset
		var s := a.spr.scale
		var sl := (w.gy(p.x+30,p.y)-w.gy(p.x-30,p.y))/60.0
		if absf(sl) > .8:
			sl = 0.0
		if rf == null:
			rf = Sprite2D.new()
			rf.centered = false
			rf.region_enabled = true
			rf.texture = texture
			rf.material = FX.mat("refl",{"hgt":float(m.get_shader_parameter("hgt"))*.20})
			rf.z_index = -1
			rf.light_mask = 0
			rf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			get_parent().add_child(rf)
		var wk := w.shine(p.x)
		rf.visible = w.casts > 1 and wk > .02
		if rf.visible:
			rf.texture = texture
			rf.region_rect = region_rect
			rf.offset = offset
			rf.transform = Transform2D(Vector2(s.x,s.x*sl),Vector2(0,-s.y*.62),Vector2(0,h*2.0+4.0))
			rf.material.set_shader_parameter("k",f*wk)
			rf.material.set_shader_parameter("dry",{"village":1.0,"lake":.6,"black":.5}.get(w.zone,0.0))
		transform = Transform2D(Vector2(s.x,s.x*sl),Vector2(s.y*w.shdir,-s.y*.30),Vector2(-h*w.shdir*.6,h+2.0))
		m.set_shader_parameter("k",f*.62)
class Prints extends Node2D:
	## wet footprints: she has been in the lake
	var w: World
	var P: Array = []
	var side := 1.0
	func add(p: Vector2, f: float, surf: String) -> void:
		if w.zone == "village" and Wind.pool(p+Vector2(f*4,2)) > .55:
			Water.drop(p+Vector2(f*4,4),.26,110.0,1.0,10.0)      # a step into standing water
		side = -side
		P.append({"p":p+Vector2(f*4,6+side*5),"f":f,"t":FX.t,"s":surf})
		if P.size() > 46:
			P.pop_front()
	func _process(_d: float) -> void:
		if P.size() > 0:
			queue_redraw()
	func _draw() -> void:
		for q in P:
			var a: float = clampf(1.0-(FX.t-q.t)/18.0,0,1)
			if a <= 0 or absf(q.p.x-w.cam_pos.x) > 1200:
				continue
			var sl := atan2(w.gy(q.p.x+20,q.p.y)-w.gy(q.p.x-20,q.p.y),40.0)
			var dk := Color(.012,.010,.022,.62*a) if q.s != "snow" else Color(.10,.07,.12,.55*a)
			draw_set_transform(q.p,sl,Vector2(1.0,.30))
			draw_circle(Vector2(5*q.f,0),7.5,dk)
			draw_circle(Vector2(-7*q.f,0),5.0,dk)
			draw_circle(Vector2(5*q.f,-3),3.6,Color(.85,.34,.32,.20*a))
			draw_circle(Vector2(-7*q.f,-2),2.2,Color(.85,.34,.32,.16*a))
		draw_set_transform(Vector2.ZERO)
class WinFig extends Node2D:
	## someone stands behind the curtain, then does not
	var w: World
	var r: Rect2
	var base: Vector2
	var dirn := 1.0
	var wake := 500.0
	var u := 0.0
	var gone := false
	var tm := 0.0
	func _ready() -> void:
		light_mask = 0
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func _process(dt: float) -> void:
		if w.pl == null:
			return
		position = base
		position.x += (w.cam_pos.x-base.x)*w.yard_par(-14)
		r.position.x = r.position.x
		var d := absf(w.pl.position.x-(r.position.x+r.size.x/2))
		var want := 1.0 if d < wake and d > 130 and not gone else 0.0
		if u > .9:
			tm += dt
		if (d <= 130 or tm > 5.0) and u > .5 and not gone:
			gone = true
			Snd.at("creak",Vector2(r.position.x,-100),-6,1.3)
			FX.buzz(30,.35)
		if d > 1300:
			gone = false
			tm = 0.0
		u = move_toward(u,want,dt*(.42 if want > u else 1.6))
		if u > .01 or visible:
			queue_redraw()
		visible = u > .01
	func _draw() -> void:
		var o := Vector2(r.position.x-base.x,r.position.y)
		var W := r.size.x
		var H := r.size.y
		var cx := o.x+W*.5-dirn*W*(1.0-smoothstep(0,1,u))*1.1+sin(FX.t*.8)*1.5
		var c := Color(.045,.018,.016,.93)
		var hy := o.y+H*.40
		var k := H/108.0
		var P := PackedVector2Array()
		for i in 13:
			var a := PI+PI*i/12.0
			P.append(Vector2(cx+cos(a)*15*k,hy+sin(a)*19*k))
		P.append_array([Vector2(cx+16*k,hy+22*k),Vector2(cx+33*k,hy+36*k),Vector2(cx+36*k,o.y+H),Vector2(cx-36*k,o.y+H),Vector2(cx-33*k,hy+36*k),Vector2(cx-16*k,hy+22*k)])
		var rc := PackedVector2Array([o,o+Vector2(W,0),o+Vector2(W,H),o+Vector2(0,H)])
		for q in Geometry2D.intersect_polygons(P,rc):
			UI.poly(self,q,c)
		if u > .95:
			for s in [-1,1]:
				draw_circle(Vector2(cx+s*5.5*k,hy-2*k),1.5*k,Color(1,.35,.22,.9*clampf((tm-.8)*2.0,0,1)))
		draw_rect(Rect2(o.x+W*.5-2,o.y,4,H),Color(.05,.035,.035))
		draw_rect(Rect2(o.x,o.y+H*.45,W,4),Color(.05,.035,.035))
class SlowDoor extends Node2D:
	## the neighbour's door: it opens by itself, something looks out, it slams
	var w: World
	var o := 0.0
	var done := false
	var snd := false
	var face: Sprite2D
	const W := 92.0
	const H := 200.0
	func _ready() -> void:
		light_mask = 0
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func _process(dt: float) -> void:
		if w.pl == null:
			return
		var d := absf(w.pl.position.x-position.x)
		visible = o > .003
		if done:
			o = move_toward(o,0.0,dt*7.0)
			queue_redraw()
			return
		if d < 640 and w.pl.position.y > -200:
			o = move_toward(o,1.0,dt*.23)
		if o > .02 and not snd:
			snd = true
			Snd.at("creak",position,2,.55)
		if o > .55 and int(FX.t*2.0)%7 == 0 and randf() < .02:
			Snd.at("whisper",position,-4)
		if o > .30 and d < 150:
			done = true
			w.bang()
		queue_redraw()
	func _draw() -> void:
		var g := smoothstep(0,1,o)*W*.72
		draw_rect(Rect2(W/2-g,-H,g,H),Color(.004,.003,.006))
		var a := clampf((o-.55)*2.4,0,1)
		if a > 0:
			var c := Vector2(W/2-g*.45,-H*.66+sin(FX.t*.7)*2)
			draw_set_transform(c,.10+.05*sin(FX.t*.5),Vector2(.80,1.0))
			draw_circle(Vector2.ZERO,19,Color(.60,.55,.56,a*.85))
			draw_circle(Vector2(3,-3),15,Color(.80,.75,.74,a*.8))
			draw_circle(Vector2(-7,-3),3.6,Color(0,0,0,a))
			draw_circle(Vector2(7,-3),3.6,Color(0,0,0,a))
			draw_line(Vector2(-5,10),Vector2(6,9),Color(.35,.02,.03,a),1.8)
			draw_set_transform(Vector2.ZERO)
			for i in 4:
				draw_line(Vector2(W/2-g-3,-H*.46+i*7),Vector2(W/2-g+9,-H*.47+i*7),Color(.62,.56,.57,a),4.0)
		var e := W/2-g
		draw_colored_polygon(PackedVector2Array([Vector2(-W/2,-H),Vector2(e,-H-g*.05),Vector2(e,g*.05),Vector2(-W/2,0)]),Color(.030,.024,.032))
		for i in 4:
			var x := lerpf(-W/2,e,(i+1)/5.0)
			draw_line(Vector2(x,-H+4),Vector2(x,-3),Color(.012,.010,.016),2.0)
		draw_line(Vector2(e,-H-g*.05),Vector2(e,g*.05),Color(.085,.072,.080),3.0)
class Crows extends Node2D:
	## they leave before you do
	var w: World
	var n := 4
	var B: Array = []
	var up := false
	var t := 0.0
	func _ready() -> void:
		light_mask = 0
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		for i in n:
			B.append({"p":Vector2((i-n/2.0)*34+randf_range(-9,9),randf_range(-5,5)),"v":Vector2.ZERO,"f":1.0 if randf() < .5 else -1.0,"s":randf_range(.8,1.2),"d":randf_range(0,.35),"h":randf()*9.0})
	func _process(dt: float) -> void:
		if w.pl == null or absf(global_position.x-w.cam_pos.x) > 1600 and not up:
			return
		if not up and absf(w.pl.position.x-position.x) < 300 and absf(w.pl.position.y-position.y) < 520:
			up = true
			Snd.at("crow",position,0,randf_range(.85,1.05))
			FX.buzz(40,.4)
			FX.burst("petal",w.fxroot,position,20,6)
		if up:
			t += dt
			for b in B:
				if t < b.d:
					continue
				if b.v == Vector2.ZERO:
					b.f = signf(position.x-w.pl.position.x+.1)
					b.v = Vector2(b.f*randf_range(180,380),randf_range(-330,-210))
				b.v.y -= dt*70.0
				b.v.x += dt*b.f*140.0
				b.p += b.v*dt
			if t > 5.0:
				queue_free()
				return
		queue_redraw()
	func _draw() -> void:
		for b in B:
			if b.v != Vector2.ZERO:
				Birds.crow(self,b.p+Vector2(0,-18),b.s*.62,b.f,Birds.beat(FX.t*3.4+b.h),-.30 if b.v.y < -60.0 else -.05)
			else:   # they look about, and one of them has seen you
				var q := fposmod(FX.t*.23+b.h,1.0)
				var see: bool = w.pl != null and absf(w.pl.position.x-position.x) < 520.0
				var f: float = signf(w.pl.position.x-position.x+.1) if see else (b.f if q < .6 else -b.f)
				Birds.crow(self,b.p+Vector2(0,10),b.s*.60,f,8 if see else (9 if q > .32 and q < .44 else (10 if q > .80 and q < .84 else (11 if q > .5 else 8))))
class FogFig extends Node2D:
	## a woman far back in the mist. Look away, and she was never there
	var w: World
	var who := "weeper"
	var a: Actor
	var st := 0
	var k := 0.0
	var seen := 0.0
	func _process(dt: float) -> void:
		if w.pl == null or st == 2:
			return
		var dx := position.x-w.pl.position.x
		var facing := signf(dx) == signf(w.pl.face)
		if st == 0:
			if absf(dx) < 900 and absf(dx) > 380 and facing:
				st = 1
				a = Actor.new(who,.92)
				a.face = -signf(dx)
				add_child(a)
				a.mat.set_shader_parameter("gain",.34)
				a.modulate = Color(1,1,1,0)
				if who == "elodie":
					a.mat.set_shader_parameter("gain",.5)
			return
		k = move_toward(k,.62,dt*.5)
		a.modulate.a = k
		if k > .4 and facing:
			seen += dt
		if (seen > .7 and not facing) or absf(dx) < 270 or absf(dx) > 1300:
			st = 2
			a.queue_free()
			if seen > .3:
				Snd.at("child",position,-6,.92)
				FX.buzz(45,.4)
				FX.burst("smoke",w.fxroot,position+Vector2(0,-90),-11,10)
class Swing extends Node2D:
	## a lantern on a chain: a real pendulum driven by the wind, and by whoever runs past
	var w: World
	var len := 40.0
	var lit := true
	var arm := false
	var a := 0.0
	var v := 0.0
	var s: Sprite2D
	var l: PointLight2D
	var g: Sprite2D
	var snd := 0.0
	func _ready() -> void:
		s = Sprite2D.new()
		s.texture = FX.tex("lantern")
		s.material = FX.mat("env",{"use_nrm":0.0,"gain":1.3})
		s.scale = Vector2.ONE*.30*151.0/s.texture.get_width()
		s.offset = Vector2(0,.445*s.texture.get_height())
		add_child(s)
		if lit:
			g = FX.glow(Color(1,.56,.24,.42),52)
			add_child(g)
			l = FX.light(Color(1,.58,.28),.75,330)
			add_child(l)
			w.amb_l.append(l)
			l.set_meta("g",g)
			l.set_meta("e",.75)
			var e := Sprite2D.new()
			e.texture = FX.tex("lantern_e")
			e.material = FX.mat("glow",{"power":1.6,"flick":.15})
			e.offset = s.offset
			s.add_child(e)
	func _process(dt: float) -> void:
		if w.pl == null or absf(position.x-w.cam_pos.x) > 1300:
			return
		var d := w.pl.position-position
		var push := 0.0
		if absf(d.x) < 90 and d.y > len and d.y < len+380:
			push = w.pl.velocity.x*.006
		v += (-sin(a)*980.0/(len+30.0)-v*.55+FX.local_wind(position.x)*2.6+push)*dt
		a = clampf(a+v*dt,-1.1,1.1)
		var e := Vector2(-sin(a),cos(a))*-1.0*Vector2(1,-1)*len
		e = Vector2(sin(a),cos(a))*len
		s.position = e
		s.rotation = -a
		if lit:
			g.position = e+Vector2(sin(a),cos(a))*34
			l.position = g.position
		snd -= dt
		if absf(v) > 1.5 and snd < 0:
			snd = randf_range(2.5,5.0)
			Snd.at("creak",position,-15,1.9)
		queue_redraw()
	func _draw() -> void:
		var iron := Color(.046,.049,.066)
		if arm:
			# a forged bracket bolted to the wall: plate, arm, brace, curl
			draw_rect(Rect2(-47,-14,8,62),iron,true,-1,true)
			draw_line(Vector2(-42,0),Vector2(7,0),iron,5.0,true)
			draw_line(Vector2(-42,40),Vector2(-8,2),iron,3.6,true)
			draw_polyline(PackedVector2Array([Vector2(9,-12),Vector2(13,-7),Vector2(11,-1),Vector2(7,0)]),iron,3.0,true)
			for y in [-8.0,42.0]:
				draw_circle(Vector2(-43,y),2.4,Color(.09,.095,.12),true,-1,true)
		var e := Vector2(sin(a),cos(a))
		draw_line(Vector2.ZERO,e*(len+6.0),Color(.03,.03,.04),2.4,true)
		var n := int(len/7.0)
		for i in n:
			draw_circle(e*(len*(i+.5)/n),2.5 if i%2 == 0 else 1.5,iron,true,-1,true)
class Loose extends RigidBody2D:
	## small crates that tumble when she runs into them. They never block the way
	var w: World
	var sc := .35
	var cd := 0.0
	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		mass = 1.0
		gravity_scale = 1.6
		can_sleep = true
		continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
		angular_damp = 1.6
		linear_damp = .5
		var m := w.meta("crate")
		var k: float = 100.0/m.ppm*sc
		var sz := Vector2(m.w,m.h)*k*.84
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = sz
		c.shape = r
		add_child(c)
		var s := w.prop("crate",0,0,sc,0,false,0.0,2.3,true,self)
		s.position = Vector2(0,sz.y*.5+3)
		s.position.x = (float(m.ox)-m.w*.5)*k
		z_index = 4
		contact_monitor = true
		max_contacts_reported = 1
		body_entered.connect(func(_b): if linear_velocity.length() > 90 and cd < 0: cd = .2; Snd.at("step_wood_1",position,-12,randf_range(1.2,1.6)); FX.burst("step",w.fxroot,position+Vector2(0,10),6))
	func _physics_process(dt: float) -> void:
		cd -= dt
		if w.pl == null:
			return
		var d := position-w.pl.position-Vector2(0,-40)
		if absf(d.x) < 44 and absf(d.y) < 70 and absf(w.pl.velocity.x) > 60 and cd < 0:
			cd = .28
			sleeping = false
			apply_impulse(Vector2(w.pl.velocity.x*.75,-absf(w.pl.velocity.x)*.42-60),Vector2(0,randf_range(-14,6)))
			Snd.at("step_wood_1",position,-8,1.35)
			FX.buzz(10,.2)
		if position.y > 900:
			position = Vector2(position.x,w.gy(position.x)-60)
			linear_velocity = Vector2.ZERO
class Pile extends Node2D:
	## dead leaves lying on the ground; each one lifts, spins and settles
	var w: World
	var L: Array = []
	const N := 26
	func _ready() -> void:
		material = FX.mat("env",{"use_nrm":0.0,"gain":1.5})
		for i in N:
			var x := randfn(0,62)
			L.append({"p":Vector2(x,0),"v":Vector2.ZERO,"r":randf()*TAU,"w":0.0,"g":true,"s":randf_range(4.5,8.5),"c":[Color(.24,.17,.10),Color(.19,.14,.09),Color(.15,.11,.09)][i%3]})
	func _process(dt: float) -> void:
		if w.pl == null or absf(position.x-w.cam_pos.x) > 1300:
			return
		var pp := w.pl.position-position
		var pv := w.pl.velocity
		var gust := FX.local_wind(position.x)
		for q in L:
			if q.g:
				var d: Vector2 = q.p-pp
				if absf(d.x) < 46 and absf(d.y) < 60 and pv.length() > 80:
					q.g = false
					q.v = Vector2(pv.x*randf_range(.15,.65)+randf_range(-60,60),randf_range(-330,-90))
					q.w = randf_range(-9,9)
				elif absf(gust) > .95 and randf() < dt*.9:
					q.g = false
					q.v = Vector2(gust*randf_range(60,190),randf_range(-140,-40))
					q.w = randf_range(-6,6)
			else:
				q.v.x += (gust*150.0-q.v.x)*dt*1.4
				q.v.y += (520.0-q.v.y*5.2)*dt
				q.v.x += sin(FX.t*5.0+q.r)*60.0*dt
				q.p += q.v*dt
				q.r += q.w*dt
				var fy := w.gy(position.x+q.p.x,position.y)-position.y
				if q.p.y >= fy and q.v.y > 0:
					q.p.y = fy+randf_range(-3,5)
					q.g = true
					if absf(q.p.x) > 420:
						q.p.x = randfn(0,60)
						q.p.y = w.gy(position.x+q.p.x,position.y)-position.y
		queue_redraw()
	func _draw() -> void:
		for q in L:
			draw_set_transform(Vector2(q.p.x,(q.p.y if q.p.y != 0.0 else w.gy(position.x+q.p.x,position.y)-position.y)),q.r if not q.g else sin(q.r)*.35,Vector2(1.0,.42 if q.g else .45+.5*absf(sin(q.r*1.7))))
			draw_colored_polygon(PackedVector2Array([Vector2(-q.s,0),Vector2(-q.s*.2,-q.s*.55),Vector2(q.s,0),Vector2(-q.s*.2,q.s*.55)]),q.c)
		draw_set_transform(Vector2.ZERO)
class Drape extends Node2D:
	## hanging cloth: verlet grid pinned along its top edge, stirred by wind and by anyone who walks through it
	var W := 80.0
	var H := 160.0
	var c := Color.WHITE
	var wl: World
	var hit := true
	var P := PackedVector2Array()
	var Q := PackedVector2Array()
	const N := 6
	var M := 9
	var acc := 0.0
	var sd := randf()*9.0
	var tick := 0
	func _ready() -> void:
		material = FX.mat("lit",{"gain":1.0})
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		M = clampi(int(H/22.0),5,14)
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for j in M:
			for i in N:
				P.append(Vector2(i*W/(N-1),j*H/(M-1)))
				Q.append(P[-1])
	func _process(dt: float) -> void:
		var gx := global_position.x
		if absf(gx-FX.cam.x) > 1500:
			return
		acc = minf(acc+dt,.05)
		while acc >= 1.0/60.0:
			acc -= 1.0/60.0
			step()
		queue_redraw()
	func step() -> void:
		var h := 1.0/3600.0
		var wx := FX.local_wind(global_position.x)*900.0
		var t := FX.t
		var pp := Vector2(1e9,0)
		var pv := 0.0
		if hit and wl.pl:
			pp = wl.pl.position-global_position+Vector2(0,-75)
			pv = wl.pl.velocity.x
		for id in range(N,P.size()):
			var i := id%N
			var j := id/N
			var p := P[id]
			var v := (p-Q[id])*.975
			var f := Vector2(wx*(.35+.65*sin(t*1.7+i*.5+j*.35+sd)+.25*sin(t*4.1+j*.8)),1300)
			var d := p-pp
			if absf(d.x) < 58 and absf(d.y) < 95:
				f.x += pv*7.0+signf(d.x+.01)*500.0
			Q[id] = p
			P[id] = p+v+f*h
		var rx := W/(N-1)
		var ry := H/(M-1)
		for it in 3:
			for id in range(N,P.size()):
				var u := id-N
				var e := P[id]-P[u]
				var l := e.length()
				if l > .01:
					var q := e*((l-ry)/l)
					if u < N:
						P[id] -= q
					else:
						P[u] += q*.5
						P[id] -= q*.5
				if id%N > 0:
					e = P[id]-P[id-1]
					l = e.length()
					if l > .01:
						var q2 := e*((l-rx*.86)/l)*.5
						P[id-1] += q2
						P[id] -= q2
	func _draw() -> void:
		var C := PackedColorArray()
		var U := PackedVector2Array()
		var I := PackedInt32Array()
		for j in M:
			for i in N:
				var id := j*N+i
				var a: Vector2 = P[id]-P[maxi(j*N,id-1)] if i > 0 else P[id+1]-P[id]
				var f := clampf(absf(a.x)/(W/(N-1)),.2,1.4)
				var k := (.38+.55*f)*(.80+.24*sin(i*2.4+sd))
				var hem: float = 1.0 if j < M-2 else ([1.0,.0,1.0,.75,.0,1.0][(i+int(sd*7.0))%6] if j == M-1 else 1.0-.35*((i*3+int(sd*5.0))%2))
				var st := 1.0-.55*smoothstep(.45,1.0,float(j)/M)*(.5+.5*sin(i*3.1+sd))
				C.append(Color(c.r*k*1.7*st,c.g*k*1.7*st,c.b*k*1.7*st,hem))
				U.append(Vector2(i*W/(N-1)/190.0,j*H/(M-1)/190.0))
				if j < M-1 and i < N-1:
					I.append_array([id,id+1,id+N,id+1,id+N+1,id+N])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,P,C,U,PackedInt32Array(),PackedFloat32Array(),Actor.fab("fab_wool").get_rid())
class Ribbon extends Node2D:
	var p := PackedVector2Array()
	var q := PackedVector2Array()
	func _ready() -> void:
		material = FX.mat("lit",{"use_nrm":0.0,"gain":1.8})
		for i in 12:
			p.append(Vector2(-i*8.0,i*2.0))
			q.append(p[i])
	func _process(dt: float) -> void:
		var h := minf(dt,.03)
		for i in range(1,12):
			var v := (p[i]-q[i])*.97
			q[i] = p[i]
			p[i] += v+Vector2(FX.local_wind(position.x)*700.0*(1+.6*sin(FX.t*6+i)),520+260*sin(FX.t*5.0+i*.9))*h*h
		for k in 5:
			for i in 11:
				var e := p[i+1]-p[i]
				var c := e*((e.length()-8.0)/maxf(.01,e.length()))
				if i == 0:
					p[1] -= c
				else:
					p[i] += c*.5
					p[i+1] -= c*.5
		queue_redraw()
	func _draw() -> void:
		for i in 11:
			var w := 5.0*(.7+.3*sin(i*.9+FX.t*3.0))
			draw_line(p[i],p[i+1],Color(.20,.38,.85)*(.8+.4*sin(i*.8+FX.t*2.0)),w*2.0,true)
		draw_circle(Vector2.ZERO,7,Color(.24,.42,.9))
class Dawn extends Node2D:
	var w: World
	var t := 3.2
	var tick := 0.0
	var g: Sprite2D
	func _ready() -> void:
		g = FX.glow(Color(1,.6,.3,.55),190)
		g.scale.y *= .28
		add_child(g)
		var e := FX.parts("ember",26)
		e.emission_sphere_radius = 110
		add_child(e)
	func _process(dt: float) -> void:
		t -= dt
		tick -= dt
		g.modulate.a = .55*minf(1,t)
		if tick < 0:
			tick = .8
			w.hit_enemies(position+Vector2(0,-60),170,1,null)
		if t < 0:
			queue_free()
class Pickups extends Node2D:
	const S := {"s1":Vector2(1880,-600),"s2":Vector2(-250,-330),"s3":Vector2(5430,-250),"s6":Vector2(21560,-190),"s7":Vector2(23510,-440),"s8":Vector2(7430,-520),"s10":Vector2(9200,-740),"s11":Vector2(27160,-700),"s12":Vector2(31940,-180)}
	const C := {"c1":Vector2(2180,-590),"c2":Vector2(23900,-500),"c3":Vector2(6120,-300)}
	var w: World
	var n := {}
	func _init(ww: World) -> void:
		w = ww
		z_index = 7
	func _ready() -> void:
		for k in S:
			if not k in G.d.shards:
				n[k] = mk(S[k],true)
		for k in C:
			if not G.flag(k):
				n[k] = mk(C[k],false)
	func mk(p: Vector2, sh: bool) -> Node2D:
		var o := Node2D.new()
		o.position = p
		add_child(o)
		var g := FX.glow(Color(.55,.72,1,.7) if sh else Color(.75,.45,1,.6),70)
		o.add_child(g)
		var s := Sprite2D.new()
		s.name = "s"
		o.add_child(s)
		s.light_mask = 0
		if sh:
			s.texture = FX.tex("moth_a")
			s.material = FX.add_mat()
			s.scale = Vector2.ONE*.34
		else:
			s.texture = FX.tex("leaf")
			s.material = FX.mat("lit",{"use_nrm":0.0,"gain":.35})
			s.scale = Vector2(.9,.42)
			s.rotation = .7
		return o
	func _process(dt: float) -> void:
		var pp := w.pl.position+Vector2(0,-80)
		for k in n.keys():
			var o: Node2D = n[k]
			var base: Vector2 = S[k] if S.has(k) else C[k]
			var d := pp.distance_to(o.position)
			var s: Sprite2D = o.get_node("s")
			if S.has(k):
				s.texture = FX.tex("moth_a" if fposmod(FX.t*7.0,1.0) < .5 else "moth_b")
				s.rotation = sin(FX.t*1.7)*.35
			var tgt := base+Vector2(sin(FX.t*1.3+base.x)*16,cos(FX.t*1.9+base.x)*11)
			if d < 210:
				tgt = tgt.lerp(pp,1.0-d/260.0)
			o.position = o.position.lerp(tgt,1.0-exp(-dt*6.0))
			if G.skill("m2"):
				(o.get_child(0) as Sprite2D).scale = Vector2.ONE*(1.4+.5*sin(FX.t*3.0))
			if d < 78 and w.pl.st != "dead":
				Snd.play("shard")
				FX.burst("moth",w.fxroot,o.position,22,18)
				FX.buzz(20,.4)
				o.queue_free()
				n.erase(k)
				if S.has(k):
					G.shard(k)
				else:
					G.set_flag(k)
					G.d.crows += 1
					G.give("crow",false)
					G.toast.emit("item","A black feather","%d / 3" % G.d.crows)
					if G.qstep("crows") >= 0 and G.d.crows >= 3:
						G.quest("crows",1)
				G.save()
