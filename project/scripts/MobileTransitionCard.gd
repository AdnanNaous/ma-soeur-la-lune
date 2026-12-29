class_name MobileTransitionCard extends Control
## Minimal fallback: a native 2D surface, system font, no images, offscreen viewports or custom shaders.
var heading := ""
var caption := ""
var progress := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func update_card(title_: String, caption_: String, fraction: float, alpha: float) -> void:
	heading = title_
	caption = caption_
	progress = clampf(fraction, 0.0, 1.0)
	modulate.a = clampf(alpha, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var surface := size
	if surface.x < 16.0 or surface.y < 16.0:
		return
	draw_rect(Rect2(Vector2.ZERO, surface), Color(0.012, 0.016, 0.035, 1.0))
	var base_font := ThemeDB.fallback_font
	var title_text := I18n.tr_text(heading)
	var sub_text := I18n.tr_text(caption)
	var title_font := I18n.font_for(base_font,title_text)
	var sub_font := I18n.font_for(base_font,sub_text)
	var title_direction := I18n.shaping_direction(title_text)
	var sub_direction := I18n.shaping_direction(sub_text)
	var margin := maxf(16.0, surface.x * 0.12)
	var width := maxf(1.0, surface.x - 2.0 * margin)
	var title_size := maxi(14, int(minf(surface.y * 0.075, 72.0)))
	var sub_size := maxi(12, int(minf(surface.y * 0.038, 34.0)))
	var title_width := title_font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, 0, title_direction).x
	if title_width > width:
		title_size = maxi(12, int(float(title_size) * width / title_width))
	var sub_width := sub_font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size,0,sub_direction).x
	if sub_width > width:
		sub_size = maxi(10,int(float(sub_size)*width/sub_width))
	var title_y := surface.y * 0.43
	draw_string(title_font, Vector2(margin, title_y), title_text, HORIZONTAL_ALIGNMENT_CENTER, width, title_size, Color(0.90, 0.88, 0.82),0,title_direction)
	draw_string(sub_font, Vector2(margin, title_y + sub_size * 1.65), sub_text, HORIZONTAL_ALIGNMENT_CENTER, width, sub_size, Color(0.67, 0.70, 0.77),0,sub_direction)
	var bar_width := minf(width, surface.x * 0.52)
	var bar_h := maxf(3.0, surface.y * 0.008)
	var origin := Vector2((surface.x - bar_width) * 0.5, surface.y * 0.60)
	draw_rect(Rect2(origin, Vector2(bar_width, bar_h)), Color(0.20, 0.21, 0.26))
	draw_rect(Rect2(origin, Vector2(bar_width * progress, bar_h)), Color(0.82, 0.23, 0.20))
