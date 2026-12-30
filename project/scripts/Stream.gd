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
	var lite_top_cut := 0             # original highest mip levels omitted in Android Lite only
	var bytes := 0                   # bytes on the graphics chip
	var cut := -1                    # how many times halved, -1 when away
	var st := 0                      # 0 at rest, 1 waiting, 2 being read
	var pr := 0.0                    # how urgent
	var used := 0                    # msec
	var goal := 0
	var soft := 0                    # a figure far away: this many times halved on every level ("ch_keeper~2")
	var lone := false                # so large that it is only fetched when it must be there
	var void_ := false               # nobody wants it any more: forget it when it comes back from the other thread
	var fails := 0                   # readings that went wrong, one after the other
	var again := 0                   # msec: not before then
	var hurt := 0                    # taken this many times smaller, because the larger part of the file could not be read
	var sub := ""                    # the picture that stands in for it when it can not be read at all ("-" a drawn one)
	var asked := 0                   # msec
	var late := 0                    # msec at which it should have been here already
	var heavy := false               # a small copy is here, the large one waits for a calm moment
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
var pending_reads := {}              # Pic -> conservative source payload of each in-flight read
var pending_read_bytes := 0
var need := {}                       # Pic -> true: what the place we are at needs
var extra := {}                      # Pic -> msec: asked for by a door or a scene
var kept := {}                       # Pic -> true: belongs to a room that stands (Set3); stays until let()
var have := 0                        # bytes now
var cx := INF
var tick := 0.0
var wide := false                    # behind a curtain there is time: read and send as fast as it goes
var peak := 0
var reads := 0
var sync_ := 0                       # of those, read while a frame waited
var open_ := {}                      # Pics on their way: waiting, being read, or waiting to be tried again
var trouble := {}                    # name -> what went wrong last, and how it ended
var broke := {}                      # tests: name -> how many readings go wrong (-1 every one)
const TRIES := 3                     # readings of one size before a smaller one is tried
const MAX_LATE_SAMPLES := 2048       # bounded diagnostic history, not game state
const REST := [120,480,1500]         # msec between them
var gone := 0
var upload_budget_yields := 0
var eviction_budget_yields := 0
var max_batch_upload_ms := 0.0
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
	pending_reads.clear()
	pending_read_bytes = 0
	I = null
# ------------------------------------------------------------------ one picture
static func fresh(n: String) -> Image:
	var im := Image.create(4,4,false,Image.FORMAT_RGBA8)
	im.fill(Color(.5,.5,1.0,1.0) if n.ends_with("_n") else Color(0,0,0,0))
	return im
static var compact_atlases: Dictionary = {}
static var compact_manifest_read := false
static func atlas_logical_size(data: Dictionary, base: String, imported: Vector2i) -> Vector2i:
	# Reject any unanticipated logical/physical pair, rather than reinterpret
	# authored sprite regions with a wrong coordinate system.
	var entry = data.get(base)
	if not entry is Dictionary:
		return imported
	var logical = entry.get("logical")
	var physical = entry.get("physical")
	if not logical is Array or not physical is Array or logical.size() != 2 or physical.size() != 2:
		return Vector2i.ZERO
	var L := Vector2i(int(logical[0]),int(logical[1]))
	var R := Vector2i(int(physical[0]),int(physical[1]))
	if L != R*2 or R != imported or R.x < 1 or R.y < 1:
		return Vector2i.ZERO
	return L
static func compact_entry(base: String):
	if not OS.has_feature("mobile_preview") and not OS.has_feature("mobile_compact") and not (OS.has_feature("editor") and "--compact-atlas-preview-test" in OS.get_cmdline_user_args()):
		return null
	if not compact_manifest_read:
		compact_manifest_read = true
		var path := "res://data/mobile_compact_atlases.json"
		if FileAccess.file_exists(path):
			var obj = JSON.parse_string(FileAccess.get_file_as_string(path))
			if obj is Dictionary:
				compact_atlases = obj
	return compact_atlases.get(base)
static func compact_fallback(n: String) -> Texture2D:
	var i := n.find("~")
	var base := n if i < 0 else n.substr(0,i)+n.substr(i+2)
	var entry = compact_entry(base)
	if not entry is Dictionary:
		return null
	var p = entry.get("physical")
	if not p is Array or p.size() != 2:
		return null
	var logical := atlas_logical_size(compact_atlases,base,Vector2i(int(p[0]),int(p[1])))
	if logical == Vector2i.ZERO:
		return null
	# Wrong imported dimensions/header may never silently use an undersized
	# atlas; draw the existing coordinate-aware silhouette instead.
	push_error("compact atlas coordinate recovery: "+base)
	var q := Pic.new()
	q.n = base
	q.size = logical
	var t := ImageTexture.create_from_image(drawn(q))
	t.set_size_override(logical)
	return t
# Android Lite keeps exact existing mip tails, not re-encoded or resized art.
# Full, PC, source geometry and all visibility/light/water/puzzle logic stay unchanged.
static var lite_tail_manifest_read := false
static var lite_tails: Dictionary = {}
static func lite_tail_active() -> bool:
	return OS.has_feature("mobile_lite") or (OS.has_feature("editor") and "--lite-tail-preview-test" in OS.get_cmdline_user_args())
static func lite_tail_cut(base: String, path: String, logical: Vector2i, real: Vector2i, mips: int, fmt: int, size: int) -> int:
	if not lite_tail_active():
		return 0
	if not lite_tail_manifest_read:
		lite_tail_manifest_read = true
		var data_path := "res://data/mobile_lite_tail.json"
		if FileAccess.file_exists(data_path):
			var doc = JSON.parse_string(FileAccess.get_file_as_string(data_path))
			if doc is Dictionary and doc.get("format") == 1 and doc.get("entries") is Dictionary:
				lite_tails = doc.entries
	var e = lite_tails.get(base)
	if not e is Dictionary:
		return 0
	var cut := int(e.get("cut",0))
	if cut == 0:
		return 0
	var a: Dictionary = e
	if OS.has_feature("editor") and e.get("editor") is Dictionary and e.editor.get("cache","") == path:
		a = e.editor
	var L = a.get("logical",[])
	var R = a.get("real",[])
	if cut not in [1,2] or a.get("cache","") != path or L.size()!=2 or R.size()!=2 or Vector2i(int(L[0]),int(L[1]))!=logical or Vector2i(int(R[0]),int(R[1]))!=real or int(a.get("mips",-1))!=mips or int(a.get("format",-1))!=fmt or int(a.get("bytes",-1))!=size:
		push_error("Lite texture manifest mismatch: "+base)
		return 0
	return cut
func pic(n: String) -> Pic:
	## the shell, or null when this picture is not one we can take apart (small lossless ones, missing ones)
	if P.has(n):
		return P[n]
	var c := ConfigFile.new()
	var q: Pic = null
	var i := n.find("~")
	var base := n if i < 0 else n.substr(0,i)+n.substr(i+2)
	var entry = compact_entry(base)
	if c.load(("res://tex/%s.png.import" % base) if not base.begins_with("res://") else base+".import") == OK:
		var f := ""
		for k in c.get_section_keys("remap"):
			if k == "path" or k.begins_with("path.") and OS.has_feature(k.substr(5)) and f == "":
				f = c.get_value("remap",k)
		if f == "" and entry != null and OS.has_feature("editor") and "--compact-atlas-preview-test" in OS.get_cmdline_user_args():
			f = c.get_value("remap","path.astc",c.get_value("remap","path.etc2",""))
		var a := FileAccess.open(f,FileAccess.READ) if f != "" else null
		if a and a.get_length() > 60 and a.get_buffer(4).get_string_from_ascii() == "GST2":
			a.get_32()
			var imported_size := Vector2i(a.get_32(),a.get_32())
			var s := imported_size
			if entry != null:
				s = atlas_logical_size(compact_atlases,base,s)
			a.seek(36)
			if a.get_32() == 0 and s != Vector2i.ZERO:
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
				q.lite_top_cut = lite_tail_cut(base,f,imported_size,q.real,q.mips,q.fmt,a.get_length())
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
static func chain_bytes(w: int, h: int, mips: int, fmt: int) -> int:
	var n := 0
	for i in mips+1:
		n += level_bytes(w,h,fmt)
		w = maxi(4,w >> 1)
		h = maxi(4,h >> 1)
	return n
func read(q: Pic, cut: int) -> Array:
	## only the part of the file that is wanted; runs in any thread. [picture or null, what was wrong]
	mx.lock()
	var b := int(broke.get(q.n,0))
	if b > 0:
		broke[q.n] = b-1
	mx.unlock()
	if b != 0:
		return [null,"broken by a test"]
	var f := FileAccess.open(q.path,FileAccess.READ)
	if f == null:
		return [null,"can not be opened (%s)" % error_string(FileAccess.get_open_error())]
	if f.get_length() < 60 or f.get_buffer(4).get_string_from_ascii() != "GST2":
		return [null,"is not a picture any more"]
	f.seek(40)
	if f.get_16() != q.real.x or f.get_16() != q.real.y or f.get_32() != q.mips or f.get_32() != q.fmt:
		return [null,"has another shape than at the start"]
	var w := q.real.x
	var h := q.real.y
	var o := 52
	for i in cut:
		o += level_bytes(w,h,q.fmt)
		w = maxi(4,w >> 1)
		h = maxi(4,h >> 1)
	var want_ := chain_bytes(w,h,q.mips-cut,q.fmt) if q.fmt >= Image.FORMAT_DXT1 else f.get_length()-o
	f.seek(o)
	var d := f.get_buffer(want_)
	if d.size() != want_ or f.get_error() != OK and f.get_error() != ERR_FILE_EOF:
		return [null,"ends too early: %d of %d bytes" % [d.size(),want_]]
	var im := Image.create_from_data(w,h,q.mips > cut,q.fmt,d)
	if im == null or im.is_empty() or im.get_data_size() != want_:
		return [null,"can not be understood"]
	return [im,""]
func cut_of(q: Pic) -> int:
	var k := LiteMipMath.relative_cut(int(Q.v("texn" if q.n.ends_with("_n") else "texd"))+q.soft+q.hurt,q.lite_top_cut)
	while k > 0 and (mini(q.real.x,q.real.y) >> k < 64 or q.mips < k+2 or q.fmt < Image.FORMAT_DXT1):
		k -= 1
	return k
func put(q: Pic, im: Image, cut: int) -> void:
	## to the graphics chip. How long that takes is measured, and decides how much is sent in one frame
	var t := Time.get_ticks_usec()
	q.t.set_image(im)
	q.t.set_size_override(q.size)
	var ms := (Time.get_ticks_usec()-t)/1000.0
	var mb := im.get_data_size()/1048576.0
	if mb > .25:
		up_ms = lerpf(up_ms,ms/mb,.15)
	sent += mb
	sent_ms += ms
	if not wide and ms > spike:
		spike = ms
		spike_n = "%s %.0f MB" % [q.n,mb]
	have += im.get_data_size()-q.bytes
	q.bytes = im.get_data_size()
	q.cut = cut
	q.fails = 0
	q.used = Time.get_ticks_msec()
	if q.late > 0:
		if late_ms.size() < MAX_LATE_SAMPLES:
			late_ms.append(q.used-q.late)
		else:
			late_ms[late_cursor] = q.used-q.late
			late_cursor = (late_cursor+1)%MAX_LATE_SAMPLES
		q.late = 0
	peak = maxi(peak,have)
	reads += 1
	open_.erase(q)
	FX.tex_cache[q.n] = q.t
# ------------------------------------------------------------------ when a reading goes wrong
## A picture that could not be read is never taken for one that is here. It is tried again three times, with a pause in between; then a
## smaller part of the same file, then the picture of a relative, and at the very end a drawn one. Everybody who waits is told "ready" only then
func fail(q: Pic, why: String, cut: int) -> void:
	q.fails += 1
	trouble[q.n] = why
	if q.fails == 1:
		push_warning("picture %s %s" % [q.n,why])
	if q.fails < TRIES:
		q.st = 1
		q.again = Time.get_ticks_msec()+int(REST[q.fails-1])
		open_[q] = true
		line.append(q)
		return
	q.fails = 0
	if q.cut >= 0:          # the size we have already is good enough
		q.hurt += q.cut-cut_of(q)
		trouble[q.n] = why+"; stays in the size it has"
		open_.erase(q)
		return
	if q.hurt < 2 and cut+1 < q.mips and mini(q.real.x,q.real.y) >> (cut+1) >= 32:
		q.hurt += 1
		trouble[q.n] = why+"; %d times halved" % q.hurt
		q.st = 1
		q.goal = cut_of(q)
		open_[q] = true
		line.append(q)
		return
	stand_in(q,why)
static func kin(n: String) -> Array:
	## who can stand in for whom: only what nobody would call wrong. The same person with a calm face, another piece of earth. A house is
	## not another house: rather nothing than something false. All of these are looked at by a test (TestStream)
	if n.ends_with("_n") or n.ends_with("_e"):
		return []           # flat relief and no glow are right for everything
	if n.begins_with("po_") and n.count("_") > 1:
		return [n.substr(0,n.rfind("_"))]
	if n.begins_with("g_"):
		return ["g_forest","g_village","g_crypt"].filter(func(k): return k != n)
	if n.begins_with("splat"):
		return ["splat0","splat1"].filter(func(k): return k != n)
	return []
const SOLID := ["p_","balcony","crate","gate_door","istairs","stairs_stone","wheel","mirror","thorns"]
func stand_in(q: Pic, why: String) -> void:
	for k in kin(q.n):
		var z := pic(k)
		if z == null or trouble.has(k) or z == q:
			continue
		var c := cut_of(z)+1 if z.mips > cut_of(z)+2 else cut_of(z)
		var a := read(z,c)
		if a[0] != null:
			q.sub = k
			trouble[q.n] = why+"; "+k+" stands in"
			put(q,a[0],cut_of(q))
			return
	q.sub = "-"
	trouble[q.n] = why+"; a drawn one stands in"
	push_error("picture %s %s" % [q.n,why])
	put(q,drawn(q),cut_of(q))
static func drawn(q: Pic) -> Image:
	if q.n.ends_with("_n"):
		return fresh(q.n)
	var p := "res://data/%s.json" % q.n.get_slice("_p",0)
	if q.n.begins_with("ch_") and FileAccess.file_exists(p):
		# somebody who can hurt her must be seen: a dark shape for every drawing of the sheet. The eyes are drawn by the game itself
		var j = JSON.parse_string(FileAccess.get_file_as_string(p))
		var k := 16.0
		var im := Image.create(maxi(4,int(q.size.x/k)),maxi(4,int(q.size.y/k)),false,Image.FORMAT_RGBA8)
		var pg := int(q.n.get_slice("_p",1)) if "_p" in q.n else 0
		if j is Dictionary and j.get("anims") is Dictionary:
			for a in j.anims:
				for f in j.anims[a].f:
					if (int(f[6]) if f.size() > 6 else 0) != pg:
						continue
					var o := Vector2(f[0]+f[2]*.5,f[1]+f[3]*.5)/k
					var r := Vector2(maxf(1.0,f[2]*.30),maxf(1.0,f[3]*.48))/k
					for y in range(maxi(0,int(o.y-r.y)),mini(im.get_height(),int(o.y+r.y)+1)):
						for x in range(maxi(0,int(o.x-r.x)),mini(im.get_width(),int(o.x+r.x)+1)):
							var d := ((Vector2(x,y)+Vector2(.5,.5)-o)/r).length()
							if d < 1.0:
								im.set_pixel(x,y,Color(.030,.034,.050,smoothstep(1.0,.72,d)))
		return im
	for k in SOLID:
		if q.n.begins_with(k) and not q.n.ends_with("_e"):      # what she can stand on or walk into is dark, but it is there
			var im := Image.create(16,16,false,Image.FORMAT_RGBA8)
			for y in 16:
				for x in 16:
					im.set_pixel(x,y,Color(.035,.040,.056,smoothstep(0.0,1.6,minf(minf(x+.5,15.5-x),minf(y+.5,15.5-y)))))
			return im
	return fresh(q.n)
func drop(q: Pic) -> void:
	FX.tex_cache.erase(q.n)
	q.t.set_image(fresh(q.n))
	q.t.set_size_override(q.size)
	have -= q.bytes
	q.bytes = 0
	q.cut = -1
	q.sub = ""            # the next time it may go right again
	q.hurt = 0
	q.fails = 0
	gone += 1
func here(q: Pic) -> bool:
	## behind a curtain only the right size counts; in the middle of the game a small copy will do for a moment
	return q.cut >= 0 and (not wide or q.cut <= cut_of(q) or q.sub != "")
# ------------------------------------------------------------------ asking
## for FX.tex: a name that is not on the graphics chip
func tex(n: String) -> Texture2D:
	var q := pic(n)
	if q == null:
		var replacement := compact_fallback(n)
		if replacement != null:
			FX.tex_cache[n] = replacement
		return replacement
	if q.cut < 0 and lazy <= 0:
		if q.full >> (2*cut_of(q)) < SMALL:
			if q.st == 1:
				line.erase(q)
			var a := read(q,cut_of(q)) if q.st < 2 else [null,""]
			sync_ += 1
			if a[0] != null:
				q.st = 0
				put(q,a[0],cut_of(q))
			elif q.st < 2:      # not in this frame, then: it is tried again a little later like the large ones
				fail(q,a[1],cut_of(q))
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
		q.asked = q.used
		q.again = 0
		open_[q] = true
		line.append(q)
## nobody will need these for a long time: gone at once, whatever the memory says
func let(L: Array) -> void:
	for n in L:
		var q = P.get(n)
		if q == null:
			continue
		extra.erase(q)
		kept.erase(q)
		if q.st == 1:
			line.erase(q)
			open_.erase(q)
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
		if q and not here(q):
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
	let(kept.keys().map(func(q): return q.n))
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
	var was := need
	need = around(x,NEAR)
	for q in need:
		if not was.has(q):       # was it fetched in time? this is how we know whether we look far enough ahead
			if q.cut >= 0:
				hits += 1
			else:
				misses += 1
				q.late = Time.get_ticks_msec()
		ask(q,6.0)
	for q in around(x,ahead()):
		if not need.has(q) and not q.lone and (q.cut >= 0 or have+waiting() < limit()):
			ask(q,2.0)
## how far ahead we look: as far as she can run while the storage brings what is still waiting
func ahead() -> float:
	return clampf(NEAR+1300.0+620.0*1.5*waiting()/1048576.0/maxf(disk,2.0),3600.0,FAR*1.5)
## a curtain has fallen over a new place: how much of it had been fetched before (a door that is not in DOOR shows here)
var doors_ := []                     # [place, megabytes needed, megabytes still missing]
func arrived(z: String) -> void:
	var r = Set3.ALL.get(z)
	if is_instance_valid(r):
		for n in r.pics:
			var q = P.get(n)
			if q:
				need[q] = true
				ask(q,6.0)
	var b := 0.0
	var a := 0.0
	for q in need:
		var s := float(q.full >> (2*cut_of(q)))/1048576.0
		b += s
		if not here(q):
			a += s
	doors_.append([z,snappedf(b,.1),snappedf(a,.1)])
	if doors_.size() > 60:
		doors_.pop_front()
var hits := 0                        # pictures that were there when they were needed
var misses := 0                      # and those that were not
var late_ms: Array = []              # how much too late those were
var late_cursor := 0
## the other side of a door she is walking up to
func soon(x: float) -> void:
	for q in around(x,NEAR):
		extra[q] = Time.get_ticks_msec()
		if q.cut < 0:
			ask(q,3.0)
## where the doors lead: id of the thing she touches -> where she will stand
const DOOR := {"attic_win":520.0,"home":27150.0,"b1":27150.0,"home_out":905.0,"bal_out":1120.0,"innd":31000.0,"b2":31850.0,"inn_out":2765.0,"inn_bal":2590.0,"cellar":20230.0,"raceout":20230.0,"lift":34120.0,"climbout":3950.0,"hole":70150.0,"roadout":20175.0,"altar":46110.0,"sp_door":60150.0,"kdoor":52120.0,"roof_out":8420.0}
func doors(w: World) -> void:
	for i in w.inters:
		if DOOR.has(i.id) and absf(i.p.x-w.pl.position.x) < 1300.0 and absf(i.p.y-w.pl.position.y) < 900.0:
			var x: float = DOOR[i.id]
			if i.id == "cellar" and not G.flag("race"):      # the first time the way down goes over the mill race
				x = World.CP.mill.x
			w.rooms.keep_up(w.zone_at(x))
			soon(x)
	w.rooms.look()
func limit() -> int:
	return int(float(Q.v("mem"))*squeeze)*1048576
## What the graphics chip really holds, everybody's pictures and every surface that is drawn into, as the renderer counts it; not only ours
static func real() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
func others() -> int:
	return maxi(0,real()-have)
var squeeze := 1.0                   # less than 1 when the phone runs out of memory, whoever uses it
var low := 0.0                       # share of the phone's memory that is still free
var meter := 0.0
func weigh() -> void:
	var m := OS.get_memory_info()
	var all := float(m.get("physical",-1))
	var free := float(m.get("available",-1))
	low = free/all if all > 0.0 and free >= 0.0 else 1.0
	var to := 1.0
	if low < .07 or all > 0.0 and free >= 0.0 and free < 220.0*1048576.0:
		to = .45
	elif low < .12:
		to = .7
	# what others hold beyond half of the budget and the surfaces of a normal game is taken from ours
	var mem := float(Q.v("mem"))*1048576.0
	to = minf(to,clampf(1.0-(others()-mem*.5-160.0*1048576.0)/mem,.4,1.0))
	squeeze = minf(to,lerpf(squeeze,to,.1)) if to > squeeze else to
func _notification(w: int) -> void:
	if w == NOTIFICATION_OS_MEMORY_WARNING:
		squeeze = .4
		look()
func waiting() -> int:
	var s := 0
	for q in line:
		s += q.full >> (2*q.goal)
	return s
## the pictures of something that is put up piece by piece (Set3): asked for all together, back when every one of them is here or has a stand-in.
## Pictures that could not be read come back as null: whoever asked decides what to show instead
func fetch(L: Array, pr := 5.0) -> Array:
	var Z: Array = []
	for n in L:
		var q := pic(n) if n != "" else null
		if q:
			kept[q] = true
			ask(q,pr)
		Z.append(q)
	while Z.any(func(q): return q != null and q.cut < 0):
		await get_tree().process_frame
	var o := []
	for i in L.size():
		if Z[i] != null:
			o.append(Z[i].t if Z[i].sub == "" else null)
		else:            # imported in a way that cannot be taken apart
			if compact_entry(L[i]) != null:
				# Never silently bypass compact logical-size validation for Set3.
				push_error("compact atlas coordinate recovery: "+L[i])
				o.append(null)
			else:
				o.append(load(L[i]) if L[i] != "" and ResourceLoader.exists(L[i]) else null)
	return o
## 0..1: how much of what must be there is there
func share() -> float:
	var a := 0
	var b := 0
	for q in need:
		var s: int = q.full >> (2*cut_of(q))
		b += s
		if here(q):
			a += s
	for q in open_:          # waiting, being read, or about to be tried again
		if not need.has(q) and q.pr >= 4.0 and not here(q):
			b += q.full >> (2*q.goal)
	return float(a)/b if b > 0 else 1.0
func share_of(L: Dictionary) -> float:
	var a := 0
	var b := 0
	for q in L:
		var s: int = q.full >> (2*cut_of(q))
		b += s
		if here(q):
			a += s
	return float(a)/b if b > 0 else 1.0
func ready_now() -> bool:
	return share() >= .9999
# ------------------------------------------------------------------ work
## How much may be sent to the graphics chip in one frame. Time is the limit: a part of the frame the player has asked for; the megabytes
## follow from how fast this chip has taken the last ones
var up_ms := .35                     # milliseconds for a megabyte, measured
var sent := 0.0                      # megabytes, all together
var sent_ms := 0.0
var spike := 0.0                     # the longest a single picture has held up a frame of the game
var spike_n := ""
func room_ms() -> float:
	return 14.0 if wide else 1000.0/float(G.main.cool.fps())*.12
func room_mb() -> float:
	return clampf(room_ms()/maxf(up_ms,.01),1.0,TransitionBudget.upload_cap_mb(FramePacing.mobile_policy(),wide,low,squeeze))
func calm() -> bool:
	## nobody would notice a longer frame now
	var m = G.main
	return wide or m == null or m.paused or m.busy or m.world == null or m.world.pl == null or absf(m.world.pl.velocity.x) < 8.0 and m.world.fight == null
func work(q: Pic, cut: int) -> void:
	var t := Time.get_ticks_usec()
	var a := read(q,cut)
	mx.lock()
	done_.append([q,a[0],cut,a[1],(Time.get_ticks_usec()-t)/1000.0])
	mx.unlock()
var disk := 60.0                     # megabytes a second that come out of the storage, measured
func _process(dt: float) -> void:
	# Observe current pressure before selecting the upload/worker budget (including the very first frame).
	meter -= dt
	if meter <= 0.0:
		meter = 3.0
		weigh()
	var room := room_mb()
	var i := 0
	var mobile := FramePacing.mobile_policy()
	var batch_start := Time.get_ticks_usec() if mobile and not wide else 0
	var batch_reads := reads
	while room > 0.0:
		if mobile and FramePacing.new_policy_enabled() and not wide and FramePacing.upload_yield(true,false,reads-batch_reads,Time.get_ticks_usec()-batch_start,room_ms()):
			upload_budget_yields += 1
			break
		mx.lock()
		var z = done_[i] if done_.size() > i else null
		mx.unlock()
		if z == null:
			break
		var q: Pic = z[0]
		var mb: float = z[1].get_data_size()/1048576.0 if z[1] != null else 0.0
		if mb > room_mb() and room < room_mb():      # a large one goes alone
			break
		var cap := room_mb()
		var age_ms := Time.get_ticks_msec()-q.asked
		var resident_upgrade: bool = z[1] != null and q.cut >= 0 and int(z[2]) < q.cut
		var defer_upload := q.heavy and mb > cap and not calm() and age_ms < 6000
		if not defer_upload and FramePacing.mobile_policy() and resident_upgrade:
			defer_upload = TransitionBudget.defer_resident_upgrade(true,wide,true,mb,cap,calm(),age_ms)
		if defer_upload:
			i += 1                                    # its small copy is here; the frame for the large one can wait until she stands still
			continue
		mx.lock()
		done_.remove_at(i)
		mx.unlock()
		flying -= 1
		WorkerThreadPool.wait_for_task_completion(jobs[q])
		jobs.erase(q)
		pending_read_bytes = maxi(0,pending_read_bytes-int(pending_reads.get(q,0)))
		pending_reads.erase(q)
		q.st = 0
		var pr := q.pr
		q.pr = 0.0
		if z[1] == null:
			if q.void_:
				q.void_ = false
				open_.erase(q)
			else:
				q.pr = pr
				fail(q,z[3],z[2])
			continue
		if mb > .5 and z[4] > .5:
			disk = lerpf(disk,mb/(z[4]/1000.0),.1)
		if q.void_:
			q.void_ = false
			open_.erase(q)
		elif z[2] == cut_of(q):
			q.heavy = false
			put(q,z[1],z[2])
			room -= mb
		elif q.heavy and z[2] > cut_of(q) and q.cut < 0:
			put(q,z[1],z[2])       # the small copy, and at once the way for the large one
			room -= mb
			ask(q,2.0)
		else:
			ask(q,pr)
	if mobile and not wide and reads > batch_reads:
		max_batch_upload_ms = maxf(max_batch_upload_ms,(Time.get_ticks_usec()-batch_start)/1000.0)
	var now := Time.get_ticks_msec()
	var most := TransitionBudget.worker_limit(mobile,wide,low,squeeze)
	if not line.is_empty() and flying < most:
		line.sort_custom(func(a,b): return a.pr > b.pr)
		var k := 0
		while flying < most and k < line.size():
			var q: Pic = line[k]
			if q.again > now:
				k += 1
				continue
			line.remove_at(k)
			q.goal = cut_of(q)
			if q.cut == q.goal:
				q.st = 0
				open_.erase(q)
				continue
			# something very large is asked for in the middle of the game: a copy four times smaller first
			var c := q.goal
			if not wide and q.cut < 0 and (q.full >> (2*c))/1048576.0 > room_mb()*2.0 and q.mips > c+3:
				q.heavy = true
				c += 2
			# Count whole source bytes even when reading only a smaller mip; never queue many large reads behind a curtain.
			if not TransitionBudget.can_queue(mobile,flying,pending_read_bytes,q.full,low,squeeze):
				line.insert(k,q)
				break
			q.st = 2
			flying += 1
			pending_reads[q] = q.full
			pending_read_bytes += q.full
			jobs[q] = WorkerThreadPool.add_task(work.bind(q,c),wide)
	if not wide and line.is_empty() and flying == 0:
		sing()
	tick -= dt
	if tick < 0:
		tick = .5
		look()
func look() -> void:
	var now := Time.get_ticks_msec()
	var mobile := FramePacing.mobile_policy()
	var dropped := 0
	var eviction_start := Time.get_ticks_usec() if mobile and not wide else 0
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
				if mobile and FramePacing.new_policy_enabled() and (extra.has(q) or kept.has(q)):
					continue # do not retract art already requested for a door/room
				if mobile and FramePacing.new_policy_enabled() and not wide and FramePacing.eviction_yield(true,false,dropped,Time.get_ticks_usec()-eviction_start,low,squeeze,have,limit()):
					eviction_budget_yields += 1
					break
				drop(q)
				dropped += 1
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
		if q and q.cut >= 0 and q.st == 0 and q.bytes > 60000 and not need.has(q) and not extra.has(q) and not kept.has(q) and not held.has(q) and now-q.used > 4000:
			L.append(q)
	L.sort_custom(func(a,b): return a.used < b.used)
	for q in L:
		if have <= limit():
			return
		if mobile and FramePacing.new_policy_enabled() and not wide and FramePacing.eviction_yield(true,false,dropped,Time.get_ticks_usec()-eviction_start,low,squeeze,have,limit()):
			eviction_budget_yields += 1
			return
		drop(q)
		dropped += 1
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
	var L := late_ms.duplicate()
	L.sort()
	var report_ := "stream %d of %d MB (peak %d), graphics chip %d MB in all, %d pictures, %d reads, %d given back; in time %d, late %d (middle %d ms); storage %.0f MB/s, %.2f ms for a MB, longest single one %.1f ms %s; trouble %s" % [have/1048576,limit()/1048576,peak/1048576,real()/1048576,P.values().filter(func(q): return q and q.cut >= 0).size(),reads,gone,hits,misses,L[L.size()/2] if not L.is_empty() else 0,disk,up_ms,spike,spike_n,trouble]
	if FramePacing.mobile_policy():
		report_ += "; mobile pacing: upload yields %d, eviction yields %d, max upload batch %.2f ms" % [upload_budget_yields,eviction_budget_yields,max_batch_upload_ms]
	return report_
