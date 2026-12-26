class_name Finale extends Control
## The ending: palm to palm through the ice. The player's own finger melts the frost and finds her hand.
signal done(choice)
signal truth
signal back
var a := 0.0
var p := Vector2.ZERO
var hold := 0.0
var down := false
var fp := Vector2.ZERO
var ph := 0
var t := 0.0
var glow := 0.0
var crack := 0.0
var hand_a := 0.0
var tr: ColorRect
var ch: Array = []
var mt: ShaderMaterial
var flash := 0.0
var grab := 0.0
var melt_r := 0.0
var th := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tr = ColorRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.show_behind_parent = true
	mt = FX.mat("under",{})
	tr.material = mt
	add_child(tr)
	story()
func say(s: String, d: float) -> void:
	G.main.dlg.caption(s,d)
	await get_tree().create_timer(.05 if G.bot else d+.5).timeout
func story() -> void:
	Snd.music("",1.5)
	Snd.ambience("",1.5)
	Snd.duck = 0.0
	await get_tree().create_timer(.05 if G.bot else 1.4).timeout
	await say("There is a light under the ice.",2.4)
	if G.flag("c_up"):
		await say("When it is darkest, look up.",2.4)
	await say("No.",1.0)
	await say("Not under. Above.",2.0)
	ph = 1
	Snd.music("memory",3.0)
	G.main.dlg.caption("Touch her hand. Hold on.",60)
	while hold < 1.0:
		await get_tree().process_frame
		if G.bot:
			hold = 1.0
	ph = 2
	G.main.dlg.caption("",0)
	FX.buzz(300,1.0)
	Snd.music("outro",1.5)
	Snd.play("jingle_power",-6)
	await get_tree().create_timer(.05 if G.bot else 1.2).timeout
	await say("\"Margaux? Margaux! I found you. I found you.\"",3.4)
	await say("\"I came every night. I brought our lantern.\"",3.2)
	await say("There was only ever one lantern.",3.0)
	await say("Nothing happened to my sister.",2.8)
	await say("It happened to me.",3.2)
	G.main.dlg.caption("",0)
	truth.emit()
	await back
	ph = 3
	await say("Behind me, everybody the lake ever took holds out their hands. There is only dark in them.",4.6)
	await say("\"Put it over your face. Forget her. It will not hurt.\"",3.6)
	var o := ["Cover my face","Break the ice"]
	for i in 2:
		var b := UI.Btn.new(o[i],"",42)
		b.f = UI.fi
		b.dark = true
		b.size = Vector2(430,96)
		b.position = Vector2(size.x/2+(-470 if i == 0 else 40),size.y*.74)
		add_child(b)
		var k: int = i
		b.tapped.connect(func(): pick(k))
		ch.append(b)
	if G.bot:
		await get_tree().create_timer(.2).timeout
		pick(1)
func pick(k: int) -> void:
	if ch.is_empty():
		return
	for b in ch:
		b.queue_free()
	ch = []
	G.main.dlg.caption("",0)
	G.d.choice = ["mask","ice"][k]
	G.save()
	if k == 0:
		G.give("mask",false)
		ph = 4
		await say("It is soft. It does not hurt.",2.6)
		await say("I had a sister. I think I had a sister.",3.4)
		await say("Then, above the ice, she says my name.",3.2)
		Snd.play("mask_crack",3)
		flash = 1.0
		ph = 5
		await say("The dark tears. I remember everything.",3.0)
	else:
		ph = 5
		for i in 3:
			Snd.play("ice_crack",2)
			FX.buzz(120,1.0)
			FX.shake(.9)
			crack += .34
			G.main.lens.blood(.25)
			await get_tree().create_timer(.05 if G.bot else .75).timeout
		Snd.play("ice_break",4)
		flash = 1.0
		grab = 1.0
		await get_tree().create_timer(.05 if G.bot else .5).timeout
		Snd.play("keeper_roar",0,.7)
		await say("The ice opens. And something pulls me back.",2.8)
	Snd.play("sting",2)
	ph = 6
	await get_tree().create_timer(.05 if G.bot else .9).timeout
	done.emit(k)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		down = e.pressed
		fp = e.position
	elif e is InputEventMouseMotion:
		fp = e.position
	if e is InputEventMouse:
		G.main.lens.wipe(e.position/size,9.0)
## Her warmth opens the frost from the palm outwards; the words and choices always stay readable.
func thaw() -> void:
	var L: Lens = G.main.lens
	var c := Vector2(Lens.W*.5,Lens.H*.47)
	var u := 72.0/maxf(72.0,size.y)   # melt radii are in 1/72 of the screen height
	for j in Lens.H:
		for i in Lens.W:
			var k := (j*Lens.W+i)*2+1
			var v: float = L.d[k]/255.0
			if v < .02:
				continue
			var x := (i-c.x)*size.x/Lens.W*u
			var band := 1.0-smoothstep(.55,1.25,Vector2((float(i)/Lens.W-.5)/.36,(float(j)/Lens.H-.90)/.13).length())
			var lim := lerpf(smoothstep(melt_r,melt_r+16.0,Vector2(x,(j-c.y)*72.0/Lens.H).length()),.05,band)
			if v > lim:
				L.d[k] = int(lerpf(v,lim,.35)*255.0)
				L.dirty = true
func _process(dt: float) -> void:
	melt_r = move_toward(melt_r,[3.0,10.0+hold*22.0,46.0,60.0,90.0,90.0,90.0][ph],dt*26.0)
	th -= dt
	if th <= 0:
		th = .1
		thaw()
	t += dt
	a = minf(1,a+dt*.8)
	p = Vector2(size.x/2,size.y*.47)
	flash = maxf(0,flash-dt*1.2)
	hand_a = move_toward(hand_a,1.0 if ph >= 1 and ph < 6 else 0.0,dt*.6)
	if ph == 1:
		var held: bool = down and fp.distance_to(p) < 260.0
		hold = minf(1.0,hold+dt/2.4) if held else maxf(0.0,hold-dt*.5)
		if held and int(t*10)%5 == 0:
			FX.buzz(10,.2+hold*.5)
	glow = lerpf(glow,[.12,.30+hold*.7,1.0,.8,.35,1.0,0.0][ph],1.0-exp(-dt*2.0))
	mt.set_shader_parameter("glow",glow)
	mt.set_shader_parameter("melt",hold)
	mt.set_shader_parameter("crack",crack)
	mt.set_shader_parameter("asp",size.x/size.y)
	mt.set_shader_parameter("dark",1.0-a if ph < 6 else 1.0)
	queue_redraw()
func _draw() -> void:
	var k := size.y/1080.0
	var h := FX.tex("palm")
	var s := 470.0*k
	if hand_a > 0: # Élodie's hand, from the other side
		var c := Color(1,.66,.42,hand_a*(.35+.5*glow))
		draw_texture_rect(h,Rect2(p-Vector2(s,s)*.5+Vector2(0,sin(t*1.3)*4),Vector2(s,s)),false,c)
		if hold > 0 or ph >= 2:
			draw_set_transform(p,0,Vector2(-1,1))
			draw_texture_rect(h,Rect2(Vector2(-s,-s)*.47,Vector2(s,s)*.94),false,Color(.62,.74,1,hand_a*(.75*hold if ph == 1 else .6)))
			draw_set_transform(Vector2.ZERO)
		if ph == 1:
			# the ice melts round the two hands: warm water, a little wider with every breath she holds on
			Liquid.ripple(self,p,(238.0+10.0*sin(t*1.6))*k,26.0*k,Color(.80,.88,1.0,.30),1.0,1.0)
			Liquid.ripple(self,p,244.0*k,(18.0+16.0*hold)*k,Color(1,.76,.50,minf(1.0,hold*6.0)),1.4,0.0,-PI/2,-PI/2+TAU*hold,1.0,true)
			var tip := p+Vector2.from_angle(-PI/2+TAU*hold)*244.0*k
			Liquid.pool(self,tip,(15.0+9.0*hold)*k,Color(1,.90,.74,minf(1.0,hold*8.0)),1.3,1.6)
	if ph == 4:
		var m := minf(1,1.0)
		draw_texture_rect(FX.tex("maskview"),Rect2(Vector2.ZERO,size),false,Color(1,1,1,m))
	if grab > 0 and ph == 5:
		for i in 5:
			var x := size.x*(.12+.19*i)
			draw_texture_rect(FX.tex("arm"),Rect2(Vector2(x-90*k,size.y-(520+90*sin(t*9+i))*k*minf(1,grab)),Vector2(190,620)*k),false,Color(.35,.10,.12))
	if flash > 0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.9,.85,flash))
