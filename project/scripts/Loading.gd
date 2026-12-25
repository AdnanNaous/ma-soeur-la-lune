class_name Loading extends Control
## Full-scene loading: live diorama behind, name on top, information column at left, one long true progress bar below.
var full := false
var m: Node
var p := 0.0
var g := 0.0
var msg := "Lighting the lantern"
var a := 1.0
var out_ := false
var t := 0.0
var tip := 0
const TIPS := ["Hit them when their eyes flash. The blow goes back to them.","Hold the lantern button for a heavy blow. It shakes the ground.","Up and tap throws them. Down and tap in the air falls on them.","When the world goes grey, look for the light: tap it, hold it, or swipe the way it points.","When the moon opens its eye, stand in the cold blue light.","The tall ones cannot see you. They hear you run. Walk.","A trap closes on anybody. Lead them over it.","Do not stand still in the wood.","The Weeping Woman only moves when you turn your back.","The Moon Flare lights cold lamps, opens flowers and burns the dead.","Wipe the glass with your finger.","If it glows, you can touch it.","Pull the stick down to drop through thin floors.","She climbs a ledge by herself if you jump at it.","Shrines heal you and save. Each one teaches you something.","The song has six notes. Play the music box from your bag."]
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tip = randi()%TIPS.size()
	a = 1.0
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
var wob := 0.0
func scarf(o: Vector2, w: float, k: float) -> void:
	## the way that is done is a red scarf laid out in the wind; its end is still looking for the next step
	var n := 64
	var x1 := w*p
	var P := PackedVector2Array()
	for i in n+1:
		var u := float(i)/n
		var x := x1*u
		var near := smoothstep(.55,1.0,u)
		var y := sin(x*.012-t*2.1)*4.0*k*(1.0-near*.2)+sin(x*.021-t*3.4)*9.0*k*near*smoothstep(0.0,.12,p)
		P.append(o+Vector2(x,y))
	for ly in 2:
		var V := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		for i in n+1:
			var u := float(i)/n
			var d := (P[mini(i+1,n)]-P[maxi(i-1,0)]).normalized()
			var nr := Vector2(-d.y,d.x)
			var tw := cos(u*w*p*.011-t*1.5)
			var h := (2.0+7.0*absf(tw))*k*lerpf(.7,1.25,smoothstep(.7,1.0,u))+(2.2*k if ly == 0 else 0.0)
			V.append(P[i]+nr*h)
			V.append(P[i]-nr*h)
			var c := Color(.012,.012,.024) if ly == 0 else (Color(.78,.10,.13) if tw > 0 else Color(.42,.045,.075))
			C.append(c)
			C.append(c)
			if i < n:
				var b := i*2
				I.append_array([b,b+1,b+2,b+1,b+3,b+2])
		if p > .004:
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,V,C)
	var e := P[n]
	UI.dot(self,e,70.0*k,Color(1.0,.62,.30,.30+.06*sin(t*9.0)))
	UI.dot(self,e,16.0*k,Color(1.0,.88,.66,.95))
func moon9(o: Vector2, r: float, f: float, lit: float) -> void:
	## one of nine nights: dark until the way has passed it
	draw_circle(o,r,Color(.05,.065,.12,.9),true,-1,true)
	if lit > .01:
		var n := 24
		var V := PackedVector2Array()
		for i in n+1:
			var a_ := -PI*.5+PI*i/n
			V.append(o+Vector2(cos(a_),sin(a_))*r)
		for i in n+1:
			var a_ := PI*.5-PI*i/n
			V.append(o+Vector2(cos(a_)*(1.0-2.0*f),sin(a_))*r)
		if f > .04:
			draw_colored_polygon(V,Color(.90,.93,1.0,lit))
		UI.dot(self,o,r*2.6,Color(.62,.74,1.0,.22*lit))
	draw_arc(o,r,0,TAU,32,Color(.55,.66,.90,.35+.35*lit),1.3,true)
func _draw() -> void:
	var sf: Vector4 = G.main.hud.sf if G.main and G.main.hud else Vector4(28,22,28,22)
	var s := size
	var k := clampf(s.y/1080.0,.5,1.4)
	var L := sf.x+64*k
	var y := s.y-sf.w-86*k
	var w := s.x-sf.x-sf.z-128*k
	if not full:
		draw_rect(Rect2(Vector2.ZERO,s),Color(.010,.013,.028))
	else:
		var N := Color(.006,.010,.024,0)
		var D := Color(.006,.010,.024,.86)
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(s.x*.70,0),Vector2(s.x*.50,s.y),Vector2(0,s.y)]),PackedColorArray([D,N,N,D]))
		draw_polygon(PackedVector2Array([Vector2(0,s.y*.62),Vector2(s.x,s.y*.62),s,Vector2(0,s.y)]),PackedColorArray([N,N,D,D]))
	if logo == null and ResourceLoader.exists("res://tex/logo.png"):
		logo = Logo.make(100,.5)
		add_child(logo)
	if logo:
		var lw := (940.0 if full else 1100.0)*k
		logo.size = Vector2(lw,lw*.5)
		logo.position = Vector2(L-46*k,sf.y+14*k) if full else (s-logo.size)*.5-Vector2(0,40*k)
		logo.out_ = out_
	# nine moons over the way, and the scarf under them
	for i in 9:
		var u := i/8.0
		moon9(Vector2(L+w*u,y-34*k),9.0*k,(i+1)/9.0,smoothstep(u-.04,u+.02,p))
	draw_line(Vector2(L,y),Vector2(L+w,y),Color(.60,.70,.95,.16),1.4,true)
	scarf(Vector2(L,y),w,k)
	UI.spaced(self,msg,Vector2(L,y+54*k),int(27*k),Color(.78,.85,1.0,.85),1.5,true)
	var pc := "%d" % int(p*100)
	draw_string(UI.fi,Vector2(L+w-UI.fi.get_string_size(pc,0,-1,int(46*k)).x,y+58*k),pc,0,-1,int(46*k),Color(.94,.95,1.0))
	if not full:
		return
	# one thing to do, one thing to remember. Each line comes up out of the dark by itself
	var yy := sf.y+560*k
	var cw := minf(s.x*.42,800.0*k)
	var e1 := smoothstep(.5,1.4,t)
	var e2 := smoothstep(.9,1.8,t)
	UI.spaced(self,"NOW",Vector2(L+(1.0-e1)*-30.0,yy),int(21*k),Color(1.0,.70,.42,.9*e1),6.0*k,true)
	draw_multiline_string(UI.fb,Vector2(L+(1.0-e1)*-30.0,yy+46*k),G.goal(),0,cw,int(38*k),2,Color(.96,.96,1.0,e1))
	yy += 150*k
	var per := 6.5
	var ph := fposmod(t,per)
	var ta := e2*smoothstep(0.0,.7,ph)*smoothstep(per,per-.7,ph)
	UI.spaced(self,"REMEMBER",Vector2(L,yy),int(21*k),Color(.62,.74,1.0,.8*e2),6.0*k,true)
	draw_multiline_string(UI.fi,Vector2(L+(1.0-smoothstep(0.0,.9,ph))*-18.0,yy+44*k),TIPS[(tip+int(t/per))%TIPS.size()],0,cw,int(34*k),2,Color(.86,.89,.98,ta))
