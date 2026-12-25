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
static func setup() -> void:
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
	return v
static func label(t: String, f: Font, s: int, c := SIL, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font",f)
	l.add_theme_font_size_override("font_size",s)
	l.add_theme_color_override("font_color",c)
	l.horizontal_alignment = al
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.65))
	l.add_theme_constant_override("shadow_offset_y",2)
	return l
static func outline(l: Label, w: int, c := Color(0,0,0,.62)) -> void:
	l.add_theme_constant_override("outline_size",w)
	l.add_theme_color_override("font_outline_color",c)
static func txt(ci: CanvasItem, f: Font, p: Vector2, t: String, z: int, c: Color, ol := 8) -> void:
	if ol > 0:
		ci.draw_string_outline(f,p,t,0,-1,z,ol,Color(.008,.004,.010,c.a*.62))
	ci.draw_string(f,p,t,0,-1,z,c)
static func txtc(ci: CanvasItem, f: Font, p: Vector2, t: String, z: int, c: Color, ol := 8) -> void:
	txt(ci,f,p-Vector2(f.get_string_size(t,0,-1,z).x/2,0),t,z,c,ol)
## engraved corner flourishes, like a printed plate
static func corners(ci: CanvasItem, r: Rect2, c: Color, s := 34.0) -> void:
	for q in [[r.position,Vector2(1,1)],[r.position+Vector2(r.size.x,0),Vector2(-1,1)],[r.end,Vector2(-1,-1)],[r.position+Vector2(0,r.size.y),Vector2(1,-1)]]:
		var o: Vector2 = q[0]
		var d: Vector2 = q[1]
		ci.draw_line(o+Vector2(0,s*d.y),o+Vector2(0,s*.35*d.y),c,1.5,true)
		ci.draw_line(o+Vector2(s*d.x,0),o+Vector2(s*.35*d.x,0),c,1.5,true)
		var st := 0.0 if d.x < 0 and d.y < 0 else (PI*.5 if d.x > 0 and d.y < 0 else (PI if d.x > 0 else PI*1.5))
		ci.draw_arc(o+d*s*.35,s*.35,st,st+PI*.5,14,c,1.5,true)
		ci.draw_circle(o+d*s*.44,2.2,c,true,-1,true)
static func para(t: String, f: Font, s: int, c := SIL) -> Label:
	var l := label(t,f,s,c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing",4)
	return l
static func glass(r := 26.0, tint := Color(.018,.022,.045,.86)) -> ColorRect:
	var c := ColorRect.new()
	c.material = FX.mat("glass",{"radius":r,"tint":tint,"src":G.main.blur_tex()})
	c.resized.connect(func(): c.material.set_shader_parameter("size",c.size))
	return c
static func orn(ci: CanvasItem, o: Vector2, w: float, c: Color) -> void:
	ci.draw_line(o-Vector2(w,0),o-Vector2(26,0),c,1.2,true)
	ci.draw_line(o+Vector2(26,0),o+Vector2(w,0),c,1.2,true)
	World.draw_moon(ci,o,8,2,c)
	ci.draw_arc(o,14,0,TAU,30,Color(c.r,c.g,c.b,c.a*.6),1.0,true)
	for s in [-1,1]:
		ci.draw_circle(o+Vector2(s*w,0),2.2,c,true,-1,true)
static func icon(ci: CanvasItem, k: String, o: Vector2, r: float, c: Color, w := 2.4) -> void:
	match k:
		"jump":
			for i in 2:
				ci.draw_polyline(PackedVector2Array([o+Vector2(-r*.55,r*(.18+i*.36)),o+Vector2(0,-r*(.42-i*.36)),o+Vector2(r*.55,r*(.18+i*.36))]),Color(c.r,c.g,c.b,c.a*(1.0-i*.45)),w,true)
		"flare":
			ci.draw_arc(o,r*.26,0,TAU,24,c,w,true)
			for i in 8:
				var a := i*TAU/8+FX.t*.25
				ci.draw_line(o+Vector2.from_angle(a)*r*.44,o+Vector2.from_angle(a)*r*(.76 if i%2==0 else .62),c,w,true)
		"dash":
			for s in [-1,1]:
				ci.draw_polyline(PackedVector2Array([o+Vector2(0,-r*.08),o+Vector2(s*r*.36,-r*.56),o+Vector2(s*r*.76,-r*.42),o+Vector2(s*r*.62,-r*.02),o+Vector2(s*r*.10,r*.10),o+Vector2(s*r*.46,r*.24),o+Vector2(s*r*.36,r*.58),o+Vector2(0,r*.20)]),c,w,true)
		"use":
			ci.draw_arc(o+Vector2(0,r*.02),r*.62,PI*1.12,PI*1.88,24,c,w,true)
			ci.draw_arc(o-Vector2(0,r*.02),r*.62,PI*.12,PI*.88,24,c,w,true)
			ci.draw_circle(o,r*.17,c,true,-1,true)
		"menu":
			# a satchel, because that is what opens
			ci.draw_arc(o-Vector2(0,r*.28),r*.42,PI,TAU,18,c,w,true)
			ci.draw_polyline(PackedVector2Array([o+Vector2(-r*.72,-r*.26),o+Vector2(r*.72,-r*.26),o+Vector2(r*.62,r*.72),o+Vector2(-r*.62,r*.72),o+Vector2(-r*.72,-r*.26)]),c,w,true)
			ci.draw_line(o+Vector2(-r*.68,r*.16),o+Vector2(r*.68,r*.16),c,w*.8,true)
			ci.draw_circle(o+Vector2(0,r*.18),r*.13,c,true,-1,true)
		"strike":
			# the lantern at the end of its arc
			ci.draw_arc(o+Vector2(-r*.30,r*.34),r*.98,-PI*.52,-PI*.05,26,c,w*1.4,true)
			ci.draw_arc(o+Vector2(-r*.30,r*.34),r*.74,-PI*.46,-PI*.12,22,Color(c.r,c.g,c.b,c.a*.5),w,true)
			var e := o+Vector2(r*.52,r*.34)
			ci.draw_rect(Rect2(e-Vector2(r*.20,r*.16),Vector2(r*.40,r*.48)),c,false,w,true)
			ci.draw_circle(e+Vector2(0,r*.10),r*.10,Color(1,.66,.36,c.a),true,-1,true)
			ci.draw_line(o+Vector2(-r*.42,r*.40),e-Vector2(0,r*.18),Color(c.r,c.g,c.b,c.a*.7),w*.8,true)
		"down","up","left","right":
			var d: Vector2 = {"down":Vector2(0,1),"up":Vector2(0,-1),"left":Vector2(-1,0),"right":Vector2(1,0)}[k]
			var n := d.orthogonal()
			ci.draw_line(o-d*r*.55,o+d*r*.5,c,w*1.3,true)
			ci.draw_polyline(PackedVector2Array([o+d*r*.05+n*r*.45,o+d*r*.55,o+d*r*.05-n*r*.45]),c,w*1.3,true)
		"hand":
			ci.draw_circle(o+Vector2(0,r*.18),r*.32,c,false,w,true)
			for i in 4:
				ci.draw_line(o+Vector2((i-1.5)*r*.17,-r*.10),o+Vector2((i-1.5)*r*.24,-r*(.52+.14*sin((i+.6)*1.1))),c,w*1.6,true)
		"lantern":
			ci.draw_arc(o-Vector2(0,r*.42),r*.24,PI,TAU,16,c,w,true)
			ci.draw_rect(Rect2(o+Vector2(-r*.34,-r*.36),Vector2(r*.68,r*.84)),c,false,w,true)
			ci.draw_circle(o+Vector2(0,r*.10),r*.13,AMB,true,-1,true)
		"ribbon":
			for s in [-1,1]:
				ci.draw_polyline(PackedVector2Array([o,o+Vector2(s*r*.55,-r*.42),o+Vector2(s*r*.62,r*.12),o]),Color(.45,.62,1),w,true)
				ci.draw_line(o,o+Vector2(s*r*.30,r*.66),Color(.45,.62,1),w,true)
		"key":
			ci.draw_arc(o-Vector2(0,r*.36),r*.24,0,TAU,24,c,w,true)
			ci.draw_line(o-Vector2(0,r*.12),o+Vector2(0,r*.66),c,w,true)
			for i in 2:
				ci.draw_line(o+Vector2(0,r*(.42+i*.22)),o+Vector2(r*.26,r*(.42+i*.22)),c,w,true)
		"musicbox":
			ci.draw_rect(Rect2(o+Vector2(-r*.55,-r*.12),Vector2(r*1.1,r*.6)),c,false,w,true)
			ci.draw_polyline(PackedVector2Array([o+Vector2(-r*.55,-r*.12),o+Vector2(-r*.42,-r*.58),o+Vector2(r*.62,-r*.58),o+Vector2(r*.55,-r*.12)]),c,w,true)
			ci.draw_circle(o+Vector2(0,r*.18),r*.10,AMB,true,-1,true)
		"letter":
			ci.draw_polyline(PackedVector2Array([o+Vector2(-r*.55,-r*.4),o+Vector2(r*.4,-r*.4),o+Vector2(r*.55,-r*.2),o+Vector2(r*.48,r*.44),o+Vector2(-r*.55,r*.4),o+Vector2(-r*.55,-r*.4)]),c,w,true)
			for i in 3:
				ci.draw_line(o+Vector2(-r*.36,-r*(.16-i*.2)),o+Vector2(r*(.30-i*.1),-r*(.16-i*.2)),c,1.2,true)
		"brooch":
			icon(ci,"dash",o,r*.9,Color(.72,.82,1,c.a),w)
		"feather","crow":
			var fc := c if k == "feather" else Color(.62,.48,.95,c.a)
			ci.draw_arc(o+Vector2(r*.7,r*.2),r*1.1,PI*.92,PI*1.32,20,fc,w,true)
			ci.draw_arc(o+Vector2(-r*.52,-r*.55),r*1.05,-PI*.02,PI*.36,20,fc,w,true)
			ci.draw_line(o+Vector2(-r*.46,r*.62),o+Vector2(r*.34,-r*.48),fc,w,true)
		"mask":
			ci.draw_arc(o-Vector2(0,r*.06),r*.52,PI,TAU,24,c,w,true)
			ci.draw_arc(o-Vector2(0,r*.06),r*.52,0,PI,24,Color(c.r,c.g,c.b,c.a),w,true)
			for s in [-1,1]:
				ci.draw_circle(o+Vector2(s*r*.20,-r*.10),r*.09,c,true,-1,true)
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
	## the same, round: for the buttons under the thumbs
	var t := FX.tex("dot")
	var q := r*1.75
	ci.draw_texture_rect(t,Rect2(o-Vector2(q,q),Vector2(q,q)*2.0),false,Color(.008,.012,.030,.90*a))
	q = r*1.30
	ci.draw_texture_rect(t,Rect2(o-Vector2(q,q),Vector2(q,q)*2.0),false,Color(c.r*.30,c.g*.32,c.b*.42,.55*a))
	if h > .01:
		q = r*(1.7+.4*h)
		ci.draw_texture_rect(t,Rect2(o-Vector2(q,q),Vector2(q,q)*2.0),false,Color(c.r,c.g,c.b,.60*h*a))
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
	func _init(t := "", i := "", s := 30) -> void:
		text = t
		ic = i
		sz = s
		custom_minimum_size = Vector2(0,76)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				down = true
				FX.buzz(8,.25)
			elif down:
				down = false
				if Rect2(Vector2.ZERO,size).grow(18).has_point(e.position):
					(func(): Snd.play("ui_tap" if enabled else "ui_error",-4)).call()
					if enabled:
						tapped.emit()
			accept_event()
	func _process(dt: float) -> void:
		h = lerpf(h, 1.0 if down or on else 0.0, 1.0-exp(-dt*16.0))
		pivot_offset = size/2
		scale = Vector2.ONE*(1.0-.035*(1.0 if down else 0.0))
		queue_redraw()
	func _draw() -> void:
		var c := (UI.SIL if enabled else UI.DIM*Color(1,1,1,.6)).lerp(Color(1,.97,.94),h)
		var ff: Font = f if f else UI.fr
		if not flat:
			draw_style(h)
		if ic != "":
			UI.icon(self,ic,Vector2(size.y*.5+6,size.y*.5),size.y*.34,c)
		var tw := ff.get_string_size(text,0,-1,sz).x
		var x := (size.x-tw)/2 if al == 1 else (size.y+18 if ic != "" else 26.0)
		draw_string(ff,Vector2(x,size.y*.5+sz*.32-(sz*.22 if sub != "" else 0.0)),text,0,-1,sz,c)
		if sub != "":
			draw_string(UI.fn,Vector2(x,size.y*.5+sz*.86),sub,0,size.x-x-12,int(sz*.66),UI.DIM)
	func draw_style(hh: float) -> void:
		UI.aura(self,Rect2(Vector2.ZERO,size),hh,enabled)
