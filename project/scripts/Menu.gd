class_name Menu extends Control
## Satchel, quests, skill tree, map and settings.
var tab := "bag"
var body: Control
var tabs := {}
var pan: ColorRect
var sel := ""
var a := 0.0
var closing := false
var title := false
var orn: Orn
signal closed
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	pan = UI.glass(30,Color(.012,.015,.032,.88))
	add_child(pan)
	orn = Orn.new()
	add_child(orn)
	Snd.play("ui_open",-2)
	for q in ([["bag","Satchel"],["quest","Quests"],["skill","Souvenirs"],["map","Map"],["set","Settings"]] if not title else [["set","Settings"]]):
		var b := UI.Btn.new(q[1],"",38)
		b.f = UI.fi
		add_child(b)
		tabs[q[0]] = b
		var k: String = q[0]
		b.tapped.connect(func(): show_tab(k))
	var c := UI.Btn.new("Close" if title else "Resume","",38)
	c.f = UI.fi
	add_child(c)
	tabs["_x"] = c
	c.tapped.connect(close)
	if title:
		tab = "set"
	resized.connect(lay)
	lay()
func close() -> void:
	if not closing:
		closing = true
		Snd.play("ui_back",-4)
		G.save_cfg()
func lay() -> void:
	var sf: Vector4 = G.main.hud.sf
	var s := size
	pan.position = Vector2(sf.x,sf.y)
	pan.size = Vector2(s.x-sf.x-sf.z,s.y-sf.y-sf.w)
	orn.position = pan.position
	orn.size = pan.size
	var y := sf.y+36
	for k in tabs:
		tabs[k].position = Vector2(sf.x+30,y if k != "_x" else s.y-sf.w-118)
		tabs[k].size = Vector2(250,82)
		y += 98
	show_tab(tab)
func show_tab(k: String) -> void:
	tab = k
	for q in tabs:
		tabs[q].on = q == k
	if body:
		body.queue_free()
	body = Control.new()
	body.position = Vector2(pan.position.x+320,pan.position.y+34)
	body.size = Vector2(pan.size.x-360,pan.size.y-68)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	match k:
		"bag": bag()
		"quest": quests()
		"skill": skills()
		"map": body.add_child(MapV.new(body.size))
		"set": settings()
func put(c: Control, p: Vector2, s := Vector2.ZERO, par: Control = null) -> Control:
	c.position = p
	if s != Vector2.ZERO:
		c.size = s
	(par if par else body).add_child(c)
	return c
func head(t: String, sub := "") -> void:
	put(UI.label(t,UI.ftw,62),Vector2(0,-12))
	if sub != "":
		var l := UI.label(sub,UI.fi,38,Color(1,.62,.56),HORIZONTAL_ALIGNMENT_RIGHT)
		put(l,Vector2(0,14),Vector2(body.size.x,40))
func bag() -> void:
	head("Satchel")
	var it: Array = G.d.items.duplicate()
	if sel == "" or not sel in it:
		sel = it[0]
	var cw := 176.0
	var cols := int(maxf(3,floorf(body.size.x*.52/cw)))
	for i in it.size():
		var c := Slot.new(it[i],it[i] == sel)
		put(c,Vector2((i%cols)*cw,96+(i/cols)*cw),Vector2(160,160))
		var id: String = it[i]
		c.tapped.connect(func(): sel = id; show_tab("bag"))
	var x := body.size.x*.56
	var w := body.size.x-x
	put(Big.new(sel),Vector2(x+w/2-90,90),Vector2(180,180))
	put(UI.label(G.ITEMS[sel][0],UI.fi,50,Color(1,.80,.74),HORIZONTAL_ALIGNMENT_CENTER),Vector2(x,300),Vector2(w,60))
	put(UI.para(G.ITEMS[sel][1],UI.fb,36),Vector2(x+10,372),Vector2(w-20,300))
	if G.flag("flare"):
		var b := UI.Btn.new("Hum the lullaby","musicbox",36)
		b.f = UI.fi
		put(b,Vector2(x+w/2-210,body.size.y-96),Vector2(420,88))
		b.tapped.connect(hum.bind(x+w/2))
func hum(x: float) -> void:
	var bd := body
	for k in World.MEL:
		if not is_instance_valid(bd):
			return
		Snd.play("mbox_%d" % (k+1),0,1.0,0.0)
		put(Note.new([1,2,3,4,6][k]),Vector2(x-22+randf_range(-120,120),bd.size.y-150),Vector2(44,44),bd)
		await get_tree().create_timer(.5).timeout
func quests() -> void:
	var st: int = clampi(G.qstep("main"),0,G.QUESTS.main.s.size()-1)
	var S: Array = G.QUESTS.main.s
	var w := body.size.x-60
	head("Quests")
	put(Dot.new(true),Vector2(0,120),Vector2(24,30))
	put(UI.label(G.QUESTS.main.n,UI.fi,44,Color(1,.62,.56)),Vector2(34,100))
	put(UI.para(S[st],UI.fb,46),Vector2(34,160),Vector2(w,60))
	var y: float = 176.0+UI.fb.get_multiline_string_size(S[st],0,w,46).y
	put(UI.label("Lamps relit  %d of 4     Black feathers  %d of 3" % [mini(4,G.d.lamps.size()),mini(3,int(G.d.crows))],UI.fi,36,UI.AMB),Vector2(34,y))
	y += 84
	if st > 0:
		put(UI.label("Behind you",UI.fi,36,Color(1,.62,.56,.8)),Vector2(34,y))
		y += 56
	var k := st-1
	while k >= 0 and y < body.size.y-44:
		put(UI.para(S[k],UI.fb,30,Color(.80,.81,.90,.62)),Vector2(34,y),Vector2(w,40))
		y += 12+UI.fb.get_multiline_string_size(S[k],0,w,30).y
		k -= 1
func skills() -> void:
	head("Souvenirs","%d to spend" % G.d.pts)
	var tr := Tree_.new()
	tr.m = self
	if not sel in G.SKILLS:
		sel = "l1"
	put(tr,Vector2(0,84),Vector2(body.size.x*.62,body.size.y-84))
	var x := body.size.x*.65
	var w := body.size.x-x
	var k = G.SKILLS[sel]
	put(UI.label(k.n,UI.fi,48,Color(1,.80,.74)),Vector2(x,110),Vector2(w,60))
	put(UI.label(["Lumière","Ombre","Mémoire"][k.b]+"   ·   %d souvenir%s" % [k.c,"s" if k.c > 1 else ""],UI.fn,31,UI.DIM),Vector2(x,172))
	put(UI.para(k.t,UI.fb,36),Vector2(x,226),Vector2(w,220))
	var own: bool = G.skill(sel)
	var ok: bool = not own and G.d.pts >= k.c and (k.r == "" or G.skill(k.r))
	var b := UI.Btn.new("Remembered" if own else ("Remember" if ok else ("Remember the one above first" if k.r != "" and not G.skill(k.r) else "Not enough souvenirs")),"",34)
	b.f = UI.fi
	b.enabled = ok
	b.on = ok
	put(b,Vector2(x,body.size.y-110),Vector2(minf(w,460),92))
	b.tapped.connect(learn_sel.bind(tr))
func learn_sel(tr) -> void:
	if G.learn(sel):
		Snd.play("ui_skill")
		FX.buzz(40,.7)
		if G.main.world and G.main.world.pl:
			G.main.world.pl.refresh()
	G.save()
	show_tab("skill")
func settings() -> void:
	head("Settings")
	var y := 100.0
	var w := minf(body.size.x,1240.0)
	for q in [["music","Music"],["sfx","Sound"],["scale","Button size"]]:
		var l := UI.label(q[1],UI.fb,38)
		put(l,Vector2(0,y+16))
		var s := Sld.new()
		s.lo = .7 if q[0] == "scale" else 0.0
		s.hi = 1.35 if q[0] == "scale" else 1.0
		s.v = G.cfg[q[0]]
		put(s,Vector2(w*.36,y),Vector2(w*.60,76))
		var k: String = q[0]
		s.moved.connect(func(v): G.cfg[k] = v; Snd.volumes(); G.main.hud.layout())
		y += 88
	put(UI.label("Picture",UI.fb,38),Vector2(0,y+18))
	var n := ["Swift","Balanced","High","Ultra"]
	for i in 4:
		var b := UI.Btn.new(n[i],"",32)
		b.on = int(G.cfg.quality) == i
		put(b,Vector2(w*.36+i*w*.152,y),Vector2(w*.145,76))
		var ii := i
		b.tapped.connect(func(): G.cfg.quality = ii; G.cfg.auto = false; G.main.resize(); show_tab("set"))
	y += 100
	var x := 0.0
	for q in [["haptics","Vibration"],["shake","Screen shake"],["tilt","Tilt depth"],["tips","Hints"]]:
		var b := UI.Btn.new(q[1]+(": on" if G.cfg[q[0]] else ": off"),"",31)
		b.on = G.cfg[q[0]]
		put(b,Vector2(x,y),Vector2(w*.238,80))
		var k: String = q[0]
		b.tapped.connect(func(): G.cfg[k] = not G.cfg[k]; show_tab("set"))
		x += w*.253
	if not title:
		var b := UI.Btn.new("Return to the title","",36)
		b.f = UI.fi
		put(b,Vector2(0,body.size.y-92),Vector2(420,84))
		b.tapped.connect(func(): G.save(); G.save_cfg(); closing = true; G.main.to_title())
	put(UI.para("Art: code-rendered scenes with CC0 models and textures (Poly Haven, Quaternius). Moon map: NASA. Score: original. A game by Adnan Naous (VC351).",UI.fn,27,UI.DIM),Vector2(460 if not title else 0,body.size.y-88),Vector2(body.size.x-(480 if not title else 0),80))
func _process(dt: float) -> void:
	a = move_toward(a,0.0 if closing else 1.0,dt*6.0)
	modulate.a = a
	pivot_offset = size/2
	scale = Vector2.ONE*(.97+.03*smoothstep(0,1,a))
	if closing and a <= 0:
		closed.emit()
		queue_free()
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and a > .5:
		close()
		get_viewport().set_input_as_handled()
class Slot extends UI.Btn:
	var id := ""
	func _init(i: String, o: bool) -> void:
		super("","",30)
		id = i
		on = o
	func _draw() -> void:
		draw_style(h)
		UI.icon(self,id,size/2,size.y*.30,UI.SIL,2.6)
class Big extends Control:
	var id := ""
	func _init(i: String) -> void:
		id = i
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var o := size/2
		draw_circle(o,size.x*.52,Color(.5,.05,.06,.20),true,-1,true)
		draw_arc(o,size.x*.52,FX.t*.3,FX.t*.3+PI*1.5,70,Color(1,.5,.45,.6),1.6,true)
		UI.icon(self,id,o+Vector2(0,sin(FX.t*1.6)*5),size.x*.36,Color(1,.95,.93),3.4)
class Note extends Control:
	var ph := 1
	var t := 0.0
	func _init(p: int) -> void:
		ph = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		t += d
		position.y -= d*70
		queue_redraw()
		if t > 1.8:
			queue_free()
	func _draw() -> void:
		World.draw_moon(self,size/2,18,ph,Color(.72,.85,1,1.0-t/1.8))
		draw_arc(size/2,24,0,TAU,30,Color(.72,.85,1,.6*(1.0-t/1.8)),1.4,true)
class Dot extends Control:
	var r := false
	func _init(q: bool) -> void:
		r = q
	func _draw() -> void:
		World.draw_moon(self,Vector2(10,14),10,4 if r else 2,Color(.92,.2,.18) if r else UI.SIL)
class Sld extends Control:
	signal moved(v)
	var v := .5
	var lo := 0.0
	var hi := 1.0
	var dn := false
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			dn = e.pressed
			if dn:
				go(e.position.x)
			else:
				Snd.play("ui_tap",-5)
		elif e is InputEventMouseMotion and dn:
			go(e.position.x)
	func go(x: float) -> void:
		v = lerpf(lo,hi,clampf((x-16)/(size.x-32),0,1))
		moved.emit(v)
		queue_redraw()
	func _draw() -> void:
		var y := size.y/2
		var u := (v-lo)/(hi-lo)
		draw_line(Vector2(16,y),Vector2(size.x-16,y),Color(1,1,1,.22),4,true)
		draw_line(Vector2(16,y),Vector2(16+(size.x-32)*u,y),UI.RED,5,true)
		draw_circle(Vector2(16+(size.x-32)*u,y),18,Color(.95,.90,.92),true,-1,true)
		draw_circle(Vector2(16+(size.x-32)*u+4,y-3),13,Color(.75,.15,.15),true,-1,true)
class Tree_ extends Control:
	var m: Menu
	var bt := 0.0
	var bs := ""
	func pos(k: String) -> Vector2:
		var b: int = G.SKILLS[k].b
		var i := int(k.substr(1))-1
		return Vector2(size.x*(.075+.335*b)+sin(i*1.4+b)*14, size.y*(.19+.235*i))
	func burst(k: String) -> void:
		bs = k
		bt = 1.0
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			for k in G.SKILLS:
				if e.position.distance_to(pos(k)) < 66:
					m.sel = k
					Snd.play("ui_tap",-4)
					FX.buzz(8,.2)
					m.show_tab("skill")
					return
	func _process(d: float) -> void:
		bt = maxf(0,bt-d)
		queue_redraw()
	func _draw() -> void:
		for b in 3:
			var t: String = ["Lumière","Ombre","Mémoire"][b]
			draw_string(UI.fi,Vector2(size.x*.335*b+4,34),t,0,-1,42,[UI.AMB,Color(.72,.70,1),Color(1,.50,.48)][b])
		for k in G.SKILLS:
			var q = G.SKILLS[k]
			if q.r != "":
				var on: bool = G.skill(k)
				draw_line(pos(q.r),pos(k),Color(1,.45,.4,.85) if on else Color(1,1,1,.16),3 if on else 1.6,true)
		for k in G.SKILLS:
			var q = G.SKILLS[k]
			var p := pos(k)
			var own: bool = G.skill(k)
			var can: bool = not own and (q.r == "" or G.skill(q.r))
			var c: Color = [UI.AMB,Color(.72,.70,1),Color(1,.50,.48)][q.b]
			var r := 40.0+(3.0*sin(FX.t*4) if can and G.d.pts >= q.c else 0.0)
			draw_circle(p,r,Color(.03,.035,.07,.95),true,-1,true)
			if own:
				draw_circle(p,r*.86,Color(c.r,c.g,c.b,.32),true,-1,true)
			draw_arc(p,r,0,TAU,50,Color(c.r,c.g,c.b,1.0 if own else (.75 if can else .25)),2.6,true)
			World.draw_moon(self,p,17,int(k.substr(1)),Color(c.r,c.g,c.b,1.0 if own else (.85 if can else .3)))
			if m.sel == k:
				draw_arc(p,r+9,FX.t*.8,FX.t*.8+PI*1.4,50,Color(1,1,1,.8),1.8,true)
			draw_multiline_string(UI.fb,p+Vector2(56,2 if UI.fb.get_string_size(q.n,0,-1,28).x > size.x*.335-118 else 10),q.n,0,size.x*.335-112,28,2,Color(1,1,1,.95 if own or can else .45))
class MapV extends Control:
	const N := {"village":[Vector2(.24,.02),"Saint-Lune",4,1],"house":[Vector2(.11,-.27),"Maison Aubert",5,-1],"inn":[Vector2(.37,-.27),"L'Auberge du Croissant",1,-1],"crypt":[Vector2(.20,.31),"Beneath Saint-Lune",0,1],"cistern":[Vector2(.38,.33),"The Drowned Stair",7,1],"wood":[Vector2(.53,.09),"The Hollow Wood",2,1],"chapel":[Vector2(.72,-.07),"The Drowned Chapel",6,1],"lake":[Vector2(.89,-.27),"Lac des Oubliés",3,-1]}
	const L := [["village","house"],["village","inn"],["house","inn"],["house","crypt"],["crypt","cistern"],["cistern","wood"],["village","wood"],["wood","chapel"],["chapel","lake"]]
	func _init(s: Vector2) -> void:
		size = s
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func here() -> String:
		return G.main.world.zone if G.main.world else ""
	func known(k: String) -> bool:
		if k == here():
			return true
		match k:
			"village":
				return true
			"house":
				return G.flag("home_in")
			"inn":
				return G.flag("inn_seen") or G.flag("read_stone_6")
			"crypt":
				return G.flag("crypt_in")
			"cistern":
				return G.flag("cist_in")
			"wood":
				return G.flag("wood_in")
			"chapel":
				return G.has("feather") or G.d.cp == "chapel" or known("lake")
			"lake":
				return G.flag("chased") or G.d.cp == "lake"
		return false
	func at(k: String) -> Vector2:
		return Vector2(N[k][0].x*size.x,size.y*(.47+N[k][0].y))
	func _draw() -> void:
		draw_string(UI.ftw,Vector2(0,50),"Map",0,-1,62,UI.SIL)
		var z := here()
		var R := 50.0
		for q in L:
			var ok: bool = known(q[0]) and known(q[1])
			if q[0] == "village" and q[1] == "wood":
				ok = G.flag("gate")
			var a := at(q[0])
			var b := at(q[1])
			var d := (b-a).normalized()
			a += d*(R+8)
			b -= d*(R+8)
			var n := maxi(3,int(a.distance_to(b)/26.0))
			var c := Color(1,.5,.45,.8 if ok else .16)
			for i in n:
				draw_line(a.lerp(b,i/float(n)),a.lerp(b,(i+.5)/n),c,2.4,true)
		for k in N:
			var p := at(k)
			var ok := known(k)
			draw_circle(p,R,Color(.03,.035,.07,.95),true,-1,true)
			draw_arc(p,R,0,TAU,60,Color(1,1,1,.8 if ok else .22),2,true)
			if ok:
				World.draw_moon(self,p,29,N[k][2],Color(.90,.18,.16))
			else:
				draw_string(UI.fi,p+Vector2(-9,15),"?",0,-1,44,Color(1,1,1,.4))
			if k == z:
				draw_arc(p,R+11+4*sin(FX.t*3),0,TAU,60,UI.AMB,3,true)
			var up: bool = N[k][3] < 0
			var note := ""
			if ok and k in ["village","chapel"]:
				note = "lamp lit" if k in G.d.lamps else "a cold lamp"
			var t: String = N[k][1] if ok else "Unknown"
			var f := 34
			var hw: float = UI.fi.get_string_size(t,0,-1,f).x/2
			var tx := clampf(p.x,hw+6,size.x-hw-6)
			UI.txtc(self,UI.fi,Vector2(tx,p.y-R-28 if up else p.y+R+42),t,f,Color(1,1,1,.95 if ok else .4),14)
			if note != "":
				UI.txtc(self,UI.fn,Vector2(tx,p.y+R+76),note,28,UI.AMB if note == "lamp lit" else UI.DIM,8)
		var st: int = clampi(G.qstep("main"),0,G.QUESTS.main.s.size()-1)
		draw_string(UI.fi,Vector2(0,size.y-86),"Now",0,-1,40,Color(1,.62,.56))
		draw_multiline_string(UI.fb,Vector2(0,size.y-44),G.QUESTS.main.s[st],0,size.x*.72,34,2,UI.SIL)
class Orn extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		UI.corners(self,Rect2(Vector2(20,20),size-Vector2(40,40)),Color(.95,.40,.36,.6),40)
		draw_line(Vector2(300,60),Vector2(300,size.y-60),Color(1,.5,.45,.22),1.3,true)
		World.draw_moon(self,Vector2(300,size.y/2),7,2,Color(.92,.2,.18,.9))
