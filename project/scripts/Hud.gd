class_name Hud extends Control
## Touch controls, health, light, goal, whispers. Nothing here has an edge: signs lie on small pieces of night (UI.Aura) and take
## moonlight when they are touched. What is not needed goes to rest. Everything keeps to the safe area of any screen.
const MOVES := ["jump","strike","dash","flare","use"]
const HOME := {"jump":Vector2(116,112),"strike":Vector2(322,104),"dash":Vector2(104,304),"flare":Vector2(280,288),"use":Vector2(462,222)}
const SIZE := {"jump":92.0,"strike":88.0,"flare":74.0,"dash":74.0,"use":74.0}
var m: Node
var a := 0.0
var shown := false
var sf := Vector4(0,0,0,0)     # safe margins l,t,r,b
var cut := Vector4.ZERO        # what camera and corners take away
var last_s := Vector2.ZERO
var look_t := 0.0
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
var idle_t := 0.0
var soft := 1.0
var au := {}                   # the night under every button
var rim: ColorRect             # what the body feels, at the edge of the eye
var hurt := 0.0
var goal_s := ""               # the goal as it was written last
var goal_u := 0.0              # how long the pen has been writing
var area_s := ""
var picks: Array = []          # things she has just picked up, one after another
var pick_t := 0.0
var bname := ""
var boss_u := 0.0
var beat := 0.0
var loss: Array = []           # lights that have just gone out
var sense := Vector4.ZERO
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in [["jump","jump",92],["strike","strike",88],["flare","flare",74],["dash","dash",74],["use","use",74],["menu","menu",44]]:
		B[q[0]] = {"p":Vector2.ZERO,"r":float(q[2]),"id":-1,"h":0.0,"v":0.0,"act":q[1],"u":9.0}
	rim = ColorRect.new()
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.show_behind_parent = true
	rim.material = FX.mat("rim")
	rim.visible = false
	add_child(rim)
	for k in B:
		au[k] = UI.Aura.new(60.0,.80 if k != "menu" else .62)
		add_child(au[k])
	G.toast.connect(on_toast)
	G.changed.connect(func():
		if G.d.hp < hp_show-.4:
			hp_flash = 1.0
			hurt = 1.0
			for i in range(int(G.d.hp),int(roundf(hp_show))):
				loss.append([i,0.0]))
	resized.connect(layout)
	layout()
func on_toast(k: String, t: String, s: String) -> void:
	if k == "item":
		picks.append([s if ResourceLoader.exists("res://tex/ic_%s.png" % s) else "feather",t])
	elif k == "quest" and t == G.QUESTS.main.n:
		pass                    # the goal line writes itself again: once is enough
	else:
		tq.append([k,t,s])
	if k in ["item","shard","quest"]:
		news = true
func layout() -> void:
	var s := size
	UI.fit = clampf(pow(s.y/1080.0,.45),1.0,1.28)
	UI.glass_(s)
	cut = UI.cutout()
	# camera holes may lie on either side: the phone can be held both ways round
	sf = Vector4(maxf(28.0,cut.x+10.0),maxf(22.0,cut.y+8.0),maxf(28.0,cut.z+10.0),maxf(22.0,cut.w+8.0))
	if last_s != s:            # folded or turned under the thumb: nothing stays pressed
		if last_s != Vector2.ZERO:
			release_all()
			rest_id = -1       # the glass is another one now: the thumb has to come down again
		last_s = s
	var c: float = G.cfg.scale
	var r := s.x-sf.z
	var b := s.y-sf.w
	# on a square screen (a phone that is folded open) the buttons stay where a thumb is, not in the corner of the table
	# reach: how far the hand holds from the corner. The whole group moves in, but never under the other thumb
	var most := maxf(0.0,(s.x-sf.x-sf.z)*.46-(462.0+70.0)*c)
	var go := Vector2(minf(300.0*c,most),190.0*c)*float(G.cfg.get("reach",0.0))
	var left: bool = G.cfg.get("lefty",false)
	B.menu.p = Vector2(r-52,sf.y+52)
	for k in MOVES:
		B[k].r = SIZE[k]*c
		var p: Vector2 = Vector2(r,b)-HOME[k]*c-go
		var o = G.cfg.get("btn",{}).get(k)
		if o is Array and o.size() == 2:
			p += Vector2(float(o[0]),float(o[1]))
		if left:           # the same hand, seen in a mirror
			p.x = sf.x+(r-p.x)
		B[k].p = inside(p,B[k].r)
	for k in au:
		var q: float = B[k].r
		var z: UI.Aura = au[k]
		z.mm = q*1.15
		z.material.set_shader_parameter("m",z.mm)
		z.hold(Rect2(B[k].p-Vector2(q,q)*.42,Vector2(q,q)*.84))
	if rim:
		rim.material.set_shader_parameter("asp",s.x/maxf(1.0,s.y))
func rest(g: float) -> Vector2:
	## where the stick waits for a thumb
	var e := float(G.cfg.get("reach",0.0))*150.0*g
	return Vector2(size.x-sf.z-190*g-e if G.cfg.get("lefty",false) else sf.x+190*g+e,size.y-sf.w-170*g-e*.8)
func walks(x: float) -> bool:
	## the half of the glass that belongs to the walking thumb
	return x > size.x*.54 if G.cfg.get("lefty",false) else x < size.x*.46
func inside(p: Vector2, r: float) -> Vector2:
	return p.clamp(Vector2(sf.x+r*.8,sf.y+r*.8),Vector2(size.x-sf.z-r*.8,size.y-sf.w-r*.8))
func shift(k: String, p: Vector2) -> void:
	## the player puts a button somewhere else (settings). It keeps a little room to its neighbours
	p = inside(p,B[k].r)
	for i in 3:
		for o in MOVES:
			if o != k:
				var d: Vector2 = p-B[o].p
				var least: float = (B[o].r+B[k].r)*.92
				if d.length() < least:
					p = inside(B[o].p+(d.normalized() if d.length() > 1.0 else Vector2.UP)*least,B[k].r)
	var now: Vector2 = B[k].p
	var cur = G.cfg.btn.get(k,[0.0,0.0])
	var dx := (p.x-now.x)*(-1.0 if G.cfg.get("lefty",false) else 1.0)
	G.cfg.btn[k] = [float(cur[0])+dx,float(cur[1])+p.y-now.y]
	layout()
func mini(ci: CanvasItem, o: Vector2, k: float, who := "") -> void:
	## all buttons, drawn somewhere else: in the settings, or while they are being moved
	var va := float(G.cfg.get("btn_a",1.0))
	for q in MOVES:
		var p: Vector2 = o+B[q].p*k
		var r: float = B[q].r*k
		UI.aura_c(ci,p,r,Color(.72,.82,1.0),1.0,.7 if q == who else 0.0)
		UI.icon(ci,B[q].act,p,r*.60,Color(.90,.94,1.0,1.0 if q == who else lerpf(.35,.9,va)))
	var sc: float = G.cfg.scale
	var bc := o+rest(sc)*k
	UI.dot(ci,bc,150.0*sc*k,Color(.008,.012,.030,.6))
	for d in [[-1.0,"left"],[1.0,"right"]]:
		UI.icon(ci,d[1],bc+Vector2(d[0]*76.0*sc*k,0),17.0*sc*k,Color(.90,.93,1.0,.55*va))
	UI.dot(ci,bc,34.0*sc*k,Color(1,1,1,.45*va))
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
		# A short touch can begin and end between two physics ticks. Preserve the
		# jump request itself independently of the held action (for jump height).
		if k == "jump" and is_instance_valid(m.world) and is_instance_valid(m.world.pl):
			m.world.pl.request_jump()
		Input.action_press(q.act)
		FX.buzz(8,.22)
	else:
		Input.action_release(q.act)
var rest_id := -1
var rest_so := Vector2.ZERO
var rest_sp := Vector2.ZERO
func buttons_held() -> bool:
	for k in B:
		if B[k].id >= 0:
			return true
	return false
func release_button_finger(index: int) -> void:
	for k in B:
		if B[k].id == index:
			B[k].id = -1
			press(k,false)
func release_all() -> void:
	for k in B:
		if B[k].id >= 0:
			B[k].id = -1
			if k in ["jump","strike","flare","dash"]:
				Input.action_release(k)
	if stick_id >= 0:      # the thumb still lies on the glass: it gets the stick back when the scene is over
		rest_id = stick_id
		rest_so = so
		rest_sp = sp
	stick_id = -1
	sv = Vector2.ZERO
	sdir = 0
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
func goal_back() -> void:
	## a tap on the lights in the corner: what was I going to do?
	if quest_t < .6:
		goal_u = 0.0
		Snd.play("page",-14)
	quest_t = 7.0
func _input(e: InputEvent) -> void:
	UI.sense(e)
	Liquid.feel(e)
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		idle_t = 0.0
		soft = 1.0
	if e is InputEventScreenTouch and e.index == rest_id:
		rest_id = -1
	elif e is InputEventScreenDrag and e.index == rest_id:
		rest_sp = e.position
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			# Android may reuse a touch index without a matching release.
			# Retire its old owner before assigning the index to a new button.
			release_button_finger(e.index)
			wipers.erase(e.index)
			if stick_id == e.index:
				stick_id = -1
				sv = Vector2.ZERO
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,true,e.index)
				return
			m.lens.wipe(e.position/size,6.0)
			if not active():
				if not m.playing and m.tscreen and is_instance_valid(m.tscreen):
					Liquid.dip(e.position,.42,430.0)      # the title is water as well
				return
			for k in B:
				if vis(k) and B[k].id < 0 and k == nearest(e.position):
					Liquid.dip(e.position,.16,210.0)
					B[k].id = e.index
					B[k].h = 1.0
					press(k,true)
					return
			var left: bool = stick_id < 0 and walks(e.position.x) and e.position.y > size.y*.26
			if not left and m.world.touch_world(e.position/size):
				return
			if Rect2(0,0,sf.x+420.0,sf.y+150.0).has_point(e.position):
				goal_back()
				return
			if left:
				stick_t = FX.t       # the thumb walks; only a short tap here means the thing under it
				Liquid.dip(e.position,.13,190.0)
				stick_id = e.index
				so = e.position
				sp = so
				sv = Vector2.ZERO
			else:
				wipers[e.index] = e.position
				Liquid.dip(e.position,.32,330.0)
		else:
			if m.qte_ui and m.qte_ui.live:
				m.qte_ui.touch(e.position,false,e.index)
			wipers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				sv = Vector2.ZERO
				if FX.t-stick_t < .22 and e.position.distance_to(so) < 26.0 and active():
					m.world.touch_world(e.position/size)
			release_button_finger(e.index)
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
		rest_id = -1
const DASH_CD := .42
var sdir := 0
var dn_ := false
var up_ := false
func _process(dt: float) -> void:
	var rdt := dt/maxf(.05,Engine.time_scale)
	look_t += rdt
	if look_t > .4:
		look_t = 0.0
		if UI.cutout().distance_to(cut) > 1.0:
			layout()
			for q in [m.menu,m.tscreen]:
				if q != null and is_instance_valid(q):
					q.lay()
			m.dlg.layout()
			if m.skip_btn:
				m.skip_btn.position = Vector2(size.x-sf.z-20.0-m.skip_btn.size.x,sf.y+8)
	a = move_toward(a,1.0 if active() else 0.0,rdt*4.5)
	# Clear *any* synthetic controls when play is suspended, not merely
	# the walking thumb or jump finger. Clearing before processing the stick
	# prevents an old held direction from being re-injected during a scene.
	var controls_live: bool = active() and is_instance_valid(m.world) and is_instance_valid(m.world.pl) and m.world.pl.ctl
	if not controls_live and (stick_id >= 0 or buttons_held()):
		release_all()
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
	if rest_id >= 0 and stick_id < 0 and active() and m.world.pl.ctl:
		stick_id = rest_id
		rest_id = -1
		so = rest_so
		sp = rest_sp
		sv = ((sp-so)/(92.0*G.cfg.scale)).limit_length(1.0)
		stick_t = -9.0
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
	if m.playing and active():
		var gs := G.goal()
		if gs != goal_s:      # something else matters now: it is written down once, and rests
			goal_s = gs
			goal_u = 0.0
			quest_t = 7.5
	if quest_t > 0:
		goal_u += rdt*a
	if area_s != "":
		area_t += rdt
		if area_t > 4.6:
			area_s = ""
	# one thing at a time: first what she holds in her hand, then what she thinks about it
	if not picks.is_empty() and (m.dlg == null or not m.dlg.live) and not (m.qte_ui and m.qte_ui.live):
		if pick_t == 0.0:
			Snd.play("jingle_item",-9)
			FX.buzz(30,.35)
		pick_t += rdt
		if pick_t > PICK:
			pick_t = 0.0
			picks.pop_front()
			news = true
			B.menu.h = 1.0
			au.menu.touch(B.menu.p)
	if tq.size() > 0 and toasts.size() < 2 and picks.is_empty() and clear() > .5:
		var q = tq.pop_front()
		toasts.append({"k":q[0],"t":q[1],"s":q[2],"u":0.0})
		Snd.play("ui_skill" if q[0]=="shard" else "page",-6)
	for i in range(toasts.size()-1,-1,-1):
		toasts[i].u += rdt
		if toasts[i].u > (5.4 if toasts[i].s.length() > 40 else 4.4):
			toasts.remove_at(i)
	boss_u += rdt
	hurt = maxf(0.0,hurt-rdt*1.15)
	var low: float = 1.0 if G.d.hp <= 1 else (.42 if G.d.hp == 2 else 0.0)
	beat = fposmod(beat+rdt*(1.25 if G.d.hp <= 1 else .72),1.0)
	feel(rdt)
	for i in range(loss.size()-1,-1,-1):
		loss[i][1] += rdt*.9
		if loss[i][1] > 1.0:
			loss.remove_at(i)
	weak = lerpf(weak,low if m.playing and m.world and m.world.visible else 0.0,1.0-exp(-rdt*1.6))
	var wk: float = weak*a*(.62+.38*thump())
	rim.visible = a > .01 and (hurt > .01 or wk > .01 or sense.x+sense.y > .01)
	if rim.visible:
		rim.material.set_shader_parameter("hurt",hurt*hurt*(3.0-2.0*hurt)*a)
		rim.material.set_shader_parameter("weak",wk)
		rim.material.set_shader_parameter("sense",sense)
	for k in B:
		var q = B[k]
		var z: UI.Aura = au[k]
		var va: float = (q.v if k != "menu" else 1.0)*a*lerpf(.80,1.0,soft)
		z.visible = va > .01
		if z.visible:
			z.k = va*lerpf(.45,1.0,float(G.cfg.get("btn_a",1.0)))
			z.step(rdt,maxf(q.h,(.10+.06*sin(FX.t*2.6)) if k == "use" else 0.0))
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
const PICK := 2.9
var weak := 0.0
func clear() -> float:
	return 1.0-(m.dlg.a if m.dlg else 0.0)
func thump() -> float:
	## the two beats of a heart, 0..1
	return maxf(exp(-pow((beat-.10)/.055,2.0)),.72*exp(-pow((beat-.32)/.075,2.0)))
func feel(dt: float) -> void:
	## whoever is about to strike is a light: cold and far while it only follows, warm and near when the blow is on its way
	var to := Vector4(0,0,sense.z,sense.w)
	if m.world and m.world.visible and active():
		for e in m.world.enemies:
			if not is_instance_valid(e) or not e.alive or not e.visible or e.st in ["idle","stun","dead"]:
				continue
			var uv: Vector2 = m.world.to_uv(e.position+Vector2(0,-120))
			if uv.x > .03 and uv.x < .97 or absf(uv.y-.5) > .8:
				continue
			var d := absf(e.position.x-m.world.pl.position.x)
			var k := clampf(1.3-d/1500.0,0.0,1.0)*(.55+.18*sin(FX.t*2.2))
			var hot := 0.0
			if e.st == "attack":
				k = 1.0
				hot = 1.0
			if uv.x < .5:
				to.x = maxf(to.x,k)
			else:
				to.y = maxf(to.y,k)
			to.z = maxf(hot,to.z*.9)
			to.w = clampf(uv.y,.2,.8)
	sense = sense.lerp(to,1.0-exp(-dt*7.0))
func area(n: String) -> void:
	## the name of a place, unless the way into it has just said it
	if m.loader and (m.loader.live or Time.get_ticks_msec()-m.loader.left < 5000) and Loader.NAME.get(m.loader.place,"") == n:
		return
	area_s = n
	area_t = 0.0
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
		boss_u = 0.0
		bname = "The Keeper of the Lake" if n == 3 else "Everyone the Water Took"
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
func orb(o: Vector2, r: float, c: Color, al: float) -> void:
	## a light with a body: dark behind it, a rim, a warm heart, one small shine
	UI.dot(self,o,r*2.4,Color(.004,.006,.016,.72*al))
	UI.dot(self,o,r*2.7,Color(c.r,c.g*.45,c.b*.45,.42*al))
	Liquid.pool(self,o,r*.96,Color(c.r*.86,c.g*.56,c.b*.56,al),1.1,1.3,o.x)
	UI.dot(self,o+Vector2(r*.10,r*.14),r*.95,Color(c.r,c.g,c.b,.62*al))
	UI.dot(self,o+Vector2(r*.28,-r*.40),r*.50,Color(1.0,.86,.80,.80*al))      # the moon on it
func _draw() -> void:
	if m.world == null or not is_instance_valid(m.world) or m.world.pl == null:
		return
	var L := sf.x
	var T := sf.y
	if a > .01:
		vitals(L,T)
		goal_line(L,T)
		goal_halo()
		stick()
	signs()
	var cl := clear()
	if not picks.is_empty() and pick_t > 0.0:
		picked(cl)
	whispers(T,cl)
	fight_signs(T)
	titles(cl)
func vitals(L: float, T: float) -> void:
	# life: small red moons that breathe, one after the other
	var n := G.max_hp()
	var last: bool = G.d.hp <= 1
	for i in n:
		var o := Vector2(L+30+i*48,T+34)
		if i < G.d.hp:
			var br := 1.0+.045*sin(FX.t*1.5-i*.7)
			if last:
				br = 1.0+.20*thump()
			orb(o,15.0*br,Color(1.0,.36,.30),a*(.86+.14*sin(FX.t*1.5-i*.7) if not last else .70+.30*thump()))
		else:
			UI.dot(self,o,30,Color(.004,.006,.016,a*.60))
			Liquid.pool(self,o,12.0,Color(.42,.48,.66,a*.16),1.2,1.0,o.x)
	for q in loss:       # what goes out does not vanish: it lifts off and cools
		var u: float = q[1]
		var o := Vector2(L+30+q[0]*48+sin(u*5.0+q[0])*8.0*u,T+34-46.0*UI.soft(u))
		UI.dot(self,o,(20.0+60.0*u),Color(1.0,.24,.18,.55*a*(1.0-u)*(1.0-u)))
		Liquid.pool(self,o,14.0*(1.0-.5*u),Color(1.0,lerpf(.40,.70,u),lerpf(.34,.80,u),a*(1.0-u)),1.2,2.0,q[0])
	if not G.flag("flare"):
		return
	# moonlight in the lantern: a flame at the end of a thread. It burns lower as it is spent
	var w := n*48.0-18
	var y := T+72.0
	var li: float = clampf(m.world.pl.light if m.world and m.world.pl else 1.0,0.0,1.0)
	var c := Color(.80,.88,1.0).lerp(Color(1,.24,.18),light_flash)
	var x0 := L+16.0
	var x := x0+w*li
	UI.dot(self,Vector2(x0+w*.5,y),w*.72,Color(.004,.006,.016,a*.72),19.0)
	UI.ray(self,Vector2(x0,y),Vector2(x0+w,y),2.2,Color(.62,.70,.92,a*.24))
	UI.ray(self,Vector2(x0-6.0,y),Vector2(x+6.0,y),4.2+light_flash*4,Color(c.r,c.g,c.b,a*.95))
	var fl := .88+.12*sin(FX.t*17.0)*sin(FX.t*5.3)
	var gut := smoothstep(.0,.30,li)
	UI.dot(self,Vector2(x,y),(26.0+26.0*fl_t)*fl,Color(c.r,c.g,c.b,a*.50*lerpf(.5,1.0,gut)))
	UI.dot(self,Vector2(x,y-3.0),8.5*fl,Color(1,1,1,a),11.0*fl)
	if fl_t > 0.0:
		UI.ray(self,Vector2(x,y),Vector2(x0+w*minf(1.0,li+.36),y),9.0,Color(.86,.93,1.0,a*fl_t*.7))
func goal_line(L: float, T: float) -> void:
	var y := T+(108.0 if G.flag("flare") else 74.0)
	if quest_t <= 0:
		return
	var qa := a*minf(1,quest_t/1.2)*(1.0 if clear() > .5 else 0.0)
	var z := UI.read(42,2.9)
	var w := minf(760.0,size.x*.40)
	var qh := LocalizedDraw.block_size(UI.fi,goal_s,0,w,z)
	UI.dot(self,Vector2(L+qh.x*.42,y+qh.y*.55),qh.x*.86+150.0,Color(.005,.007,.017,.80*qa*UI.soft(goal_u*1.4)),qh.y*1.05+66.0)
	UI.ink(self,UI.fi,goal_s,Vector2(L+16,y+z*.92),w,z,Color(.95,.96,1.0,qa),goal_u*44.0-6.0)
func goal_halo() -> void:
	if not OS.has_feature("mobile") or not G.cfg.tips or not active() or not m.world.visible or not m.world.pl.ctl or m.world.fight != null or clear() < .8 or Pz.goal != "":
		return
	var id := GoalGuide.target(goal_s,m.world.zone)
	if id == "":
		return
	# Screen-space only, neither a light nor an extra world object.
	var bounds := Rect2(Vector2(sf.x+50,sf.y+110),size-Vector2(sf.x+sf.z+100,sf.y+sf.w+210))
	for item in m.world.inters:
		if item.id != id or not item.cb.is_valid() or (item.c.is_valid() and not item.c.call()):
			continue
		var o: Vector2 = m.world.to_uv(item.p-Vector2(0,60))*size
		if not GoalGuide.on_screen(o,bounds):
			continue
		var points := GoalGuide.marker_points(o,FX.t)
		UI.dot(self,o-Vector2(0,8),48.0,Color(.64,.76,.94,.20*a))
		draw_polyline(points,Color(.018,.024,.043,.95*a),5.5,true)
		draw_polyline(points,Color(.79,.86,.98,.94*a),2.5,true)
		draw_line(o+Vector2(0,7),o+Vector2(0,12),Color(.79,.86,.98,.90*a),2.0,true)
		break
func stick() -> void:
	var g: float = G.cfg.scale
	var va := float(G.cfg.get("btn_a",1.0))
	var bc := so if stick_id >= 0 else rest(g)
	var R: float = 92*g
	var ca := (a*soft*lerpf(.55,1.0,va) if stick_id < 0 else a)*Desk.hands   # keys and gamepads need no buttons on the glass
	UI.dot(self,bc,R*2.05,Color(.008,.012,.030,.50*ca))
	UI.dot(self,bc,R*1.55,Color(.010,.014,.034,.66*ca))
	# moonlight gathers on the side she is going to
	if stick_a > .01:
		UI.dot(self,bc+sv*R*.55,R*(1.5+.2*sv.length()),Color(.42,.56,.96,ca*.30*stick_a))
	for k in [["left",Vector2(-1,0)],["right",Vector2(1,0)]]:
		var d: float = maxf(0.0,sv.dot(k[1]))
		UI.icon(self,k[0],bc+k[1]*R*(.82+.10*d),(17+4*d)*g,Color(.90,.93,1.0,ca*(.44+.56*d)))
	if sv.y > .3:
		UI.icon(self,"down",bc+Vector2(0,R*.90),17*g,Color(.90,.93,1.0,ca*sv.y))
	elif sv.y < -.3:
		UI.icon(self,"up",bc-Vector2(0,R*.90),17*g,Color(.90,.93,1.0,-ca*sv.y))
	var kn := bc+sv*R*.62
	Liquid.ripple(self,bc,R*(1.16+.05*sin(FX.t*.9)),R*lerpf(.10,.17,stick_a),Color(.70,.82,1.0,ca*lerpf(.13,.55,stick_a)),1.0+stick_a,2.0)
	UI.dot(self,kn,lerpf(56.0,96.0,stick_a)*g,Color(.66,.78,1.0,ca*lerpf(.18,.46,stick_a)))
	Liquid.pool(self,kn,lerpf(17.0,31.0,stick_a)*g,Color(.90,.95,1.0,ca*lerpf(.34,.88,stick_a)),1.3,1.0+2.0*sv.length(),1.0)
func signs() -> void:
	var tone := lerpf(.40,1.0,float(G.cfg.get("btn_a",1.0)))
	for k in B:
		var q = B[k]
		var v: float = q.v*a if k != "menu" else a
		if v <= .01:
			continue
		var r: float = q.r*(1.0-.08*q.h)*(.78+.22*q.v)
		var p: Vector2 = q.p
		var va: float = v*soft*lerpf(tone,1.0,q.h)*Desk.hands
		var fill := 1.0
		if k == "flare":
			fill = clampf(m.world.pl.light,0,1)
		elif k == "dash":
			fill = clampf(1.0-m.world.pl.dash_cd/DASH_CD,0,1)
			if not m.world.pl.can_dash:
				fill = minf(fill,.35)
		elif k == "use":
			r *= 1.0+.03*sin(FX.t*2.6)
		var ir = r*(.60 if k != "menu" else .66)*(1.0+.08*q.h)
		var ia: float = va*lerpf(.80 if k != "use" else .94,1.0,q.h)
		# the sign has a shadow under it: it hangs a little above the night it lies on
		UI.icon(self,q.act,p+Vector2(0,5.0-4.0*q.h),ir*1.03,Color(0,0,.01,va*.55))
		UI.icon(self,q.act,p-Vector2(0,1.5*(1.0-q.h)),ir,Color(.88,.92,1.0,ia*lerpf(.42,1.0,fill)))
		if q.u < .95 and k != "menu":
			var x: float = q.u/.95
			Liquid.ripple(self,p,r*(.55+1.35*(1.0-pow(1.0-x,2.0))),r*(.10+.20*x),Color(.80,.89,1.0,.85*va*(1.0-x)*(1.0-x)),1.2,q.p.x*.01)
		if q.h > .02:
			UI.icon(self,q.act,p,ir*1.05,Color(1,1,1,q.h*va*.8))
		if fill < .995 and fill > .02:
			# a power that comes back fills with light from below
			var zq = ir/.617
			var tx_ := FX.tex("ic_"+str(q.act))
			var ts := tx_.get_size()
			var hh := .20+.60*(1.0-fill)
			draw_texture_rect_region(tx_,Rect2(p+Vector2(-zq,-zq+2.0*zq*hh),Vector2(2.0*zq,2.0*zq*(1.0-hh))),Rect2(0,ts.y*hh,ts.x,ts.y*(1.0-hh)),Color(.88,.92,1.0,va*.5))
		if k == "menu" and news:
			UI.dot(self,p+Vector2(r*.62,-r*.56),22,Color(.80,.90,1.0,va*(.55+.25*sin(FX.t*2.4))))
			UI.dot(self,p+Vector2(r*.62,-r*.56),8,Color(1,1,1,va))
		if k == "use" and not m.world.near.is_empty():
			# the word hangs over the thing it belongs to
			var tx: String = m.world.near.l
			var z := UI.read(48,3.3)
			var o: Vector2 = m.world.to_uv(m.world.near.p+Vector2(0,-208))*size
			var hw: float = LocalizedDraw.measure(UI.fi,tx,0,-1,z).x/2
			o = o.clamp(Vector2(hw+20,150),size-Vector2(hw+20,220))
			var e := UI.soft(q.v)
			o.y += (1.0-e)*16.0
			var bob := sin(FX.t*2.4)*4.0
			UI.dot(self,o+Vector2(0,-14),hw+110,Color(.006,.009,.022,v*.66),66)
			UI.txtc(self,UI.fi,o,tx,z,Color(.95,.96,1.0,v),0)
			UI.dot(self,o+Vector2(0,34+bob),28,Color(.78,.87,1.0,v*.42*Desk.hands))
			UI.dot(self,o+Vector2(0,34+bob),8,Color(1,1,1,v*.95*Desk.hands),11)
			if Desk.hands < 1.0:
				Desk.cap(self,o+Vector2(0,44+bob),"use",v*(1.0-Desk.hands))
func picked(cl: float) -> void:
	## she holds it up to the light for a moment. Then it goes into the bag, and you can see where the bag is
	var q: Array = picks[0]
	var u := pick_t/PICK
	var in_ := UI.soft(pick_t/.55)
	var go := smoothstep(.76,1.0,u)
	var c := Vector2(size.x*.5,size.y*.33)
	var o := c.lerp(B.menu.p,go*go)+Vector2(0,(1.0-in_)*70.0-sin(PI*go)*60.0)
	var al := a*cl*in_
	var bed := al*(1.0-go)
	UI.dot(self,c+Vector2(0,30.0),430.0,Color(.004,.006,.016,.78*bed),250.0)
	var sz := lerpf(78.0,16.0,go)*(1.0+.03*sin(FX.t*2.0))
	UI.dot(self,o,sz*(3.4+.3*sin(FX.t*1.7)),Color(.52,.66,1.0,.26*al))
	UI.dot(self,o,sz*1.7,Color(.80,.89,1.0,.34*al))
	# light that turns slowly behind it, without a shape of its own
	for i in 5:
		var an := FX.t*.22+i*TAU/5.0
		UI.dot(self,o+Vector2(cos(an),sin(an))*sz*1.25,sz*1.5,Color(.62,.76,1.0,.10*bed))
	UI.icon(self,q[0],o+Vector2(0,6),sz,Color(0,0,.01,.5*al))
	UI.icon(self,q[0],o,sz,Color(1,1,1,al))
	var z := UI.z(60)
	var w := LocalizedDraw.measure(UI.fi,q[1],0,-1,z).x
	UI.ink(self,UI.fi,q[1],c+Vector2(-w*.5,z*2.75),w+40.0,z,Color(.97,.97,1.0,bed*smoothstep(1.0,.80,go)),pick_t*34.0-7.0)
func whispers(T: float, cl: float) -> void:
	var ty := T+18.0
	for i in toasts.size():
		var q = toasts[i]
		var life: float = 5.4 if q.s.length() > 40 else 4.4
		var u: float = UI.soft(q.u/.5)*smoothstep(life,life-.7,q.u)*cl
		var sub: String = "" if q.k == "save" else q.s
		var ic: String = {"quest":"letter","shard":"full","save":"lantern"}.get(q.k,"use")
		var cw := minf(size.x*.46,860.0)
		var z := UI.read(44,3.0)
		var zs := UI.read(39,2.7)
		var hs := LocalizedDraw.block_size(UI.fn,sub,HORIZONTAL_ALIGNMENT_CENTER,cw,zs).y if sub != "" else 0.0
		var h := z*1.4+hs+14.0
		var o := Vector2(size.x*.5,ty-(1.0-UI.soft(q.u/.5))*26.0)
		var tw := LocalizedDraw.measure(UI.fi,q.t,0,-1,z).x
		var hw := maxf(tw*.5+60.0,(minf(cw,LocalizedDraw.measure(UI.fn,sub,0,-1,zs).x)*.5) if sub != "" else 0.0)
		UI.dot(self,o+Vector2(0,h*.5),hw*1.5+130.0,Color(.004,.006,.016,.82*u),h*1.05+30.0)
		UI.dot(self,o+Vector2(-tw*.5-34.0,z*.72),46.0,Color(.60,.74,1.0,.30*u))
		UI.icon(self,ic,o+Vector2(-tw*.5-34.0,z*.72),z*.40,Color(1,1,1,u))
		LocalizedDraw.line(self,UI.fi,o+Vector2(-tw*.5,z),q.t,0,-1,z,Color(.80,.88,1.0,u))
		if sub != "":
			LocalizedDraw.block(self,UI.fn,o+Vector2(-cw*.5,z*1.25+zs),sub,HORIZONTAL_ALIGNMENT_CENTER,cw,zs,-1,Color(.93,.94,1.0,u*smoothstep(.3,1.1,q.u)))
		ty += (h+14.0)*u
	if hint_t > 0 and cl > .02:
		var u := minf(1,hint_t)*smoothstep(5.5,5.2,hint_t)*cl
		var z := UI.read(48,3.3)
		var w := LocalizedDraw.measure(UI.fi,hint_s,0,-1,z).x
		if w > size.x*.86:
			z = int(z*size.x*.86/w)
			w = size.x*.86
		var o := Vector2(size.x/2-w/2+(26.0 if hint_i != "" else 0.0),size.y*.73)
		UI.dot(self,o+Vector2(w*.5,-z*.3),w*.66+130.0,Color(.004,.006,.016,.84*u),z*2.1)
		UI.ink(self,UI.fi,hint_s,o,w+60.0,z,Color(.95,.96,1.0,u),(5.5-hint_t)*52.0)
		if hint_i != "":
			UI.dot(self,o+Vector2(-50,-z*.30),60,Color(.60,.76,1.0,.30*u*(.8+.2*sin(FX.t*3.0))))
			Desk.sign_(self,hint_i,o+Vector2(-50,-z*.30),30,Color(.86,.93,1.0,u),3)
	if note_t > 0 and note_m > 0 and cl > .5:
		for i in note_m:
			var o := Vector2(size.x/2+(i-(note_m-1)/2.0)*62,maxf(size.y*.27+176.0 if area_s != "" else size.y*.16,ty+34))
			var u := minf(1,note_t)
			UI.dot(self,o,36,Color(.01,.01,.03,u*.6))
			UI.dot(self,o,26,Color(.65,.80,1,u*.22))
			if i < note_n:
				UI.dot(self,o,40,Color(.60,.76,1,u*.7))
				UI.dot(self,o,16,Color(1,1,1,u))
	for q in says:
		if m.world == null or not m.world.visible or cl < .3 or m.qte_ui.live:
			break
		var u: float = smoothstep(0.0,.9,q.t)*smoothstep(q.l,q.l-1.3,q.t)
		var tr: float = 1.0+q.t*.9
		var z := UI.read(52,3.6)
		var translated := I18n.tr_text(str(q.s))
		if I18n.contains_arabic(translated):
			var ww := minf(size.x*.80,UI.text_size(UI.fi,translated,z).x+24.0)
			var target: Vector2 = (m.world.to_uv(q.p)*size).clamp(Vector2(ww*.5+40,170),size-Vector2(ww*.5+40,300))
			UI.dot(self,target-Vector2(0,14),ww*.5+150,Color(.004,.006,.016,.60*u),74)
			UI.ink(self,UI.fi,translated,target-Vector2(ww*.5,0),ww,z,Color(q.c.r,q.c.g,q.c.b,u),float(translated.length()))
			continue
		var w := 0.0
		for ch in q.s:
			w += LocalizedDraw.measure(UI.fi,ch,0,-1,z).x+tr
		var o: Vector2 = (m.world.to_uv(q.p)*size).clamp(Vector2(w*.5+40,170),size-Vector2(w*.5+40,300))
		UI.dot(self,o-Vector2(0,14),w*.5+150,Color(.004,.006,.016,.60*u),74)
		var x := o.x-w*.5
		var k := 0
		for ch in q.s:
			# the letters do not agree about where the line is
			LocalizedDraw.line(self,UI.fi,Vector2(x,o.y-q.t*5.0+sin(q.t*1.7+k*.8)*2.6),ch,0,-1,z,Color(q.c.r,q.c.g,q.c.b,u*(.78+.22*sin(q.t*3.0+k*1.9))))
			x += LocalizedDraw.measure(UI.fi,ch,0,-1,z).x+tr
			k += 1
	for q in pops:
		var u: float = q[2]
		var pt: Vector2 = m.world.to_uv(q[1])*size if m.world else Vector2.ZERO
		var al := minf(1,(1.0-u)*2.4)
		UI.dot(self,pt+Vector2(0,-46*UI.soft(u)-14.0),190.0,Color(.004,.006,.016,.55*al),62.0)
		UI.txtc(self,UI.fi,pt+Vector2(0,-46*UI.soft(u)),q[0],UI.z(48),Color(1,.95,.86,al),0)
func fight_signs(T: float) -> void:
	if m.world == null or a < .02:
		return
	# a blow that is on its way gathers light where it will come from. No sign, no arrow: you look at them
	for e in m.world.enemies:
		if is_instance_valid(e) and e.alive and e.visible and e.st == "attack" and e.t < .46:
			var u: float = clampf(e.t/.42,0.0,1.0)
			var hd := -44.0 if e.kind == "crawler" else -150.0
			var o: Vector2 = m.world.to_uv(e.position+Vector2(e.face*14.0,hd))*size
			UI.dot(self,o,lerpf(190.0,46.0,u),Color(1.0,.80,.62,a*.34*sin(PI*minf(1.0,u*1.05))))
			UI.dot(self,o,lerpf(60.0,20.0,u),Color(1.0,.95,.90,a*.55*u))
	if m.world.fight != null and wvm > 0:
		for i in wvm:
			var o := Vector2(size.x/2+(i-(wvm-1)/2.0)*46,T+40)
			if i < wv:
				orb(o,11.0,Color(1.0,.34,.28),a)
			else:
				UI.dot(self,o,26,Color(.004,.006,.016,a*.6))
				Liquid.pool(self,o,9.0,Color(.50,.57,.76,a*.22),1.2,1.0,o.x)
	if m.world.gaze and m.world.gaze.ph > 0 and a > .1:
		var gz: Hunt.Gaze = m.world.gaze
		if not gz.covered():
			var cv: Array = gz.near(m.world.pl.position.x)
			if not cv.is_empty():
				# cold light runs along the ground toward the place where the moon cannot see
				var dr := signf(cv[1]-m.world.pl.position.x)
				var at: Vector2 = m.world.to_uv(m.world.pl.position+Vector2(0,-60))*size
				var far: float = minf(absf(cv[1]-m.world.pl.position.x)*m.world.cam_z,size.x*.46)
				for i in 7:
					var u := fposmod(FX.t*.75+i/7.0,1.0)
					var p := at+Vector2(dr*(60.0+far*u),-sin(PI*u)*26.0)
					var k := sin(PI*u)
					UI.dot(self,p,(34.0+30.0*k),Color(.46,.64,1.0,a*.34*k),(16.0+10.0*k))
					UI.dot(self,p,6.0+5.0*k,Color(.90,.96,1.0,a*.75*k))
				UI.dot(self,Vector2(size.x*.5,size.y*.30-14.0),330.0,Color(.004,.006,.016,.66*a),70.0)
				UI.txtc(self,UI.fi,Vector2(size.x*.5,size.y*.30),I18n.fmt("to %s",I18n.tr_text(str(cv[0]))),UI.z(44),Color(.80,.89,1.0,a),0)
		else:
			UI.dot(self,Vector2(size.x*.5,size.y*.30-14.0),330.0,Color(.004,.006,.016,.60*a),70.0)
			if area_s == "":
				UI.txtc(self,UI.fi,Vector2(size.x/2,size.y*.30),"Stay in the shade",UI.z(46),Color(.75,.86,1.0,a*.95),0)
func titles(cl: float) -> void:
	if area_s != "" and cl > .02:
		# it comes nearer out of the fog and the air between the letters settles
		var u := UI.soft(area_t/1.6)
		var al := smoothstep(0.0,1.0,area_t)*smoothstep(4.6,3.3,area_t)*cl
		var z := UI.z(78)
		var o := Vector2(size.x*.5,size.y*.34-6.0*area_t)
		var w := LocalizedDraw.measure(UI.ft,area_s,0,-1,z).x
		UI.dot(self,o-Vector2(0,z*.30),w*.80+240.0,Color(.004,.006,.016,.70*al),z*2.2)
		UI.spaced(self,area_s,o,z,Color(.93,.95,1.0,al),lerpf(16.0,3.0,u),false,UI.ft)
		var th := minf(w*.62,420.0)*u
		UI.ray(self,o+Vector2(-th,z*.42),o+Vector2(th,z*.42),2.6,Color(.90,.16,.15,.85*al))
	if bossv > 0 and not m.qte_ui.live:
		var y := size.y-sf.w-44.0
		var nm := bossv*cl*smoothstep(0.0,1.0,boss_u)*lerpf(1.0,.0,smoothstep(6.0,8.0,boss_u))
		if nm > .01:
			var z := UI.z(52)
			UI.dot(self,Vector2(size.x*.5,y-z*.9),size.x*.30,Color(.004,.006,.016,.66*nm),z*1.9)
			UI.spaced(self,bname,Vector2(size.x*.5,y-z*.62),z,Color(.96,.94,.96,nm),lerpf(18.0,3.0,UI.soft(boss_u/2.4)),false,UI.fi)
		# each wound still to give is a small light; it goes out when it is given
		for i in bmax:
			var bo := Vector2(size.x/2+(i-(bmax-1)/2.0)*66,y+8.0)
			var bl := clampf(bh-i,0,1)
			UI.dot(self,bo,32,Color(.004,.006,.016,bossv*.75))
			UI.dot(self,bo,20,Color(.70,.80,1.0,bossv*.15))
			if bl > .02:
				orb(bo,13.0*bl*(1.0+.05*sin(FX.t*2.0+i)),Color(1.0,.42,.32),bossv*bl)
	if big_t > 0:
		# quiet, small and pale: the danger is in the picture, not in the lettering
		var u := smoothstep(0,.9,big_t)*smoothstep(0,.35,2.6-big_t)
		var z := UI.z(64)
		UI.dot(self,Vector2(size.x*.5,size.y*.30-z*.3),LocalizedDraw.measure(UI.fi,big_s,0,-1,z).x+180.0,Color(.004,.006,.016,.60*u),z*1.7)
		UI.spaced(self,big_s,Vector2(size.x*.5,size.y*.30),z,Color(.94,.94,.99,u),3.0+(2.6-big_t)*2.2,false,UI.fi)
