class_name Cistern extends Node2D
## The Drowned Stair: the road between the crypt and the wood. Dash over thorns, creep past the deaf, be watched from both sides, then climb faster than the water.
const X0 := 34000.0
const X1 := 40400.0
const LOW_X := 35980.0       # the wheel in the street
const HIGH_X := 37060.0      # the wheel under the roofs
const TOP := -250.0          # how high the water once stood, and stands again
const LEDGE := -470.0
var w: World
var tank := 0                # 0 dry, 1 filling, 2 full, 3 running out
var lv := 900.0              # where the surface is now
var tk := 0.0
var raft: Raft
var pool: ColorRect
var wet_ := false
var mist_t := 0.0
var help: Pz.Help
var br_raft := 0.0
var br_wheel := 0.0
var gate: Node2D
var gate_b: StaticBody2D
var water: ColorRect
var wy := 900.0
var rising := false
var wt := 0.0
var drown := 0.0
var beds: Array = []
var twins: Array = []
var twin_on := false
var steps: Array = []
func cavern() -> void:
	## the buried village in depth: a vault of rock, streets of leaning houses going back into the mist
	var bk := ColorRect.new()
	bk.position = Vector2(35200,-1500)
	bk.size = Vector2(2760,1900)
	bk.color = Color(.030,.042,.070)
	bk.z_index = -70
	bk.light_mask = 0
	bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(bk)
	w.lay_z = "cistern"
	var F1 := Color(.070,.098,.150)
	var F2 := Color(.052,.074,.118)
	var F3 := Color(.034,.050,.082)
	var L = w.layer(.28,-62,.5)
	for q in [[35300,.62,"house_b"],[35900,.55,"mill"],[36250,.60,"chapel"],[36900,.58,"house_c"],[37500,.62,"house_a"],[38100,.6,"house_b"]]:
		w.bgs(L,q[2],36500*.28+(q[0]-36500)*.55,40,q[1]*.62,{"fog":.74,"bright":.22,"fog_col":F1,"rim":.3},int(q[0])%200==0)
	w.fogq(L,36500*.28-1700,36500*.28+1700,120,420,.9,F1,Color(.12,.16,.24),.7)
	L = w.layer(.48,-58,.65)
	for q in [[35150,"house_a",-.05],[35800,"house_c",.06],[36420,"house_b",-.09],[37040,"house_a",.04],[37640,"house_c",-.05],[38200,"house_b",.08]]:
		var s = w.bgs(L,q[1],36500*.48+(q[0]-36500)*.66,90,.60,{"fog":.52,"fog_low":.30,"bright":.34,"fog_col":F2,"rim":.5},int(q[0])%40==0)
		s.rotation = q[2]
		w.emis(q[1],s,.5,.2).modulate = Color(.75,.88,1.0)
	w.fogq(L,36500*.48-1800,36500*.48+1800,150,360,.85,F2,Color(.11,.15,.23),1.0)
	L = w.layer(.72,-52,.8)
	for q in [[35500,"pillar",1.7],[36200,"arch_street",.82],[36760,"pillar",1.7],[37460,"pillar",1.8]]:
		w.bgs(L,q[1],36500*.72+(q[0]-36500)*.86,130,q[2],{"fog":.30,"fog_low":.26,"bright":.40,"fog_col":F3,"rim":.7},false)
	w.fogq(L,36500*.72-2000,36500*.72+2000,130,300,.8,F3,Color(.09,.13,.20),1.4)
	w.lay_z = ""
	# the vault: boulders overhead, wedged against each other, and the broken ends of the wall
	for i in 13:
		var r = w.prop("rocks_b",35230+i*225.0,-690-(i*37)%60,1.25,-14,i%2==0,0.0,.75,true)
		r.scale.y *= -1.0
	for q in [[35290,1.5],[37830,1.5]]:
		w.prop("pillar",q[0],40,q[1],-13,false,0.0,.8,true)
	for i in 9:
		w.prop(["rubble","rocks_a","rocks_b"][i%3],35330+i*305.0,16,[1.0,.7,.55][i%3],-13,i%2==0,0.0,.8,true)
	w.shaft(w,36420,-900,420,900,.10,.6,-13,Color(.55,.70,1.0))
func build() -> void:
	# ground: broken floor, each gap a bed of thorns
	for q in [[34000,34720],[34980,35420],[35690,37420],[37420,39700]]:
		w.ground("crypt",[Vector2(q[0],0),Vector2((q[0]+q[1])*.5,(q[0]/20)%3*7.0),Vector2(q[1],0)],q[0] > 34000 and q[0] != 37420,q[1] < 39700 and q[1] != 37420,1.0)
	for i in 5:
		if i == 1 or i == 2:
			continue   # here the wall has fallen in, and the cavern behind it is open
		w.prop("wallcrypt",X0+640+i*1278.0,-200,1.0,-20,i%2==1,0.0,.80)
		if i < 4:
			w.prop("wallcrypt",X0+640+i*1278.0,-838,1.0,-21,i%2==0,0.0,.55)
	for i in 3:
		w.prop("wallcrypt",39460.0,-200-i*612.0,1.0,-20,false,0.0,.7)
		w.prop("wallcrypt",38190.0,-812-i*612.0,1.0,-21,true,0.0,.45)
	for x in [34160,34620,35120,35900,36500,37100,37900,38600]:
		w.prop("pillar",x,-10,1.15,-12,false,0.0,.95)
	for x in [34400,36260,37500,38260]:
		w.prop("archway",x,10,.9,-10,false,0.0,1.0)
	cavern()
	# Saint-Lune was built on top of Saint-Lune. The old street is still down here, windows and all.
	for q in [["house_b",35990,190,-.075,false,1.0],["house_a",37130,240,.095,true,1.0],["house_c",37960,260,-.06,true,.8],["mill",38560,330,.05,false,.6],["house_a",35180,300,-.12,false,.7]]:
		var h = w.prop(q[0],q[1],q[2],1.0,-15,q[4],0.0,q[5],true)
		h.rotation = q[3]
		if q[0].begins_with("house"):
			var e = w.emis(q[0],h,.62,.35)
			e.modulate = Color(.62,.80,1.0)
	for q in [["lamppost",35860,30,.16],["lamppost",37260,40,-.22],["well",36800,34,.10],["cart",35470,20,-.12],["fence",36360,20,.05],["rubble",37640,26,.14],["barrels",36250,20,.06],["rubble",36950,14,0.0],["rubble",37820,14,0.0]]:
		var p = w.prop(q[0],q[1],q[2],.92,-7,int(q[1])%20==0,0.0,1.1,true)
		p.rotation = q[3]
		if q[0] == "lamppost":
			w.emis("lamppost",p,.9,.5)
			w.lamp_light(q[1]-14+sin(q[3])*330.0,q[2]-338,460,.85,Color(1,.60,.30))
	for i in 14:
		var rt = w.prop("rootsv",34150+i*400,-640,w.rng_(i+3,.8,1.2),(-11 if i%3 else 8),i%2==0,.012,.8 if i%3 else .3,true)
		if i%3:
			rt.material.set_shader_parameter("topf",.42)
		else:
			w.hang(rt,null,-640)
	for i in 6:
		w.hang(w.prop("chains",34500+i*760,-700,1.2,-8,i%2==0,.012,.9),null,-700)
	for q in [[34850,250],[35555,260]]:
		bed(q[0],q[1])
	w.wall(X0-20,-1500,200)
	w.wall(39720,-2600,200)
	w.wall(38800,-2600,-430,80)   # the shaft's west wall, open at the foot
	w.shrine("cistern",34200)
	Land.cistern(w)
	w.lamp_light(36060,-300,720,.9,Color(.55,.72,1),false)
	w.lamp_light(36620,-420,700,.8,Color(.55,.72,1),false)
	w.lamp_light(37180,-300,720,.9,Color(.55,.72,1),false)
	w.lamp_light(38260,-300,480,.45,Color(1,.45,.32),false)
	w.shaft(w,36180,-900,260,900,.02,.55,-4,Color(.55,.70,1.0))
	w.shaft(w,39300,-2500,420,2400,.0,.65,-4,Color(.62,.74,1.0))
	# the drowned street. One wheel lets the water in, the other lets it out and pulls up the gate, and between them lies a boat
	w.enemy(36200,35760,36880,"listener")
	w.enemy(37000,36420,37380,"listener")
	for i in 2:
		var x: float = [LOW_X,HIGH_X][i]
		var v = w.prop("wheel",x,-128.0+(LEDGE if i == 1 else 0.0),.20,-5,false,0.0,1.7,true)
		v.offset = -Vector2(w.meta("wheel").w,w.meta("wheel").h)*.5
		Land.pipe(w,x,v.position.y)
		steps.append(v)
	w.plat("p_brick",HIGH_X,LEDGE,118)
	for s in [-1.0,1.0]:
		w.chain(HIGH_X+s*96.0,LEDGE-1200.0,LEDGE+6.0,-3,19.0,4.2)
	w.lamp_light(HIGH_X,LEDGE-190.0,420,.8,Color(1,.72,.42),false,true)
	w.inter("valve0",Vector2(LOW_X,0),86,"Turn",func(): await let_in(),func(): return tank == 0 and not G.flag("cist_gate"))
	w.inter("valve1",Vector2(HIGH_X,LEDGE),96,"Turn",func(): await let_out(),func(): return not G.flag("cist_gate"))
	w.inter("chigh",Vector2(HIGH_X,0),90,"Look",func(): await Pz.note(w,"cist_high"),func(): return tank == 0 and not G.flag("cist_gate"))
	raft = Raft.new()
	raft.c = self
	raft.w = w
	raft.position = Vector2(36260,0)
	w.add_child(raft)
	var tm := Tide.new()
	tm.z_index = -10
	w.add_child(tm)
	pool = ColorRect.new()
	pool.position = Vector2(33980,900)
	pool.size = Vector2(3446,1500)
	pool.z_index = 6
	pool.light_mask = 0
	pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pool.material = FX.mat("water")
	pool.visible = false
	w.add_child(pool)
	fresh()
	gate = Node2D.new()
	gate.position = Vector2(37440,0)
	gate.z_index = -4
	w.add_child(gate)
	w.prop("gate_door",0,-4,1.0,0,false,0.0,1.1,false,gate)
	w.chain(37440,-1400.0,-320.0,-5)
	gate_b = w.wall(37440,-1100,30,36)
	w.inter("cgate",Vector2(37360,0),80,"Look",func(): await Pz.note(w,"cist_gate"),func(): return not G.flag("cist_gate"))
	w.trap_at(36420,0)
	w.trap_at(36760,0)
	for x in [35250,36080,37260]:
		w.falling(x,0,"rocks_a",.42,640)
	# two of her
	w.trig("twins",38080,38240,func(): await start_twins(),func(): return not G.flag("cist_twins"))
	w.writing(37640,-330,"there are two of us now",38,-.03)
	w.writing(38420,-300,"look at me      look at me",40,.02)
	# the climb
	var P := [[39120,-150],[39420,-290],[39080,-440],[39400,-590],[39120,-740],[39470,-890],[39100,-1040],[39420,-1190],[39130,-1340],[39440,-1490],[39100,-1640],[39400,-1790]]
	for i in P.size():
		w.plat("p_brick" if i%3 else "p_stone_s",P[i][0],P[i][1],118.0 if i%3 else 92.0,i%2==0)
		# slabs slung on chains from the vault
		for s in [-1.0,1.0]:
			w.chain(P[i][0]+s*(96.0 if i%3 else 70.0),P[i][1]-1500.0,P[i][1]+6.0,-3,19.0,4.2)
	water = ColorRect.new()
	water.position = Vector2(38840,900)
	water.size = Vector2(880,2600)
	water.z_index = 7
	water.light_mask = 0
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water.material = FX.mat("water")
	w.add_child(water)
	w.trig("flood",39020,39690,func(): await start_flood(),func(): return not rising and w.pl.position.y > -60)
	w.inter("climbout",Vector2(39400,-1790),150,"Climb out",func(): await leave())
	if G.flag("cist_gate"):
		lift(true)
		raft.position.x = 36900.0
func bed(x: float, wd: float) -> void:
	## a pit packed with thorn
	for i in int(wd/40.0):
		w.prop("thorns",x-wd*.5+22+i*40.0,250+(i%3)*14,.52,-1,i%2==0,.01,3.4)
	var g := FX.glow(Color(.95,.16,.10,.42),wd*.75)
	g.position = Vector2(x,120)
	g.scale.y *= .55
	g.z_index = -2
	w.add_child(g)
	beds.append([x-wd*.5,x+wd*.5])
func fresh() -> void:
	help = Pz.Help.new([func(): (func(): br_raft = 1.0 if raft.position.x < HIGH_X-330.0 else 0.0; br_wheel = 1.0-br_raft).call(),
		func(): G.main.hud.say("The water stood up here once.",Vector2(HIGH_X-120.0,-300),4.6),
		func(): Pz.want("Push the boat under the high wheel, then let the water in." if raft.position.x < HIGH_X-330.0 else "Let the water in and climb into the boat.")],[26.0,52.0,85.0])
func deep_at(p: Vector2) -> bool:
	## over her chest
	return p.x < 37424.0 and p.x > 33960.0 and p.y > lv+62.0
func wheel_(i: int) -> void:
	w.lock()
	w.pl.act.play("interact",22,false)
	Snd.play("mill",-4,1.3)
	Snd.play("lever",0)
	FX.buzz(80,.8)
	br_raft = 0.0
	br_wheel = 0.0
	help.step()
	var tw := create_tween()
	tw.tween_property(steps[i],"rotation",steps[i].rotation+TAU*.75,.05 if G.bot else .9).set_trans(Tween.TRANS_SINE)
	await tw.finished
	w.lock(false)
func let_in() -> void:
	await wheel_(0)
	tank = 1
	lv = 60.0
	tk = 0.0
	Snd.play("rockfall",0,.7)
	Snd.play("splash",2,.6)
	FX.shake(.6)
	w.noise(Vector2(LOW_X,0),1700)
	Pz.want("")
func let_out() -> void:
	await wheel_(1)
	G.set_flag("cist_gate")
	Pz.want("")
	tank = 3 if lv < 200.0 else 0
	Snd.play("gate",0)
	Snd.play("splash",0,.5)
	FX.shake(.4)
	lift(false)
	G.shard("cist_water")
	G.save()
func lift(inst: bool) -> void:
	gate_b.collision_layer = 0
	if inst:
		gate.position.y = -330
	else:
		create_tween().tween_property(gate,"position:y",-330.0,1.6).set_trans(Tween.TRANS_BACK)
func water_(dt: float, p: Player) -> void:
	## the street fills up, stands still for as long as a held breath, and runs out through the old walls again
	if not G.flag("cist_gate"):
		help.run(dt,p.position.x > 35700.0 and p.position.x < 37440.0 and tank != 1)
		var g := 1.0+br_raft*(.4+.4*sin(FX.t*3.4))
		raft.modulate = Color(g,g,g)
		steps[0].modulate = Color.WHITE*(1.0+br_wheel*(.5+.5*sin(FX.t*3.4)))
	match tank:
		1:
			lv = maxf(TOP,lv-62.0*dt)
			if lv <= TOP:
				tank = 2
				tk = 34.0
		2:
			tk -= dt
			if tk < 6.0 and fmod(tk,1.5) < dt:
				Snd.play("rockfall",-14,1.2)
				FX.shake(.12)
			if tk <= 0:
				tank = 3
		3:
			lv += 96.0*dt
			if lv > 110.0:
				lv = 900.0
				tank = 0
				if not G.flag("cist_gate"):
					G.main.hud.hint("The street has swallowed the water again.","")
	pool.visible = lv < 600.0
	pool.position.y = lv+sin(FX.t*1.3)*3.0
	if tank in [1,3]:
		mist_t -= dt
		if mist_t < 0:
			mist_t = .5
			Snd.at("splash",Vector2(LOW_X if tank == 1 else 37380.0,lv),-10,.55)
	var in_ := deep_at(p.position)
	if in_ != wet_:
		wet_ = in_
		Snd.play("splash",-3 if in_ else -9,.9 if in_ else 1.3)
		FX.burst("splash",w.fxroot,Vector2(p.position.x,lv),8)
		p.act.lantern_on = not in_
		if in_ and not G.flag("swam") and p.ctl:
			G.set_flag("swam")
			await get_tree().create_timer(.05 if G.bot else .7).timeout
			if deep_at(p.position) and not G.main.busy:
				G.main.hud.say("The water is not cold.",p.position+Vector2(0,-260),4.2)
	# the dead do not mind it. But they cannot hear through it
	raft.float_(dt)
class Tide extends Node2D:
	## a ring of dry weed on the stone, as high as the water once stood
	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 9
		for x in range(35700,37420,14):
			var h := r.randf_range(8,34)
			var y := TOP+r.randf_range(-6,6)
			draw_line(Vector2(x,y),Vector2(x+r.randf_range(-6,6),y+h),Color(.16,.24,.20,.55),r.randf_range(2,5),true)
		for x in range(35690,37420,60):
			draw_line(Vector2(x,TOP+r.randf_range(-3,3)),Vector2(x+62,TOP+r.randf_range(-3,3)),Color(.40,.48,.44,.30),3.0,true)
class Raft extends AnimatableBody2D:
	## a boat that was forgotten in the street when the lake went down
	var w: World
	var c: Cistern
	var snd := 0.0
	var s: Sprite2D
	var tilt := 0.0
	var on_ := false
	const HW := 128.0
	const H := 62.0
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		sync_to_physics = false
		z_index = 3
		var q := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(HW*2,H)
		q.shape = r
		q.position = Vector2(0,H*.5)
		add_child(q)
		position.y = -H
		s = w.prop("boat",30,H+6,.86,0,false,0.0,1.5,true,self)
	func shove(d: float, dt: float) -> void:
		if position.y < -H-8.0:
			return
		position.x = clampf(position.x+d*118.0*dt,35860.0,37260.0)
		snd -= dt
		if snd < 0:
			snd = .55
			Snd.at("drag",position,-9,1.2)
			FX.burst("step",w.fxroot,position+Vector2(-d*110.0,H-4),6)
			w.noise(position,470)
	func float_(dt: float) -> void:
		var y0 := position.y
		var to := minf(-H,c.lv-40.0) if c.lv < 600.0 else -H
		position.y = to if absf(to-y0) < 6.0 else move_toward(y0,to,(170.0 if to < y0 else 150.0)*dt)
		var up := position.y < -H-4.0
		var p := w.pl
		var over := absf(p.position.x-position.x) < HW+18.0 and absf(p.position.y-y0) < 12.0
		if over and p.st == "move" and p.velocity.y > -100.0:
			p.position.y += position.y-y0
		tilt = lerpf(tilt,(sin(FX.t*1.4)*.022+(clampf((p.position.x-position.x)/HW,-1,1)*.045 if over else 0.0)) if up else 0.0,1.0-exp(-dt*3.0))
		s.rotation = tilt
		if position.y > y0+.2 and not over:
			# coming down: nobody stays under a boat
			var d := p.position.x-position.x
			if absf(d) < HW+24.0 and p.position.y > position.y+20.0 and p.position.y-150.0 < position.y+H:
				p.position.x += signf(d+.01)*260.0*dt
			if position.y > -H-6.0 and y0 <= -H-6.0:
				Snd.at("land_heavy",position,2,.6)
				FX.shake(.5)
				for e in w.enemies.duplicate():
					if is_instance_valid(e) and e.alive and not e.hang and absf(e.position.x-position.x) < HW+10.0 and absf(e.position.y) < 60.0:
						e.damage(4,position)
func start_twins() -> void:
	G.set_flag("cist_twins")
	w.lock()
	w.pl.act.lantern_on = false
	Snd.play("flare_empty",0)
	G.main.dark(1.0,.12)
	await get_tree().create_timer(1.3).timeout
	Snd.play("whisper_0",2)
	await get_tree().create_timer(1.5).timeout
	var a = w.enemy(w.pl.position.x-520,37500,38780,"weeper")
	var b = w.enemy(w.pl.position.x+520,37500,38780,"weeper")
	for e in [a,b]:
		e.pace = .42
		e.temp = true
		e.hp = 5
	twins = [a,b]
	twin_on = true
	w.pl.act.lantern_on = true
	Snd.play("sting",3)
	Snd.play("lamp")
	G.main.dark(0.0,.1)
	FX.shake(.6)
	FX.buzz(180,1.0)
	w.lock(false)
	G.main.hud.hint("One before you. One behind you.","")
func start_flood() -> void:
	rising = true
	wt = 0
	wy = 330.0
	w.zoom_t = .98
	Snd.play("rockfall",4)
	Snd.play("splash",4,.6)
	Snd.music("boss",.5)
	FX.shake(1.0)
	FX.buzz(260,1.0)
	G.main.hud.big("Climb.")
	await get_tree().create_timer(.1).timeout
func calm() -> void:
	## after a death: the water has gone back down to wait
	if rising:
		Snd.cur = "x"
	rising = false
	wy = 900.0
	tank = 0
	lv = 900.0
	raft.position.y = 0.0
	fresh()
	br_raft = 0.0
	br_wheel = 0.0
	Pz.want("")
	twin_on = false
	w.zoom_t = 1.12
	if G.flag("cist_twins") and not G.flag("cist_out"):
		pass
func leave() -> void:
	rising = false
	G.set_flag("cist_out")
	w.zoom_t = 1.12
	Snd.cur = "x"
	await w.go_wood()
func _process(dt: float) -> void:
	if w.zone != "cistern" or w.pl == null:
		return
	var p = w.pl
	water_(dt,p)
	# thorn beds
	for b in beds:
		if p.position.x > b[0]-10 and p.position.x < b[1]+10 and p.position.y > 96 and lv > 90.0 and p.st != "dead" and not G.main.busy:
			Snd.play("gore",0)
			w.gore(p.position+Vector2(0,-30),0,14)
			p.fall_out()
	if rising:
		wt += dt
		if not G.main.busy:
			# never lets go, never quite unfair: hurries when you are far ahead
			var gap = wy-p.position.y
			wy -= (62.0+clampf((gap-420.0)*.55,0,190))*dt
		FX.fear = maxf(FX.fear,.35)
		Snd.threat(.9)
		if fmod(wt,2.4) < dt:
			FX.shake(.22)
			Snd.play("rockfall",-12,.7)
		if randf() < dt*5.0:
			FX.burst("step",w.fxroot,Vector2(randf_range(38880,39680),p.position.y-520),20,4)
		if p.position.y > wy+70 and p.position.x > 38830 and p.st != "dead" and not G.main.busy:
			drown += dt
			if drown > .35:
				drown = 0
				Snd.play("splash",1)
				p.inv = 0
				p.hurt(p.position+Vector2(1,0))
				if p.st != "dead":
					p.velocity.y = -1280
					p.can_dj = true
					p.can_dash = true
		else:
			drown = 0
		if p.position.y < -1700:
			wy = maxf(wy,-1560.0)
	water.position.y = lerpf(water.position.y,wy,1.0-exp(-dt*8.0))
