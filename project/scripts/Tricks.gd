extends Node
## dev only (--trick=all or --trick=ledge,dash,...): what a clever player tries, played by script, with a verdict.
## TRICK name OK means the trick does not work. Not part of the exported game.
var m
var w: World
var p: Player
var bad := 0
func f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func hold(a: String, on: bool, v := 1.0) -> void:
	if on:
		Input.action_press(a,v)
	else:
		Input.action_release(a)
func tap(a: String) -> void:
	Input.action_press(a)
	await f(3)
	Input.action_release(a)
func ff(n: int) -> void:
	## time passes, and whoever talks is listened to
	for i in n:
		await get_tree().physics_frame
		if i%4 == 0 and m.dlg.live and m.dlg.ch.is_empty():
			m.dlg.typing = false
			m.dlg.next_.emit()
func free_hands() -> void:
	for a in ["left","right","up","down","jump","dash","strike","flare"]:
		Input.action_release(a)
func say(n: String, ok: bool, s: String) -> void:
	if not ok:
		bad += 1
	print("TRICK %s %s  %s" % [n,"OK" if ok else "WORKS",s])
func at(x: float, y: float, flags := [], items := []) -> void:
	free_hands()
	while m.busy or p.st == "dead" or m.dlg.live:      # the last trick may still be ending
		await talkthrough()
		await f(5)
	for k in flags:
		G.d.flags[k] = true
	for k in items:
		if not k in G.d.items:
			G.d.items.append(k)
	if w.fight != null:
		w.fight.close_()
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.temp:
			e.queue_free()
	m.busy = false
	p.ctl = true
	p.set_state("move")
	p.place(Vector2(x,y))
	w.zone = ""
	w.set_zone(w.zone_at(x),true)
	G.d.hp = G.max_hp()
	p.light = 1.0
	p.inv = 0.0
	Engine.time_scale = 1.0
	await f(20)
func talkthrough() -> void:
	while m.dlg.live or m.qte_ui.live:
		if m.dlg.live:
			m.dlg.typing = false
			m.dlg.next_.emit()
		elif m.qte_ui.live:
			m.qte_ui.finish(false)
		await f(4)
func go(mm) -> void:
	m = mm
	process_mode = Node.PROCESS_MODE_ALWAYS
	while not m.playing:
		await get_tree().process_frame
	w = m.world
	p = w.pl
	await f(60)
	await talkthrough()
	var L := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trick="):
			L = Array(a.substr(8).split(","))
	if L == ["all"]:
		L = get_method_list().map(func(q): return q.name).filter(func(n): return n.begins_with("t_")).map(func(n): return n.substr(2))
	G.d.flags["flare"] = true
	for n in L:
		await call("t_"+n)
		await talkthrough()
		free_hands()
	print("TRICK END  %d of them work" % bad)
	get_tree().quit()
# ------------------------------------------------------------------ fights
func t_mash() -> void:
	## only the strike button, standing still, against the blind man: he must break out of it
	await at(4400,w.gy(4400)-4,["siege_clearing","wood_in"],["brooch"])
	var e := w.enemy(4500,4200,4800,"listener")
	e.temp = true
	e.st = "hunt"
	e.tgt = 4400
	e.ear = 9.0
	var hp0: int = G.d.hp
	for i in 90:
		if not is_instance_valid(e) or not e.alive:
			break
		p.face = signf(e.position.x-p.position.x)
		await tap("strike")
		await f(5)
	say("mash",G.d.hp < hp0,"hearts lost %d, his hp %s" % [hp0-G.d.hp,str(e.hp) if is_instance_valid(e) else "-"])
func t_dash() -> void:
	## the moth step again and again: how much of the time can nothing touch her
	await at(4400,w.gy(4400)-4,["siege_clearing","wood_in"],["brooch"])
	G.d.skills = ["o1","o2","o3"]
	var n := 0
	for i in 360:
		if i%4 == 0:
			hold("dash",true)
		elif i%4 == 2:
			hold("dash",false)
		if i%50 == 0:
			p.face = -p.face
		if p.inv > 0 and p.inv < .32:
			n += 1
		await f(1)
	say("dash",n < 200,"untouchable %d %% of the time" % int(n/3.6))
func t_ledge() -> void:
	## hit an enemy from below a ledge where it cannot answer
	await at(6980,w.gy(6980)-4,["wood_in","siege_clearing","met_corbeau"],["brooch"])
	var e: Shade
	var g0 := w.gy(7205)
	await at(7205,g0-4)
	e = w.enemy(7205,7130,7280,"shade")
	e.temp = true
	e.st = "chase"
	var g := g0
	w.grounds.append({"pts":PackedVector2Array([Vector2(7113,g-165),Vector2(7297,g-165)]),"x0":7113.0,"x1":7297.0,"kind":"stone"})
	e.hy = g-165.0
	await f(10)
	print("   ledge: ",is_instance_valid(e)," ",e.alive if is_instance_valid(e) else "-"," ",e.st if is_instance_valid(e) else "-"," y ",e.position.y if is_instance_valid(e) else 0," her ",p.position)
	var n := 0
	for i in 40:
		if not is_instance_valid(e) or not e.alive:
			break
		hold("up",true)
		await tap("strike")
		hold("up",false)
		await tap("jump")
		await f(6)
		await tap("strike")
		n += 1
		await f(16)
	w.grounds.pop_back()
	say("ledge",is_instance_valid(e) and e.alive or n > 12,"blows from below %d, alive %s" % [n,is_instance_valid(e) and e.alive])
func t_menu() -> void:
	## open the menu in the air: does she fall further, or stand still, or lose the jump
	await at(700,w.gy(700)-4)
	await tap("jump")
	await f(14)
	var y0 := p.position.y
	m.open_menu()
	await f(50)
	var y1 := p.position.y
	if m.menu:
		m.menu.close()
	await f(90)
	say("menu in the air",absf(y1-y0) < 12.0 and p.is_on_floor() and p.ctl and not get_tree().paused,"moved %.0f while paused" % (y1-y0))
func t_gate() -> void:
	## through the crypt gate with nothing on the plate: walk, dash, jump, dash in the air
	await at(21780,-4,["millopen","race","crypt_in"],["brooch"])
	for i in 8:
		hold("right",true)
		await tap("jump")
		await f(10)
		await tap("dash")
		await f(40)
	say("crypt gate, shut",p.position.x < 21900,"x %d" % p.position.x)
	# half open: one weight
	w.crate.position.x = Crypt.PLATE
	await f(60)
	await at(21780,-4)
	for i in 8:
		hold("right",true)
		await tap("dash")
		await f(40)
	say("crypt gate, half open",p.position.x < 21900,"x %d load %d" % [p.position.x,w.crypt.load_])
	w.crypt.rearm()
	w.crate.position = Vector2(20800,-1)
func t_crate() -> void:
	## push the crate past the plate, or into the corner, so that nobody can use it again
	await at(20700,-4,["millopen","race","crypt_in"])
	hold("right",true)
	for i in 700:
		await f(1)
		if w.crate.locked:
			break
	hold("right",false)
	await f(30)
	say("crate runs over the plate",w.crate.locked and absf(w.crate.position.x-Crypt.PLATE) < 30.0,"crate %d" % w.crate.position.x)
	w.crypt.rearm()
	await f(30)
	w.crate.position = Vector2(20800,-1)
	await at(21100,-4)
	hold("left",true)
	await f(400)
	hold("left",false)
	var x := w.crate.position.x
	await at(x-140,-4)
	hold("right",true)
	await f(120)
	hold("right",false)
	say("crate stuck on the left",w.crate.position.x > x+40,"%d -> %d" % [x,w.crate.position.x])
	w.crate.position = Vector2(20800,-1)
func t_weeper() -> void:
	## kill the woman who has to stand on the plinth: she must come back
	await at(23000,-4,["millopen","race","crypt_in","weeper","siege_ossuary"],["brooch"])
	var h := w.crypt.her
	h.reset()
	h.position.x = 23100
	await f(4)
	h.damage(99,p.position)
	await f(120)
	await at(22600,-4)
	await f(480)
	say("kill the crying woman",is_instance_valid(h) and h.alive,"alive %s" % str(is_instance_valid(h) and h.alive))
func t_boat() -> void:
	## the street full of water and the boat in the wrong place: is she ever stuck
	await at(35980,-4,["cist_in"],["brooch"])
	w.cist.calm()
	w.cist.raft.position.x = 36000
	await w.cist.let_in()
	for i in 14:
		hold("right",i%4 < 2)
		hold("left",i%4 >= 2)
		await tap("jump")
		await f(60)
	free_hands()
	var over: float = p.position.y
	for i in 60:
		await f(60)
		if w.cist.tank == 0:
			break
	await f(60)
	say("boat in the wrong place",w.cist.tank == 0 and p.position.y > -30.0 and p.position.y < 30.0 and G.d.hp > 0 and not G.flag("cist_gate"),"highest y %d, tank %d, floor %s, hp %d" % [over,w.cist.tank,p.is_on_floor(),G.d.hp])
	# from the water to the high wheel without the boat
	w.cist.raft.position.x = 35900
	await at(Cistern.HIGH_X-200,-4)
	w.cist.tank = 2
	w.cist.tk = 60.0
	w.cist.lv = Cistern.TOP
	var top := 0.0
	for i in 20:
		hold("right",p.position.x < Cistern.HIGH_X)
		hold("left",p.position.x > Cistern.HIGH_X)
		await tap("jump")
		for q in 24:
			await f(1)
			top = minf(top,p.position.y)
	free_hands()
	say("high wheel without the boat",top > Cistern.LEDGE+10,"highest %d, wheel stands at %d" % [top,Cistern.LEDGE])
	w.cist.calm()
	# through the gate
	await at(37360,-4)
	for i in 8:
		hold("right",true)
		await tap("jump")
		await f(8)
		await tap("dash")
		await f(40)
	say("water gate",p.position.x < 37440 or G.flag("cist_gate"),"x %d" % p.position.x)
func t_bells() -> void:
	## A forgiving answer is intentional: wrong notes alone must never open the veil,
	## progress stays, and no additional enemy is spawned as punishment.
	await at(6900,w.gy(6900)-4,["wood_in","cist_out","siege_clearing","met_corbeau"],["brooch"])
	G.d.flags.erase("bells")
	w.duet.ph = 1
	w.duet.called = 1
	w.duet.sing = -1
	w.duet.i = 0
	w.duet.t = 999.0
	var answer: Array = w.duet.half()
	var wrong := (int(answer[0])+1)%5
	var before := w.alive_near(p.position.x,1500.0)
	for n in 12:
		await w.ring(wrong)
		await f(2)
	say("wrong bells alone",not G.flag("bells") and w.duet.i == 0,"12 wrong strokes")
	await w.ring(int(answer[0]))
	var wrong_next := (int(answer[1])+1)%5
	await w.ring(wrong_next)
	say("wrong bell preserves progress",w.duet.i == 1,"one correct response retained")
	say("no penalty spawns",w.alive_near(p.position.x,1500.0) <= before,"existing listeners may react but no punishment wave")
	for index in range(1,answer.size()):
		await w.ring(int(answer[index]))
	say("single answer opens veil",G.flag("bells"),"three correct notes")
func t_race() -> void:
	## dash and jump over all the boards before anything can fall
	await at(Race.X0+700,-4,["millopen"])
	G.d.items.erase("brooch")
	w.race.reset(true)
	await at(Race.X0+500,-4)
	var t := 0
	hold("right",true)
	while p.position.x < Race.X0+5100.0 and t < 2400 and G.d.hp > 0:
		if (not p.is_on_floor() or p.is_on_wall()) and p.velocity.y > 0:
			await tap("dash")
		await tap("jump")
		t += 11
		await ff(4)
	say("the mill race at full speed",w.race.done_[1] or p.position.x > Race.X0+5000.0,"%.1f s, hearts %d, x %d" % [t/60.0,G.d.hp,p.position.x-Race.X0])
func t_door() -> void:
	## leave a fight through a door and come back: are they healed, is the fight gone
	await at(4300,w.gy(4300)-4,["wood_in"],["brooch"])
	G.d.flags.erase("siege_clearing")
	for t in w.trigs:
		if t.id == "siege_clearing":
			t.done = false
	await f(200)
	var on := w.fight != null
	for i in 10:
		hold("right",true)
		await tap("jump")
		await f(8)
		await tap("dash")
		await f(30)
	say("out of the thorns",on and p.position.x < 4900,"fight %s x %d" % [on,p.position.x])
func t_save() -> void:
	## save in the middle of a fight and load it: the fight has to be there again, and the flag must not
	if w.fight == null:
		await t_door()
	G.save()
	var q := G.read_save(G.SAVE)
	say("save in a fight",not q.is_empty() and not q.flags.get("siege_clearing",false),"cp %s" % q.get("cp",""))
	if w.fight:
		w.fight.close_()
func t_march() -> void:
	## run straight through the line, or step through it with the moth
	await at(9200,w.gy(9200)-4,["bells","castle_done","march_said"],["brooch","feather"])
	G.d.flags.erase("march")
	w.march.st = 0
	w.march.reset()
	await w.march.begin()
	var c := 0
	hold("right",true)
	for i in 700:
		await ff(1)
		if m.dlg.live:
			m.dlg.typing = false
			m.dlg.next_.emit()
		if i%26 == 0:
			hold("dash",true)
		elif i%26 == 3:
			hold("dash",false)
		if i%40 == 0:
			print("   march: st %d her %d first %d seen %.2f busy %s ctl %s hide %s" % [w.march.st,p.position.x,w.march.x0,w.march.seen,m.busy,p.ctl,p.hide_])
		if w.march.st == 3:
			c += 1
		if G.flag("march") or p.position.x > 10300:
			break
	say("run through the march",c > 0 and p.position.x < 10300,"frames caught %d, x %d, flag %s" % [c,p.position.x,G.flag("march")])
	free_hands()
	w.march.wipe()
	w.march.st = 4
	p.hide_ = false
func t_wind() -> void:
	## ignore the wind on the roof, arrive with nothing and flare
	await at(Flame.R+500,-1470,["candles","white"],["brooch","feather"])
	G.d.flags.erase("tower_lamp")
	w.flame.reset()
	hold("right",true)
	for i in 900:
		await f(1)
		if m.dlg.live and i%5 == 0:
			m.dlg.typing = false
			m.dlg.next_.emit()
		if p.position.x > Flame.R+Flame.LAMP+60.0:
			break
	hold("right",false)
	await tap("flare")
	await f(30)
	say("straight through the wind",not G.flag("tower_lamp"),"light %.2f x %d" % [p.light,p.position.x-Flame.R])
	await at(Flame.R+1820,-1470)
	say("roof door before the lamp",w.near.is_empty() or w.near.id != "roof_out","near %s" % str(w.near.get("id","-")))
func t_group() -> void:
	## five of them around her and nobody at the controls: how many hearts in ten seconds
	await at(4400,w.gy(4400)-4,["siege_clearing","wood_in"],["brooch"])
	for i in 5:
		var e := w.enemy(4400+(300 if i%2 else -300)+i*20,4000,4850,["shade","crawler"][i%2])
		e.temp = true
		e.st = "chase"
	var most := 0
	var sees := {}
	for i in 600:
		await f(1)
		var n := 0
		for e in w.enemies:
			if is_instance_valid(e) and e.alive and e.temp:
				sees[e.st] = true
				if e.st == "attack":
					n += 1
		most = maxi(most,n)
		if m.qte_ui.live:
			m.qte_ui.finish(true)
		if G.d.hp <= 1:
			G.d.hp = 5
	say("a group waits its turn",most <= 2,"at most %d at once, states %s" % [most,str(sees.keys())])
	# and light makes room
	p.light = 1.0
	w.flare_at(p.position+Vector2(0,-90),360.0,1)
	await f(8)
	var fl := 0
	for e in w.enemies:
		if is_instance_valid(e) and e.alive and e.temp and e.st == "flee":
			fl += 1
	say("they run from the light",fl > 0 or w.alive_near(p.position.x,500.0) == 0,"%d run" % fl)
