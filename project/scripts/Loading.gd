class_name Loading extends Control
## What is being read, and how far it is. The long load shows a scene (Loader.gd); the very first one only the name and the thread.
var full := false
var m: Node
var p := 0.0
var g := 0.0
var msg := "Lighting the lantern"
var a := 1.0
var out_ := false
var t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	a = 1.0
	if full and m and m.loader:
		# a new evening opens over the village, an old one opens on the place where she kneeled last
		var cp: String = str(G.d.get("cp","start"))
		var pl := "start" if cp == "start" and not G.flag("woke") else Loader.place_for((World.CP.get(cp,World.CP.start) as Vector2).x)
		m.loader.open(pl,func(): return g)
func _exit_tree() -> void:
	if full and m and is_instance_valid(m) and m.loader:
		m.loader.progress = Callable()     # nobody is left who could say how far it is
func goal(v: float, s: String) -> void:
	g = maxf(g,v)
	msg = s
func fade() -> void:
	out_ = true
func preload_all(big: bool) -> void:
	var L: Array = []
	var quick := "--fast" in OS.get_cmdline_user_args()   # a test run fetches pictures when it needs them
	for dn in ((["res://tex","res://shaders","res://audio"] if not quick else ["res://shaders"]) if big else ["res://shaders"]):
		for f in DirAccess.get_files_at(dn):
			var n := f.trim_suffix(".import").trim_suffix(".remap")
			var q: String = dn+"/"+n
			if n.begins_with("ch_margaux_"):   # her other clothes come when she wears them
				continue
			if (n.ends_with(".png") or n.ends_with(".ogg") or n.ends_with(".gdshader")) and not q in L and ResourceLoader.exists(q):
				L.append(q)
	if not big:
		for n in ["noise","dot","smoke","moon","mount","conif_a","conif_b","tree_a","tree_b","tree_c","tree_d","tree_e","fir_a","fir_b","fir_c","g_forest","ch_margaux","ch_margaux_n","fab_wool","fab_knit","light"]:
			L.append("res://tex/%s.png" % n)
	for q in L:
		ResourceLoader.load_threaded_request(q,"",false)
	var i := 0
	for q in L:
		while ResourceLoader.load_threaded_get_status(q) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var r = ResourceLoader.load_threaded_get(q)
		var b: String = q.get_file().get_basename()
		if q.ends_with(".png"):
			FX.tex_cache[b] = r
		elif q.ends_with(".gdshader"):
			FX.tex_cache["s_"+b] = r
		elif q.ends_with(".ogg"):
			Snd.cache[b] = r
		i += 1
		goal((.30 if big else 1.0)*i/L.size(),"Gathering the night")
		if i%6 == 0:
			await get_tree().process_frame
func _process(d: float) -> void:
	t += d
	p = minf(g,lerpf(p,g,1.0-exp(-d*5.0))+d*.04)
	if out_:
		a = move_toward(a,0,d*1.4)
		modulate.a = a
		if a <= 0:
			queue_free()
			return
	queue_redraw()
var logo: Logo
func _draw() -> void:
	if full:
		return
	var sf: Vector4 = G.main.hud.sf if G.main and G.main.hud else Vector4(28,22,28,22)
	var s := size
	var k := clampf(minf(s.y/1080.0,s.x/1450.0),.45,1.4)
	draw_rect(Rect2(Vector2.ZERO,s),Color(.006,.009,.020))
	# far red light behind the night, and cold fog low over it
	var br := .5+.5*sin(t*.6)
	UI.dot(self,Vector2(s.x*.5,s.y*.40),s.y*(.92+.04*br),Color(.55,.07,.06,.13+.03*br))
	for i in 5:
		var x := fposmod(s.x*(.23*i)+t*(14.0+5.0*i),s.x*1.6)-s.x*.3
		UI.dot(self,Vector2(x,s.y*(.80+.05*sin(t*.3+i))),s.x*.42,Color(.10,.14,.24,.20),s.y*.24)
	if logo == null and ResourceLoader.exists("res://tex/logo.png"):
		logo = Logo.make(100,.5)
		add_child(logo)
	if logo:
		var lw := minf(1100.0*k,s.x*.86)
		logo.size = Vector2(lw,lw*.5)
		logo.position = (s-logo.size)*.5-Vector2(0,46*k)
		logo.out_ = out_
	var w := minf(s.x-sf.x-sf.z-120.0*k,1500.0*k)
	Loader.Face.thread(self,Vector2((s.x-w)*.5,s.y-sf.w-96.0*k),w,k,smoothstep(0.0,.5,t),p,t,1.0-a)
