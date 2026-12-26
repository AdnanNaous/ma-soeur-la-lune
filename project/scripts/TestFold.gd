extends Node
## The phone is folded and unfolded while she plays: 20:9, 16:9, nearly square. Buttons must be on the glass and apart, the words inside the
## picture, the puzzles reachable, she in the middle of it all.
var t
const S := [[2400,1080,"20:9"],[1200,1080,"1.1:1"],[1920,1080,"16:9"],[1080,980,"small and square"],[2640,1080,"22:9"],[1280,960,"4:3"]]
func inside(r: Rect2, s: Vector2, k: String, e: Array, g := 0.0) -> void:
	if r.position.x < -g or r.position.y < -g or r.end.x > s.x+g or r.end.y > s.y+g:
		e.append("%s outside: %s of %s" % [k,r,s])
func buttons(e: Array) -> void:
	var H: Hud = t.m.hud
	var s: Vector2 = H.size
	for k in H.B:
		var q = H.B[k]
		inside(Rect2(q.p-Vector2(q.r,q.r)*.8,Vector2(q.r,q.r)*1.6),s,"button "+k,e)
		for j in H.B:
			if j > k and H.B[j].p.distance_to(q.p) < (q.r+H.B[j].r)*.82:
				e.append("buttons %s and %s overlap" % [k,j])
		if k != "menu" and q.p.x < s.x*.46:
			e.append("button %s lies under the left thumb" % k)
func camera(e: Array) -> void:
	var w: World = t.w()
	var u := w.to_uv(t.p().position+Vector2(0,-70))
	if u.x < .15 or u.x > .85 or u.y < .2 or u.y > .95:
		e.append("she stands at %.2f,%.2f" % [u.x,u.y])
	if absf(w.view.x-t.m.lsize.x) > 1.0 or absf(w.view.y-t.m.lsize.y) > 1.0:
		e.append("the world has another size: %s, screen %s" % [w.view,t.m.lsize])
	if absf(w.cam_z/w.zoom_want()-1.0) > .06:
		e.append("the lens is still moving")
	if Vector2(t.m.vp.size_2d_override).distance_to(t.m.lsize) > 2.0:
		e.append("the picture has another shape")
func run() -> void:
	var m = t.m
	await t.start(t.state("lake",{"cp":"village","items":["oil"]}))
	t.quiet_world()
	for z in [["village",700.0,INF],["house",27700.0,-4.0],["keep",62100.0,INF],["cistern",36200.0,-4.0],["lake",12000.0,-484.0],["attic",42600.0,-4.0]]:
		if t.skip(z[0]):
			continue
		t.put(z[1],z[2])
		await t.secs(.5)
		for q in S:
			t.stick(1.0,7)
			await t.screen(q[0],q[1])
			await t.secs(.2)
			t.finger(7,Vector2.ZERO,false)
			await t.secs(2.6)
			var e := []
			buttons(e)
			camera(e)
			t.ok("%s, %s" % [z[0],q[2]],e.is_empty(),", ".join(e))
	# words, a choice, puzzles, the menu and the slow moment, each folded while it is open
	t.put(700.0)
	for q in S:
		if t.skip("words"):
			break
		t.w().lock()      # as every talk in the game does
		m.dlg.run([["v","This is a long line that somebody says while the phone is being folded, and it has to stay inside the picture, all of it, to the last word."],["m","And this one is hers. It is just as long as the other, because she has a lot to say about the night and the moon."],{"c":[["Yes, I will do what you ask of me","a"],["No, not tonight, not for anything","a"]]},{"l":"a"}])
		await t.secs(.3)
		await t.screen(q[0],q[1])
		await t.secs(.5)
		var e := []
		for i in 2:
			m.dlg.adv()
			await t.secs(.3)
			var s: Vector2 = m.dlg.size
			inside(m.dlg.nm.get_rect(),s,"name",e,4.0)
			var r := Rect2(m.dlg.tx.position,Vector2(m.dlg.tx.size.x,m.dlg.tx.get_content_height()))
			inside(r,s,"words",e,2.0)
			if m.dlg.tx.get_content_height() > m.dlg.tx.size.y+2.0:
				e.append("words cut off (%d of %d)" % [m.dlg.tx.size.y,m.dlg.tx.get_content_height()])
			m.dlg.adv()
			await t.secs(.4)
		await t.screen(1920,1080)
		await t.secs(.1)
		await t.screen(q[0],q[1])
		await t.secs(.4)
		for b in m.dlg.ch:
			inside(b.get_global_rect(),m.dlg.size,"choice",e,2.0)
		if m.dlg.ch.is_empty():
			e.append("no choice came")
		var at := Vector2.ZERO
		if not m.dlg.ch.is_empty():
			at = m.dlg.ch[0].get_global_rect().get_center()
			await t.click(at)
		if not await t.until(func(): return not m.dlg.live,3.0):
			e.append("the choice cannot be touched: at %s of %s, over it: %s, paused %s, answers %s" % [at,m.dlg.size,over(get_tree().root,at),get_tree().paused,m.dlg.ch.map(func(c): return [c.position,c.down,c.modulate.a])])
			m.dlg.chosen.emit(0)
		t.w().lock(false)
		t.ok("words, "+q[2],e.is_empty(),", ".join(e))
	for q in S:
		if t.skip("menu"):
			break
		if not await t.calm(20.0):
			t.ok("menu, "+q[2],false,t.stuck())
			break
		m.open_menu()
		await t.secs(.4)
		await t.screen(q[0],q[1])
		var e := []
		for tab in ["bag","quest","set"]:
			m.menu.show_tab(tab)
			await t.secs(.6)
			var s: Vector2 = m.menu.size
			for k in m.menu.words:
				inside(m.menu.words[k].get_global_rect(),s,"word "+k,e,2.0)
			for c in m.menu.body.get_children():
				if c is Control and c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
					inside(c.get_global_rect(),s,"%s in %s" % [c.get("text") if c.get("text") else c.get_class(),tab],e,8.0)
		for p in ["sound","pic","touch","help","about"]:
			m.menu.part = p
			m.menu.show_tab("set")
			await t.secs(.6)
			for c in m.menu.body.get_children():
				if c is Control and c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
					inside(c.get_global_rect(),m.menu.size,"%s in %s" % [c.get("text") if c.get("text") else c.get_class(),p],e,8.0)
		m.menu.close()
		await t.secs(.6)
		t.ok("menu, "+q[2],e.is_empty() and not m.paused,", ".join(e).left(300))
	for q in S:
		if t.skip("slow moment"):
			break
		m.qte(1,"Test",3.0,t.p().position,"")
		await t.secs(.1)
		await t.screen(q[0],q[1])
		await t.secs(.2)
		var o: Vector2 = m.qte_ui.o
		var yes: bool = Rect2(Vector2.ZERO,m.qte_ui.size).grow(-60).has_point(o)
		await t.tap(o)
		await t.secs(.8)
		t.ok("slow moment, "+q[2],yes and not m.qte_ui.live,"at %s of %s" % [o,m.qte_ui.size])
		if m.qte_ui.live:
			m.qte_ui.finish(false)
		await t.calm(5.0)
	for q in S:
		if t.skip("puzzles"):
			break
		var l: Array = [Moonlock.new(),LetterPz.new()]
		for z in l:
			m.ui.add_child(z)
			await t.secs(.4)
			await t.screen(q[0],q[1])
			await t.secs(.5)
			var e := []
			puzzle(z,e)
			t.ok("puzzle %s, %s" % ["moon lock" if z is Moonlock else "letter",q[2]],e.is_empty(),", ".join(e))
			z.queue_free()
			await t.frames(2)
	await t.screen(1920,1080)
	var z: String = t.seen()
	t.ok("pictures",z == "",z)
	await t.title()
func over(n: Node, at: Vector2) -> Array:
	## everything that would take a finger at this place
	var L := []
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(at):
			L.append(c.get_script().resource_path.get_file()+":"+str(c.get("text")) if c.get_script() else c.get_class())
		L.append_array(over(c,at))
	return L
func puzzle(z, e: Array) -> void:
	## everything that is touched must lie on the glass, whatever shape it has
	var s: Vector2 = z.size
	if z is Moonlock:
		var r: float = z.R[0]
		inside(Rect2(z.c-Vector2(r,r),Vector2(r,r)*2.0),s,"rings",e,0.0)
	elif z is LetterPz:
		for q in z.P:
			inside(Rect2(q.p-Vector2(40,40),Vector2(80,80)),s,"scrap",e)
			inside(Rect2(z.home(q)-Vector2(30,30),Vector2(60,60)),s,"place of a scrap",e)
	for c in z.get_children():
		if c is UI.Btn and c.visible:
			inside(c.get_global_rect(),s,"button "+c.text,e,2.0)
