class_name Logo extends TextureRect
## the name of the game, drawn by hand (source/art/toon/logo.py). u runs from 0 to 1 while the ink spreads
var u := 0.0
var speed := .42
var out_ := false
static func make(w: float, sp := .42) -> Logo:
	var l := Logo.new()
	l.speed = sp
	l.size = Vector2(w,w*.5)
	return l
func _init() -> void:
	texture = FX.tex("logo")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = FX.mat("logo",{"red_tex":FX.tex("logo_r"),"ord_tex":FX.tex("logo_i"),"u":0.0,"warm":1.0 if G.cfg.ended else 0.0})
func _process(d: float) -> void:
	u = move_toward(u,0.0 if out_ else 1.0,d*speed*(2.4 if out_ else 1.0))
	(material as ShaderMaterial).set_shader_parameter("u",u)
