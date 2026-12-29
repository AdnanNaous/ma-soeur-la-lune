class_name LetterPz extends Control
## Élodie's letter, torn into scraps and half burnt. Drag a scrap to move it, tap it to turn it: what fits, takes hold.
## One scrap is in another hand and belongs nowhere. And one strip of the page is gone for good. But she pressed hard when she wrote:
## the words are still in the wood of the desk, and a lamp held low over it brings them up.
signal done
const TXT := "Margaux,\n\nI am going to Paris in the spring,\nand I am going alone.\nPlease don't be angry.\nYou taught me not to fear the dark,\nand now I would like to see it.\n\nCome to the lake tonight.\nI will bring the lantern.\n\nYour Élodie"
const LOST := ["Come to the lake tonight.","I will bring the lantern."]
const GAP := 2                # the row that burnt
var sv: SubViewport
var P: Array = []
var hold := -1
var ho := Vector2.ZERO
var h0 := Vector2.ZERO        # where the finger came down
var far := 0.0
var W := 620.0
var H := 780.0
var org := Vector2.ZERO
var a := 0.0
var fin := false
var glow := 0.0
var k := 1.0
var cols := 2
var rows := 4
var cut := [0.0,205.0,392.0,590.0,780.0]     # the tears run between the lines
var lan := Vector2.ZERO       # the lamp on the desk
var lanh := Vector2.ZERO
var lang := false
var reveal_font: Font
var reveal_size := 38
var seen: Array = []          # every pressed letter: [char, place, how much of it has been read]
var whole := false
var help: Pz.Help
var br := 0.0
var word := ""
var word_t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	sv = SubViewport.new()
	sv.size = Vector2i(620,780)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	var bg := ColorRect.new()
	bg.size = Vector2(620,780)
	bg.color = Color(.80,.74,.62)
	sv.add_child(bg)
	var nr := TextureRect.new()
	nr.texture = FX.tex("fab_wool")
	nr.modulate = Color(.72,.62,.46,.35)
	nr.size = bg.size
	nr.stretch_mode = TextureRect.STRETCH_TILE
	sv.add_child(nr)
	var l := UI.para(TXT,UI.fi,38,Color(.13,.07,.09))
	var localized := I18n.tr_text(TXT)
	reveal_font = UI.display_font(UI.fi,localized)
	# Keep authored rows on the paper in both languages. Some English
	# fonts have taller actual metrics than their nominal pixel size;
	# otherwise the last cut can run beyond the sheet and be unclickable.
	var direction := TextServer.DIRECTION_RTL if I18n.contains_arabic(localized) else TextServer.DIRECTION_LTR
	for text_line in localized.split("\n"):
		while reveal_size > 20 and reveal_font.get_string_size(text_line,0,-1,reveal_size,0,direction).x > 528.0:
			reveal_size -= 1
	while reveal_size > 20 and (reveal_font.get_height(reveal_size)+4.0)*localized.split("\n").size() > 690.0:
		reveal_size -= 1
	l.add_theme_font_size_override("font_size",reveal_size)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.remove_theme_color_override("font_shadow_color")
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0))
	l.position = Vector2(48,54)
	l.size = Vector2(540,700)
	sv.add_child(l)
	# the tears follow the lines, whatever the font measures on this phone
	var lh := reveal_font.get_height(reveal_size)+4.0
	cut = [0.0,54.0+lh*3.0+4.0,54.0+lh*7.3,54.0+lh*10.2,780.0]
	for i in LOST.size():
		var line := I18n.tr_text(str(LOST[i]))
		var baseline := 54.0+lh*(8.0+i)+reveal_font.get_ascent(reveal_size)
		if I18n.contains_arabic(line):
			var x := 588.0
			var spacer := reveal_font.get_string_size(" ",0,-1,reveal_size).x
			for part in line.split(" ",false):
				var cw := reveal_font.get_string_size(part,0,-1,reveal_size,0,TextServer.DIRECTION_RTL).x
				seen.append([part,Vector2(x-cw*.5,baseline),0.0])
				x -= cw+spacer
		else:
			var x := 48.0
			for ch in line:
				var cw := reveal_font.get_string_size(ch,0,-1,reveal_size).x
				if ch != " ":
					seen.append([ch,Vector2(x+cw*.5,baseline),0.0])
				x += cw
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var n := 0
	for j in rows:
		if j == GAP:
			continue
		for i in cols:
			P.append({"i":i,"j":j,"p":Vector2.ZERO,"t":[1,2,3,0,2,1][n],"r":0.0,"w":rng.randf_range(-.10,.10),"ok":false,"lift":0.0,"cell":-1,"no":false,"sx":[-.37,.36,-.41,.41,-.36,.38][n],"sy":[-.24,-.28,.02,.00,.28,.27][n],"g":0.0})
			n += 1
	# her own hand. It does not belong to this page, and it was never torn
	P.append({"i":0,"j":0,"p":Vector2.ZERO,"t":0,"r":0.0,"w":.16,"ok":false,"lift":0.0,"cell":-1,"no":true,"sx":-.20,"sy":.36,"g":0.0})
	for q in P:
		q.r = q.t*PI*.5+q.w
	resized.connect(lay)
	lay()
	help = Pz.Help.new([func(): br = 1.0,
		func(): speak("Read it. The words go on from one scrap to the next." if not whole else "She pressed hard when she wrote."),
		func(): speak("Tap a scrap to turn it round." if not whole else "Hold the lamp over the empty strip.")],[20.0,40.0,65.0])
	if G.bot:
		(func(): await get_tree().create_timer(.3).timeout; finish()).call()
func speak(s: String) -> void:
	word = s
	word_t = 7.0
	Snd.play("whisper_1",-8,.9)
func sz(q) -> Vector2:
	return Vector2(250,120) if q.no else Vector2(W/cols,cut[q.j+1]-cut[q.j])
func home(q) -> Vector2:
	return org+Vector2((q.i+.5)*W/cols,(cut[q.j]+cut[q.j+1])*.5)*k
func cell(i: int, j: int) -> Vector2:
	return org+Vector2((i+.5)*W/cols,(cut[j]+cut[j+1])*.5)*k
func lay() -> void:
	k = minf((size.y-120)/H,1.15)
	org = Vector2(size.x/2-W*k/2,size.y/2-H*k/2+16)
	lanh = Vector2(minf(size.x*.5+W*k*.5+190*k,size.x-90*k),size.y*.53)
	if not lang:
		lan = lanh
	for q in P:
		if q.ok:
			q.p = home(q)
		elif q.cell < 0:
			var m := sz(q).length()*k*.42
			q.p = Vector2(clampf(size.x*(.5+q.sx*.95),m,size.x-m),clampf(size.y*(.55+q.sy),m+10.0,size.y-m))
		else:
			q.p = cell(q.cell%cols,q.cell/cols)
func at(q, p: Vector2) -> bool:
	var v: Vector2 = (p-q.p).rotated(-q.r)
	var s := sz(q)*k*.5+Vector2(14,14)
	return absf(v.x) < s.x and absf(v.y) < s.y
func _gui_input(e: InputEvent) -> void:
	if fin:
		return
	if e is InputEventMouseButton:
		if e.pressed:
			hold = -1
			if e.position.distance_to(lan) < 100*k:
				lang = true
				ho = lan-e.position
				br = 0.0
				Snd.play("lamp",-10,1.2)
				FX.buzz(8,.2)
				return
			for n in range(P.size()-1,-1,-1):
				var q = P[n]
				if not q.ok and at(q,e.position):
					P.remove_at(n)
					P.append(q)
					hold = P.size()-1
					ho = q.p-e.position
					h0 = e.position
					far = 0.0
					Snd.play("paper",-8)
					FX.buzz(8,.2)
					break
		elif lang:
			lang = false
		elif hold >= 0:
			var q = P[hold]
			hold = -1
			if far < 18.0:
				q.t = (q.t+1)%4
				Snd.play("page_%d" % (randi()%3),-9,1.3)
				FX.buzz(10,.3)
			else:
				settle(q)
			fits(q)
	elif e is InputEventMouseMotion:
		if lang:
			lan = (e.position+ho).clamp(Vector2(40,40),size-Vector2(40,40))
		elif hold >= 0:
			P[hold].p = e.position+ho
			far = maxf(far,e.position.distance_to(h0))
func settle(q) -> void:
	## a scrap let go over the page lies down in the nearest free place
	q.cell = -1
	var bd := 130.0*k
	var b := -1
	for j in rows:
		for i in cols:
			var id := j*cols+i
			if P.any(func(z): return z != q and z.cell == id):
				continue
			var d: float = q.p.distance_to(cell(i,j))
			if d < bd:
				bd = d
				b = id
	if b < 0:
		return
	if q.no or b/cols == GAP:
		# her own writing will not lie on this page, and nothing covers what is burnt
		Snd.play("wipe",-8,1.2)
		var side := signf(q.p.x-size.x*.5+.01)
		q.p = Vector2(clampf(size.x*.5+side*(W*k*.5+170*k),150*k,size.x-150*k),q.p.y)
		return
	q.cell = b
	q.p = cell(b%cols,b/cols)
	Snd.play("paper",-6,1.2)
func fits(q) -> void:
	if q.no or q.cell != q.j*cols+q.i or q.t != 0:
		return
	q.ok = true
	q.g = 1.0
	help.step()
	Snd.play("page",-3)
	var n := P.filter(func(z): return z.ok).size()
	Snd.play("mbox_%d" % [4,5,3,1,2,3][n-1],-4,1.0,0.0)
	FX.buzz(22,.5)
	P.erase(q)
	P.insert(0,q)
	if n == P.size()-1:
		whole = true
		br = .6
	over()
func over() -> void:
	if whole and seen.all(func(z): return z[2] > .5):
		finish()
func finish() -> void:
	if fin:
		return
	fin = true
	whole = true
	for q in P:
		if not q.no:
			q.ok = true
			q.t = 0
	for z in seen:
		z[2] = 1.0
	Snd.play("jingle_item",-5)
	await get_tree().create_timer(.4 if G.bot else 3.8).timeout
	done.emit()
func _process(dt: float) -> void:
	a = minf(1,a+dt*2.5)
	word_t = maxf(0.0,word_t-dt)
	if fin:
		glow = minf(1,glow+dt)
	elif hold < 0 and not lang:
		help.run(dt)
		lan = lan.lerp(lan if whole else lanh,1.0-exp(-dt*3.0))
	for n in P.size():
		var q = P[n]
		q.lift = lerpf(q.lift,1.0 if n == hold else 0.0,1.0-exp(-dt*14))
		q.g = maxf(0.0,q.g-dt*.9)
		if q.ok:
			q.p = q.p.lerp(home(q),1.0-exp(-dt*14))
		q.r = lerp_angle(q.r,q.t*PI*.5+(0.0 if q.ok or q.cell >= 0 else q.w),1.0-exp(-dt*13))
	# raking light: only what lies close to the flame throws a shadow
	var got := false
	for z in seen:
		var d := (org+(z[1] as Vector2)*k).distance_to(lan)
		var o: float = z[2]
		if d < 120.0*k:
			z[2] = minf(1.0,o+dt*(2.2-1.6*d/(120.0*k)))
			if o <= .5 and z[2] > .5:
				got = true
	if got and not fin:
		Snd.play("paper",-18,1.7)
		help.step()
		over()
	queue_redraw()
func edge(i: int, j: int, s: int, t: float, _vert: bool) -> float:
	return (sin(t*13.0+(i*3+j*5+s))*5.0+sin(t*31.0+(i*7+j*2+s))*3.0)*sin(t*PI)
func burn(i: int, j: int, u: float) -> float:
	## the fire ate its way along this side
	var x := (i+u)*3.7+j*2.0
	return (sin(x*3.1)*7.0+sin(x*7.3+1.0)*4.5+sin(x*17.0)*2.2)
func outline(q) -> Array:
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var n := 14
	var pw := W/cols
	var y0: float = cut[q.j]
	var ph: float = cut[q.j+1]-y0
	var o := Vector2(q.i*pw,y0)
	var cc := o+Vector2(pw,ph)/2
	for s in 4:
		for m in n:
			var u := float(m)/n
			var b: Vector2
			match s:
				0:
					b = Vector2(u*pw,(burn(q.i,q.j,u)+10.0 if q.j == GAP+1 else edge(q.i,q.j,0,u,false)) if q.j > 0 else 0.0)
				1:
					b = Vector2(pw+(edge(q.i+1,q.j,7,u,true) if q.i < cols-1 else 0.0),u*ph)
				2:
					b = Vector2((1-u)*pw,ph+((burn(q.i,q.j+1,1.0-u)-10.0 if q.j+1 == GAP else edge(q.i,q.j+1,0,1-u,false)) if q.j < rows-1 else 0.0))
				3:
					b = Vector2(edge(q.i,q.j,7,1-u,true) if q.i > 0 else 0.0,(1-u)*ph)
			uv.append((o+b)/Vector2(W,H))
			pts.append(q.p+(o+b-cc).rotated(q.r)*k*(1.0+.05*q.lift))
	return [pts,uv]
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.010,.009,.012,.95*a))
	# the desk, and the light on it
	UI.dot(self,Vector2(size.x*.5,size.y*.52),size.y*.95,Color(.16,.105,.070,.80*a))
	for i in 9:
		var y := size.y*(.06+i*.11)
		UI.ray(self,Vector2(0,y),Vector2(size.x,y+3),2.2,Color(.02,.012,.008,.55*a))
	var fl := 1.0+.04*sin(FX.t*11.0)+.03*sin(FX.t*23.0)
	var pu := br*(.5+.5*sin(FX.t*3.2))
	UI.dot(self,lan,(330.0+70.0*pu)*k*fl,Color(1,.60,.28,(.34+.16*pu)*a))
	# where the page lay for years the wood is paler
	for i in 2:
		UI.dot(self,org+Vector2(W,H)*k*.5,W*k*(.82+.16*i),Color(.50,.37,.26,.15*a),H*k*(.76+.14*i))
	# what the pen left in the wood
	for z in seen:
		var p: Vector2 = org+(z[1] as Vector2)*k
		var near := clampf(1.0-p.distance_to(lan)/(150.0*k),0,1)
		var v: float = maxf(near*1.1,float(z[2])*.62)
		if fin:
			v = lerpf(v,1.0,glow)
		if v < .02:
			continue
		var fs := maxi(1,int(reveal_size*k))
		var direction := I18n.shaping_direction(str(z[0]))
		var w := reveal_font.get_string_size(str(z[0]),0,-1,fs,0,direction).x
		var sh := (p-lan).normalized()*2.0
		draw_string(reveal_font,p+Vector2(-w*.5,0)+sh,z[0],0,-1,fs,Color(.01,.006,.004,v*a),0,direction)
		draw_string(reveal_font,p+Vector2(-w*.5,0),z[0],0,-1,fs,Color(1,.84,.60,v*.92*a),0,direction)
	for q in P:
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		if q.no:
			var s = sz(q)*k*.5*(1.0+.05*q.lift)
			for z in [[-1.0,-.86],[-.3,-1.0],[.55,-.92],[1.0,-1.0],[.94,.2],[1.0,.92],[.2,1.0],[-.6,.9],[-1.0,1.0],[-.95,.1]]:
				pts.append(q.p+Vector2(z[0]*s.x,z[1]*s.y).rotated(q.r))
		else:
			var r := outline(q)
			pts = r[0]
			uv = r[1]
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p+Vector2(5,8)*(1+q.lift*2.5))
		UI.poly(self,sh,Color(0,0,0,.5*a))
		var warm := Color(1,1,1,a).lerp(Color(1.15,1.08,.98,a),maxf(glow,q.g))
		if q.no:
			UI.poly(self,pts,Color(.60,.57,.52,a))
			draw_set_transform(q.p,q.r,Vector2.ONE)
			UI.txtc(self,UI.fr,Vector2(0,30*k),"No.",int(92*k),Color(.05,.03,.05,a),2)
			draw_set_transform(Vector2.ZERO)
		elif not Geometry2D.triangulate_polygon(pts).is_empty():
			draw_polygon(pts,PackedColorArray([warm]),uv,sv.get_texture())
		pts.append(pts[0])
		draw_polyline(pts,Color(.10,.04,.03,a*(1.0-glow*.7)),4.0*k,true)
		if not q.no:   # the burnt side is black, and still a little warm
			var n := 14
			var s0 := -1 if q.j != GAP+1 and q.j != GAP-1 else (0 if q.j == GAP+1 else 2*n)
			if s0 >= 0:
				var b := pts.slice(s0,s0+n+1)
				draw_polyline(b,Color(.035,.018,.014,a),13.0*k,true)
				draw_polyline(b,Color(.75,.24,.08,a*(.20+.10*sin(FX.t*2.0+q.i*2.0))),3.0*k,true)
	UI.dot(self,lan,96*k*fl,Color(1,.80,.52,.72*a))
	UI.icon(self,"lantern",lan,44*k,Color(1,.93,.82,a))
	if word_t > 0:
		var u := minf(1.0,word_t)*smoothstep(7.0,6.0,word_t)
		UI.txtc(self,UI.fi,Vector2(size.x*.5,size.y-G.main.hud.sf.w-14),word,44,Color(.92,.90,.96,u*a),12)
