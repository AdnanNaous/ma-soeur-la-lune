class_name Hunt extends RefCounted
## Everything that keeps Saint-Lune from being a walk: the lantern swing, the moon's gaze, ambushes, traps, hauntings.

class Swing extends Node2D:
	## the lantern on its chain, drawn as a burning crescent; also moves the real lantern light through the arc
	var pl: Player
	var t := 0.0
	var T := .24
	var f := 1.0
	var n := 0
	var tr: Array = []
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		z_index = 7
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func ang(u: float) -> float:
		var e := 1.0-pow(1.0-clampf(u,0,1),2.6)
		match n:
			1:
				return lerpf(1.25,-2.15,e)
			2:
				return lerpf(-2.6,2.0,e)
		return lerpf(-2.2,1.05,e)
	func tip(u: float) -> Vector2:
		var a := ang(u)
		var R := (128.0 if n == 2 else 106.0)*(.72+.28*sin(clampf(u,0,1)*PI))
		return Vector2(cos(a)*R*f,sin(a)*R*.82)+Vector2(20*f,-86)
	func _process(dt: float) -> void:
		t += dt
		position = pl.ipos()
		var u := t/T
		if u < 1.0:
			tr.append(tip(u))
			pl.act.lan_over = tip(u)-Vector2(0,20)
		elif not tr.is_empty():
			tr.pop_front()
			if not tr.is_empty():
				tr.pop_front()
			if pl.swing == self:
				pl.act.lan_over = null
		if tr.size() > 12:
			tr.pop_front()
		queue_redraw()
		if u > 1.0 and tr.is_empty():
			queue_free()
	func _draw() -> void:
		var m := tr.size()
		if m > 1:
			var hub := Vector2(16*f,-90)
			var P := PackedVector2Array()
			var C := PackedColorArray()
			var I := PackedInt32Array()
			for i in m:
				var k := float(i)/(m-1)
				var p: Vector2 = tr[i]
				P.append(p)
				P.append(p.lerp(hub,.10+.42*k))
				C.append(Color(1,.62,.28,k*k*.95))
				C.append(Color(.8,.10,.03,0))
				if i < m-1:
					var b := i*2
					I.append_array([b,b+1,b+2,b+1,b+3,b+2])
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,P,C)
			for i in m-1:
				draw_line(tr[i],tr[i+1],Color(1,.86,.62,float(i)/m),1.0+4.0*i/m,true)
		if t < T:
			draw_line(Vector2(18*f,-92),tip(t/T),Color(.55,.42,.32,.8),1.6,true)

# ------------------------------------------------------------------ the moon looks
class Gaze extends Node2D:
	## Every so often the moon opens its eye over open ground. Reach shade, or be learned.
	const COVER := [["the eaves",70],["the porch",905],["the porch",1660],["the porch",2070],["the porch",2765],["the arch",3330],["the roots",3935],["the shrine",3660],["the hollow trunk",4900],["the tent",6560],["the dead fir",6090],["the fir",6905],["the elm",7640],["the chapel door",8290]]
	const HW := 96.0
	var w: World
	var ph := 0            # 0 waiting, 1 warning, 2 open
	var t := 0.0
	var cd := 9.0
	var burn := 0.0
	var v := 0.0
	var hit := false
	var beat := 0.0
	func _ready() -> void:
		material = FX.add_mat()
		light_mask = 0
		z_index = 8
	func near(x: float) -> Array:
		var b: Array = []
		var bd := 1e9
		for q in COVER:
			var d := absf(q[1]-x)
			if d < bd and (q[1] < 4960.0) == (x < 5450.0):
				bd = d
				b = q
		return b
	func covered() -> bool:
		var c := near(w.pl.position.x)
		return not c.is_empty() and absf(c[1]-w.pl.position.x) < HW and absf(w.gy(w.pl.position.x)-w.pl.position.y) < 130
	func allowed() -> bool:
		var x := w.pl.position.x
		if not G.flag("flare") or G.main.busy or not w.pl.ctl or w.fight != null or w.pl.st == "dead" or w.touring:
			return false
		if not w.zone in ["village","wood","chapel"] or (x > 4940 and x < 6010) or x > 8420:
			return false
		var c := near(x)
		return absf(c[1]-x) < 900.0 and absf(w.gy(x)-w.pl.position.y) < 160
	func stop() -> void:
		ph = 0
		t = 0
		burn = 0
		cd = 13.0
	func _process(dt: float) -> void:
		var tg := 0.0
		if w.pl == null:
			return
		if ph > 0 and (not w.zone in ["village","wood","chapel"] or w.pl.st == "dead" or w.fight != null):
			stop()
		match ph:
			0:
				if allowed():
					cd -= dt
					if cd <= 0:
						ph = 1
						t = 0
						Snd.play("gaze_warn",2)
						FX.buzz(120,.5)
						G.main.hud.gaze_tip()
			1:
				t += dt
				tg = .32*minf(1,t/2.0)
				FX.fear = maxf(FX.fear,.18)
				if t > 3.4:
					ph = 2
					t = 0
					hit = false
					Snd.play("gaze",3)
					FX.shake(.35)
					FX.buzz(180,.8)
					FX.gust = 1.2
			2:
				t += dt
				tg = 1.0
				if covered():
					burn = maxf(0,burn-dt*1.4)
					beat -= dt
					if beat <= 0:
						beat = .85
						Snd.play("heartbeat",2,1.0,0)
						FX.buzz(16,.3)
				else:
					var seen := .55 if w.pl.act.lantern_on else .4
					burn += dt*seen*1.5
					FX.fear = maxf(FX.fear,.4+burn*.5)
					if randf() < dt*16.0:
						FX.burst("ember",w.fxroot,w.pl.position+Vector2(randf_range(-20,20),-randf_range(30,140)),20,4)
					beat -= dt
					if beat <= 0:
						beat = .38
						Snd.play("gaze_burn",-4)
						FX.buzz(30,.6)
					if burn >= 1.0:
						burn = .25
						hit = true
						w.pl.hurt(w.pl.position+Vector2(randf_range(-9,9),0))
						if w.alive_near(w.pl.position.x,900) < 2:
							var e := w.enemy(w.pl.position.x+(430 if randf() < .5 else -430),w.pl.position.x-900,w.pl.position.x+900,"crawler",true)
							e.wake = true
							e.temp = true
				if t > 4.6:
					if not hit:
						w.pl.light = 1.0
						G.d["unseen"] = int(G.d.get("unseen",0))+1
						G.toast.emit("save","The moon looks away","Unlearned. Your flame is whole again")
						if G.d.unseen == 3:
							G.shard("unseen3")
					stop()
					cd = randf_range(34,52)
		if ph != 2:
			burn = maxf(0,burn-dt)
		v = lerpf(v,tg,1.0-exp(-dt*3.0))
		G.main.pm.set_shader_parameter("gaze",v)
		G.main.pm.set_shader_parameter("burn",clampf(burn,0,1))
		visible = v > .02
		if visible:
			queue_redraw()
	func _draw() -> void:
		## shade that will hide you breathes cold light
		for q in COVER:
			if absf(q[1]-w.pl.position.x) > 1500:
				continue
			var y := w.gy(q[1])
			var k := v*(.75+.25*sin(FX.t*5.0))
			var c := Color(.42,.62,1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(q[1]-HW,y),Vector2(q[1]+HW,y),Vector2(q[1]+HW*.72,y-250),Vector2(q[1]-HW*.72,y-250)]),Color(c.r*.8,c.g,c.b,.24*k))
			draw_line(Vector2(q[1]-HW,y-3),Vector2(q[1]+HW,y-3),Color(c.r,c.g,c.b,k),5.0,true)
			var o := Vector2(q[1],y-292+sin(FX.t*2.6)*6)
			draw_arc(o,24,PI*.08,PI*.92,20,Color(c.r,c.g,c.b,k),3.0,true)
			for i in 3:
				var a := PI*(.28+.22*i)
				draw_line(o+Vector2.from_angle(a)*26,o+Vector2.from_angle(a)*36,Color(c.r,c.g,c.b,k),2.4,true)

# ------------------------------------------------------------------ ambushes
class Siege extends Node2D:
	## thorns close behind you; the only way on is through what comes
	var w: World
	var id := ""
	var x0 := 0.0
	var x1 := 0.0
	var waves: Array = []
	var i := -1
	var mine: Array = []
	var wl: Array = []
	var th: Array = []
	var t := 0.0
	var done := false
	var fin := Callable()
	var hy := 0.0
	func _ready() -> void:
		w.fight = self
		hy = w.pl.position.y
		for x in [x0,x1]:
			var y: float = w.gy(x,hy)
			wl.append(w.wall(x,y-1500,y+120,44))
			for k in 2:
				var s := w.prop("thorns",x+(k*2-1)*22,y+14,.9,6-k*8,k == 1,.012,1.7,true)
				s.scale.y = .01
				th.append(s)
				create_tween().tween_property(s,"scale:y",absf(s.scale.x),.45+k*.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Snd.play("creak",3,.6)
		Snd.play("sting",0)
		FX.shake(.6)
		FX.buzz(160,1.0)
		Snd.music("boss",.6)
		G.main.hud.big("They heard you.")
	func _process(dt: float) -> void:
		if done:
			return
		t += dt
		Snd.threat(.8)
		if i < 0:
			if t > 1.1:
				next()
			return
		var n := 0
		for e in mine:
			if is_instance_valid(e) and e.alive:
				n += 1
		if n == 0 and t > .7:
			if i >= waves.size()-1:
				win()
			else:
				next()
	func next() -> void:
		i += 1
		t = 0
		G.main.hud.wave(i+1,waves.size())
		for q in waves[i].size():
			var px := w.pl.position.x
			var s := 1.0 if q%2 == 0 else -1.0
			var x := clampf(px+s*randf_range(260,420),x0+70,x1-70)
			if absf(x-px) < 150:
				x = clampf(px-s*320,x0+70,x1-70)
			var e := w.enemy(x,x0+30,x1-30,waves[i][q],true)
			e.hy = w.gy(x,hy)
			e.position.y = e.hy-900-q*190
			e.wake = true
			e.temp = true
			e.bound = Vector2(x0+40,x1-40)
			mine.append(e)
	func close_() -> void:
		done = true
		w.fight = null
		for q in wl:
			q.queue_free()
		for s in th:
			var tw := w.create_tween()
			tw.tween_method(func(v): s.material.set_shader_parameter("dissolve",v),0.0,1.0,.9)
			tw.tween_callback(s.queue_free)
		Snd.cur = "x"
		Snd.music(World.ZN[w.zone].mus,2.5)
		queue_free()
	func win() -> void:
		G.set_flag("siege_"+id)
		G.d.hp = mini(G.max_hp(),int(G.d.hp)+2)
		w.pl.light = 1.0
		G.changed.emit()
		Snd.play("jingle_item",-2)
		FX.burst("moth",w.fxroot,w.pl.position+Vector2(0,-90),20,40)
		G.main.wave(w.pl.position+Vector2(0,-100))
		G.shard("siege_"+id)
		if fin.is_valid():
			fin.call()
		close_()
		G.save()

# ------------------------------------------------------------------ traps
class Trap extends Node2D:
	## a poacher's jaw in the grass. It does not care whose leg it closes on.
	var w: World
	var s: Sprite2D
	var shut := false
	var gl := 0.0
	func _ready() -> void:
		z_index = 3
		set_open(true)
	func set_open(o: bool) -> void:
		if s:
			s.queue_free()
		s = w.prop("trap_open" if o else "trap_shut",0,4,.92,0,false,0.0,1.9,false,self)
		shut = not o
	func snap(blood := true) -> void:
		set_open(false)
		Snd.at("trap",position,2)
		FX.shake(.4)
		FX.burst("step",w.fxroot,position,6,12)
		if blood:
			w.gore(position+Vector2(0,-20),0,12)
	func _process(_dt: float) -> void:
		if shut or w.pl == null or absf(position.x-FX.cam.x) > 1400:
			return
		queue_redraw()
		var p := w.pl
		if absf(p.position.x-position.x) < 26 and absf(p.position.y-position.y) < 14 and p.is_on_floor() and p.st in ["move","hurt"] and p.ctl:
			snap()
			p.inv = 0
			p.hurt(position-Vector2(p.face*4,0))
			p.velocity = Vector2.ZERO
			p.root = .55
			return
		for e in w.enemies:
			if is_instance_valid(e) and e.alive and e.st in ["chase","attack","hunt"] and absf(e.position.x-position.x) < 24 and absf(e.position.y-position.y) < 40:
				snap()
				e.damage(3,position)
				return
	func _draw() -> void:
		if not shut:
			var a := pow(maxf(0,sin(FX.t*1.6+position.x)),12.0)
			draw_line(Vector2(-30-9*a,-22),Vector2(-30+9*a,-22),Color(1,.9,.85,a),1.6,true)
			draw_line(Vector2(-30,-22-9*a),Vector2(-30,-22+9*a),Color(1,.9,.85,a),1.6,true)
class Fall extends Node2D:
	## loose ceiling: dust first, then the stone. Quick feet or a quick swing of the eyes upward.
	var w: World
	var tex_ := "rocks_a"
	var sc := .42
	var st := 0
	var t := 0.0
	var y := 0.0
	var vy := 0.0
	var top := 620.0
	var s: Sprite2D
	var hit := false
	var again := true
	func _ready() -> void:
		s = w.prop(tex_,0,-top,sc,4,false,0.0,1.1,false,self)
		s.visible = tex_ != "rocks_a"
	func rearm() -> void:
		if again:
			st = 0
			hit = false
	func _process(dt: float) -> void:
		if w.pl == null or absf(position.x-FX.cam.x) > 1300:
			return
		match st:
			0:
				if absf(w.pl.position.x+w.pl.velocity.x*.25-position.x) < 60 and absf(w.pl.position.y-position.y) < 160 and w.pl.ctl and not G.main.busy:
					st = 1
					t = 0
					Snd.at("creak",position,2,1.5)
					FX.shake(.25)
					FX.buzz(40,.5)
			1:
				t += dt
				if randf() < dt*26:
					FX.burst("step",w.fxroot,position+Vector2(randf_range(-40,40),-top*.55),20,4)
				if t > .58:
					st = 2
					vy = 200
					y = -top
					s.visible = true
			2:
				vy += 3200*dt
				y += vy*dt
				s.position.y = y
				s.rotation += dt*1.2
				if not hit and absf(w.pl.position.x-position.x) < 62 and y+position.y > w.pl.position.y-130 and y+position.y < w.pl.position.y+30:
					hit = true
					w.pl.hurt(position)
				for e in w.enemies:
					if is_instance_valid(e) and e.alive and not e.hang and absf(e.position.x-position.x) < 66 and y > -150:
						e.damage(3,position)
				if y >= 4:
					st = 3
					y = 4
					s.position.y = y
					Snd.at("rockfall",position,3)
					FX.shake(.6)
					FX.buzz(70,.8)
					FX.burst("shard",w.fxroot,position,7,14)
					FX.burst("step",w.fxroot,position,20,20)
					w.noise(position,700)
			3:
				pass

# ------------------------------------------------------------------ hauntings
class Shape extends Node2D:
	## someone standing behind a lit window. Gone when you get close enough to be sure.
	var w: World
	var sz := Vector2(84,107)
	var sheet := "watchman"
	var a: Actor
	var st := 0
	var t := 0.0
	func _ready() -> void:
		z_index = -13
		var c := Control.new()
		c.clip_contents = true
		c.size = sz
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		a = Actor.new(sheet,.98)
		a.position = Vector2(sz.x*.5,sz.y+92)
		c.add_child(a)
		a.play("idle",7)
		a.spr.modulate = Color(.0,.0,.0,.93)
		a.spr.light_mask = 0
		a.mat.set_shader_parameter("gain",0.0)
		a.mat.set_shader_parameter("rimk",0.0)
		a.mat.set_shader_parameter("ink",0.0)
	func _process(dt: float) -> void:
		if w.pl == null or absf(global_position.x-FX.cam.x) > 1300:
			return
		var dx := w.pl.position.x-(global_position.x+sz.x*.5)
		match st:
			0:
				a.face = signf(dx) if absf(dx) > 20 else a.face
				if absf(dx) < 210:
					st = 1
					t = 0
					Snd.play("whisper_%d" % (randi()%2),-6)
			1:
				t += dt
				if t > .5:
					a.position.x -= signf(dx+.01)*dt*170.0
				if t > 1.6:
					visible = false
					st = 2
class Ghost extends Node2D:
	## a figure with a lantern, far down the road, always a little too far
	var w: World
	var sheet := "elodie"
	var an := "idle"
	var reach := 560.0
	var a: Actor
	var g: Sprite2D
	var out := false
	func _ready() -> void:
		z_index = -11
		a = Actor.new(sheet,.94)
		add_child(a)
		a.play("lantern" if a.A.anims.has("lantern") else an,9)
		a.mat.set_shader_parameter("gain",.35)
		a.modulate.a = .8
		g = FX.glow(Color(.7,.82,1.0,.5),130)
		g.position = Vector2(0,-110)
		add_child(g)
	func _process(_dt: float) -> void:
		if out or w.pl == null:
			return
		var dx := w.pl.position.x-position.x
		if absf(dx) < 1500:
			a.face = signf(dx)
		g.modulate.a = .32+.10*sin(FX.t*2.3)
		if absf(dx) < reach:
			out = true
			Snd.play("whisper_1",-3)
			a.dissolve(0.0,1.0,.8,Color(.6,.75,1))
			FX.burst("moth",w.fxroot,position+Vector2(0,-90),6,18)
			var tw := create_tween()
			tw.tween_property(g,"modulate:a",0.0,.8)
			tw.tween_callback(queue_free)
class Crows extends Node2D:
	## they were watching too
	var w: World
	var b: Array = []
	var fly := false
	var t := 0.0
	func _ready() -> void:
		z_index = 2
		light_mask = 0
		for i in 7:
			b.append({"p":Vector2(randf_range(-120,120),randf_range(-3,3)),"v":Vector2.ZERO,"f":randf()*6.0,"s":randf_range(.8,1.25),"d":randf()*.35})
	func _process(dt: float) -> void:
		if w.pl == null or absf(position.x-FX.cam.x) > 1700:
			return
		if not fly and absf(w.pl.position.x-position.x) < 300:
			fly = true
			Snd.at("wings",position,3)
			Snd.at("crow",position,2)
			FX.buzz(30,.4)
			w.noise(position,500)
		if fly:
			t += dt
			for q in b:
				if t > q.d:
					q.v = q.v.lerp(Vector2(w.pl.face*(280+60*sin(q.f)),-420-70*cos(q.f)),dt*2.6)
					q.p += q.v*dt
			if t > 3.5:
				queue_free()
		queue_redraw()
	func _draw() -> void:
		for q in b:
			var c := Color(.010,.010,.016)
			var s: float = 11.0*q.s
			var p: Vector2 = q.p
			if fly and t > q.d:
				var k := sin(FX.t*21.0+q.f)
				for e in [-1.0,1.0]:
					draw_colored_polygon(PackedVector2Array([p+Vector2(0,-s*.25),p+Vector2(e*s*1.3,-s*(.5+k)),p+Vector2(e*s*2.6,-s*(.1+k*1.5)),p+Vector2(e*s*1.0,s*.35)]),c)
				draw_circle(p,s*.42,c)
			else:
				var hd := Vector2(s*.55*(1 if sin(FX.t*.7+q.f) > 0 else -1),-s*1.55)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-s*1.2,0),p+Vector2(-s*.3,-s*1.25),p+Vector2(s*.6,-s*1.2),p+Vector2(s*.5,-s*.2)]),c)
				draw_circle(p+hd,s*.42,c)
				draw_circle(p+hd+Vector2(signf(hd.x)*2,-1),1.3,Color(1,.25,.15,.8))
class Ember extends Node2D:
	## what a mended heart leaves behind
	var w: World
	var v := Vector2(0,-260)
	var t := 0.0
	func _ready() -> void:
		z_index = 9
		add_child(FX.glow(Color(1,.22,.18,.95),44))
		add_child(FX.glow(Color(1,.75,.6,1.0),14))
	func _process(dt: float) -> void:
		t += dt
		var d := w.pl.position+Vector2(0,-80)-position
		v = v.lerp(d.normalized()*(260+t*520),1.0-exp(-dt*(1.0+t*5.0)))
		position += v*dt
		if d.length() < 40:
			G.d.hp = mini(G.max_hp(),int(G.d.hp)+1)
			G.changed.emit()
			Snd.play("shard",-3,1.3)
			FX.burst("ember",w.fxroot,position,20,10)
			queue_free()
class Prints extends Node2D:
	## she leaves wet footprints. Everyone in the street can see it but her.
	var P: Array = []
	func _ready() -> void:
		z_index = -1
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		material = CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	func add(p: Vector2, snow: bool) -> void:
		P.append([p,8.0,snow])
		if P.size() > 26:
			P.pop_front()
	func _process(dt: float) -> void:
		if P.is_empty():
			return
		for q in P:
			q[1] -= dt
		if P[0][1] <= 0:
			P.pop_front()
		queue_redraw()
	func _draw() -> void:
		for q in P:
			var a := clampf(q[1]/5.0,0,1)
			draw_set_transform(q[0],0,Vector2(1,.30))
			draw_circle(Vector2.ZERO,10.0,Color(.02,.02,.04,.62*a),true,-1,true)
			if not q[2]:
				draw_arc(Vector2(0,-1),8.0,PI*1.1,PI*1.8,8,Color(.95,.45,.42,.35*a),2.2,true)
		draw_set_transform(Vector2.ZERO)
class Behind extends Node2D:
	## she is standing where you just were. Turn round and the lantern stutters; each time it comes back, she is nearer
	var w: World
	var a: Actor
	var st := 0
	var t := 0.0
	var seen := 0
	func _ready() -> void:
		z_index = 3
		a = Actor.new("weeper",1.05)
		add_child(a)
		a.play("idle",0.001)
		a.mat.set_shader_parameter("gain",.62)
		a.mat.set_shader_parameter("rimk",1.0)
		position = Vector2(w.pl.position.x-w.pl.face*620.0,0)
		position.y = w.gy(position.x,w.pl.position.y)
		Snd.at("creak",position,-4,.6)
	func _process(dt: float) -> void:
		t += dt
		var pl := w.pl
		if pl == null or w.fight != null or G.main.busy:
			queue_free()
			return
		var dx := position.x-pl.position.x
		a.face = -signf(dx)
		var look := signf(pl.face) == signf(dx)
		if st == 0:
			# unseen, she keeps her distance and never makes a sound
			if absf(dx) > 700.0:
				position.x = pl.position.x+signf(dx)*700.0
				position.y = w.gy(position.x,pl.position.y)
			if look:
				seen += 1
				st = 1
				t = 0
				Snd.play("sting" if seen == 1 else "whisper_0",-7 if seen == 1 else 0,1.0)
				FX.fear = 1.0
			elif t > 26.0:
				queue_free()
		elif st == 1:
			a.position.x = sin(FX.t*49.0)*1.6
			if t > .75:
				st = 2
				t = 0
				pl.act.lantern_on = false
				visible = false
				Snd.play("flare_empty",-4)
				FX.buzz(60,.8)
		elif st == 2 and t > .55:
			if seen >= 3:
				pl.act.lantern_on = true
				Snd.play("whisper_1",4,.7)
				G.main.scare("weeper")
				queue_free()
				return
			position.x = pl.position.x+pl.face*[420.0,190.0][seen-1]
			position.y = w.gy(position.x,pl.position.y)
			if absf(position.y-pl.position.y) > 150.0:
				pl.act.lantern_on = true
				queue_free()
				return
			visible = true
			pl.act.lantern_on = true
			Snd.at("sob",position,0,.8)
			seen += 1
			st = 1
			t = 0
class Under extends Node2D:
	## two eyes under the bed. They blink when you do not look, and they are never there when you do
	var w: World
	var t := 0.0
	var gone := false
	func _ready() -> void:
		z_index = -7
		light_mask = 0
		material = FX.add_mat()
	func _process(dt: float) -> void:
		t += dt
		if gone or w.zone != "attic" or not G.flag("lan"):
			visible = false
			return
		visible = true
		if absf(w.pl.position.x-position.x) < 150.0:
			gone = true
			Snd.at("step_wood_2",position,0,.6)
		queue_redraw()
	func _draw() -> void:
		var bl := 1.0 if fposmod(t,3.7) > .16 else .06
		var lk := clampf((w.pl.position.x-position.x)/300.0,-1,1)*2.2
		for k in [-1.0,1.0]:
			draw_set_transform(Vector2(k*11.0,0),0.0,Vector2(1.0,bl))
			draw_circle(Vector2.ZERO,5.2,Color(.70,.74,.80,.55),true,-1,true)
			draw_circle(Vector2(lk,0),2.0,Color(0,0,0,1),true,-1,true)
			draw_texture_rect(FX.tex("dot"),Rect2(-13,-13,26,26),false,Color(.62,.72,.95,.16))
		draw_set_transform(Vector2.ZERO)
