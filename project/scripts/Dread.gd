class_name Dread extends Node2D
## Nothing in here jumps. Things are said from places nobody can stand, rooms are not quite as she left them,
## somebody is at the edge of the picture until you look, and a tone you never noticed stops.
var w: World
var hum_: AudioStreamPlayer      # the tone under everything
var hv := -70.0
var rest := 6.0                  # seconds of real silence before it creeps back
var words: Array = []            # [Label, texts, i, seen]
var hums: Array = []             # [Vector2, reach, AudioStreamPlayer, spent]
var loops := 0
var loop_n: Node2D = null
# id, x from, x to, where it is said, the words, sound, volume, pitch, condition
var SAY := [
	["well",2180.0,2420.0,Vector2(2300,-40),"Margaux? Are you coming up?","child",-9.0,.8,func(): return G.has("key") or G.flag("inn_up")],
	["wall",20040.0,20260.0,Vector2(20420,-210),"Can you hear me? I am knocking.","knock",-3.0,.9,Callable()],
	["wall2",24020.0,24300.0,Vector2(23700,-190),"You always walk past this wall.","whisper_1",-2.0,.8,func(): return G.flag("beam")],
	["roofs",35600.0,35900.0,Vector2(35980,-420),"We can see your feet from down here.","whisper_0",-2.0,.7,Callable()],
	["road",5960.0,6260.0,Vector2(5560,-160),"Margaux! That is not the way!","hum_wrong",-8.0,1.1,Callable()],
	["graves",7420.0,7600.0,Vector2(7300,-60),"Move over. I am cold too.","breath",-2.0,.9,Callable()],
	["tower",53900.0,54200.0,Vector2(53700,-560),"I tried it on. It fits you better.","mimic_0",-6.0,1.1,Callable()]]
func build() -> void:
	hum_ = AudioStreamPlayer.new()
	hum_.bus = "Amb"
	hum_.volume_db = -70
	add_child(hum_)
	for q in SAY:
		var z: Array = q
		w.trig("say_"+z[0],z[1],z[2],func(): say(z),func(): return calm() and (not (z[8] as Callable).is_valid() or z[8].call()))
	# the last seen place is behind you: a figure on the rim of the picture
	for q in [["e1",1880.0,"watchman"],["e2",3560.0,"elodie"],["e3",6640.0,"weeper"],["e4",20720.0,"watchman"],["e5",23560.0,"elodie"],["e6",35160.0,"watchman"],["e7",38300.0,"weeper"],["e8",52700.0,"elodie"],["e9",9300.0,"elodie"]]:
		var z: Array = q
		w.trig(z[0],z[1],z[1]+140.0,func(): rim(z[2]),func(): return calm())
	# upstairs, somebody walks. Downstairs, somebody moves the table
	w.trig("over",27330,27640,func(): await overhead(),func(): return calm() and w.pl.position.y > -200 and not G.flag("letter_done"))
	w.trig("under",27640,27900,func(): await below(),func(): return calm() and w.pl.position.y < -300 and not w.seek.on())
	w.trig("sheetbed",27950,28130,func(): bed(),func(): return calm() and w.pl.position.y < -300 and G.flag("hide_done"))
	# one stretch of the dark that is longer than it is
	w.trig("loop",Deep.S0+620.0,Deep.S0+700.0,func(): await again(),func(): return G.flag("spirit_in") and w.pl.is_on_floor() and loops < 2,false)
	# a funeral, on the road behind the trees
	w.trig("walkers",6180.0,6420.0,func(): await funeral(),func(): return calm())
	# she hums, and stops exactly when you are close enough to be sure
	for q in [[Vector2(4700,-140),"hum"],[Vector2(8060,-120),"hum_wrong"],[Vector2(22380,-160),"hum"],[Vector2(37200,-140),"hum_wrong"],[Vector2(29980,-520),"hum"]]:
		hums.append([q[0],460.0,null,false,q[1]])
	# what is written on the walls is not finished
	var M := {"she looked up":["she looked up","she looked down","she is looking at you"],"wake up":["wake up","you did not wake up"],"DON'T LOOK AWAY":["DON'T LOOK AWAY","LOOK AWAY"],"it still has her face":["it still has her face","it still has your face"],"there are two of us now":["there are two of us now","there are three of us now"],"4 5 3 1 2 3":["4 5 3 1 2 3"]}
	for c in w.get_children():
		if c is Label:
			for key in M:
				if c.text == key or c.text == I18n.tr_text(key):
					words.append([c,M[key],0,false])
					break
func calm() -> bool:
	return w.fight == null and w.gaze.ph == 0 and not G.main.busy and w.pl.ctl
func say(z: Array) -> void:
	silence(randf_range(16.0,28.0))
	Snd.at(z[5],z[3],z[6],z[7])
	await get_tree().create_timer(.7).timeout
	G.main.hud.say(z[4],z[3],4.6)
	FX.fear = maxf(FX.fear,.35)
func silence(s: float) -> void:
	## the only sting in the game: something you did not know you were hearing is gone
	hv = -70.0
	hum_.volume_db = -70.0
	rest = s
func rim(who: String) -> void:
	var r := Rim.new()
	r.w = w
	r.who = who
	w.add_child(r)
func overhead() -> void:
	## seven steps across the ceiling, from the door to the bed. Then the bed
	silence(30.0)
	for i in 7:
		Snd.at("step_wood_%d" % (i%4),Vector2(27420.0+i*92.0,-470),-3,.78)
		FX.burst("dust",w.fxroot,Vector2(27420.0+i*92.0,-448),6,3)
		await get_tree().create_timer(.05 if G.bot else .62).timeout
	Snd.at("creak",Vector2(28040,-470),-2,.6)
	await get_tree().create_timer(.05 if G.bot else 1.4).timeout
	if w.zone == "house":
		G.main.hud.say("Is it still your turn to count?",Vector2(28040,-500),4.4)
func below() -> void:
	silence(24.0)
	Snd.play("drag",-3)
	var h := Set3.here(w)
	if h:
		h.shift("table",Vector3(-5.4,0,.35))      # the table stands in front of the door now
		h.turn("pic1",Vector3(8.95,2.35,0),PI)    # and the thin moon hangs the other way up
	await get_tree().create_timer(.05 if G.bot else 2.4).timeout
	if w.zone == "house":
		Snd.play("knock",-8,.8)
func bed() -> void:
	## her bed is made. Somebody is in it, the way children hide
	var s = w.prop("corpse_sheet",28040,-516,.72,-8,true,0.0,1.6)
	if Set3.here(w):
		Set3.here(w).pin(s,-1.7)
	Snd.at("creak",Vector2(28040,-480),-6,.7)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	G.main.hud.say("I was only sleeping.",Vector2(28040,-640),4.2)
	while is_instance_valid(s) and absf(w.pl.position.x-28040.0) < 620.0 and w.zone == "house":
		await get_tree().create_timer(.3).timeout
	if is_instance_valid(s):
		s.queue_free()
func funeral() -> void:
	silence(60.0)
	Snd.music("",2.0)
	var f := Walkers.new()
	f.w = w
	f.x0 = w.pl.position.x+w.view.x/w.cam_z*.5+60.0
	w.add_child(f)
	await get_tree().create_timer(.05 if G.bot else 7.0).timeout
	if w.zone in ["wood","chapel"]:
		G.main.dlg.caption("Four men carry a box. They walk slowly, so that it does not knock.",4.6)
	await get_tree().create_timer(.05 if G.bot else 9.0).timeout
	if w.zone in ["wood","chapel"] and is_instance_valid(f):
		G.main.dlg.caption("It is so light. There is nobody in it.",4.2)
	await get_tree().create_timer(.05 if G.bot else 12.0).timeout
	if w.zone in ["wood","chapel"] and w.fight == null:
		Snd.cur = "x"
		Snd.music(World.ZN[w.zone].mus,4.0)
func again() -> void:
	## the flame blinks, and the floor behind you is the floor in front of you
	loops += 1
	var pl = w.pl
	silence(40.0)
	pl.act.lantern_on = false
	G.main.dark(1.0,.05)
	Snd.play("flare_empty",-6,.7)
	await get_tree().create_timer(.05 if G.bot else .45).timeout
	if pl.st == "dead":       # she fell in this very moment: the floor does not move under a body
		G.main.dark(0.0,.3)
		return
	var vx = pl.velocity
	pl.place(Vector2(Deep.S0+150.0,w.gy(Deep.S0+150.0)-4.0))
	pl.velocity = vx
	w.snap_cam()
	if loop_n:
		loop_n.queue_free()
	loop_n = Node2D.new()
	w.add_child(loop_n)
	var x := Deep.S0+395.0
	var b = w.prop("bed",x,w.gy(x)-4,.92,-9,false,0.0,1.25,false,loop_n)
	b.modulate = Color(.9,.92,1.0)
	if loops > 1:
		w.prop("corpse_sheet",x,w.gy(x)-46,.84,-8,false,0.0,1.6,false,loop_n)
	w.lamp_light(x+120.0,-150,230,.34,Color(.60,.72,1.0),false)
	await get_tree().create_timer(.05 if G.bot else .25).timeout
	G.main.dark(0.0,.12)
	pl.act.lantern_on = true
	await get_tree().create_timer(.05 if G.bot else 1.1).timeout
	G.main.hud.say(["My bed. It is wet.","There is somebody in my bed."][mini(loops-1,1)],Vector2(x,-260),4.0,Color(.90,.90,.96))
	Snd.at("breath",Vector2(x,-60),-4 if loops > 1 else -12,.85)
func _process(dt: float) -> void:
	if w.pl == null:
		return
	var play: bool = G.main.playing and not G.main.busy and w.fight == null and not w.zone in ["lake","black"]
	rest = maxf(0.0,rest-dt)
	# it takes half a minute to arrive, so nobody ever hears it begin
	var to := -13.0 if play and rest <= 0 and w.pl.st != "dead" else -70.0
	hv = move_toward(hv,to,dt*(1.7 if to > hv else 30.0))
	if hv > -60.0 and not hum_.playing:
		hum_.stream = Snd.st("under",true)
		hum_.play()
	elif hv < -65.0 and hum_.playing:
		hum_.stop()
	hum_.volume_db = hv
	var x = w.pl.position.x
	for q in words:
		var l: Label = q[0]
		var d: float = absf(l.position.x+150.0-x)
		if d < 420.0 and absf(l.position.y-w.pl.position.y) < 500.0:
			q[3] = true
		elif d > 1500.0 and q[3] and q[2] < q[1].size()-1:
			q[2] += 1
			q[3] = false
			UI.set_label_text(l,str(q[1][q[2]]),G.main.f_it)
			l.text_direction = I18n.control_direction(l.text)
			l.language = "ar" if I18n.contains_arabic(l.text) else "en"
			l.add_theme_font_override("font",I18n.font_for(l.get_theme_font("font"),l.text))
	for q in hums:
		if q[3]:
			continue
		var d: float = w.pl.position.distance_to(q[0])
		if q[2] == null:
			if d < 1500.0 and d > 900.0 and play and G.has("musicbox"):
				q[2] = AudioStreamPlayer.new()
				q[2].bus = "SFX"
				q[2].stream = Snd.st(q[4],true)
				q[2].volume_db = -50
				add_child(q[2])
				q[2].play()
		else:
			q[2].volume_db = lerpf(-6.0,-34.0,clampf((d-q[1])/1000.0,0,1))
			if d < q[1] or not play:
				q[3] = d < q[1]
				q[2].queue_free()
				q[2] = null
				if q[3]:
					silence(20.0)
class Walkers extends Node2D:
	## they pass on the far side of the grass. They do not turn their heads. The last one carries a lantern
	var w: World
	var x0 := 0.0
	var L: Array = []
	var t := 0.0
	var bell := 0
	var a := 0.0
	func _ready() -> void:
		z_index = -3
		for q in [["corbeau",0.0],["watchman",190.0],["watchman",420.0],["watchman",250.0],["watchman",480.0],["elodie",760.0]]:
			var c := Actor.new(q[0],.98)
			add_child(c)
			c.play("walk" if c.A.anims.has("walk") else "idle",11,true,randf()*10.0)
			c.face = -1.0
			c.mat.set_shader_parameter("gain",.95)
			c.mat.set_shader_parameter("rimk",1.3)
			c.mat.set_shader_parameter("rimc",Color(.62,.76,1.0))
			c.set_meta("o",q[1])
			L.append(c)
		var g := FX.glow(Color(1,.70,.40,.55),120)
		g.position = Vector2(-22,-96)
		L[5].add_child(g)
		modulate.a = 0.0
	func _process(d: float) -> void:
		t += d
		var x := x0-t*96.0
		var gone = x+900.0 < w.cam_pos.x-w.view.x/w.cam_z*.5 or not w.zone in ["wood","chapel"]
		a = move_toward(a,0.0 if gone else 1.0,d*.8)
		modulate.a = a
		if gone and a <= 0.0:
			queue_free()
			return
		for c in L:
			var cx: float = x+float(c.get_meta("o"))
			c.position = Vector2(cx,w.gy(cx)-26.0)
		if t > bell*4.4 and bell < 9:
			# nine strokes, one for every night
			bell += 1
			Snd.at("bell_1",Vector2(x+300.0,-200),-7,.52)
		queue_redraw()
	func _draw() -> void:
		var x := x0-t*96.0
		var p := Vector2(x+335.0,w.gy(x+335.0)-26.0-148.0+sin(t*3.6)*2.4)
		var s := sin(t*1.8)*.012
		draw_set_transform(p,s,Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-158,-16),Vector2(-92,-30),Vector2(158,-20),Vector2(158,20),Vector2(-92,30),Vector2(-158,16)]),Color(.022,.024,.038))
		draw_colored_polygon(PackedVector2Array([Vector2(-158,-16),Vector2(-92,-30),Vector2(158,-20),Vector2(158,-13),Vector2(-92,-22),Vector2(-158,-10)]),Color(.15,.19,.30))
		draw_colored_polygon(PackedVector2Array([Vector2(-20,-24),Vector2(-4,-24),Vector2(6,30),Vector2(14,86),Vector2(2,84),Vector2(-8,30)]),Color(.44,.03,.04))
		draw_set_transform(Vector2.ZERO)
class Rim extends Node2D:
	## at the very edge of the frame. Bring it into the picture and there is nothing there
	var w: World
	var who := "watchman"
	var a: Actor
	var t := 0.0
	func _ready() -> void:
		z_index = -3
		a = Actor.new(who,1.0)
		add_child(a)
		a.play("idle",0.001)
		a.mat.set_shader_parameter("gain",.34)
		a.mat.set_shader_parameter("rimk",.55)
		var s: float = w.pl.face
		position.x = FX.cam.x+s*w.view.x/w.cam_z*.475
		position.y = w.gy(position.x,w.pl.position.y)
		if absf(position.y-w.pl.position.y) > 240.0:
			queue_free()
			return
		a.face = -s
		Snd.at("creak",position,-14,.5)
	func _process(d: float) -> void:
		t += d
		var u = w.to_uv(position)
		if u.x > .10 and u.x < .90 and t > .35 or t > 14.0 or G.main.busy:
			queue_free()
