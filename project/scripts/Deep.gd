class_name Deep extends Node2D
## Two places that are not on any road: the Dark, where only a flare shows the ground, and the Red House, where the black birds live.
const S0 := 46000.0
const C0 := 52000.0
const DARK := Color(.012,.016,.030)
const SEEN := Color(.34,.46,.74)
var w: World
var reveal := 0.0
var voices: Array = []
var birds: Array = []
var cand: Array = []
var gate: Node2D
var gate_b: StaticBody2D
var hush := 4.0
func build() -> void:
	build_dark()
	build_castle()
# ------------------------------------------------------------------ the Dark
func build_dark() -> void:
	w.ground("crypt",[Vector2(S0,0),Vector2(S0+400,8),Vector2(S0+760,0)],false,true,1.0)
	w.ground("crypt",[Vector2(S0+1480,0),Vector2(S0+1760,-12),Vector2(S0+2040,0)],true,true,1.0)
	w.ground("crypt",[Vector2(S0+2760,-300),Vector2(S0+3200,-292),Vector2(S0+3760,-300)],true,false,1.0)
	for q in [[920,-46,92],[1120,-128,92],[1320,-60,92],[2180,-70,92],[2390,-176,92],[2600,-268,92]]:
		w.plat("p_stone_s",S0+q[0],q[1],q[2],int(q[0])%40==0)
	w.wall(S0-24,-1600,200)
	w.wall(S0+3790,-1600,200)
	for x in [260,620,1560,1900,2900,3300,3640]:
		w.prop("pillar",S0+x,w.gy(S0+x)-8,1.2,-12,false,0.0,.9)
	for x in [420,1740,3080,3520]:
		w.prop("archway",S0+x,w.gy(S0+x)-8,.95,-10,false,0.0,.95)
	for x in [160,1540,2840]:
		w.prop("statue",S0+x,w.gy(S0+x)-6,.95,-8,x>1000,0.0,1.1)
	# nothing behind it at all
	var bk := ColorRect.new()
	bk.position = Vector2(S0-1600,-2400)
	bk.size = Vector2(7000,4200)
	bk.color = Color(.002,.003,.006)
	bk.z_index = -60
	bk.light_mask = 0
	bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(bk)
	# three things she said, still hanging in the air
	for q in [[1120,-262,"Margaux? I brought the lantern."],[2390,-318,"I come every night. I will come tomorrow."],[3240,-470,"I am not afraid of the dark any more. I am afraid you are."]]:
		var v := Voice.new()
		v.position = Vector2(S0+q[0],q[1])
		v.txt = q[2]
		v.d = self
		v.id = "voice%d" % voices.size()
		w.add_child(v)
		voices.append(v)
	# small souls that know the way
	for i in 9:
		var m := Wisp.new()
		m.base = Vector2(S0+300+i*400,[-120,-140,-230,-170,-130,-190,-300,-440,-430][i])
		m.w = w
		w.add_child(m)
	w.enemy(S0+1760,S0+1530,S0+2000,"shade").act.mat.set_shader_parameter("gain",.30)
	w.enemy(S0+3300,S0+2900,S0+3560,"weeper").act.mat.set_shader_parameter("gain",.55)
	var dr = w.prop("bigdoor",S0+3600,-304,.72,-9,false,0.0,1.3)
	dr.name = "sdoor"
	w.lamp_light(S0+3600,-420,300,.55,Color(.55,.72,1.0),false)
	w.inter("sp_door",Vector2(S0+3600,-300),100,"Open",func(): await out_of_dark(),func(): return heard() >= 3)
	w.inter("sp_door0",Vector2(S0+3600,-300),100,"Listen",func(): await w.read_note("sp_door"),func(): return heard() < 3)
	w.writing(S0+560,-250,"it is not dark. you are only looking with your eyes",32,-.02)
func heard() -> int:
	var n := 0
	for i in 3:
		if G.flag("voice%d" % i):
			n += 1
	return n
func enter_dark() -> void:
	w.lock()
	G.set_flag("spirit_in")
	Snd.music("",.4)
	G.main.dark(1.0,.5)
	Snd.play("gaze_warn",0,.6)
	await get_tree().create_timer(.05 if G.bot else 1.6).timeout
	w.pl.place(Vector2(S0+110,-4))
	w.pl.face = 1.0
	G.d.cp = "spirit"
	w.zone = ""
	w.set_zone("spirit",true)
	w.snap_cam()
	await get_tree().create_timer(.05 if G.bot else .8).timeout
	G.main.dark(0.0,1.8)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	await G.main.dlg.play("spirit_in")
	w.lock(false)
	G.save()
	G.main.hud.hint("The Moon Flare shows you the ground.","flare")
func out_of_dark() -> void:
	w.lock()
	Snd.play("gate",-2)
	await get_tree().create_timer(.05 if G.bot else .6).timeout
	G.set_flag("white")
	G.d.cp = "keep"
	await G.main.wipe(func(): w.keep.enter(); w.pl.act.wear(2))
	w.lock()
	await G.main.dlg.play("castle_in")
	w.lock(false)
	G.save()
func flared(p: Vector2, r: float) -> void:
	if w.zone == "spirit":
		reveal = 1.0
		Snd.play("mbox_3",-8,.5)
	for b in birds.duplicate():
		if is_instance_valid(b) and b.global_position.distance_to(p) < r+120.0:
			b.die()
func strike(c: Vector2, half: Vector2) -> bool:
	var got := false
	for b in birds.duplicate():
		if is_instance_valid(b) and b.st != "gone" and absf(b.position.x-c.x) < half.x+34.0 and absf(b.position.y-c.y) < half.y+40.0:
			b.die()
			got = true
	return got
func _process(dt: float) -> void:
	if w.pl == null:
		return
	birds = birds.filter(func(b): return is_instance_valid(b))
	if w.zone != "spirit":
		return
	reveal = maxf(0.0,reveal-dt*(.27 if not G.flag("c_up") else .19))   # Madame Corbeau said: when it is darkest, look up
	var k := smoothstep(0.0,.55,reveal)
	RenderingServer.global_shader_parameter_set("amb",DARK.lerp(SEEN,k))
	RenderingServer.global_shader_parameter_set("moon",Color(.03,.04,.07).lerp(Color(.52,.68,1.0),k))
	w.pl.light = minf(1.0,w.pl.light+dt*.14)
	hush -= dt
	if hush < 0 and w.pl.ctl:
		hush = randf_range(5.0,9.0)
		Snd.at(["whisper_0","whisper_1","knock","child","hum"][randi()%5],w.pl.position+Vector2(randf_range(-600,600),-100),-7,randf_range(.6,.95))
class Voice extends Node2D:
	## a sentence that did not fade
	var d: Deep
	var txt := ""
	var id := ""
	var t := 0.0
	var got := false
	func _ready() -> void:
		z_index = 8
		light_mask = 0
		material = FX.add_mat()
		var l := FX.light(Color(.50,.70,1.0),.7,230)
		add_child(l)
		visible = not G.flag(id)
	func _process(dt: float) -> void:
		t += dt
		if got or not visible or absf(d.w.pl.position.x-position.x) > 1200:
			return
		queue_redraw()
		if (d.w.pl.position+Vector2(0,-80)).distance_to(position) < 135.0 and d.w.pl.ctl:
			got = true
			G.set_flag(id)
			Snd.play("hum",-2)
			Snd.play("mbox_%d" % (1+randi()%5),0)
			FX.burst("moth",d.w.fxroot,position,20,16)
			G.main.dlg.caption("\""+txt+"\"",4.2)
			d.reveal = maxf(d.reveal,.9)
			d.w.pl.light = 1.0
			var tw := create_tween()
			tw.tween_property(self,"modulate:a",0.0,1.4)
			tw.tween_callback(func(): visible = false)
	func _draw() -> void:
		var o := Vector2(0,sin(t*1.4)*9.0)
		for q in [[92.0,.18],[44.0,.34],[18.0,.95]]:
			draw_texture_rect(FX.tex("dot"),Rect2(o-Vector2(q[0],q[0]),Vector2(q[0],q[0])*2.0),false,Color(.60,.78,1.0,q[1]))
		for i in 4:
			var u := fposmod(t*.3+i*.25,1.0)
			UI.dot(self,o,40.0+u*170.0,Color(.60,.78,1.0,.16*sin(u*PI)))
class Wisp extends Node2D:
	var w: World
	var base := Vector2.ZERO
	var t := randf()*9.0
	func _ready() -> void:
		z_index = 7
		position = base
		light_mask = 0
		material = FX.add_mat()
		add_child(FX.light(Color(.66,.80,1.0),.42,150))
	func _process(dt: float) -> void:
		t += dt
		if absf(position.x-w.cam_pos.x) > 1400:
			return
		position = base+Vector2(sin(t*.7)*46.0,cos(t*1.1)*22.0)
		queue_redraw()
	func _draw() -> void:
		for q in [[30.0,.22],[9.0,.95]]:
			draw_texture_rect(FX.tex("dot"),Rect2(-Vector2(q[0],q[0]),Vector2(q[0],q[0])*2.0),false,Color(.84,.92,1.0,q[1]*(.7+.3*sin(t*3.0))))
# ------------------------------------------------------------------ the Red House
func build_castle() -> void:
	w.ground("crypt",[Vector2(C0-60,0),Vector2(C0+1300,6),Vector2(C0+2620,0),Vector2(C0+3420,0)],false,false,1.0)
	for i in 3:
		w.prop("wallcrypt",C0+640+i*1278.0,-200,1.0,-20,i%2==1,0.0,1.05)
		w.prop("wallcrypt",C0+640+i*1278.0,-838,1.0,-21,i%2==0,0.0,.85)
		w.prop("wallcrypt",C0+640+i*1278.0,-1476,1.0,-22,i%2==1,0.0,.7)
	for i in 3:
		w.prop("wallcrypt",C0+3000,-838-i*612.0,1.0,-21,i%2==0,0.0,.8)
	for x in [120,560,1000,1440,1880,2320,2640]:
		w.prop("pillar",C0+x,-10,1.5,-11,false,0.0,1.15)
	# windows of red glass, and what they throw on the floor
	for x in [340,780,1220,1660,2100]:
		var q = w.prop("iwindow",C0+x,-250,1.65,-16,false,0.0,1.1,true)
		var e = w.emis("iwindow",q,.9,.08)
		e.modulate = Color(1.0,.12,.10)
		w.shaft(w,C0+x-150,-560,260,700,.30,.75,-4,Color(1.0,.20,.16))
		w.lamp_light(C0+x,-330,520,.75,Color(1.0,.24,.20),false)
	for x in [230,1110,1990]:
		w.beam_(C0+x-112,-562,C0+x+112,-562,-9)
		for k in [-1.0,1.0]:
			w.chain(C0+x+k*96.0,-1300.0,-560.0,-10)
			w.drape(C0+x+k*64.0-34,-560,68,430,Color(.40,.03,.05),-9)
	for x in [560,1440,2320]:
		w.prop("chandelier",C0+x,-470,1.35,-9,false,0.0,1.5)
		w.chain(C0+x,-1500.0,-500.0,-10)
		w.lamp_light(C0+x,-400,560,.55,Color(1,.58,.30),false)
	for x in [900,1780,2500]:
		w.prop("statue",C0+x,-6,1.1,-8,x>1500,0.0,1.3)
	for x in [670,2210]:
		var f := ColorRect.new()
		f.position = Vector2(C0+x-46,-760)
		f.size = Vector2(92,772)
		f.material = FX.mat("bloodfall")
		f.z_index = -10
		f.light_mask = 0
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(f)
		w.lamp_light(C0+x,-60,300,.5,Color(1,.10,.08),false)
	w.wall(C0-24,-2600,200)
	w.wall(C0+3440,-1420,200)
	w.wall(C0+2700,-2600,-330,60)
	w.shrine("castle",C0+240)
	Land.redhouse(w,C0)
	w.fogq(w,C0-100,C0+3500,60,230,.6,Color(.10,.045,.065),Color(.22,.06,.07),1.0,6)
	# four candle stands: each one also wakes or kills its neighbours
	for i in 4:
		var x: float = C0+1000+i*300.0
		w.prop("mirror_base",x,8,.95,-1,false,0.0,1.7)
		var g := FX.glow(Color(1,.66,.32,.75),58)
		g.position = Vector2(x,-134)
		g.z_index = 4
		w.add_child(g)
		var l := FX.light(Color(1,.62,.32),1.0,360)
		l.position = Vector2(x,-134)
		w.add_child(l)
		cand.append({"x":x,"g":g,"l":l,"on":false})
		var ii := i
		w.inter("cand%d" % i,Vector2(x,0),92,"Touch",func(): touch(ii),func(): return not G.flag("candles"))
	gate = Node2D.new()
	gate.position = Vector2(C0+2440,0)
	gate.z_index = -4
	w.add_child(gate)
	w.prop("gate_door",0,-4,1.05,0,false,0.0,1.3,false,gate)
	gate_b = w.wall(C0+2440,-1400,30,36)
	w.inter("cas_gate",Vector2(C0+2360,0),80,"Look",func(): await w.read_note("cas_gate"),func(): return not G.flag("candles"))
	w.enemy(C0+800,C0+680,C0+1500,"shade")
	w.enemy(C0+1700,C0+1500,C0+2300,"shade")
	w.enemy(C0+2050,C0+1500,C0+2300,"crawler",true)
	for x in [620,1440,1980]:
		bird(Vector2(C0+x,-400))
	w.trig("siege_red",C0+2520,C0+2700,func(): w.siege("red",C0+2130,C0+3360,[["crawler","shade"],["shade","shade"],["listener","crawler","crawler"]]),func(): return G.flag("candles") and not G.flag("siege_red") and w.fight == null)
	# the tower
	var P := [[3150,-150],[2860,-290],[3190,-430],[2880,-580],[3180,-730],[2860,-880],[3170,-1030],[2880,-1180],[3180,-1320]]
	for i in P.size():
		w.plat("p_brick" if i%2 else "p_stone_s",C0+P[i][0],P[i][1],118.0 if i%2 else 92.0,i%2==0)
		for s in [-1.0,1.0]:
			w.chain(C0+P[i][0]+s*(96.0 if i%2 else 70.0),P[i][1]-1500.0,P[i][1]+6.0,-3)
	for i in 4:
		bird(Vector2(C0+(2790 if i%2 else 3300),-420.0-i*250.0))
	w.shaft(w,C0+2900,-1700,380,1700,.0,.55,-4,Color(1.0,.24,.18))
	# the roof, under the red moon
	var R := C0+3470.0
	w.ground("village",[Vector2(R-20,-1460),Vector2(R+500,-1466),Vector2(R+1100,-1452),Vector2(R+1900,-1460)],true,false,.9)
	for x in [120,430,760,1080,1400,1720]:
		w.prop("statue" if int(x)%200 == 0 else "pillar",R+x,-1466,.62,-8,x>900,0.0,1.1)
	for x in [260,900,1560]:
		w.prop("house_b" if x != 900 else "house_a",R+x,-1290,.8,-15,x>900,0.0,.8)
	var hz := ColorRect.new()   # the valley below the wall is only haze
	hz.position = Vector2(R-300,-1960)
	hz.size = Vector2(2500,520)
	hz.material = FX.mat("grad",{"dir":Vector2(0,1),"col":Color(.075,.034,.055,1.0)})
	hz.z_index = -16
	hz.light_mask = 0
	hz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(hz)
	for i in 26:
		w.prop("p_brick",R+40+i*74.0,-1452,.20,-1,i%2==0,0.0,1.1)
	w.wall(R+1930,-3000,0)
	w.shrine("roof",R+180)
	Land.roof(w,R)
	w.fogq(w,R-200,R+2000,-1380,300,.8,Color(.09,.05,.075),Color(.24,.07,.08),1.6,6)
	for i in 7:
		bird(Vector2(R+520+i*190.0,-1700.0-(i%3)*60.0))
	w.trig("roof",R+700,R+900,func(): await birds_come(R),func(): return not G.flag("birds"))
	w.trig("roof2",R+1400,R+1920,func(): await see_light(),func(): return not G.flag("see_light") and G.flag("tower_lamp"),false)
	w.prop("bigdoor",R+1790,-1464,.70,-9,false,0.0,1.3)
	w.inter("roof_out",Vector2(R+1790,-1460),100,"Leave",func(): await leave(),func(): return G.flag("see_light"))
	paint()
func touch(i: int) -> void:
	Snd.play("lamp",-2,1.0+i*.08)
	w.pl.act.play("interact",34,false)
	FX.buzz(16,.4)
	for k in [i-1,i,i+1]:
		if k >= 0 and k < 4:
			cand[k].on = not cand[k].on
			FX.burst("ember" if cand[k].on else "smoke",w.fxroot,Vector2(cand[k].x,-134),20,8)
	paint()
	if cand.all(func(c): return c.on):
		solved()
func paint() -> void:
	for c in cand:
		var o: bool = c.on or G.flag("candles")
		c.g.visible = o
		c.l.enabled = o
	if G.flag("candles"):
		gate.position.y = -340
		gate_b.collision_layer = 0
func solved() -> void:
	G.set_flag("candles")
	w.lock()
	await get_tree().create_timer(.5).timeout
	w.focus = Vector2(C0+2400,-220)
	Snd.play("jingle_item",-4)
	await get_tree().create_timer(.6).timeout
	Snd.play("gate")
	FX.shake(.4)
	gate_b.collision_layer = 0
	var t := create_tween()
	t.tween_property(gate,"position:y",-340.0,1.5).set_trans(Tween.TRANS_BACK)
	await t.finished
	w.focus = null
	w.lock(false)
	G.save()
func birds_come(R: float) -> void:
	G.set_flag("birds")
	Snd.play("crow",4,.7)
	Snd.music("boss",.6)
	G.main.hud.big("Black wings.")
	FX.shake(.5)
	for i in 6:
		var b := bird(Vector2(R+randf_range(300,1700),-2000.0-randf()*200.0))
		b.angry = true
		b.cd = 1.0+i*.55
	await get_tree().create_timer(.1).timeout
func see_light() -> void:
	G.set_flag("see_light")
	for b in birds.duplicate():
		if is_instance_valid(b):
			b.flee()
	w.lock()
	Snd.music("memory",2.0)
	w.focus = w.pl.position+Vector2(420,-300)
	w.zoom_t = .92
	await get_tree().create_timer(.05 if G.bot else 1.4).timeout
	await G.main.dlg.play("see_light")
	w.focus = null
	w.zoom_t = 1.12
	w.lock(false)
	G.save()
func leave() -> void:
	w.lock()
	await w.door_to(Vector2(8420,w.gy(8420)-3),1.0)
	G.set_flag("castle_done")
	G.d.cp = "chapel"
	w.lock()
	await G.main.dlg.play("castle_out")
	w.lock(false)
	G.save()
func bird(p: Vector2) -> Bird:
	var b := Bird.new()
	b.home = p
	b.position = p
	b.d = self
	w.add_child(b)
	birds.append(b)
	return b
class Bird extends Node2D:
	## a crow the size of a dog. It screams first, draws back, and comes in one long line
	var d: Deep
	var home := Vector2.ZERO
	var st := "perch"
	var t := 0.0
	var cd := .6
	var vel := Vector2.ZERO
	var f := 1.0
	var angry := false
	var hit := false
	var flap := randf()*9.0
	var aim := Vector2.ZERO
	var blown := 0.0         # the wind on the roof has it (Flame)
	func _ready() -> void:
		z_index = 6
		light_mask = 0
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func die() -> void:
		if st == "gone":
			return
		st = "gone"
		t = 0
		Snd.at("crow",position,0,1.4)
		FX.burst("petal",d.w.fxroot,position,20,14)
		d.w.gore(position,f,8)
		d.w.pl.light = minf(1.0,d.w.pl.light+.10)
	func flee() -> void:
		st = "flee"
		vel = Vector2(randf_range(-300,300),-700)
	func _process(dt: float) -> void:
		var pl = d.w.pl
		t += dt
		flap += dt*(26.0 if st in ["dive","tell","flee"] else 11.0)
		if pl == null or absf(position.x-d.w.cam_pos.x) > 1700:
			return
		if blown > 0 and st != "gone":
			blown -= dt
			position += Vector2(-760.0,-90.0+sin(t*9.0)*160.0)*dt
			st = "back"
			t = 0
			queue_redraw()
			return
		var to = pl.position+Vector2(0,-86)-position
		match st:
			"perch":
				if angry or (to.length() < 620.0 and absf(to.y) < 520.0):
					cd -= dt
					if cd <= 0 and pl.ctl and not G.main.busy and pl.st != "dead" and not d.w.shr.values().any(func(x): return absf(x-pl.position.x) < 300.0):
						st = "tell"
						t = 0
						f = signf(to.x) if absf(to.x) > 4 else f
						Snd.at("crow",position,2,.8+randf()*.2)
				position = position.lerp(home+Vector2(sin(FX.t*.9+home.x)*14.0,cos(FX.t*1.2+home.x)*8.0),1.0-exp(-dt*3.0))
			"tell":
				position -= to.normalized()*70.0*dt
				if t > .62:
					st = "dive"
					t = 0
					hit = false
					aim = to.normalized()
					vel = aim*860.0
					Snd.at("wings",position,0,1.3)
			"dive":
				position += vel*dt
				vel.y -= 520.0*dt
				if not hit and to.length() < 62.0:
					hit = true
					pl.hurt(position)
				if t > 1.0:
					st = "back"
					t = 0
			"back":
				position = position.lerp(home,1.0-exp(-dt*1.9))
				f = signf(home.x-position.x) if absf(home.x-position.x) > 30 else f
				if t > 1.6:
					st = "perch"
					cd = randf_range(.8,2.2)
			"flee":
				vel.y -= 200.0*dt
				position += vel*dt
				if t > 5.0:
					queue_free()
			"gone":
				position.y += 900.0*dt*t
				rotation += dt*9.0
				modulate.a = 1.0-t/.9
				if t > .9:
					queue_free()
		queue_redraw()
	func _draw() -> void:
		var fl := st != "perch" or (position-home).length() > 40.0 or angry
		var c := Color(.018,.014,.026)
		var rim := Color(.13,.16,.27)
		var a := vel.angle()*f*.6 if st == "dive" else 0.0
		draw_set_transform(Vector2.ZERO,clampf(a,-.7,.7),Vector2(f*2.5,2.5))
		var B := PackedVector2Array([Vector2(-22,4),Vector2(-9,-6),Vector2(4,-9),Vector2(10,-14),Vector2(15,-13),Vector2(25,-9),Vector2(15,-7),Vector2(11,-1),Vector2(0,6),Vector2(-10,6)])
		var q := sin(flap)
		if fl:
			for s in [1.0,.7]:
				var tip := Vector2(-18.0*s,-6.0-38.0*q*s)
				UI.poly(self,PackedVector2Array([Vector2(6,-7),Vector2(0,-14.0-26.0*q*s),tip,Vector2(-16,-3.0-10.0*q*s),Vector2(-6,-3)]),c if s == 1.0 else Color(.035,.030,.050))
				draw_line(Vector2(6,-8),Vector2(0,-15.0-26.0*q*s),Color(rim.r,rim.g,rim.b,.45*s),.7,true)
				draw_line(Vector2(0,-15.0-26.0*q*s),tip,Color(rim.r,rim.g,rim.b,.35*s),.6,true)
		draw_colored_polygon(B,c)
		draw_polyline(PackedVector2Array([Vector2(-9,-6.4),Vector2(4,-9.4),Vector2(10,-14.4),Vector2(15,-13.4),Vector2(25,-9.2)]),Color(rim.r,rim.g,rim.b,.80),.8,true)
		var e := 1.0 if st in ["tell","dive"] else .55
		draw_circle(Vector2(13,-11.4),1.7,Color(1,.20,.14,e),true,-1,true)
		if st == "tell":
			draw_circle(Vector2(13,-11.4),5.0+3.0*sin(t*30.0),Color(1,.25,.18,.35),true,-1,true)
		draw_set_transform(Vector2.ZERO)
