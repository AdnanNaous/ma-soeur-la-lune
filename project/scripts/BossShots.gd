extends RefCounted
## dev only: pictures of the Keeper. Nothing is drawn while time runs to the moment that is wanted, so a picture costs seconds, not minutes
var sh
var m
var W: World
var K: Keeper
func off(b: bool) -> void:
	m.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if b else SubViewport.UPDATE_ALWAYS
func snap(n: String) -> void:
	off(false)
	await sh.w(3)
	await sh.snap(n)
	off(true)
func go(s, mm, ex: String) -> void:
	sh = s
	m = mm
	W = m.world
	var q := ex.split(":")
	var song := q[0] == "song"
	var lst: bool = (q[2] if song else (q[2] if q.size() > 2 else "")) == "last"
	G.bot = false
	for f in ["chased","boss_seen","sung"]:
		G.set_flag(f)
	var third := int(q[1]) if song else 2
	G.d["khp"] = 4-third
	G.d["lhp"] = 4-third
	W.pl.place(Vector2(13700,-484))
	off(true)
	if lst:
		W.last_fight(true)
		while W.keeper.mode != "walk":
			await sh.get_tree().process_frame
	else:
		W.zone = ""
		W.set_zone("lake",true)
		W.snap_cam()
		W.keeper.appear(Vector2(14150,-480))
		m.hud.boss(true)
		W.keeper.fight()
	K = W.keeper
	K.lt = 99.0
	K.vt = 99.0
	await sh.w(100)
	K.act.mat.set_shader_parameter("dissolve",0.0)
	if song:
		await sing(q)
	else:
		await moves(q[1].split(","))
func moves(L: Array) -> void:
	## one picture of every blow at the moment it lands, and one of the warning
	for a in L:
		K.mode = "walk"
		K.cd = 9.0
		W.pl.ctl = true
		W.pl.inv = 99.0
		W.pl.place(Vector2(13700,-484))
		K.position.x = 14060.0 if a != "slam" else 14120.0
		K.reset_physics_interpolation()
		await sh.w(50)
		if a in ["idle","walk","kneel","four","vanish","appear","hit","death","cast"]:
			K.mode = "none"
			K.act.anim = ""
			K.mv(a,14.0,false)
			await sh.w(30)
			await snap("at_mv_"+a)
			continue
		K.left_ = 9
		K.start(a)
		while K.t < K.T*.55:
			await sh.get_tree().process_frame
		await snap("at_mv_%s_0" % a)
		while K.t < K.T+(.02 if a != "summon" else .25):
			await sh.get_tree().process_frame
		await snap("at_mv_%s_1" % a)
		if a == "slam":
			while K.t < K.T+K.beat.spb+.01:
				await sh.get_tree().process_frame
			await snap("at_mv_%s_2" % a)
func sing(q: Array) -> void:
	var s: Strophe = m.qte_ui.st
	K.tries = int(q[1])%2
	K.song()
	var miss: bool = q.size() > 4 and q[4] == "miss"
	var i := 0
	for z in q[3].split(","):
		var fin_: bool = z.begins_with("f")
		while true:
			await sh.get_tree().process_frame
			for n in s.all_():
				if n.q < 0 and not n.on and s.beat.pos >= float(n.t)-.02 and not (miss and int(n.i)%3 == 1) and not (n.has("fin") and s.beat.pos < float(n.t)+.12):
					s.poke(3)
			if K.mode in ["turn","dead"] or z == "f3" and K.mode == "blow":
				break
			if not fin_ and (s.beat.pos-(float(s.N[0].t)-float(s.N[0].b)*s.beat.spb))/s.beat.spb >= float(z)-.05/s.beat.spb:
				break
			if fin_ and z != "f3" and not s.fin.is_empty() and s.beat.pos-float(s.fin.t) >= {"f0":-1.0,"f1":-.25,"f2":.02}[z]*s.beat.spb:
				break
		if z == "f3":
			await sh.w(16)
		await snap("at_song_%s_%d" % [q[1],i])
		i += 1
