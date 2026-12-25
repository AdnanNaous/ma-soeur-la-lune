class_name Menu extends Control
## The dark behind the eyes: bag, journal, settings. Words on night, no boxes; what you touch takes light.
var tab := "bag"
var part := "sound"             # the open page of the settings
var body: Control
var words := {}
var parts := {}
var pan: ColorRect
var sel := ""
var a := 0.0
var closing := false
var title := false
var paint: Paint
var bt := 0.0
signal closed
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	pan = UI.glass(60,Color(.006,.009,.022,.90))
	add_child(pan)
	paint = Paint.new()
	add_child(paint)
	Snd.play("ui_open",-5)
	if title and tab in ["bag","quest"]:
		tab = "set"
	if tab == "help":
		tab = "set"
		part = "help"
	var L := [["bag","Bag"],["quest","Journal"],["set","Settings"]] if not title else [["set","Settings"]]
	L.push_front(["_x","Continue" if not title else "Back"])
	if not title:
		L.append(["_t","Leave"])
	for q in L:
		var b := Word.new(q[1],62)
		add_child(b)
		words[q[0]] = b
		var k: String = q[0]
		match k:
			"_x":
				b.tapped.connect(close)
			"_t":
				b.tapped.connect(func(): G.save(); G.save_cfg(); closing = true; G.main.to_title())
			_:
				b.tapped.connect(func(): show_tab(k))
	resized.connect(lay)
	lay()
func close() -> void:
	if not closing:
		closing = true
		Snd.play("ui_back",-8)
		G.save_cfg()
func lay() -> void:
	var sf: Vector4 = G.main.hud.sf
	pan.position = Vector2(-90,-90)
	pan.size = size+Vector2(180,180)
	paint.size = size
	var n := words.size()
	var st := minf(112.0,(size.y-sf.y-sf.w-60.0)/n)
	var y := size.y*.5-st*n*.5
	for k in words:
		if k == "_t":
			y = maxf(y,size.y-sf.w-st-20.0)
		words[k].position = Vector2(sf.x+34,y)
		words[k].size = Vector2(maxf(300.0,size.x*.20),st)
		y += st
	show_tab(tab)
func show_tab(k: String) -> void:
	if k == "help":
		k = "set"
		part = "help"
	tab = k
	bt = 0.0
	for q in words:
		words[q].on = q == k
	paint.want = {"bag":"s_bed","quest":"s_quarrel" if G.d.shards.size() > 0 else "s_fall","set":"s_fall"}.get(k,"s_fall")
	if body:
		body.queue_free()
	parts = {}
	body = Control.new()
	var sf: Vector4 = G.main.hud.sf
	var x := sf.x+maxf(300.0,size.x*.20)+90.0
	body.position = Vector2(x,sf.y+34)
	body.size = Vector2(minf(size.x-x-sf.z-50.0,1420.0),size.y-sf.y-sf.w-68)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	match k:
		"bag": bag()
		"quest": quests()
		"set": settings()
	var i := 0
	for c in body.get_children():
		c.set_meta("y",c.position.y)
		c.set_meta("i",i)
		c.modulate.a = 0.0
		i += 1
func put(c: Control, p: Vector2, s := Vector2.ZERO, par: Control = null) -> Control:
	c.position = p
	if s != Vector2.ZERO:
		c.size = s
	(par if par else body).add_child(c)
	return c
func bag() -> void:
	var it: Array = G.d.items.duplicate()
	if sel == "" or not sel in it:
		sel = it[0]
	var w := body.size.x
	put(Big.new(sel),Vector2(w*.5-150,body.size.y*.02),Vector2(300,300))
	put(UI.label(G.ITEMS[sel][0],UI.fi,58,Color(.94,.95,1.0),HORIZONTAL_ALIGNMENT_CENTER),Vector2(0,body.size.y*.02+296),Vector2(w,70))
	put(UI.para(G.item_text(sel),UI.fb,36,Color(.80,.83,.93)),Vector2(w*.12,body.size.y*.02+376),Vector2(w*.76,170))
	(body.get_child(body.get_child_count()-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if sel == "book":
		var tg := Word.new("Put it away, and take the lantern" if G.flag("book_on") else "Carry it instead of the lantern",42,1)
		put(tg,Vector2(w*.5-420,body.size.y*.02+530),Vector2(840,86))
		tg.tapped.connect(func(): G.set_flag("book_on",not G.flag("book_on")); Snd.play("page_1",-3); show_tab("bag"))
	var cw := minf(170.0,w/it.size())
	for i in it.size():
		var c := Slot.new(it[i],it[i] == sel)
		put(c,Vector2(w*.5-cw*it.size()*.5+i*cw,body.size.y-(290 if G.flag("flare") else 190)),Vector2(cw,170))
		var id: String = it[i]
		c.tapped.connect(func(): sel = id; show_tab("bag"))
	if G.flag("flare"):
		var b := Word.new("Hum the lullaby",42,1)
		put(b,Vector2(w*.5-240,body.size.y-104),Vector2(480,96))
		b.tapped.connect(hum.bind(w*.5))
func hum(x: float) -> void:
	var bd := body
	for k in World.MEL:
		if not is_instance_valid(bd):
			return
		Snd.play("mbox_%d" % (k+1),0,1.0,0.0)
		put(Note.new([1,2,3,4,6][k]),Vector2(x-22+randf_range(-120,120),bd.size.y-150),Vector2(44,44),bd)
		await get_tree().create_timer(.5).timeout
func quests() -> void:
	var w := body.size.x
	put(UI.label(G.QUESTS.main.n,UI.fi,40,Color(.62,.70,.88)),Vector2(0,6))
	put(UI.para(G.goal(),UI.fi,56,Color(.96,.97,1.0)),Vector2(0,58),Vector2(w,80))
	var y: float = 90.0+UI.fi.get_multiline_string_size(G.goal(),0,w,56).y
	for q in [["lantern","Lamps lit again",mini(4,G.d.lamps.size()),4],["feather","Black feathers",mini(3,int(G.d.crows)),3]]:
		put(Tally.new(q),Vector2(0,y),Vector2(w,70))
		y += 74
	y += 34
	if G.d.shards.size() > 0:
		put(UI.label("What I remember",UI.fi,40,Color(.62,.70,.88)),Vector2(0,y))
		y += 62
		var i: int = G.d.shards.size()-1
		while i >= 0 and y < body.size.y-40:
			var tx: String = Story.mem(i)
			put(UI.para(tx,UI.fn,35,Color(.84,.87,.96,maxf(.35,1.0-.16*(G.d.shards.size()-1-i)))),Vector2(0,y),Vector2(w,40))
			y += 16+UI.fn.get_multiline_string_size(tx,0,w,35).y
			i -= 1
func settings() -> void:
	var w := body.size.x
	var P := [["sound","Sound"],["pic","Picture"],["touch","Touch" if Desk.mode == "touch" else "Keys"],["help","How to play"],["about","About"]]
	var tw := 0.0
	for q in P:
		tw += UI.fi.get_string_size(q[1],0,-1,42).x
	var gap := (w-tw)/P.size()
	var x := 0.0
	for q in P:
		var ww := UI.fi.get_string_size(q[1],0,-1,42).x+gap
		var b := Word.new(q[1],42,1)
		b.on = q[0] == part
		put(b,Vector2(x,0),Vector2(ww,92))
		var k: String = q[0]
		b.tapped.connect(func(): part = k; show_tab("set"))
		x += ww
	var y := 138.0
	match part:
		"sound":
			slider("Music","music",0.0,1.0,y)
			slider("Sounds and voices","sfx",0.0,1.0,y+118)
			toggle("Vibration","It beats with your heart","haptics",y+236)
			var sm: String = {AudioServer.SPEAKER_MODE_STEREO:"Stereo. Best with headphones: every sound has its place",AudioServer.SPEAKER_SURROUND_31:"Surround 3.1",AudioServer.SPEAKER_SURROUND_51:"Surround 5.1",AudioServer.SPEAKER_SURROUND_71:"Surround 7.1"}.get(AudioServer.get_speaker_mode(),"Stereo")
			put(UI.para("Output: "+sm+".",UI.fn,33,Color(.66,.72,.86)),Vector2(0,y+374),Vector2(w,60))
		"pic":
			choice("Quality","Stays where you put it",["Low","Medium","High","Best"],int(G.cfg.quality),y,func(i): G.cfg.quality = i; G.cfg.auto = false; G.save_cfg(); G.main.resize())
			toggle("Old screen","The bent glass of an old television","crt",y+118)
			toggle("Shaking picture","When something heavy lands","shake",y+236)
			if Desk.pc:
				toggle("Full screen","F11 does the same","full",y+354)
			else:
				toggle("Tilt for depth","Move the phone to look around things","tilt",y+354)
			toggle("Full speed","As many pictures a second as the screen can show. Off: 60, cooler phone","hz",y+472)
		"touch" when Desk.mode != "touch":
			toggle("Jump with "+Desk.name_of("up","key")+" too","Then the up arrow lifts them, together with a blow","wjump",y)
			toggle("Vibration","A gamepad beats with your heart","haptics",y+118)
		"touch":
			slider("Button size","scale",.7,1.35,y)
			toggle("Vibration","It beats with your heart","haptics",y+118)
			put(UI.para("The left thumb can rest anywhere on the left half of the screen. The stick comes to it.",UI.fn,33,Color(.66,.72,.86)),Vector2(0,y+262),Vector2(w,90))
		"help":
			help(y-14)
		"about":
			put(UI.para("Ma Sœur, la Lune\nA game by Adnan Naous (VC351).",UI.fi,46,Color(.92,.94,1.0)),Vector2(0,y),Vector2(w,130))
			put(UI.para("Characters, portraits, painted scenes, icon and music were made for this game. Scenery uses free (CC0) models and photographed materials from Poly Haven and Quaternius. The map of the moon is by NASA.",UI.fb,34,Color(.74,.79,.92)),Vector2(0,y+160),Vector2(w,260))
func slider(l: String, k: String, lo: float, hi: float, y: float) -> void:
	var s := Sld.new()
	s.text = l
	s.lo = lo
	s.hi = hi
	s.v = G.cfg[k]
	put(s,Vector2(0,y),Vector2(body.size.x,112))
	s.moved.connect(func(v): G.cfg[k] = v; Snd.volumes(); G.main.hud.layout())
func toggle(l: String, sub: String, k: String, y: float) -> void:
	var s := Tog.new()
	s.text = l
	s.sub = sub
	s.on = G.cfg[k]
	put(s,Vector2(0,y),Vector2(body.size.x,112))
	s.tapped.connect(func(): G.cfg[k] = not G.cfg[k]; s.on = G.cfg[k]; G.save_cfg(); G.main.resize())
func choice(l: String, sub: String, names: Array, cur: int, y: float, cb: Callable) -> void:
	put(RowL.new(l,sub),Vector2(0,y),Vector2(body.size.x*.44,112))
	var bs: Array = []
	var w := body.size.x*.56/names.size()
	for i in names.size():
		var b := Word.new(names[i],38,1)
		b.on = i == cur
		put(b,Vector2(body.size.x*.44+i*w,y),Vector2(w,112))
		bs.append(b)
		var ii := i
		b.tapped.connect(func():
			cb.call(ii)
			for j in bs.size():
				bs[j].on = j == ii)
func help(y: float) -> void:
	## one line for each thing the hands can do, with the sign that is on the button
	if Desk.mode != "touch":
		put(Desk.page(0,0,0,title),Vector2(0,y),Vector2(body.size.x,body.size.y-y))
		return
	var L := [["left","Walk","Left thumb. Push further to run."],["jump","Jump","Hold it to go higher."],["strike","Lantern","Tap for three blows. Hold for a heavy one. Hit when their eyes flash and the blow goes back to them."],["use","Use","Doors, people, things on the ground."],["down","Down","Pull the left thumb down to drop through thin floors."]]
	if title or G.flag("flare"):
		L.append(["flare","Moon Flare","Burns the dead, lights cold lamps, opens sleeping flowers."])
	if title or G.has("brooch"):
		L.append(["dash","Moth Step","A quick step through danger."])
	L.append(["lantern","Shrines","Kneel to heal and save. Each one teaches you something the first time."])
	L.insert(3,["up","Lift and fall","Push up and tap: they fly. In the air, pull down and tap: you fall on them."])
	L.append(["hand","The slow moment","When the world goes grey: tap the light, hold it, or swipe the way it points."])
	var H := HelpL.new()
	H.L = L
	put(H,Vector2(0,y),Vector2(body.size.x,body.size.y-y))
func _process(dt: float) -> void:
	a = move_toward(a,0.0 if closing else 1.0,dt*(4.0 if closing else 2.8))
	modulate.a = smoothstep(0,1,a)
	bt += dt
	if body and is_instance_valid(body):
		for c in body.get_children():
			if c.has_meta("i"):
				# the lines rise out of the dark one after the other
				var u := smoothstep(0.0,1.0,clampf((bt-.045*int(c.get_meta("i")))/.42,0,1))
				c.modulate.a = u
				c.position.y = float(c.get_meta("y"))+(1.0-u)*26.0
	if closing and a <= 0:
		closed.emit()
		queue_free()
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and a > .5:
		close()
		get_viewport().set_input_as_handled()
class Paint extends Control:
	## a painting of the story, far away in the dark, turning slowly
	var want := ""
	var cur := ""
	var u := 0.0
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = FX.mat("menupic",{})
	func _process(d: float) -> void:
		t += d
		if cur != want:
			u = move_toward(u,0.0,d*3.0)
			if u <= 0:
				cur = want
		else:
			u = move_toward(u,1.0,d*.9)
		queue_redraw()
	func _draw() -> void:
		if cur == "":
			return
		var k := maxf(size.x/1920.0,size.y/1080.0)*1.10
		for i in Pics.N[cur]:
			var z = k*(1.0+.02*i+.012*sin(t*.11))
			var s = Vector2(1920,1080)*z
			var o = (size-s)*.5+Vector2(size.x*.10+sin(t*.09)*(14.0+16.0*i),cos(t*.07)*(6.0+6.0*i))
			draw_texture_rect(FX.tex("%s_%d" % [cur,i]),Rect2(o,s),false,Color(1,1,1,smoothstep(0,1,u)))
class Word extends UI.Btn:
	## a word on the dark. Chosen, it steps forward and a low light lies under it
	var m := 0.0
	var base := Color(.70,.75,.88,.78)
	var pool := 0.0            # a little night behind the word when there is a picture under it
	func _init(tx := "", s := 60, align := 0) -> void:
		super(tx,"",s)
		al = align
		f = UI.fi
	func _process(dt: float) -> void:
		h = lerpf(h,1.0 if down else 0.0,1.0-exp(-dt*(24.0 if down else 6.0)))
		m = lerpf(m,1.0 if on else 0.0,1.0-exp(-dt*9.0))
		queue_redraw()
	func _draw() -> void:
		var w := f.get_string_size(text,0,-1,sz).x
		var x := (size.x-w)*.5 if al == 1 else 26.0*m
		var y := size.y*.5+sz*.30
		var g := maxf(m*.55,h)
		if g > .01:
			UI.dot(self,Vector2(x+w*.5,y-sz*.28),w*.62+90,Color(.56,.68,1.0,.34*g),sz*1.15)
			UI.ray(self,Vector2(x-14,y+sz*.36),Vector2(x+w+14,y+sz*.36),5.0,Color(.86,.92,1.0,.85*g))
		if pool > 0:
			UI.dot(self,Vector2(x+w*.5,y-sz*.28),w*.62+110,Color(.004,.006,.014,pool),sz*1.5)
		draw_string(f,Vector2(x,y),text,0,-1,sz,base.lerp(Color(1,1,1,1),clampf(m+h,0,1)))
class RowL extends Control:
	var text := ""
	var sub := ""
	func _init(t := "", s := "") -> void:
		text = t
		sub = s
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Menu.row(self,text,sub,0.0)
static func row(c: Control, text: String, sub: String, h: float) -> void:
	if h > .01:
		UI.dot(c,Vector2(c.size.x*.5,c.size.y*.5),c.size.x*.60,Color(.50,.62,1.0,.20*h),c.size.y*.85)
	c.draw_string(UI.fi,Vector2(0,c.size.y*.5+(2.0 if sub != "" else 14.0)),text,0,-1,42,Color(.92,.94,1.0))
	if sub != "":
		c.draw_string(UI.fn,Vector2(0,c.size.y*.5+40.0),sub,0,-1,28,Color(.60,.66,.80))
class Tog extends UI.Btn:
	## a moon that is full or dark
	var m := -1.0
	func _process(dt: float) -> void:
		h = lerpf(h,1.0 if down else 0.0,1.0-exp(-dt*(24.0 if down else 6.0)))
		m = lerpf(m,1.0 if on else 0.0,1.0-exp(-dt*9.0)) if m >= 0 else (1.0 if on else 0.0)
		queue_redraw()
	func _draw() -> void:
		Menu.row(self,text,sub,h)
		var o := Vector2(size.x-70,size.y*.5)
		UI.dot(self,o,70,Color(.60,.74,1.0,.46*maxf(m,0)))
		UI.icon(self,"full",o,17,Color(.55,.62,.80,.30).lerp(Color(1,1,1,1),maxf(m,0)))
		var s := "On" if on else "Off"
		draw_string(UI.fi,Vector2(size.x-140-UI.fi.get_string_size(s,0,-1,38).x,size.y*.5+13),s,0,-1,38,Color(.60,.66,.80).lerp(Color(1,1,1),maxf(m,0)))
class Slot extends UI.Btn:
	var id := ""
	var m := -1.0
	func _init(i: String, o: bool) -> void:
		super("","",30)
		id = i
		on = o
	func _process(dt: float) -> void:
		super(dt)
	func _draw() -> void:
		UI.dot(self,size*.5,size.x*.62,Color(.56,.68,1.0,.10+.40*h))
		UI.icon(self,id,size/2,size.x*(.22+.05*h),Color(.86,.90,1.0,.55+.45*h))
class Tally extends Control:
	var q: Array
	func _init(z: Array) -> void:
		q = z
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		UI.icon(self,q[0],Vector2(28,34),22,Color(.86,.90,1.0,.9))
		draw_string(UI.fb,Vector2(74,46),q[1],0,-1,36,Color(.80,.84,.94))
		for i in q[3]:
			var o := Vector2(74+UI.fb.get_string_size(q[1],0,-1,36).x+54+i*48,34)
			if i < q[2]:
				UI.dot(self,o,34,Color(.60,.74,1.0,.6))
			UI.icon(self,"full",o,10,Color(1,1,1,1) if i < q[2] else Color(.55,.62,.80,.26))
class HelpL extends Control:
	var L: Array = []
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var two := size.x > 900.0
		var n := int(ceil(L.size()/2.0)) if two else L.size()
		var w := size.x/2.0-24.0 if two else size.x
		var h := minf(size.y/n,170.0)
		var z := 38 if h > 124.0 else 32
		for i in L.size():
			var o := Vector2((i/n)*(w+48.0),(i%n)*h)
			UI.dot(self,o+Vector2(48,h*.42),74,Color(.62,.74,1.0,.16+.05*sin(FX.t*1.6+i)))
			UI.icon(self,L[i][0],o+Vector2(48,h*.42),25,Color(.94,.96,1.0))
			draw_string(UI.fi,o+Vector2(112,h*.32),L[i][1],0,-1,z+4,Color(.94,.96,1.0))
			draw_multiline_string(UI.fb,o+Vector2(112,h*.32+z),L[i][2],0,w-118,z-8,3 if h > 124 else 2,Color(.70,.75,.88))
class Big extends Control:
	var id := ""
	func _init(i: String) -> void:
		id = i
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var o := size/2
		var b := 1.0+.05*sin(FX.t*1.3)
		UI.dot(self,o,size.x*.95*b,Color(.46,.58,1.0,.20))
		UI.dot(self,o,size.x*.46*b,Color(.70,.82,1.0,.30))
		UI.icon(self,id,o+Vector2(0,sin(FX.t*1.1)*5),size.x*.30,Color(1,1,1))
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
		var u := 1.0-t/1.8
		UI.dot(self,size/2,60,Color(.62,.78,1,.5*u))
		World.draw_moon(self,size/2,15,ph,Color(.86,.93,1,u))
class Sld extends Control:
	signal moved(v)
	var text := ""
	var v := .5
	var lo := 0.0
	var hi := 1.0
	var dn := false
	var h := 0.0
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.pressed and e.position.x < size.x*.40:
				return
			dn = e.pressed
			if dn:
				go(e.position.x)
			else:
				Snd.play("ui_tap",-7)
		elif e is InputEventMouseMotion and dn:
			go(e.position.x)
	func _process(d: float) -> void:
		h = lerpf(h,1.0 if dn else 0.0,1.0-exp(-d*10.0))
		queue_redraw()
	func go(x: float) -> void:
		var x0 := size.x*.44
		v = lerpf(lo,hi,clampf((x-x0)/(size.x-70.0-x0),0,1))
		moved.emit(v)
	func _draw() -> void:
		Menu.row(self,text,"",h)
		var y := size.y/2
		var x0 := size.x*.44
		var x1 := size.x-70.0
		var x := lerpf(x0,x1,(v-lo)/(hi-lo))
		UI.ray(self,Vector2(x0,y),Vector2(x1,y),4.0,Color(.62,.70,.90,.34))
		UI.ray(self,Vector2(x0,y),Vector2(x+8,y),5.0,Color(.86,.92,1.0,.95))
		UI.dot(self,Vector2(x,y),lerpf(52.0,84.0,h),Color(.62,.76,1.0,lerpf(.40,.75,h)))
		UI.icon(self,"full",Vector2(x,y),15.0+4.0*h,Color(1,1,1))
