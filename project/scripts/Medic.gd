class_name Medic extends Node
## The game looks after itself. Twice a second it asks whether something is stuck that must not be stuck, and lets go of it.
## Nothing here should ever fire. If it does, the player loses a second and not the evening.
var m: Node
var n := {}                 # how long each trouble has lasted, in real seconds
var fixed: Array = []       # what was repaired, for the log and the tests
var beat := 0.0
var last := Vector2.ZERO
var slow := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func since(k: String, bad: bool, rd: float) -> float:
	n[k] = float(n.get(k,0.0))+rd if bad else 0.0
	return n[k]
func did(k: String) -> void:
	n[k] = 0.0
	fixed.append(k)
	print("REPAIR ",k)
func screens() -> bool:
	## a puzzle, a page or a choice that waits for a finger is not a fault
	for c in m.ui.get_children():
		if (c is Moonlock or c is LetterPz or c is Menu or c.get_class() == "Control" and c.get_script() and "done" in c) and c.visible and c.modulate.a > .05:
			return true
	return false
func _process(dt: float) -> void:
	beat += dt/maxf(.02,Engine.time_scale)
	if beat < .5:
		return
	var rd := minf(beat,1.0)
	beat = 0.0
	# the world stands still and no menu is there to explain it
	if since("stopped world",get_tree().paused and not m.paused and not m.away,rd) > 1.4:
		get_tree().paused = false
		did("stopped world")
	if not m.playing or m.world == null or m.world.pl == null or m.paused:
		n.clear()
		return
	var w: World = m.world
	var p: Player = w.pl
	var q: bool = m.qte_ui.live
	var telling: bool = m.dlg.live or m.cine.on or m.arriving or m.loader.live or screens() or not m.hud.shown
	# she stands somewhere that has not been put up: the loading scene comes, never an empty picture
	if since("no room",Set3.ALL.has(w.zone) and not telling and not w.rooms.ready(w.zone),rd) > .3:
		m.arrive()
		did("no room")
	# his song, the last blow and his death are told slowly and without her hands: that is meant
	var k: Keeper = w.keeper if w.keeper != null and is_instance_valid(w.keeper) else null
	var staged: bool = k != null and k.active and k.mode in ["song","open","blow","turn","dead"]
	if since("frozen Keeper",staged and not telling and not q,rd) > 24.0:
		w.focus = null
		w.lock(false)
		Engine.time_scale = 1.0
		k.back(.8)
		did("frozen Keeper")
	telling = telling or staged
	# time itself
	if since("slow time",Engine.time_scale < .95 and not q and not staged and p.st != "dead" and FX.stop_t <= 0,rd) > 3.0:
		Engine.time_scale = 1.0
		did("slow time")
	# a song may be long, and its first light waits until the hand has understood
	if since("endless moment",q,rd) > (14.0 if not m.qte_ui.st.live else 90.0):
		if m.qte_ui.st.live:
			m.qte_ui.st.stop(false)
		else:
			m.qte_ui.finish(false)
		did("endless moment")
	# a scene that never gave the controls back
	if since("held scene",m.busy and not telling and not q and p.st != "dead",rd) > 13.0:
		m.busy = false
		p.ctl = true
		w.focus = null
		m.black(0.0,.4)
		m.dark(0.0,.4)
		p.auto_x = 0.0
		did("held scene")
	if since("no controls",not p.ctl and not m.busy and not telling and not q and p.st != "dead",rd) > 6.0:
		p.ctl = true
		p.auto_x = 0.0
		did("no controls")
	if since("dark screen",not m.busy and not telling and (m.blkt > .5 or m.darkt > .5),rd) > 5.0:
		m.black(0.0,.3)
		m.dark(0.0,.3)
		did("dark screen")
	if since("ink",not m.busy and m.ink.visible,rd) > 6.0:
		m.ink.visible = false
		did("ink")
	# the body
	if since("frozen body",p.st in ["hold","climb","hurt","dash"] and not m.busy and not q,rd) > 4.0:
		p.set_state("move")
		did("frozen body")
	if is_nan(p.position.x) or is_nan(p.position.y) or absf(p.velocity.x) > 9000.0 or absf(p.position.y) > 9000.0:
		p.place(p.safe if p.safe != Vector2.ZERO else World.CP.get(G.d.cp,World.CP.start))
		did("lost body")
	var push: bool = p.ctl and absf(p.inp) > .5 and p.st == "move" and p.root <= 0 and p.att <= 0
	var walled := push and p.is_inside_tree() and w.visible and w.process_mode != Node.PROCESS_MODE_DISABLED and p.test_move(p.global_transform,Vector2(6,0)) and p.test_move(p.global_transform,Vector2(-6,0))
	if since("in the wall",push and walled and p.position.distance_to(last) < 3.0,rd) > 1.6:
		p.place(p.safe-Vector2(0,4))
		did("in the wall")
	last = p.position
	# a fight that lost its enemies
	if w.fight != null:
		var near := false
		for e in w.enemies:
			if is_instance_valid(e) and e.alive and e.temp:
				if absf(e.position.x-p.position.x) < 1500.0 and absf(e.position.y-p.position.y) < 700.0:
					near = true
		if since("empty fight",not near and w.fight.t > 4.0,rd) > 9.0:
			for e in w.enemies.duplicate():
				if is_instance_valid(e) and e.temp and e.alive:
					e.die()
			did("empty fight")
	if k != null and k.active:
		if since("stunned keeper",k.mode in ["held","stun"] and not q,rd) > 9.0:
			w.focus = null
			w.zoom_t = .96
			p.ctl = true
			k.back(.8)
			did("stunned keeper")
	# when a phone cannot follow at all, the picture gets a little softer for tonight. The setting stays where it was put
	var fps := Engine.get_frames_per_second()
	slow = slow+rd if fps > 0 and fps < 22 and not G.bot and not m.busy else maxf(0.0,slow-rd*2.0)
	if slow > 9.0 and m.ease_k > .62:
		slow = 0.0
		m.ease_k -= .13
		m.resize()
		did("slow picture")
