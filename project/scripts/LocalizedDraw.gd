class_name LocalizedDraw extends RefCounted
## Presentation-only localization; the calling control keeps authored LTR
## geometry and its source IDs. Arabic runs are shaped in their own direction.
static func measure(f: Font, text: String, align: int, width: float, z: int) -> Vector2:
	var t := I18n.tr_text(text)
	return I18n.font_for(f,t).get_string_size(t,align,width,z,0,I18n.shaping_direction(t))
static func block_size(f: Font, text: String, align: int, width: float, z: int) -> Vector2:
	var t := I18n.tr_text(text)
	if I18n.contains_arabic(t):
		var a := HORIZONTAL_ALIGNMENT_RIGHT if align == HORIZONTAL_ALIGNMENT_LEFT else align
		return I18n.paragraph(t,f,z,width,a).get_size()
	return f.get_multiline_string_size(t,align,width,z)
static func line(ci: CanvasItem, f: Font, p: Vector2, text: String, align: int, width: float, z: int, c: Color) -> void:
	var t := I18n.tr_text(text)
	var font := I18n.font_for(f,t)
	ci.draw_string(font,p,t,align,width,z,c,0,I18n.shaping_direction(t))
static func block(ci: CanvasItem, f: Font, p: Vector2, text: String, align: int, width: float, z: int, max_lines: int, c: Color) -> void:
	var t := I18n.tr_text(text)
	var font := I18n.font_for(f,t)
	var a := HORIZONTAL_ALIGNMENT_RIGHT if I18n.contains_arabic(t) and align == HORIZONTAL_ALIGNMENT_LEFT else align
	ci.draw_multiline_string(font,p,t,a,width,z,max_lines,c,0,I18n.shaping_direction(t))

## Fit only translated Arabic runs; keep English authored typography intact.
static func fit_size(f: Font, text: String, z: int, width: float, minimum := 22) -> int:
	if not I18n.contains_arabic(I18n.tr_text(text)):
		return z
	while z > minimum and measure(f,text,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x > maxf(1.0,width):
		z -= 1
	return z

## Assign a glyph run to its own lane; never mirror input controls or IDs.
static func lane_x(text: String, width: float, glyph_width: float, centered := false, inset := 0.0) -> float:
	if centered:
		return (width-glyph_width)*.5
	return maxf(0.0,width-glyph_width-inset) if I18n.contains_arabic(I18n.tr_text(text)) else inset
