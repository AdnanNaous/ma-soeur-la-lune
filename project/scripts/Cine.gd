class_name Cine extends Node
## In-engine cinematics: camera moves over live dioramas with captions, sound and a skip button.
var m: Node
var st: Stage
var skip := false
var on := false
func cap(t: String, d: float) -> void:
	m.dlg.caption(t,d)
func wait(s: float) -> bool:
	var e := 0.0
	if G.bot:
		s = .05
	while e < s and not skip:
		await get_tree().process_frame
		e += get_process_delta_time()
	return skip
func shot(f: Callable, fade := .5) -> void:
	if skip:
		return
	# between two shots the old picture dissolves into the new one, brightest parts last
	var diss: bool = st != null and m.blkt < .5 and DisplayServer.get_name() != "headless"
	if diss:
		await RenderingServer.frame_post_draw
		m.pm.set_shader_parameter("prev",ImageTexture.create_from_image(m.vp.get_texture().get_image()))
		m.pm.set_shader_parameter("xf",1.0)
	else:
		m.black(1.0,fade)
		await wait(fade)
	if st:
		st.queue_free()
		st = null
	st = Stage.new()
	m.vp.add_child(st)
	st.view = m.lsize
	f.call(st)
	await get_tree().process_frame
	await get_tree().process_frame
	m.black(0.0,fade)
	if diss:
		var tw := create_tween()
		tw.tween_method(func(v: float): m.pm.set_shader_parameter("xf",v),1.0,0.0,1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
func play(n: String) -> void:
	on = true
	skip = false
	m.skip_btn.visible = true
	var wv: bool = m.world != null and m.world.visible
	m.black(1.0,.35)
	await get_tree().create_timer(.4).timeout
	m.hide_world(true)
	m.mem(1.0 if n.begins_with("memory") else .15)
	match n:
		"intro":
			await intro()
		"memory1":
			await memory1()
		"memory2":
			await memory2()
		"memory3":
			await memory3()
	m.pm.set_shader_parameter("xf",0.0)
	m.dlg.caption("",0)
	m.skip_btn.visible = false
	m.black(1.0,.4)
	await get_tree().create_timer(.45).timeout
	if st:
		st.queue_free()
		st = null
	m.mem(0.0)
	if n != "intro":
		m.hide_world(false)
		Snd.cur = "x"
		Snd.music(World.ZN[m.world.zone].mus,2.0)
	await get_tree().process_frame
	m.black(0.0,.7)
	on = false
	await get_tree().create_timer(.3).timeout
func intro() -> void:
	Snd.music("title",2.0)
	Snd.ambience("amb_lake",1.0)
	await shot(func(s: Stage): s.base(Vector2(.5,.42),620,"lake"); s.forest(-2,3,1.0); s.hill(); s.grass(-2200,2200,36,30,90,4,0,5,.3,.5); s.fx("dust"); s.fx("leaf",Vector2(300,-560)); s.start_cam(Vector2(-140,-420),1.18); s.zv = .035; s.pan_v = Vector2(34,8))
	cap("Saint-Lune, winter of 1893.",2.6)
	if await wait(3.0):
		return
	cap("The moon has not set for nine nights.",2.8)
	if await wait(3.2):
		return
	await shot(func(s: Stage): s.base(Vector2(.60,.40),760,"lake"); s.forest(-2,12,.8,1100); s.ice(); s.A["lan"] = s.actor("e","elodie",-70,1,"idle",10); s.A.lan = s.actor("m","margaux",60,-1,"idle",11,true); s.fx("snow",Vector2(500,-760),12); s.shaft(s,250,-1150,560,1300,.30,.7,-5); s.fogq(s,-3000,3000,60,300,.6,Color(.070,.093,.135),Color(.105,.135,.205),2.0,7); s.start_cam(Vector2(-20,-210),1.30); s.zv = .05)
	cap("My sister Élodie was afraid of the dark.",2.8)
	if await wait(3.1):
		return
	cap("So I told her the moon was our sister too.",2.8)
	if await wait(3.0):
		return
	Snd.play("ice_crack",3)
	FX.shake(.8)
	FX.buzz(90,1.0)
	st.A.ice.material.set_shader_parameter("crack",1.0)
	st.A.e.play("hit",10,false) if st.A.e.A.anims.has("hit") else null
	if await wait(.8):
		return
	Snd.play("ice_break",4)
	FX.shake(1.0)
	FX.buzz(200,1.0)
	FX.burst("ice",st.fxroot,Vector2(0,-4),20,90)
	m.lens.frost_on = true
	m.lens.blood(.7)
	st.zv = 1.6
	if await wait(.42):
		return
	m.black(1.0,.02)
	Snd.play("splash",4)
	Snd.music("",.3)
	Snd.duck = 1.0
	if await wait(1.5):
		return
	cap("She is gone. The whole village knows where.",2.6)
	if await wait(2.9):
		return
	cap("Not one of them will say it to my face.",2.6)
	Snd.play("sob",-4)
	if await wait(2.9):
		return
func memory1() -> void:
	Snd.music("memory",1.0)
	await shot(func(s: Stage): s.base(Vector2(.30,.34),420,"village"); s.forest(-2,7,.7,500); s.hill("village"); var h := s.prop("house_b",190,-22,1.05,-14); s.emis("house_b",h,1.1); s.lamp_light(60,-170,420,1.0,Color(1,.62,.32),false); s.actor("e","elodie",60,-1,"idle",10); s.actor("m","margaux",-60,1,"interact",9,false,6); s.fx("dust"); s.start_cam(Vector2(-10,-190),1.45); s.zv = .03)
	cap("Six notes, every night, until she slept.",3.0)
	if await wait(1.2):
		return
	var gl: Array = []
	var P := [1,2,3,4,6]
	for i in 6:
		var k: int = World.MEL[i]
		var g := World.Glyph.new()
		g.phase = P[k]
		g.r = 20
		g.lit = 1.0
		g.position = Vector2(-160+i*64,-330)
		g.z_index = 30
		st.add_child(g)
		g.pulse()
		Snd.play("mbox_%d" % (k+1),2,1.0,0.0)
		if await wait(.62):
			return
	if await wait(1.8):
		return
	cap("\"Hold my hand until it's over,\" she'd say. So I did.",3.2)
	if await wait(3.4):
		return
func memory2() -> void:
	Snd.music("memory",1.0)
	await shot(func(s: Stage): s.base(Vector2(.72,.30),440,"village"); s.forest(-2,17,.7,600); s.hill("village"); var h := s.prop("house_a",-260,-22,1.0,-14); s.emis("house_a",h,1.0); var l := s.prop("lamppost",250,-8,1.0,-5); s.emis("lamppost",l,1.2); s.lamp_light(236,-355,560,1.2); s.actor("m","margaux",-70,1,"interact",10,false,6); s.actor("e","elodie",90,-1,"talk",12); s.fx("snow",Vector2(400,-760),12); s.start_cam(Vector2(10,-200),1.40); s.zv = .035)
	cap("\"You were going to leave without telling me.\"",2.8)
	if await wait(3.0):
		return
	cap("\"I was going to tell you tonight, at the lake.\"",2.8)
	if await wait(3.0):
		return
	cap("\"Then go. Let the moon have you.\"",2.8)
	FX.shake(.3)
	Snd.play("sting",-6)
	if await wait(3.0):
		return
	st.A.e.play("walk",22)
	st.A.e.face = 1
	st.create_tween().tween_property(st.A.e,"position:x",760.0,4.0)
	cap("She ran. I counted to nine before I went after her.",3.4)
	if await wait(3.8):
		return
func mourners(s: Stage) -> void:
	for q in [["watchman",-210,1],["bastien",-330,1],["corbeau",250,-1],["watchman",370,-1],["elodie",96,-1]]:
		s.actor(q[0]+str(q[1]),q[0],q[1],q[2],"idle",9,false,2)
	s.A["elodie96"].play("kneel",10,false)
func memory3() -> void:
	Snd.music("chapel",1.0)
	await shot(func(s: Stage): s.base(Vector2(.34,.30),520,"chapel"); s.forest(-2,27,.7,700); s.hill(); var h := s.prop("chapel",420,-26,.92,-15); s.emis("chapel",h,1.2); s.lamp_light(420,-600,700,.7,Color(.55,.72,1),false); s.grass(-1600,1600,34,22,60,4,0,8,.4,.6); s.prop("cross",0,-6,1.0,-3); mourners(s); s.fx("leaf",Vector2(300,-560)); s.start_cam(Vector2(0,-230),1.12); s.zv = .05)
	Snd.play("bell_1",2,.8,0)
	cap("The chapel bell rang nine strokes.",2.8)
	if await wait(2.6):
		return
	Snd.play("bell_1",2,.8,0)
	cap("I heard them. I was somewhere very cold, and I counted.",3.2)
	if await wait(3.2):
		return
	Snd.play("bell_1",3,.8,0)
	cap("Élodie is there. Élodie is kneeling.",2.8)
	if await wait(2.8):
		return
	Snd.play("sting",-2)
	FX.shake(.3)
	cap("Then whose grave is it?",2.6)
	st.zv = .5
	if await wait(2.2):
		return
