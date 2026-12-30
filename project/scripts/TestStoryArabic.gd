extends Node
var checks := 0
var fails := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(label)
func _ready() -> void:
	I18n.set_language("ar")
	var f := I18n.arabic_font()
	check(f != null,"bundled Arabic font")
	if f == null:
		get_tree().quit(1)
		return
	var localized := I18n.tr_text(LetterPz.TXT)
	check(I18n.contains_arabic(localized),"torn letter translated")
	check(localized.split("\n").size()==LetterPz.TXT.split("\n").size(),"authored row count preserved")
	var fs := 38
	for line in localized.split("\n"):
		while fs > 20 and f.get_string_size(line,0,-1,fs,0,TextServer.DIRECTION_RTL).x > 528.0:
			fs -= 1
	while fs > 20 and (f.get_height(fs)+4.0)*localized.split("\n").size() > 690.0:
		fs -= 1
	var lh := f.get_height(fs)+4.0
	for line in localized.split("\n"):
		check(f.get_string_size(line,0,-1,fs,0,TextServer.DIRECTION_RTL).x <= 528.0,"torn letter line width")
	for i in LetterPz.LOST.size():
		var line := I18n.tr_text(LetterPz.LOST[i])
		check(line == localized.split("\n")[8+i],"burned strip matches physical paper row")
		var y := 54.0+lh*(8+i)+f.get_ascent(fs)
		check(y>54+lh*7.3 and y<54+lh*10.2,"burned word baseline fits gap")
		var x := 588.0
		for part in line.split(" ",false):
			var w := f.get_string_size(part,0,-1,fs,0,TextServer.DIRECTION_RTL).x
			check(w>0 and x-w>48.0,"RTL word positioned within paper")
			x -= w+f.get_string_size(" ",0,-1,fs).x
	for q in Epilogue.PAGE:
		var value := I18n.tr_text(q[1])
		check(I18n.contains_arabic(value),"epilogue paragraph translated")
		var b := I18n.paragraph(value,f,62,1100,HORIZONTAL_ALIGNMENT_RIGHT,4)
		check(b.get_line_count()>0 and b.get_size().x<=1100.5,"epilogue wrapped paragraph")
	for q in Pz.SAY.values():
		for part in q:
			check(I18n.contains_arabic(I18n.tr_text(part[1])) or part[1]=="…","puzzle story text translated")
	# Actual UI labels, not synthetic fixtures; test the narrow authored column
	# and three logical screen widths without changing menu placement.
	for lexical in ["Continue","Settings","Updates","Goals","Bag","Journal","Picture","Sound","Buttons","Letters","Language","Potato","Extreme","HD backgrounds"]:
		var shown := I18n.tr_text(lexical)
		check(I18n.contains_arabic(shown),"translated visible UI "+lexical)
		for width in [200.0,290.0,380.0]:
			var z := 54
			while z > 22 and f.get_string_size(shown,0,-1,z,0,TextServer.DIRECTION_RTL).x > width:
				z -= 1
			check(f.get_string_size(shown,0,-1,z,0,TextServer.DIRECTION_RTL).x <= width,"UI label fits "+lexical)
	for sentence in ["Optional high-resolution scenery (up to 5.7 MB). Applies on the next High, Ultra or Extreme game start.","Hold the lamp over the empty strip.","Could not start. Check your connection and available space."]:
		var shown := I18n.tr_text(sentence)
		check(I18n.contains_arabic(shown),"translated long UI row")
		var block := I18n.paragraph(shown,f,37,320,HORIZONTAL_ALIGNMENT_RIGHT,4)
		check(block.get_line_count()>0 and block.get_size().x<=320.5,"wrapped UI row fits")
	# Verify actual menu labels and the authored column width at large settings.
	check(Menu.PARTS[3]==["text","Language"],"Language label retains text action ID")
	check(I18n.tr_text("Back")=="رجوع","Back label has Arabic equivalent")
	check(I18n.tr_text("Language")=="اللغة","Arabic language label")
	check(I18n.tr_text("Left thumb: walk. Push further to run.")=="حرّكي إبهامكِ الأيسر للمشي، وأبعديه للركض.","natural mobile tutorial")
	check(I18n.tr_text("Go right. Speak to the man in the tall hat.")=="اتّجهي يمينًا. تحدّثي إلى الرجل ذي القبّعة الطويلة.","natural objective and unchanged direction")
	check(I18n.tr_text("That was me.")=="كنتُ أنا.","correct first-person Arabic dialogue")
	check(I18n.tr_text("Kneel at the fire.")=="اجثي عند الموقد.","precise neutral action wording")
	var credits := I18n.tr_text("Scenery uses free models and photographed materials from Poly Haven. The movements come from the free library of Quaternius. Some basic sounds are from the free SFXMint set.")
	check(credits.contains("\u2066Poly\u00a0Haven\u2069") and credits.contains("\u2066Quaternius\u2069") and credits.contains("\u2066SFXMint\u2069"),"credits isolate Latin source names")
	var author := I18n.tr_text("A game by Adnan Naous (VC351).")
	check(author.contains("\u2066(VC351)\u2069"),"author alias stays LTR")
	var version := I18n.fmt("%s · v%s is available (%s).",["v4.2.2","4.2.3","51 ميغابايت"])
	check(version.contains("\u2068v4.2.2\u2069") and version.contains("\u2066v4.2.3\u2069"),"mixed update version direction")
	var font_credit := I18n.tr_text("Letters: Cormorant Garamond, EB Garamond and Amiri (SIL OFL).")
	check(font_credit.contains("\u2066SIL\u00a0OFL\u2069"),"font license remains one LTR token")
	for src in [credits,author,version,font_credit]:
		for width in [480.0,720.0,1100.0]:
			var paragraph := I18n.paragraph(src,f,52,width,HORIZONTAL_ALIGNMENT_RIGHT,4)
			check(paragraph.get_size().x<=width+.5,"mixed Arabic paragraph remains bounded")
			for i in paragraph.get_line_count():
				check(paragraph.get_line_width(i)<=width+.5,"mixed Arabic line remains bounded")
	for action in ["Retry","Download","Patch","Full download","Install","Check for updates"]:
		for z in [48,60,72]:
			var measured := Menu.Row.action_metrics(f,action,z,234.0)
			check(measured.x>=22 and measured.y<=234.5,"Arabic action stays within separate lane: "+action)
	for lexical in ["Back","Language","Picture","Sound","Buttons","How to play","Credits","Updates"]:
		for width in [310.0,350.0,400.0]:
			var z := LocalizedDraw.fit_size(f,lexical,72,width-50)
			var glyph := LocalizedDraw.measure(f,lexical,0,-1,z).x
			var x := LocalizedDraw.lane_x(lexical,width,glyph,false,38.0)
			check(x>=0.0 and x+glyph<=width-37.0,"Arabic navigation stays in its lane")
			check(absf(x+glyph-(width-38.0))<.1,"Arabic navigation aligns to its local right edge")
	for src in ["Stop there. My lamp is out. I cannot see who you are.","So. Now you know where you are."]:
		var value := I18n.tr_text(src)
		var display := I18n.dialogue_display(value)
		check(I18n.contains_arabic(value),"Arabic dialogue sample")
		check(display.length()==value.length(),"Arabic typing character positions unchanged")
		check(display.replace("\u00a0"," ")==value,"Arabic dialogue semantics unchanged")
		check(display.get_slice_count("\u00a0")==2,"Arabic final two words joined")
		for width in [390.0,540.0,720.0,960.0]:
			var block := I18n.paragraph(display,f,52,width,HORIZONTAL_ALIGNMENT_RIGHT,4)
			check(block.get_line_count()>0 and block.get_size().x<=width+.5,"Arabic dialogue fits lane")
			var last := block.get_line_range(block.get_line_count()-1)
			check(display.substr(last.x,last.y-last.x).contains("\u00a0"),"No orphan final Arabic word")
	var title := I18n.tr_text("NINE NIGHTS")
	var title_w := LocalizedDraw.measure(f,title,0,-1,42).x
	check(absf(LocalizedDraw.lane_x(title,980.0,title_w,true)+title_w*.5-490.0)<.1,"Arabic title centered in logo lane")
	I18n.set_language("en")
	check(I18n.tr_text("Back")=="Back" and I18n.tr_text("Language")=="Language","English navigation labels unchanged")
	check(LocalizedDraw.lane_x("Language",400.0,150.0,false,26.0)==26.0,"English lane unchanged")
	check(I18n.dialogue_display("The last word.")=="The last word.","English dialogue unchanged")
	check(I18n.tr_text(LetterPz.TXT)==LetterPz.TXT,"English original unchanged")
	print("STORY_ARABIC_GODOT_CHECKS=",checks," FAILURES=",fails)
	get_tree().quit(1 if fails else 0)
