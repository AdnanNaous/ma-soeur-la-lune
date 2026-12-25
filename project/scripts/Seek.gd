class_name Seek extends Node2D
## They played this every winter. The house goes dark, somebody hums, and she has to be found three times.
## The humming is the only map. The last place is the one she did not want to look in.
const U := -470.0
const AT := [Vector2(27340,U),Vector2(27590,0),Vector2(28040,U)]
const WRONG := [["w_shelf",Vector2(27230,0),"Look behind"],["w_desk",Vector2(28310,U),"Look under"],["w_door",Vector2(27110,0),"Look outside"],["w_bal",Vector2(27110,U),"Look outside"],["w_pic",Vector2(27700,U),"Look behind"]]
var w: World
var hum: AudioStreamPlayer
var leak: Sprite2D
var tried := {}
var n_wrong := 0
var t := 0.0
var dim := 0.0
var held := 0.0            # she holds her breath: after a wrong guess there is no map for a while
func on() -> bool:
	return G.flag("hide_on") and not G.flag("hide_done")
func step() -> int:
	return clampi(int(G.d.get("hide_i",0)),0,2)
func build() -> void:
	for q in w.inters:
		if q.id in ["clock","bed","desk","home_out","bal_out","p1","p2","hearth","cellar"]:
			# while they play, the house is only places to hide
			var c0: Callable = q.c
			q.c = func(): return not on() and (not c0.is_valid() or c0.call())
	for i in 3:
		var k := i
		w.inter("seek%d" % i,AT[i],78,["Open","Open","Look under"][i],func(): await found(k),func(): return on() and step() == k)
		w.inter("seekn%d" % i,AT[i]+Vector2(6,0),70,["Open","Open","Look under"][i],func(): await wrong("s%d" % k),func(): return on() and step() != k and not tried.has("s%d" % k))
	for q in WRONG:
		var z: Array = q
		w.inter(z[0],z[1],70,z[2],func(): await wrong(z[0]),func(): return on() and not tried.has(z[0]))
	w.trig("hide",28250,28480,func(): await start(),func(): return G.flag("letter_done") and not G.flag("hide_on") and w.pl.position.y < -300 and not G.main.busy)
	leak = FX.glow(Color(.80,.88,1.0,.0),90)
	leak.z_index = -6
	w.add_child(leak)
func start() -> void:
	w.lock()
	G.set_flag("hide_on")
	G.d["hide_i"] = 0
	w.dread.silence(400.0)
	Snd.music("",.3)
	Snd.play("flare_empty",-2,.6)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	await G.main.dlg.play("hide0")
	w.lock(false)
	G.main.hud.quest_t = 6.0
	G.save()
func place() -> void:
	if hum == null:
		hum = AudioStreamPlayer.new()
		hum.bus = "SFX"
		hum.volume_db = -50
		add_child(hum)
		hum.stream = Snd.st("hum",true)
	if not hum.playing:
		hum.play()
func wrong(k: String) -> void:
	tried[k] = true
	n_wrong += 1
	held = 4.0+minf(3.0,n_wrong)
	Snd.play("creak",-4,.8)
	w.pl.act.play("interact",26,false)
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	Snd.play("whisper_%d" % (n_wrong%2),-1,.9)
	G.main.hud.say(["Cold.","Colder.","You are not even trying.","You never found me by yourself."][mini(n_wrong-1,3)],w.pl.position+Vector2(0,-240),3.0)
	FX.fear = maxf(FX.fear,.4)
func found(k: int) -> void:
	w.lock()
	tried = {}
	held = 0.0
	if hum:
		hum.stop()
	w.pl.act.play("interact",22,false)
	Snd.play("creak",0,.7)
	await get_tree().create_timer(.05 if G.bot else 1.1).timeout
	await G.main.dlg.play("hide%d" % (k+1))
	if k < 2:
		G.d["hide_i"] = k+1
		w.lock(false)
		G.save()
		Snd.at("step_wood_1",AT[k+1],-2,1.3)
		await get_tree().create_timer(.05 if G.bot else .28).timeout
		Snd.at("step_wood_3",AT[k+1],-3,1.35)
		return
	G.main.dark(1.0,.4)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	G.set_flag("hide_done")
	leak.modulate.a = 0.0
	G.main.dark(0.0,1.4)
	Snd.cur = "x"
	Snd.music("memory",2.0)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	await G.main.dlg.play("hide4")
	G.shard("hide")
	w.lock(false)
	G.save()
func _process(dt: float) -> void:
	t += dt
	var go = on() and w.zone == "house"
	dim = move_toward(dim,1.0 if go else 0.0,dt*.7)
	if dim > .001 and w.zone == "house":
		RenderingServer.global_shader_parameter_set("amb",World.ZN.house.amb*Color(1.0-.62*dim,1.0-.60*dim,1.0-.48*dim))
	if dim > .001 or go:
		# lamps and hearth shrink to almost nothing, except the one in her hand
		for l in w.amb_l:
			if l.position.x > 26900 and l.position.x < 29100:
				l.energy = float(l.get_meta("e",1.0))*(1.0-.86*dim)
	if not go:
		if hum and hum.playing:
			hum.stop()
		leak.modulate.a = move_toward(leak.modulate.a,0.0,dt)
		return
	if G.main.busy or not w.pl.ctl:
		return
	place()
	held = maxf(0.0,held-dt)
	if held > 0:
		hum.volume_db = -60.0
		leak.modulate.a = move_toward(leak.modulate.a,0.0,dt)
		return
	var p: Vector2 = AT[step()]
	var d = w.pl.position-p
	var far := absf(d.x)+absf(d.y)*1.5
	hum.volume_db = lerpf(-3.0,-30.0,clampf(far/1300.0,0,1))
	hum.pitch_scale = 1.0-.04*step()
	# for ears that cannot hear it: a thread of light in the crack of the door
	leak.position = p+Vector2(0,-90 if step() != 2 else -24)
	leak.modulate.a = (.22+.16*sin(t*1.7))*(1.0-clampf(far/900.0,0,1))
