class_name Cine extends Node
## In-engine cinematics: camera moves over live dioramas with captions, sound and a skip button.
var m: Node
var st: Stage
var skip := false
var on := false
var pics: Pics
func _ready() -> void:
	pics = Pics.new()
	m.cl(15).add_child(pics)
func pic(n: String, o := {}) -> Pics.Pic:
	var p := pics.open(n,o)
	m.black(0.0,.6)
	return p
## one line, held for as long as it takes to read
func line(t: String, d := 0.0) -> bool:
	var s := d if d > 0 else 1.5+t.length()*.058
	cap(t,s-.35)
	return await wait(s)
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
	await m.settle(30)
	m.black(0.0,fade)
	if diss:
		var tw := create_tween()
		tw.tween_method(func(v: float): m.pm.set_shader_parameter("xf",v),1.0,0.0,1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
func play(n: String) -> void:
	if not await m.unpaused():
		return
	on = true
	skip = false
	m.skip_btn.visible = true
	m.black(1.0,.35)
	await get_tree().create_timer(.4).timeout
	m.hide_world(true)
	m.mem(.15)
	match n:
		"intro":
			await intro()
		"ice":
			await ice()
		"end":
			await end()
		"memory1":
			await memory1()
		"memory2":
			await memory2()
		"memory3":
			await memory3()
		"keeper2","keeper3":
			await keeper(n)
	m.pm.set_shader_parameter("xf",0.0)
	m.dlg.caption("",0)
	m.skip_btn.visible = false
	m.black(1.0,.4)
	await get_tree().create_timer(.45).timeout
	if st:
		st.queue_free()
		st = null
	pics.close(.01)
	m.mem(0.0)
	if n == "end":
		on = false
		return
	if not n in ["intro","ice"]:
		m.hide_world(false)
		if not n.begins_with("keeper"):      # the fight has its own music and starts it itself
			Snd.cur = "x"
			Snd.music(World.ZN[m.world.zone].mus,2.0)
	await m.settle()
	m.black(0.0,.7)
	on = false
	await get_tree().create_timer(.3).timeout
## is there a film of this name? (Keeper.gd asks)
func has(n: String) -> bool:
	return Pics.film(n) != ""
## the Keeper between two rounds of the last fight: a film without words
func keeper(n: String) -> void:
	if Pics.film(n) == "":
		return
	pic(n,{"fade":.5})
	Snd.play("ice_crack" if n == "keeper2" else "ice_break",2,.7)
	if await wait(2.7 if n == "keeper2" else 1.2):
		return
	FX.buzz(260,1.0)
	FX.shake(.4)
	await wait(3.0 if n == "keeper2" else 4.4)
func star(ci: CanvasItem, p: Vector2, r: float, a: float, c := Color(.86,.93,1.0)) -> void:
	## a soul: a small hard light in a wide soft one
	var tx := FX.tex("light")
	for q in [[9.0,.16],[4.2,.34],[1.7,.9]]:
		var w: float = r*q[0]
		ci.draw_texture_rect(tx,Rect2(p-Vector2(w,w),Vector2(w,w)*2.0),false,Color(c.r,c.g,c.b,a*q[1]))
	ci.draw_circle(p,r*.34,Color(1,1,1,a),true,-1,true)
	for i in 4:
		var d := Vector2.from_angle(i*PI*.5+.2*sin(FX.t))*r*(2.6+.5*sin(FX.t*9.0+i))
		ci.draw_line(p,p+d,Color(1,1,1,a*.5),1.6,true)
func path(u: float) -> Vector2:
	# the way it falls: slow at first, then all at once, into the one lit window
	var a := Vector2(1330,-160)
	var b := Vector2(1010,260)
	var c := Vector2(662,698)
	return a.lerp(b,u).lerp(b.lerp(c,u),u)
func intro() -> void:
	Snd.music("",1.0)
	Snd.ambience("amb_wood",1.0)
	var p := pic("s_fall",{"dur":15.0,"z0":1.34,"z1":1.06,"p0":Vector2(0,250),"p1":Vector2(0,0),"draw":func(ci: Control, q): if not q.vid: fall_draw(ci,q)})
	if await line("Nine nights ago the moon turned red, and stopped.",3.6):
		return
	Snd.play("fall",2)
	if await line("That night, something fell out of the sky.",4.6):
		return
	if await line("It was small. It was cold.",3.0):
		return
	if await line("It was looking for someone.",2.6):
		return
	Snd.play("glass" if Snd.cache.has("glass") else "ice_crack",-4,1.6)
	FX.buzz(160,.8)
	m.flash(1.6)
	if await wait(.5):
		return
	p.o["hit"] = true
	Snd.play("heartbeat",2)
	if await wait(1.6):
		return
func fall_draw(ci: Control, q) -> void:
	var u := clampf((q.t-3.6)/8.9,0,1)
	if u <= 0.0:
		return
	var w: Vector2 = q.at(Vector2(662,698))
	if u >= 1.0:
		star(ci,w,30.0+4.0*sin(FX.t*5.0),.75,Color(.80,.90,1.0))
		return
	var e := pow(u,1.5)
	for i in 34:
		var v := maxf(0.0,e-i*.0062*(1.0+e*2.0))
		var z: Vector2 = q.at(path(v))
		var k := 1.0-i/34.0
		ci.draw_circle(z+Vector2(sin(i*2.1+FX.t*3.0),cos(i*1.7))*i*.22,1.0+7.0*k*k,Color(.74,.86,1.0,.40*k),true,-1,true)
	star(ci,q.at(path(e)),13.0+7.0*e,1.0)
func memory1() -> void:
	Snd.music("memory",1.0)
	pic("s_bed",{"dur":12.0,"z0":1.16,"z1":1.05,"p0":Vector2(-60,20),"p1":Vector2(30,0),"draw":func(ci: Control, q): notes_draw(ci,q)})
	if await line("We slept in one bed until I was twelve.",3.2):
		return
	cap("Six notes, every night. Then she could sleep.",5.6)
	for i in 6:
		var k: int = World.MEL[i]
		notes.append([k,FX.t])
		Snd.play("mbox_%d" % (k+1),2,1.0,0.0)
		if await wait(.72):
			return
	if await wait(1.6):
		return
	if await line("\"Hold my hand until the dark is over.\" So I did.",4.0):
		return
var notes: Array = []
func notes_draw(ci: Control, q) -> void:
	var P := [1,2,3,4,6]
	for i in notes.size():
		var u: float = FX.t-notes[i][1]
		var o: Vector2 = q.at((Vector2(1585,655) if q.vid else Vector2(1500,770))+Vector2(sin(u*1.3+i)*26.0-i*4,-u*86.0-i*10.0))
		World.draw_moon(ci,o,19,P[notes[i][0]],Color(1,.90,.68,clampf(u*4.0,0,1)*clampf(3.4-u,0,1)))
func memory2() -> void:
	Snd.music("memory",1.0)
	pic("s_quarrel",{"dur":15.0,"z0":1.02,"z1":1.10,"p0":Vector2(40,96),"p1":Vector2(-20,70)})
	if await line("\"You were going to leave me. You wrote it down.\"",3.6):
		return
	if await line("\"I wanted to tell you tonight. At the lake.\"",3.4):
		return
	Snd.play("paper",0)
	if await line("\"Then go! I hope the moon keeps you!\"",3.2):
		return
	FX.shake(.3)
	Snd.play("sting",-6)
	if await line("She ran. I counted to nine. Then I ran after her.",4.0):
		return
func memory3() -> void:
	Snd.music("chapel",1.0)
	pic("s_grave",{"dur":15.0,"z0":1.02,"z1":1.20,"p0":Vector2(0,24),"p1":Vector2(0,-30)})
	Snd.play("bell_1",2,.8,0)
	if await line("The bell rang nine times.",2.8):
		return
	Snd.play("bell_1",2,.8,0)
	if await line("Everyone was there. Nobody looked up.",3.0):
		return
	Snd.play("bell_1",3,.8,0)
	if await line("Élodie was there. I saw her cry.",3.0):
		return
	Snd.play("sting",-2)
	FX.shake(.3)
	if await line("Then whose grave is it?",3.2):
		return
func ice() -> void:
	## the truth, seen from below
	Snd.music("memory",1.0)
	Snd.play("splash",2,.8)
	pic("s_ice",{"dur":23.0,"z0":1.24,"z1":1.02,"p0":Vector2(0,110),"p1":Vector2(0,-40)})
	if await line("She ran out on the ice. It broke.",3.2):
		return
	if await line("I jumped in after her.",2.8):
		return
	Snd.play("ice_crack",-4,.7)
	if await line("I found her in the dark. I pushed her up.",3.4):
		return
	if await line("The moon was in the hole. It was white.",3.0):
		return
	if await line("Then it was red.",2.4):
		return
	if await line("I did not come up.",3.6):
		return
func end() -> void:
	## she does not pull her sister out. She goes in with her
	Snd.music("",.6)
	Snd.ambience("",1.0)
	m.black(1.0,.01)
	Snd.play("ice_break",4)
	FX.buzz(240,1.0)
	if await wait(1.0):
		return
	Snd.play("splash",4,.8)
	Snd.music("outro",3.0)
	if await line("Élodie broke the ice with her hands.",3.4):
		return
	pic("s_two",{"dur":22.0,"z0":1.10,"z1":1.0,"p0":Vector2(0,-60),"p1":Vector2(0,-110),"fade":2.4})
	if await line("She was not strong enough to pull me out.",3.6):
		return
	if await line("So she held on.",3.0):
		return
	if await line("\"Are you afraid?\"",2.6):
		return
	if await line("\"No. It is not dark.\"",3.2):
		return
	if await line("\"Then hold my hand until it is over.\"",4.2):
		return
	Snd.play("rise",2)
	pic("s_rise",{"dur":18.0,"z0":1.04,"z1":1.26,"p0":Vector2(0,-90),"p1":Vector2(0,210),"fade":3.0,"draw":func(ci: Control, q): if not q.vid: rise_draw(ci,q)})
	if await wait(4.0):
		return
	if await line("On the ninth night, the red went out of the moon.",4.4):
		return
	if await line("It was white, and it moved.",3.4):
		return
	if await line("Two lights went up, where one had come down.",5.2):
		return
	m.black(1.0,2.4)
	if await wait(2.6):
		return
func rise_draw(ci: Control, q) -> void:
	var u := clampf((q.t-1.2)/13.0,0,1)
	var e := u*u*(3.0-2.0*u)
	for s in [-1.0,1.0]:
		var y := lerpf(1004.0,190.0,e)
		var x = 960.0+s*(70.0*(1.0-e)+16.0)*cos(u*9.0+(0.0 if s < 0 else .4))
		for i in 26:
			var v := maxf(0.0,e-i*.007)
			ci.draw_circle(q.at(Vector2(960.0+s*(70.0*(1.0-v)+16.0)*cos((u-i*.012)*9.0+(0.0 if s < 0 else .4)),lerpf(1004.0,190.0,v))),5.0*(1.0-i/26.0),Color(.80,.90,1.0,.30*(1.0-i/26.0)),true,-1,true)
		star(ci,q.at(Vector2(x,y)),lerpf(16.0,7.0,e),minf(1.0,u*8.0),Color(1,.86,.62) if s > 0 else Color(.82,.91,1.0))
