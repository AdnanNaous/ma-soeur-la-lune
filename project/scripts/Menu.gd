class_name Menu extends Control
## The dark behind the eyes: goals, bag, journal, settings. The world stays there, out of focus; words lie on it like breath
## on glass. No boxes, no lines. What you touch takes light, and so does what the keys or the pad have reached.
var tab := "goal"
var part := "pic"               # the open page of the settings
var body: Page
var words := {}
var parts := {}
var veil: ColorRect
var paint: Dust
var sel := ""
var a := 0.0
var closing := false
var opaque: bool:              # nothing of the game can be seen: it need not be drawn
	get:
		return a >= 1.0 and peek <= 0.0 and not closing
var title := false
var bt := 0.0
var peek := 0.0                 # the menu steps aside so that a setting can be judged on the game itself
var keepc: Control              # the one control that stays while it does
var ask: Ask
signal closed
const PARTS := [["pic","Picture"],["sound","Sound"],["touch","Buttons"],["text","Language"],["help","How to play"],["about","Credits"]]
const SupportLink := preload("res://scripts/SupportLink.gd")
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	veil = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.material = FX.mat("veil",{"src":G.main.blur_tex(),"dim":.74 if not title else .66})
	add_child(veil)
	paint = Dust.new()
	add_child(paint)
	Snd.play("ui_open",-5)
	if tab == "help":
		tab = "set"
		part = "help"
	if title and tab in ["goal","bag","quest"]:
		tab = "set"
	var L: Array = [["_x","Continue"],["goal","Goals"],["bag","Bag"],["quest","Journal"],["set","Settings"],["_t","Leave"]]
	if title:
		L = [["_x","Back"]]
		for q in PARTS:
			L.append(["p:"+q[0],q[1]])
		if OS.has_feature("android") or OS.has_feature("windows"):
			L.append(["p:updates","Updates"])
	for q in L:
		var b := Word.new(q[1],62 if not title else 54)
		add_child(b)
		words[q[0]] = b
		var k: String = q[0]
		match k:
			"_x":
				b.tapped.connect(close)
			"_t":
				b.sub = "The night is kept"
				b.tapped.connect(func(): G.save(); G.save_cfg(); closing = true; G.main.to_title())
			_:
				b.tapped.connect(func(): go(k))
	resized.connect(lay)
	lay()
func go(k: String) -> void:
	if k.begins_with("p:"):
		part = k.substr(2)
		k = "set"
	show_tab(k)
func close() -> void:
	if not closing:
		if title and part == "updates" and G.main.updates.has_unseen_notes(str(G.cfg.updates_seen)):
			G.cfg.updates_seen = G.main.updates.installed
		closing = true
		Snd.play("ui_back",-8)
		G.save_cfg()
func back() -> void:
	## the back gesture, Escape and B: one step out, never two
	if ask and is_instance_valid(ask):
		ask.no()
	elif editor and is_instance_valid(editor):
		editor.done()
	elif tapper and is_instance_valid(tapper):
		tapper.gone = true
	else:
		close()
func lay() -> void:
	var sf: Vector4 = G.main.hud.sf
	veil.material.set_shader_parameter("asp",size.x/maxf(1.0,size.y))
	paint.size = size
	pivot_offset = size*.5
	var n := words.size()
	var st := minf(126.0 if not title else 118.0,(size.y-sf.y-sf.w-40.0)/n)
	var y := size.y*.5-st*n*.5
	for k in words:
		words[k].position = Vector2(sf.x+34,y)
		words[k].size = Vector2(col()-20.0,st)
		words[k].set_meta("x",words[k].position.x)
		y += st
	show_tab(tab)
func col() -> float:
	return clampf(size.x*.20,330.0,420.0)
func show_tab(k: String) -> void:
	if k == "help":
		k = "set"
		part = "help"
	var again := k == tab and body != null
	tab = k
	bt = 0.0
	for q in words:
		words[q].on = q == k or (title and q == "p:"+part)
	if body:
		body.queue_free()
	parts = {}
	body = Page.new()
	body.menu = self
	var sf: Vector4 = G.main.hud.sf
	var x := sf.x+34.0+col()+70.0
	body.position = Vector2(x,sf.y+26)
	body.size = Vector2(minf(size.x-x-sf.z-50.0,1640.0),size.y-sf.y-sf.w-52)
	add_child(body)
	match k:
		"goal": goals()
		"bag": bag()
		"quest": quests()
		"set": settings()
	body.start()
	if UI.keys and not again:
		focus_first.call_deferred()
func focus_first() -> void:
	if body and is_instance_valid(body):
		for c in body.inner.get_children():
			if c is Control and c.focus_mode == Control.FOCUS_ALL and c.visible:
				c.grab_focus()
				return
	words["_x"].grab_focus()
func put(c: Control, p: Vector2, s := Vector2.ZERO, par: Control = null) -> Control:
	c.position = p
	if s != Vector2.ZERO:
		c.size = s
	(par if par else body.inner).add_child(c)
	return c
func head(t: String, y: float) -> float:
	## a quiet heading. Returns where the next thing may begin
	var rtl := I18n.contains_arabic(I18n.tr_text(t))
	var z := LocalizedDraw.fit_size(UI.fi,t,UI.read(42,2.8),body.size.x)
	var l := UI.label(t,UI.fi,z,Color(.58,.67,.87),HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT)
	put(l,Vector2(0,y),Vector2(body.size.x,0) if rtl else Vector2.ZERO)
	return y+UI.read(42,2.8)*1.5
# ------------------------------------------------------------------ goals
func goals() -> void:
	var w := body.size.x
	var y := maxf(8.0,body.size.y*.10)
	y = head(G.QUESTS.main.n,y)
	var z := UI.z(60)
	put(Ink.new(G.goal(),UI.fi,z,Color(.97,.97,1.0)),Vector2(0,y),Vector2(w,LocalizedDraw.block_size(UI.fi,G.goal(),0,w,z).y+16))
	y += LocalizedDraw.block_size(UI.fi,G.goal(),0,w,z).y+60.0
	var side := false
	for id in ["salt","lamps","crows"]:
		var st := G.qstep(id)
		if st < 0:
			continue
		if not side:
			side = true
			y = head("Promises",y)
		var q: Dictionary = G.QUESTS[id]
		var last: bool = st >= q.s.size()-1
		var tx: String = q.s[mini(st,q.s.size()-1)]
		var e := Errand.new()
		e.ic = {"salt":"salt","lamps":"lantern","crows":"feather"}[id]
		e.n = q.n
		e.t = tx
		e.ok = last
		if id == "lamps":
			e.k = mini(4,G.d.lamps.size())
			e.of = 4
		elif id == "crows":
			e.k = mini(3,int(G.d.crows))
			e.of = 3
		var h := e.high(w)
		put(e,Vector2(0,y),Vector2(w,h))
		y += h+22.0
	put(UI.para("%s.   %s" % [World.ZN[G.main.world.zone].n if G.main.world and G.main.world.zone in World.ZN else "",UI.clock(G.d.time)],UI.fn,UI.z(35),Color(.56,.63,.80)),Vector2(0,maxf(y+20.0,body.size.y-60.0)),Vector2(w,44))
# ------------------------------------------------------------------ bag
func bag() -> void:
	var it: Array = G.d.items.duplicate()
	if sel == "" or not sel in it:
		sel = it[0]
	var w := body.size.x
	var H := body.size.y
	var by := maxf(4.0,H*.02)
	var big := minf(320.0,H*.32)
	put(Big.new(sel),Vector2(w*.5-big*.5,by),Vector2(big,big))
	put(UI.label(G.ITEMS[sel][0],UI.fi,UI.z(58),Color(.94,.95,1.0),HORIZONTAL_ALIGNMENT_CENTER),Vector2(0,by+big-10.0),Vector2(w,UI.z(58)*1.3))
	var t := UI.para(G.item_text(sel),UI.fb,UI.read(39,2.6),Color(.82,.85,.94))
	put(t,Vector2(w*.10,by+big+UI.z(58)*1.3),Vector2(w*.80,170))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ty := by+big+UI.z(58)*1.3+LocalizedDraw.block_size(UI.fb,G.item_text(sel),0,w*.80,UI.read(39,2.6)).y+24.0
	if sel == "book":
		var tg := Word.new("Put it away, and take the lantern" if G.flag("book_on") else "Carry it instead of the lantern",42,1)
		put(tg,Vector2(w*.5-420,ty),Vector2(840,92))
		ty += 92.0
		tg.tapped.connect(func(): G.set_flag("book_on",not G.flag("book_on")); Snd.play("page_1",-3); show_tab("bag"))
	var low := 104.0 if G.flag("flare") else 0.0
	var cw := minf(176.0,w/minf(8.0,it.size()))
	var rows := int(ceil(it.size()*cw/maxf(cw,w-1.0)))
	var per := int(ceil(float(it.size())/rows))
	var sy := maxf(ty,H-low-rows*164.0)
	for i in it.size():
		var c := Slot.new(it[i],it[i] == sel)
		var r := i/per
		var inrow := mini(per,it.size()-r*per)
		put(c,Vector2(w*.5-cw*inrow*.5+(i%per)*cw,sy+r*164.0),Vector2(cw,164))
		var id: String = it[i]
		c.tapped.connect(func(): sel = id; show_tab("bag"); refocus(id))
	if G.flag("flare"):
		var b := Word.new("Hum the lullaby",42,1)
		put(b,Vector2(w*.5-240,sy+rows*164.0+4.0),Vector2(480,96))
		b.tapped.connect(hum.bind(w*.5))
func refocus(id: String) -> void:
	if UI.keys:
		for c in body.inner.get_children():
			if c is Slot and c.id == id:
				c.grab_focus()
func hum(x: float) -> void:
	var bd := body
	for k in World.MEL:
		if not is_instance_valid(bd):
			return
		Snd.play("mbox_%d" % (k+1),0,1.0,0.0)
		put(Note.new([1,2,3,4,6][k]),Vector2(x-22+randf_range(-120,120),bd.size.y-150),Vector2(44,44),bd.inner)
		await get_tree().create_timer(.5).timeout
# ------------------------------------------------------------------ journal
func quests() -> void:
	var w := body.size.x
	var y := 8.0
	if G.d.shards.size() == 0:
		put(UI.para("Nothing yet. The small lights know something about you.",UI.fi,UI.z(46),Color(.80,.84,.95)),Vector2(0,body.size.y*.32),Vector2(w,200))
		return
	y = head("What I remember",y)
	var i: int = G.d.shards.size()-1
	while i >= 0:
		var tx: String = Story.mem(i)
		var new: bool = i == G.d.shards.size()-1
		var z := UI.z(50 if new else 42)
		var f: Font = UI.fi if new else UI.fn
		var h: float = LocalizedDraw.block_size(f,tx,0,w-40.0,z).y
		var al := maxf(.62,1.0-.07*(G.d.shards.size()-1-i))
		put(UI.para(tx,f,z,Color(.96,.97,1.0) if new else Color(.80,.84,.95,al)),Vector2(0,y),Vector2(w-40.0,h+8.0))
		y += h+(34.0 if new else 24.0)
		i -= 1
# ------------------------------------------------------------------ settings
func settings() -> void:
	var w := body.size.x
	var y := 10.0
	if not title:
		var f := UI.z(44)
		var tw := 0.0
		for q in PARTS:
			tw += LocalizedDraw.measure(UI.fi,q[1],0,-1,f).x
		while tw > w-PARTS.size()*18.0 and f > 26:
			f -= 1
			tw = 0.0
			for q in PARTS:
				tw += LocalizedDraw.measure(UI.fi,q[1],0,-1,f).x
		var gap := (w-tw)/PARTS.size()
		var x := 0.0
		for q in PARTS:
			var ww := LocalizedDraw.measure(UI.fi,q[1],0,-1,f).x+gap
			var b := Word.new(q[1],f,1)
			b.raw = true
			b.on = q[0] == part
			b.set_meta("bar",true)
			put(b,Vector2(x,0),Vector2(ww,104),body)
			var k: String = q[0]
			b.tapped.connect(func(): part = k; show_tab("set"))
			x += ww
		body.top = 118.0
	match part:
		"pic":
			var lv := Level.new()
			lv.names = UI.levels()
			lv.best = UI.advise()
			lv.v = clampi(int(G.cfg.quality),0,lv.names.size()-1)
			put(lv,Vector2(0,y),Vector2(w,Level.high(w)))
			lv.moved.connect(func(i): UI.set_level(i); cool_off(); look(lv,1.1))
			y += lv.size.y+6.0
			if title and OS.has_feature("android"):
				y = hd_background_row(y)
			var br := slider("Brightness","Turn it up until you can only just see the third girl","bright",.6,1.6,y,true)
			br.moved.connect(func(_v): UI.apply())
			y = low
			var cal := Calib.new()
			put(cal,Vector2(w*.44,y),Vector2(w*.56-70.0,190.0))
			y += 206.0
			var fp: Array = [30,60,120] if Cool.can() else [30,60]      # 120 only after this phone has shown that it holds them (Cool.gd)
			var ch := choice("Pictures a second",{30:"Cool phone, long evening",60:"Smooth",120:"Very smooth, if your screen can do it. Warmer phone"},fp,mini(int(G.cfg.get("fps",60)),fp[-1]),y,func(v): UI.set_fps(v))
			y += ch+4.0
			var sh := slider("Sharpness","Less is softer, and easier for the phone","sharp",.5,1.0,y,false)
			sh.let.connect(func(): UI.sharp(); look(sh,.9))
			y = low
			if not Desk.pc:
				y = toggle("Keep it cool","When the phone is hot or tired the picture gets a little softer, and comes back when it has rested","cool",y)
			y = toggle("Old screen","The bent glass of an old television","crt",y,true)
			y = toggle("Shaking picture","When something heavy lands","shake",y)
			for k in ["blur","mblur","motion"]:      # Main knows which: what the picture does while it moves
				if typeof(G.cfg.get(k)) == TYPE_BOOL:
					y = toggle("Motion blur","The picture runs a little at its edges when it moves fast",k,y)
			if Desk.pc:
				y = toggle("Full screen","F11 does the same","full",y)
			else:
				y = toggle("Tilt for depth","Move the phone to look around things","tilt",y)
		"sound":
			slider("Music","","music",0.0,1.0,y,false).moved.connect(func(_v): Snd.volumes())
			y = low
			var s2 := slider("Sounds and voices","","sfx",0.0,1.0,y,false)
			s2.moved.connect(func(_v): Snd.volumes())
			s2.let.connect(func(): Snd.play("bell_3",-4))
			y = low
			var tr := Row.new("Listen","A bell passes you from left to right. If it does not, turn the headphones around",42)
			tr.right = "Play"
			put(tr,Vector2(0,y),Vector2(w,Row.high(tr,w)))
			tr.tapped.connect(func(): listen(tr))
			y += tr.size.y+6.0
			var ti := Row.new("Timing",timing(),42)
			ti.right = "Tap along"
			put(ti,Vector2(0,y),Vector2(w,Row.high(ti,w)))
			ti.tapped.connect(func(): tapper = Tapper.new(); tapper.menu = self; add_child(tapper))
			y += ti.size.y+6.0
			y = toggle("Vibration","It beats with your heart","haptics",y)
			var sm: String = {AudioServer.SPEAKER_MODE_STEREO:"stereo. Best with headphones, every sound has its place",AudioServer.SPEAKER_SURROUND_31:"surround 3.1",AudioServer.SPEAKER_SURROUND_51:"surround 5.1",AudioServer.SPEAKER_SURROUND_71:"surround 7.1"}.get(AudioServer.get_speaker_mode(),"stereo")
			put(UI.para("You hear it in "+sm+".",UI.fn,UI.read(39,2.6),Color(.60,.67,.83)),Vector2(0,y+14),Vector2(w,60))
		"touch":
			var pv := Thumb.new()
			put(pv,Vector2(0,y),Vector2(w,330.0))
			y += 346.0
			var mv := Row.new("Move the buttons","Put every button where your thumb already is",42)
			mv.right = "Open"
			put(mv,Vector2(0,y),Vector2(w,Row.high(mv,w)))
			mv.tapped.connect(edit)
			y += mv.size.y+6.0
			slider("Size","","ui_scale",.8,1.4,y,false).moved.connect(func(_v): UI.apply())
			y = low
			slider("Distance from the corner","For long thumbs, and for round corners","reach",0.0,1.0,y,false).moved.connect(func(_v): UI.apply())
			y = low
			y = toggle("Left-handed","The buttons change sides, and so does the stick","lefty",y)
			slider("How easy to see","","btn_a",.25,1.0,y,false)
			y = low
			y = toggle("Vibration","It beats with your heart","haptics",y)
			put(UI.para("The walking thumb can rest anywhere on its half of the screen. The stick comes to it.",UI.fn,UI.read(39,2.6),Color(.60,.67,.83)),Vector2(0,y+10),Vector2(w,90))
		"text":
			y += choice("Language",{"English":"English","العربية":"العربية"},["English","العربية"],"العربية" if G.cfg.language == "ar" else "English",y,func(v): G.set_language("ar" if v == "العربية" else "en"); show_tab.call_deferred("set"))
			var ex := Sample.new()
			put(ex,Vector2(0,y),Vector2(w,330.0))
			y += 346.0
			var s3 := slider("Size of the letters","","text_scale",.8,1.4,y,false)
			s3.let.connect(func(): show_tab("set"))
		"help":
			help(y)
		"updates":
			if OS.has_feature("android") or OS.has_feature("windows"):
				update_page(y)
		"about":
			var y0 := y
			y += credit_paragraph("Ma Sœur, la Lune",UI.fi,UI.z(62),Color(.95,.96,1.0),w,y)+10.0
			var author_z := UI.read(42,2.8)
			y += maxf(credit_paragraph("A game by Adnan Naous (VC351).",UI.fb,author_z,Color(.88,.90,.98),w,y)+22.0,author_z*1.9)
			for t in ["Figures, painted scenes, music and most sounds were made for this game.","Scenery uses free models and photographed materials from Poly Haven. The movements come from the free library of Quaternius. Some basic sounds are from the free SFXMint set.","The map of the moon is by NASA. It was grey when they made it.","Letters: Cormorant Garamond, EB Garamond and Amiri (SIL OFL)."]:
				var z := UI.read(42,2.8)
				y += credit_paragraph(t,UI.fb,z,Color(.74,.79,.92),w,y)+22.0
			y = support_row(y,w)
			y = Gauge.page(self,w,y0,y)      # hidden: seven taps on the name
func support_row(y: float, w: float) -> float:
	# A single optional link, placed after the existing Credits text.
	var row := Row.new("Support Me","",42)
	row.right = "Ko-fi"
	put(row,Vector2(0,y),Vector2(w,Row.high(row,w)))
	row.tapped.connect(func():
		row.right = "Ko-fi" if SupportLink.open() == OK else "Unavailable"
		row.queue_redraw())
	return y + row.size.y + 6.0

func credit_paragraph(t: String, f: Font, z: int, c: Color, w: float, y: float) -> float:
	# A Label's actual wrapped minimum height includes its line spacing and fallback font metrics.
	# Do not advance the next paragraph using separate Font/TextParagraph approximations.
	var l := UI.para(t,f,z,c)
	put(l,Vector2(0,y),Vector2(w,60.0))
	l.size.y = maxf(l.size.y,l.get_combined_minimum_size().y)
	return l.size.y
func hd_background_row(y: float) -> float:
	var manager: HDBackgroundDownload = G.main.hd_backgrounds.download
	var w := body.size.x
	var row := Row.new("HD backgrounds","Optional high-resolution scenery (up to 5.7 MB). Applies on the next High, Ultra or Extreme game start.",42)
	var refresh := func():
		if is_instance_valid(row):
			row.right = "Cancel" if manager.active else ("Ready" if HDBackgroundPack.all_ready() else "Download")
			row.queue_redraw()
	refresh.call()
	put(row,Vector2(0,y),Vector2(w,maxf(150,Row.high(row,w))))
	var prog := func(done: int,total: int):
		if is_instance_valid(row):
			row.sub = I18n.fmt("Downloading: %.1f / %.1f MB",[done/1000000.0,total/1000000.0])
			row.right = "Cancel"
			row.queue_redraw()
	var end := func(ok: bool, message: String):
		if is_instance_valid(row):
			row.sub = "Ready for the next High, Ultra or Extreme game start." if ok else message
			refresh.call()
	manager.progress.connect(prog)
	manager.finished.connect(end)
	row.tree_exiting.connect(func():
		if is_instance_valid(manager):
			if manager.progress.is_connected(prog): manager.progress.disconnect(prog)
			if manager.finished.is_connected(end): manager.finished.disconnect(end),CONNECT_ONE_SHOT)
	row.tapped.connect(func():
		if manager.active:
			manager.cancel()
			return
		var missing := HDBackgroundPack.missing_bytes(HDBackgroundPack.missing_files())
		if missing <= 0:
			refresh.call()
			return
		confirm(I18n.fmt("Download %.1f MB of optional HD backgrounds? Wi-Fi recommended. Continue on your current connection?",missing/1000000.0),"Download","Cancel",func():
			var free := DirAccess.open("user://")
			var err := manager.start(true,false,true,free.get_space_left() if free else 0)
			if err != OK and is_instance_valid(row):
				row.sub = "Could not start. Check your connection and available space."
				refresh.call()))
	return y+row.size.y+6.0
static func localized_update_summary(update: UpdateCheck) -> String:
	match update.state:
		"checking": return I18n.fmt("%s · Checking…",update.version_label())
		"current": return I18n.fmt("%s · You're up to date.",update.version_label())
		"available": return I18n.fmt("%s · v%s is available (%s).",[update.version_label(),str(update.available.version),update.offered_size_text()])
		"offline": return I18n.fmt("%s · Could not connect. Play offline.",update.version_label())
		"unavailable": return I18n.fmt("%s · No verified update available.",update.version_label())
		"preview": return I18n.tr_text("Test build · Public updates are disabled.")
		_: return I18n.fmt("%s · Check for a published update.",update.version_label())
func update_page(y: float) -> void:
	var update: UpdateCheck = G.main.updates
	var w := body.size.x
	# The exact installed version's notes work even if offline.
	if not update.notes.is_empty():
		y = head(I18n.fmt("What's new · %s",update.version_label()),y)
		for note in update.notes:
			var z := UI.read(39,2.6)
			var line := "• "+I18n.tr_text(note)
			var h := LocalizedDraw.block_size(UI.fn,line,0,w,z).y+16.0
			put(UI.para(line,UI.fn,z,Color(.86,.91,1.0)),Vector2(0,y),Vector2(w,h))
			y += h+5.0
		y += 24.0
	# Windows builds use the verified external launcher, not the APK
	# browser/installer. The installed notes above remain available offline.
	if OS.has_feature("windows"):
		return
	y = head("Game updates",y)
	# This independent metadata-only action stays available even when an
	# update is already offered. No APK or patch transfer starts on a check.
	var check_row := Row.new("Check for updates","Checks this edition only. No download starts.",42)
	var check_refresh := func():
		if not is_instance_valid(check_row): return
		check_row.right = "Wait" if update.delta_busy() or update.state == "checking" else "Check"
		check_row.queue_redraw()
	check_refresh.call()
	put(check_row,Vector2(0,y),Vector2(w,maxf(120.0,Row.high(check_row,w))))
	update.changed.connect(check_refresh)
	check_row.tree_exiting.connect(func():
		if is_instance_valid(update) and update.changed.is_connected(check_refresh): update.changed.disconnect(check_refresh),CONNECT_ONE_SHOT)
	check_row.tapped.connect(func():
		if not update.delta_busy() and update.state != "checking": update.check())
	y += check_row.size.y+12.0
	var initial_summary := update.delta_summary() if not update.delta_summary().is_empty() else localized_update_summary(update)
	var row := Row.new("Published version · Lite" if update.edition == UpdateCheck.LITE_EDITION else "Published version · Full",initial_summary,42)
	row.arrow_when_empty = false
	row.right = I18n.tr_text(update.delta_action()) if not update.delta_action().is_empty() else ("Download" if update.state == "available" else ("Wait" if update.state == "checking" else ""))
	var row_height := maxf(150.0,Row.high(row,w))
	# Reserve height for the longest localized delta status, keeping subsequent
	# controls in place while streaming updates redraw the row.
	if is_instance_valid(update.delta_manager):
		for status_text in AndroidDeltaDownload.STATUS_TEXTS:
			row.sub = I18n.tr_text(status_text)
			row_height = maxf(row_height,Row.high(row,w))
		row.sub = initial_summary
	put(row,Vector2(0,y),Vector2(w,row_height))
	var refresh := func():
		if is_instance_valid(row):
			row.sub = update.delta_summary() if not update.delta_summary().is_empty() else localized_update_summary(update)
			row.right = I18n.tr_text(update.delta_action()) if not update.delta_action().is_empty() else ("Download" if update.state == "available" else ("Wait" if update.state == "checking" else ""))
			row.queue_redraw()
	update.changed.connect(refresh)
	row.tree_exiting.connect(func():
		if is_instance_valid(update) and update.changed.is_connected(refresh):
			update.changed.disconnect(refresh),CONNECT_ONE_SHOT)
	row.tapped.connect(func():
		var patch_action := update.delta_action()
		if patch_action == "Cancel":
			update.cancel_delta()
		elif patch_action == "Wait":
			return
		elif patch_action in ["Patch","Retry"]:
			confirm(I18n.fmt("Download and verify a smaller update (%s)? The installed APK must match exactly. Android will ask before installation.",update.delta_size_text()),"Download","Cancel",func(): update.start_delta())
		elif patch_action == "Unavailable":
			return
		elif patch_action == "Install":
			confirm("Install the verified update? Keep your existing app to preserve saves. Android will ask before installation.","Install","Cancel",func():
				update.install_delta())
		elif update.state == "available":
			confirm(I18n.fmt("Download the official Android update (%s)? Android will ask before installation. Use Wi-Fi if your data is limited. Keep your existing app to preserve saves.",update.size_text()),"Download","Cancel",func():
				if update.download() != OK:
					update.state = "offline"
					update.changed.emit()))
	y += row.size.y+12.0
	# Feature-enabled Android builds always retain a separate full-download
	# consent route, including after install permission denial or patch failure.
	if is_instance_valid(update.delta_manager):
		var full := Row.new(I18n.tr_text("Full package (same edition)"),I18n.tr_text("Optional fallback. Uses more data than a patch."),42)
		full.arrow_when_empty = false
		full.right = "Download" if update.state == "available" else ""
		var full_refresh := func():
			if not is_instance_valid(full): return
			full.sub = I18n.fmt("Optional fallback. Full package size: %s.",update.size_text()) if update.state == "available" else I18n.tr_text("Optional fallback. Uses more data than a patch.")
			full.right = "Wait" if update.delta_manager.state in ["validating","downloading","reconstructing"] or update.state == "checking" else ("Download" if update.state == "available" else "")
			full.queue_redraw()
		full_refresh.call()
		update.changed.connect(full_refresh)
		full.tree_exiting.connect(func():
			if is_instance_valid(update) and update.changed.is_connected(full_refresh): update.changed.disconnect(full_refresh),CONNECT_ONE_SHOT)
		put(full,Vector2(0,y),Vector2(w,maxf(120.0,Row.high(full,w))))
		full.tapped.connect(func():
			if update.delta_manager.state in ["validating","downloading","reconstructing"]: return
			if update.state == "available":
				confirm(I18n.fmt("Download the official Android update (%s)? Android will ask before installation. Use Wi-Fi if your data is limited. Keep your existing app to preserve saves.",update.size_text()),"Download","Cancel",func(): update.download()))
		y += full.size.y+12.0
	y = toggle("Check automatically","Check at the title and periodically while you remain there. Never download automatically; play offline anytime.","updates_auto",y)
	put(UI.para("Updates are installed by Android. Do not uninstall the existing game. You can keep playing offline.",UI.fn,UI.read(37,2.6),Color(.64,.70,.85)),Vector2(0,y+14),Vector2(w,116))
func look(c: Control, s: float) -> void:
	## step aside for a moment: the setting is judged on the game, not on a word
	keepc = c
	peek = s
func listen(tr: Control) -> void:
	for i in 5:
		if not is_instance_valid(tr):
			return
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/bell_%d.ogg" % (i+1))
		p.bus = "SFX"
		var bus := AudioServer.get_bus_index("SFX")
		var pan := AudioEffectPanner.new()
		pan.pan = lerpf(-1.0,1.0,i/4.0)
		AudioServer.add_bus()
		var n := AudioServer.bus_count-1
		AudioServer.set_bus_name(n,"Pan%d" % n)
		AudioServer.set_bus_send(n,AudioServer.get_bus_name(bus))
		AudioServer.add_bus_effect(n,pan)
		p.bus = AudioServer.get_bus_name(n)
		var nm := p.bus
		G.main.add_child(p)
		p.play()
		p.finished.connect(func():
			p.queue_free()
			var j := AudioServer.get_bus_index(nm)
			if j > 0:
				AudioServer.remove_bus(j))
		tr.h = 1.0
		await get_tree().create_timer(.42).timeout
var tapper: Tapper
func timing() -> String:
	var n := int(G.cfg.get("tap_ms",0))
	return "Wireless headphones are always a little late. Tap along with a bell once, and the game knows by how much"+(". Now: %d thousandths of a second" % n if n != 0 else "")
var editor: Editor
func edit() -> void:
	editor = Editor.new()
	editor.menu = self
	add_child(editor)
var low := 0.0                  # where the last row ended
static func tall(sub: String, w: float) -> float:
	## a row is as high as its words need, in the size the player reads them
	return maxf(122.0,UI.read(48,3.1)*1.02+(LocalizedDraw.block_size(UI.fn,sub,0,w,UI.read(37,2.5)).y if sub != "" else 0.0)+30.0)
func slider(l: String, sub: String, k: String, lo: float, hi: float, y: float, see: bool) -> Sld:
	var s := Sld.new()
	s.text = l
	s.sub = sub
	s.lo = lo
	s.hi = hi
	s.v = float(G.cfg[k])
	var h := tall(sub,body.size.x*.40)
	put(s,Vector2(0,y),Vector2(body.size.x,h))
	low = y+h+4.0
	s.moved.connect(func(v): G.cfg[k] = v; if see: look(s,.7))
	s.let.connect(func(): G.save_cfg())
	return s
func cool_off() -> void:
	## a level chosen by hand is kept exactly: the switch below says so at once
	for c in body.find_children("*","",true,false):
		if c is Tog and c.get_meta("k","") == "cool":
			c.on = G.cfg.cool
func toggle(l: String, sub: String, k: String, y: float, see := false) -> float:
	var s := Tog.new(l,sub,42)
	s.on = G.cfg[k]
	s.set_meta("k",k)
	put(s,Vector2(0,y),Vector2(body.size.x,Row.high(s,body.size.x)))
	s.tapped.connect(func():
		G.cfg[k] = not G.cfg[k]
		s.on = G.cfg[k]
		G.save_cfg()
		if k in ["lefty","reach"]:
			UI.apply()
		if k == "haptics" and s.on:
			FX.buzz(60,.8)
		G.main.resize()
		if see:
			look(s,1.0))
	return y+s.size.y+4.0
func choice(l: String, say: Dictionary, vals: Array, cur, y: float, cb: Callable) -> float:
	## a few words to choose from, and under them what the chosen one means
	var w := body.size.x
	var r := RowL.new(l,str(say.get(cur,"")))
	var h := 122.0
	for k in say:
		h = maxf(h,tall(str(say[k]),w*.40))
	put(r,Vector2(0,y),Vector2(w*.40,h))
	var bs: Array = []
	var bw := (w*.56-30.0)/vals.size()
	for i in vals.size():
		var b := Word.new(str(vals[i]),44,1)
		b.on = vals[i] == cur
		put(b,Vector2(w*.44+i*bw,y),Vector2(bw,h))
		bs.append(b)
		var ii := i
		b.tapped.connect(func():
			cb.call(vals[ii])
			r.sub = str(say.get(vals[ii],""))
			r.queue_redraw()
			for j in bs.size():
				bs[j].on = j == ii)
	return h+4.0
func help(y: float) -> void:
	## one line for each thing the hands can do, with the sign that is on the button
	if Desk.mode != "touch":
		put(Desk.page(0,0,0,title),Vector2(0,y),Vector2(body.size.x,body.size.y-y))
		return
	var L := [["left","Walk","Left thumb. Push further to run."],["jump","Jump","Hold it to go higher."],["strike","Lantern","Tap for three blows. Hold for a heavy one. Hit when their eyes flash and the blow goes back to them."],["up","Lift and fall","Push up and tap: they fly. In the air, pull down and tap: you fall on them."],["use","Use","Doors, people, things on the ground."],["down","Down","Pull the left thumb down to drop through thin floors."]]
	if title or G.flag("flare"):
		L.append(["flare","Moon Flare","Burns the dead, lights cold lamps, opens sleeping flowers."])
	if title or G.has("brooch"):
		L.append(["dash","Moth Step","A quick step through danger."])
	L.append(["lantern","Rest points","Rest to heal and save. Each lantern gives you something the first time."])
	L.append(["hand","The slow moment","When the world goes grey: tap the light, hold it, or swipe the way it points."])
	var w := body.size.x
	var two := w > 1000.0
	var cw := w/2.0-26.0 if two else w
	var yy := [y,y]
	for i in L.size():
		var c := (i%2) if two else 0
		var e := HelpI.new()
		e.q = L[i]
		var h := e.high(cw)
		put(e,Vector2(c*(cw+52.0),yy[c]),Vector2(cw,h))
		yy[c] += h+14.0
func confirm(q: String, yes: String, no: String, cb: Callable) -> void:
	ask = Ask.new(q,yes,no,cb)
	add_child(ask)
func _process(dt: float) -> void:
	var rd := minf(dt/maxf(.05,Engine.time_scale),.05)
	a = move_toward(a,0.0 if closing else 1.0,rd*(4.2 if closing else 2.6))
	var e := UI.soft(a) if not closing else a*a
	peek = maxf(0.0,peek-rd)
	var pk := smoothstep(0.0,.35,peek)
	veil.material.set_shader_parameter("a",smoothstep(0.0,1.0,a)*(1.0-pk))
	modulate.a = smoothstep(0.0,.6,a)
	paint.modulate.a = e*(1.0-pk)
	bt += rd
	# everything comes from a little nearer than it rests, and leaves the same way
	scale = Vector2.ONE*lerpf(1.045 if not closing else .975,1.0,e)
	var i := 0
	for k in words:
		var u := UI.soft((a*1.5-i*.07))
		words[k].modulate.a = u*(1.0-pk*.96)
		words[k].position.x = float(words[k].get_meta("x"))-(1.0-u)*44.0+G.main.tilt.x*4.0
		i += 1
	if body and is_instance_valid(body):
		body.pk = pk
		body.keepc = keepc if peek > 0.0 else null
	if closing and a <= 0:
		closed.emit()
		queue_free()
func _input(e: InputEvent) -> void:
	UI.sense(e)
	if (e.is_action_pressed("menu") or e.is_action_pressed("ui_cancel")) and a > .5 and not closing:
		back()
		get_viewport().set_input_as_handled()
	elif UI.keys and get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_accept")):
		if ask and is_instance_valid(ask):
			ask.first()
		else:
			focus_first()
		get_viewport().set_input_as_handled()

# ==================================================================== the parts it is made of
class Page extends Control:
	## what lies beside the words. It can be pushed up and down with the thumb, and thins out at its ends instead of being cut
	var inner: Control
	var menu: Menu
	var top := 0.0
	var center := true
	var y := 0.0
	var v := 0.0
	var most := 0.0
	var id := -1
	var p0 := Vector2.ZERO
	var y0 := 0.0
	var drag := false
	var t := 0.0
	var pk := 0.0
	var keepc: Control
	var bar_t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner = Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(inner)
	func start() -> void:
		var i := 0
		var low := 0.0
		for c in inner.get_children():
			c.set_meta("i",i)
			c.set_meta("y",c.position.y)
			c.modulate.a = 0.0
			low = maxf(low,c.position.y+c.size.y)
			i += 1
		var free := size.y-top-low-30.0
		if free > 0.0 and center:
			top += free*.40
		inner.position.y = top
		most = maxf(0.0,low+30.0-(size.y-top))
		for c in inner.get_children():
			if c is Control and c.focus_mode == Control.FOCUS_ALL:
				c.focus_entered.connect(func(): if UI.keys: reach(c))
	func reach(c: Control) -> void:
		## keys move the page as well
		var cy: float = float(c.get_meta("y",c.position.y))
		var h := size.y-top
		y = clampf(clampf(y,cy+c.size.y-h+70.0,cy-70.0),0.0,most)
	func _input(e: InputEvent) -> void:
		if menu == null or menu.closing or most <= 0.0 or (menu.editor and is_instance_valid(menu.editor)) or (menu.ask and is_instance_valid(menu.ask)) or (menu.tapper and is_instance_valid(menu.tapper)):
			return
		if e is InputEventScreenTouch:
			if e.pressed and id < 0 and Rect2(global_position+Vector2(-20,top),size-Vector2(-40,top)).has_point(e.position):
				id = e.index
				p0 = e.position
				y0 = y
				drag = false
				v = 0.0
			elif not e.pressed and e.index == id:
				id = -1
				drag = false
		elif e is InputEventScreenDrag and e.index == id:
			var d: Vector2 = e.position-p0
			if not drag and absf(d.y) > 18.0 and absf(d.y) > absf(d.x)*1.3:
				drag = true
				for c in inner.get_children():      # the finger is not pressing any more, it is pushing
					if c is UI.Btn:
						c.down = false
					elif c is Sld:
						c.stop()
			if drag:
				var ny := clampf(y0-d.y,-60.0,most+60.0)
				v = lerpf(v,(ny-y)*60.0,.35)
				y = ny
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			v += 900.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -900.0
	func _process(dt: float) -> void:
		var rd := minf(dt/maxf(.05,Engine.time_scale),.05)
		t += rd
		if id < 0:
			y += v*rd
			v *= exp(-rd*4.2)
			var to := clampf(y,0.0,most)
			y = lerpf(y,to,1.0-exp(-rd*14.0))
		bar_t = 1.0 if drag or absf(v) > 20.0 else maxf(0.0,bar_t-rd*1.4)
		var h := size.y-top
		for c in inner.get_children():
			if not c.has_meta("i"):
				continue
			var u := UI.soft((t-.040*int(c.get_meta("i")))/.42)
			var cy: float = float(c.get_meta("y"))-y
			c.position.y = cy+(1.0-u)*30.0
			var e := 1.0
			if most > 0.0:
				e = smoothstep(-c.size.y*.75,-c.size.y*.05+6.0,cy)*smoothstep(h+c.size.y*.02,h-c.size.y*.80,cy)
				c.mouse_filter = c.mouse_filter if not c is UI.Btn and not c is Sld else (Control.MOUSE_FILTER_STOP if e > .35 else Control.MOUSE_FILTER_IGNORE)
			c.modulate.a = u*e*(1.0 if c == keepc else 1.0-pk*.97)
			c.visible = c.modulate.a > .004
		for c in get_children():
			if c.has_meta("bar"):
				c.modulate.a = 1.0-pk*.97
		queue_redraw()
	func _draw() -> void:
		if most > 0.0:
			var h := size.y-top
			var k := h/(h+most)
			var o := Vector2(size.x+18.0,top+h*clampf(y/maxf(1.0,most),0,1)*(1.0-k)+h*k*.5)
			UI.dot(self,o,5.0,Color(.80,.88,1.0,(.22+.40*bar_t)*(1.0-pk)),h*k*.62)
class Dust extends Control:
	## a little light in the room behind the words
	var P: Array = []
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 26:
			P.append([randf(),randf(),randf_range(.3,1.0),randf()*TAU])
	func _process(d: float) -> void:
		t += minf(d,.05)
		queue_redraw()
	func _draw() -> void:
		var tl: Vector2 = G.main.tilt
		for q in P:
			var z: float = q[2]
			var x := fposmod(q[0]+t*.0035*z+sin(t*.21+q[3])*.012+tl.x*.012*z,1.0)
			var y := fposmod(q[1]-t*.0045*z,1.0)
			UI.dot(self,Vector2(x,y)*size,2.0+5.0*z*z,Color(.74,.84,1.0,.20*z*(.55+.45*sin(t*.8+q[3]))))
class Word extends UI.Btn:
	## a word on the dark. Chosen, it steps forward and a low light lies under it
	var m := 0.0
	var base := Color(.72,.77,.90,.86)
	var pool := 0.0            # a little night behind the word when there is a picture under it
	var raw := false           # sz is a finished size already
	var seen := 0.0
	func _init(tx := "", s := 60, align := 0) -> void:
		super(tx,"",s)
		al = align
		f = UI.fi
		flat = true
	func _ready() -> void:
		aura_n = UI.Aura.new(54.0,.0)
		add_child(aura_n)
	func _process(dt: float) -> void:
		var rd := minf(dt/maxf(.05,Engine.time_scale),.05)
		h = lerpf(h,1.0 if down else 0.0,1.0-exp(-rd*(24.0 if down else 5.0)))
		fo = lerpf(fo,1.0 if focused() else 0.0,1.0-exp(-rd*12.0))
		m = lerpf(m,1.0 if on else 0.0,1.0-exp(-rd*8.0))
		var zz := LocalizedDraw.fit_size(f,text,sz if raw else UI.z(sz),size.x-50.0)
		var w := LocalizedDraw.measure(f,text,0,-1,zz).x
		var x := LocalizedDraw.lane_x(text,size.x,w,al == 1,26.0*m+ (12.0 if I18n.contains_arabic(I18n.tr_text(text)) else 0.0))
		aura_n.hold(Rect2(x-8.0,size.y*.5-zz*.42,w+16.0,zz*.84))
		aura_n.material.set_shader_parameter("night",maxf(pool,.55*maxf(m,h)))
		aura_n.k = maxf(pool,maxf(maxf(m*.9,h),fo))
		aura_n.step(rd,maxf(maxf(m*.46,h),fo*(.62+.10*sin(FX.t*2.4))))
		aura_n.visible = aura_n.k > .01 or aura_n.u < 1.3
		if aura_n.u < 1.3:
			aura_n.k = maxf(aura_n.k,1.0-aura_n.u/1.3)
		queue_redraw()
	func _draw() -> void:
		var zz := LocalizedDraw.fit_size(f,text,sz if raw else UI.z(sz),size.x-50.0)
		var w := LocalizedDraw.measure(f,text,0,-1,zz).x
		var x := LocalizedDraw.lane_x(text,size.x,w,al == 1,26.0*m+ (12.0 if I18n.contains_arabic(I18n.tr_text(text)) else 0.0))
		var y := size.y*.5+zz*.30-(zz*.18 if sub != "" else 0.0)
		var g := maxf(maxf(m*.7,h),fo)
		if g > .01:
			UI.ray(self,Vector2(x-14,y+zz*.36),Vector2(x+w+14,y+zz*.36),4.0,Color(.86,.92,1.0,.75*g))
		LocalizedDraw.line(self,f,Vector2(x,y),text,0,-1,zz,base.lerp(Color(1,1,1,1),clampf(m+h+fo,0,1)))
		if sub != "":
			var zs := LocalizedDraw.fit_size(UI.fn,sub,int(zz*.46),size.x-50.0,16)
			var sw := LocalizedDraw.measure(UI.fn,sub,0,-1,zs).x
			var sx := LocalizedDraw.lane_x(sub,size.x,sw,al == 1,26.0*m+12.0) if I18n.contains_arabic(I18n.tr_text(sub)) else x+2.0
			LocalizedDraw.line(self,UI.fn,Vector2(sx,y+zz*.62),sub,0,-1,zs,Color(.67,.73,.89,.92))
class RowL extends Control:
	var text := ""
	var sub := ""
	func _init(t := "", s := "") -> void:
		text = t
		sub = s
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Menu.row(self,text,sub,size.x)
static func row(c: Control, text: String, sub: String, w: float, g := 0.0) -> void:
	## the name of a setting and a plain sentence, one under the other, always in the middle of the row
	var z := LocalizedDraw.fit_size(UI.fi,text,UI.read(48,3.1),w)
	var zs := UI.read(37,2.5)
	var hs := LocalizedDraw.block_size(UI.fn,sub,0,w,zs).y if sub != "" else 0.0
	var y := (c.size.y-(z*1.02+hs))*.5
	var x := LocalizedDraw.lane_x(text,w,LocalizedDraw.measure(UI.fi,text,0,-1,z).x)
	LocalizedDraw.line(c,UI.fi,Vector2(x,y+z*.84),text,0,-1,z,Color(.92,.94,1.0).lerp(Color(1,1,1),g))
	if sub != "":
		LocalizedDraw.block(c,UI.fn,Vector2(0,y+z*1.02+zs*.95),sub,0,w,zs,-1,Color(.64,.70,.85))
class Row extends UI.Btn:
	## a whole line that is one button
	var right := ""
	var arrow_when_empty := true
	func _init(t := "", s := "", z := 42) -> void:
		super(t,"",z)
		sub = s
		flat = true
	static func high(r: Row, w: float) -> float:
		return maxf(122.0,UI.read(48,3.1)*1.02+LocalizedDraw.block_size(UI.fn,r.sub,0,w-300.0,UI.read(37,2.5)).y+30.0)
	## Arabic action labels stay in their own 300 px lane at large text scale.
	## One bounded proportional adjustment; no iterative shaping every frame.
	static func action_metrics(f: Font, t: String, z: int, limit: float) -> Vector2:
		var w := LocalizedDraw.measure(f,t,0,-1,z).x
		if w > limit and I18n.contains_arabic(I18n.tr_text(t)):
			z = maxi(22,int(floor(z*limit/maxf(1.0,w))))
			w = LocalizedDraw.measure(f,t,0,-1,z).x
		return Vector2(z,w)
	func _ready() -> void:
		aura_n = UI.Aura.new(48.0,.0)
		add_child(aura_n)
		resized.connect(func(): aura_n.hold(Rect2(-6,size.y*.18,size.x+12,size.y*.64)))
		aura_n.hold(Rect2(-6,size.y*.18,size.x+12,size.y*.64))
	func _process(dt: float) -> void:
		super(dt)
		scale = Vector2.ONE
		aura_n.k = maxf(maxf(h if not self is Tog else (1.0 if down else 0.0),fo),1.0-aura_n.u/1.3)
		aura_n.visible = aura_n.k > .01
		aura_n.step(0.0,(.65 if down else 0.0)+fo*.50)
	func _draw() -> void:
		Menu.row(self,text,sub,size.x-300.0,maxf(h,fo))
		var action := action_metrics(UI.fi,right,UI.read(48,3.1),234.0)
		var z := int(action.x)
		var w := action.y
		LocalizedDraw.line(self,UI.fi,Vector2(size.x-46.0-w,size.y*.5+z*.30),right,0,-1,z,Color(.80,.87,1.0).lerp(Color(1,1,1),maxf(h,fo)))
		if arrow_when_empty or not right.is_empty():
			UI.icon(self,"right",Vector2(size.x-16.0,size.y*.5+2.0),13.0,Color(.80,.87,1.0,.8))
class Tog extends Row:
	## a moon that is full or dark
	var m := -1.0
	func _process(dt: float) -> void:
		m = lerpf(m,1.0 if on else 0.0,1.0-exp(-dt*9.0)) if m >= 0 else (1.0 if on else 0.0)
		super(dt)
	func _draw() -> void:
		Menu.row(self,text,sub,size.x-300.0,fo)
		var k := maxf(m,0)
		var o := Vector2(size.x-62,size.y*.5)
		UI.dot(self,o,40,Color(.004,.006,.016,.8))
		UI.dot(self,o,74,Color(.60,.74,1.0,.42*k))
		Liquid.pool(self,o,17.0+2.0*k,Color(.50,.57,.76,.34).lerp(Color(.96,.98,1,1),k),1.2,1.2,global_position.y)
		var s := "On" if on else "Off"
		var z := UI.read(44,2.9)
		LocalizedDraw.line(self,UI.fi,Vector2(size.x-130-LocalizedDraw.measure(UI.fi,s,0,-1,z).x,size.y*.5+z*.32),s,0,-1,z,Color(.60,.66,.80).lerp(Color(1,1,1),k))
class Slot extends UI.Btn:
	var id := ""
	func _init(i: String, o: bool) -> void:
		super("","",30)
		id = i
		on = o
		flat = true
	func _ready() -> void:
		aura_n = UI.Aura.new(48.0,.7)
		add_child(aura_n)
		resized.connect(func(): aura_n.hold(Rect2(size*.5-Vector2(26,26),Vector2(52,52))))
		aura_n.hold(Rect2(size*.5-Vector2(26,26),Vector2(52,52)))
	func _draw() -> void:
		var e := maxf(h,fo)
		UI.icon(self,id,size/2+Vector2(0,-6.0*e),minf(size.x,size.y)*(.23+.05*e),Color(.86,.90,1.0,.62+.38*e))
class Errand extends Control:
	## a promise: the thing it is about, what is left to do, how much of it is done
	var ic := ""
	var n := ""
	var t := ""
	var k := 0
	var of := 0
	var ok := false
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func high(w: float) -> float:
		return maxf(104.0,UI.z(45)*1.2+LocalizedDraw.block_size(UI.fb,t,0,w-110.0,UI.read(39,2.6)).y+12.0)
	func _draw() -> void:
		var al := .55 if ok else 1.0
		UI.dot(self,Vector2(44,46),64,Color(.62,.74,1.0,.14*al))
		UI.icon(self,ic,Vector2(44,46),27,Color(.90,.93,1.0,.95*al))
		var z := UI.z(45)
		LocalizedDraw.line(self,UI.fi,Vector2(108,z*.92),n,0,-1,z,Color(.94,.95,1.0,al))
		var x := 108.0+LocalizedDraw.measure(UI.fi,n,0,-1,z).x+46.0
		for i in of:
			var o := Vector2(x+i*44.0,z*.66)
			if i < k:
				UI.dot(self,o,30,Color(.60,.74,1.0,.6*al))
			Liquid.pool(self,o,9.0,Color(1,1,1,al) if i < k else Color(.55,.62,.80,.26),1.3,1.0,i*2.0)
		LocalizedDraw.block(self,UI.fb,Vector2(108,z*1.16+UI.read(39,2.6)*.92),t,0,size.x-110.0,UI.read(39,2.6),-1,Color(.74,.79,.92,al))
class HelpI extends Control:
	var q: Array
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func high(w: float) -> float:
		return maxf(104.0,UI.z(45)*1.15+LocalizedDraw.block_size(UI.fb,q[2],0,w-112.0,UI.read(42,2.8)).y+10.0)
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		UI.dot(self,Vector2(46,46),72,Color(.62,.74,1.0,.13+.04*sin(FX.t*1.6+position.y)))
		UI.icon(self,q[0],Vector2(46,46),26,Color(.94,.96,1.0))
		var z := UI.z(45)
		LocalizedDraw.line(self,UI.fi,Vector2(110,z*.86),q[1],0,-1,z,Color(.94,.96,1.0))
		LocalizedDraw.block(self,UI.fb,Vector2(110,z*1.10+UI.read(42,2.8)*.9),q[2],0,size.x-112.0,UI.read(42,2.8),-1,Color(.73,.78,.90))
class Ink extends Control:
	## a sentence that writes itself, letter after letter
	var s := ""
	var f: Font
	var z := 40
	var c := Color.WHITE
	var t := -.18
	func _init(tx: String, ff: Font, zz: int, cc: Color) -> void:
		s = tx
		f = ff
		z = zz
		c = cc
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		if t < 4.0:
			t += minf(d,.05)
			queue_redraw()
	func _draw() -> void:
		UI.ink(self,f,s,Vector2(0,z*.86),size.x,z,c,t*46.0)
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
		UI.dot(self,o,size.x*.95*b,Color(.46,.58,1.0,.16))
		UI.dot(self,o,size.x*.46*b,Color(.70,.82,1.0,.26))
		var tl: Vector2 = G.main.tilt
		UI.icon(self,id,o+Vector2(9,14+sin(FX.t*1.1)*5)+tl*8.0,size.x*.31,Color(0,0,.01,.42))
		UI.icon(self,id,o+Vector2(0,sin(FX.t*1.1)*5)-tl*8.0,size.x*.30,Color(1,1,1))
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
	signal let
	var text := ""
	var sub := ""
	var v := .5
	var lo := 0.0
	var hi := 1.0
	var dn := false
	var h := 0.0
	var fo := 0.0
	var hold := 0.0
	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
	func stop() -> void:
		dn = false
	func _gui_input(e: InputEvent) -> void:
		UI.sense(e)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.x < size.x*.40:
				return
			var was := dn
			dn = e.pressed
			if dn:
				FX.buzz(6,.2)
				go(e.position.x)
			elif was:
				Snd.play("ui_tap",-9)
				let.emit()
			accept_event()
		elif e is InputEventMouseMotion and dn:
			go(e.position.x)
		elif e.is_action_pressed("ui_left",true) or e.is_action_pressed("ui_right",true):
			v = clampf(v+(hi-lo)*(.05 if e.is_action_pressed("ui_right",true) else -.05),lo,hi)
			h = 1.0
			moved.emit(v)
			let.emit()
			accept_event()
	func _process(d: float) -> void:
		h = lerpf(h,1.0 if dn else 0.0,1.0-exp(-d*9.0))
		fo = lerpf(fo,1.0 if UI.keys and has_focus() else 0.0,1.0-exp(-d*12.0))
		queue_redraw()
	func go(x: float) -> void:
		var x0 := size.x*.44
		v = lerpf(lo,hi,clampf((x-x0)/(size.x-62.0-x0),0,1))
		moved.emit(v)
	func _draw() -> void:
		Menu.row(self,text,sub,size.x*.40,maxf(h,fo))
		var y := size.y/2
		var x0 := size.x*.44
		var x1 := size.x-62.0
		var x := lerpf(x0,x1,clampf((v-lo)/(hi-lo),0,1))
		var g := maxf(h,fo)
		UI.dot(self,Vector2((x0+x1)*.5,y),(x1-x0)*.62,Color(.004,.006,.016,.45),34.0)
		UI.line(self,Vector2(x0,y),Vector2(x1,y),2.4,Color(.62,.70,.90,.30),.08,.08)
		UI.line(self,Vector2(x0,y),Vector2(x,y),9.0+4.0*g,Color(.56,.70,1.0,.16+.12*g),.16,.0)
		UI.line(self,Vector2(x0,y),Vector2(x,y),3.2+g,Color(.88,.94,1.0,.95),.16,.0)
		UI.dot(self,Vector2(x,y),lerpf(54.0,96.0,g),Color(.62,.76,1.0,lerpf(.34,.70,g)))
		Liquid.pool(self,Vector2(x,y),15.0+6.0*g,Color(.96,.98,1),1.2,1.2+g,global_position.y)
		if g > .02:
			Liquid.ripple(self,Vector2(x,y),34.0+8.0*g,7.0,Color(.80,.89,1.0,.75*g),1.4,1.0)
class Level extends Control:
	## six pictures of the same moon, from a thin one to a full one
	signal moved(i)
	var names: Array = []
	var best := 3
	var v := 3
	var down := -1
	var g: Array = [0.0,0.0,0.0,0.0,0.0,0.0]
	var fo := 0.0
	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
	static func high(_w: float) -> float:
		return 128.0+UI.read(38,2.6)*3.9+UI.z(29)
	func at(i: int) -> Vector2:
		var w := size.x/names.size()
		return Vector2(w*(i+.5),UI.z(29)+46.0)
	func _gui_input(e: InputEvent) -> void:
		UI.sense(e)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			var i := clampi(int(e.position.x/(size.x/names.size())),0,names.size()-1)
			if e.pressed:
				down = i if e.position.y < at(0).y+96.0+UI.read(38,2.6) else -1
			elif down >= 0:
				if i == down:
					pick(i)
				down = -1
			accept_event()
		elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
			pick(clampi(v+(1 if e.is_action_pressed("ui_right") else -1),0,names.size()-1))
			accept_event()
	func pick(i: int) -> void:
		FX.buzz(8,.25)
		Snd.play("ui_tap",-4)
		if i != v:
			v = i
			moved.emit(i)
	func _process(d: float) -> void:
		fo = lerpf(fo,1.0 if UI.keys and has_focus() else 0.0,1.0-exp(-d*12.0))
		for i in names.size():
			g[i] = lerpf(g[i],1.0 if i == v or i == down else 0.0,1.0-exp(-d*9.0))
		queue_redraw()
	func _draw() -> void:
		var n := names.size()
		var a_ := at(0)
		var b_ := at(n-1)
		UI.dot(self,(a_+b_)*.5,(b_.x-a_.x)*.70,Color(.004,.006,.016,.55),90.0)
		UI.ray(self,a_,b_,3.0,Color(.62,.70,.90,.22))
		for i in n:
			var o := at(i)
			var k: float = g[i]
			UI.dot(self,o,60.0,Color(.004,.006,.016,.85))
			UI.dot(self,o,(58.0+40.0*k)*(1.0+.03*sin(FX.t*1.8)),Color(.62,.76,1.0,.07+.34*k+.16*fo*k))
			# the lit part of the moon grows with what is in the picture
			var r := 21.0+7.0*k
			Liquid.moon(self,o,r,4.0*(i+1.0)/n,Color(.66,.73,.90,.62).lerp(Color(1,1,1,1),k),.6+.8*k)
			var z := UI.read(38,2.6)
			var nm := str(names[i][0])
			while LocalizedDraw.measure(UI.fi,nm,0,-1,z).x > size.x/n-8.0 and z > 18:
				z -= 1
			UI.txtc(self,UI.fi,o+Vector2(0,58.0+z*.8),nm,z,Color(.70,.76,.91,.88).lerp(Color(1,1,1),k),0)
			if i == best:      # what this phone can hold
				var zb := UI.z(29)
				var s := "best here"
				var w := LocalizedDraw.measure(UI.fn,s,0,-1,zb).x
				UI.txtc(self,UI.fn,o-Vector2(0,48.0),s,zb,Color(.80,.88,1.0,.95),0)
				UI.line(self,o+Vector2(-w*.5,-40.0),o+Vector2(w*.5,-40.0),1.6,Color(.80,.88,1.0,.45),.3,.3)
		# in plain words, what the chosen one means
		var zs := UI.read(38,2.6)
		LocalizedDraw.block(self,UI.fn,Vector2(0,at(0).y+78.0+UI.read(38,2.6)+zs*1.1),str(names[v][1]),HORIZONTAL_ALIGNMENT_CENTER,size.x,zs,2,Color(.80,.85,.97))
class Calib extends Control:
	## three girls in the dark, each darker than the one before
	var tx: Texture2D
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var b := float(G.cfg.bright)
		var t := Loader.Scene.pic("ls_girl")
		var ts := t.get_size()
		UI.dot(self,size*.5,size.x*.70,Color(.002,.003,.006,.97),size.y*.80)
		for i in 3:
			var o := Vector2(size.x*(.22+.28*i),size.y*.96)
			var l: float = [.30,.115,.040][i]*pow(b,1.8)
			var h := size.y*.86
			UI.dot(self,o-Vector2(0,h*.45),h*.72,Color(.55*l*1.2,.68*l*1.2,l*1.35,.85),h*.72)
			draw_texture_rect(t,Rect2(o-Vector2(h*ts.x/ts.y*.5,h),Vector2(h*ts.x/ts.y,h)),false,Color(.001,.0015,.003,1.0))
			UI.dot(self,o-Vector2(-h*.02,h*.80),5.0,Color(l*2.4,l*2.5,l*2.7,.9))
class Sample extends Control:
	## how the game will speak to you
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var o := Vector2(size.x*.5,0)
		UI.dot(self,size*.5,size.x*.60,Color(.004,.006,.014,.60),size.y*.70)
		var z := UI.z(50)
		var speaker := "Monsieur Vautrin"
		var speaker_w := LocalizedDraw.measure(UI.fi,speaker,0,-1,z).x
		var speaker_x := 20.0+LocalizedDraw.lane_x(speaker,size.x-40.0,speaker_w)
		LocalizedDraw.line(self,UI.fi,Vector2(speaker_x,z),speaker,0,-1,z,Color(.68,.82,1.0))
		LocalizedDraw.block(self,UI.fb,Vector2(20,z*1.2+UI.z(44)),"The tall house, back up the street. You know the way.",0,size.x-40.0,UI.z(44),2,UI.SIL)
		UI.txtc(self,UI.fi,Vector2(o.x,size.y-24.0),"Nine nights ago, the moon stopped moving.",UI.z(44),Color(.96,.96,1.0),0)
class Thumb extends Control:
	## the buttons as they are now, small
	var night: UI.Aura
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		# a small window on the night, without a frame
		night = UI.Aura.new(54.0,.94)
		add_child(night)
	func _process(d: float) -> void:
		var H: Hud = G.main.hud
		var k := minf(size.y/H.size.y,size.x/H.size.x)
		var s := H.size*k
		night.hold(Rect2((size-s)*.5+Vector2(18,18),s-Vector2(36,36)))
		night.step(d,.16)
		queue_redraw()
	func _draw() -> void:
		var H: Hud = G.main.hud
		var k := minf(size.y/H.size.y,size.x/H.size.x)
		var o := Vector2((size.x-H.size.x*k)*.5,0)
		H.mini(self,o,k)
class Editor extends Control:
	## the real buttons over the real game: take one and put it where the thumb is
	var menu: Menu
	var who := ""
	var off := Vector2.ZERO
	var a := 0.0
	var gone := false
	var ok: UI.Btn
	var re: UI.Btn
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		ok = UI.Btn.new("Done","",44)
		re = UI.Btn.new("As it was","",44)
		for b in [ok,re]:
			b.f = UI.fi
			b.size = Vector2(300,104)
			add_child(b)
		ok.tapped.connect(done)
		re.tapped.connect(func(): G.cfg.btn = {}; G.main.hud.layout(); G.save_cfg())
		resized.connect(lay)
		lay()
		if UI.keys:
			ok.grab_focus.call_deferred()
	func lay() -> void:
		var sf: Vector4 = G.main.hud.sf
		ok.position = Vector2(size.x*.5+20.0,sf.y+18.0)
		re.position = Vector2(size.x*.5-320.0,sf.y+18.0)
	func done() -> void:
		gone = true
		G.save_cfg()
	func _gui_input(e: InputEvent) -> void:
		var H: Hud = G.main.hud
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			who = ""
			if e.pressed:
				var bd := 1.0
				for k in Hud.MOVES:
					var d: float = e.position.distance_to(H.B[k].p)/(H.B[k].r*1.5)
					if d < bd:
						bd = d
						who = k
				if who != "":
					off = H.B[who].p-e.position
					FX.buzz(12,.3)
			else:
				G.save_cfg()
		elif e is InputEventMouseMotion and who != "":
			H.shift(who,e.position+off)
	func _process(d: float) -> void:
		a = move_toward(a,0.0 if gone else 1.0,d*4.0)
		modulate.a = a
		menu.keepc = null
		menu.peek = maxf(menu.peek,.36*a) if not gone else 0.0
		queue_redraw()
		if gone and a <= 0.0:
			queue_free()
	func _draw() -> void:
		var H: Hud = G.main.hud
		draw_rect(Rect2(Vector2.ZERO,size),Color(.004,.006,.014,.42))
		H.mini(self,Vector2.ZERO,1.0,who)
		UI.txtc(self,UI.fi,Vector2(size.x*.5,size.y*.42),"Take a button and move it",UI.z(48),Color(.94,.96,1.0),0)
		UI.txtc(self,UI.fn,Vector2(size.x*.5,size.y*.42+UI.z(46)),"The stick needs no place. It comes to your thumb",UI.read(39,2.6),Color(.70,.77,.92),0)
class Tapper extends Control:
	## a bell and a moon that beat together. Eight taps say how late the ear and the finger are
	const SPB := .75
	const N := 24
	var menu: Menu
	var a := 0.0
	var gone := false
	var pl: AudioStreamPlayer
	var D: Array = []
	var done_ := -1.0
	var res := 0.0
	var pulse := 0.0
	var ok: UI.Btn
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		process_mode = Node.PROCESS_MODE_ALWAYS
		pl = AudioStreamPlayer.new()
		pl.stream = song()
		pl.bus = "SFX"
		add_child(pl)
		pl.play()
		Snd.duck = 1.0
		ok = UI.Btn.new("Done","",44)
		ok.f = UI.fi
		ok.size = Vector2(300,104)
		add_child(ok)
		ok.tapped.connect(func(): gone = true)
		resized.connect(lay)
		lay()
	func lay() -> void:
		ok.position = Vector2(size.x*.5-150.0,size.y-G.main.hud.sf.w-128.0)
	static func song() -> AudioStreamWAV:
		var hz := 22050
		var b := PackedByteArray()
		b.resize(int(hz*SPB*N)*2)
		for i in N:
			var o := int(hz*SPB*i)
			var f := 523.25 if i%4 == 0 else 392.0
			for j in int(hz*.34):
				var t := float(j)/hz
				var v := (sin(TAU*f*t)+.45*sin(TAU*f*2.76*t)*exp(-t*9.0)+.2*sin(TAU*f*5.4*t)*exp(-t*22.0))*exp(-t*11.0)*minf(1.0,t*900.0)
				b.encode_s16((o+j)*2,int(clampf(v*.42,-1,1)*32000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = hz
		w.data = b
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(hz*SPB*N)
		return w
	func now() -> float:
		return pl.get_playback_position()+AudioServer.get_time_since_last_mix()-clampf(AudioServer.get_output_latency(),0.0,.35)
	func tap() -> void:
		var d := wrapf(now(),-SPB*.5,SPB*.5)
		pulse = 1.0
		FX.buzz(8,.3)
		if done_ >= 0.0:
			return
		D.append(d)
		if D.size() >= 10:      # the first two taps only find the beat
			var L := D.slice(2)
			L.sort()
			res = (L[3]+L[4])*.5
			done_ = 0.0
			G.cfg.tap_ms = clampf(roundf(res*1000.0),-120.0,400.0)
			if absf(G.cfg.tap_ms) < 18.0:
				G.cfg.tap_ms = 0.0
			G.save_cfg()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			tap()
	func _input(e: InputEvent) -> void:
		if (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo() and not e.is_action("ui_cancel") and done_ < 0.0:
			tap()
			get_viewport().set_input_as_handled()
	func _process(d: float) -> void:
		a = move_toward(a,0.0 if gone else 1.0,minf(d,.05)*3.6)
		modulate.a = smoothstep(0.0,1.0,a)
		pulse = maxf(0.0,pulse-d*3.0)
		if done_ >= 0.0:
			done_ += d
			pl.volume_db = maxf(-60.0,pl.volume_db-d*30.0)
		queue_redraw()
		if gone and a <= 0.0:
			menu.show_tab("set")
			queue_free()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.004,.006,.014,.86))
		var o := size*Vector2(.5,.40)
		var b := pow(1.0-fposmod(now()/SPB,1.0),2.6) if done_ < 0.0 else .3
		UI.dot(self,o,230.0+60.0*b,Color(.62,.76,1.0,.12+.30*b))
		Liquid.pool(self,o,58.0+9.0*b,Color(.90,.94,1.0,.50+.45*b),1.1,1.0+b)
		for i in 2:
			var x := fposmod(fposmod(now()/SPB,1.0)*.9+i*.0,1.0)+i*.22
			if x < 1.0 and done_ < 0.0:
				Liquid.ripple(self,o,60.0+190.0*x,10.0+20.0*x,Color(.78,.88,1.0,.75*(1.0-x)*(1.0-x)),1.0,i*2.0)
		UI.dot(self,o,120.0+200.0*(1.0-pulse),Color(.80,.88,1.0,.34*pulse))
		for i in 8:
			var q := o+Vector2((i-3.5)*46.0,190.0)
			UI.dot(self,q,20.0,Color(1,1,1,.9) if D.size()-2 > i else Color(.5,.6,.85,.30))
		var s := "Tap anywhere, each time you hear the bell"
		if done_ >= 0.0:
			s = "Right on the beat. Nothing to change" if G.cfg.tap_ms == 0.0 else "You hear it %d thousandths of a second late. The game will wait for you" % int(G.cfg.tap_ms) if G.cfg.tap_ms > 0.0 else "A little early. The game knows now"
		UI.txtc(self,UI.fi,o+Vector2(0,290.0),s,UI.z(46),Color(.95,.96,1.0),0)
class Ask extends Control:
	## one question, two answers. The safe one is the one you find first
	var q := ""
	var yes := ""
	var no_ := ""
	var cb: Callable
	var a := 0.0
	var gone := false
	var b: Array = []
	func _init(qq: String, y: String, n: String, c: Callable) -> void:
		q = qq
		yes = y
		no_ = n
		cb = c
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		process_mode = Node.PROCESS_MODE_ALWAYS
		for t in [no_,yes]:
			var w := Word.new(t,58,1)
			w.base = Color(.94,.96,1.0) if t == no_ else Color(.74,.79,.92,.9)
			add_child(w)
			b.append(w)
		b[0].tapped.connect(no)
		b[1].tapped.connect(func(): if not gone: gone = true; cb.call())
		resized.connect(lay)
		lay()
		if UI.keys:
			first.call_deferred()
	func first() -> void:
		b[0].grab_focus()
	func no() -> void:
		gone = true
	func lay() -> void:
		var w := minf(560.0,size.x*.40)
		for i in 2:
			b[i].size = Vector2(w,130)
			b[i].position = Vector2(size.x*.5+(-w-10.0 if i == 0 else 10.0),size.y*.56)
	func _process(d: float) -> void:
		a = move_toward(a,0.0 if gone else 1.0,minf(d,.05)*3.6)
		modulate.a = smoothstep(0.0,1.0,a)
		pivot_offset = size*.5
		scale = Vector2.ONE*lerpf(1.05,1.0,UI.soft(a))
		queue_redraw()
		if gone and a <= 0.0:
			queue_free()
	func _draw() -> void:
		draw_rect(Rect2(-size*.1,size*1.2),Color(.004,.006,.014,.80))
		UI.dot(self,size*Vector2(.5,.48),size.x*.55,Color(.10,.14,.26,.30),size.y*.50)
		var z := UI.z(62)
		var w := minf(size.x*.80,1300.0)
		var h := LocalizedDraw.block_size(UI.fi,q,HORIZONTAL_ALIGNMENT_CENTER,w,z).y
		LocalizedDraw.block(self,UI.fi,Vector2((size.x-w)*.5,size.y*.50-h+z*.6),q,HORIZONTAL_ALIGNMENT_CENTER,w,z,-1,Color(.96,.97,1.0))


