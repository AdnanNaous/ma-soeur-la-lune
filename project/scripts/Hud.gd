class_name Hud extends Control
## Touch controls, health, light, prompts, toasts. Everything is anchored to the safe area and scales to any screen.
var m: Node
var a := 0.0
var shown := false
var sf := Vector4(0,0,0,0)     # safe margins l,t,r,b
var stick_id := -1
var so := Vector2.ZERO
var sp := Vector2.ZERO
var sv := Vector2.ZERO
var stick_a := 0.0
var B := {}                    # name -> {p,r,id,h,act,vis}
var wipers := {}
var taps := {}
var hp_show := 5.0
var hp_flash := 0.0
var light_flash := 0.0
var fl_t := 0.0
var area_l: Label
var area_t := 0.0
var toasts: Array = []
var tq: Array = []
var note_n := 0
var note_m := 0
var note_t := 0.0
var bossv := 0.0
var bosson := false
var bhp := 3.0
var bh := 3.0
var hint_t := 0.0
var hint_s := ""
var hint_i := ""
var quest_t := 0.0
var big_s := ""
var big_t := 0.0
var btn_seen := {}
var pops: Array = []
var wv := 0
var wvm := 0
var wvt := 0.0
var gtip := 0
var news := false
var qlast := -9
var idle_t := 0.0
var soft := 1.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in [["jump","jump",92],["strike","strike",88],["flare","flare",74],["dash","dash",74],["use","use",70],["menu","menu",44]]:
		B[q[0]] = {"p":Vector2.ZERO,"r":float(q[2]),"id":-1,"h":0.0,"v":0.0,"act":q[1]}
	G.toast.connect(on_toast)
	G.changed.connect(func(): if G.d.hp < hp_show: hp_flash = 1.0)
	area_l = UI.label("",UI.ftw,78,UI.SIL,HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(area_l,14,Color(.01,.004,.01,.7))
	area_l.modulate.a = 0
	add_child(area_l)
	resized.connect(layout)
	layout()
func on_toast(k: String, t: String, s: String) -> void:
	tq.append([k,t,s])
	if k in ["item","shard","quest"]:
		news = true
func layout() -> void:
	var s := size
	var win := DisplayServer.window_get_size()
	var sa := DisplayServer.get_display_safe_area()
	sf = Vector4(28,22,28,22)
	if OS.has_feature("mobile") and win.x > 0 and sa.size.x > 0:
		var k := s.x/win.x
		sf = Vector4(maxf(28,sa.position.x*k+10),maxf(22,sa.position.y*k+8),maxf(28,(win.x-sa.end.x)*k+10),maxf(22,(win.y-sa.end.y)*k+8))
	var c: float = G.cfg.scale
	var r := s.x-sf.z
	var b := s.y-sf.w
	B.jump.p = Vector2(r-116*c,b-112*c)
	B.strike.p = Vector2(r-322*c,b-104*c)
	B.dash.p = Vector2(r-104*c,b-304*c)
	B.flare.p = Vector2(r-280*c,b-288*c)
	B.use.p = Vector2(r-462*c,b-222*c)
	B.menu.p = Vector2(r-52,sf.y+52)
	for k in ["jump","strike","flare","dash","use"]:
		B[k].r = {"jump":92,"strike":88,"flare":74,"dash":74,"use":70}[k]*c
	area_l.size = Vector2(s.x,104)
	area_l.position = Vector2(0,s.y*.27)
func active() -> bool:
	return shown and not m.busy and m.playing and not m.paused
func vis(k: String) -> bool:
	if not active() or not m.world.pl.ctl:
		return false
	match k:
		"flare":
			return G.flag("flare")
		"dash":
			return G.has("brooch")
		"use":
			return not m.world.near.is_empty()
	return true
func press(k: String, on: bool) -> void:
	var q = B[k]
	if k == "menu":
		if on:
			news = false
			m.open_menu()
			return
	if k == "use":
		if on:
			m.world.use_near()
			return
	if on:
		Input.action_press(q.act)
		FX.buzz(8,.22)
	else:
		Input.action_release(q.act)
func release_all() -> void:
	for k in B:
		if B[k].id >= 0:
			B[k].id = -1
			if k in ["jump","strike","flare","dash"]:
				Input.action_release(k)
	stick_id = -1
	sv = Vector2.ZERO
	dn_ = false
	for x in ["left","right","down"]:
		Input.action_release(x)
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		idle_t = 0.0
		soft = 1.0
	if e is InputEventScreenTouch:
		if e.pressed:
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,true)
				return
			m.lens.wipe(e.position/size,6.0)
			if not active():
				return
			for k in B:
				if vis(k) and B[k].id < 0 and e.position.distance_to(B[k].p) < B[k].r*1.24:
					B[k].id = e.index
					B[k].h = 1.0
					press(k,true)
					return
			if m.world.touch_world(e.position/size):
				return
			if stick_id < 0 and e.position.x < size.x*.46 and e.position.y > size.y*.26:
				stick_id = e.index
				so = e.position
				sp = so
				sv = Vector2.ZERO
			else:
				wipers[e.index] = e.position
		else:
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,false)
			wipers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				sv = Vector2.ZERO
			for k in B:
				if B[k].id == e.index:
					B[k].id = -1
					press(k,false)
	elif e is InputEventScreenDrag:
		if m.qte_ui and m.qte_ui.live:
			m.qte_ui.drag(e.position,e.relative)
		if e.index == stick_id:
			sp = e.position
			var R: float = 92.0*G.cfg.scale
			var d := sp-so
			if d.length() > R*1.35:
				so = sp-d.normalized()*R*1.35
			sv = ((sp-so)/R).limit_length(1.0)
		else:
			m.lens.wipe(e.position/size,7.5)
	elif m.playing and not m.busy and not m.paused:
		if e.is_action_pressed("use"):
			m.world.use_near()
		elif e.is_action_pressed("menu"):
			news = false
			m.open_menu()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_APPLICATION_PAUSED:
		release_all()
const DASH_CD := .42
var sdir := 0
var dn_ := false
func _process(dt: float) -> void:
	var rdt := dt/maxf(.05,Engine.time_scale)
	a = move_toward(a,1.0 if active() else 0.0,rdt*4.5)
	var want_dn: bool = stick_id >= 0 and sv.y > .68 and sv.y > absf(sv.x)*1.15
	if want_dn:
		Input.action_press("down",clampf(sv.y,.7,1.0))
	elif dn_:
		Input.action_release("down")
	dn_ = want_dn
	if stick_id >= 0 or sdir != 0:
		var x := sv.x if absf(sv.x) > .20 else 0.0
		var nd := int(signf(x))
		if nd != sdir and sdir != 0:
			Input.action_release("left" if sdir < 0 else "right")
		if nd != 0:
			Input.action_press("left" if nd < 0 else "right", clampf(absf(x)*1.35,.3,1.0))
		sdir = nd
	if not active() and (stick_id >= 0 or B.jump.id >= 0):
		release_all()
	stick_a = lerpf(stick_a,1.0 if stick_id >= 0 else 0.0,1.0-exp(-rdt*10))
	hp_flash = maxf(0,hp_flash-rdt*1.6)
	hp_show = lerpf(hp_show,G.d.hp,1.0-exp(-rdt*8))
	light_flash = maxf(0,light_flash-rdt*2.2)
	fl_t = maxf(0,fl_t-rdt*2.0)
	for k in B:
		B[k].h = lerpf(B[k].h,1.0 if B[k].id >= 0 else 0.0,1.0-exp(-rdt*14))
		B[k].v = move_toward(B[k].v,1.0 if vis(k) else 0.0,rdt*6.0)
	idle_t = 0.0 if stick_id >= 0 or B.jump.id >= 0 or B.flare.id >= 0 or B.dash.id >= 0 or B.strike.id >= 0 else idle_t+rdt
	soft = 1.0 if idle_t < 3.0 else move_toward(soft,.82,rdt*.8)
	if m.playing and G.qstep("main") != qlast:
		qlast = G.qstep("main")
		quest_t = 5.0
	area_t = maxf(0,area_t-rdt)
	area_l.modulate.a = smoothstep(0,1,minf(area_t,1.0))*smoothstep(0,1,minf(4.0-area_t,1.0)) *(1.0-m.dlg.a if m.dlg else 1.0) if area_t > 0 else 0.0
	if tq.size() > 0 and toasts.size() < 2:
		var q = tq.pop_front()
		toasts.append({"k":q[0],"t":q[1],"s":q[2],"u":0.0})
		Snd.play("jingle_item" if q[0]=="item" else ("ui_skill" if q[0]=="shard" else "page"),-9 if q[0]=="item" else -5)
	for i in range(toasts.size()-1,-1,-1):
		toasts[i].u += rdt
		if toasts[i].u > 4.6:
			toasts.remove_at(i)
	bossv = move_toward(bossv,1.0 if bosson else 0.0,rdt*1.5)
	bh = lerpf(bh,bhp,1.0-exp(-rdt*5))
	hint_t = maxf(0,hint_t-rdt)
	note_t = maxf(0,note_t-rdt)
	wvt = maxf(0,wvt-rdt)
	for i in range(pops.size()-1,-1,-1):
		pops[i][2] += rdt
		if pops[i][2] > 1.0:
			pops.remove_at(i)
	quest_t = maxf(0,quest_t-rdt*a)
	big_t = maxf(0,big_t-rdt)
	queue_redraw()
func area(n: String) -> void:
	area_l.text = n
	area_t = 4.0
	quest_t = 5.0
func hint(s: String, i: String) -> void:
	hint_s = s
	hint_i = i
	hint_t = 5.5
func big(s: String) -> void:
	big_s = s
	big_t = 2.6
	FX.buzz(80,1.0)
func pop(s: String, at: Vector2) -> void:
	pops.append([s,at,0.0])
func wave(n: int, mm: int) -> void:
	wv = n
	wvm = mm
	wvt = 2.6
	Snd.play("riser",-8,1.2)
func gaze_tip() -> void:
	gtip += 1
	if gtip <= 2 or G.d.get("unseen",0) == 0:
		hint("The moon is opening its eye. Get under the cold light.","")
	else:
		hint("Hide.","")
func notes(n: int, mm: int) -> void:
	note_n = n
	note_m = mm
	note_t = 6.0
func boss(on: bool) -> void:
	bosson = on
	bhp = 3
	bh = 3
func boss_hp(h: int) -> void:
	bhp = h
func flash_light() -> void:
	light_flash = 1.0
func flare_used() -> void:
	fl_t = 1.0
func saved() -> void:
	tq.append(["save","The shrine remembers you","Saved"])
	await get_tree().create_timer(.4).timeout
## Thin feathered ring: a 2 px core with two faint, wider passes around it.
func ring(p: Vector2, r: float, c: Color, al: float, from := 0.0, sweep := TAU) -> void:
	var g: float = G.cfg.scale
	for q in [[9.0,.07],[5.0,.16],[2.0,1.0]]:
		draw_arc(p,r,from,from+sweep,72,Color(c.r,c.g,c.b,al*q[1]),q[0]*g,true)
func glyph(k: String, p: Vector2, r: float, c: Color, al: float, w: float) -> void:
	UI.icon(self,k,p+Vector2(0,2),r,Color(.01,.01,.03,al*.35),w+1.6)
	UI.icon(self,k,p,r,Color(c.r,c.g,c.b,al),w)
func _draw() -> void:
	var L := sf.x
	var T := sf.y
	if a > .01:
		# health: phases of a red moon
		var n := G.max_hp()
		for i in n:
			var o := Vector2(L+30+i*46,T+34)
			var full: bool = i < G.d.hp
			var c := Color(.90,.16,.15,a) if full else Color(.5,.52,.62,a*.35)
			var pul := 1.0+(.10*sin(FX.t*7.0) if G.d.hp <= 1 and full else 0.0)+(hp_flash*.35 if i == G.d.hp else 0.0)
			draw_circle(o,18.5,Color(0,0,0,a*.35),true,-1,true)
			if full:
				draw_circle(o,14*pul,c,true,-1,true)
				draw_circle(o+Vector2(4.5,-3.5),10.5*pul,Color(1,.42,.34,a*.35),true,-1,true)
			draw_arc(o,17*pul,0,TAU,30,Color(c.r,c.g,c.b,a*.7),1.4,true)
			if i == G.d.hp and hp_flash > 0:
				draw_circle(o,14+(1-hp_flash)*26,Color(1,.2,.15,hp_flash*.6),false,2.5,true)
		if G.flag("flare"):
			var w := n*46.0-18
			var y := T+68.0
			draw_line(Vector2(L+16,y),Vector2(L+16+w,y),Color(0,0,0,a*.5),7,true)
			var li: float = m.world.pl.light if m.world and m.world.pl else 1.0
			var ac := UI.AMB.lerp(Color(1,.2,.15),light_flash)
			draw_line(Vector2(L+16,y),Vector2(L+16+w*li,y),Color(ac.r,ac.g,ac.b,a),3.4+light_flash*3,true)
			draw_circle(Vector2(L+16+w*li,y),4.5+fl_t*6,Color(1,.85,.6,a),true,-1,true)
		# quest line
		if quest_t > 0:
			var qa := a*minf(1,quest_t)
			var st: int = G.qstep("main")
			var qh := UI.fb.get_multiline_string_size(G.QUESTS.main.s[st],0,540,30,3)
			# a soft pool of darkness behind the words, not a box
			for e in 2:
				draw_texture_rect(FX.tex("dot"),Rect2(L-190,T+6,qh.x+420,qh.y+210),false,Color(.006,.008,.018,.92*qa))
			draw_line(Vector2(L+4,T+94),Vector2(L+4,T+136+qh.y),Color(.92,.26,.22,qa),3.0,true)
			UI.txt(self,UI.fi,Vector2(L+22,T+118),G.QUESTS.main.n,34,Color(.96,.40,.36,qa))
			draw_multiline_string(UI.fb,Vector2(L+22,T+154),G.QUESTS.main.s[st],0,540,30,3,Color(.95,.95,.99,qa))
		# stick
		var g: float = G.cfg.scale
		var bc := so if stick_id >= 0 else Vector2(sf.x+190*g,size.y-sf.w-170*g)
		var R: float = 92*g
		var ca := a*soft
		var CR := Color(1,.95,.86)
		draw_circle(bc,R,Color(.012,.014,.032,ca*.40),true,-1,true)
		ring(bc,R,CR,ca*lerpf(.80,.98,stick_a))
		var ds := {"left":Vector2(-1,0),"right":Vector2(1,0),"down":Vector2(0,1)}
		for k in ds:
			glyph(k,bc+ds[k]*R*.72,(15 if k != "down" else 12)*g,CR,ca*(.92 if k != "down" else .60),2.4)
		var kn := bc+sv*R*.62
		var ta := ca*lerpf(.72,.95,stick_a)
		draw_circle(kn,38*g,Color(.80,.12,.13,ta),true,-1,true)
		for q in [[26.0,.10],[18.0,.12],[10.0,.14]]:
			draw_circle(kn-Vector2(7,9)*g,q[0]*g,Color(1,.62,.55,ta*q[1]),true,-1,true)
		ring(kn,38*g,Color(1,.86,.82),ta*.8)
	for k in B:
		var q = B[k]
		var v: float = q.v*a if k != "menu" else a
		if v <= .01:
			continue
		var r: float = q.r*(1.0-.10*q.h)*(.7+.3*q.v)
		var p: Vector2 = q.p
		var cc := UI.SIL
		if k == "use":
			cc = Color(1,.80,.58)
			r *= 1.0+.045*sin(FX.t*5.0)
		elif k in ["flare","strike"]:
			cc = Color(1,.80,.42)
		elif k == "dash":
			cc = Color(.76,.88,1)
		var g: float = G.cfg.scale
		var va: float = v*soft
		var ra := va*lerpf(.82,1.0,q.h)
		draw_circle(p,r,Color(.012,.014,.032,va*.46).lerp(Color(.62,.07,.09,va*.62),q.h),true,-1,true)
		var fill := 1.0
		if k == "flare":
			fill = clampf(m.world.pl.light,0,1)
		elif k == "dash":
			fill = clampf(1.0-m.world.pl.dash_cd/DASH_CD,0,1)
		ring(p,r,cc,ra if fill >= .999 else ra*.45)
		if fill < .999:
			ring(p,r,cc,minf(1.0,ra*1.35),-PI/2,TAU*fill)
		if q.h > .03:
			ring(p,r*(1.0+.35*(1.0-q.h)),Color(1,.45,.40),va*q.h*.5)
		var rdy: bool = k != "dash" or (m.world.pl.can_dash and m.world.pl.dash_cd <= 0)
		glyph(q.act,p,r*(.72 if k != "menu" else .62),cc,va*(.96 if rdy else .34)*(1.0+.35*q.h),3.2*g)
		if k == "menu":
			UI.txtc(self,UI.fi,p+Vector2(0,r+32),"Menu",30,Color(1,.95,.86,va*.70),6)
			if news:
				draw_circle(p+Vector2(r*.72,-r*.72),7,Color(.95,.20,.17,va*(.70+.25*sin(FX.t*3.0))),true,-1,true)
		if k == "use" and not m.world.near.is_empty():
			var tx: String = m.world.near.l
			# the word hangs over the thing it belongs to, under a small lit diamond
			var o: Vector2 = m.world.to_uv(m.world.near.p+Vector2(0,-208))*size
			var hw: float = UI.fi.get_string_size(tx,0,-1,44).x/2
			o = o.clamp(Vector2(hw+20,150),size-Vector2(hw+20,220))
			var bob := sin(FX.t*2.4)*4.0
			UI.txtc(self,UI.fi,o,tx,44,Color(1,.93,.84,v),12)
			for z in [[13.0,.25],[7.0,1.0]]:
				draw_colored_polygon(PackedVector2Array([o+Vector2(0,20+bob),o+Vector2(z[0],32+bob),o+Vector2(0,44+bob),o+Vector2(-z[0],32+bob)]),Color(1,.80,.52,v*z[1]))
	if area_t > 0:
		UI.orn(self,Vector2(size.x/2,size.y*.27+122),230*area_l.modulate.a,Color(.9,.3,.28,area_l.modulate.a))
	var ty := T+14.0
	for i in toasts.size():
		var q = toasts[i]
		var u: float = smoothstep(0,.35,q.u)*smoothstep(4.6,4.1,q.u)
		var inm: bool = q.s in G.ITEMS
		var ic: String = q.s if inm else {"quest":"letter","shard":"brooch","save":"lantern","item":"lantern"}.get(q.k,"use")
		var sub: String = "" if inm else q.s
		var cw := minf(size.x*.44,760.0)
		var sw := UI.fb.get_multiline_string_size(sub,0,cw,28,2) if sub != "" else Vector2.ZERO
		var w := maxf(UI.fi.get_string_size(q.t,0,-1,40).x,sw.x)+142.0
		var h := 88.0+(sw.y-4.0 if sub != "" else 0.0)
		var o := Vector2(size.x/2-w/2,ty-(1.0-u)*34)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(.022,.016,.034,.90*u)
		sb.set_corner_radius_all(16)
		sb.set_border_width_all(1)
		sb.border_color = Color(.90,.55,.52,.45*u)
		sb.shadow_color = Color(0,0,0,.35*u)
		sb.shadow_size = 14
		draw_style_box(sb,Rect2(o,Vector2(w,h)))
		UI.corners(self,Rect2(o+Vector2(8,8),Vector2(w-16,h-16)),Color(1,.45,.4,.6*u),16)
		draw_circle(o+Vector2(58,h/2),32,Color(.42,.04,.05,.65*u),true,-1,true)
		draw_arc(o+Vector2(58,h/2),32,0,TAU,40,Color(1,.7,.65,.7*u),1.4,true)
		UI.icon(self,ic,o+Vector2(58,h/2),25,Color(1,.95,.94,u))
		draw_string(UI.fi,o+Vector2(110,57 if sub == "" else 49),q.t,0,w-124,40,Color(1,.93,.90,u))
		if sub != "":
			draw_multiline_string(UI.fb,o+Vector2(110,84),sub,0,cw,28,2,Color(.80,.80,.88,u))
		ty += (h+12.0)*u
	var clear_: float = 1.0-(m.dlg.a if m.dlg else 0.0)
	if hint_t > 0 and clear_ > .02:
		var u := minf(1,hint_t)*smoothstep(5.5,5.2,hint_t)*clear_
		var w := UI.fi.get_string_size(hint_s,0,-1,42).x
		var o := Vector2(size.x/2-w/2,size.y*.73)
		draw_line(o+Vector2(-20,22),o+Vector2(w+20,22),Color(.95,.3,.27,.5*u),1.4,true)
		UI.txt(self,UI.fi,o,hint_s,42,Color(1,.94,.91,u),12)
		if hint_i != "":
			UI.icon(self,hint_i,o+Vector2(-50,-13),30,Color(1,.55,.48,u),3)
	if note_t > 0 and note_m > 0 and clear_ > .5:
		for i in note_m:
			var o := Vector2(size.x/2+(i-(note_m-1)/2.0)*62,maxf(size.y*.27+176.0 if area_t > 0 else size.y*.16,ty+34))
			var u := minf(1,note_t)
			draw_circle(o,20,Color(.01,.01,.03,u*.55),true,-1,true)
			draw_arc(o,19,0,TAU,30,Color(.8,.86,1,u*.8),1.8,true)
			if i < note_n:
				draw_circle(o,12,Color(.65,.80,1,u),true,-1,true)
	for q in pops:
		var u: float = q[2]
		var pt: Vector2 = m.world.to_uv(q[1])*size if m.world else Vector2.ZERO
		UI.txtc(self,UI.fi,pt+Vector2(0,-46*u),q[0],50,Color(1,.90,.70,minf(1,(1.0-u)*2.4)),12)
	if m.world and m.world.fight != null and wvm > 0:
		for i in wvm:
			var o := Vector2(size.x/2+(i-(wvm-1)/2.0)*46,T+40)
			World.draw_moon(self,o,13,4 if i < wv else 0,Color(.95,.20,.16,a))
	if m.world and m.world.gaze and m.world.gaze.ph > 0 and a > .1:
		var gz: Hunt.Gaze = m.world.gaze
		if not gz.covered():
			var cv: Array = gz.near(m.world.pl.position.x)
			if not cv.is_empty():
				var dr := signf(cv[1]-m.world.pl.position.x)
				var o := Vector2(size.x*(.5+.32*dr),size.y*.40)
				var bl := .6+.4*sin(FX.t*9.0)
				draw_circle(o,62,Color(.01,.02,.06,.6*a),true,-1,true)
				UI.icon(self,"right" if dr > 0 else "left",o,44,Color(.60,.78,1.0,a*bl),6)
				UI.txtc(self,UI.fi,o+Vector2(0,104),"to "+str(cv[0]),40,Color(.78,.88,1.0,a),12)
		else:
			UI.txtc(self,UI.fi,Vector2(size.x/2,size.y*.30),"Stay in the shade",46,Color(.75,.86,1.0,a*.95),12)
	if bossv > 0:
		var w := size.x*.36
		var o := Vector2(size.x/2-w/2,size.y-sf.w-40)
		UI.txtc(self,UI.fi,Vector2(size.x/2,o.y-20),"Le Veilleur, Keeper of the Lake",44,Color(1,.9,.88,bossv),12)
		draw_line(o,o+Vector2(w,0),Color(0,0,0,bossv*.6),10,true)
		draw_line(o,o+Vector2(w*bh/3.0,0),Color(.85,.12,.12,bossv),6,true)
		for i in 4:
			draw_circle(o+Vector2(w*i/3.0,0),5,Color(.9,.9,.96,bossv),true,-1,true)
	if big_t > 0:
		# quiet, small and pale: the danger is in the picture, not in the lettering
		var u := smoothstep(0,.9,big_t)*smoothstep(0,.35,2.6-big_t)
		var tr := 3.0+(2.6-big_t)*2.2
		var w := 0.0
		for ch in big_s:
			w += UI.fi.get_string_size(ch,0,-1,64).x+tr
		var x := size.x/2-w/2
		for ch in big_s:
			draw_string_outline(UI.fi,Vector2(x,size.y*.30),ch,0,-1,64,14,Color(.004,.005,.012,u*.55))
			draw_string(UI.fi,Vector2(x,size.y*.30),ch,0,-1,64,Color(.93,.93,.98,u))
			x += UI.fi.get_string_size(ch,0,-1,64).x+tr
