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
const TIPS := ["Hit them when their eyes flash. The blow goes back to them.","Hold the lantern button for a heavy blow. It shakes the ground.","Up and tap throws them. Down and tap in the air falls on them.","When the world goes grey, look for the light: tap it, hold it, or swipe the way it points.","When the moon opens its eye, stand in the cold blue light.","The masked ones have no eyes. They hear you run. Walk.","A trap closes on anybody. Lead them over it.","Do not stand still in the wood.","The Weeping Woman only moves when you turn your back.","The Moon Flare lights cold lamps, opens flowers and burns the dead.","Wipe the glass with your finger.","If it glows, you can touch it.","Pull the stick down to drop through thin floors.","She climbs a ledge by herself if you jump at it.","Shrines heal you and save. Each one teaches you something.","The song has six notes. Play the music box from your bag."]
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
	for dn in (["res://tex","res://shaders","res://audio"] if big else ["res://shaders"]):
		for f in DirAccess.get_files_at(dn):
			var n := f.trim_suffix(".import").trim_suffix(".remap")
			var q: String = dn+"/"+n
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
func _draw() -> void:
	var sf: Vector4 = G.main.hud.sf if G.main and G.main.hud else Vector4(28,22,28,22)
	var s := size
	var L := sf.x+34
	var y := s.y-sf.w-44
	var w := s.x-sf.x-sf.z-68
	if not full:
		draw_rect(Rect2(Vector2.ZERO,s),Color(.012,.016,.035))
	else:
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(s.x*.62,0),Vector2(s.x*.46,s.y),Vector2(0,s.y)]),PackedColorArray([Color(0,0,0,.72),Color(0,0,0,0),Color(0,0,0,.05),Color(0,0,0,.80)]))
		draw_polygon(PackedVector2Array([Vector2(0,s.y*.70),Vector2(s.x,s.y*.70),s,Vector2(0,s.y)]),PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,.8),Color(0,0,0,.8)]))
	var x1 := L+w*p
	draw_line(Vector2(L,y),Vector2(L+w,y),Color(1,1,1,.18),3,true)
	draw_line(Vector2(L,y),Vector2(x1,y),Color(.90,.17,.16),4.5,true)
	draw_circle(Vector2(x1,y),30,Color(.95,.2,.15,.14),true,-1,true)
	draw_circle(Vector2(x1,y),14,Color(.93,.24,.20),true,-1,true)
	draw_circle(Vector2(x1+4,y-3),9,Color(1,.50,.42,.55),true,-1,true)
	for i in 9:
		draw_circle(Vector2(L+w*i/8.0,y),2.4,Color(1,1,1,.4),true,-1,true)
	draw_string(UI.fi,Vector2(L,y-26),msg,0,-1,30,Color(.9,.9,.95))
	var pc := "%d%%" % int(p*100)
	draw_string(UI.fi,Vector2(L+w-UI.fi.get_string_size(pc,0,-1,30).x,y-26),pc,0,-1,30,Color(.9,.9,.95))
	if not full:
		return
	var k := minf(1.2,s.x/1800.0)
	G.main.Main_title.draw(self,Vector2(L,sf.y+128*k),.98*k,1.0,true)
	draw_string(UI.fi,Vector2(L+4,sf.y+180*k),"Nine Nights",0,-1,36,Color(.68,.82,1.0))
	var yy := s.y*.285
	var cw := minf(s.x*.34,620.0)
	draw_line(Vector2(L+4,yy-20),Vector2(L+cw*.8,yy-20),Color(1,1,1,.25),1.2,true)
	draw_string(UI.fi,Vector2(L+4,yy+24),"Now",0,-1,34,Color(.68,.82,1.0))
	draw_multiline_string(UI.fb,Vector2(L+4,yy+62),G.goal(),0,cw,30,3,UI.SIL)
	yy += 152
	draw_string(UI.fi,Vector2(L+4,yy+24),"In your hands",0,-1,34,Color(.68,.82,1.0))
	var ctl := [["left","Left thumb: walk, run"],["strike","Lantern: three blows"],["jump","Jump. Hold to go higher"],["down","Stick down: drop through floors"]]
	if G.flag("flare"):
		ctl.append(["flare","Moon Flare"])
	if G.has("brooch"):
		ctl.append(["dash","Moth Step"])
	for i in ctl.size():
		UI.icon(self,ctl[i][0],Vector2(L+26,yy+62+i*48),20,UI.SIL,2)
		draw_string(UI.fb,Vector2(L+62,yy+72+i*48),ctl[i][1],0,-1,29,UI.SIL)
	yy += 90+ctl.size()*48
	draw_string(UI.fi,Vector2(L+4,yy+20),"Remember",0,-1,34,Color(.68,.82,1.0))
	draw_multiline_string(UI.fn,Vector2(L+4,yy+58),TIPS[(tip+int(t/6.0))%TIPS.size()],0,s.x*.5,29,2,Color(.85,.86,.93))
