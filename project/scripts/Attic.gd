class_name Attic extends Node2D
## Margaux's room. She wakes in a wet bed, in the dark, behind a door somebody nailed shut.
const X0 := 42000.0
const X1 := 43500.0
const BED := Vector2(42420,-58)
var w: World
var lan: Sprite2D
var glow: Node2D
var knock := 0.0
func build() -> void:
	var H := Set3.put(w,"attic",X0,X1-X0)
	w.ground("crypt",[Vector2(X0-60,0),Vector2(X1+60,0)],false,false,.8,1500.0,true)
	w.wall(X0-24,-1500,60,60)
	w.wall(X1+24,-1500,60,60)
	w.shaft(w,42850,-330,240,480,.42,1.0,-7,Color(.60,.74,1.0))
	H.pin(w.get_child(-1),-1.8)
	w.lamp_light(42960,-240,620,.95,Color(.55,.70,1.0),false)
	w.lamp_light(42560,-120,520,.50,Color(.50,.64,1.0),false)
	w.writing(42500,-268,"wake up",34,-.05)
	H.pin(w.get_child(-1))
	H.web(X0,-300,190,1.0)
	H.web(X1,-300,170,-1.0)
	lan = Sprite2D.new()
	lan.texture = FX.tex("lantern")
	lan.scale = Vector2.ONE*.30*151.0/lan.texture.get_width()
	lan.offset = Vector2(0,-.46*lan.texture.get_height())
	lan.position = Vector2(42655,-74)
	lan.z_index = -7
	lan.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.6})
	w.add_child(lan)
	H.pin(lan,-1.1)
	glow = FX.glow(Color(1,.60,.26,.55),70)
	glow.position = Vector2(42655,-96)
	glow.z_index = -6
	w.add_child(glow)
	H.pin(glow,-1.1)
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
	G.d.cp = "start"
	w.pl.act.wear(1)
	await w.door_to(World.CP.start,1)
	w.lock()
	await G.main.dlg.play("street")
	w.lock(false)
	G.main.hud.hint("Left thumb: walk. Push further to run.","right")
