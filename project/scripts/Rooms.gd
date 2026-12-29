class_name Rooms extends RefCounted
## Places that are only put up when she comes near them, and are taken down when she has been away for a while.
##   add("keep", up, down)   up may await breath() as often as it likes; down frees everything up has made
##   want("keep")            starts to put it up in the background, a few milliseconds in every frame
##   ready("keep")           nothing is shown and no door opens before this is true (Main.arrive)
var w: World
var R := {}                  # zone -> {up, down, st: 0 away, 1 going up, 2 there, left: msec since she left, n: steps done}
const STAY := 45000          # msec a place stays after she has left it, for the case that she turns round
static var mark := 0
static var now_ := ""
func add(z: String, up: Callable, down := Callable()) -> void:
	R[z] = {"up":up,"down":down,"st":0,"left":0,"n":0,"most":60}
func want(z: String) -> void:
	if not R.has(z) or R[z].st != 0:
		return
	var q: Dictionary = R[z]
	q.st = 1
	q.n = 0
	q.left = Time.get_ticks_msec()
	mark = Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	await q.up.call()
	if not is_instance_valid(w) or w.is_queued_for_deletion():
		return
	var o = q.up.get_object()
	if o is Set3 and not o.up:       # it did not come: never "ready" for something that is not there. Once more, a little later
		await w.get_tree().create_timer(.3,true,false,true).timeout
		if is_instance_valid(w) and not w.is_queued_for_deletion():
			q.st = 0
			await want(z)
		return
	q.most = maxi(1,q.n)
	q.st = 2
	q["ms"] = Time.get_ticks_msec()-t0
	if Stream.I:
		Stream.I.scan(w)
		sort_()
		if w.zone == z:
			Stream.I.at(w.cam_pos.x,true)
func ready(z: String) -> bool:
	return not R.has(z) or R[z].st == 2
func share(z: String) -> float:
	return 1.0 if ready(z) else clampf(float(R[z].n)/float(R[z].most),0.0,.98)
## between two pieces of work: gives the frame back when it has used its few milliseconds
func breath(z: String) -> void:
	R[z].n += 1
	var budget := TransitionBudget.room_build_usec(OS.has_feature("mobile"),Stream.I != null and Stream.I.wide)
	if Time.get_ticks_usec()-mark > budget:
		if not is_instance_valid(w) or not w.is_inside_tree():
			return
		await w.get_tree().process_frame
		mark = Time.get_ticks_usec()
## places one walks into without a door: they stay up, and come back up, while she is next door
const NEXT := {"roof":["castle"]}
func look() -> void:
	var t := Time.get_ticks_msec()
	for z in NEXT.get(w.zone,[]):
		keep_up(z)
	for z in R:
		var q: Dictionary = R[z]
		if z == w.zone:
			q.left = t
		elif q.st == 2 and (q.down as Callable).is_valid() and t-int(q.left) > (STAY if not Stream.I or Stream.I.have < Stream.I.limit() else 8000):
			q.down.call()
			q.st = 0
func keep_up(z: String) -> void:
	## somebody stands at a door that leads there
	if R.has(z):
		R[z].left = Time.get_ticks_msec()
		want(z)
# ------------------------------------------------------------------ whoever is not there does not think
## Everything that stands in another part of the world rests: no thinking, no walls in the physics, nothing to draw.
const GROUP := {"village":"out","wood":"out","chapel":"out","lake":"out","black":"out","roof":"castle"}
var N := {}                  # part of the world -> its nodes
var seen := {}               # instance ids that are sorted already
var awake := ""
static func group(z: String) -> String:
	return GROUP.get(z,z)
static func spot(c: Node) -> float:
	## where a thing is. Ground is one long shape with its place written into its points
	if c is World.WallShadow:
		return c.src.position.x
	if c is World.FoeShadow:
		return c.a.global_position.x
	if c is MeshInstance2D and c.mesh and c.position == Vector2.ZERO:
		return c.mesh.get_aabb().get_center().x
	if c is Polygon2D and c.position == Vector2.ZERO and c.polygon.size() > 0:
		return c.polygon[0].x+100.0
	if c is Line2D and c.position == Vector2.ZERO and c.points.size() > 0:
		return c.points[0].x
	if c is CollisionObject2D and c.position == Vector2.ZERO and c.get_child_count() > 0:
		var q = c.get_child(0)
		if q is CollisionPolygon2D and q.polygon.size() > 0:
			return q.polygon[0].x+100.0
		if q is CollisionShape2D:
			return q.position.x
	if c is Control:
		return c.position.x+c.size.x*.5
	return c.position.x
func sort_() -> void:
	var own := {}            # these belong to no place
	for q in [w.pl,w.cam,w.follow,w.fxroot,w.prints,w.sky,w.moon_s,w.moon_g,w.gaze]:
		if q:
			own[q] = true
	for L in w.layers:
		own[L.n] = true
	for c in w.get_children():
		if seen.has(c.get_instance_id()) or own.has(c) or not c is CanvasItem or c is TextureRect:
			continue
		if c.position == Vector2.ZERO and c.get_class() == "Node2D":
			continue         # the keepers of a place (Attic, Deep, Dread ...) look after themselves
		seen[c.get_instance_id()] = true
		var x := spot(c)
		var z := ""
		for k in World.ZN:
			if x >= World.ZN[k].x[0]-400.0 and x < World.ZN[k].x[1] and (z == "" or x >= World.ZN[k].x[0]):
				z = group(k)
		if z == "":
			continue
		if not N.has(z):
			N[z] = []
		N[z].append(c)
		if awake != "" and z != awake:
			rest(c,true)
static func rest(c: CanvasItem, on: bool) -> void:
	if on:
		if not c.has_meta("pm"):
			c.set_meta("pm",c.process_mode)
		c.process_mode = Node.PROCESS_MODE_DISABLED
		RenderingServer.canvas_item_set_visible(c.get_canvas_item(),false)
	else:
		if c.has_meta("pm"):
			c.process_mode = c.get_meta("pm")
			c.remove_meta("pm")
		RenderingServer.canvas_item_set_visible(c.get_canvas_item(),c.visible)
func wake(z: String) -> void:
	var g := group(z)
	if g == awake:
		return
	var was := awake
	awake = g
	for k in N:
		if k == g or was == "" or k == was:
			var L: Array = N[k].filter(func(c): return is_instance_valid(c))
			N[k] = L
			for c in L:
				rest(c,k != g)
