class_name Wind extends Node2D
## The air over the land, one per world. It keeps three things that every shader of the scenery reads:
## the tracks people leave in grass and mist (wake), where the moonlight gets past the roofs (land), and the mood of the picture in each place.
var w: World
const N := 256
const CELL := 11.0
var b := PackedFloat32Array()
var v := PackedFloat32Array()
var i0 := 0
var lo := N
var hi := -1
var tex: ImageTexture
var pc := Vector2.INF
var mb := Vector2.ZERO
var cur := {}
## what the picture feels like in each place. b: bloom, p: brush, l: fog in the blacks, g: grain, h: colour of the haze and how much of it, r: rays
const MOOD := {
	"village":{"b":1.15,"p":.75,"l":Color(.012,.017,.030),"g":.034,"h":Color(.082,.108,.166,.80)},
	"wood":{"b":1.20,"p":.80,"l":Color(.010,.019,.028),"g":.036,"h":Color(.064,.098,.142,1.0)},
	"chapel":{"b":1.25,"p":.80,"l":Color(.013,.017,.032),"g":.036,"h":Color(.088,.108,.172,.95)},
	"lake":{"b":1.15,"p":.75,"l":Color(.016,.015,.026),"g":.038,"h":Color(.110,.098,.140,.80)},
	"crypt":{"b":1.35,"p":.80,"l":Color(.008,.013,.022),"g":.036,"h":Color(.040,.060,.096,.75)},
	"cistern":{"b":1.35,"p":.80,"l":Color(.007,.015,.025),"g":.036,"h":Color(.034,.062,.096,.85)},
	"house":{"b":1.45,"p":.80,"l":Color(.014,.012,.016),"g":.034,"h":Color(.062,.046,.052,.35)},
	"inn":{"b":1.45,"p":.80,"l":Color(.015,.012,.015),"g":.034,"h":Color(.062,.046,.048,.35)},
	"attic":{"b":1.40,"p":.80,"l":Color(.010,.014,.026),"g":.034,"h":Color(.040,.050,.080,.45)},
	"spirit":{"b":1.60,"p":.60,"l":Color(.002,.003,.007),"g":.040,"h":Color(.05,.07,.11,.0)},
	"castle":{"b":1.90,"p":.85,"l":Color(.018,.009,.015),"g":.038,"h":Color(.092,.038,.056,.80)},
	"keep":{"b":2.00,"p":.85,"l":Color(.012,.012,.022),"g":.038,"h":Color(.05,.07,.11,.0)},
	"under":{"b":1.50,"p":.85,"l":Color(.008,.015,.026),"g":.036,"h":Color(.036,.066,.108,.90)},
	"roof":{"b":1.50,"p":.80,"l":Color(.017,.012,.024),"g":.038,"h":Color(.092,.050,.076,.90)},
	"black":{"b":1.40,"p":.75,"l":Color(.014,.009,.016),"g":.040,"h":Color(.080,.040,.060,.80)}}
static func q() -> float:
	## 0.0 the smallest phone .. 1.0 everything on
	return clampf(float(G.call("q")) if G.has_method("q") else float(G.cfg.quality)/3.0,0.0,1.0)
func _ready() -> void:
	b.resize(N)
	v.resize(N)
	b.fill(0.0)
	v.fill(0.0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	tex = ImageTexture.create_from_image(shot())
	RenderingServer.global_shader_parameter_set("wake_tex",tex.get_rid())
	RenderingServer.global_shader_parameter_set("wake_o",Vector3(0,1.0/(N*CELL),1.0))
func _exit_tree() -> void:
	off()
func off() -> void:
	RenderingServer.global_shader_parameter_set("land_o",Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("wake_o",Vector3.ZERO)
	if G.main and G.main.pm:
		G.main.pm.set_shader_parameter("mblur",Vector2.ZERO)
func shot() -> Image:
	var B := PackedByteArray()
	B.resize(N)
	for i in N:
		B[i] = int(clampf(b[i]*.5+.5,0,1)*255.0)
	return Image.create_from_data(N,1,false,Image.FORMAT_R8,B)
# ------------------------------------------------------------------ moonlight and ground
const LC := 10.0
const LANDS := {"out":[-1200.0,9960.0],"ice":[8640.0,17000.0],"crypt":[19800.0,24760.0],"cistern":[33950.0,39800.0],"castle":[51900.0,55480.0],"roof":[55440.0,57500.0],"house":[26950.0,29060.0],"inn":[29950.0,32060.0],"under":[69900.0,75660.0],"attic":[41900.0,43600.0]}
const WHICH := {"village":"out","wood":"out","chapel":"out","lake":"ice","black":"ice"}
var lands := {}
func bake() -> void:
	## walk every road once and note, every ten centimetres, how much of the sky the roofs and crowns leave open, and how high the ground is
	for z in LANDS:
		var x0_: float = LANDS[z][0]
		var n := int((LANDS[z][1]-x0_)/LC)
		var L := PackedFloat32Array()
		L.resize(n)
		L.fill(1.0)
		if z in ["out","ice"]:
			for q in w.solids:
				var x0: float = q[0]
				var x1: float = q[1]
				var k: float = q[2]
				var sf: float = q[3]
				for i in range(maxi(0,int((x0-sf-x0_)/LC)),mini(n,int((x1+sf-x0_)/LC)+1)):
					var x := x0_+(i+.5)*LC
					var e := smoothstep(x0-sf,x0+sf*.35,x)*(1.0-smoothstep(x1-sf*.35,x1+sf,x))
					L[i] = minf(L[i],1.0-k*e)
		var B := PackedByteArray()
		B.resize(n*4)
		for i in n:
			B.encode_half(i*4,L[i])
			B.encode_half(i*4+2,w.gy(x0_+(i+.5)*LC))
		lands[z] = ImageTexture.create_from_image(Image.create_from_data(n,1,false,Image.FORMAT_RGH,B))
func mood(z: String) -> void:
	var m: Dictionary = MOOD.get(z,MOOD.crypt)
	cur = m
	var k: String = WHICH.get(z,z)
	if lands.has(k):
		RenderingServer.global_shader_parameter_set("land_tex",lands[k].get_rid())
		RenderingServer.global_shader_parameter_set("land_o",Vector3(LANDS[k][0],1.0/(LANDS[k][1]-LANDS[k][0]),1.0))
	else:
		RenderingServer.global_shader_parameter_set("land_o",Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("hazec",m.h)
	if w is Stage or G.main == null:
		return
	var p: ShaderMaterial = G.main.pm
	p.set_shader_parameter("bloom",m.b)
	p.set_shader_parameter("paint",m.p)
	p.set_shader_parameter("lift",Vector3(m.l.r,m.l.g,m.l.b))
	p.set_shader_parameter("grain",m.g)
# ------------------------------------------------------------------ the tracks
func _process(dt: float) -> void:
	if w.pl == null or w.cam == null:
		return
	if not w.is_visible_in_tree():
		return
	var k := q()
	RenderingServer.global_shader_parameter_set("airq",k)
	G.main.pm.set_shader_parameter("lod_q",k)
	lens(dt)
	if k > .3:
		drops(dt)
	if w.zone in World.INDOOR and w.zone != "under" and hi < lo:
		return
	var n0 := int(floor(w.cam.position.x/CELL))-N/2
	if n0 != i0:
		shift(n0-i0)
		i0 = n0
	tread(dt)
func shift(d: int) -> void:
	if absi(d) >= N:
		b.fill(0.0)
		v.fill(0.0)
		lo = N
		hi = -1
		return
	if d > 0:
		b = b.slice(d)
		v = v.slice(d)
		b.resize(N)
		v.resize(N)
		for i in range(N-d,N):
			b[i] = 0.0
			v[i] = 0.0
	else:
		var z := PackedFloat32Array()
		z.resize(-d)
		z.fill(0.0)
		b = z+b.slice(0,N+d)
		v = z+v.slice(0,N+d)
	lo = clampi(lo-d,0,N)
	hi = clampi(hi-d,-1,N-1)
	fresh = true
var fresh := true
func tread(dt: float) -> void:
	dt = minf(dt,.05)
	# the grass stands up again by itself, and overshoots a little
	var a := N
	var z := -1
	for i in range(maxi(0,lo),mini(N,hi+1)):
		v[i] += (-b[i]*52.0-v[i]*4.4)*dt
		b[i] += v[i]*dt
		if absf(b[i])+absf(v[i])*.1 > .012:
			a = mini(a,i)
			z = i
		else:
			b[i] = 0.0
			v[i] = 0.0
	lo = a
	hi = z
	body(w.pl.position,w.pl.velocity.x,dt,1.0)
	for e in w.enemies:
		if is_instance_valid(e) and e.visible and absf(e.position.x-w.cam.position.x) < 1300.0:
			body(e.position,e.v if "v" in e and e.v is float else 0.0,dt,.9)
	if lo <= hi or fresh:
		tex.update(shot())
		fresh = false
	RenderingServer.global_shader_parameter_set("wake_o",Vector3(i0*CELL,1.0/(N*CELL),1.0))
func body(p: Vector2, vx: float, dt: float, k: float) -> void:
	if absf(w.gy(p.x,p.y)-p.y) > 46.0:
		return
	var c := p.x/CELL-i0-.5
	var e := 1.0-exp(-dt*22.0)
	for i in range(maxi(0,int(c)-6),mini(N,int(c)+8)):
		var d := i-c
		var f := clampf(1.0-absf(d)/6.5,0,1)
		if f <= 0.0:
			continue
		f = f*f*(3.0-2.0*f)
		var to := clampf(signf(d)*f*.80+clampf(vx/620.0,-1,1)*f*.55,-1,1)*k
		b[i] = lerpf(b[i],to,e*f)
		v[i] = lerpf(v[i],clampf(vx/160.0,-3,3)*f,e*f)
		lo = mini(lo,i)
		hi = maxi(hi,i)
# ------------------------------------------------------------------ standing water
static var _nz: Image
static func pool(p: Vector2) -> float:
	## is there a puddle here? The same places as in the shaders (air.gdshaderinc, pool_at)
	if _nz == null:
		var t := FX.tex("noise")
		_nz = t.get_image() if t else null
		if _nz == null or _nz.is_empty():
			_nz = Image.create(4,4,false,Image.FORMAT_RGBA8)
		elif _nz.is_compressed():
			_nz.decompress()
	var s := Vector2(_nz.get_size())
	var a := Vector2(fposmod(p.x*.0011+.17,1.0),fposmod(p.y*.0046,1.0))*s
	var b_ := Vector2(fposmod(p.x*.0037,1.0),fposmod(p.y*.013,1.0))*s
	return smoothstep(.52,.62,_nz.get_pixel(int(a.x),int(a.y)).r*.7+_nz.get_pixel(int(b_.x),int(b_.y)).g*.3)
var drip := 2.0
func drops(dt: float) -> void:
	## it has stopped raining a while ago, but the eaves have not noticed
	drip -= dt
	if drip > 0.0:
		return
	drip = randf_range(1.1,3.6)
	if not w.zone in ["village","chapel"] or G.main.busy:
		return
	var x: float = w.cam_pos.x+randf_range(-620,620)
	var p := Vector2(x,w.gy(x)+randf_range(-26,22))
	if pool(p) > .6:
		Water.drop(p,.16,95.0,1.3,9.0)
		if absf(x-w.pl.position.x) < 420.0:
			Snd.at("drip",p,-24,randf_range(1.0,1.4))
# ------------------------------------------------------------------ the lens
func lens(dt: float) -> void:
	## only a real rush smears the picture: a dash, a fall, the chase
	var c: Vector2 = w.cam_pos
	var u := Vector2.ZERO
	if pc != Vector2.INF and dt > 0.0 and c.distance_to(pc) < 260.0:
		u = (c-pc)/dt/60.0*w.cam_z/w.view
	pc = c
	var l := u.length()
	var to := u*(minf(.030,maxf(0.0,l-.0036)*1.9)/maxf(l,1e-5))
	mb = mb.lerp(to,1.0-exp(-dt*16.0))
	G.main.pm.set_shader_parameter("mblur",mb*float(Q.v("mblur")) if G.cfg.blur and Q.v("mblur") > 0.0 and mb.length() > .0008 else Vector2.ZERO)
