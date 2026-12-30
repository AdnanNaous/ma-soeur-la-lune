extends Node
## Real Menu/Dlg controls in a source-only fixture. Neutral backdrop, no game
## world/level load, no audio playback, no performance claim.
var checks := 0
var fails := 0
var out_dir := ""
var fixture: FixtureMain
class FixtureHud extends RefCounted:
	var sf := Vector4(28,22,28,22)
class FixtureMain extends Node:
	var hud := FixtureHud.new()
	var tilt := Vector2.ZERO
	var paused := false
	var cine: Variant = null
	var backdrop: Texture2D
	func blur_tex() -> Texture2D:
		return backdrop

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(label)
func _ready() -> void:
	Desk.set_process(false)
	Desk.set_process_input(false)
	Snd.set_process(false)
	call_deferred("run")
func settle() -> void:
	for i in 60:
		await get_tree().process_frame
func capture(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	check(img != null and img.get_width()>0 and img.get_height()>0,"nonempty framebuffer "+name_)
	if img != null:
		check(img.save_png(out_dir.path_join(name_+".png"))==OK,"saved actual framebuffer "+name_)
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		get_tree().quit(2)
		return
	UI.setup()
	UI.keys = false
	G.cfg.measure = false
	G.cfg.text_scale = 1.4
	fixture = FixtureMain.new()
	var bg := Image.create(64,36,false,Image.FORMAT_RGB8)
	for y in bg.get_height():
		for x in bg.get_width():
			bg.set_pixel(x,y,Color(.035+.10*float(x)/64.0,.045+.04*float(y)/36.0,.095+.06*float(x)/64.0))
	fixture.backdrop = ImageTexture.create_from_image(bg)
	add_child(fixture)
	G.main = fixture
	var back := TextureRect.new()
	back.texture = fixture.backdrop
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lang in ["ar","en"]:
		I18n.set_language(lang)
		G.cfg.language = lang
		var menu := Menu.new()
		menu.title = true
		menu.part = "about"
		add_child(menu)
		await settle()
		check(menu.words.has("_x") and menu.words["_x"].text=="Back","real title back ID "+lang)
		check(I18n.tr_text(menu.words["_x"].text)==("رجوع" if lang=="ar" else "Back"),"real back label "+lang)
		check(menu.words.has("p:text") and menu.words["p:text"].text=="Language","real language action ID "+lang)
		check(I18n.tr_text(menu.words["p:text"].text)==("اللغة" if lang=="ar" else "Language"),"real language label "+lang)
		var count := 0
		var last_bottom := 0.0
		for c in menu.body.inner.get_children():
			if c is Label and c.has_meta("localized_paragraph"):
				var source := str(c.get_meta("source_text"))
				if source != "Ma Sœur, la Lune":
					check(c.text_direction==(Control.TEXT_DIRECTION_RTL if lang=="ar" else Control.TEXT_DIRECTION_LTR),"credit direction "+lang)
					check(c.horizontal_alignment==(HORIZONTAL_ALIGNMENT_RIGHT if lang=="ar" else HORIZONTAL_ALIGNMENT_LEFT),"credit alignment "+lang)
					check(c.get_line_count()>0 and c.get_visible_line_count()==c.get_line_count(),"credit lines not clipped "+lang)
				check(c.position.y+1.0>=last_bottom,"credit paragraph spacing "+lang)
				last_bottom=c.position.y+c.size.y
				count+=1
		check(count>=6,"real credit paragraphs present "+lang)
		await capture(lang+"-credits")
		menu.body.y = menu.body.most
		await settle()
		await capture(lang+"-credits-bottom")
		menu.go("p:text")
		await settle()
		await capture(lang+"-language")
		menu.queue_free()
		await get_tree().process_frame
		var dialogue := Dlg.new()
		add_child(dialogue)
		dialogue.live = true
		G.bot = true
		await dialogue.say("v","Stop there. My lamp is out. I cannot see who you are.")
		await settle()
		check(dialogue.tx.visible_characters==-1,"dialogue fully revealed "+lang)
		check(dialogue.tx.text_direction==(Control.TEXT_DIRECTION_RTL if lang=="ar" else Control.TEXT_DIRECTION_LTR),"real dialogue direction "+lang)
		check(dialogue.tx.horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT,"real logical reading-start alignment "+lang)
		check(dialogue.tx.get_content_height()<=dialogue.tx.size.y+1.0,"real dialogue bounded "+lang)
		await capture(lang+"-dialogue")
		dialogue.queue_free()
		G.bot = false
		await get_tree().process_frame
	G.main = null
	print("ARABIC_VISUAL_CONTROLS_CHECKS=",checks," FAILURES=",fails)
	get_tree().quit(1 if fails else 0)
