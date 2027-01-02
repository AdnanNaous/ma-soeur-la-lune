class_name Epilogue extends Control
## Everything after the last blow: the long credits, the television going dark, Élodie's last page, the white moon over black ice. Then the game closes itself.
signal done
const LINK := "https://linktr.ee/VC351"
const SupportLink := preload("res://scripts/SupportLink.gd")
const ROLL := [["t","Ma Sœur, la Lune"],["i","The End"],["",""],["h","A game by"],["n","VC351"],["n","Adnan Naous"],["",""],["h","With"],["n","Margaux Aubert"],["n","Élodie Aubert"],["n","Monsieur Vautrin, who kept the key"],["n","Bastien, who lit the lamps"],["n","Madame Corbeau, who knew"],["n","The Keeper of the Lake"],["",""],["i","The village did not sleep for nine nights."],["i","On the tenth, everybody did."],["i","The moon is white again. In the morning it goes down, as it should."],["",""],["h","Pictures and portraits"],["n","Drawn for this game"],["h","Scenery, models and textures"],["n","Poly Haven, CC0"],["h","Bodies and motion"],["n","Quaternius, CC0"],["h","Moon map"],["n","NASA Scientific Visualization Studio"],["",""],["h","Music"],["n","Written for this game, on one lullaby in A minor"],["h","Sound library"],["n","GAME STUDIO DEV KIT, SFXMint, CC0"],["h","Letters"],["n","Cormorant Garamond, EB Garamond, OFL"],["h","Engine"],["n","Godot"],["",""],["i","A lantern was found on the ice in the morning."],["i","It was still warm."],["",""],["i","The four lamps of Saint-Lune are lit every evening."],["i","Nobody says who does it."],["",""],["h","Thank you"],["n","For walking with her to the end"],["",""],["n","linktr.ee/VC351"],["",""],["n","If it is dark where you are, tell one person."],["n","findahelpline.com knows a number in your country."],["",""],["i","If someone you love is afraid of the dark,"],["i","hold their hand until it is over."]]
const PAGE := [["d","Saint-Lune, the ninth night"],["p","My name is Élodie Aubert. I had a sister."],["p","We had a fight at the lake. I wanted to go to Paris. I ran out on the ice so she would not see me cry."],["p","The ice broke. I fell in. Margaux jumped after me."],["p","She pushed me up. I held on to the edge and I put my arm in the water, all the way, and I could not find her hand."],["p","The moon turned red that minute, and it has not moved since. I paint it white, so that I do not forget."],["p","That same night a light fell out of the sky. It was small. It went in at our window."],["p","They buried a box with her white dress in it. There was nothing else to put in. Everyone hides their face now. They say the moon learns it, and keeps the ones who are loved too much."],["p","The floor creaks in her room. In the morning her bed is wet. They nailed the door shut. I climb in by the window and light our lantern on her desk."],["p","She does not know. She walks down the street and asks everyone where I am, and lake water runs out of her sleeves. I walk behind her. She never turns around."],["p","The thing in the lake is not a monster. It is all of them. Every one the water ever took, standing up together. It keeps the door closed so that nobody else will fall in. It thinks that is love."],["p","Tonight I will break the ice and give her my hand."],["p","If I am strong enough, we will both come home."],["p","If I am not, do not be sad. Leave a lamp in the window. We will be together, and it will not be dark."],["p","I was always the one who was afraid. She held my hand until it was over."],["p","Now it is my turn."],["s","Élodie"]]
var ph := ""
var t := 0.0
var y := 0.0
var speed := 0.0
var fast := false
var pics: Pics
var shade: ColorRect
var roll_h := 0.0
var quick := OS.has_feature("mobile")
var skip_roll := false
var part := 0
const BACK := ["s_fall","s_bed","s_quarrel","s_ice","s_grave","s_two","s_rise"]
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pics = Pics.new()
	pics.show_behind_parent = true
	add_child(pics)
	shade = ColorRect.new()
	shade.color = Color(.004,.005,.012,.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	add_child(shade)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		fast = e.pressed
func tick(s: float) -> void:
	var e := 0.0
	if G.bot:
		s = .03
	while e < s:
		await get_tree().process_frame
		e += get_process_delta_time()*(1.0 if ph != "roll" or not fast else 5.0)
# ------------------------------------------------------------------ 1. Credits (optional fast exit on mobile)
static func credit_duration(short: bool) -> float:
	return 40.0 if short else 100.0
static func page_scroll(value: float, viewport_h: float, paper_h: float) -> float:
	return clampf(value,minf(40.0,viewport_h-paper_h-30.0),40.0)
static func automatic_letter_close(manual_read: bool, bot: bool, preview: bool, elapsed: float, total_time: float) -> bool:
	return (not manual_read or bot) and not preview and elapsed > total_time + 4.0
func hgt(k: String) -> float:
	return {"t":150.0,"h":58.0,"i":78.0,"n":66.0,"":70.0}.get(k,66.0)
func credits_support() -> UI.Btn:
	# A quiet link in the rolling credits; never opens automatically.
	var support := UI.Btn.new("Support Me","",34)
	support.f = UI.fi
	support.flat = true
	support.sub = "Ko-fi"
	add_child(support)
	support.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var sf: Vector4 = G.main.hud.sf
	support.offset_left = sf.x+28.0
	support.offset_top = sf.y+28.0
	support.offset_right = sf.x+348.0
	support.offset_bottom = sf.y+116.0
	support.tapped.connect(func():
		support.sub = "Ko-fi" if SupportLink.open() == OK else "Unavailable"
		support.queue_redraw())
	return support
func credits() -> void:
	shade.color.a = .66
	ph = "roll"
	t = 0
	y = 0
	roll_h = 0
	for q in ROLL:
		roll_h += hgt(q[0])
	speed = (roll_h+size.y*1.05)/credit_duration(quick)
	var next: UI.Btn
	skip_roll = false
	if quick:
		next = UI.Btn.new("Skip credits","",34)
		next.f = UI.fi
		add_child(next)
		next.tapped.connect(func(): skip_roll = true)
		next.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		next.offset_left = -320
		next.offset_top = 28
		next.offset_right = -28
		next.offset_bottom = 116
	var support := credits_support()
	Snd.music("outro",1.0)
	pics.open(BACK[0],{"dur":16.0,"z0":1.04,"z1":1.12,"fade":2.5})
	var n := 0
	while y < roll_h+size.y*1.02 and not skip_roll:
		await get_tree().process_frame
		if G.bot or "--pilot" in OS.get_cmdline_user_args():
			y += 9000.0*get_process_delta_time()
		var k := int(y/(roll_h+size.y)*BACK.size())
		if k > n and k < BACK.size():
			n = k
			pics.open(BACK[k],{"dur":16.0,"z0":1.04,"z1":1.12,"fade":3.0,"p0":Vector2(-24 if k%2 else 24,0),"p1":Vector2(24 if k%2 else -24,0)})
	if is_instance_valid(next):
		next.queue_free()
	if is_instance_valid(support):
		support.queue_free()
	await tick(.1 if quick else 1.6)
# ------------------------------------------------------------------ 2. an old television is switched off
func crt() -> void:
	var c := ColorRect.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = FX.mat("crtoff")
	add_child(c)
	Snd.music("",.05)
	Snd.play("crt_off",4)
	FX.buzz(60,1.0)
	var u := 0.0
	while u < 1.0:
		u += get_process_delta_time()/(.05 if G.bot else 1.25)
		c.material.set_shader_parameter("t",minf(1.0,u))
		await get_tree().process_frame
	ph = "dark"
	pics.close(.01)
	shade.color.a = 1.0
	queue_redraw()
	await tick(.1)
	c.queue_free()
	await tick(.35 if quick else 2.6)
# ------------------------------------------------------------------ 3. two minutes with her last page
var sheet: Sheet
func letter(from_menu := false) -> void:
	ph = "letter"
	shade.color.a = 1.0
	Snd.ambience("",.5)
	Snd.music("letter",.3)
	sheet = Sheet.new()
	sheet.menu = from_menu
	add_child(sheet)
	await sheet.done
	sheet.queue_free()
# ------------------------------------------------------------------ 4. a white moon, black ice
func last() -> void:
	ph = "last"
	t = 0
	Snd.music("",2.0)
	Snd.ambience("amb_lake",2.0)
	var p := pics.open("s_last",{"dur":20.0,"z0":1.0,"z1":1.13,"fade":4.0})
	shade.color.a = 0.0
	p.show()
	await tick(3.0)
	Snd.play("ice_crack",-8,.6)
	await tick(2.0 if quick else 10.0)
	Snd.play("hum",-6)
	await tick(3.0)
	var tw := create_tween()
	tw.tween_property(self,"modulate:a",0.0,.05 if G.bot else (1.0 if quick else 3.0))
	await tick(1.4 if quick else 3.4)
func _process(d: float) -> void:
	t += d
	if ph == "roll":
		y += speed*d*(5.0 if fast else 1.0)
	queue_redraw()
func _draw() -> void:
	match ph:
		"roll":
			var o := size.y*1.02-y
			for q in ROLL:
				var h := hgt(q[0])
				if o > -80 and o < size.y+80 and q[1] != "":
					var f: Font = {"t":UI.ftw,"h":UI.fi,"i":UI.fi}.get(q[0],UI.fb)
					var z: int = {"t":92,"h":36,"i":46}.get(q[0],46)
					var c := Color(.62,.74,.96) if q[0] == "h" else Color(.96,.95,.99)
					c.a = smoothstep(-20,size.y*.20,o)*smoothstep(size.y+20,size.y*.82,o)
					if I18n.is_arabic():
						var tw := UI.text_size(f,str(q[1]),z).x
						if tw > size.x*.86:
							z = maxi(18,roundi(float(z)*size.x*.86/tw))
					UI.txtc(self,f,Vector2(size.x/2,o),q[1],z,c,10)
				o += h
		"last":
			var s := "Good night, Margaux.  Good night, Élodie."
			UI.txtc(self,UI.fi,Vector2(size.x/2,size.y*.90),s,48,Color(.93,.95,1.0,smoothstep(2.0 if quick else 5.0,4.0 if quick else 8.0,t)),12)
class Sheet extends Control:
	signal done
	var menu := false
	var t := 0.0
	var a := 0.0
	var closing := false
	var L: Array = []      # [text, x, y, font, size, start]
	var drag := 0.0
	var off := 0.0
	var dn := false
	var tx: Texture2D
	var total := 126.0
	var end_y := 0.0
	var pg := 2700.0      # the paper is as long as what is written on it
	var bk: UI.Btn
	var manual := OS.has_feature("mobile")
	var scroll_y := 40.0
	var touch_id := -1
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		tx = FX.tex("paper")
		var yy := 210.0
		var words := 0
		for q in Epilogue.PAGE:
			var value := I18n.tr_text(str(q[1]))
			var f: Font = UI.display_font(UI.fi,value)
			var z := 62 if q[0] == "p" else (52 if q[0] == "d" else 92)
			var W := 1400.0-300.0
			var ln := ""
			var ls: Array = []
			for w in value.split(" "):
				if f.get_string_size((ln+" "+w).strip_edges(),0,-1,z,0,I18n.shaping_direction(value)).x > W and ln != "":
					ls.append(ln)
					ln = w
				else:
					ln = (ln+" "+w).strip_edges()
			ls.append(ln)
			if q[0] == "s":
				yy += 30
			for s in ls:
				L.append([s,150.0 if q[0] != "s" else 760.0,yy,f,z,words])
				words += s.split(" ").size()
				yy += maxf(66.0 if q[0] == "p" else 92.0,f.get_height(z)+8.0) if I18n.contains_arabic(value) else (66.0 if q[0] == "p" else 92.0)
			yy += 22.0
			words += 3
		end_y = yy
		pg = maxf(2700.0,end_y+90.0)
		for q in L:
			q[5] = 0.0 if manual else 3.0+q[5]/float(words)*(total-16.0)
		bk = UI.Btn.new("Close" if menu else ("Continue" if manual else "Skip"),"",34)
		bk.f = UI.fi
		bk.modulate.a = .85 if manual else 0.0
		bk.tapped.connect(func(): closing = true)
		add_child(bk)
	func _gui_input(e: InputEvent) -> void:
		if manual:
			if e is InputEventScreenTouch:
				if e.pressed and touch_id == -1:
					touch_id = e.index
				elif not e.pressed and e.index == touch_id:
					touch_id = -1
			elif e is InputEventScreenDrag and e.index == touch_id:
				var k := minf(size.x*.86,1240.0)/1400.0
				scroll_y = Epilogue.page_scroll(scroll_y+e.relative.y,size.y,pg*k)
				accept_event()
			return
		if e is InputEventMouseButton:
			dn = e.pressed
		elif e is InputEventMouseMotion and dn:
			drag += e.relative.y
	func _process(d: float) -> void:
		t += d*(400.0 if G.bot else (20.0 if "--pilot" in OS.get_cmdline_user_args() else 1.0))
		a = move_toward(a,0.0 if closing else 1.0,d/(1.4 if closing else 3.0))
		modulate.a = a
		drag = lerpf(drag,0.0,1.0-exp(-d*(.25 if dn else .7)))
		bk.size = Vector2(190,74)
		bk.position = Vector2(size.x-230,24)
		bk.modulate.a = .85 if manual else .8*smoothstep(1.0 if menu else 14.0,3.0 if menu else 18.0,t)
		if Epilogue.automatic_letter_close(manual,G.bot or "--pilot" in OS.get_cmdline_user_args(),menu,t,total):
			closing = true
		if closing and a <= 0.0:
			set_process(false)
			done.emit()
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.006,.012))
		var w := minf(size.x*.86,1240.0)
		var k := w/1400.0
		var h := pg*k
		# the page moves up at the pace it is written
		var cy := 0.0
		for q in L:
			if t > q[5]:
				cy = lerpf(cy,q[2],1.0) if t > q[5]+3.0 else lerpf(cy,q[2],smoothstep(0,3.0,t-q[5]))
		off = lerpf(off,clampf(size.y*.56-cy*k,size.y-h-30.0,40.0),.03)
		var o := Vector2((size.x-w)*.5,Epilogue.page_scroll(scroll_y,size.y,h) if manual else clampf(off+drag,size.y-h-30.0,60.0))
		var fl := .86+.07*sin(FX.t*8.3)+.05*sin(FX.t*19.0+1.0)
		draw_set_transform(o+Vector2(w*.5,0),sin(FX.t*.3)*.004,Vector2(k,k))
		draw_texture_rect(tx,Rect2(-700,0,1400,pg),false,Color(.92*fl,.86*fl,.80*fl))
		for q in L:
			var u: float = clampf((t-q[5])/2.4,0,1)
			if u <= 0.0:
				continue
			# Arabic joining/RTL require an entire shaped line, never isolated letters.
			# Keep the original ink animation for English typography.
			if I18n.contains_arabic(str(q[0])):
				var f: Font = q[3]
				var width := f.get_string_size(str(q[0]),0,-1,int(q[4]),0,TextServer.DIRECTION_RTL).x
				var right := 550.0 if float(q[1]) <= 150.0 else -60.0
				draw_string(f,Vector2(right-width,q[2]),q[0],0,-1,q[4],Color(.09,.09,.22,u*.94),0,TextServer.DIRECTION_RTL)
				continue
			# ink arriving from the left, as if the pen were still moving
			var x: float = q[1]-700.0
			var n := String(q[0]).length()
			for i in n:
				var c := clampf(u*1.25*n-i,0,1)
				if c <= 0.0:
					break
				var ch := String(q[0])[i]
				draw_string(q[3],Vector2(x,q[2]+sin(i*1.9+q[2])*1.6),ch,0,-1,q[4],Color(.09,.09,.22,c*.94))
				x += (q[3] as Font).get_string_size(ch,0,-1,q[4]).x
		draw_set_transform(Vector2.ZERO)
		# candlelight: the corners stay dark
		var g := FX.tex("light")
		draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-size.x*.1,size.y*.86),Vector2(size.x*1.2,size.y*.4)),false,Color(0,0,0,.95))
		draw_texture_rect(FX.tex("dot"),Rect2(Vector2(-size.x*.1,-size.y*.26),Vector2(size.x*1.2,size.y*.4)),false,Color(0,0,0,.8))
		for i in 14:
			var z := Vector2(fposmod(i*197.0+sin(FX.t*.2+i)*60.0,size.x),fposmod(i*131.0-FX.t*(9.0+i),size.y))
			draw_circle(z,1.6,Color(1,.86,.62,.22+.18*sin(FX.t*1.7+i)),true,-1,true)
