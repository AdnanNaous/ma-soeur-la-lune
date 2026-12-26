extends Node
## Hands and eyes: every shape of phone, a camera hole on either side, both hands, near and far from the corner. Each button is touched with
## a real finger where it is drawn, the stick answers on its own half, and every sentence is measured in millimetres on the real glass.
var t
# window, millimetres wide, name, what the camera and the corners take away (left, top, right, bottom)
const S := [[1024,768,163.0,"4:3 tablet",Vector4(0,0,0,0)],[960,540,122.0,"16:9, 5.5 inch",Vector4(0,0,0,0)],[1170,540,141.0,"19.5:9, 6.1 inch, hole left",Vector4(54,0,0,10)],[1170,540,141.0,"19.5:9, 6.1 inch, hole right",Vector4(0,0,54,10)],[1260,540,153.0,"21:9, 6.5 inch, round corners",Vector4(38,0,38,8)],[960,800,148.0,"6:5 unfolded, hole on top",Vector4(0,22,0,0)]]
func set_(k: String, v) -> void:
	G.cfg[k] = v
	UI.apply()
func shape(q: Array) -> void:
	UI.wide = q[2]
	UI.notch = Rect2(q[4].x,q[4].y,q[4].z,q[4].w)
	await t.screen(q[0],q[1])
	t.m.hud.layout()
	await t.secs(.15)
func geometry(e: Array) -> void:
	var H: Hud = t.m.hud
	var s := H.size
	var free := Rect2(H.cut.x,H.cut.y,s.x-H.cut.x-H.cut.z,s.y-H.cut.y-H.cut.w)
	for k in H.B:
		var b = H.B[k]
		if not free.grow(1.0).encloses(Rect2(b.p-Vector2(b.r,b.r)*.72,Vector2(b.r,b.r)*1.44)):
			e.append("%s is cut off" % k)
		if UI.mm > 0.0 and b.r*2.0/UI.mm < (7.0 if k != "menu" else 5.0):
			e.append("%s is only %.1f mm wide" % [k,b.r*2.0/UI.mm])
		for j in H.B:
			if j > k and H.B[j].p.distance_to(b.p) < (b.r+H.B[j].r)*.82:
				e.append("%s and %s overlap" % [k,j])
		if k != "menu" and H.walks(b.p.x):
			e.append("%s lies under the walking thumb" % k)
	var r := H.rest(float(G.cfg.scale))
	if not free.has_point(r) or not H.walks(r.x):
		e.append("the stick has no place")
func fingers(e: Array) -> void:
	var H: Hud = t.m.hud
	var P: Player = t.p()
	var s := H.size
	# the stick, on the outer part of its half and near the middle
	for u in [.12,.40]:
		t.put(700.0)
		await t.secs(.3)
		var x: float = s.x*(1.0-u if G.cfg.lefty else u)
		var o := Vector2(x,s.y*.62)
		var x0 := P.position.x
		t.finger(4,o,true)
		await t.frames(2)
		t.slide(4,o+Vector2(95,0),Vector2(95,0))
		await t.secs(.6)
		t.finger(4,o,false)
		await t.secs(.15)
		if P.position.x < x0+80.0:
			e.append("the thumb does not move her at %.2f" % u)
	# every button, a little beside its middle, while the other thumb walks
	var w0 := Vector2(s.x*(.80 if G.cfg.lefty else .20),s.y*.66)
	for k in ["jump","strike","flare","dash"]:
		t.put(700.0)
		await t.secs(.3)
		P.n_used = {}
		P.light = 1.0
		P.dash_cd = 0.0
		t.finger(4,w0,true)
		await t.frames(2)
		t.slide(4,w0+Vector2(70,0),Vector2(70,0))
		await t.frames(4)
		t.finger(5,H.B[k].p+Vector2(.3,.4)*H.B[k].r,true)
		var ok := false
		for i in 14:
			await t.frames(1)
			ok = ok or (k == "jump" and P.velocity.y < -100.0) or (k == "strike" and not P.n_used.is_empty()) or (k == "flare" and P.light < .9) or (k == "dash" and (P.st == "dash" or absf(P.velocity.x) > 600.0))
			if i == 4:
				t.finger(5,H.B[k].p,false)
		t.finger(5,H.B[k].p,false)
		t.finger(4,w0,false)
		await t.secs(.7)
		if not ok:
			e.append("%s does not answer" % k)
func letters(e: Array) -> Array:
	## what is read while playing, as the height of a small letter (x) in millimetres
	var D: Dlg = t.m.dlg
	var s := D.size
	var R := []
	D.live = true
	D.say("v","You carried her up those steps when she was small. You dropped her once. Nobody else knows that, and I am sorry that I do.")
	await t.frames(6)
	D.typing = false
	D.tx.visible_characters = -1
	await t.frames(3)
	var z: int = D.tx.get_theme_font_size("normal_font_size")
	R.append(["talk",z/UI.mm*.40])
	if D.tx.position.y+D.tx.get_content_height() > s.y-t.m.hud.cut.w+2.0:
		e.append("the talk runs out of the picture")
	if D.tx.get_content_height() > D.tx.size.y+2.0:
		e.append("the talk is cut off")
	if D.nm.position.y < s.y*.30:
		e.append("the talk covers the picture (%.2f)" % (D.nm.position.y/s.y))
	if D.has_method("quit"):
		D.call("quit")
	else:
		D.next_.emit()
	D.live = false
	D.typing = false
	await t.frames(4)
	R.append(["goal",UI.read(42,2.9)/UI.mm*.386])
	R.append(["hint",UI.read(48,3.3)/UI.mm*.386])
	R.append(["caption",UI.read(60,3.9)/UI.mm*.386])
	for q in R:
		if q[1] < (1.10 if q[0] != "talk" else 1.30):
			e.append("%s too small: %.2f mm" % q)
	return R
func run() -> void:
	var m = t.m
	await t.start(t.state("lake",{"cp":"village","items":["oil"]}))
	t.quiet_world()
	var keep := {"lefty":G.cfg.lefty,"reach":G.cfg.reach,"ui_scale":G.cfg.ui_scale,"btn":G.cfg.btn}
	set_("btn",{})
	for q in S:
		if t.skip(q[3]):
			continue
		await shape(q)
		for z in [[false,0.0,1.0],[true,0.0,1.0],[false,1.0,1.0],[true,1.0,1.35],[false,.5,.80],[false,0.0,1.4]]:
			G.cfg.lefty = z[0]
			G.cfg.reach = z[1]
			set_("ui_scale",z[2])
			var e := []
			geometry(e)
			if z[2] == 1.0:
				await fingers(e)
			t.ok("%s, %s, reach %.1f, size %.2f" % [q[3],"left hand" if z[0] else "right hand",z[1],z[2]],e.is_empty(),", ".join(e))
		G.cfg.lefty = false
		G.cfg.reach = 0.0
		set_("ui_scale",1.0)
		var e := []
		var R: Array = await letters(e)
		t.ok("%s, letters" % q[3],e.is_empty(),"  ".join(R.map(func(r): return "%s %.2f mm" % r))+("   "+", ".join(e) if not e.is_empty() else ""))
	# folded while a thumb is down: nothing stays pressed
	await shape(S[2])
	t.put(700.0)
	await t.secs(.3)
	var o := Vector2(m.hud.size.x*.2,m.hud.size.y*.6)
	t.finger(4,o,true)
	await t.frames(2)
	t.slide(4,o+Vector2(95,0),Vector2(95,0))
	t.finger(5,m.hud.B.jump.p,true)
	await t.frames(6)
	await shape(S[5])
	await t.secs(.8)
	t.ok("folded under two thumbs: she stops",absf(t.p().velocity.x) < 20.0 and not Input.is_action_pressed("jump") and not Input.is_action_pressed("right"),t.p().velocity)
	t.finger(4,o,false)
	t.finger(5,o,false)
	# turned round: only the hole changes sides, the size stays the same
	await shape(S[2])
	var a: Vector4 = m.hud.sf
	UI.notch = Rect2(0,0,54,10)
	await t.secs(1.0)
	var b: Vector4 = m.hud.sf
	t.ok("turned by half a turn: the controls follow the camera hole",a.x > a.z+20.0 and b.z > b.x+20.0,[a,b])
	# buttons somebody has moved stay on the glass when the phone is folded
	set_("btn",{"use":[-300.0,-260.0],"jump":[40.0,30.0]})
	var bad := []
	for q in S:
		await shape(q)
		geometry(bad)
	t.ok("moved buttons stay on every glass",bad.is_empty(),", ".join(bad))
	for k in keep:
		G.cfg[k] = keep[k]
	UI.notch = Rect2()
	UI.wide = 0.0
	UI.apply()
	await t.screen(1920,1080)
