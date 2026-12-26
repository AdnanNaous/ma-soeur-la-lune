class_name Road extends Node2D
## What nobody has to find: a road under the road, stones that move, and at the end of it a book.
## Also here: the straw man, the salt on the graves, and the place where Bastien put everything down.
const R0 := 70000.0
const CRACK := 19985.0
var w: World
var crack: Crack
var chp := 3
var straw: Straw
var graves: Array = []
var tome: Tome
func build() -> void:
	road()
	crack = Crack.new()
	crack.position = Vector2(CRACK,-10)
	w.add_child(crack)
	crack.position.x = 19822.0            # it runs down the last pier of the crypt
	Set3.ALL.crypt.pin(crack,-.96)
	crack.open = G.flag("crack")
	w.inter("hole",Vector2(CRACK+55,0),100,"Go in",func(): await go_in(),func(): return G.flag("crack"))
	errands()
	remains()
	tome = Tome.new()
	tome.w = w
	w.add_child(tome)
	var tr := Traces.new()
	tr.w = w
	w.add_child(tr)
	tr.build()
# ------------------------------------------------------------------ the wall that sounds hollow
func strike(c: Vector2, half: Vector2, mv: String, wt: float) -> bool:
	var got := false
	if straw and straw.live and absf(straw.position.x-c.x) < half.x+40 and absf(straw.position.y-90-c.y) < half.y+90:
		straw.hit(mv)
		got = true
	if not G.flag("crack") and w.zone == "crypt" and absf(CRACK-c.x) < half.x+60:
		if wt < 2.5:
			Snd.at("mask_crack",crack.position,-8,.45)
			Snd.at("thud" if Snd.cache.has("thud") else "land_heavy",crack.position,-4,.6)
			FX.burst("step",w.fxroot,crack.position+Vector2(40,-120),6,6)
			G.main.hud.hint("It sounds hollow. Hold the lantern button for a heavier blow.","strike")
			return true
		G.set_flag("crack")
		crack.open = true
		Snd.play("slam",0)
		Snd.play("ice_crack",-4,.5)
		FX.shake(.8)
		FX.hitstop(.12,.04)
		Blade.bits(w,crack.position+Vector2(30,-140),1.0,22,"stone",2.6)
		FX.burst("step",w.fxroot,crack.position+Vector2(40,-60),6,30)
		G.save()
		got = true
	return got
func go_in() -> void:
	w.lock()
	Snd.play("step_stone_1",0)
	G.d.cp = "under"
	await G.main.wipe(func(): w.pl.place(Vector2(R0+150,-4)); w.pl.face = 1.0)
	if not G.flag("road_in"):
		G.set_flag("road_in")
		await G.main.dlg.play("road_in")
	w.lock(false)
func go_out() -> void:
	w.lock()
	G.d.cp = "crypt"
	await G.main.wipe(func(): w.pl.place(Vector2(CRACK+190,-4)); w.pl.face = 1.0)
	w.lock(false)
	G.save()
# ------------------------------------------------------------------ the road
func road() -> void:
	w.lay_z = "under"
	var F1 := Color(.050,.082,.120)
	var F2 := Color(.036,.060,.095)
	var F3 := Color(.022,.038,.066)
	var bk := ColorRect.new()
	bk.position = Vector2(R0-400,-1700)
	bk.size = Vector2(6400,2600)
	bk.color = Color(.016,.027,.048)
	bk.z_index = -70
	bk.light_mask = 0
	bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(bk)
	var mid := R0+2800.0
	var L = w.layer(.26,-62,.4)
	for q in [[-1500,"statue",3.4],[-300,"chapel",.8],[900,"statue",4.2],[1900,"mill",.9]]:
		w.bgs(L,q[1],mid*.26+q[0],210,q[2],{"fog":.82,"bright":.16,"fog_col":F1,"rim":.35},int(q[0])%200==0)
	w.fogq(L,mid*.26-2600,mid*.26+2600,60,520,.9,F1,Color(.10,.15,.23),.6)
	L = w.layer(.46,-58,.55)
	for q in [[-2100,"pillar",2.6],[-1200,"arch_street",1.1],[-200,"pillar",3.0],[700,"statue",2.6],[1500,"pillar",2.7],[2300,"arch_street",1.1]]:
		w.bgs(L,q[1],mid*.46+q[0],240,q[2],{"fog":.60,"bright":.26,"fog_col":F2,"rim":.6},int(q[0])%300==0)
	w.fogq(L,mid*.46-3000,mid*.46+3000,120,460,.85,F2,Color(.09,.14,.22),1.0)
	L = w.layer(.70,-52,.75)
	for q in [[-2500,"pillar",1.9],[-1500,"pillar",2.2],[-560,"pillar",2.0],[620,"pillar",2.3],[1700,"pillar",2.0],[2700,"pillar",2.1]]:
		w.bgs(L,q[1],mid*.70+q[0],330,q[2],{"fog":.36,"fog_low":.4,"bright":.36,"fog_col":F3,"rim":.8},false)
	w.fogq(L,mid*.70-3200,mid*.70+3200,200,420,.8,F3,Color(.07,.12,.19),1.3)
	w.lay_z = ""
	w.ground("crypt",[Vector2(R0-60,0),Vector2(R0+500,8),Vector2(R0+1060,0)],false,true,1.0)
	w.ground("crypt",[Vector2(R0+3520,-140),Vector2(R0+4300,-132),Vector2(R0+5600,-140)],true,false,1.0)
	for i in 2:
		w.prop("wallcrypt",R0+300+i*1278.0-(700 if i else 0),-200,1.0,-20,i%2==1,0.0,.72)
		w.prop("wallcrypt",R0+4300+i*1278.0,-340,1.0,-20,i%2==0,0.0,.70)
		w.prop("wallcrypt",R0+4300+i*1278.0,-978,1.0,-21,i%2==1,0.0,.5)
	for x in [R0+140,R0+620,R0+980]:
		w.prop("pillar",x,-10,1.15,-12,false,0.0,.9)
	for x in [R0+3600,R0+4040,R0+4760,R0+5320]:
		w.prop("pillar",x,-150,1.15,-12,false,0.0,.9)
	for q in [[1052,1.35,20],[3512,1.35,-120]]:
		w.prop("pillar",R0+q[0],q[2],q[1],-13,false,0.0,.7,true)
		w.prop("rocks_b",R0+q[0],q[2]+14,.9,-11,q[0] > 2000,0.0,.8,true)
	w.prop("archway",R0+3800,-148,.9,-10,false,0.0,1.0)
	w.wall(R0-10,-2200,300)
	w.wall(R0+5580,-2200,300)
	for i in 12:
		var r = w.prop("rocks_b" if i%2 else "rocks_a",R0+1000+i*230.0,-860-(i*53)%90,1.3,-14,i%2==0,0.0,.6,true)
		r.scale.y *= -1.0
	for i in 9:
		w.hang(w.prop("rootsv",R0+200+i*640,-760,w.rng_(i+9,.8,1.2),(-11 if i%3 else 8),i%2==0,.012,.7 if i%3 else .28,true),null,-760)
	# stones that do not wait
	stone(Crumble.new(),R0+1230,-14,88)
	stone(World.Plat.new(),R0+1470,-74,88)      # somewhere to stand and watch the next one come
	lift(Vector2(R0+1730,-96),Vector2(R0+2170,-96),4.6,.0,104)
	w.plat("p_brick",R0+2380,-150,118)
	w.column(R0+2380,-128,1.6,-8)
	lift(Vector2(R0+2610,-140),Vector2(R0+2610,-440),4.8,.4,92)
	stone(Crumble.new(),R0+2820,-452,80)
	stone(World.Plat.new(),R0+3030,-430,80)
	lift(Vector2(R0+3190,-400),Vector2(R0+3400,-190),4.4,.0,96)
	var wt := ColorRect.new()
	wt.position = Vector2(R0+1040,400)
	wt.size = Vector2(2520,900)
	wt.z_index = 6
	wt.light_mask = 0
	wt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wt.material = FX.mat("water")
	w.add_child(wt)
	for q in [[1300,330,.12],[2100,420,.10],[2900,300,.14]]:
		w.shaft(w,R0+q[0],-1200,q[1],1700,q[2],.7,-4,Color(.50,.68,1.0))
	for q in [[420,-250,560,.75],[2380,-420,620,.7],[3300,-560,560,.55],[4020,-420,760,1.0],[4900,-420,700,.7]]:
		w.lamp_light(R0+q[0],q[1],q[2],q[3],Color(.52,.70,1.0),false)
	w.writing(R0+560,-250,"we did not look up",40,-.02)
	w.writing(R0+4760,-430,"write it down   write it down   write it down",34,.015)
	w.shrine("under",R0+260)
	Land.under(w,R0)
	var lc = w.prop("pr_lectern",R0+4020,-138,1.0,-2,false,0.0,1.3,true)
	lc.material.set_shader_parameter("cel",1.0)
	w.lk["lect"] = lc
	lc.visible = not G.has("book")
	w.inter("book",Vector2(R0+4020,-136),110,"Read",func(): await take_book(),func(): return not G.has("book"))
	w.trig("road_moon",R0+520,R0+640,func(): await w.read_note("road_moon"))
	w.trig("road_mid",R0+2300,R0+2460,func(): G.shard("under1"),func(): return w.pl.is_on_floor())
	w.trig("siege_under",R0+4560,R0+4760,func(): w.siege("under",R0+4420,R0+5380,[["shade","shade"],["listener","crawler"],["shade","crawler","shade"]]),func(): return G.has("book") and not G.flag("siege_under") and w.fight == null)
	w.inter("roadout",Vector2(R0+5440,-140),110,"Climb out",func(): await go_out(),func(): return w.fight == null)
	w.prop("bigdoor",R0+5470,-138,.8,-6,false,0.0,.9)
func stone(p: World.Plat, x: float, y: float, hw: float) -> void:
	p.position = Vector2(x,y)
	p.hw = hw
	w.add_child(p)
	w.column(x,y+22.0,1.15*hw/92.0,-8,.9)   # what is left of the pillar it lies on
	p.spr = w.prop("p_stone_s",0,0,1.0,-1,false,0.0,1.55,true,p)
	p.spr.scale *= hw/92.0
	p.spr.material.set_shader_parameter("rimk",.55)
func lift(a: Vector2, b: Vector2, per: float, ph: float, hw: float) -> void:
	var p := Lift.new()
	p.a = a
	p.b = b
	p.per = per
	p.ph = ph
	p.hw = hw
	p.position = a
	w.add_child(p)
	p.spr = w.prop("p_brick",0,0,1.0,-1,false,0.0,1.55,true,p)
	p.spr.scale *= hw/150.0
	p.spr.material.set_shader_parameter("rimk",.8)
	for s in [-1.0,1.0]:
		var c := Line2D.new()
		c.width = 9.0
		c.texture = FX.tex("chainlink")
		c.texture_mode = Line2D.LINE_TEXTURE_TILE
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		c.default_color = Color(.36,.40,.52)
		c.points = PackedVector2Array([Vector2(s*hw*.78,-1500),Vector2(s*hw*.78,4)])
		c.z_index = -2
		p.add_child(c)
func take_book() -> void:
	w.lock()
	w.pl.act.play("interact",22,false)
	w.focus = Vector2(R0+4020,-300)
	w.zoom_t = 1.4
	Snd.play("page_1",0,.7)
	await get_tree().create_timer(.05 if G.bot else .9).timeout
	await G.main.dlg.play("book")
	w.lk.lect.visible = false
	for i in 3:
		FX.burst("page",w.fxroot,Vector2(R0+4020,-250),12,16)
		Snd.play("page_%d" % i,-2,randf_range(.8,1.1))
		await get_tree().create_timer(.05 if G.bot else .22).timeout
	Snd.play("book_slam",0)
	G.main.flash(.5,.6)
	FX.shake(.4)
	G.give("book")
	G.set_flag("book_on")
	w.focus = null
	w.zoom_t = 1.12
	w.lock(false)
	G.save()
	G.main.hud.hint("Strike with it. In the bag you can go back to the lantern.","strike")
# ------------------------------------------------------------------ do this, take this
func errands() -> void:
	straw = Straw.new()
	straw.w = w
	straw.position = Vector2(2740,w.gy(2740))
	straw.z_index = -1
	straw.modulate = Color(.34,.38,.52)
	w.add_child(straw)
	straw.visible = not G.has("feather")
	for i in 3:
		var x: float = [7290.0,7640.0,7990.0][i]
		var g := Open.new()
		g.position = Vector2(x,w.gy(x)+4)
		g.z_index = -1
		g.on = not ("salt%d" % i) in G.d.flags
		w.add_child(g)
		graves.append(g)
		var ii := i
		w.inter("salt%d" % i,Vector2(x,w.gy(x)),84,"Lay the salt",func(): await salt(ii),func(): return G.has("salt") and not G.flag("salt%d" % ii) and not G.flag("bells"))
	# the last lamp
	var bx := 6590.0
	var s = w.prop("pr_sheet",bx,w.gy(bx)+6,1.0,-3,false,0.0,1.1,true)
	s.material.set_shader_parameter("cel",1.0)
	w.lk["sheet"] = s
	var l = w.lamp_light(bx-120,w.gy(bx)-34,240,0.0,Color(1,.62,.30))
	w.lk["shl"] = l
	w.inter("blast",Vector2(bx,w.gy(bx)),110,"Kneel",func(): await last_lamp(),func(): return gone() and not G.flag("b_note"))
	for i in w.inters:
		if i.id == "bastien":
			i.c = func(): return not gone()
	# he calls once, when she comes past with the letter in her pocket
	w.trig("bcall",2300,2470,func(): G.main.hud.say("Mademoiselle Margaux?",Vector2(2560,w.gy(2560)-230),4.4),func(): return G.flag("letter_done") and not G.flag("b_told") and not gone())
	village()
	G.changed.connect(refresh)   # she can walk into the wood long after the world was built
var was := false
func refresh() -> void:
	if gone() != was and w and is_instance_valid(w.pl):
		village()
func gone() -> bool:
	return G.flag("wood_in")
func village() -> void:
	## after the wood he is not in the street any more: the body, the sheet, the lamp and the straw man change together
	var g := gone()
	was = g
	w.lk.sheet.visible = g
	w.lk.shl.energy = 1.0 if g else 0.0
	w.lk.shl.get_meta("g").visible = g
	if w.npcs.has("bastien"):
		w.npcs.bastien.visible = not g
	if g:
		# he has lit it himself, so it counts, and no flare is needed any more
		if not "chapel" in G.d.lamps:
			G.d.lamps.append("chapel")
		w.lamps.chapel.e.visible = true
		w.lamps.chapel.l.energy = 1.2
		w.lamps.chapel.l.get_meta("g").visible = true
func last_lamp() -> void:
	w.lock()
	w.pl.act.play("kneel",20,false)
	w.focus = Vector2(6590,w.gy(6590)-120)
	w.zoom_t = 1.45
	Snd.music("memory",2.5)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	await G.main.dlg.play("b_last")
	G.set_flag("b_note")
	G.d.q["lamps"] = 2
	G.quest_changed.emit()
	G.shard("lamps_a")
	G.shard("lamps_b")
	G.d.hp = G.max_hp()
	G.changed.emit()
	w.focus = null
	w.zoom_t = 1.12
	w.pl.act.play("idle",12)
	Snd.cur = "x"
	Snd.music(World.ZN[w.zone].mus,3.0)
	w.lock(false)
	G.save()
func salt(i: int) -> void:
	w.lock()
	w.pl.act.play("kneel",26,false)
	Snd.play("drip",-6,1.8)
	await get_tree().create_timer(.05 if G.bot else .7).timeout
	G.set_flag("salt%d" % i)
	graves[i].on = false
	FX.burst("shard",w.fxroot,graves[i].position+Vector2(0,-14),6,10)
	Snd.at("thud" if Snd.cache.has("thud") else "land_heavy",graves[i].position,-8,.5)
	w.pl.act.play("idle",12)
	var n := 0
	for k in 3:
		n += 1 if G.flag("salt%d" % k) else 0
	if n == 3:
		G.set_flag("salted")
		G.d.items.erase("salt")
		G.quest("salt",1)
		await G.main.dlg.play("salted")
	else:
		G.main.hud.hint("%d of 3" % n,"")
	w.lock(false)
	G.save()
func remains() -> void:
	## the ones who did not get as far as she does
	for q in [["pr_corpse2",20660,0.0,1.0,-6],["pr_corpse1",22280,2.0,1.0,-3],["pr_hand1",23480,2.0,.9,-1],["pr_hand2",24260,2.0,.9,-1],["pr_corpse3",35320,4.0,1.0,-3],["pr_hand1",36620,4.0,.9,-1],["pr_corpse2",38480,2.0,1.0,-6],["pr_hand2",4150,6.0,.9,-1],["pr_corpse1",5380,8.0,1.0,-3],["pr_corpse3",7820,8.0,1.0,-3],["pr_hand1",R0+860,3.0,.9,-1],["pr_corpse2",R0+4420,-136.0,1.0,-6]]:
		var x: float = q[1]
		var y: float = (w.gy(x) if x < 17000 else 0.0)+float(q[2])
		if x > R0+3000:
			y = q[2]
		var s = w.prop(q[0],x,y,q[3],q[4],int(x)%40 == 20,0.0,1.05,true)
		s.material.set_shader_parameter("cel",1.0)
		if q[0].begins_with("pr_corpse") and x < R0:
			for i in 5:
				var b := Sprite2D.new()
				b.texture = FX.tex("splat%d" % (i%4))
				b.material = w.blood_m()
				b.position = Vector2(x-90+i*44,y+4+(i%3)*5)
				b.scale = Vector2(.34,.09)*(1.0+.2*(i%3))
				b.z_index = -4
				w.add_child(b)
class Crack extends Node2D:
	## a line in the stone, and something breathing behind it
	var open := false
	var t := 0.0
	func _ready() -> void:
		z_index = -3
	func _process(d: float) -> void:
		t += d
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		if open:
			var P := PackedVector2Array()
			var r := RandomNumberGenerator.new()
			r.seed = 4
			for i in 26:
				var a := PI+PI*i/25.0
				P.append(Vector2(24+cos(a)*(78+r.randf_range(-12,12)),6+sin(a)*(208+r.randf_range(-18,14))))
			draw_colored_polygon(P,Color(.004,.006,.012))
			for i in P.size()-1:
				draw_line(P[i],P[i+1],Color(.30,.36,.50,.7),2.5,true)
			UI.dot(self,Vector2(24,-70),90,Color(.30,.46,.80,.16+.03*sin(t)),120)
			return
		var r2 := RandomNumberGenerator.new()
		r2.seed = 11
		var p := Vector2(30,-6)
		for i in 15:
			var q := p+Vector2(r2.randf_range(-22,24),-r2.randf_range(10,22))
			draw_line(p,q,Color(.002,.004,.010,.95),6.0-i*.26,true)
			draw_line(p+Vector2(1.5,0),q+Vector2(1.5,0),Color(.55,.70,1.0,.20+.10*sin(t*1.7+i*.4)),1.2,true)
			if i%3 == 1:
				draw_line(q,q+Vector2(r2.randf_range(-46,46),-r2.randf_range(4,26)),Color(.002,.004,.010,.9),2.6,true)
			p = q
		for i in 5:   # dust pulled into the wall
			var u := fposmod(t*.35+i*.2,1.0)
			UI.dot(self,Vector2(lerpf(190,32,u),-60-i*26+sin(u*7+i)*8),3.0,Color(.7,.8,1.0,.35*sin(u*PI)))
class Crumble extends World.Plat:
	## holds her for a breath
	var ct := -1.0
	var gone_ := 0.0
	func stood(_p) -> void:
		on = .1
		if ct < 0 and gone_ <= 0:
			ct = .62
			Snd.at("ice_crack",global_position,-10,.7)
	func _process(dt: float) -> void:
		super(dt)
		if ct >= 0:
			ct -= dt
			spr.position.x = sin(FX.t*70.0)*2.4
			if randf() < dt*20:
				FX.burst("step",G.main.world.fxroot,global_position+Vector2(randf_range(-hw,hw),14),6,2)
			if ct < 0:
				gone_ = 3.0
				(get_child(0) as CollisionShape2D).set_deferred("disabled",true)
				Snd.at("land_heavy",global_position,-6,.8)
				Blade.bits(G.main.world,global_position,0.0,5,"stone",.6)
		elif gone_ > 0:
			gone_ -= dt
			var u := 3.0-gone_
			spr.position.y = 900.0*u*u
			spr.modulate.a = clampf(1.0-u*1.6,0,1)
			if gone_ <= 0:
				spr.position = Vector2.ZERO
				(get_child(0) as CollisionShape2D).set_deferred("disabled",false)
		elif spr.modulate.a < 1.0:
			spr.modulate.a = minf(1.0,spr.modulate.a+dt*2.5)
class Lift extends World.Plat:
	## slung on chains, and still going back and forth for people who are not there
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var per := 4.0
	var ph := 0.0
	var tt := 0.0
	func _ready() -> void:
		super()
		sync_to_physics = true
		disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE    # a body that was taken out of the physics comes back in the wrong place
		tt = ph*per
	func _physics_process(dt: float) -> void:
		if G.main and G.main.world and absf(position.x-G.main.world.pl.position.x) > 2600:
			return
		tt += dt
		var u := .5-.5*cos(TAU*tt/per)
		position = a.lerp(b,smoothstep(0,1,u))
class Straw extends Node2D:
	## Bastien's pupil. He is patient
	const NEED := [["one","Tap the lantern button three times.","strike"],["heavy","Now hold it, and let go.","strike"],["launch","Push up and tap: that lifts them.","strike"]]
	var w: World
	var live := false
	var step := 0
	var n := 0
	var a := 0.0
	var v := 0.0
	func start() -> void:
		live = true
		step = 0
		n = 0
		tell()
	func tell() -> void:
		G.main.hud.hint(NEED[step][1],NEED[step][2])
	func hit(mv: String) -> void:
		var dir := signf(position.x-w.pl.position.x+.01)
		v += dir*(3.0 if mv in ["heavy","three","launch"] else 1.7)
		Blade.impact(w,position+Vector2(-dir*10,-110),"bone",1.0 if mv != "heavy" else 2.4,dir,mv)
		Blade.bits(w,position+Vector2(0,-110),dir,2,"cloth",.7)
		if not live:
			return
		if step == 0:
			n += 1
			if n >= 3:
				next()
		elif step == 1 and mv in ["heavy","execute","riposte"]:
			next()
		elif step == 2 and mv in ["launch","air","plunge"]:
			next()
	func next() -> void:
		step += 1
		Snd.play("jingle_item",-10,1.0+step*.12)
		if step >= NEED.size():
			live = false
			G.set_flag("straw")
			await get_tree().create_timer(.05 if G.bot else .7).timeout
			if is_instance_valid(w):
				await w.talk("bastien")
			return
		await get_tree().create_timer(.05 if G.bot else .5).timeout
		if live:
			tell()
	func _process(d: float) -> void:
		if live and absf(w.pl.position.x-position.x) > 900:   # she walked away: he waits until she asks Bastien again
			live = false
		v += (-a*60.0-v*2.6)*d
		a += v*d
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var K := Color(.035,.035,.055)
		draw_line(Vector2(0,6),Vector2(0,-70),K,13,true)
		draw_line(Vector2(0,6),Vector2(0,-70),Color(.24,.19,.17),8,true)
		draw_set_transform(Vector2(0,-64),a,Vector2.ONE)
		for q in [[K,3.0],[Color(.42,.35,.24),0.0]]:
			var g: float = q[1]
			var c: Color = q[0]
			draw_line(Vector2(-54-g,-64),Vector2(54+g,-64),c,9+g*2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-22-g,8+g),Vector2(-27-g,-72-g),Vector2(27+g,-72-g),Vector2(22+g,8+g)]),c)
			draw_circle(Vector2(0,-98),21+g,c if g > 0 else Color(.50,.43,.31),true,-1,true)
		for i in 7:
			draw_line(Vector2(-50+i*3.0-(8 if i%2 else 0),-64),Vector2(-62-(i%3)*6,-64+(i-3)*5),Color(.55,.47,.32),2,true)
			draw_line(Vector2(50-i*3.0+(8 if i%2 else 0),-64),Vector2(62+(i%3)*6,-64+(i-3)*5),Color(.55,.47,.32),2,true)
		if G.flag("wood_in"):   # Bastien's coat, buttoned to the top
			for q in [[K,3.0],[Color(.10,.17,.19),0.0]]:
				var g: float = q[1]
				draw_colored_polygon(PackedVector2Array([Vector2(-33-g,20+g),Vector2(-29-g,-66),Vector2(-13,-79-g),Vector2(13,-79-g),Vector2(29+g,-66),Vector2(33+g,20+g)]),q[0])
				draw_line(Vector2(-27,-62),Vector2(-60,-56),q[0],17+g*2,true)
				draw_line(Vector2(27,-62),Vector2(60,-56),q[0],17+g*2,true)
			draw_line(Vector2(0,-76),Vector2(0,18),Color(.04,.06,.07),2.0,true)
			for i in 5:
				draw_circle(Vector2(5,-66+i*18),2.6,Color(.50,.44,.30),true,-1,true)
		for y in ([-14,-40] if not G.flag("wood_in") else []):
			draw_line(Vector2(-25,y),Vector2(25,y+3),Color(.20,.14,.12),4,true)
		for s in [-1.0,1.0]:   # somebody gave him eyes
			draw_line(Vector2(s*8-4,-104),Vector2(s*8+4,-96),K,2.6,true)
			draw_line(Vector2(s*8+4,-104),Vector2(s*8-4,-96),K,2.6,true)
		draw_line(Vector2(-17,-80),Vector2(18,-78),Color(.62,.10,.12),7,true)
		draw_line(Vector2(14,-78),Vector2(20,-50),Color(.52,.08,.10),6,true)
		draw_set_transform(Vector2.ZERO)
class Open extends Node2D:
	## a grave somebody forgot to close, or opened
	var on := true
	var u := 1.0
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		u = move_toward(u,1.0 if on else 0.0,d*.8)
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var P := PackedVector2Array()
		for i in 24:
			var a := TAU*i/24.0
			P.append(Vector2(cos(a)*(92+7*sin(i*2.3)),sin(a)*(15+2*sin(i*3.1))))
		draw_colored_polygon(P,Color(.055,.045,.050))
		if u > .01:
			var Q := PackedVector2Array()
			for p in P:
				Q.append(p*Vector2(.84,.70)*u)
			draw_colored_polygon(Q,Color(.002,.003,.008))
			UI.dot(self,Vector2(0,-4),90,Color(.70,.12,.10,(.10+.04*sin(t*1.4))*u),30)
			for i in 3:
				var z := fposmod(t*.22+i*.33,1.0)
				UI.dot(self,Vector2(sin(i*3.0+t*.4)*46,-z*70),14.0+22.0*z,Color(.02,.03,.05,.5*sin(z*PI)*u))
		else:
			for i in 22:
				draw_circle(Vector2(-70+i*6.4+sin(i*4.0)*5,sin(i*2.7)*7),2.0,Color(.86,.90,1.0,.85),true,-1,true)
class Tome extends Node2D:
	## the book, when it is not needed: it stays a little behind her and reads by itself
	var w: World
	var s: Sprite2D
	var o: Sprite2D
	var v := Vector2.ZERO
	var a := 0.0
	var fl := 3.0
	func _ready() -> void:
		z_index = 3
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for n in ["pr_book_shut","pr_book_open"]:
			var q := Sprite2D.new()
			q.texture = w.ctex(n)
			q.scale = Vector2.ONE*.17
			q.material = FX.mat("lit",{"gain":1.35,"cel":1.0,"own":.25,"rimk":.8})
			add_child(q)
			if s == null:
				s = q
			else:
				o = q
	func _process(d: float) -> void:
		var pl := w.pl
		if pl == null:
			return
		var on: bool = G.flag("book_on") and G.has("book") and pl.visible and pl.att <= 0 and pl.st != "dead"
		a = move_toward(a,1.0 if on else 0.0,d*(5.0 if on else 12.0))
		visible = a > .01
		if not visible:
			position = pl.ipos()+Vector2(-pl.face*40,-120)
			return
		var to := pl.ipos()+Vector2(-pl.face*62.0,-168.0+sin(FX.t*1.7)*8.0)
		if position.distance_to(to) > 900:
			position = to
			v = Vector2.ZERO
		v += ((to-position)*46.0-v*9.0)*minf(d,.03)
		position += v*minf(d,.03)
		rotation = clampf(v.x*.0010,-.5,.5)+.06*sin(FX.t*1.3)
		scale = Vector2.ONE*(.6+.4*a)
		modulate.a = a
		fl -= d
		if fl < -1.6:
			fl = randf_range(2.0,6.0)
		var op: bool = fl < 0 or pl.ch > .15
		s.visible = not op
		o.visible = op
		if op and randf() < d*5.0:
			FX.burst("page",w.fxroot,position,12,1)
