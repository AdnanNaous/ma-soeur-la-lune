extends Node
var passed := 0
var failed := 0
func check(label: String, ok: bool) -> void:
	if ok: passed += 1
	else: failed += 1
	print("I18N ","OK " if ok else "FAIL ",label)
func _ready() -> void:
	Desk.set_process(false)
	Desk.set_process_input(false)
	call_deferred("run")
func run() -> void:
	UI.setup()
	check("English default",I18n.language == "en" and G.cfg.language == "en")
	check("English untouched",I18n.tr_text("Settings") == "Settings")
	check("invalid language normalizes",I18n.normalize("xx") == "en" and I18n.normalize(1) == "en")
	check("language selection persists",G.set_language("ar") and SettingsStore.read(G.CFG).language == "ar")
	check("Arabic active",I18n.is_arabic() and I18n.tr_text("Settings") == "الإعدادات")
	check("unknown source fallback",I18n.tr_text("Untranslated test source") == "Untranslated test source")
	check("already Arabic unchanged",I18n.tr_text("العربية") == "العربية")
	check("catalog format translated before interpolation",I18n.fmt("Progress: %d / %d",[2,4]) == "التقدم: 2 / 4")
	check("placeholder mismatch rejected",not I18n.valid_entry("Progress: %d / %d","التقدم: %s"))
	check("named placeholder mismatch rejected",not I18n.valid_entry("Press {jump}","اضغط {dash}"))
	check("font loaded with Arabic glyphs",I18n.arabic_font() != null and I18n.arabic_font().has_char(0x0645))
	var ar := "مارغو، أين أنتِ؟"
	check("RTL direction Arabic and mixed Latin",I18n.control_direction(ar) == Control.TEXT_DIRECTION_RTL and I18n.shaping_direction("اختبار 60 FPS") == TextServer.DIRECTION_RTL)
	check("LTR direction English",I18n.control_direction("English") == Control.TEXT_DIRECTION_LTR and I18n.shaping_direction("English") == TextServer.DIRECTION_LTR)
	var label := UI.label("Settings",UI.fi,50)
	check("label translated shaped and layout unchanged",label.text == "الإعدادات" and label.text_direction == Control.TEXT_DIRECTION_RTL and label.layout_direction == Control.LAYOUT_DIRECTION_LTR and label.get_theme_font("font") == I18n.arabic_font())
	UI.set_label_text(label,"Unknown source key",UI.fi)
	check("fallback label returns original font and LTR",label.text_direction == Control.TEXT_DIRECTION_LTR and label.get_theme_font("font") == UI.fi)
	label.free()
	var para := UI.para("Settings",UI.fb,50)
	check("Arabic paragraphs right aligned",para.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and para.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART)
	I18n.set_language("en")
	UI.set_label_text(para,"Settings",UI.fb)
	check("existing paragraph switches back to English alignment",para.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and para.text_direction == Control.TEXT_DIRECTION_LTR)
	I18n.set_language("ar")
	UI.set_label_text(para,"Settings",UI.fb)
	check("existing paragraph restores Arabic alignment",para.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and para.text_direction == Control.TEXT_DIRECTION_RTL)
	para.free()
	var line := I18n.paragraph("هذه جملة عربية طويلة، فيها 60 FPS وأرقام لاختبار التفاف السطر بدون قص الأحرف.",UI.fb,44,330,HORIZONTAL_ALIGNMENT_RIGHT,4.0)
	check("paragraph shaped RTL",line.direction == TextServer.DIRECTION_RTL and line.alignment == HORIZONTAL_ALIGNMENT_RIGHT)
	check("Arabic text wraps within bounded width",line.get_line_count() > 1 and line.get_size().x <= 331.0 and line.get_size().y > 44)
	for i in line.get_line_count():
		check("wrapped line %d bounded" % i,line.get_line_width(i) <= 331.0)
	var measured := UI.text_size(UI.fi,"Settings",50)
	check("Arabic display text measured",measured.x > 0 and measured.y > 0)
	var node := Dlg.new()
	node.tx = RichTextLabel.new()
	node.nm = Label.new()
	node.plain_line = ar
	node.font_for("m")
	check("dialogue RTL start alignment and joined reveal",node.tx.text_direction == Control.TEXT_DIRECTION_RTL and node.tx.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and node.tx.visible_characters_behavior == TextServer.VC_CHARS_AFTER_SHAPING and node.tx.get_theme_font("normal_font") == I18n.arabic_font())
	node.plain_line = "English dialog"
	node.font_for("m")
	check("dialogue English original font",node.tx.text_direction == Control.TEXT_DIRECTION_LTR and node.tx.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and node.tx.get_theme_font("normal_font") == UI.fb)
	node.tx.free()
	node.nm.free()
	node.free()
	var btn := UI.Btn.new("Settings")
	check("button identity remains English source",btn.text == "Settings")
	btn.free()
	check("invalid settings choice refused",not G.set_language("unknown") and G.cfg.language == "ar")
	I18n.set_language("en")
	G.load_cfg()
	check("saved language restored",G.cfg.language == "ar" and I18n.language == "ar")
	check("switch English persistent and fallback",G.set_language("en") and I18n.tr_text("Settings") == "Settings" and SettingsStore.read(G.CFG).language == "en")
	var draw := DrawProbe.new()
	add_child(draw)
	await get_tree().process_frame
	await get_tree().process_frame
	check("Arabic and English drawing completed",draw.finished)
	print("I18N END: ",passed," passed; ",failed," failed")
	get_tree().quit(1 if failed else 0)
class DrawProbe extends Control:
	var finished := false
	func _draw() -> void:
		UI.txt(self,UI.fi,Vector2(20,80),"اختبار 60 FPS",45,Color.WHITE)
		UI.txtc(self,UI.fi,Vector2(200,160),"English",40,Color.WHITE)
		UI.ink(self,UI.fb,"هذه جملة عربية طويلة لاختبار الاتجاه.",Vector2(20,240),320,42,Color.WHITE,999)
		finished = true
