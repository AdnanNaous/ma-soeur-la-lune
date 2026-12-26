extends Node
## dev only (--pilot): plays the chapter from the first step to the credits with real button presses and logs how it went.
## godot --headless --fixed-fps 60 --path project -- --pilot [--from=wood]
var m
var w: World
var p: Player
var T := 0.0
var held := {}
var mv := 0.0
var jt := 0.0
var sc := 0.0
var rd := 0.0
var qt := 0.0
var best := 1e9
var stuck := 0.0
var last := ""
var deaths := 0
var hits := 0
var php := 5
var swings := 0
var log_t := {}
var cur := ""
var fights := 0.0
var gazes := 0
var gp := 0
var fw = null
var ft := 0.0
var use_cd := 0.0
var dropk := 0.0
var skill := 1.0
var AB = load("res://scripts/Main.gd").Ability
const BASE := ["flare","home_in","letter_done","read_stone_1","read_stone_4","inn_up","read_stone_6","siege_street","millopen","saw_mill","qte_seen","race","race_in"]
const PRE := {
	"mill":["mill",5,["lantern","key","letter"],["-race","-race_in"]],
	"crypt":["crypt",6,["lantern","key","letter"],[]],
	"under":["under",6,["lantern","key","letter"],["crypt_in","crack","road_in"]],
	"cistern":["cistern",7,["lantern","key","letter","brooch"],["crypt_in","plate","beam","siege_ossuary","weeper"]],
	"wood":["woodin",8,["lantern","key","letter","brooch"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in"]],
	"roof":["roof",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in","white","kshadow","kgate","siege_keep","keep_done","kcrank","kseed","kwater","candles","siege_red"]],
	"cliff":["chapel",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in","white","kshadow","siege_keep","kgate","keep_done","candles","siege_red","birds","see_light","castle_done"]],
	"chapel":["chapel",9,["lantern","key","letter","brooch"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing"]],
	"spirit":["spirit",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in"]],
	"keep":["keep",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in","white"]],
	"castle":["castle",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in","white","kshadow","kgate","siege_keep","keep_done","kcrank","kseed","kwater"]],
	"lake":["lake",10,["lantern","key","letter","brooch","feather"],["crypt_in","plate","beam","siege_ossuary","weeper","cist_in","cist_gate","cist_twins","cist_out","wood_in","siege_clearing","bells","siege_graves","spirit_in","white","kshadow","kgate","siege_keep","keep_done","kcrank","kseed","kwater","candles","castle_done"]]}
static func preset() -> bool:
	## --from=wood writes a save at that point of the story and continues it
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			var q = PRE.get(a.substr(7))
			if q == null:
				return false
			G.d = G.fresh()
			G.d.cp = q[0]
			G.d.q.main = q[1]
			G.d["items"] = q[2].duplicate()
			for k in BASE+q[3]:
				G.d.flags[k.trim_prefix("-")] = not k.begins_with("-")
			G.save()
			return true
	return false
func say(s: String) -> void:
	print("PILOT %5.1fs %s" % [T,s])
## --fingers: the same player, but everything goes over the glass: a thumb on the stick, fingers on the buttons, as on a phone
var glass := "--fingers" in OS.get_cmdline_user_args()
var want := {"left":0.0,"right":0.0,"up":0.0,"down":0.0}
var thumb := false
var thumb_at := Vector2.ZERO
var touches := 0
func touch(i: int, q: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform()*q
	e.pressed = on
	Input.parse_input_event(e)
	touches += 1 if on else 0
func steer() -> void:
	## where the thumb must lie for this
	var s: Vector2 = m.hud.size
	var o := Vector2(s.x*.22,s.y*.66)
	var v := Vector2((want.right-want.left)/1.35,1.0 if want.down > 0.0 else (-1.0 if want.up > 0.0 else 0.0))
	if want.right > .9 or want.left > .9:
		v.x = signf(v.x)
	if v == Vector2.ZERO:
		if thumb:
			thumb = false
			touch(0,o,false)
		return
	if absf(v.y) > .5:
		v.x *= .4
	if not thumb:
		if not m.hud.active() or not p.ctl:      # nobody can take hold of a stick that is not there
			return
		thumb = true
		thumb_at = o
		touch(0,o,true)
	var to: Vector2 = o+v*92.0*float(G.cfg.scale)
	if to.distance_to(thumb_at) > 2.0:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = get_viewport().get_screen_transform()*to
		e.relative = to-thumb_at
		Input.parse_input_event(e)
		thumb_at = to
const FINGER := {"jump":1,"strike":2,"flare":3,"dash":4,"use":5}
func hold(a: String, on: bool, v := 1.0) -> void:
	if glass:
		if want.has(a):
			var x: float = v if on else 0.0
			if absf(want[a]-x) > .01:
				want[a] = x
				steer()
			elif x > 0.0 and not thumb:
				steer()
		elif on != held.get(a,false):
			touch(FINGER[a],m.hud.B[a].p,on)
		held[a] = on
		return
	if on:
		Input.action_press(a,v)
	elif held.get(a,false):
		Input.action_release(a)
	held[a] = on
func tap(a: String) -> void:
	if glass:
		press_once(a)
		return
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	var f := InputEventAction.new()
	f.action = a
	f.pressed = false
	Input.parse_input_event.call_deferred(f)
func go(mm) -> void:
	m = mm
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50
	while not m.playing:
		await get_tree().process_frame
	w = m.world
	p = w.pl
	p.lost.connect(func(why): say("     -heart: %s at %d,%d hp %d" % [why,p.position.x,p.position.y,G.d.hp]))
	p.died.connect(func(): deaths += 1; say("DIED in %s at %d (%s)" % [w.zone,int(p.position.x),cur]))
	while m.busy or not p.ctl:
		if m.dlg.live:
			break
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skill="):
			skill = float(a.substr(8))
		if a == "--noroad":
			skip_road = true
	say("start")
	set_physics_process(true)
func _ready() -> void:
	set_physics_process(false)
var pk := 0.0
var beat := 0.0
var gl := ""
var spent := {}              # seconds in every place
var harm := {}               # hearts lost there
var quiet := 0.0             # seconds without anything to do, to see or to read
var qx := 0.0
var qz := ""
var lull := []
func eventful() -> bool:
	## a dialogue, a fight, a voice in the air, a hint, a toast, a puzzle on the screen, somebody hunting, the moon
	if m.dlg.live or m.busy or m.qte_ui.live or w.fight != null or w.gaze.ph > 0 or p.st in ["hurt","dead"]:
		return true
	if not m.hud.says.is_empty() or m.hud.toasts.size() > 0 or m.hud.big_t > 0 or m.hud.hint_t > 3.5 or m.hud.area_t > 2.0:
		return true
	if w.march.on() or w.race.run_ >= 0 or w.cist.rising or w.cist.tank > 0 or w.seek.on():
		return true
	for e in w.enemies:
		if is_instance_valid(e) and e.alive and not e.hang and e.st != "idle" and absf(e.position.x-p.position.x) < 700.0:
			return true
	return w.keeper != null and is_instance_valid(w.keeper) and w.keeper.active
func measure(dt: float) -> void:
	spent[w.zone] = float(spent.get(w.zone,0.0))+dt
	if eventful():
		if quiet > 14.0:
			lull.append([quiet,qz,int(qx),int(p.position.x)])
			say("QUIET %.0f s  %s x %d -> %d" % [quiet,qz,qx,p.position.x])
		quiet = 0.0
		qx = p.position.x
		qz = w.zone
	else:
		quiet += dt
func _process(dt: float) -> void:
	beat += dt
	if m and m.playing and w and is_instance_valid(w) and p and is_physics_processing():
		measure(dt/maxf(.05,Engine.time_scale))
	if m and m.playing and w and is_instance_valid(w) and G.goal() != gl:   # what the corner tells the player, and when
		gl = G.goal()
		say("GOAL [%s x %d] %s" % [w.zone,int(p.position.x) if p else 0,gl])
	if beat > 20.0:
		beat = 0
		var u := []
		for l in m.get_children():
			if l is CanvasLayer:
				for z in l.get_children():
					if z.get_script() and not z is Hud and not z is Dlg and not z is Lens and not z is QTE:
						u.append(z.get_class()+":"+str(z.get("ph"))+":"+str(z.get("hold")))
		say("   ... busy %s dlg %s ui %s%s" % [m.busy,m.dlg.live,u," says: "+m.dlg.tx.text.left(60) if m.dlg.live else ""])
	T += dt/maxf(.05,Engine.time_scale)
func flat(x: float) -> float:
	return w.gy(x,p.position.y)
## what a player would do next, from the state of the story alone
func goal() -> Dictionary:
	# in the air she finishes the jump she began
	if not p.is_on_floor() and lhop.has("hop") and w.zone in ["crypt","chapel","cistern","under"] and p.st == "move" and not (w.zone == "cistern" and w.cist.wet_):
		return lhop
	lhop = goal_()
	return lhop
var lhop := {}
func goal_() -> Dictionary:
	var z = w.zone
	var up := p.position.y < -300
	match z:
		"attic":
			return {"k":"attic_win"} if G.flag("lan") else {"k":"attic_lan"}
		"black":
			return {"boss":true}
		"spirit":
			return {"k":"sp_door"} if w.deep.heard() >= 3 else {"dark":true}
		"keep":
			if not G.flag("kgate"):
				var kh = w.keep.hour()
				if not G.flag("kwater"):
					return {"k":"kbowl"} if kh == 1 else {"k":"kclock"}
				if not G.flag("kseed"):
					return {"k":"kpot"} if kh == 0 else {"k":"kclock"}
				if not G.flag("kcrank"):
					if kh != 2:
						return {"k":"kclock"}
					if p.position.y < -750 and p.is_on_floor():
						return {"k":"kcrank"}
					for q in [Vector2(2612,-590),Vector2(2540,-676),Vector2(2440,-764)]:
						if p.position.y > q.y+14:
							return {"hop":q+Vector2(Keep.K0,0)}
					return {"k":"kcrank"}
				return {"k":"kwinch"} if kh == 0 else {"k":"kclock"}
			if not G.flag("kshadow"):
				var T = w.keep.turns()
				if not int(T[0]) in [0,1]:
					return {"k":"kst0"}
				if int(T[1]) != 4:
					return {"k":"kst1"}
				var cx: float = w.keep.cart.position.x
				var sd := 1.0 if cx < w.keep.best() else -1.0   # push from the far side
				if (p.position.x-cx)*sd > -30.0:
					return {"hop":Vector2(cx-sd*88.0,-100)}
				return {"x":cx+sd*400.0}
			if not G.flag("siege_keep"):
				return {"x":Keep.K0+5190}
			return {"k":"kdoor"}
		"mill":
			return {"k":"raceout"}
		"castle":
			if not G.flag("candles"):
				return {"k":"cand0"} if not w.deep.cand[0].on else {"k":"cand3"}
			if p.position.x < 54940 and p.position.y > -60:
				return {"x":54960.0}
			return {"climb":true}
		"roof":
			if not G.flag("tower_lamp"):
				return {"flame":true}
			return {"k":"roof_out"} if G.flag("see_light") else {"x":57060.0}
		"village":
			if not G.has("key"):
				if not G.flag("oil_ask") or G.has("oil") or G.flag("oil_done"):
					return {"k":"vautrin"}
				if w.road.straw.live:
					return {"straw":true}
				return {"k":"bastien"}
			if not G.flag("letter_done") or not G.flag("read_stone_1") or not G.flag("read_stone_4"):
				return {"k":"home"}
			if not G.flag("read_stone_6"):
				return {"k":"innd"}
			return {"k":"home"}
		"house":
			if w.seek.on():
				var hs = w.seek.step()
				if hs == 1:
					return {"k":"seek1"} if not up else {"down":true}
				return {"k":"seek%d" % hs} if up else {"stairs":[28960.0,-1.0]}
			if not G.flag("flare"):
				return {"k":"hearth"} if not up else {"down":true}
			if not G.flag("letter_done"):
				return {"k":"desk"} if up else {"stairs":[28960.0,-1.0]}
			if not G.flag("read_stone_4"):
				return {"k":"p2"} if up else {"stairs":[28960.0,-1.0]}
			if up:
				return {"down":true}
			if not G.flag("read_stone_1"):
				return {"k":"p1"}
			if not G.flag("read_stone_6"):
				return {"k":"home_out"}
			return {"k":"cellar"}
		"inn":
			if not G.flag("read_stone_6"):
				return {"k":"p3"} if up else {"stairs":[30060.0,1.0]}
			return {"k":"inn_out"} if not up else {"down":true}
		"under":
			return under()
		"crypt":
			if not G.has("book") and not skip_road:
				return {"k":"hole"} if G.flag("crack") else {"crack":true}
			if not w.plate_on:
				if p.position.x > w.crate.position.x-60:
					back = true
				elif p.position.x < w.crate.position.x-84:
					back = false
				if w.crate.locked:
					return {"slam":Crypt.PLATE-150.0}
				return {"over":true} if back else {"push":true}
			if not G.flag("beam"):
				if w.mirrors[0].k != World.MSOL[0]:
					return {"mir":0} if absf(p.position.x-22560.0) < 60.0 else {"x":22560.0}
				if not w.crypt.held:
					if p.position.y < -120:
						return {"down":true}
					return {"lead":true}
				for i in [2,3]:
					if w.mirrors[i].k != World.MSOL[i]:
						var y := p.position.y
						if y > -150 and p.is_on_floor():
							return {"hop":Vector2(22820,-190)}
						if (y > -290 and p.position.x < 23200.0) or (i == 2 and absf(p.position.x-23160.0) > 260.0):
							return {"hop":Vector2(23080,-345)}
						if i == 3 and p.position.x < 23380.0:
							return {"hop":Vector2(23500,-300)}
						if i == 3 and p.position.x < 23740.0:
							return {"hop":Vector2(23860,-345)}
						return {"mir":i}
				return {"wait":true}
			return {"k":"brooch"} if not G.has("brooch") else {"k":"lift"}
		"cistern":
			if not G.flag("cist_gate"):
				var C: Cistern = w.cist
				var bx: float = C.raft.position.x
				if C.tank == 0 and bx < Cistern.HIGH_X-330.0:
					return {"raft":true}
				if C.tank == 0:
					return {"k":"valve0","soft":true}
				if p.position.y < Cistern.LEDGE+20.0:
					return {"k":"valve1"}
				if p.position.y < C.raft.position.y+8.0 and p.is_on_floor():
					return {"hop":Vector2(Cistern.HIGH_X-(60.0 if bx < Cistern.HIGH_X else -60.0),Cistern.LEDGE)} if C.lv < Cistern.TOP+12.0 else {"stay":bx}
				return {"onraft":true}
			if p.position.x < 38960:
				return {"x":39060.0}
			if p.position.y < -1720:
				return {"k":"climbout"}
			return {"climb":true}
		"wood":
			if p.position.x > 6300:
				if not G.flag("met_corbeau"):
					return {"k":"corbeau"}
				if not G.flag("b_note"):
					return {"k":"blast"}
			if p.position.x < 5950 and p.position.x > 4880:
				for i in 2:
					if not w.flowers[i].o and absf(w.flowers[i].position.x-p.position.x) < 430 and p.is_on_floor():
						return {"flare":true}
			return {"x":6900.0}
		"chapel":
			if G.has("salt") and not G.flag("bells"):
				if p.position.y < w.gy(p.position.x)-120 and p.is_on_floor():
					return {"down":true}
				for i in 3:
					if not G.flag("salt%d" % i):
						return {"k":"salt%d" % i}
			if not G.flag("bells"):
				var D = w.duet
				if D.ph == 0:
					return {"x":6990.0}
				if D.ph == 3 or (D.ph == 1 and (D.sing >= 0 or D.called == 0 or (D.i == 0 and D.t > 9.5))):
					return {"wait":true}
				var b: int = D.half()[mini(D.i,2)]
				if b == 2:
					if p.position.y > -120:
						return {"hop":Vector2(7205,w.bells[1].y)}
					if p.position.y > -280:
						return {"hop":Vector2(7400,w.bells[2].y)}
				return {"bell":b}
			if not G.has("feather"):
				return {"k":"altar"}
			return {"cliff":true}
		"lake":
			if G.flag("boss"):
				return {"x":15480.0}
			if p.position.x < 8960 and p.position.y > -400:
				return {"cliff":true}
			if p.position.x < 8960:
				return {"x":8990.0}
			if w.march.on():
				return {"hide":true}
			return {"x":13420.0} if not G.flag("chased") or not w.lk.has("wa") else {"boss":true}
	return {"wait":true}
var skip_road := false
var ride: AnimatableBody2D = null
func under() -> Dictionary:
	var x := p.position.x-Road.R0
	if x > 3530 and p.position.y > -400:
		if not G.has("book"):
			return {"k":"book"}
		if not G.flag("siege_under"):
			return {"x":Road.R0+4660}
		return {"k":"roadout"}
	# the stones, one after another; a moving one is waited for, then ridden to its far end
	var L: Array = []
	for c in w.get_children():
		if c is World.Plat and c.position.x > Road.R0:
			L.append(c)
	L.sort_custom(func(a,b): return a.position.x < b.position.x)
	var on: World.Plat = null
	for c in L:
		if absf(c.position.x-p.position.x) < c.hw+16 and absf(c.position.y-p.position.y) < 30 and p.is_on_floor():
			on = c
	if on is Road.Lift:
		var li := on as Road.Lift
		if li.position.distance_to(li.b) > 34:
			return {"stay":li.position.x}
	var nx: World.Plat = null
	for c in L:
		var ax: float = (c as Road.Lift).a.x if c is Road.Lift else c.position.x
		if ax > (on.position.x+40 if on else p.position.x+30) and c != on:
			nx = c
			break
	if nx == null or x > 3380:
		return {"hop":Vector2(Road.R0+3600,-140)}
	if nx is Road.Lift and nx.position.distance_to((nx as Road.Lift).a) > 60:
		return {"stay":on.position.x if on else p.position.x} if on == null or not on is Road.Crumble else {"hop":nx.position}
	return {"hop":nx.position}
func ground_ahead(d: float, dist: float) -> bool:
	var sp := p.get_world_2d().direct_space_state
	var o := p.global_position+Vector2(d*dist,-30)
	var q := PhysicsRayQueryParameters2D.create(o,o+Vector2(0,190 if dist > 0 else 420),1)
	return not sp.intersect_ray(q).is_empty()
func threat() -> Shade:
	var b: Shade = null
	var bd := 380.0
	for e in w.enemies:
		if is_instance_valid(e) and e.alive and not e.hang and e.st != "drop" and absf(e.position.y-p.position.y) < 130:
			if e.kind == "listener" and e.st == "idle" and absf(e.position.x-p.position.x) > 130:
				continue
			var d := absf(e.position.x-p.position.x)
			if d < bd:
				bd = d
				b = e
	return b
func jump_now(h := .30) -> void:
	if jt <= 0:
		jt = h
func _physics_process(dt: float) -> void:
	if not is_instance_valid(w) or w != m.world:
		if m.world == null or G.flag("finished"):
			finish()
			set_physics_process(false)
		return
	if G.d.hp < php:
		hits += php-G.d.hp
		harm[w.zone] = int(harm.get(w.zone,0))+php-int(G.d.hp)
	php = G.d.hp
	sc -= dt
	use_cd -= dt
	jt -= dt
	mv = 0.0
	var rdt := dt/maxf(.05,Engine.time_scale)
	# story beats: read at a human pace, solve puzzles after a human pause
	if w.keeper != null and is_instance_valid(w.keeper):
		watch_k(w.keeper)
	if m.qte_ui.live and m.qte_ui.st.live:
		sing(m.qte_ui.st)
		release()
		return
	if m.qte_ui.live:
		qt += rdt
		if qt > .34/skill:
			qt = 0
			m.qte_ui.hit()
		release()
		return
	qt = 0
	if m.dlg.live:
		rd += rdt
		if not m.dlg.ch.is_empty():
			if rd > 1.2:
				rd = 0
				m.dlg.chosen.emit(randi()%m.dlg.ch.size())
		elif rd > .5+m.dlg.tx.text.length()/24.0:
			rd = 0
			m.dlg.typing = false
			m.dlg.next_.emit()
		release()
		return
	for l in m.get_children():
		for z in l.get_children():
			if z is Epilogue:
				if z.ph != eph:
					eph = z.ph
					say("epilogue: %s" % eph)
				if z.ph == "last":
					finish()
					set_physics_process(false)
				release()
				return
	for c in m.ui.get_children():
		if c is LetterPz or c is Moonlock or is_instance_of(c,AB):
			rd += rdt
			if c is LetterPz and rd > 45.0 and not c.fin:
				c.finish()
				rd = 0
			elif c is Moonlock and rd > 40.0 and not c.solved:
				c.solve()
				rd = 0
			elif is_instance_of(c,AB) and rd > 5.0:
				c.end = true
				rd = 0
			release()
			return
	for l in m.get_children():
		for z in l.get_children():
			if z is Finale:
				z.down = true
				z.fp = z.p
				if not z.ch.is_empty():
					pk += rdt
					if pk > 3.0:
						pk = 0
						z.pick(randi()%2)
	if m.busy or not p.ctl or p.st == "dead":
		rd = 0
		release()
		return
	var g := goal()
	var key = str(g.keys()[0])+("" if g.has("stay") or (g.has("hop") and w.zone == "under") else str(g.values()[0]))+w.zone
	if key != last:
		last = key
		cur = key
		best = 1e9
		stuck = 0
		say("-> %s  hp %d" % [key,G.d.hp])
	act(g,dt)
	if w.fight != null:
		if fw != w.fight:
			fw = w.fight
			say("   siege %s begins, hp %d" % [fw.id,G.d.hp])
			ft = 0.0
		fights += dt
		ft += dt
		if fmod(ft,3.0) < dt:
			say("   wave %d t %.0f x %d hp %d: %s" % [fw.i,ft,p.position.x,G.d.hp,str(fw.mine.filter(func(e): return is_instance_valid(e) and e.alive).map(func(e): return [e.kind,e.st,int(e.position.x),int(e.position.y),e.hang,e.hp]))])
	elif fw != null:
		say("   siege over after %.0fs, hp %d" % [ft,G.d.hp])
		fw = null
	if w.gaze.ph == 2 and gp != 2:
		gazes += 1
	if gp == 2 and w.gaze.ph != 2:
		say("   gaze closed, hp %d" % G.d.hp)
	gp = w.gaze.ph
	hold("left",mv < -.1,absf(mv))
	hold("right",mv > .1,absf(mv))
	hold("jump",jt > 0)
	hold("down",dropk > 0)
	if hv > 0:
		hv -= dt
		hold("strike",hv > 0)
	if upk > 0:
		upk -= dt
		hold("up",upk > 0)
	dropk -= dt
	stuck += dt
	var far := left(g)
	if far < best-60.0:      # she is getting there, only slowly
		best = far
		stuck = 0
	if stuck > 45.0 and w.fight == null:
		say("STUCK %s at %s in %s" % [key,str(p.position.round()),w.zone])
		stuck = 0
		unstick(g)
func left(g: Dictionary) -> float:
	## how far it still is
	if g.has("k"):
		for i in w.inters:
			if i.id == g.k:
				return p.position.distance_to(i.p)
	if g.has("x"):
		return absf(p.position.x-float(g.x))
	if g.has("hop"):
		return p.position.distance_to(g.hop)
	return 1e9
func release() -> void:
	for a in ["left","right","jump","down","strike","flare","dash"]:
		hold(a,false)
func press_once(a: String) -> void:
	if glass:
		if not held.get(a,false):
			touch(FINGER[a],m.hud.B[a].p,true)
			get_tree().create_timer(.05,true,true).timeout.connect(func(): touch(FINGER[a],m.hud.B[a].p,false))
		return
	Input.action_press(a)
	get_tree().create_timer(.05,true,true).timeout.connect(func(): Input.action_release(a))
func unstick(g: Dictionary) -> void:
	if g.has("k"):
		for i in w.inters:
			if i.id == g.k:
				p.place(Vector2(i.p.x,i.p.y-4))
	elif g.has("x"):
		p.place(Vector2(p.position.x+300,w.gy(p.position.x+300)-6))
func act(g: Dictionary, dt: float) -> void:
	var x := p.position.x
	# 1. the moon
	if w.gaze.ph > 0 and w.fight == null:
		var c: Array = w.gaze.near(x)
		if not c.is_empty():
			if absf(c[1]-x) > 40:
				walk(c[1],1.0)
			fight_near()
			return
	# 2. whatever is trying to kill us
	var e := threat()
	if g.has("boss"):
		boss()
		return
	if e != null and (w.fight != null or not (w.zone == "lake")):
		if e.kind == "weeper" and (g.has("lead") or g.has("mir")):
			pass
		elif e.kind == "weeper":
			if absf(e.position.x-x) < 210:
				face_to(e.position.x)
				if e.st != "stun" and p.light > .36 and use_cd < 0:
					use_cd = 1.4
					press_once("flare")
				swing()
				return
			if signf(e.position.x-x) == signf(mv) or true:
				face_to(e.position.x)
				if absf(e.position.x-x) < 330:
					mv = signf(e.position.x-x)*.5
					return
		else:
			combat(e)
			return
	elif w.fight != null:
		mv = 0
		if p.position.y < w.gy(p.position.x)-60:
			dropk = .3
		return
	# 3. the road
	if g.has("stay"):
		mv = clampf((float(g.stay)-x)/60.0,-.5,.5) if absf(float(g.stay)-x) > 10 else 0.0
		return
	if g.has("crack"):
		if absf(Road.CRACK+75-x) > 16:
			walk(Road.CRACK+75,.7)
		else:
			face_to(Road.CRACK)
			if hv <= 0 and sc < 0:
				hv = 1.05
				sc = 1.6
		return
	if g.has("straw"):
		var st = w.road.straw
		if absf(st.position.x-78-x) > 14:
			walk(st.position.x-78,.7)
			return
		face_to(st.position.x)
		if sc < 0 and hv <= 0:
			if st.step == 1:
				hv = 1.05
				sc = 1.4
			else:
				if st.step == 2:
					hold("up",true)
					upk = .14
				sc = .5
				press_once("strike")
		return
	if g.has("hop"):
		var h: Vector2 = g.hop
		if p.is_on_floor():
			if absf(h.x-x) > (160 if w.zone != "under" else 300) and not p.is_on_wall() and ground_ahead(signf(h.x-x),40):
				walk(h.x,1.0)
			else:
				mv = signf(h.x-x)*clampf(absf(h.x-x)/70.0,.3,1.0)
				jump_now(.5)
		else:
			mv = signf(h.x-x) if absf(h.x-x) > 12 else 0.0
		return
	if g.has("climb"):
		if p.is_on_floor() or ctgt == Vector2.ZERO:
			var P: Array = []
			for c in w.get_children():
				if c is World.Plat and absf(c.position.x-p.position.x) < 700 and c.position.y < p.position.y-24:
					P.append(c.position)
			if P.is_empty():
				ctgt = p.position+Vector2(420,-200)
				mv = 1.0
				jump_now(.42)
				return
			P.sort_custom(func(a,b): return a.y > b.y)
			ctgt = P[0]
		var q: Vector2 = ctgt
		stuck = minf(stuck,20)
		if absf(q.x-x) > 60:
			mv = signf(q.x-x)
		if p.is_on_floor() and absf(q.x-x) < 250:
			jump_now(.42)
		return
	if g.has("k"):
		for i in w.inters:
			if i.id == g.k:
				if absf(i.p.x-x) < minf(i.r*.6,50):
					if p.is_on_floor() and use_cd < 0:
						if w.near.is_empty() or w.near.id != g.k:
							walk(i.p.x,.5)
						else:
							use_cd = .8
							stuck = 0
							tap("use")
				else:
					walk(i.p.x,.55 if g.has("soft") and ground_ahead(signf(i.p.x-x),130) and x > 35700 else 1.0)
	elif g.has("dark"):
		if p.light > .6 and w.deep.reveal < .1 and use_cd < 0:
			use_cd = 1.0
			press_once("flare")
		walk(49300.0,1.0)
	elif g.has("push"):
		mv = 1.0
	elif g.has("over"):
		mv = -1.0
		if w.crate.position.x < x and x-w.crate.position.x < 150 and p.is_on_floor():
			jump_now(.4)
	elif g.has("x"):
		walk(g.x,1.0)
	elif g.has("stairs"):
		var f: float = g.stairs[0]
		if p.position.y < -8:
			mv = g.stairs[1]
		elif absf(x-f) > 24 and not climbing:
			walk(f,1.0)
		else:
			climbing = true
			mv = g.stairs[1]
		if absf(x-f) > 700:
			climbing = false
	elif g.has("down"):
		dropk = .3
		if p.position.y > -460:
			mv = -.4
	elif g.has("hide"):
		var cx: float = w.march.near(x)
		if absf(cx-x) > 40.0:
			walk(cx,1.0)
	elif g.has("flame"):
		# from stone to stone while the air is still. At the lamp: past it, turn round, light it
		var F: Flame = w.flame
		var q := F.lee(x)
		var last := Flame.R+Flame.LAMP
		var sp: bool = F.ph == 0 and F.t < 1.6
		if x > last-30.0:
			if absf(last+70.0-x) > 30.0:
				walk(last+70.0,1.0)
			elif use_cd < 0 and F.ph == 0:
				use_cd = 1.2
				press_once("flare")
			if p.light < .34:
				fl_back = true
		if fl_back:
			walk(Flame.R+Flame.LEE[2]-20.0,1.0)
			if q == 2 and p.light > .95:
				fl_back = false
			return
		if x <= last-30.0:
			if q >= 0 and not (sp and p.light > .9):
				if absf(Flame.R+Flame.LEE[q]-30.0-x) > 24.0:
					walk(Flame.R+Flame.LEE[q]-30.0,.6)
			else:
				var to := last+70.0
				for z in Flame.LEE:
					if Flame.R+z-30.0 > x+80.0:
						to = Flame.R+z-30.0
						break
				walk(to,1.0)
	elif g.has("raft"):
		# from the left side, in short pushes, and quietly when somebody is close
		var bx: float = w.cist.raft.position.x
		if x < bx-260.0:
			walk(bx,.55 if x > 35700 else 1.0)
		elif x > bx-130.0:
			mv = -1.0
			if x-bx < 200.0 and p.is_on_floor():
				jump_now(.4)
		else:
			mv = 1.0
	elif g.has("onraft"):
		var bx: float = w.cist.raft.position.x
		mv = signf(bx-x)
		if not w.cist.wet_ and absf(bx-x) > 240.0:
			walk(bx,1.0)
			return
		if p.is_on_floor() and absf(bx-x) < 190.0:
			jump_now(.4)
	elif g.has("slam"):
		if absf(float(g.slam)-x) > 16:
			walk(g.slam,.8)
		else:
			face_to(x+100)
			if hv <= 0 and sc < 0 and w.crypt.stone.st == 0:
				hv = 1.05
				sc = 2.4
	elif g.has("lead"):
		# stand on the far side of the empty stone, back turned, and look round when the light falls on her
		var her: Shade = w.crypt.her
		var side := -1.0 if her.position.x >= Crypt.PLINTH-60.0 else 1.0
		var tx := Crypt.PLINTH+side*230.0
		if absf(tx-x) > 26 and not w.crypt.in_place():
			walk(tx,.9)
		elif w.crypt.in_place():
			lead_t += dt
			if lead_t > .18/skill:
				face_to(her.position.x)
		else:
			lead_t = 0.0
			face_to(x+side*100.0)
	elif g.has("mir"):
		var i: int = g.mir
		var mp: Vector2 = w.mirrors[i].p
		if use_cd < 0:
			use_cd = .7
			w.touch_world(w.to_uv(mp))
	elif g.has("bell"):
		var b = w.bells[g.bell]
		if absf(b.x-x) > 80:
			walk(b.x,.55 if absf(b.x-x) < 900 else 1.0)
		elif use_cd < 0 and p.is_on_floor():
			use_cd = .9
			w.touch_world(w.to_uv(Vector2(b.x,b.y-215)))
	elif g.has("flare"):
		if p.light > .4 and use_cd < 0:
			use_cd = 1.0
			press_once("flare")
	elif g.has("cliff"):
		if x < 8640:
			walk(8652,1.0)
		else:
			mv = 1.0
			if p.is_on_floor():
				jump_now(.42)
			elif p.velocity.y > -60 and p.can_dj and jt < -.05:
				jump_now(.42)
var eph := ""
var climbing := false
var back := false
var ctgt := Vector2.ZERO
func walk(tx: float, v: float) -> void:
	var x := p.position.x
	var d := signf(tx-x)
	mv = d*v
	if p.st != "move":
		return
	if p.is_on_floor():
		if not ground_ahead(d,34+absf(p.velocity.x)*.05) and p.position.y > -900:
			jump_now(.45)
		elif p.is_on_wall() and p.pushing == null:
			jump_now(.4)
		for q in w.traps:
			if not q.shut and absf(q.position.y-p.position.y) < 30:
				var k: float = (q.position.x-x)*d
				if k > 0 and k < 60+absf(p.velocity.x)*.10:
					jump_now(.22)
		for h in w.get_children():
			if h is World.Hand and (h.position.x-x)*d > -20 and (h.position.x-x)*d < 110:
				jump_now(.35)
	else:
		# over a hole: use everything we have
		if p.velocity.y > 60 and not ground_ahead(0,0):
			if G.has("feather") and p.can_dj and jt < -.05:
				jump_now(.4)
			elif G.has("brooch") and p.can_dash:
				press_once("dash")
	for f in w.falls:
		if f.st == 1 and absf(f.position.x-x) < 90:
			mv = d
func face_to(x: float) -> void:
	if signf(x-p.position.x) != p.face:
		mv = signf(x-p.position.x)*.3
var hv := 0.0
var fl_back := false
var lead_t := 0.0
var upk := 0.0
var used := {}
func swing() -> void:
	if hv > 0:
		return
	if sc < 0:
		# use the whole hand: a held blow, a lift, something from the air
		var z := randf()
		if z < .10 and p.is_on_floor():
			hv = 1.05
			sc = 1.3/skill
			swings += 1
			return
		elif z < .22 and p.is_on_floor():
			hold("up",true)
			upk = .12
		elif z < .30 and not p.is_on_floor():
			dropk = .12
			hold("down",true)
		sc = .24/skill
		swings += 1
		press_once("strike")
func fight_near() -> void:
	var e := threat()
	if e and absf(e.position.x-p.position.x) < 150:
		swing()
func combat(e: Shade) -> void:
	var dx := e.position.x-p.position.x
	var ad := absf(dx)
	stuck = 0
	if e.st == "attack" and e.kind == "crawler" and e.lunged and ad > 40:
		jump_now(.25)
	if ad > 128:
		mv = signf(dx)*(1.0 if e.kind != "listener" else .5)
		if e.st == "attack" and not e.lunged:
			mv = -signf(dx)*.5
	else:
		if p.face != signf(dx):
			mv = signf(dx)*.4
		if e.st != "attack" or randf() < .06*skill or e.t > .16/skill:
			swing()
	if p.light > .95 and ad < 260 and G.flag("flare") and w.alive_near(p.position.x,300) > 1 and use_cd < 0:
		use_cd = 2.0
		press_once("flare")
var sung := [0,0,0,0]
func watch_k(k) -> void:
	if k.mode != kmode:
		if k.mode in ["song","blow","turn","dead"] or kmode == "song":
			say("   keeper %s -> %s, third %d, left %d, guard %.0f, hearts %d, notes %s" % [kmode,k.mode,k.phase()+1,k.hp,k.guard,G.d.hp,sung])
		kmode = k.mode
		react = randf_range(.02,.12)/skill+(randf_range(.1,.5) if randf() > skill+.12 else 0.0)   # how late she sees it this time
		calm = randf()
func sing(st: Strophe) -> void:
	## taps like a hand does: near the beat, a little early or late, and now and then not at all
	for n in st.all_():
		if n.q >= 0 or n.on:
			continue
		if not n.has("plan"):
			var z := 1.0-skill
			n["plan"] = randfn(.006,lerpf(.030,.128,z/.6)) if randf() > z*.28 else 9.0
			if n.has("fin"):
				n["plan"] = randf_range(-.05,.3)
			if n.has("wait"):      # the first light of all waits for her: she takes it when it is full
				n["plan"] = -randf_range(.02,.20)
		var e: float = st.beat.pos-float(n.t)
		if e >= float(n.plan):
			var q0: int = n.q
			st.poke()
			n["plan"] = 9.0
			if n.q != q0:
				sung[clampi(n.q,0,3)] += 1
			elif n.on:
				sung[clampi(int(n.q0),0,3)] += 1
		return
func boss() -> void:
	var k = w.keeper
	if k == null or not is_instance_valid(k):
		return
	stuck = 0
	var dx = k.position.x-p.position.x
	var s := signf(dx)
	var out := -s if absf(p.position.x-s*90.0-13870) < 760 else s
	for q in k.waves:
		if absf(q.x-p.position.x) < 150 and signf(p.position.x-q.x) == q.d:
			jump_now(.35)
	for h in w.get_children():
		if h is World.Hand and absf(h.position.x-p.position.x) < 84 and h.t > react:
			mv = -signf(h.position.x-p.position.x+.01)
			if h.t > .34:
				jump_now(.35)
			return
		if h is Keeper.Spear and absf(h.position.x-p.position.x) < 96 and h.t > .2+react and h.t < .95:
			mv = -signf(h.position.x-p.position.x+.01)
			return
	if k.opening() or k.mode == "stagger":
		if absf(dx) > 175:
			mv = s
		else:
			face_to(k.position.x)
			if k.exposed and p.light > .36 and use_cd < 0:
				use_cd = 1.2
				press_once("flare")
			swing()
		return
	var tt: float = k.T-k.t-react             # what is left of his warning
	match k.mode:
		"sweep","reach":
			if tt < .10 and tt > -.30 and p.is_on_floor():
				jump_now(.42)
			elif p.velocity.y > -120 and p.can_dj and jt < -.03 and not p.is_on_floor() and k.t < k.T+.3:
				jump_now(.42)
		"slam":
			# out of the first ring, then back into it
			var d1: float = k.position.x+k.dir*185.0
			var d2: float = k.position.x+k.dir*450.0
			if k.t < react:
				pass
			elif k.seq == 0:
				if absf(p.position.x-d1) < 215:
					mv = -s if p.position.x*k.dir > (d1-30)*k.dir and absf(p.position.x+k.dir*200-13870) < 850 else s
					if mv == s and absf(dx) < 150 and G.has("brooch") and p.can_dash:
						press_once("dash")
			elif k.seq == 1 and absf(p.position.x-d2) < 205:
				mv = s
		"charge":
			if k.t > react and absf(dx) < 420.0 and k.t > k.T-.1 and p.is_on_floor():
				jump_now(.5)
			elif p.velocity.y > -160 and p.can_dj and not p.is_on_floor() and jt < -.03 and k.t < k.T+1.0:
				jump_now(.42)
		"shrug":
			mv = -s
			if tt < .22 and p.is_on_floor():
				jump_now(.42)
		"gone":
			if absf(dx) < 200.0:
				mv = out
		"summon":
			if absf(dx) > 200.0:
				mv = s*.8
		"walk":
			if k.cd < .5 or k.nx != "" or k.left_ <= 0:
				mv = out if absf(dx) < 260.0 else 0.0
			elif absf(dx) > 330.0:
				mv = s
			elif calm < .15 and absf(dx) < 190 and hv <= 0 and sc < 0:
				face_to(k.position.x)
				hv = 1.05
				sc = 1.6
			elif absf(dx) < 210:
				mv = out
var kmode := ""
var react := .1
var calm := 0.0
func finish() -> void:
	for z in spent:
		say("AREA %-8s %4.1f min  hearts lost %d" % [z,spent[z]/60.0,harm.get(z,0)])
	say("blows %s" % str(p.n_used))
	say("song: missed %d, weak %d, good %d, clean %d" % sung)
	say("CREDITS. total %.1f min, deaths %d, hearts lost %d, swings %d, siege time %.0fs, gazes %d, shards %d, lamps %d, feathers %d" % [T/60.0,deaths,hits,swings,fights,gazes,G.d.shards.size(),G.d.lamps.size(),int(G.d.crows)])
	get_tree().quit()
