extends Node
## Source-only tests: use an asset-free scene with this script as its root.
## Player, Hud and World are the real production classes. Only the probe
## player's animation/asset setup is replaced with its authored capsule.
var good := 0
var fails := 0
class ProbePlayer extends Player:
	func _ready() -> void:
		collision_layer = 2
		collision_mask = 1
		floor_snap_length = 14
		floor_max_angle = deg_to_rad(52)
		safe_margin = .4
		var c := CollisionShape2D.new()
		var s := CapsuleShape2D.new()
		s.radius = 21
		s.height = 142
		c.shape = s
		c.position = Vector2(0,-71)
		add_child(c)
	func _physics_process(dt: float) -> void:
		velocity.y = minf(MAXF,velocity.y+G_DN*dt)
		move_and_slide()
	func place(p: Vector2) -> void:
		position = p
		velocity = Vector2.ZERO
		clear_motion_requests()
		reset_physics_interpolation()
func expect(name_: String, yes: bool) -> void:
	if yes:
		good += 1
	else:
		fails += 1
	print("CONTROL ", "OK " if yes else "FAIL ",name_)
func box(w: World, center: Vector2, size_: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.position = center
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = size_
	c.shape = s
	b.add_child(c)
	w.add_child(b)
	return b
func _ready() -> void:
	Desk.set_process(false)
	Desk.set_process_input(false)
	call_deferred("run")
func run() -> void:
	var p := Player.new()
	for i in 12:
		p.request_jump()
		expect("buffered jump %d" % i,p.buf > .1)
		p.clear_motion_requests()
		expect("cleared jump %d" % i,p.buf == 0.0)
	p.ctl = false
	p.request_jump()
	expect("locked jump refused",p.buf == 0.0)
	p.ctl = true
	p.st = "dead"
	p.request_jump()
	expect("dead jump refused",p.buf == 0.0)
	p.st = "move"
	G.set_flag("flare",false)
	expect("locked ability refused",not p.claim_flare(false))
	G.set_flag("flare",true)
	expect("first flare accepted",p.claim_flare(false))
	for i in 50:
		expect("spam refused %d" % i,not p.claim_flare(false))
	expect("free authored flare is not blocked",p.claim_flare(true))
	p.flare_cd = 0.0
	expect("rearmed flare accepted",p.claim_flare(false))
	p.free()
	var h := Hud.new()
	for k in ["jump","strike","flare","dash"]:
		if not InputMap.has_action(k):
			InputMap.add_action(k)
		h.B[k] = {"id":9,"act":k,"u":0.0,"h":1.0}
		Input.action_press(k)
	expect("button ownership visible",h.buttons_held())
	h.release_button_finger(9)
	for k in ["jump","strike","flare","dash"]:
		expect("old finger releases "+k,h.B[k].id == -1 and not Input.is_action_pressed(k))
	expect("no remaining ownership",not h.buttons_held())
	h.free()
	for q in [[28850.0,28400.0,27000.0,29000.0,27000.0,28400.0],[30150.0,30600.0,30000.0,32000.0,30600.0,32000.0]]:
		var w := World.new()
		w.set_process(false)
		add_child(w)
		w.set_process(false)
		box(w,Vector2((q[2]+q[3])/2,750),Vector2(q[3]-q[2]+120,1500))
		w.wall(q[2]+10,-1500,60,60)
		w.wall(q[3]+24,-1500,60,60)
		var upper := World.Plat.new()
		upper.still = true
		upper.position = Vector2((q[4]+q[5])/2,-470)
		upper.hw = (q[5]-q[4])/2
		w.add_child(upper)
		w.steps(q[0],q[1])
		var b := ProbePlayer.new()
		b.position = Vector2(q[0],-4)
		w.pl = b
		b.w = w
		w.add_child(b)
		for i in 3:
			await get_tree().physics_frame
		for up in [true,false]:
			expect("authored landing %d %s" % [q[0],up],w.stairs_landing(q[0],q[1],up))
			for i in 12:
				await get_tree().physics_frame
			expect("settled on proper floor %d %s" % [q[0],up],w.stairs_arrived(q[0],q[1],up))
		var pos := b.position
		var dest_x: float = q[1]+signf(q[1]-q[0])*64
		var obstacle := box(w,Vector2(dest_x,-540),Vector2(70,100))
		for i in 3:
			await get_tree().physics_frame
		expect("blocked landing refused %d" % q[0],not w.stairs_landing(q[0],q[1],true) and b.position.distance_to(pos) < 2.0)
		obstacle.queue_free()
		w.queue_free()
		await get_tree().physics_frame
	print("CONTROL END: ",good," passed; ",fails," failed")
	get_tree().quit(1 if fails else 0)
