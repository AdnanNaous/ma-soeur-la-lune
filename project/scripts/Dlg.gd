class_name Dlg extends Control
## Visual-novel dialogue: living portraits (expressions, blinking, breathing, hair physics), typewriter text, choices, tap anywhere to advance.
signal next_
signal chosen(i)
const WHO := {"m":"margaux","e":"elodie","v":"watchman","b":"bastien","c":"corbeau","k":"keeper"}
const VOX := {"m":1.25,"e":1.5,"v":.7,"b":1.0,"c":.9}
var box: ColorRect
var tx: RichTextLabel
var plain_line := ""
var nm: Label
var por: TextureRect
var deco: Deco
var cap: Cap
var bars := 0.0
var live := false
var typing := false
var a := 0.0
var ch: Array = []
var sp := ""
var pa := 0.0
var px := 0.0
var vt := 0.0
var ca := 0.0
var ct := 0.0
var bh := 250.0
var bx := Vector2.ZERO
var bs := Vector2.ZERO
# portrait state
var pm: ShaderMaterial
var expr := {}
var cur := "neutral"
var want := "neutral"
var mixv := 0.0
var bl_t := 3.0
var bl := -1.0
var spr := 0.0
var spv := 0.0
var talk := 0.0
var syl := 0.0             # the last syllable, dying away
var gz := Vector2.ZERO    # where the thoughts are
var gzv := Vector2.ZERO
var gz_t := 1.0
var br_ := 0.0
var fearv := 0.0
var tw := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	por = TextureRect.new()
	por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por.stretch_mode = TextureRect.STRETCH_SCALE
	por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://shaders/portrait.gdshader"):
		pm = FX.mat("portrait")
		por.material = pm
	box = ColorRect.new()
	box.material = FX.mat("dusk")
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	deco = Deco.new()
	deco.d = self
	add_child(deco)
	add_child(por)
	nm = UI.label("",UI.fi,50,Color(.68,.82,1.0))
	add_child(nm)
	tx = RichTextLabel.new()
	tx.bbcode_enabled = false
	tx.scroll_active = false
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.add_theme_color_override("default_color",UI.SIL)
	tx.add_theme_constant_override("line_separation",4)
	font_for("m")
	add_child(tx)
	cap = Cap.new()
	add_child(cap)
	resized.connect(layout)
	layout()
	for c in [box,deco,nm,tx,por,cap]:
		c.modulate.a = 0
func font_for(s: String) -> void:
	var rtl := I18n.contains_arabic(plain_line)
	tx.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tx.text_direction = I18n.control_direction(plain_line)
	tx.language = "ar" if rtl else "en"
	## RichTextLabel uses logical alignment relative to paragraph direction.
	## LEFT is the reading start (physical right for Arabic, left for English).
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tx.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING if rtl else TextServer.VC_CHARS_BEFORE_SHAPING
	tx.add_theme_font_override("normal_font",I18n.font_for(UI.fn if s in ["s","?"] else (UI.fr if s == "k" else UI.fb),plain_line))
	tx.add_theme_font_size_override("normal_font_size",UI.read(60 if s == "k" else 52,3.9 if s == "k" else 3.5))
	nm.add_theme_font_size_override("font_size",UI.read(52,3.4))
func layout() -> void:
	var s := size
	if s.x < 10:
		return
	var sf: Vector4 = G.main.hud.sf if G.main and G.main.hud else Vector4(28,22,28,22)
	var w := minf(s.x-sf.x-sf.z-60,1760.0)
	ph = minf(minf(s.y*.90,1120.0),s.x*.58)
	var q: Array = FIT.get(sp,FIT.m)
	por.size = Vector2(1080.0/1320.0,1.0)*ph*float(q[0])
	por.pivot_offset = Vector2(por.size.x*.5,por.size.y*.92)
	cap.size = Vector2(minf(s.x*.82,1500),220)
	cap.position = Vector2((s.x-cap.size.x)/2,s.y*.92-220)
	var hasp := por.texture != null and WHO.has(sp)
	var tw_ := w-100.0-(ph*float(q[3]) if hasp else 0.0)   # a figure on the right holds its hands in front of it
	var rtl := I18n.contains_arabic(plain_line)
	if rtl:
		tw_ = maxf(1.0,tw_-40.0)
	var display_line := I18n.dialogue_display(plain_line)
	var f: Font = tx.get_theme_font("normal_font")
	# Reset to the configured size rather than retaining a prior narrow-screen shrink.
	var fs: int = UI.read(60 if sp == "k" else 52,3.9 if sp == "k" else 3.5) if rtl else tx.get_theme_font_size("normal_font_size")
	var th := f.get_multiline_string_size(plain_line,HORIZONTAL_ALIGNMENT_LEFT,tw_-6,fs).y+tx.get_line_count()*4.0
	if rtl:
		var block := I18n.paragraph(display_line,f,fs,tw_-6,HORIZONTAL_ALIGNMENT_RIGHT,4.0)
		th = block.get_size().y
		# The font has taller ascenders than the Latin serif. Keep large
		# Arabic paragraphs within the dialogue region even at large scale.
		while th > s.y*.56 and fs > 34:
			fs -= 2
			block = I18n.paragraph(display_line,f,fs,tw_-6,HORIZONTAL_ALIGNMENT_RIGHT,4.0)
			th = block.get_size().y
		tx.add_theme_font_size_override("normal_font_size",fs)
	bh = maxf(236.0,th+(68.0+UI.read(52,3.4) if nm.text != "" else 92.0))
	var bp := Vector2((s.x-w)/2,s.y-bh-sf.w-12)
	# the dusk itself runs from edge to edge and has no border
	box.size = Vector2(s.x,bh+sf.w+190.0)
	box.position = Vector2(0,s.y-box.size.y)
	bx = bp
	bs = Vector2(w,bh)
	deco.position = bp
	deco.size = bs
	tw = tw_
	place()
## how every speaker stands in the picture: size, where the eyes are in the drawing (from the top), how high the eyes are on the
## screen (from below), how much room is kept free for the figure (all as shares of one common height), and where the body is gone
const FIT := {"m":[1.0,.35,.635,.50,.90],"e":[1.0,.36,.635,.50,.90],"v":[1.10,.505,.545,.60,.90],"b":[1.16,.48,.590,.60,.90],"c":[1.02,.31,.655,.62,.93],"k":[1.36,.83,.300,.72,1.03]}
var ph := 900.0
func place() -> void:
	var left := sp in ["m","e"]
	var hasp := por.texture != null and WHO.has(sp)
	var d := -1.0 if left else 1.0
	var q: Array = FIT.get(sp,FIT.m)
	var pw := ph*float(q[3]) if hasp else 0.0
	var cx := (bx.x+ph*.27 if left else bx.x+bs.x-ph*.30)+px*d       # the middle of the face
	por.position = Vector2(cx-por.size.x*.52,size.y-ph*float(q[2])-por.size.y*float(q[1]))
	var x := bx.x+50.0+(pw if left else 0.0)+(20.0 if I18n.contains_arabic(plain_line) else 0.0)
	nm.position = Vector2(x,bx.y+16)
	nm.size.x = tw
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if I18n.contains_arabic(nm.text) else HORIZONTAL_ALIGNMENT_LEFT
	tx.position = Vector2(x,bx.y+(34.0+UI.read(52,3.4) if nm.text != "" else maxf(40.0,(bh-tx.get_content_height())*.5-4.0)))
	tx.size = Vector2(tw,bh-70)
	deco.tx = x-bx.x
	deco.tw = tw
func _input(e: InputEvent) -> void:
	UI.sense(e)
	if G.main.paused:          # a menu lies over it: the conversation waits
		return
	if ch.size() > 0 and UI.keys and get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_accept")):
		ch[0].grab_focus()
		get_viewport().set_input_as_handled()
		return
	if not live or ch.size() > 0:
		return
	if (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("jump") or e.is_action_pressed("use"):
		adv()
		get_viewport().set_input_as_handled()
func adv() -> void:
	if typing:
		typing = false
		tx.visible_characters = -1
	else:
		next_.emit()
func play(id: String) -> void:
	await run(Story.get_(id))
var turn := 0
func quit() -> void:
	## the game is left in the middle of a talk: the words go, and nobody waits for an answer any more
	turn += 1
	for b in ch:
		b.queue_free()
	ch = []
	live = false
	typing = false
	sp = ""
	expr.clear()
	next_.emit()
	chosen.emit(-1)
func run(L: Array) -> void:
	if not await G.main.unpaused():
		return
	var my := turn
	live = true
	for q in L:       # every face of this talk is fetched before its line comes
		if q is Array and WHO.has(q[0]):
			var b: String = "po_"+WHO[q[0]]+("w" if q[0] == "m" and G.outfit() != 1 else "")
			Stream.I.want([b,"po_%s_h" % WHO[q[0]]]+([b+"_"+q[2]] if q.size() > 2 and q[2] != "" else []),7.0)
	var i := 0
	while i < L.size():
		var q = L[i]
		if q is Array:
			await say(q[0],q[1],q[2] if q.size() > 2 else "")
			if my != turn:
				return
		elif q.has("c"):
			var r: int = await choose(q.c)
			if my != turn:
				return
			i = find(L,q.c[r][1])
			continue
		elif q.has("go"):
			i = find(L,q.go)
			continue
		elif q.has("do"):
			q.do.call()
		i += 1
	live = false
	typing = false
	sp = ""
	expr.clear()
func find(L: Array, l: String) -> int:
	for i in L.size():
		if L[i] is Dictionary and L[i].get("l","") == l:
			return i+1
	return L.size()
# ------------------------------------------------------------------ portraits
func ptex(s: String, e: String) -> Texture2D:
	if not WHO.has(s):
		return null
	var b: String = "po_"+WHO[s]+("w" if s == "m" and G.outfit() != 1 else "")
	var n := b+"_"+e
	if e != "neutral" and ResourceLoader.exists("res://tex/%s.png" % n):
		return FX.tex(n)
	return FX.tex(b)
func face_has(s: String, e: String) -> bool:
	return WHO.has(s) and ResourceLoader.exists("res://tex/po_%s%s_%s.png" % [WHO[s],"w" if s == "m" and G.outfit() != 1 and e != "h" else "",e])
func set_face(s: String) -> void:
	cur = expr.get(s,"neutral")
	want = cur
	mixv = 0.0
	bl = -1.0
	por.texture = ptex(s,cur)
	por.modulate.a = 0
	if pm:
		pm.set_shader_parameter("mixv",0.0)
		pm.set_shader_parameter("next_tex",por.texture)
		pm.set_shader_parameter("sink",float(FIT.get(s,FIT.m)[4]))
		pm.set_shader_parameter("seed",float(s.unicode_at(0)%7) if s != "" else 0.0)
		var h := face_has(s,"h")
		pm.set_shader_parameter("has_hair",1.0 if h else 0.0)
		if h:
			pm.set_shader_parameter("hair",FX.tex("po_%s_h" % WHO[s]))
func animate_face(rd: float) -> void:
	# the hair swings on a spring: wind pushes it, a new line jolts it
	spv += (-spr*60.0-spv*5.5)*rd
	spr += spv*rd
	talk = lerpf(talk,1.0 if typing and WHO.has(sp) else 0.0,1.0-exp(-rd*10.0))
	fearv = lerpf(fearv,1.0 if want == "fear" else 0.0,1.0-exp(-rd*6.0))
	if pm == null:
		if want != cur:
			cur = want
			por.texture = ptex(sp,cur)
		return
	if want != cur:
		if bl >= 0.0:
			bl = -1.0
			mixv = 0.0
		if mixv <= 0.0:
			pm.set_shader_parameter("next_tex",ptex(sp,want))
		mixv += rd/.18
		if mixv >= 1.0:
			cur = want
			por.texture = ptex(sp,cur)
			mixv = 0.0
	elif cur in ["neutral","sad"] and face_has(sp,"blink"):
		if bl < 0.0:
			bl_t -= rd
			if bl_t <= 0.0:
				bl = 0.0
				bl_t = randf_range(2.5,5.0) if randf() > .15 else .22
				pm.set_shader_parameter("next_tex",ptex(sp,"blink"))
		else:
			bl += rd
			mixv = clampf(minf(bl/.035,(.13-bl)/.045),0.0,1.0)
			if bl >= .13:
				bl = -1.0
				mixv = 0.0
	pm.set_shader_parameter("mixv",clampf(mixv,0,1))
	pm.set_shader_parameter("gust",clampf(FX.wind*.45+spr,-1,1))
	pm.set_shader_parameter("talk",talk)
	syl = maxf(0.0,syl-rd*7.5)
	pm.set_shader_parameter("syl",syl)
	# nobody looks at one point for long
	gz_t -= rd
	if gz_t <= 0.0:
		gz_t = randf_range(1.4,4.2)
		gz = Vector2(randf_range(-1,1),randf_range(-.5,.6)) if randf() < .7 else Vector2.ZERO
	gzv = gzv.lerp(gz,1.0-exp(-rd*2.2))
	pm.set_shader_parameter("look",gzv)
func pose_face() -> void:
	var t := FX.t
	var br := sin(t*1.25)
	por.scale = Vector2(1.0+br*.0022,1.0+br*.0062)
	por.position.y += -br*2.0
	por.rotation = 0.0
	if sp in ["v","b","c"]:
		por.rotation = sin(t*.42+float(sp.unicode_at(0)))*.018+sin(t*.17)*.012+spr*.03
	elif WHO.has(sp):
		por.rotation = sin(t*.5)*.004
	if fearv > .01:
		por.position += Vector2(sin(t*41.0),sin(t*53.0+1.0))*1.7*fearv
		por.rotation += sin(t*37.0)*.0016*fearv
# ------------------------------------------------------------------ lines
func say(s: String, t: String, e := "") -> void:
	if e != "":
		expr[s] = e
	UI.set_label_text(nm,Story.N.get(s,""),UI.fi)
	var spoken := Desk.words(t)
	plain_line = I18n.tr_text(spoken)
	if plain_line == spoken:
		plain_line = I18n.tr_text(t)
		if plain_line == t:
			plain_line = spoken
	font_for(s)
	tx.clear()
	var r := CombatReadability.highlight_range(plain_line) if OS.has_feature("mobile") and s in ["v","b","c"] and not I18n.contains_arabic(plain_line) else Vector2i(-1,0)
	if r.x >= 0:
		tx.add_text(plain_line.substr(0,r.x))
		tx.push_color(Color(1.0,.84,.55))
		tx.add_text(plain_line.substr(r.x,r.y))
		tx.pop()
		tx.add_text(plain_line.substr(r.x+r.y))
	else:
		tx.text = I18n.dialogue_display(plain_line)
	tx.visible_characters = 0
	typing = true
	vt = 0
	br_ = 0.0
	if s != sp:
		sp = s
		pa = 0.0
		px = 80.0
		set_face(s)
		spv += 5.0
	else:
		want = expr.get(s,"neutral")
		spv += 2.4 if s in ["m","e"] else 1.0
	if want == "fear" or want == "anger":
		spv += 2.5
	layout()
	if s == "k":
		FX.shake(.4)
		FX.buzz(60,.6)
		Snd.play("keeper_roar",-10,.8)
	while typing:
		await get_tree().process_frame
	if G.bot:
		await get_tree().process_frame
		return
	await next_
	Snd.play("ui_tap",-10)
func choose(o: Array) -> int:
	ch = []
	var st := 112.0
	var w := minf(980.0,size.x*.62)
	var y := maxf(40.0,bx.y-20.0-o.size()*st)
	for k in o.size():
		var b := Answer.new(o[k][0],"",44)
		b.f = UI.fi
		b.dark = true
		b.size = Vector2(w,96)
		b.position = Vector2((size.x-w)*.5,y+k*st)
		b.modulate.a = 0
		add_child(b)
		var kk: int = k
		b.tapped.connect(func(): chosen.emit(kk))
		ch.append(b)
		var t := b.create_tween().set_parallel(true)
		t.tween_property(b,"modulate:a",1.0,.30).set_delay(k*.10)
		t.tween_property(b,"position:y",b.position.y,.42).from(b.position.y+26.0).set_delay(k*.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if UI.keys:
		ch[0].grab_focus.call_deferred()
	if G.bot:
		bot_pick()
	var r: int = await chosen
	# the word that was chosen stays a breath longer than the others
	for i in ch.size():
		var b: Control = ch[i]
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
		var t := b.create_tween()
		t.tween_property(b,"modulate:a",0.0,.34 if i == r else .12)
		t.tween_callback(b.queue_free)
	ch = []
	return r
func bot_pick() -> void:
	await get_tree().process_frame
	chosen.emit(0)
func caption(t: String, dur: float) -> void:
	if t != "":
		cap.text = I18n.tr_text(t)
	ct = dur
func _process(dt: float) -> void:
	if G.main and G.main.paused:
		return
	var rd := minf(dt/maxf(.05,Engine.time_scale),.1)
	a = move_toward(a,1.0 if live else 0.0,rd*5.0)
	for c in [box,deco,nm,tx]:
		c.modulate.a = a
		c.visible = a > .001
	pa = move_toward(pa,1.0,rd*4.0)
	px = lerpf(px,0.0,1.0-exp(-rd*9.0))
	por.modulate.a = a*pa
	por.visible = a > .001
	if a > .001:
		animate_face(rd)
		place()
		pose_face()
	if typing:
		# people breathe: a stop after a sentence, a longer one where somebody does not go on
		br_ -= rd
		if br_ <= 0.0 or G.bot:
			vt += rd*(52.0 if sp != "k" else 26.0)*(999.0 if G.bot else 1.0)
		var n := int(vt)
		if not G.bot:
			for i in range(maxi(0,tx.visible_characters),mini(n,plain_line.length()-1)):
				var pause: float = {".":.17,"!":.17,"?":.17,"؟":.17,"…":.42,",":.07,"،":.07,"؛":.10}.get(plain_line[i],0.0)
				if pause > 0.0:
					br_ = pause
					n = i+1
					vt = n
					break
		if n > tx.visible_characters and n%3 == 0 and VOX.has(sp):
			Snd.play("voice_%d" % (randi()%4),-10,VOX[sp],.1)
			syl = 1.0
		tx.visible_characters = n
		if n >= plain_line.length():
			typing = false
			tx.visible_characters = -1
	bars = move_toward(bars,1.0 if G.main and G.main.cine and G.main.cine.on else 0.0,rd*.9)
	if bars > 0 or _bars_on:
		_bars_on = bars > 0
		queue_redraw()
	ct = maxf(0,ct-rd)
	ca = move_toward(ca,1.0 if ct > 0 else 0.0,rd*1.8)
	cap.modulate.a = ca
	cap.visible = ca > .001
	deco.queue_redraw()
var _bars_on := false
func _draw() -> void:
	if bars > 0:
		var h := size.y*.085*smoothstep(0,1,bars)
		draw_rect(Rect2(0,0,size.x,h),Color(0,0,0))
		draw_rect(Rect2(0,size.y-h,size.x,h),Color(0,0,0))
class Cap extends Control:
	## a caption that is spoken, not printed: each word surfaces a breath after the last
	var text := "":
		set(v):
			if v != text:
				text = v
				t = 0.0
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		if visible:
			t += dt/maxf(.05,Engine.time_scale)
			queue_redraw()
	func _draw() -> void:
		var f: Font = UI.fi
		var z := UI.read(60,3.9)
		if I18n.contains_arabic(text):
			f = I18n.font_for(f,text)
			var block := I18n.paragraph(text,f,z,size.x,HORIZONTAL_ALIGNMENT_CENTER,5.0)
			var h := block.get_size().y
			var opacity := smoothstep(0.0,.55,t)
			draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-30,size.y-h-55),Vector2(size.x+60,h+100)),false,Color(0,0,.01,.76*opacity))
			block.draw_outline(get_canvas_item(),Vector2(0,size.y-h-24),12,Color(.004,.005,.012,.62*opacity))
			block.draw(get_canvas_item(),Vector2(0,size.y-h-24),Color(.97,.96,1.0,opacity))
			return
		var sp := f.get_string_size(" ",0,-1,z).x
		var L: Array = [[]]
		var W: Array = [0.0]
		for q in text.split(" "):
			var w := f.get_string_size(q,0,-1,z).x
			if W[-1]+w > size.x and not L[-1].is_empty():
				L.append([])
				W.append(0.0)
			L[-1].append([q,w])
			W[-1] += w+sp
		var i := 0
		var wm: float = W.max()
		var lh := z*1.24
		var hh := L.size()*lh
		draw_texture_rect(FX.tex("dot"),Rect2(size.x*.5-wm*.72,size.y-hh*1.35-30.0,wm*1.44,hh*1.7+30.0),false,Color(0,0,.01,.80*smoothstep(0,.5,t)))
		for k in L.size():
			var x: float = (size.x-W[k]+sp)*.5
			var y := size.y-(L.size()-1-k)*lh-24.0
			for q in L[k]:
				var u := clampf((t-i*.085)/.60,0,1)
				u = 1.0-pow(1.0-u,3.0)
				var p := Vector2(x,y+(1.0-u)*20.0)
				draw_string_outline(f,p,q[0],0,-1,z,14,Color(.004,.005,.012,u*.62))
				draw_string(f,p,q[0],0,-1,z,Color(.97,.96,1.0,u))
				x += q[1]+sp
				i += 1
class Answer extends UI.Btn:
	## something she could say
	func _draw() -> void:
		var e := maxf(h,fo)
		var zz := UI.read(sz+6,3.4)
		var value := I18n.tr_text(text)
		var font := I18n.font_for(f,value)
		var direction := I18n.shaping_direction(value)
		var tw := font.get_string_size(value,0,-1,zz,0,direction).x
		if tw > size.x-60.0:
			zz = int(zz*(size.x-60.0)/tw)
			tw = font.get_string_size(value,0,-1,zz,0,direction).x
		var x := (size.x-tw)*.5
		if e > .02:
			UI.ray(self,Vector2(x-20.0,size.y*.5+zz*.62),Vector2(x+tw+20.0,size.y*.5+zz*.62),3.6,Color(.86,.92,1.0,.7*e))
		draw_string(font,Vector2(x,size.y*.5+zz*.32),value,0,-1,zz,Color(.90,.93,1.0,.92).lerp(Color(1,1,1),e),0,direction)
class Deco extends Control:
	var d: Dlg
	var tx := 50.0
	var tw := 800.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if not d.typing and d.ch.is_empty() and d.live and d.a > .9:
			var o := Vector2(minf(size.x-54,tx+tw-24),size.y-40+sin(FX.t*4)*4)
			for q in [[30.0,.22],[15.0,.9]]:
				draw_texture_rect(FX.tex("dot"),Rect2(o-Vector2(q[0],q[0]),Vector2(q[0],q[0])*2.0),false,Color(.80,.90,1.0,q[1]))
