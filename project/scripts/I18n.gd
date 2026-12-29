class_name I18n extends RefCounted
## Explicit bilingual display layer. Do not change the engine locale/layout:
## gameplay left/right and spatial menu placement remain as authored.
const LANGUAGES := ["en","ar"]
const CATALOGS := ["res://data/ar_story.json","res://data/ar_ui.json"]
const ARABIC_FONT_PATH := "res://fonts/Amiri-Regular.ttf"
static var language := "en"
static var catalog := {}
static var _loaded := false
static var _arabic_font: Font

static func normalize(value: Variant) -> String:
	return value if value is String and value in LANGUAGES else "en"

static func set_language(value: Variant) -> bool:
	var next := normalize(value)
	if next == language:
		return false
	language = next
	if language == "ar":
		load_catalogs()
	return true

static func is_arabic() -> bool:
	return language == "ar"

static func contains_arabic(value: String) -> bool:
	for i in value.length():
		var c := value.unicode_at(i)
		if (c >= 0x0600 and c <= 0x06FF) or (c >= 0x0750 and c <= 0x077F) or (c >= 0x08A0 and c <= 0x08FF) or (c >= 0xFB50 and c <= 0xFDFF) or (c >= 0xFE70 and c <= 0xFEFF):
			return true
	return false

static func control_direction(value: String) -> int:
	return Control.TEXT_DIRECTION_RTL if contains_arabic(value) else Control.TEXT_DIRECTION_LTR

static func shaping_direction(value: String) -> int:
	return TextServer.DIRECTION_RTL if contains_arabic(value) else TextServer.DIRECTION_LTR

static func placeholders(value: String) -> Array[String]:
	var pattern := RegEx.new()
	pattern.compile("%(?:%|[-+0# ]?[0-9]*(?:\\.[0-9]+)?[diouxXfFeEgGcs])|\\{[A-Za-z_][A-Za-z_0-9]*\\}")
	var result: Array[String] = []
	for item in pattern.search_all(value):
		result.append(item.get_string())
	return result

static func valid_entry(original: String, translated: String) -> bool:
	# Godot positional % parameters must remain in exactly the same order.
	return not original.is_empty() and not translated.is_empty() and placeholders(original) == placeholders(translated)

static func load_catalogs() -> void:
	if _loaded:
		return
	_loaded = true
	catalog.clear()
	for path in CATALOGS:
		var file := FileAccess.open(path,FileAccess.READ)
		if not file:
			continue
		var entries = JSON.parse_string(file.get_as_text())
		if not entries is Dictionary:
			continue
		for key in entries:
			if key is String and entries[key] is String and valid_entry(key,entries[key]):
				catalog[key] = entries[key]

static func tr_text(original: String) -> String:
	if not is_arabic() or original.is_empty() or contains_arabic(original):
		return original
	load_catalogs()
	return str(catalog.get(original,original))

static func fmt(key: String, values: Variant) -> String:
	# Translate the format itself first, then interpolate.
	return tr_text(key) % values

static func arabic_font() -> Font:
	if _arabic_font == null and ResourceLoader.exists(ARABIC_FONT_PATH):
		_arabic_font = load(ARABIC_FONT_PATH) as Font
	return _arabic_font

static func font_for(base: Font, value: String) -> Font:
	var ar := arabic_font() if contains_arabic(value) else null
	return ar if ar != null else base

static func paragraph(value: String, font: Font, size_: int, width: float, alignment: int, spacing := 0.0) -> TextParagraph:
	var block := TextParagraph.new()
	block.direction = shaping_direction(value)
	block.alignment = alignment
	block.width = maxf(1.0,width)
	block.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	block.line_spacing = spacing
	block.add_string(value,font_for(font,value),size_,"ar" if contains_arabic(value) else "en")
	return block

## Presentation only: keep the final two Arabic words together. Replacing one
## ordinary space with NBSP preserves every character position and typing cue.
static func dialogue_display(value: String) -> String:
	if not contains_arabic(value):
		return value
	var i := value.rfind(" ")
	if i <= 0 or i == value.length()-1 or value[i-1] == " ":
		return value
	var previous := value.rfind(" ",i-1)
	var tail := value.substr(previous+1)
	# Avoid joining an unusually long final phrase, or crossing an authored line.
	if tail.length() > 26 or tail.contains("\n"):
		return value
	return value.substr(0,i)+"\u00a0"+value.substr(i+1)
