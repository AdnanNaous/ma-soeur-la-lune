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
			var w: float = minf(sz.x-28-28-60,1500.0)-100.0-(minf(sz.y*.86,1040.0)*.82*.58 if D.WHO.has(q[0]) else 0.0)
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
	print("WORDS done, ",bad," bad")
	if DisplayServer.get_name() == "headless":
		return
	# ---- pictures: the tallest line of everybody, a choice, the longest goals
	m.busy = true
	for k in best:
		D.live = true
		D.expr.clear()
		D.say(k,best[k][0],"")
		await sh.w(8)
		D.typing = false
		D.tx.visible_characters = -1
		await sh.w(10)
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
	await sh.w(4)
