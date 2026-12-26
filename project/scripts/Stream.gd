class_name Stream extends Node
## The pictures of the game come and go with the places they belong to.
## A picture is an empty shell with the right size (an ImageTexture that everybody may hold for ever); its pixels are read in a
## second thread when the camera comes near a node that uses it, and are given back when the memory of the picture level is full.
## Nobody else has to know: FX.tex(name) returns the shell. The rules:
##   while the world is being built     FX.tex gives an empty shell and reads nothing
##   scan()                             notes which node needs which picture at which place of the camera
##   at(x)                              asks for what this place needs, and, less urgently, for what comes next
##   FX.tex during the game             a small picture is read at once, a big one comes a moment later (clear until then)
static var I: Stream = null
static var lazy := 0                 # > 0 while something is being built
const CELL := 800.0
const NEAR := 2300.0                 # must be there before anything is shown
const FAR := 5200.0                  # is fetched while there is nothing else to do
const SMALL := 400000                # bytes that may be read in the middle of a frame
class Pic extends RefCounted:
	var n := ""
	var t: ImageTexture
	var path := ""
	var size := Vector2i.ZERO        # the size the game sees
	var real := Vector2i.ZERO        # the size in the file
	var mips := 0
	var fmt := 0
	var full := 0                    # bytes in the file
	var bytes := 0                   # bytes on the graphics chip
	var cut := -1                    # how many times halved, -1 when away
	var st := 0                      # 0 at rest, 1 waiting, 2 being read
	var pr := 0.0                    # how urgent
	var used := 0                    # msec
	var goal := 0
	var soft := 0                    # a figure far away: this many times halved on every level ("ch_keeper~2")
	var lone := false                # so large that it is only fetched when it must be there
	var void_ := false               # nobody wants it any more: forget it when it comes back from the other thread
var P := {}                          # name -> Pic
var byid := {}                       # instance id of the shell -> Pic
var cells := {}                      # number of the cell -> {Pic: true}
var known := {}                      # instance ids of nodes that are in the cells
var dyn := {}                        # nodes that came later: enemies, figures, pieces
var hot := {}                        # names asked for since the last look
var line: Array = []                 # waiting to be read
var done_: Array = []                # read, waiting for the graphics chip
var mx := Mutex.new()
var flying := 0
var jobs := {}                       # Pic -> number of the task in the other thread
var need := {}                       # Pic -> true: what the place we are at needs
var extra := {}                      # Pic -> msec: asked for by a door or a scene
var have := 0                        # bytes now
var cx := INF
var tick := 0.0
var wide := false                    # behind a curtain there is time: read and send as fast as it goes
var peak := 0
var reads := 0
var sync_ := 0                       # of those, read while a frame waited
var gone := 0
static var samplers := {}            # shader -> names of its pictures
func _init() -> void:
	I = self
	name = "Stream"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50
func _exit_tree() -> void:
	line.clear()
	for q in jobs:
		WorkerThreadPool.wait_for_task_completion(jobs[q])
	jobs.clear()
	I = null
# ------------------------------------------------------------------ one picture
static func fresh(n: String) -> Image:
	var im := Image.create(4,4,false,Image.FORMAT_RGBA8)
	im.fill(Color(.5,.5,1.0,1.0) if n.ends_with("_n") else Color(0,0,0,0))
	return im
func pic(n: String) -> Pic:
	## the shell, or null when this picture is not one we can take apart (small lossless ones, missing ones)
	if P.has(n):
		return P[n]
	var c := ConfigFile.new()
	var q: Pic = null
	var i := n.find("~")
	var base := n if i < 0 else n.substr(0,i)+n.substr(i+2)
	if c.load("res://tex/%s.png.import" % base) == OK:
		var f := ""
		for k in c.get_section_keys("remap"):
			if k == "path" or k.begins_with("path.") and OS.has_feature(k.substr(5)) and f == "":
				f = c.get_value("remap",k)
		var a := FileAccess.open(f,FileAccess.READ) if f != "" else null
		if a and a.get_length() > 60 and a.get_buffer(4).get_string_from_ascii() == "GST2":
			a.get_32()
			var s := Vector2i(a.get_32(),a.get_32())
			a.seek(36)
			if a.get_32() == 0:
				q = Pic.new()
				q.n = n
				q.soft = 0 if i < 0 else int(n[i+1])
				q.lone = n.begins_with("ch_keeper") and i < 0
				q.path = f
				q.size = s
				q.real = Vector2i(a.get_16(),a.get_16())
				q.mips = a.get_32()
				q.fmt = a.get_32()
				q.full = a.get_length()-52
				q.t = ImageTexture.create_from_image(fresh(n))
				q.t.set_size_override(s)
				byid[q.t.get_instance_id()] = q
	P[n] = q
	return q
static func level_bytes(w: int, h: int, fmt: int) -> int:
	var bw := (w+3)/4
	var bh := (h+3)/4
	match fmt:
		Image.FORMAT_DXT1,Image.FORMAT_RGTC_R,Image.FORMAT_ETC,Image.FORMAT_ETC2_R11,Image.FORMAT_ETC2_R11S,Image.FORMAT_ETC2_RGB8,Image.FORMAT_ETC2_RGB8A1:
			return bw*bh*8
		Image.FORMAT_ASTC_8x8,Image.FORMAT_ASTC_8x8_HDR:
			return ((w+7)/8)*((h+7)/8)*16
	return bw*bh*16
static func read(q: Pic, cut: int) -> Image:
	## only the part of the file that is wanted; runs in any thread
	var f := FileAccess.open(q.path,FileAccess.READ)
	if f == null:
		return null
	var w := q.real.x
	var h := q.real.y
	var o := 52
	for i in cut:
		o += level_bytes(w,h,q.fmt)
		w = maxi(4,w >> 1)
		h = maxi(4,h >> 1)
	f.seek(o)
	var d := f.get_buffer(f.get_length()-o)
	return Image.create_from_data(w,h,q.mips > cut,q.fmt,d)
func cut_of(q: Pic) -> int:
	var k := int(Q.v("texn" if q.n.ends_with("_n") else "texd"))+q.soft
	while k > 0 and (mini(q.real.x,q.real.y) >> k < 64 or q.mips < k+2 or q.fmt < Image.FORMAT_DXT1):
		k -= 1
	return k
func put(q: Pic, im: Image, cut: int) -> void:
	if im == null:
		q.cut = 0
		return
	q.t.set_image(im)
	q.t.set_size_override(q.size)
	have += im.get_data_size()-q.bytes
	q.bytes = im.get_data_size()
	q.cut = cut
	q.used = Time.get_ticks_msec()
	peak = maxi(peak,have)
	reads += 1
	FX.tex_cache[q.n] = q.t
func drop(q: Pic) -> void:
	FX.tex_cache.erase(q.n)
	q.t.set_image(fresh(q.n))
	q.t.set_size_override(q.size)
	have -= q.bytes
	q.bytes = 0
	q.cut = -1
	gone += 1
func here(q: Pic) -> bool:
	return q.cut >= 0
# ------------------------------------------------------------------ asking
## for FX.tex: a name that is not on the graphics chip
func tex(n: String) -> Texture2D:
	var q := pic(n)
	if q == null:
		return null
	if q.cut < 0 and lazy <= 0:
		if q.full >> (2*cut_of(q)) < SMALL:
			q.st = 0
			sync_ += 1
			put(q,read(q,cut_of(q)),cut_of(q))
		else:
			ask(q,9.0)
	return q.t
func ask(q: Pic, pr := 1.0) -> void:
	var c := cut_of(q)
	q.used = Time.get_ticks_msec()
	if q.cut == c:
		return
	q.pr = maxf(q.pr,pr) if q.st == 1 else pr
	q.void_ = false
	if q.st == 0:
		q.st = 1
		q.goal = c
		line.append(q)
## nobody will need these for a long time: gone at once, whatever the memory says
func let(L: Array) -> void:
	for n in L:
		var q = P.get(n)
		if q == null:
			continue
		extra.erase(q)
		if q.st == 1:
			line.erase(q)
			q.st = 0
		q.void_ = q.st == 2
		if q.cut >= 0 and q.bytes > 0:
			drop(q)
func sheets(w: String) -> Array:
	## the pictures of one figure: colour and relief, and more pages of them when it is large
	var L := ["ch_"+w,"ch_"+w+"_n"]
	for i in range(1,4):
		if ResourceLoader.exists("res://tex/ch_%s_p%d.png" % [w,i]):
			L.append_array(["ch_%s_p%d" % [w,i],"ch_%s_p%d_n" % [w,i]])
	return L
## pictures by name, some time before they are seen. Names that do not exist are left out
func want(L: Array, pr := 4.0) -> void:
	for n in L:
		if ResourceLoader.exists("res://tex/%s.png" % n):
			var q := pic(n)
			if q:
				extra[q] = Time.get_ticks_msec()
				ask(q,pr)
			else:
				FX.tex(n)
func ready_for(L: Array) -> bool:
	for n in L:
		var q: Pic = P.get(n)
		if q and q.cut < 0:
			return false
	return true
## a figure: its sheet and its relief
func cast(L: Array, pr := 4.0) -> void:
	for n in L:
		want(sheets(n),pr)
# ------------------------------------------------------------------ which node needs what, and where
func note(q: Pic, a: float, b: float) -> void:
	for i in range(int(floorf(a/CELL)),int(floorf(b/CELL))+1):
		if not cells.has(i):
			cells[i] = {}
		cells[i][q] = true
static func names_in(m: ShaderMaterial) -> Array:
	if m.shader == null:
		return []
	if not samplers.has(m.shader):
		var L := []
		for u in m.shader.get_shader_uniform_list():
			if u.type == TYPE_OBJECT:
				L.append(u.name)
		samplers[m.shader] = L
	return samplers[m.shader]
func add(t, out: Dictionary) -> void:
	if t is CanvasTexture:
		add(t.diffuse_texture,out)
		add(t.normal_texture,out)
	elif t is ImageTexture:
		var q = byid.get(t.get_instance_id())
		if q:
			out[q] = true
func pics_of(n: Node, out: Dictionary, deep := true) -> void:
	if n is Sprite2D or n is Line2D or n is CPUParticles2D or n is GPUParticles2D or n is TextureRect or n is Polygon2D:
		add(n.texture,out)
	elif n is Actor:
		for c in n.A.get("page",[]):   # every sheet of a figure, not only the one it shows now
			add(c,out)
	if n is CanvasItem and n.material is ShaderMaterial:
		for k in names_in(n.material):
			add(n.material.get_shader_parameter(k),out)
	if deep:
		for c in n.get_children():
			pics_of(c,out)
func reach(n: Node) -> float:
	## half the width of a thing, generously
	if n is Sprite2D and n.texture:
		return absf(n.scale.x)*n.texture.get_width()
	if n is MeshInstance2D or n is Control:
		return 0.0
	return 700.0
func scan(w: World) -> void:
	for c in w.get_children():
		if not known.has(c.get_instance_id()):
			known[c.get_instance_id()] = true
			dyn.erase(c.get_instance_id())
			place(w,c)
			if c is Player or c is Shade:     # these walk
				dyn[c.get_instance_id()] = weakref(c)
	if not w.child_entered_tree.is_connected(came):
		w.child_entered_tree.connect(came)
func came(n: Node) -> void:
	if lazy <= 0 and not known.has(n.get_instance_id()):
		dyn[n.get_instance_id()] = weakref(n)
## a figure stands up: its sheets must be there, whoever has made it
func figure(a: Actor) -> void:
	if lazy > 0:
		return
	var o := {}
	pics_of(a,o,false)
	for q in o:
		if q.cut < 0:
			ask(q,9.0)
const VIEW := 1500.0                 # half of the widest picture in world pixels
func place(w: World, c: Node) -> void:
	for L in w.layers:
		if L.n == c:
			# a plane with its own speed: turn the place in the plane into the places of the camera that see it
			var lo := -INF
			var hi := INF
			if L.z == "out":
				lo = -9000.0
				hi = 17000.0
			elif L.z != "":
				var zn: Dictionary = World.ZN.get(L.z,World.ZN.mill)     # the race lies under the mill
				lo = zn.x[0]
				hi = zn.x[1]
			for s in c.get_children():
				var o := {}
				pics_of(s,o)
				var r := reach(s)+VIEW
				var a: float = maxf(lo,(s.position.x-r)/L.f)
				var b: float = minf(hi,(s.position.x+(s.size.x if s is Control else 0.0)+r)/L.f)
				if s is MeshInstance2D:
					var bb: AABB = s.mesh.get_aabb()
					a = maxf(lo,(bb.position.x-VIEW)/L.f)
					b = minf(hi,(bb.end.x+VIEW)/L.f)
				if a < b:
					for q in o:
						note(q,maxf(a,-10000.0),minf(b,80000.0))
			return
	if not c is Node2D and not c is Control:
		return
	var o := {}
	pics_of(c,o)
	if o.is_empty():
		return
	var r := reach(c)
	var a: float = c.position.x-r
	var b: float = c.position.x+r+(c.size.x if c is Control else 0.0)
	if c is Shade:       # wherever it may walk
		a = c.x0-500.0
		b = c.x1+500.0
	elif c is Keeper:    # he stands far away until she is on the ice, and he is larger than everything else together
		a = 11300.0
		b = 15800.0
	if c is MeshInstance2D and c.mesh:
		var bb: AABB = c.mesh.get_aabb()
		a = bb.position.x
		b = bb.end.x
	elif c is Line2D and c.points.size() > 0:
		a = c.position.x+c.points[0].x-r
		b = c.position.x+c.points[c.points.size()-1].x+r
	for q in o:
		note(q,a,b)
func forget(ids: Array) -> void:
	for i in ids:
		known.erase(i)
		dyn.erase(i)
func clear() -> void:
	cells.clear()
	known.clear()
	dyn.clear()
	need.clear()
	extra.clear()
	cx = INF
# ------------------------------------------------------------------ where the camera is
func around(x: float, r: float) -> Dictionary:
	var o := {}
	for i in range(int(floorf((x-r)/CELL)),int(floorf((x+r)/CELL))+1):
		if cells.has(i):
			o.merge(cells[i])
	return o
func at(x: float, now := false) -> void:
	if not now and absf(x-cx) < 300.0:
		return
	cx = x
	need = around(x,NEAR)
	for q in need:
		ask(q,6.0)
	for q in around(x,FAR):
		if not need.has(q) and not q.lone and (q.cut >= 0 or have+waiting() < limit()):
			ask(q,2.0)
## the other side of a door she is walking up to
func soon(x: float) -> void:
	for q in around(x,NEAR):
		extra[q] = Time.get_ticks_msec()
		if q.cut < 0:
			ask(q,3.0)
## where the doors lead: id of the thing she touches -> where she will stand
const DOOR := {"attic_win":520.0,"home":27150.0,"b1":27150.0,"home_out":905.0,"bal_out":1120.0,"innd":31000.0,"b2":31850.0,"inn_out":2765.0,"inn_bal":2590.0,"cellar":20230.0,"lift":34120.0,"climbout":3950.0,"hole":70150.0,"roadout":20175.0,"altar":46110.0,"sp_door":60150.0,"kdoor":52120.0,"roof_out":8420.0}
func doors(w: World) -> void:
	for i in w.inters:
		if DOOR.has(i.id) and absf(i.p.x-w.pl.position.x) < 1300.0 and absf(i.p.y-w.pl.position.y) < 900.0:
			w.rooms.keep_up(w.zone_at(DOOR[i.id]))
			soon(DOOR[i.id])
	w.rooms.look()
func limit() -> int:
	return int(Q.v("mem"))*1048576
func waiting() -> int:
	var s := 0
	for q in line:
		s += q.full >> (2*q.goal)
	return s
## 0..1: how much of what must be there is there
func share() -> float:
	var a := 0
	var b := 0
	for q in need:
		var s: int = q.full >> (2*cut_of(q))
		b += s
		if q.cut >= 0:
			a += s
	for q in line:
		if not need.has(q) and q.pr >= 4.0 and q.cut < 0:
			b += q.full >> (2*q.goal)
	mx.lock()
	for z in done_:
		if not need.has(z[0]) and z[0].pr >= 4.0 and z[0].cut < 0:
			b += z[0].full >> (2*z[0].goal)
	mx.unlock()
	return float(a)/b if b > 0 else 1.0
func share_of(L: Dictionary) -> float:
	var a := 0
	var b := 0
	for q in L:
		var s: int = q.full >> (2*cut_of(q))
		b += s
		if q.cut >= 0:
			a += s
	return float(a)/b if b > 0 else 1.0
func ready_now() -> bool:
	return share() >= .9999
# ------------------------------------------------------------------ work
func work(q: Pic, cut: int) -> void:
	var im := read(q,cut)
	mx.lock()
	done_.append([q,im,cut])
	mx.unlock()
func _process(dt: float) -> void:
	# send what was read to the graphics chip, a few megabytes in every frame
	var room := 7000000 if not wide else 60000000
	while room > 0:
		mx.lock()
		var z = done_.pop_front() if not done_.is_empty() else null
		mx.unlock()
		if z == null:
			break
		flying -= 1
		var q: Pic = z[0]
		WorkerThreadPool.wait_for_task_completion(jobs[q])
		jobs.erase(q)
		q.st = 0
		if q.void_:
			q.void_ = false
		elif z[1] == null or z[2] == cut_of(q):
			put(q,z[1],z[2])
			room -= q.bytes
		else:
			ask(q,q.pr)
		q.pr = 0.0
	if not line.is_empty() and flying < (12 if wide else 2):
		line.sort_custom(func(a,b): return a.pr > b.pr)
		while flying < (12 if wide else 2) and not line.is_empty():
			var q: Pic = line.pop_front()
			q.goal = cut_of(q)
			if q.cut == q.goal:
				q.st = 0
				continue
			q.st = 2
			flying += 1
			jobs[q] = WorkerThreadPool.add_task(work.bind(q,q.goal),wide)
	if not wide and line.is_empty() and flying == 0:
		sing()
	tick -= dt
	if tick < 0:
		tick = .5
		look()
func look() -> void:
	var now := Time.get_ticks_msec()
	for n in hot:
		var q = P.get(n)
		if q:
			q.used = now
	hot.clear()
	for q in extra.keys():
		if now-int(extra[q]) > 25000:
			extra.erase(q)
	# whoever walks is looked after where it is now
	var held := {}
	for k in dyn.keys():
		var n = dyn[k].get_ref()
		if n == null:
			dyn.erase(k)
		elif n is Player or not n is Node2D or absf(n.global_position.x-cx) < 3000.0 or n.position == Vector2.ZERO:
			pics_of(n,held)
	for q in held:
		if q.cut < 0 and q.st == 0 and q.full > 400000:
			ask(q,6.0)
	if Q.n() <= 1:      # the largest figure of all is not kept for later on a small phone
		for n in P:
			var q: Pic = P[n]
			if q and q.lone and q.cut >= 0 and q.st == 0 and not need.has(q) and not held.has(q):
				drop(q)
	if have <= limit():
		return
	# too full: the ones nobody has used for the longest time go first. What can be seen, or soon will be, stays
	for c in G.main.get_children():
		if c is CanvasLayer:
			pics_of(c,held)
	if G.main.cine and G.main.cine.st and is_instance_valid(G.main.cine.st):
		pics_of(G.main.cine.st,held)
	if G.main.title and is_instance_valid(G.main.title):
		pics_of(G.main.title,held)
	var L: Array = []
	for n in P:
		var q: Pic = P[n]
		if q and q.cut >= 0 and q.st == 0 and q.bytes > 60000 and not need.has(q) and not extra.has(q) and not held.has(q) and now-q.used > 4000:
			L.append(q)
	L.sort_custom(func(a,b): return a.used < b.used)
	for q in L:
		if have <= limit():
			return
		drop(q)
# ------------------------------------------------------------------ sounds: one after the other, while nobody waits for them
var tunes: Array = []
var tune := ""
func songs() -> void:
	if not tunes.is_empty() or "--fast" in OS.get_cmdline_user_args():
		return
	for f in DirAccess.get_files_at("res://audio"):
		var n := f.trim_suffix(".import").trim_suffix(".remap").trim_suffix(".ogg")
		if not n in tunes and not Snd.cache.has(n) and ResourceLoader.exists("res://audio/%s.ogg" % n):
			tunes.append(n)
func sing() -> void:
	if tune != "":
		var p := "res://audio/%s.ogg" % tune
		var s := ResourceLoader.load_threaded_get_status(p)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if s == ResourceLoader.THREAD_LOAD_LOADED and not Snd.cache.has(tune):
			Snd.cache[tune] = ResourceLoader.load_threaded_get(p)
		tune = ""
	while tune == "" and not tunes.is_empty():
		var n: String = tunes.pop_front()
		if not Snd.cache.has(n):
			tune = n
			ResourceLoader.load_threaded_request("res://audio/%s.ogg" % n)
## another picture level: everything that is here comes again in its new size, one after the other, and stays visible until then
func again() -> void:
	for n in P:
		var q: Pic = P[n]
		if q and q.cut >= 0 and q.cut != cut_of(q):
			ask(q,5.0 if need.has(q) else 1.0)
func report() -> String:
	return "stream %d of %d MB, peak %d, %d pictures, %d reads, %d given back" % [have/1048576,limit()/1048576,peak/1048576,P.values().filter(func(q): return q and q.cut >= 0).size(),reads,gone]
