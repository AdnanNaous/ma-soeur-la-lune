class_name Loader extends Control
## The way into a place is a small scene of that place: painted layers with fog between them, one thing that moves, one thing
## that is gone when you look again, the name, one line, and a red thread that is pulled through the dark until the way is open.
##   await loader.open("crypt", func(): return how_far_0_to_1)    returns when nothing of the old place can be seen any more
##   await loader.close()                                          waits for the thread, then lets the scene thin into the world
## The layers are baked by source/art/loadscenes.py (tex/ls_*, data/loadscenes.json). If tex/load_<place>_0.webp exists, those are used.
const OF := {"village":"village","wood":"wood","chapel":"chapel","lake":"lake","black":"lake","crypt":"crypt","house":"home","inn":"inn","cistern":"cistern","attic":"attic","spirit":"dark","castle":"redhouse","keep":"stair","under":"road","roof":"roof"}
const NAME := {"attic":"Your Room","village":"Saint-Lune","home":"Maison Aubert","inn":"L'Auberge du Croissant","crypt":"Beneath Saint-Lune","cistern":"The Drowned Stair","wood":"The Hollow Wood","chapel":"The Drowned Chapel","dark":"The Dark","stair":"The Stair of Nine Nights","redhouse":"The Red House","roof":"Above the Red House","lake":"Lac des Oubliés","road":"The Road Under the Road","death":"","start":"Nine Nights"}
## what the place would say about itself. Never advice
const LINE := {
	"attic":["Somebody made this bed for you.","The window looks at the lake. It always did.","The house is quiet the way people are quiet when you walk in."],
	"village":["Every lamp is lit. Nobody says for whom.","They put their faces away before dark.","The bell has not rung for nine nights. They still count."],
	"home":["Two cups on the table. One of them is dry.","The clock stopped at nine. Somebody still winds it.","The third stair always creaked. It does not creak for you."],
	"inn":["Supper is at seven. It has been seven for a long time.","The chairs are taken. The coats are wet.","Nobody here ever asks for the bill."],
	"crypt":["The oldest names are at the bottom, and written very small.","The water comes through the wall. It always comes from the lake.","Somebody has been crying here since before you came."],
	"cistern":["They built the village on top of a village. The first one is still waiting.","Every house down here has its door open.","Do not call out. Somebody would answer."],
	"wood":["The trees lean toward the lake. All of them.","Count the trees if you like. There is always one more.","The snow lies on everything here but you."],
	"chapel":["The bells know one song. Nobody remembers teaching it to them.","Somebody still puts flowers on the graves. Nobody has seen who.","It stands open for anyone who can sing."],
	"dark":["Élodie was afraid of it. You told her it was empty.","There is a floor. Most of the time.","The same door, again."],
	"stair":["Three nights live in this room. They are polite to each other.","Somebody counted the steps, and stopped at nine.","The candles are shorter than they were tomorrow."],
	"redhouse":["The curtains are closed, so that the house cannot look out.","There are more candles than there were a moment ago.","It has your mother's furniture, and nobody's smell."],
	"roof":["From up here you can see the lake. It can see you too.","The wind is full of feathers. None of them come down.","Something is asleep behind the chimney."],
	"lake":["The ice is thick enough for one.","It froze early that year.","A light goes out on the ice every night. It never comes back in."],
	"road":["Somebody walked here every day, to write one line.","The middle of every step is worn away.","There is a page for everyone."],
	"death":["Not yet.","She is still calling.","Go back.","Not without her."],
	"start":["Something fell out of the sky, and the moon stood still.","Nobody in Saint-Lune has slept since."]}
## the hands: only on the very first evening, and after she has fallen
const HANDS := ["Left thumb: walk. Push further to run.","If it glows, you can touch it.","The lantern is a weapon. Tap to strike, hold to strike hard."]
const AGAIN := ["When their eyes flash, strike. The blow goes back to them.","Hold the lantern button for a heavy blow. It shakes the ground.","Push up and tap: they fly. In the air, pull down and tap: you fall on them.","When the world goes grey, touch the light: tap it, hold it, or swipe the way it points.","When the moon opens its eye, stand in the cold blue light.","The tall ones cannot see you. They hear you run. Walk.","A trap closes on anybody. Lead them over it.","The Weeping Woman only moves when you turn your back.","The Moon Flare lights cold lamps, opens flowers and burns the dead.","Shrines heal you and remember you.","Pull the stick down to drop through thin floors.","Wipe the glass with your finger."]
## the rendered scenes (tex/load_*, by source/art/bl): who stands there and is gone when you look again [middle, feet, height, from which
## share of the way on it is empty], and which flames move [x, y, reach, strength]. On the same stage of 2400x1000
const WHO := {"village":[1080,304,74,.60],"start":[922,690,62,.62],"dark":[1230,706,205,.55],"crypt":[1206,664,120,.58],"road":[1206,622,96,.60],"stair":[1200,470,128,.55],"redhouse":[1206,742,250,.60],"cistern":[1206,612,120,.60],"wood":[1690,760,170,.62],"inn":[1990,905,330,.58],"attic":[1352,600,150,.55],"chapel":[2010,770,190,.62],"lake":[1130,610,80,.60]}
const LIT := {"village":[[1080,262,130,.30]],"start":[[922,654,110,.30]],"attic":[[1300,548,120,.42]],"home":[[1272,628,130,.42]],"inn":[[880,690,120,.34],[712,630,90,.30],[1072,618,80,.26],[1730,664,90,.30],[1748,240,120,.30]],"crypt":[[2062,682,110,.40]],"cistern":[[1058,410,120,.32],[1346,450,110,.30]],"dark":[[1230,560,210,.26]],"redhouse":[[280,484,170,.34],[2120,484,170,.34],[668,500,90,.26],[1732,500,90,.26]],"road":[[1266,706,120,.42]],"lake":[[880,860,110,.36]],"chapel":[[988,860,120,.36],[1478,850,120,.36]],"stair":[[820,760,110,.24],[1580,760,110,.24]]}
const SW := 2400.0
const SH := 1000.0
var m: Node
var live := false            # the scene is up, or on its way
var covered := false         # nothing behind it can be seen
var place := ""
var progress := Callable()
var p := 0.0                 # what the thread shows
var t := 0.0
var least := 1.1             # it stays at least this long
var gather := 0.0
var come := .55              # how long the fog takes to close when there is no ink (used once)
var melt := 0.0
var going := false           # the scene thins now
var vp: SubViewport
var pic: TextureRect
var pmat: ShaderMaterial
var st: Scene
var face: Face
var light_card: MobileTransitionCard
var light_mode := false
var seen := {}
var tip := ""
var line := ""
var li := 0
var left := -99999           # when the last scene was gone (ticks)
var ctrl := false            # the first evening: the controls are shown as well
static var J := {}
static func place_for(x: float, zone := "") -> String:
	## the scene that belongs to a zone; without a zone the place on the long road of the world decides
	var z := zone
	if z == "":
		for k in World.ZN:
			if x >= World.ZN[k].x[0] and x < World.ZN[k].x[1]:
				z = k
				break
	return OF.get(z,"village")
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	if J.is_empty() and FileAccess.file_exists("res://data/loadscenes.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/loadscenes.json"))
		if data is Dictionary:
			J = data
func quick() -> bool:
	return G.bot or DisplayServer.get_name() == "headless" and "--fast" in OS.get_cmdline_user_args()
func open(pl: String, prog := Callable()) -> void:
	if not LINE.has(pl):
		pl = "village"
	progress = prog
	if live and not going:
		if pl != place:
			dress(pl)
		return
	live = true
	going = false
	covered = false
	t = 0.0
	p = 0.0
	melt = 0.0
	gather = 0.0
	var n := int(seen.get(pl,0))
	seen[pl] = n+1
	# somewhere new is looked at for a moment longer; a place she knows lets her through
	least = 1.9 if n == 0 else 1.15
	if pl == "death":
		least = 1.5 if n < 2 else 1.1
	if quick():
		least = .05
	tip = AGAIN[(n+int(G.d.get("deaths",0)))%AGAIN.size()] if pl == "death" else ""
	li = n
	line = LINE[pl][n%LINE[pl].size()]
	ctrl = pl == "start"
	dress(pl)
	visible = true
	modulate.a = 1.0
	var under: bool = m != null and m.ink.visible   # the ink is already over everything: come up behind it and let it go
	if under and light_mode:
		# Present the native card before removing the shader curtain. Do not depend on another offscreen pass.
		gather = 1.0
		refresh_light_card()
		await get_tree().process_frame
		m.ink.visible = false
	elif under:
		gather = 1.0
		await get_tree().process_frame
		await get_tree().process_frame
		var tw := create_tween()
		tw.tween_method(func(v): m.ink.material.set_shader_parameter("t",v),1.0,0.0,.05 if quick() else .5)
		tw.tween_callback(func(): m.ink.visible = false)
	else:
		var tw := create_tween()
		tw.tween_property(self,"gather",1.0,.05 if quick() else come).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		come = .55
		await tw.finished
	covered = true
func real() -> float:
	return clampf(float(progress.call()),0.0,1.0) if progress.is_valid() else 1.0
func arrive() -> void:
	## until the thread has reached the other side
	var w := 0.0
	while live and (p < 1.0 or t < least):
		await get_tree().process_frame
		w += get_process_delta_time()
		if w > 60.0:   # never a trap: a load that does not end is let go
			print("REPAIR loading scene")
			progress = Callable()
			break
func close() -> void:
	if not live:
		return
	await arrive()
	await get_tree().create_timer(.02 if quick() else .16,true,false,true).timeout
	await thin()
func thin(s := .95) -> void:
	if not live:
		return
	going = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self,"melt",1.0,.05 if quick() else s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	if going:
		drop()
func drop() -> void:
	## gone at once, for when something else already covers the screen
	left = Time.get_ticks_msec()
	live = false
	going = false
	covered = false
	visible = false
	progress = Callable()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if st:
		st.queue_free()
		st = null
	if vp:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if light_card:
		light_card.hide()
func refresh_light_card() -> void:
	if light_card:
		var title_ := str(NAME.get(place,""))
		light_card.update_card(title_ if title_ != "" else "Ma Sœur, la Lune","Loading…",p,gather*(1.0-melt))
func dress(pl: String) -> void:
	place = pl
	var stream_ref = m.get("stream") if m else null
	var free_ratio := float(stream_ref.low) if stream_ref else 1.0
	var squeeze := float(stream_ref.squeeze) if stream_ref else 1.0
	light_mode = not J.has(pl) or TransitionBudget.light_loader(OS.has_feature("mobile"),Q.n(),free_ratio,squeeze)
	if light_mode:
		if st:
			st.queue_free()
			st = null
		if vp:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if pic:
			pic.hide()
		if face:
			face.hide()
		if not light_card:
			light_card = MobileTransitionCard.new()
			add_child(light_card)
		light_card.show()
		refresh_light_card()
		return
	if light_card:
		light_card.hide()
	if vp == null:
		vp = SubViewport.new()
		vp.disable_3d = true
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		vp.size_2d_override_stretch = true
		add_child(vp)
		pic = TextureRect.new()
		pic.texture = vp.get_texture()
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pmat = FX.mat("loader")
		pic.material = pmat
		add_child(pic)
		face = Face.new()
		face.l = self
		add_child(face)
		resized.connect(fit)
	pic.show()
	face.show()
	if st:
		st.queue_free()
	st = Scene.new()
	st.build(pl,J[pl])
	st.tilt = m.tilt if m else Vector2.ZERO
	vp.add_child(st)
	var f: Array = J[pl].get("fog",[.07,.095,.15])
	pmat.set_shader_parameter("fogc",Color(f[0],f[1],f[2]).lightened(.06))
	face.fresh()
	fit()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
func fit() -> void:
	if vp == null or size.x < 8:
		return
	var win := Vector2(DisplayServer.window_get_size())
	var q: float = [.55,.65,.8,.9,1.0,1.0][clampi(int(G.cfg.quality),0,5)]
	var s := clampf(win.y/maxf(1.0,size.y)*q,.35,1.6)
	vp.size_2d_override = Vector2i(size)
	vp.size = Vector2i((size*s).max(Vector2(32,32)))
	pmat.set_shader_parameter("asp",size.x/size.y)
	pmat.set_shader_parameter("crt",1.0 if G.cfg.crt else 0.0)
	pmat.set_shader_parameter("bright",float(G.cfg.get("bright",1.0)))
	if st:
		st.view = size
func _process(dt: float) -> void:
	if not live:
		return
	var rd := minf(dt/maxf(.05,Engine.time_scale),.05)
	t += rd
	# the thread is fast at first, holds its breath once, and then runs: but never further than the truth
	var u := clampf(t/maxf(.05,least*.92),0.0,1.0)
	var pace := u+.075*sin(u*TAU)
	var want := minf(real(),pace)
	p = minf(1.0,maxf(p,move_toward(p,want,rd*(2.6 if want < 1.0 else 4.5))))
	if light_mode:
		refresh_light_card()
		return
	if t-face.born_l > 8.0 and real() < .85 and place != "death":   # a long way: the place says something else
		li += 1
		line = LINE[place][li%LINE[place].size()]
		face.born_l = t
	if st:
		st.p = p
		if m:
			st.tilt = m.tilt
	pmat.set_shader_parameter("gather",gather)
	pmat.set_shader_parameter("melt",melt)
	face.queue_redraw()

class Scene extends Node2D:
	## the stage: 2400x1000, seen by a lens that never stands quite still
	var view := Vector2(1920,1080)
	var t := 0.0
	var p := 0.0
	var tilt := Vector2.ZERO
	var L: Array = []            # {n:Node2D, par}
	var D := {}
	var gone: Array = []
	var swing: Array = []
	var side := 1.0
	var pl := ""
	static var kept := {}        # the water is seen most often: it is never read twice
	static func pic(n: String) -> Texture2D:
		if kept.has(n):
			return kept[n]
		var q := "res://tex/%s.webp" % n
		var r: Texture2D = load(q) if ResourceLoader.exists(q) else FX.blank()
		if n.begins_with("ls_death"):
			kept[n] = r
		return r
	func build(name_: String, d: Dictionary) -> void:
		pl = name_
		D = d
		side = 1.0 if hash(name_)%2 == 0 else -1.0
		var own := ResourceLoader.exists("res://tex/load_%s_0.webp" % name_)   # rendered layers, when somebody made them
		var n: int = d.layers.size()
		if own:
			n = 0
			while ResourceLoader.exists("res://tex/load_%s_%d.webp" % [name_,n]):
				n += 1
		var fogc := Color(d.fog[0],d.fog[1],d.fog[2])
		for i in n:
			var q: Dictionary = d.layers[mini(i,d.layers.size()-1)]
			var node := Node2D.new()
			add_child(node)
			var s := Sprite2D.new()
			s.texture = Scene.pic(("load_%s_%d" if own else "ls_%s_%d") % [name_,i])
			s.centered = false
			var ts := s.texture.get_size()
			s.scale = Vector2(SW,SH)/ts.max(Vector2(1,1))
			if not own and (float(q.get("sway",0.0)) > 0.0 or float(q.get("wet",0.0)) > 0.0):
				s.material = FX.mat("lslayer",{"sway":float(q.get("sway",0.0)),"wet":float(q.get("wet",0.0))})
			node.add_child(s)
			var par: float = float(q.par) if not own else lerpf(.10,.95,float(i)/maxf(1.0,n-1))
			L.append({"n":node,"par":par})
			if not own:
				living(node,i)
			elif i == 0:
				haunt(node)
			var mi: Array = q.get("mist",[])
			if mi.size() == 3 or i < n-1:
				var c := ColorRect.new()
				if mi.size() != 3:
					mi = [.16,820,170]
				c.position = Vector2(-300,float(mi[1])-float(mi[2])*2.2)
				c.size = Vector2(SW+600,float(mi[2])*4.4)
				c.material = FX.mat("lsmist",{"col":fogc,"k":float(mi[0])*(.55 if own else 1.0),"sp":1.0+i*.5+(1.4 if d.get("windy",0.0) else 0.0),"seed":i*1.7})
				node.add_child(c)
		var air := Air.new()
		air.kind = str(d.get("air","dust"))
		air.sc = self
		add_child(air)
		if L.size() > 1:
			move_child(air,get_child_count()-2)
	func haunt(node: Node2D) -> void:
		## the same life in a rendered scene: somebody who does not stay, and flames that breathe
		var q: Array = Loader.WHO.get(pl,[])
		var g: Array = D.get("gone",[])
		if q.size() == 4 and not g.is_empty():
			var s := Sprite2D.new()
			s.texture = Scene.pic(g[0].tex)
			var ts := s.texture.get_size()
			var k: float = float(q[2])/maxf(1.0,ts.y)
			s.scale = Vector2(k,k)
			s.offset = Vector2(0,-ts.y*.5)
			s.position = Vector2(q[0],q[1])
			s.modulate = Color(.42,.42,.50) if pl != "wood" else Color(1,1,1)
			node.add_child(s)
			gone.append({"n":s,"at":float(q[3]),"sink":0.0,"y":float(q[1]),"a":1.0})
		var gl := Glow.new()
		gl.material = FX.add_mat()
		for z in Loader.LIT.get(pl,[]):
			gl.Q.append([z[0],z[1],z[2],[1.0,.60,.26],z[3],.34,0])
		node.add_child(gl)
	func living(node: Node2D, i: int) -> void:
		for q in D.get("gone",[]):
			if int(q.l) == i:
				var s := Sprite2D.new()
				s.texture = Scene.pic(q.tex)
				s.centered = false
				s.position = Vector2(q.x,q.y)
				node.add_child(s)
				gone.append({"n":s,"at":float(q.get("at",.6)),"sink":float(q.get("sink",0.0)),"y":float(q.y),"a":1.0})
		for q in D.get("swing",[]):
			if int(q.l) == i:
				var h := Hang.new()
				h.position = Vector2(q.px,q.py)
				h.q = q
				node.add_child(h)
				swing.append(h)
		var gl := Glow.new()
		gl.material = FX.add_mat()
		for q in D.get("lights",[]):
			if int(q[6]) == i:
				gl.Q.append(q)
		if D.has("moon") and int(D.moon[3]) == i:
			gl.moon = D.moon
		if pl == "death" and i == 3 and D.has("scarf"):
			var r := Ribbon.new()
			r.position = Vector2(D.scarf[0],D.scarf[1])
			node.add_child(r)
		if not gl.Q.is_empty() or not gl.moon.is_empty():
			node.add_child(gl)
	func _process(dt: float) -> void:
		t += minf(dt/maxf(.05,Engine.time_scale),.05)
		var c := maxf(view.y/SH,view.x/SW)*1.055
		# a slow push in and a slow step to the side. Near things pass, far things stay
		var go := side*(26.0-52.0*(1.0-exp(-t*.42)))+sin(t*.31)*5.0
		var up := 7.0*cos(t*.24)-6.0*(1.0-exp(-t*.5))
		for q in L:
			var par: float = q.par
			var z: float = c*(1.0+(.018+.020*(1.0-exp(-t*.35)))*par)
			var o := Vector2(1200.0,560.0)
			q.n.scale = Vector2(z,z)
			q.n.position = Vector2(view.x*.5,view.y*.56)-o*z+Vector2(go+tilt.x*24.0,up+tilt.y*9.0)*par*c
		for q in gone:
			q.a = move_toward(q.a,0.0 if p > q.at else 1.0,dt*3.4)
			q.n.modulate.a = q.a*(1.0 if q.a > .98 else .7+.3*sin(t*60.0))
			q.n.position.y = q.y+q.sink*(1.0-exp(-t*.35))
			if pl == "death":
				q.n.rotation = sin(t*.5)*.05
class Hang extends Node2D:
	## something on a chain
	var q := {}
	var tx: Texture2D
	var t := 0.0
	func _ready() -> void:
		tx = Scene.pic(q.tex)
		t = randf()*6.0
		var g := Glow.new()
		g.material = FX.add_mat()
		for z in q.get("glow",[]):
			g.Q.append([float(z[0])-float(q.px),float(z[1])-float(q.py),float(z[2]),[1.0,.60,.26],.34,.16,0])
		add_child(g)
	func _process(dt: float) -> void:
		t += dt
		rotation = float(q.amp)*(sin(t*float(q.sp)*1.7)+.35*sin(t*float(q.sp)*.73+1.0))+FX.wind*float(q.amp)*.5
	func _draw() -> void:
		if q.has("rope"):
			draw_line(Vector2.ZERO,Vector2(float(q.x)+float(q.w)*.5-float(q.px),float(q.y)-float(q.py)+6.0),Color(.010,.013,.024),3.0,true)
		draw_texture_rect(tx,Rect2(float(q.x)-float(q.px),float(q.y)-float(q.py),q.w,q.h),false)
class Glow extends Node2D:
	## flames and lamps: they breathe, and now and then they duck
	var Q: Array = []
	var moon: Array = []
	var t := randf()*9.0
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		for i in Q.size():
			var q = Q[i]
			var f: float = float(q[5])
			var k := 1.0-f*(.5+.28*sin(t*9.0+i*2.0)+.22*sin(t*23.0+i*5.0))-f*2.0*pow(maxf(0.0,sin(t*.9+i*1.7)),24.0)
			var r := float(q[2])*1.65*(.94+.06*k)
			var c: Array = q[3]
			UI.dot(self,Vector2(q[0],q[1]),r,Color(c[0],c[1],c[2],float(q[4])*k))
		if not moon.is_empty():
			var o := Vector2(moon[0],moon[1])
			var b := .5+.5*sin(t*.7)
			UI.dot(self,o,float(moon[2])*(3.2+.25*b),Color(.95,.20,.13,.10+.05*b))
class Ribbon extends Node2D:
	## a red scarf, let go under water
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		var n := 40
		var P := PackedVector2Array()
		for i in n+1:
			var u := float(i)/n
			P.append(Vector2(sin(u*5.2-t*.9)*46.0*u+sin(u*11.0-t*1.4)*12.0*u+40.0*u,-u*330.0+20.0*sin(t*.5)))
		var V := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		for i in n+1:
			var u := float(i)/n
			var d := (P[mini(i+1,n)]-P[maxi(i-1,0)]).normalized()
			var tw := cos(u*7.0-t*.8)
			var h := (3.0+11.0*absf(tw))*(1.0-.5*u)
			V.append(P[i]+Vector2(-d.y,d.x)*h)
			V.append(P[i]-Vector2(-d.y,d.x)*h)
			var c := Color(.50,.060,.075) if tw > 0 else Color(.24,.030,.045)
			c.a = smoothstep(1.0,.75,u)
			C.append(c)
			C.append(c)
			if i < n:
				var b := i*2
				I.append_array([b,b+1,b+2,b+1,b+3,b+2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),I,V,C)
class Air extends Node2D:
	## what falls, drifts or rises in front of the scene
	var kind := "dust"
	var sc: Scene
	var P: Array = []
	var t := 0.0
	var rings: Array = []
	const MANY := {"snow":90,"blizzard":130,"dust":44,"ember":34,"drip":26,"leaf":26,"mote":40,"feather":20,"page":14,"bubble":46}
	func _ready() -> void:
		for i in int(MANY.get(kind,40)):
			P.append([randf(),randf(),pow(randf(),1.6),randf()*TAU,randf_range(.7,1.3)])
	func _process(dt: float) -> void:
		t += minf(dt,.05)
		queue_redraw()
	func bit(n: String, o: Vector2, s: float, r: float, c: Color, sq := 1.0) -> void:
		draw_set_transform(o,r,Vector2(s*sq,s))
		draw_texture_rect(FX.tex(n),Rect2(-1,-1,2,2),false,c)
		draw_set_transform(Vector2.ZERO)
	func _draw() -> void:
		var W := sc.view.x
		var H := sc.view.y
		var k := H/1080.0
		for q in P:
			var z: float = q[2]
			var f: float = q[3]
			var x: float = q[0]
			var y: float = q[1]
			var near := .35+z
			match kind:
				"snow","blizzard":
					var w := 3.6 if kind == "blizzard" else 1.0
					x = fposmod(x-t*.030*w*near+sin(t*.7+f)*.012+sc.tilt.x*.02*z,1.0)
					y = fposmod(y+t*(.050+.02*w)*near,1.0)
					var r := (2.2+9.0*z*z*z)*k
					bit("dot",Vector2(x*W*1.1-W*.05,y*H*1.1-H*.05),r*(1.0+(w-1.0)*.35),.35 if w > 1.0 else 0.0,Color(.82,.88,1.0,(.55-.32*z)))
				"dust","mote":
					x = fposmod(x+t*.006*near+sin(t*.23+f)*.010,1.0)
					y = fposmod(y-t*.005*near+sin(t*.31+f)*.014,1.0)
					var c := Color(1.0,.84,.66) if kind == "dust" else Color(.62,.76,1.0)
					bit("dot",Vector2(x*W,y*H),(2.0+7.0*z*z)*k,0.0,Color(c.r,c.g,c.b,(.30-.14*z)*(.6+.4*sin(t*.9+f))))
				"ember":
					y = fposmod(y-t*.045*near*q[4],1.0)
					x = fposmod(x+sin(t*.6+f)*.012,1.0)
					bit("dot",Vector2(x*W,y*H),(1.8+3.6*z)*k,0.0,Color(1.0,.52,.24,.55*smoothstep(0.0,.5,y)*(.5+.5*sin(t*3.0+f))))
				"bubble":
					y = fposmod(y-t*.060*near,1.0)
					x += sin(t*1.1+f+y*9.0)*.007
					bit("dot",Vector2(x*W,y*H),(6.0+13.0*z)*k,0.0,Color(.55,.74,1.0,.10+.08*z))
					bit("dot",Vector2(x*W-2.0*k,y*H-3.0*k),(1.8+2.4*z)*k,0.0,Color(.90,.97,1.0,.40*near))
				"leaf":
					x = fposmod(x-t*.050*near*q[4],1.0)
					y = fposmod(y+t*.030*near+sin(t*.9+f)*.02,1.0)
					bit("leaf",Vector2(x*W*1.1-W*.05,y*H),(4.0+13.0*z)*k,t*1.3*q[4]+f,Color(.05,.045,.060,.9),.35+.65*absf(sin(t*1.7+f)))
				"feather":
					x = fposmod(x-t*.034*near*q[4]+sin(t*.5+f)*.02,1.0)
					y = fposmod(y+t*.026*near+cos(t*.8+f)*.012,1.0)
					bit("ic_feather",Vector2(x*W*1.1-W*.05,y*H),(13.0+34.0*z)*k,sin(t*.9+f)*.9+f,Color(.018,.016,.030,.92),.45+.55*absf(sin(t*.8+f)))
				"page":
					x = fposmod(x-t*.018*near*q[4]+sin(t*.4+f)*.02,1.0)
					y = fposmod(y+t*.020*near+cos(t*.7+f)*.014,1.0)
					bit("page",Vector2(x*W*1.1-W*.05,y*H),(7.0+19.0*z)*k,sin(t*.7+f)*.8+f,Color(.36,.44,.58,.75),.25+.75*absf(sin(t*1.1+f)))
				"drip":
					bit("dot",Vector2(fposmod(x+sin(t*.2+f)*.01,1.0)*W,y*H),(1.6+4.0*z)*k,0.0,Color(.55,.72,.95,.12))
		if kind == "drip":
			# a drop gathers, falls, and the water remembers it for a moment
			var c := maxf(H/SH,W/SW)*1.055
			for i in sc.D.get("drip",[]).size():
				var d: Array = sc.D.drip[i]
				var o := Vector2(W*.5,H*.56)+(Vector2(d[0],d[1])-Vector2(1200,560))*c
				var u := fposmod(t*.42+i*.37,1.0)
				if u < .34:
					var v := u/.34
					bit("dot",Vector2(o.x,o.y*v*v),3.0*k,0.0,Color(.80,.92,1.0,.75),.6)
				else:
					var v := (u-.34)/.66
					Liquid.ripple(self,o,150.0*v*k,(5.0+15.0*v)*k,Color(.74,.88,1.0,.75*(1.0-v)*(1.0-v)),.6,i*1.0,0.0,TAU,.15)

class Face extends Control:
	## the words and the thread
	var l: Loader
	var born := 0.0
	var born_l := 0.0        # when the line began
	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func fresh() -> void:
		born = l.t
		born_l = l.t
	func _draw() -> void:
		var sf: Vector4 = G.main.hud.sf if G.main and G.main.hud else Vector4(28,22,28,22)
		var s := size
		var k := clampf(minf(s.y/1080.0,s.x/1450.0),.45,1.4)
		var u := l.t-born
		var out := smoothstep(.55,.0,l.melt)
		var a := smoothstep(.15,.75,u)*out*smoothstep(.5,1.0,l.gather)
		var x0 := sf.x+58.0*k
		var x1 := s.x-sf.z-58.0*k
		var y := s.y-sf.w-46.0*k
		var up: float = 6.0*l.melt*k
		# night under the words, so they can be read over any picture
		draw_texture_rect(FX.tex("dot"),Rect2(-s.x*.42,s.y*.50,s.x*1.20,s.y*1.05),false,Color(.004,.006,.014,.64*a))
		draw_texture_rect(FX.tex("dot"),Rect2(-s.x*.20,y-150.0*k,s.x*1.4,300.0*k),false,Color(.004,.006,.014,.66*a))
		Face.thread(self,Vector2(x0,y),x1-x0,k,out*smoothstep(0.0,.4,l.gather),l.p,l.t,l.melt)
		var yy := y-62.0*k-up
		var nm: String = Loader.NAME.get(l.place,"")
		var z2 := UI.z(40.0*k)
		var w := minf(x1-x0,1180.0*k)
		var tail: Array = Loader.HANDS if l.ctrl else ([l.tip] if l.tip != "" else [])
		for i in range(tail.size()-1,-1,-1):
			var e := smoothstep(.55+i*.18,1.25+i*.18,u)
			var zz := UI.read(37.0*k,2.7)
			var hh := LocalizedDraw.block_size(UI.fn,tail[i],0,w,zz).y
			UI.dot(self,Vector2(x0+5.0*k,yy-9.0*k),9.0*k,Color(.80,.88,1.0,.75*a*e))
			LocalizedDraw.block(self,UI.fn,Vector2(x0+26.0*k,yy-hh+UI.fn.get_height(zz)*.98+2.0),tail[i],0,w,zz,-1,Color(.74,.81,.96,a*e))
			yy -= hh+7.0*k
		if not tail.is_empty():
			yy -= 14.0*k
		# the line comes up word after word, the way a thought does
		var big: bool = nm == ""
		var f: Font = UI.fi
		var z := UI.read((60.0 if big else 45.0)*k,3.2)
		var translated := I18n.tr_text(l.line)
		if I18n.contains_arabic(translated):
			var rh := LocalizedDraw.block_size(f,translated,0,w,z).y
			yy -= maxf(0.0,rh-z)
			LocalizedDraw.block(self,f,Vector2(x0,yy),translated,0,w,z,-1,Color(.88,.91,1.0,a*smoothstep(.35,1.1,u)))
		else:
			var rows: Array = rows_of(f,l.line,z,w)
			var i0 := 0
			var tot: int = l.line.split(" ").size()
			yy -= (rows.size()-1)*z*1.22
			for r in rows.size():
				var x := x0
				for q in rows[r]:
					var e := smoothstep(0.0,1.0,(l.t-born_l-.40-.55*i0/maxf(1.0,tot))/.45)
					LocalizedDraw.line(self,f,Vector2(x,yy+r*z*1.22+(1.0-e)*12.0*k),q,0,-1,z,Color(.88,.91,1.0,a*e))
					x += LocalizedDraw.measure(f,q+" ",0,-1,z).x
					i0 += 1
		yy -= z*1.62
		if nm != "":
			var e := smoothstep(.12,1.0,u)
			var zn := UI.z(84.0*k)
			var fw := LocalizedDraw.measure(UI.ft,nm,0,-1,zn).x
			if fw > x1-x0:
				zn = int(zn*(x1-x0)/fw*.96)
			UI.spaced(self,nm,Vector2(x0-3.0*k-(1.0-e)*18.0*k,yy),zn,Color(.95,.96,1.0,a*e),(3.0-3.0*e)*k,true,UI.ft)
	func rows_of(f: Font, s: String, z: int, w: float) -> Array:
		var R: Array = [[]]
		var x := 0.0
		for q in s.split(" "):
			var d := LocalizedDraw.measure(f,q+" ",0,-1,z).x
			if x+d > w and not R[-1].is_empty():
				R.append([])
				x = 0.0
			R[-1].append(q)
			x += d
		return R
	static func thread(ci: CanvasItem, o: Vector2, w: float, k: float, a: float, p: float, t: float, melt := 0.0) -> void:
		## her scarf, unravelled: one red thread, pulled through the dark by a small light. It is slack until the way is open
		if a <= .003:
			return
		UI.ray(ci,o,o+Vector2(w,0),2.2*k,Color(.62,.72,.95,.20*a))
		var n := 72
		var ease_ := smoothstep(.90,1.0,p)
		var P := PackedVector2Array()
		var C := PackedColorArray()
		for i in n+1:
			var u := float(i)/n
			var x := w*p*u
			var slack := (1.0-ease_)*(1.0-.55*p)
			var y := (sin(x*.0085/k-t*2.3)*7.0+sin(x*.021/k-t*4.1)*2.6)*k*slack*smoothstep(0.0,.06,u)*smoothstep(1.0,.80,u)
			y += sin(PI*u)*16.0*k*slack*p
			P.append(o+Vector2(x,y))
			C.append(Color(.90,.13,.14,a*smoothstep(0.0,.05,u)))
		if p > .004:
			var G0 := PackedColorArray()
			for c in C:
				G0.append(Color(.75,.05,.07,c.a*.22))
			ci.draw_polyline_colors(P,G0,11.0*k,true)
			ci.draw_polyline_colors(P,C,2.6*k,true)
			# fibres of light run along it
			for i in 3:
				var v := fposmod(t*.9+i*.33,1.0)
				var q := P[int(v*n)]
				UI.dot(ci,q,34.0*k,Color(1.0,.42,.34,.32*a*sin(PI*v)),7.0*k)
		var e := P[n]
		var fl := .9+.1*sin(t*21.0)
		UI.dot(ci,e,86.0*k*fl,Color(1.0,.60,.28,.26*a))
		UI.dot(ci,e,30.0*k,Color(1.0,.78,.50,.55*a))
		UI.dot(ci,e,9.0*k,Color(1.0,.96,.88,a))
		if ease_ > 0.0:   # it is taut: light runs back along the whole length
			UI.ray(ci,o,o+Vector2(w,0),16.0*k*ease_,Color(1.0,.42,.32,.34*a*ease_*(1.0-melt)))
