class_name UI extends RefCounted
## Shared look: engraved silver lines, frosted glass, French serif type, drawn icons.
const SIL := Color(.86,.87,.94)
const DIM := Color(.62,.63,.74)
const RED := Color(.86,.13,.14)
const AMB := Color(1,.66,.36)
const INK := Color(.010,.012,.024)
static var fr: FontVariation
static var fb: FontVariation
static var fi: FontVariation
static var fn: FontVariation
static var ft: FontVariation
static var ftw: FontVariation
## the last thing that was used: keys or a pad want to see where they are, a finger does not
static var keys := false
static func sense(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		keys = false
	elif (e is InputEventKey and e.pressed) or (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value) > .5):
		keys = true
# ---------------------------------------------------------------- the settings that belong to the hands and the eyes
const CONF := {"fps":60,"bright":1.0,"sharp":1.0,"text_scale":1.0,"ui_scale":1.0,"btn":{},"btn_a":1.0,"tap_ms":0,"reach":0.0,"lefty":false}
static func conf() -> void:
	## G reads only the keys it knows, so the ones of the interface are fetched here
	var c = SettingsStore.read(G.CFG)
	for k in CONF:
		var v = c[k] if c is Dictionary and c.has(k) else G.cfg.get(k,CONF[k])
		var num: bool = typeof(CONF[k]) in [TYPE_FLOAT,TYPE_INT] and typeof(v) in [TYPE_FLOAT,TYPE_INT]
		G.cfg[k] = v if num or typeof(v) == typeof(CONF[k]) else CONF[k]
	G.cfg.text_scale = clampf(G.cfg.text_scale,.8,1.4)
	G.cfg.bright = clampf(G.cfg.bright,.6,1.6)
	G.cfg.sharp = clampf(G.cfg.sharp,.5,1.0)
	G.cfg.reach = clampf(G.cfg.reach,0.0,1.0)
	G.cfg.btn_a = clampf(G.cfg.btn_a,.25,1.0)
	G.cfg.tap_ms = clampf(G.cfg.tap_ms,-120.0,400.0)
	# one size for all buttons: older versions called it scale
	if not (c is Dictionary and c.has("ui_scale")):
		G.cfg.ui_scale = float(G.cfg.scale)
	G.cfg.ui_scale = clampf(G.cfg.ui_scale,.8,1.4)
	G.cfg.scale = G.cfg.ui_scale
static func apply() -> void:
	## what can be shown at once
	var m = G.main
	G.cfg.scale = G.cfg.ui_scale
	if m and m.pm:
		m.pm.set_shader_parameter("expo",1.40*float(G.cfg.bright))
	if m and m.hud:
		m.hud.layout()
static func z(n: float) -> int:
	## a letter size, in the size the player asked for
	return maxi(9,int(round(n*float(G.cfg.get("text_scale",1.0))*fit)))
## a screen that is nearly square has room above and below: letters grow into it (set by Hud.layout)
static var fit := 1.0
## how many pixels of the interface lie on one millimetre of the real glass (0: nobody knows), and what the camera and the round
## corners cut off. Tests say --glass=155 (the phone is 155 mm wide) and --notch=90,0,0,30 (pixels of the window: left, top, right, bottom)
static var mm := 0.0
static var notch := Rect2()
static var wide := 0.0         # tests: how many millimetres the glass is wide
static func glass_(size: Vector2) -> void:
	var win := Vector2(G.get_tree().root.size)
	mm = 0.0
	if OS.has_feature("mobile"):
		mm = clampf(DisplayServer.screen_get_dpi(),110.0,700.0)/25.4*size.x/maxf(1.0,win.x)
	if wide > 0.0:
		mm = size.x/wide
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--glass="):
			mm = size.x/maxf(40.0,float(x.substr(8)))
static func cutout() -> Vector4:
	## what must stay free at the four sides, in pixels of the interface
	var win := Vector2(G.get_tree().root.size)
	var size: Vector2 = G.main.hud.size if G.main and G.main.hud else Vector2(1920,1080)
	if win.x < 1.0:
		return Vector4.ZERO
	var k := size.x/win.x
	if notch.has_area() or notch.position != Vector2.ZERO:
		return Vector4(notch.position.x,notch.position.y,notch.size.x,notch.size.y)*k
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--notch="):
			var q := x.substr(8).split_floats(",")
			return Vector4(q[0],q[1],q[2],q[3])*k
	var sa := DisplayServer.get_display_safe_area()
	if not OS.has_feature("mobile") or sa.size.x <= 0:
		return Vector4.ZERO
	return Vector4(maxf(0.0,sa.position.x),maxf(0.0,sa.position.y),maxf(0.0,win.x-sa.end.x),maxf(0.0,win.y-sa.end.y))*k
static func read(n: float, least: float) -> int:
	## a letter size for sentences that have to be read while playing: never smaller than so many millimetres, at arm's length
	return maxi(z(n),int(ceil(least*mm*float(G.cfg.get("text_scale",1.0)))))
static func line(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color, fa := .0, fb := .0) -> void:
	## a thread of light with soft ends. fa, fb: how much of it fades at either end
	var P := PackedVector2Array()
	var C := PackedColorArray()
	for u in [0.0,.03,.08,.16,.5,.84,.92,.97,1.0]:
		P.append(a.lerp(b,u))
		C.append(Color(c.r,c.g,c.b,c.a*(1.0 if fa <= 0.0 else smoothstep(0.0,fa,u))*(1.0 if fb <= 0.0 else smoothstep(0.0,fb,1.0-u))))
	ci.draw_polyline_colors(P,C,w,true)
static func clock(sec: float) -> String:
	## time as people say it
	var mi := int(sec/60.0)
	if mi < 1:
		return I18n.tr_text("less than a minute")
	return I18n.fmt("%d minute" if mi == 1 else "%d minutes",mi) if mi < 60 else I18n.fmt("%d h %02d min",[mi/60,mi%60])
# the picture levels live in Q.gd (six of them). Without it the four old ones are offered
static func table():
	return load("res://scripts/Q.gd") if ResourceLoader.exists("res://scripts/Q.gd") else null
static func levels() -> Array:
	var q = table()
	if q:
		var L: Array = []
		var c: Dictionary = q.get_script_constant_map()
		for i in c.NAMES.size():
			L.append([c.NAMES[i],SAYS[i] if i < SAYS.size() else str(c.get("SAY",[""])[i])])
		return L
	return [["Potato",SAYS[0]],["Low",SAYS[1]],["Medium",SAYS[2]],["High",SAYS[3]],["Ultra",SAYS[4]],["Extreme",SAYS[5]]]
const SAYS := ["For old phones and long evenings. The fog stays.","For small phones. Softer, with fewer leaves and lamps.","For most phones. The whole mood, a little lighter.","For strong phones. Sharp, with all the fog and light.","For the newest phones. Everything, in full size.","Everything there is. The phone will be warm."]
static func advise() -> int:
	## what this phone can hold for a whole evening
	var q = table()
	if q and q.has_method("guess"):
		return clampi(q.guess(),0,5)
	var r := float(OS.get_memory_info().get("physical",0))/1073741824.0
	return 4 if not OS.has_feature("mobile") else (0 if r < 2.6 else (1 if r < 3.8 else (2 if r < 5.6 else (3 if r < 7.6 else 4))))
static func set_level(i: int) -> void:
	var m = G.main
	if m.has_method("set_quality"):
		m.set_quality(i)
	else:
		G.cfg.quality = i if m.has_method("apply_cfg") else mini(i,3)
		G.cfg.auto = false
		G.save_cfg()
		if m.has_method("apply_cfg"):
			m.apply_cfg()
		else:
			m.resize()
	if m.has_method("wake"):
		m.wake(6)
static func set_fps(n: int) -> void:
	G.cfg["fps"] = n
	G.save_cfg()
	if G.main.has_method("set_fps"):
		G.main.set_fps(n)
	elif G.main.has_method("apply_cfg"):
		G.main.apply_cfg()
	else:
		Engine.max_fps = n
static func sharp() -> void:
	## Main multiplies the size of its picture with it
	G.main.resize()
	if G.main.has_method("wake"):
		G.main.wake(6)
static func ink(ci: CanvasItem, f: Font, s: String, o: Vector2, w: float, z: int, c: Color, n: float, gap := 1.22) -> float:
	## a sentence that is being written: the letters behind the pen are dry, the ones under it still wet. Returns its height
	var translated := I18n.tr_text(s)
	if I18n.contains_arabic(translated):
		# Whole shaped paragraphs, never per-character Arabic draw calls.
		# Fade over the original reveal duration without breaking joins.
		var ar := I18n.font_for(f,translated)
		var block := I18n.paragraph(translated,ar,z,w,HORIZONTAL_ALIGNMENT_RIGHT,maxf(0.0,z*(gap-1.14)))
		var reveal := soft(n/maxf(1.0,s.length()))
		block.draw(ci.get_canvas_item(),o-Vector2(0,ar.get_ascent(z)),Color(c.r,c.g,c.b,c.a*reveal))
		return block.get_size().y
	var x := 0.0
	var y := 0.0
	var i := 0
	var sp := f.get_string_size(" ",0,-1,z).x
	for q in s.split(" "):
		var ww := f.get_string_size(q,0,-1,z).x
		if x+ww > w and x > 0.0:
			x = 0.0
			y += z*gap
		if n >= i+q.length()+9.0:
			ci.draw_string(f,o+Vector2(x,y),q,0,-1,z,c)
		elif n > i:
			var xx := x
			for j in q.length():
				var u := clampf((n-i-j)/9.0,0.0,1.0)
				if u > 0.0:
					var e := soft(u)
					ci.draw_string(f,o+Vector2(xx,y+(1.0-e)*z*.10),q[j],0,-1,z,Color(c.r,c.g,c.b,c.a*e))
					if u < 1.0:
						dot(ci,o+Vector2(xx+z*.18,y-z*.22),z*.55,Color(.80,.90,1.0,.26*c.a*(1.0-u)*smoothstep(0.0,.2,u)))
				xx = x+f.get_string_size(q.substr(0,j+1),0,-1,z).x
		x += ww+sp
		i += q.length()+1
	return y+z*gap
static func soft(x: float) -> float:
	## out of the dark quickly, to rest slowly
	return 1.0-pow(1.0-clampf(x,0.0,1.0),3.0)
static func setup() -> void:
	conf()
	var c = load("res://fonts/CormorantGaramond.ttf")
	var ci = load("res://fonts/CormorantGaramond-Italic.ttf")
	var e = load("res://fonts/EBGaramond.ttf")
	var ei = load("res://fonts/EBGaramond-Italic.ttf")
	fr = mk(c,600,1)
	ft = mk(c,500,3)
	ftw = mk(c,500,10)
	fi = mk(ci,600,0)
	fb = mk(e,500,0)
	fn = mk(ei,500,0)
static func mk(f: Font, w: int, sp: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {"wght":w}
	v.spacing_glyph = sp
	var ar := I18n.arabic_font()
	if ar != null:
		v.fallbacks = [ar]
	return v
static func label(t: String, f: Font, s: int, c := SIL, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.set_meta("source_text",t)
	l.set_meta("source_font",f)
	l.add_to_group("localized_labels")
	l.text = I18n.tr_text(t)
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.text_direction = I18n.control_direction(l.text)
	l.language = "ar" if I18n.contains_arabic(l.text) else "en"
	l.add_theme_font_override("font",I18n.font_for(f,l.text))
	l.add_theme_font_size_override("font_size",s)
	l.add_theme_color_override("font_color",c)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.65))
	l.add_theme_constant_override("shadow_offset_y",2)
	return l
static func set_label_text(l: Label, t: String, f: Font) -> void:
	l.set_meta("source_text",t)
	l.set_meta("source_font",f)
	if not l.is_in_group("localized_labels"): l.add_to_group("localized_labels")
	l.text = I18n.tr_text(t)
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.text_direction = I18n.control_direction(l.text)
	l.language = "ar" if I18n.contains_arabic(l.text) else "en"
	l.add_theme_font_override("font",I18n.font_for(f,l.text))
	if l.has_meta("localized_paragraph"):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if I18n.contains_arabic(l.text) else HORIZONTAL_ALIGNMENT_LEFT
static func display_text(t: String) -> String:
	return I18n.tr_text(t)
static func display_font(f: Font,t: String) -> Font:
	return I18n.font_for(f,I18n.tr_text(t))
static func text_size(f: Font,t: String,z_: int) -> Vector2:
	var value := I18n.tr_text(t)
	return I18n.font_for(f,value).get_string_size(value,0,-1,z_,0,I18n.shaping_direction(value))
static func paragraph_size(f: Font,t: String,w: float,z_: int) -> Vector2:
	var value := I18n.tr_text(t)
	if I18n.contains_arabic(value):
		return I18n.paragraph(value,f,z_,w,HORIZONTAL_ALIGNMENT_RIGHT,4.0).get_size()
	return f.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,w,z_)
static func outline(l: Label, w: int, c := Color(0,0,0,.62)) -> void:
	l.add_theme_constant_override("outline_size",w)
	l.add_theme_color_override("font_outline_color",c)
static func txt(ci: CanvasItem, f: Font, p: Vector2, t: String, z: int, c: Color, ol := 8) -> void:
	var value := I18n.tr_text(t)
	var font := I18n.font_for(f,value)
	var direction := I18n.shaping_direction(value)
	if ol > 0:
		ci.draw_string_outline(font,p,value,0,-1,z,ol,Color(.008,.004,.010,c.a*.62),0,direction)
	ci.draw_string(font,p,value,0,-1,z,c,0,direction)
static func txtc(ci: CanvasItem, f: Font, p: Vector2, t: String, z: int, c: Color, ol := 8) -> void:
	txt(ci,f,p-Vector2(text_size(f,t,z).x/2,0),t,z,c,ol)
static func para(t: String, f: Font, s: int, c := SIL) -> Label:
	var l := label(t,f,s,c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("localized_paragraph",true)
	if I18n.contains_arabic(l.text):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_constant_override("line_spacing",4)
	return l
static func glass(r := 26.0, tint := Color(.018,.022,.045,.86)) -> ColorRect:
	var c := ColorRect.new()
	c.material = FX.mat("glass",{"radius":r,"tint":tint,"src":G.main.blur_tex()})
	c.resized.connect(func(): c.material.set_shader_parameter("size",c.size))
	return c
static func orn(ci: CanvasItem, o: Vector2, w: float, c: Color) -> void:
	for x in [-1.0,1.0]:
		line(ci,o+Vector2(x*24.0,0),o+Vector2(x*w,0),1.6,c,.0,.6)
	Liquid.moon(ci,o,9.0,2.0,c)
const TINT := {"ribbon":Color(.55,.70,1.0),"brooch":Color(.78,.86,1.0),"crow":Color(.70,.62,1.0),"lantern":Color(1,.88,.72)}
static func icon(ci: CanvasItem, k: String, o: Vector2, r: float, c: Color, _w := 2.4) -> void:
	## every sign is a small picture of light with no edge of its own (source/art/draw.py glyphs)
	var n: String = {"brooch":"dash","crow":"feather"}.get(k,k)
	var q := r/.617
	var z: Color = TINT.get(k,Color.WHITE)
	ci.draw_texture_rect(FX.tex("ic_"+n),Rect2(o-Vector2(q,q),Vector2(q,q)*2.0),false,Color(c.r*z.r,c.g*z.g,c.b*z.b,c.a))
static func dot(ci: CanvasItem, o: Vector2, r: float, c: Color, ry := 0.0) -> void:
	var y := ry if ry > 0.0 else r
	ci.draw_texture_rect(FX.tex("dot"),Rect2(o-Vector2(r,y),Vector2(r,y)*2.0),false,c)
static func poly(ci: CanvasItem, p: PackedVector2Array, c: Color) -> void:
	## a shape that folds over itself for one frame is skipped for that frame
	if not Geometry2D.triangulate_polygon(p).is_empty():
		ci.draw_colored_polygon(p,c)
static func spaced(ci: CanvasItem, s: String, o: Vector2, z: int, c: Color, gap: float, left := false, f: Font = null) -> void:
	## letters with air between them; the air can move
	if f == null:
		f = fn
	var shown := I18n.tr_text(s)
	if I18n.contains_arabic(shown):
		if left:
			txt(ci,f,o,shown,z,c,0)
		else:
			txtc(ci,f,o,shown,z,c,0)
		return
	var w := 0.0
	for ch in s:
		w += f.get_string_size(ch,0,-1,z).x+gap
	var x := o.x if left else o.x-(w-gap)*.5
	for ch in s:
		ci.draw_string(f,Vector2(x,o.y),ch,0,-1,z,c)
		x += f.get_string_size(ch,0,-1,z).x+gap
static func ray(ci: CanvasItem, a: Vector2, b: Vector2, h: float, c: Color) -> void:
	## a line of light that is gone before it reaches its ends
	var w := absf(b.x-a.x)
	ci.draw_texture_rect(FX.tex("dot"),Rect2(Vector2(minf(a.x,b.x)-w*.08,a.y-h),Vector2(w*1.16,h*2.0)),false,c)
## a soft pool of dusk under the words that turns to moonlight when it is touched. No outline anywhere
static func aura(ci: CanvasItem, r: Rect2, h: float, on := true, k := 1.0) -> void:
	var t := FX.tex("dot")
	var g := r.grow_individual(r.size.x*.16,r.size.y*.55,r.size.x*.16,r.size.y*.55)
	ci.draw_texture_rect(t,g,false,Color(.010,.014,.034,(.86 if on else .5)*k))
	ci.draw_texture_rect(t,r.grow_individual(r.size.x*.06,r.size.y*.20,r.size.x*.06,r.size.y*.20),false,Color(.13,.18,.34,(.34 if on else .12)*k))
	if h > .01:
		var b := .85+.15*sin(FX.t*4.0)
		ci.draw_texture_rect(t,g.grow(r.size.y*.12*h),false,Color(.46,.60,.98,.42*h*b*k))
static func aura_c(ci: CanvasItem, o: Vector2, r: float, c: Color, a: float, h := 0.0) -> void:
	## the same, round: a piece of night under the sign, and moonlight only while it is held
	dot(ci,o,r*1.80,Color(.008,.012,.030,.62*a))
	dot(ci,o,r*1.35,Color(.010,.014,.034,.88*a))
	dot(ci,o,r*1.10,Color(.16,.22,.42,(.12+.03*sin(FX.t*1.7+o.x))*a))
	if h > .01:
		dot(ci,o,r*(1.5+.5*h),Color(c.r,c.g,c.b,.55*h*a))
		dot(ci,o,r*.95,Color(1,1,1,.38*h*a))
class Aura extends ColorRect:
	## the night under a control. It lies behind its parent and is a little larger than it
	var h := 0.0
	var u := 9.0
	var at := Vector2(.5,.5)
	var k := 1.0
	var mm := 40.0
	var night := .86
	var last := [-1.0,-1.0,-1.0]
	func _init(margin := 40.0, dark := .86) -> void:
		mm = margin
		night = dark
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		material = FX.mat("aura",{"m":margin,"night":dark,"seed":randf()*7.0})
		resized.connect(func(): material.set_shader_parameter("size",size))
	func hold(r: Rect2) -> void:
		position = r.position-Vector2(mm,mm)
		size = r.size+Vector2(mm,mm)*2.0
	func touch(p: Vector2) -> void:
		## p in the space of the parent
		u = 0.0
		at = (p-position)/size.max(Vector2(1,1))
		material.set_shader_parameter("at",at)
	func step(dt: float, hh: float) -> void:
		u += dt
		h = hh
		if absf(h-last[0]) > .002 or u < 1.4 or absf(k-last[1]) > .002:
			last = [h,k,u]
			material.set_shader_parameter("h",h)
			material.set_shader_parameter("u",u)
			material.set_shader_parameter("k",k)
class Btn extends Control:
	signal tapped
	var text := ""
	var ic := ""
	var on := false
	var down := false
	var h := 0.0
	var sz := 30
	var flat := false
	var enabled := true
	var f: Font
	var al := 1
	var sub := ""
	var dark := false
	var aura_n: Aura
	var fo := 0.0          # how much of the focus light is on
	func _init(t := "", i := "", s := 30) -> void:
		text = t
		ic = i
		sz = s
		custom_minimum_size = Vector2(0,76)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _ready() -> void:
		if not flat:
			aura_n = Aura.new(minf(46.0,size.y*.62) if size.y > 0 else 46.0,.90)
			add_child(aura_n)
			resized.connect(fit)
			fit()
	func fit() -> void:
		if aura_n:
			aura_n.hold(Rect2(Vector2.ZERO,size))
	func focused() -> bool:
		return UI.keys and has_focus()
	func hit() -> void:
		Snd.play("ui_tap" if enabled else "ui_error",-4)
		if enabled:
			tapped.emit()
	func _gui_input(e: InputEvent) -> void:
		UI.sense(e)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				down = true
				FX.buzz(8,.25)
				if aura_n:
					aura_n.touch(e.position)
			elif down:
				down = false
				if Rect2(Vector2.ZERO,size).grow(18).has_point(e.position):
					hit()
			accept_event()
		elif e.is_action_pressed("ui_accept") and not e.is_echo():
			if aura_n:
				aura_n.touch(size*.5)
			h = 1.0
			hit()
			accept_event()
	func _process(dt: float) -> void:
		var rd := minf(dt/maxf(.05,Engine.time_scale),.05)
		h = lerpf(h, 1.0 if down or on else 0.0, 1.0-exp(-rd*(22.0 if down else 7.0)))
		fo = lerpf(fo,1.0 if focused() else 0.0,1.0-exp(-rd*12.0))
		pivot_offset = size/2
		scale = Vector2.ONE*(1.0-.030*(1.0 if down else 0.0)+.012*fo)
		if aura_n:
			aura_n.step(rd,maxf(h,fo*(.72+.10*sin(FX.t*2.4))))
		queue_redraw()
	func _draw() -> void:
		var c := (UI.SIL if enabled else UI.DIM*Color(1,1,1,.6)).lerp(Color(1,.98,.96),maxf(h,fo))
		var value := I18n.tr_text(text)
		var sub_value := I18n.tr_text(sub)
		var ff: Font = I18n.font_for(f if f else UI.fr,value)
		if not flat and aura_n == null:
			draw_style(h)
		var zz := UI.z(sz)
		if ic != "":
			UI.icon(self,ic,Vector2(size.y*.5+6,size.y*.5),size.y*.30,c)
		var tw := ff.get_string_size(value,0,-1,zz,0,I18n.shaping_direction(value)).x
		if tw > size.x-20.0 and size.x > 40.0:
			zz = int(zz*(size.x-20.0)/tw)
			tw = ff.get_string_size(value,0,-1,zz,0,I18n.shaping_direction(value)).x
		var x := (size.x-tw)/2 if al == 1 else (size.y+18 if ic != "" else 26.0)
		draw_string(ff,Vector2(x,size.y*.5+zz*.32-(zz*.22 if sub != "" else 0.0)),value,0,-1,zz,c,0,I18n.shaping_direction(value))
		if sub != "":
			draw_string(I18n.font_for(UI.fn,sub_value),Vector2(x,size.y*.5+zz*.86),sub_value,0,size.x-x-12,int(zz*.66),UI.DIM,0,I18n.shaping_direction(sub_value))
	func draw_style(hh: float) -> void:
		UI.aura(self,Rect2(Vector2.ZERO,size),hh,enabled)
