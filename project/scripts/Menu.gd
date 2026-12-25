class_name Menu extends Control
## Bag, journal, help and settings. No numbers, no trees, no map.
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
	pan = UI.glass(60,Color(.010,.014,.032,.90))
	add_child(pan)
	orn = Orn.new()
	add_child(orn)
	Snd.play("ui_open",-2)
	for q in ([["bag","Bag"],["quest","Journal"],["help","Help"],["set","Settings"]] if not title else [["set","Settings"],["help","Help"]]):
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
	if title and tab == "bag":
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
	pan.set_meta("bleed",true)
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
		"help": help()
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
		var l := UI.label(sub,UI.fi,38,Color(.68,.82,1.0),HORIZONTAL_ALIGNMENT_RIGHT)
		put(l,Vector2(0,14),Vector2(body.size.x,40))
func bag() -> void:
	head("Bag")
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
	put(UI.label(G.ITEMS[sel][0],UI.fi,50,Color(.80,.90,1.0),HORIZONTAL_ALIGNMENT_CENTER),Vector2(x,300),Vector2(w,60))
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
	head("Journal")
	put(Dot.new(true),Vector2(0,120),Vector2(24,30))
	put(UI.label(G.QUESTS.main.n,UI.fi,44,Color(.68,.82,1.0)),Vector2(34,100))
	put(UI.para(G.goal(),UI.fb,46),Vector2(34,160),Vector2(w,60))
	var y: float = 176.0+UI.fb.get_multiline_string_size(G.goal(),0,w,46).y
	put(UI.label("Lamps relit  %d of 4     Black feathers  %d of 3" % [mini(4,G.d.lamps.size()),mini(3,int(G.d.crows))],UI.fi,36,UI.AMB),Vector2(34,y))
	y += 84
	if G.d.shards.size() > 0:
		put(UI.label("What I remember",UI.fi,38,Color(.68,.82,1.0,.9)),Vector2(34,y))
		y += 58
		var i: int = G.d.shards.size()-1
		while i >= 0 and y < body.size.y-40:
			var tx: String = Story.MEM[i%Story.MEM.size()]
			put(UI.para(tx,UI.fn,34,Color(.86,.88,.96,.86)),Vector2(34,y),Vector2(w,40))
			y += 14+UI.fn.get_multiline_string_size(tx,0,w,34).y
			i -= 1
func help() -> void:
	## the guide: one line for each thing the hands can do, with the picture that is on the button
	head("Help")
	var L := [["left","Walk","Left thumb. Push further to run."],["jump","Jump","Hold it to go higher."],["strike","Lantern","Tap three times for three blows. Hit when their eyes flash: the blow goes back to them."],["use","Use","Doors, people, things on the ground. The word shows you what you can touch."],["down","Down","Pull the left thumb down to drop through thin floors and stairs."]]
	if title or G.flag("flare"):
		L.append(["flare","Moon Flare","Burns the dead, lights cold lamps, opens sleeping flowers."])
	if title or G.has("brooch"):
		L.append(["dash","Moth Step","A quick step through danger."])
	L.append(["lantern","Shrines","Kneel to heal and save. The first time, each shrine teaches you something."])
	var H := HelpL.new()
	H.L = L
	put(H,Vector2(0,92),Vector2(body.size.x,body.size.y-92))
class HelpL extends Control:
	var L: Array = []
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var two := size.x > 1050.0
		var n := int(ceil(L.size()/2.0)) if two else L.size()
		var w := size.x/2.0-20.0 if two else size.x
		var h := minf(size.y/n,176.0)
		var z := 40 if h > 130.0 else 34
		for i in L.size():
			var o := Vector2((i/n)*(w+40.0),(i%n)*h)
			UI.aura_c(self,o+Vector2(56,h*.46),40,Color(.70,.82,1.0),1.0,.10+.08*sin(FX.t*1.6+i))
			UI.icon(self,L[i][0],o+Vector2(56,h*.46),30,UI.SIL,3)
			draw_string(UI.fi,o+Vector2(124,h*.34),L[i][1],0,-1,z+4,Color(.70,.84,1.0))
			draw_multiline_string(UI.fb,o+Vector2(124,h*.34+z+2),L[i][2],0,w-134,z-8,3 if h > 150 else 2,UI.SIL)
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
	var n := ["Low","Medium","High","Best"]
	for i in 4:
		var b := UI.Btn.new(n[i],"",32)
		b.on = int(G.cfg.quality) == i
		put(b,Vector2(w*.36+i*w*.152,y),Vector2(w*.145,76))
		var ii := i
		b.tapped.connect(func(): G.cfg.quality = ii; G.cfg.auto = false; G.save_cfg(); G.main.resize(); show_tab("set"))
	y += 100
	var x := 0.0
	for q in [["haptics","Vibration"],["shake","Screen shake"],["tilt","Tilt depth"],["crt","Old screen"]]:
		var b := UI.Btn.new(q[1]+(": on" if G.cfg[q[0]] else ": off"),"",31)
		b.on = G.cfg[q[0]]
		put(b,Vector2(x,y),Vector2(w*.238,80))
		var k: String = q[0]
		b.tapped.connect(func(): G.cfg[k] = not G.cfg[k]; G.save_cfg(); G.main.resize(); show_tab("set"))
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
		UI.aura_c(self,o,size.x*.5,Color(.62,.76,1.0),1.0,.3+.1*sin(FX.t*1.5))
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
		draw_line(Vector2(16,y),Vector2(16+(size.x-32)*u,y),Color(.60,.76,1.0),5,true)
		draw_circle(Vector2(16+(size.x-32)*u,y),18,Color(.95,.90,.92),true,-1,true)
class Orn extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
