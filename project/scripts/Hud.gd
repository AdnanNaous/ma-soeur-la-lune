class_name Hud extends Control
## Touch controls, health, light, prompts, toasts. Everything is anchored to the safe area and scales to any screen.
var m: Node
var a := 0.0
var shown := false
var sf := Vector4(0,0,0,0)     # safe margins l,t,r,b
var stick_id := -1
var stick_t := 0.0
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
var glast := ""
var gt_ := 0.0
var rest_ := 0.0
var idle_t := 0.0
var soft := 1.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in [["jump","jump",92],["strike","strike",88],["flare","flare",74],["dash","dash",74],["use","use",70],["menu","menu",44]]:
		B[q[0]] = {"p":Vector2.ZERO,"r":float(q[2]),"id":-1,"h":0.0,"v":0.0,"act":q[1],"u":9.0}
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
	return shown and not m.busy and m.playing and not m.paused and not (m.qte_ui and m.qte_ui.live)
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
		"strike":
			return m.world.zone != "attic" or G.flag("lan")
	return true
func press(k: String, on: bool) -> void:
	var q = B[k]
	if on:
		q.u = 0.0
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
	up_ = false
	for x in ["left","right","down","up"]:
		Input.action_release(x)
func nearest(p: Vector2) -> String:
	## the thumb does not have to be exact: the closest button within reach takes the touch
	var b := ""
	var bd := 1.0
	for k in B:
		if vis(k) and B[k].id < 0:
			var d: float = p.distance_to(B[k].p)/(B[k].r*(1.62 if k != "menu" else 1.9))
			if d < bd:
				bd = d
				b = k
	return b
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		idle_t = 0.0
		soft = 1.0
	if e is InputEventScreenTouch:
		if e.pressed:
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,true,e.index)
				return
			m.lens.wipe(e.position/size,6.0)
			if not active():
				return
			for k in B:
				if vis(k) and B[k].id < 0 and k == nearest(e.position):
					B[k].id = e.index
					B[k].h = 1.0
					press(k,true)
					return
			var left: bool = stick_id < 0 and e.position.x < size.x*.46 and e.position.y > size.y*.26
			if not left and m.world.touch_world(e.position/size):
				return
			if left:
				stick_t = FX.t       # the thumb walks; only a short tap here means the thing under it
				stick_id = e.index
				so = e.position
				sp = so
				sv = Vector2.ZERO
			else:
				wipers[e.index] = e.position
		else:
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,false,e.index)
			wipers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				sv = Vector2.ZERO
				if FX.t-stick_t < .22 and e.position.distance_to(so) < 26.0 and active():
					m.world.touch_world(e.position/size)
			for k in B:
				if B[k].id == e.index:
					B[k].id = -1
					press(k,false)
	elif e is InputEventScreenDrag:
		if m.qte_ui and m.qte_ui.live:
			m.qte_ui.drag(e.position,e.relative,e.index)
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
var up_ := false
func _process(dt: float) -> void:
	var rdt := dt/maxf(.05,Engine.time_scale)
	a = move_toward(a,1.0 if active() else 0.0,rdt*4.5)
	var want_dn: bool = stick_id >= 0 and sv.y > .68 and sv.y > absf(sv.x)*1.15
	if want_dn:
		Input.action_press("down",clampf(sv.y,.7,1.0))
	elif dn_:
		Input.action_release("down")
	dn_ = want_dn
	var want_up: bool = stick_id >= 0 and sv.y < -.62
	if want_up != up_:
		if want_up:
			Input.action_press("up")
		else:
			Input.action_release("up")
		up_ = want_up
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
		B[k].h = lerpf(B[k].h,1.0 if B[k].id >= 0 else 0.0,1.0-exp(-rdt*(26.0 if B[k].id >= 0 else 5.0)))
		B[k].u += rdt
		B[k].v = move_toward(B[k].v,1.0 if vis(k) else 0.0,rdt*6.0)
	idle_t = 0.0 if stick_id >= 0 or B.jump.id >= 0 or B.flare.id >= 0 or B.dash.id >= 0 or B.strike.id >= 0 else idle_t+rdt
	soft = 1.0 if idle_t < 3.0 else move_toward(soft,.82,rdt*.8)
	# the goal shows itself when it changes, and again when the hands have been still for a while
	gt_ += rdt
	if m.playing and gt_ > .2:
		gt_ = 0.0
		var g := G.goal()
		if g != glast:
			glast = g
			quest_t = 6.0
		rest_ = rest_+.2 if active() and m.world.pl.st == "move" and absf(m.world.pl.velocity.x) < 8.0 and m.world.fight == null else 0.0
		if rest_ > 6.0:
			quest_t = minf(1.6,quest_t+.45)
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
	for i in range(says.size()-1,-1,-1):
		says[i].t += rdt
		if says[i].t > says[i].l:
			says.remove_at(i)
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
	hint_s = Desk.words(s)
	hint_i = i if hint_s == s else ""   # the sentence names the key itself
	hint_t = 5.5
func big(s: String) -> void:
	big_s = s
	big_t = 2.6
	FX.buzz(80,1.0)
var says: Array = []
func say(s: String, at: Vector2, life := 4.2, c := Color(.86,.91,1.0)) -> void:
	## a voice without a mouth: the words hang in the air where it came from
	says.append({"s":s,"p":at,"t":0.0,"l":life,"c":c})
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
var bmax := 3
func boss(on: bool, n := 3) -> void:
	bosson = on
	if on:
		bmax = n
		bhp = n
		bh = n
func boss_hp(h: int) -> void:
	bhp = h
func flash_light() -> void:
	light_flash = 1.0
func flare_used() -> void:
	fl_t = 1.0
func saved() -> void:
	tq.append(["save","The shrine remembers you","Saved"])
	await get_tree().create_timer(.4).timeout
func _draw() -> void:
	if m.world == null or not is_instance_valid(m.world) or m.world.pl == null:
		return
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
			UI.dot(self,o,34,Color(.004,.006,.016,a*.55))
			if full:
				UI.dot(self,o,34*pul,Color(.95,.16,.12,a*.50))
				UI.icon(self,"full",o,15.5*pul,Color(1.0,.36,.30,a))
			else:
				UI.icon(self,"full",o,15.5,Color(.55,.60,.80,a*.20))
			if i == G.d.hp and hp_flash > 0:
				UI.dot(self,o,30+(1-hp_flash)*70,Color(1,.2,.15,hp_flash*.8))
		if G.flag("flare"):
			var w := n*46.0-18
			var y := T+68.0
			var li: float = m.world.pl.light if m.world and m.world.pl else 1.0
			var ac := Color(1,.80,.58).lerp(Color(1,.2,.15),light_flash)
			UI.ray(self,Vector2(L+10,y),Vector2(L+22+w,y),9,Color(.004,.006,.016,a*.8))
			UI.ray(self,Vector2(L+16,y),Vector2(L+16+w*li,y),4.5+light_flash*4,Color(ac.r,ac.g,ac.b,a))
			UI.dot(self,Vector2(L+16+w*li,y),9+fl_t*16,Color(1,.90,.74,a*.9))
		# quest line
		if quest_t > 0:
			var qa := a*minf(1,quest_t)
			var st: int = G.qstep("main")
			var qh := UI.fb.get_multiline_string_size(G.goal(),0,540,30,3)
			# a soft pool of darkness behind the words, not a box
			for e in 2:
				draw_texture_rect(FX.tex("dot"),Rect2(L-190,T+6,qh.x+420,qh.y+210),false,Color(.006,.008,.018,.92*qa))
			UI.txt(self,UI.fi,Vector2(L+22,T+118),G.QUESTS.main.n,34,Color(.66,.80,1.0,qa))
			draw_multiline_string(UI.fb,Vector2(L+22,T+154),G.goal(),0,540,30,3,Color(.95,.95,.99,qa))
		# stick
		var g: float = G.cfg.scale
		var bc := so if stick_id >= 0 else Vector2(sf.x+190*g,size.y-sf.w-170*g)
		var R: float = 92*g
		var ca := a*soft*Desk.hands   # keys and gamepads need no buttons on the glass
		UI.dot(self,bc,R*2.0,Color(.008,.012,.030,.55*ca))
		UI.dot(self,bc,R*1.55,Color(.010,.014,.034,.72*ca))
		UI.dot(self,bc,R*1.45,Color(.42,.54,.92,ca*.26*stick_a))
		var ds := {"left":Vector2(-1,0),"right":Vector2(1,0)}
		for k in ds:
			UI.icon(self,k,bc+ds[k]*R*.82,17*g,Color(.90,.93,1.0,ca*(.50+.5*maxf(0.0,sv.dot(ds[k])))))
		if sv.y > .3:
			UI.icon(self,"down",bc+Vector2(0,R*.86),16*g,Color(.90,.93,1.0,ca*sv.y))
		var kn := bc+sv*R*.62
		UI.dot(self,kn,lerpf(56.0,92.0,stick_a)*g,Color(.70,.80,1.0,ca*lerpf(.20,.62,stick_a)))
		UI.dot(self,kn,lerpf(30.0,40.0,stick_a)*g,Color(1,1,1,ca*lerpf(.42,.95,stick_a)))
	for k in B:
		var q = B[k]
		var v: float = q.v*a if k != "menu" else a
		if v <= .01:
			continue
		var r: float = q.r*(1.0-.10*q.h)*(.7+.3*q.v)
		var p: Vector2 = q.p
		var cc := Color(.88,.92,1.0)
		var va: float = v*soft*Desk.hands
		var fill := 1.0
		if k == "flare":
			fill = clampf(m.world.pl.light,0,1)
		elif k == "dash":
			fill = clampf(1.0-m.world.pl.dash_cd/DASH_CD,0,1)
			if not m.world.pl.can_dash:
				fill = minf(fill,.35)
		elif k == "use":
			r *= 1.0+.03*sin(FX.t*2.6)
		UI.aura_c(self,p,r,Color(.72,.82,1.0),va,q.h)
		# one slow ring of mist leaves the finger and is gone
		if q.u < .7:
			var uu: float = q.u/.7
			UI.dot(self,p,r*(1.1+1.7*uu),Color(.78,.87,1.0,.42*(1.0-uu)*(1.0-uu)*va))
		var ir = r*(.60 if k != "menu" else .66)*(1.0+.10*q.h)
		var ia: float = va*lerpf(.80 if k != "use" else .92,1.0,q.h)
		UI.icon(self,q.act,p,ir,Color(cc.r,cc.g,cc.b,ia*lerpf(.42,1.0,fill)))
		if q.h > .02:
			UI.icon(self,q.act,p,ir*1.04,Color(1,1,1,q.h*va*.8))
		if fill < .995 and fill > .02:
			# a power that comes back fills with light from below
			var zq = ir/.617
			var tx_ := FX.tex("ic_"+str(q.act))
			var ts := tx_.get_size()
			var hh := .20+.60*(1.0-fill)
			draw_texture_rect_region(tx_,Rect2(p+Vector2(-zq,-zq+2.0*zq*hh),Vector2(2.0*zq,2.0*zq*(1.0-hh))),Rect2(0,ts.y*hh,ts.x,ts.y*(1.0-hh)),Color(cc.r,cc.g,cc.b,va*.5))
		if k == "menu" and news:
			UI.dot(self,p+Vector2(r*.66,-r*.60),16,Color(1.0,.42,.36,va*(.75+.25*sin(FX.t*3.0))))
		if k == "use" and not m.world.near.is_empty():
			var tx: String = m.world.near.l
			# the word hangs over the thing it belongs to, under a small lit diamond
			var o: Vector2 = m.world.to_uv(m.world.near.p+Vector2(0,-208))*size
			var hw: float = UI.fi.get_string_size(tx,0,-1,44).x/2
			o = o.clamp(Vector2(hw+20,150),size-Vector2(hw+20,220))
			var bob := sin(FX.t*2.4)*4.0
			UI.dot(self,o+Vector2(0,-14),hw+110,Color(.006,.009,.022,v*.62),62)
			UI.txtc(self,UI.fi,o,tx,44,Color(.94,.95,1.0,v),0)
			UI.dot(self,o+Vector2(0,34+bob),26,Color(.78,.87,1.0,v*.45*Desk.hands))
			UI.dot(self,o+Vector2(0,34+bob),10,Color(1,1,1,v*.95*Desk.hands))
			if Desk.hands < 1.0:
				Desk.cap(self,o+Vector2(0,44+bob),"use",v*(1.0-Desk.hands))
	if area_t > 0:
		pass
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
		for e in 2:
			UI.aura(self,Rect2(o,Vector2(w,h)),0.0,true,u)
		UI.aura_c(self,o+Vector2(58,h/2),30,Color(.70,.82,1.0),u,.35)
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
		UI.aura(self,Rect2(o+Vector2(-80,-46),Vector2(w+120,66)),0.0,true,u)
		UI.txt(self,UI.fi,o,hint_s,42,Color(1,.94,.91,u),12)
		if hint_i != "":
			Desk.sign_(self,hint_i,o+Vector2(-50,-13),30,Color(.76,.88,1.0,u),3)
	if note_t > 0 and note_m > 0 and clear_ > .5:
		for i in note_m:
			var o := Vector2(size.x/2+(i-(note_m-1)/2.0)*62,maxf(size.y*.27+176.0 if area_t > 0 else size.y*.16,ty+34))
			var u := minf(1,note_t)
			UI.dot(self,o,36,Color(.01,.01,.03,u*.6))
			UI.dot(self,o,26,Color(.65,.80,1,u*.22))
			if i < note_n:
				UI.dot(self,o,40,Color(.60,.76,1,u*.7))
				UI.dot(self,o,16,Color(1,1,1,u))
	for q in says:
		if m.world == null or not m.world.visible or clear_ < .3 or m.qte_ui.live:
			break
		var u: float = smoothstep(0.0,.9,q.t)*smoothstep(q.l,q.l-1.3,q.t)
		var tr: float = 1.0+q.t*.9
		var w := 0.0
		for ch in q.s:
			w += UI.fi.get_string_size(ch,0,-1,46).x+tr
		var o: Vector2 = (m.world.to_uv(q.p)*size).clamp(Vector2(w*.5+40,170),size-Vector2(w*.5+40,300))
		UI.dot(self,o-Vector2(0,14),w*.5+150,Color(.004,.006,.016,.60*u),74)
		var x := o.x-w*.5
		var k := 0
		for ch in q.s:
			# the letters do not agree about where the line is
			draw_string(UI.fi,Vector2(x,o.y-q.t*5.0+sin(q.t*1.7+k*.8)*2.6),ch,0,-1,46,Color(q.c.r,q.c.g,q.c.b,u*(.78+.22*sin(q.t*3.0+k*1.9))))
			x += UI.fi.get_string_size(ch,0,-1,46).x+tr
			k += 1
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
				UI.dot(self,o,120,Color(.01,.02,.06,.7*a))
				UI.icon(self,"right" if dr > 0 else "left",o,44,Color(.60,.78,1.0,a*bl),6)
				UI.txtc(self,UI.fi,o+Vector2(0,104),"to "+str(cv[0]),40,Color(.78,.88,1.0,a),12)
		else:
			UI.txtc(self,UI.fi,Vector2(size.x/2,size.y*.30),"Stay in the shade",46,Color(.75,.86,1.0,a*.95),12)
	if bossv > 0 and not m.qte_ui.live:
		var w := size.x*.36
		var o := Vector2(size.x/2-w/2,size.y-sf.w-40)
		UI.txtc(self,UI.fi,Vector2(size.x/2,o.y-20),"The Keeper of the Lake" if m.world == null or m.world.zlock != "black" else "Everyone the Water Took",44,Color(1,.9,.88,bossv),12)
		# each wound still to give is a small light; it goes out when it is given
		for i in bmax:
			var bo := Vector2(size.x/2+(i-(bmax-1)/2.0)*64,o.y+6)
			var bl := clampf(bh-i,0,1)
			UI.dot(self,bo,30,Color(.004,.006,.016,bossv*.7))
			UI.dot(self,bo,22,Color(.70,.80,1.0,bossv*.16))
			UI.dot(self,bo,34*bl+.1,Color(1,.24,.16,bossv*bl*.8))
			UI.dot(self,bo,11*bl+.1,Color(1,.86,.76,bossv*bl))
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
