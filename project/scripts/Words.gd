extends Node
## dev only (--do=words): measures every line of text in the game against the place it is shown in, and photographs the longest ones.
## headless it only measures. FAIL = somebody would not be able to read it.
const SAY := '\\["([mvbceks?])","((?:[^"\\\\]|\\\\.)*)"'
var bad := 0
func rx(p: String, s: String) -> Array:
	var r := RegEx.create_from_string(p)
	return r.search_all(s)
func src(f: String) -> String:
	return FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
func un(s: String) -> String:
	return s.replace('\\"','"').replace("%d","9").replace("%s","")
func fail(ok: bool, k: String, s: String, v) -> void:
	if not ok:
		bad += 1
	print("WORDS ","ok   " if ok else "FAIL ",k," ",v," | ",s.left(110))
func go(m, sh) -> void:
	G.bot = false
	var D: Dlg = m.dlg
	var best := {}
	var all: Array = []
	for f in ["Story","Traces"]:
		for q in rx(SAY,src(f)):
			all.append([q.get_string(1),un(q.get_string(2))])
	for sz in [Vector2(1920,1080),Vector2(2400,1080),Vector2(1920,1920)]:
		for q in all:
			D.font_for(q[0])
			var f: Font = D.tx.get_theme_font("normal_font")
			var fs: int = D.tx.get_theme_font_size("normal_font_size")
			var w: float = minf(sz.x-28-28-60,1500.0)-100.0-(minf(sz.y*.86,1040.0)*.82*.66 if D.WHO.has(q[0]) else 0.0)
			var h := f.get_multiline_string_size(q[1],HORIZONTAL_ALIGNMENT_LEFT,w-6,fs).y
			if h > best.get(q[0],["",0.0])[1]:
				best[q[0]] = [q[1],h]
			if h > sz.y*.36:
				fail(false,"line %s %s" % [q[0],sz],q[1],h)
	for k in best:
		fail(true,"tallest of "+k,best[k][0],best[k][1])
	for q in rx('\\["([^"]*)","[a-z]+"\\](?=,\\[|\\]\\})',src("Story")):
		var w: float = UI.fi.get_string_size(q.get_string(1),0,-1,40).x
		if q.get_string(1).length() > 1:
			fail(w < 760,"choice",q.get_string(1),int(w))
	for q in rx('"([A-Z][^"]{5,})"',src("Goals")):
		var s := un(q.get_string(1)+"of 3." if q.get_string(1).ends_with(" ") else q.get_string(1))
		var n: int = s.split(" ").size()
		fail(UI.fb.get_multiline_string_size(s,0,540,30).y < 130 and n <= 11,"goal %d words" % n,s,int(UI.fb.get_multiline_string_size(s,0,540,30).y))
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var t := src(f.trim_suffix(".gd"))
			for q in rx('hud\\.hint\\("((?:[^"\\\\]|\\\\.)*)"',t):
				var w: float = UI.fi.get_string_size(un(q.get_string(1)),0,-1,42).x
				if w > 1700:
					fail(false,"hint in "+f,q.get_string(1),int(w))
	for k in Story.MEM.keys()+Story.MEM2.keys():
		for s in [Story.MEM.get(k,""),Story.MEM2.get(k,"")]:
			var h: float = UI.fb.get_multiline_string_size(s,0,760,28).y
			if h > UI.fb.get_height(28)*2.0+4.0:
				fail(false,"memory "+k,s,h)
	for k in ["salt","lamps","crows"]:
		for s in G.QUESTS[k].s:
			var h: float = UI.fb.get_multiline_string_size(s,0,760,28).y
			fail(h <= UI.fb.get_height(28)*2.0+4.0,"errand "+k,s,h)
	for k in G.ITEMS:
		for s in [G.ITEMS[k][1],G.LATER.get(k,"")]:
			var h: float = UI.fb.get_multiline_string_size(s,0,1050,36).y
			if h > 150:
				fail(false,"item "+k,s,h)
	var e := Epilogue.Sheet.new()
	m.cl(70).add_child(e)
	fail(e.end_y < e.pg-60.0 and e.pg < 3400.0,"the last page ends at",Epilogue.PAGE[-2][1],e.end_y)
	e.queue_free()
	state_of_bastien(m.world)
	talks()
	print("WORDS done, ",bad," bad")
	if DisplayServer.get_name() == "headless":
		return
	# ---- pictures: the tallest line of everybody, a choice, the longest goals
	m.busy = true
	await sh.w(2)
	m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED   # the world behind stands still: pictures come faster
	for k in best:
		D.live = true
		D.expr.clear()
		D.say(k,best[k][0],"")
		await sh.w(3)
		D.typing = false
		D.tx.visible_characters = -1
		await sh.w(5)
		await sh.snap("words_"+{"?":"voice"}.get(k,k))
		D.next_.emit()
		await sh.w(2)
	D.say("v","Now lift your lantern. Let me see your face.","")
	await sh.w(6)
	D.typing = false
	D.tx.visible_characters = -1
	D.choose([["Lift the lantern","a"],["Where is Élodie?","b"]])
	await sh.w(12)
	await sh.snap("words_choice")
	D.live = false
	D.chosen.emit(0)
	m.busy = false
	await sh.w(8)
	for z in [["white","spirit_in","kgate"],["keep_done","castle_done"]]:
		for k in z:
			G.d.flags[k] = true
		m.hud.quest_t = 60.0
		m.hud.area_t = 0.0
		await sh.w(10)
		await sh.snap("words_goal_%d" % z.size())

## the body, the sheet, the lamp and the two signs change together, the moment she walks into the wood
func state_of_bastien(w: World) -> void:
	var d0: Dictionary = G.d.duplicate(true)
	for on in [false,true]:
		G.d.flags.erase("b_note")
		G.set_flag("wood_in",on)
		var speak := true
		var kneel := false
		for i in w.inters:
			if i.id == "bastien":
				speak = not i.c.is_valid() or i.c.call()
			if i.id == "blast":
				kneel = i.c.call()
		fail(w.npcs.bastien.visible != on and w.lk.sheet.visible == on and (w.lk.shl.energy > .5) == on and speak != on and kneel == on,"Bastien, wood_in %s" % on,"body %s sheet %s light %s speak %s kneel %s" % [w.npcs.bastien.visible,w.lk.sheet.visible,w.lk.shl.energy,speak,kneel],"")
	G.d = d0
	G.changed.emit()
## everybody, at every point of the story, three times: prints the script and checks that the last words are the next step
func talks() -> void:
	var d0: Dictionary = G.d.duplicate(true)
	var st := [["first night street",[],[]],["oil asked",["oil_ask"],[]],["straw man done",["straw_on","straw"],[]],["oil in hand",[],["oil"]],["key",["oil_done"],["key","-oil"]],["home again",["home_in","flare"],[]],["letter read",["letter_done"],[]],["paintings",["read_stone_1","read_stone_4"],[]],["all three",["read_stone_6"],[]],
		["the wood",["wood_in"],["brooch"]],["salt",["met_corbeau"],["salt"]],["graves closed",["salted"],["-salt"]],["Bastien",["b_note"],[]],["bells",["bells"],[]],["white dress",["spirit_in","white","keep_done","castle_done"],["feather"]]]
	G.d = G.fresh()
	for q in st:
		for k in q[1]:
			G.d.flags[k] = true
		for k in q[2]:
			if k.begins_with("-"):
				G.d.items.erase(k.substr(1))
			elif not k in G.d["items"]:
				G.d["items"].append(k)
		if q[0] == "the wood":
			G.d.q["main"] = 8
		for who in ["vautrin","bastien","corbeau"]:
			if who == "bastien" and G.flag("wood_in") or who == "corbeau" and not G.flag("wood_in"):
				continue
			var keep: Dictionary = G.d.duplicate(true)
			for n in 3:
				var L: Array = Story.get_(who)
				var end := ""
				for x in L:
					if x is Array:
						print("TALK [%s] %s %d | %s: %s" % [q[0],who,n+1,x[0],x[1]])
						end = x[1]
					elif x.has("c"):
						print("TALK [%s] %s %d |   (%s)" % [q[0],who,n+1," / ".join(x.c.map(func(c): return c[0]))])
				fail(L.size() > 0 and end != "…","talk ends","%s, %s: %s" % [q[0],who,end],"")
				if q[0] in ["straw man done","oil asked","oil in hand"] or who == "vautrin" and q[0] == "oil in hand":
					break
			var met := G.flag("met_corbeau")
			G.d = keep
			if met:
				G.d.flags["met_corbeau"] = true
	G.d = d0
