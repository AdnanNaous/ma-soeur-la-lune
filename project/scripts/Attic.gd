class_name Attic extends Node2D
## Margaux's room. She wakes in a wet bed, in the dark, behind a door somebody nailed shut.
const X0 := 42000.0
const X1 := 43500.0
const BED := Vector2(42420,-86)
var w: World
var lan: Sprite2D
var glow: Node2D
var knock := 0.0
func build() -> void:
	for i in 2:
		w.prop("iwall",X0+640+i*1280.0,-26,1.0,-20,false,0.0,2.0)
		w.prop("ifloor",X0+640+i*1280.0,2,1.0,-19,false,0.0,.85)
	for i in 2:
		w.prop("ibeam",X0+640+i*1280.0,-468,1.0,-6,false,0.0,1.4)
		w.foundation(X0+640+i*1278.0)
	w.ground("crypt",[Vector2(X0-60,0),Vector2(X1+60,0)],false,false,.8,1500.0,true)
	w.ao(Vector2(X0,-470),Vector2(X1-X0,150),Vector2(0,-1),.82,-19)
	w.ao(Vector2(X0,-120),Vector2(X1-X0,96),Vector2(0,1),.74,-19)
	w.ao(Vector2(X0,-470),Vector2(230,470),Vector2(-1,0),.9,-19)
	w.ao(Vector2(X1-230,-470),Vector2(230,470),Vector2(1,0),.9,-19)
	w.room_shadows(X0,X1)
	for q in [[X0-1400.0,X0,-2200.0,3400.0,25],[X1,X1+1400.0,-2200.0,3400.0,25],[X0-50,X1+50,-2200.0,1732.0,-7]]:
		var r := ColorRect.new()
		r.color = Color(.004,.005,.009)
		r.position = Vector2(q[0],q[2])
		r.size = Vector2(q[1]-q[0],q[3])
		r.z_index = q[4]
		r.material = CanvasItemMaterial.new()
		r.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(r)
	w.wall(X0-24,-1500,60,60)
	w.wall(X1+24,-1500,60,60)
	w.prop("cabinet",42150,-4,.95,-10,false,0.0,1.2)
	w.prop("bed",BED.x,-4,1.0,-9,false,0.0,.95)
	w.prop("desk",42700,-4,.95,-8,true,0.0,1.4)
	w.prop("iwindow",42960,-120,1.0,-18,false,0.0,1.5)
	w.emis("iwindow",w.get_child(-1),.62,.05)
	w.shaft(w,42850,-330,240,480,.42,1.15,-4,Color(.60,.74,1.0))
	w.lamp_light(42960,-240,620,.95,Color(.55,.70,1.0),false)
	w.lamp_light(42560,-120,520,.50,Color(.50,.64,1.0),false)
	w.drape(42850,-372,62,300,Color(.40,.43,.55),-9)
	w.drape(43010,-372,62,300,Color(.40,.43,.55),-9)
	var mi := w.prop("mirror",43160,-190,1.15,-12,false,0.0,1.5)
	mi.offset = -Vector2(w.meta("mirror").w,w.meta("mirror").h)*.5
	w.prop("bigdoor",43345,-4,.66,-12,false,0.0,1.4)
	# three boards across the door, nailed from the other side
	for q in [[-150.0,.10],[-235.0,-.14],[-318.0,.06]]:
		var b := Line2D.new()
		b.points = PackedVector2Array([Vector2(-86,-86*q[1]),Vector2(86,86*q[1])])
		b.position = Vector2(43345,q[0])
		b.width = 26
		b.default_color = Color(.20,.17,.17)
		b.z_index = -11
		b.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.3})
		w.add_child(b)
	w.writing(42160,-425,"wake up",40,-.05)
	lan = Sprite2D.new()
	lan.texture = FX.tex("lantern")
	lan.scale = Vector2.ONE*.30*151.0/lan.texture.get_width()
	lan.offset = Vector2(0,-.46*lan.texture.get_height())
	lan.position = Vector2(42650,-86)
	lan.z_index = -7
	lan.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.6})
	w.add_child(lan)
	glow = FX.glow(Color(1,.60,.26,.55),70)
	glow.position = Vector2(42650,-108)
	glow.z_index = -6
	w.add_child(glow)
	w.inter("attic_lan",Vector2(42680,0),90,"Take",func(): await take(),func(): return not G.flag("lan"))
	w.inter("attic_mirror",Vector2(43160,0),70,"Look",func(): await w.read_note("attic_mirror"),func(): return G.flag("lan"))
	w.inter("attic_door",Vector2(43345,0),90,"Open",func(): await door())
	w.inter("attic_win",Vector2(42960,0),86,"Climb out",func(): await leave(),func(): return G.flag("lan"))
	w.inter("attic_bed",Vector2(BED.x,0),80,"Look",func(): await w.read_note("attic_bed"),func(): return G.flag("lan"))
	w.fogq(w,41900,43600,60,170,.40,Color(.05,.06,.09),Color(.06,.08,.12),.6,6)
	var u := Hunt.Under.new()
	u.w = w
	u.position = Vector2(BED.x+30.0,-20)
	w.add_child(u)
	refresh()
func refresh() -> void:
	var on: bool = not G.flag("lan")
	lan.visible = on
	glow.visible = on
func take() -> void:
	w.lock()
	w.pl.act.play("interact",18,false)
	await get_tree().create_timer(.35).timeout
	G.set_flag("lan")
	refresh()
	w.pl.act.lantern_on = true
	Snd.play("lamp",0)
	FX.burst("flare",w.fxroot,w.pl.position+Vector2(0,-90),10,20)
	await get_tree().create_timer(.5).timeout
	await G.main.dlg.play("attic_lan")
	w.lock(false)
	await get_tree().create_timer(1.6).timeout
	if w.zone == "attic":
		knocking()
func knocking() -> void:
	for i in 3:
		Snd.at("knock",Vector2(43345,-120),4,.9)
		FX.shake(.16)
		await get_tree().create_timer(.42).timeout
func door() -> void:
	w.lock()
	Snd.play("lever",-4)
	await get_tree().create_timer(.3).timeout
	await G.main.dlg.play("attic_door" if not G.flag("attic_door") else "attic_door2")
	if not G.flag("attic_door"):
		G.set_flag("attic_door")
		Snd.play("bang",3)
		FX.shake(.7)
		FX.buzz(160,1.0)
		w.pl.velocity.x = -260
		await get_tree().create_timer(.5).timeout
		Snd.play("step_wood_1",0,.7)
	w.lock(false)
func leave() -> void:
	G.set_flag("attic")
	w.pl.act.wear(1)
	await w.door_to(World.CP.start,1)
	w.lock()
	await G.main.dlg.play("street")
	w.lock(false)
	G.main.hud.hint("Left thumb: walk. Push further to run.","right")
