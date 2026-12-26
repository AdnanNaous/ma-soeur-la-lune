class_name Gauge extends Node
## Measuring on a real phone, without a computer. Hidden: tap the title on the Credits page seven times, or put "measure":true into the
## settings. From then on every session writes user://measure.txt: cold start, the time of every way between two places, median, 95 and 99 of
## a hundred pictures, memory, heat and battery where the phone tells, one line a minute. "Copy the numbers" puts the text on the clipboard.
## "Walk by itself" goes through all places on a borrowed game that is never saved, so two phones do exactly the same.
## Costs next to nothing: one clock and one counter a frame. Nothing leaves the phone by itself.
const FILE := "user://measure.txt"
const OLD := "user://measure_before.txt"
const OPEN := "user://measure.open"      # lies there while a session runs: if it is still there at the next start, nobody said goodbye
const BIN := .25                          # ms
const BINS := 1200
static var I: Gauge = null
var m: Node
var head: Array = []
var ways: Array = []                      # [from, to, ms in the dark, ms waited for pictures]
var mins: Array = []                      # finished minutes, as text
var all := PackedInt32Array()
var cur := PackedInt32Array()
var place := {}                           # zone -> PackedInt32Array
var last := 0
var t_play := 0.0                         # seconds of play measured
var t_min := 0.0
var worst := 0.0
var worst_at := ""
var wmin := 0.0
var late := 0
var lmin := 0
var n_all := 0
var n_min := 0
var hitch := 0                            # pictures that took longer than 50 ms
var peak_tex := 0.0
var peak_ram := 0.0
var hot := 0
var covered := false
var cov_t := 0
var cov_from := ""
var title_ms := 0
var play_ms := 0
var go_t := 0
var falls := 0                            # times she fell or died and was put back
var end := "still running"
var walking := false
var said := ""
static func want() -> bool:
	return G.cfg.get("measure",false) == true or "--measure" in OS.get_cmdline_user_args()
static func begin(mm: Node) -> void:
	if I != null or not want():
		return
	I = Gauge.new()
	I.m = mm
	mm.add_child(I)
func _init() -> void:
	name = "Gauge"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	all.resize(BINS)
	cur.resize(BINS)
func _ready() -> void:
	if FileAccess.file_exists(FILE):
		DirAccess.copy_absolute(FILE,OLD)
	if FileAccess.file_exists(OPEN):
		said = "the session before ended without a goodbye (closed by the phone, or a crash) "+FileAccess.get_file_as_string(OPEN).strip_edges()
	var mem: Dictionary = OS.get_memory_info()
	var win := DisplayServer.window_get_size()
	var sa := DisplayServer.get_display_safe_area()
	for a in OS.get_cmdline_user_args():      # source/test/mobile.sh
		if a.begins_with("--walk="):
			alone(float(a.substr(7)))
	head = ["Ma Soeur, la Lune: measurements, version %s" % ProjectSettings.get_setting("application/config/version",""),
		"device   %s, %s %s, %d cores, %.1f GB" % [OS.get_model_name(),OS.get_name(),OS.get_version(),OS.get_processor_count(),float(mem.get("physical",0))/1073741824.0],
		"graphics %s, %s" % [RenderingServer.get_video_adapter_name(),RenderingServer.get_video_adapter_api_version()],
		"screen   %d x %d, %.0f Hz, free of the camera %s" % [win.x,win.y,DisplayServer.screen_get_refresh_rate(),sa],
		"date     %s" % Time.get_datetime_string_from_system(false,true)]
func zone() -> String:
	var w = m.world
	return w.zone if w != null and is_instance_valid(w) and w.pl != null else "title"
func dark() -> bool:
	## nothing of the game can be seen
	if m.lscreen != null and is_instance_valid(m.lscreen) and not m.lscreen.is_queued_for_deletion() and not m.lscreen.out_:
		return true
	if m.loader != null and m.loader.live and not m.loader.going:
		return true
	var t = m.ink.material.get_shader_parameter("t") if m.ink.visible else 0.0
	return m.blkv > .97 or (t != null and float(t) > .97)
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now-last)/1000.0
	var first := last == 0
	last = now
	if title_ms == 0 and m.tscreen != null and is_instance_valid(m.tscreen):
		title_ms = Time.get_ticks_msec()
		write()
	if m.away or first:
		covered = false
		return
	# from the tap on Continue to the first picture of the game
	if go_t == 0 and title_ms > 0 and (m.tscreen == null or not is_instance_valid(m.tscreen) or m.tscreen.gone):
		go_t = Time.get_ticks_msec()
	# the ways between two places
	var d := dark()
	if d and not covered:
		cov_t = Time.get_ticks_msec()
		cov_from = zone()
	elif covered and not d and m.playing:
		if play_ms == 0:
			play_ms = maxi(1,Time.get_ticks_msec()-go_t)
		elif cov_from == zone():
			falls += 1
		else:
			ways.append([cov_from,zone(),Time.get_ticks_msec()-cov_t,int(m.waited)])
	covered = d
	if d or not m.playing or m.paused or m.world == null:
		return
	# one picture
	var b := clampi(int(ms/BIN),0,BINS-1)
	all[b] += 1
	cur[b] += 1
	var z := zone()
	if not place.has(z):
		var a := PackedInt32Array()
		a.resize(BINS)
		place[z] = a
	place[z][b] += 1
	n_all += 1
	n_min += 1
	if ms > 1500.0/float(G.cfg.get("fps",60)):
		late += 1
		lmin += 1
	if ms > 50.0:
		hitch += 1
	wmin = maxf(wmin,ms)
	if ms > worst:
		worst = ms
		worst_at = "%s x %d" % [z,int(m.world.pl.position.x)]
	t_play += ms*.001
	t_min += ms*.001
	if t_min >= 60.0:
		minute()
# ------------------------------------------------------------------ numbers
static func at(h: PackedInt32Array, p: float) -> float:
	## the time that p of a hundred pictures did not need longer than
	var n := 0
	for q in h:
		n += q
	if n == 0:
		return 0.0
	var k := int(ceil(n*p*.01))
	var s := 0
	for i in h.size():
		s += h[i]
		if s >= k:
			return (i+.5)*BIN
	return h.size()*BIN
static func ram() -> Vector2:
	## what the phone has given to the game, now and at most, in MB (Linux and Android tell a program about itself)
	var o := Vector2(OS.get_static_memory_usage(),OS.get_static_memory_peak_usage())/1048576.0
	var f := FileAccess.open("/proc/self/status",FileAccess.READ)
	if f:
		for l in f.get_as_text().split("\n"):
			if l.begins_with("VmRSS:"):
				o.x = float(l.substr(6).strip_edges().get_slice(" ",0))/1024.0
			elif l.begins_with("VmHWM:"):
				o.y = float(l.substr(6).strip_edges().get_slice(" ",0))/1024.0
	return o
static func heat() -> Dictionary:
	## Android's own word for it: 0 cool, 1 light, 2 moderate, 3 severe, 4 critical, 5 emergency, 6 shutdown; -1 where nobody tells.
	## headroom: 1.0 is where the phone begins to slow down
	var o := {"state":-1,"headroom":-1.0,"battery":-1}
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return o
	var act = Engine.get_singleton("AndroidRuntime").getActivity()
	if act == null:
		return o
	var android := int(OS.get_version())      # 10 tells its heat, 11 how much room is left
	var pm = act.getSystemService("power")
	if pm != null and android >= 10:
		var s = pm.getCurrentThermalStatus()
		o.state = int(s) if G.num(s) else -1
	if pm != null and android >= 11:
		var h = pm.getThermalHeadroom(10)
		o.headroom = float(h) if G.num(h) and not is_nan(float(h)) else -1.0
	var bm = act.getSystemService("batterymanager")
	if bm != null:
		var b = bm.getIntProperty(4)
		o.battery = int(b) if G.num(b) else -1
	return o
static func warm() -> Dictionary:
	## a phone that answers something unheard of must not stop the measuring
	var h = heat()
	return h if h is Dictionary and h.size() == 3 else {"state":-1,"headroom":-1.0,"battery":-1}
const WARM := ["cool","light","moderate","severe","critical","emergency","shutdown"]
func minute() -> void:
	var r := ram()
	var tx := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0
	peak_tex = maxf(peak_tex,tx)
	peak_ram = maxf(peak_ram,r.y)
	var h := warm()
	hot = maxi(hot,int(h.state))
	mins.append("%4d  %-8s %5.1f  %5.1f %5.1f %5.1f %6.1f  %5.1f%%  %5d %5d  %-9s %5s %4s" % [mins.size()+1,zone(),n_min/maxf(.001,t_min),at(cur,50),at(cur,95),at(cur,99),wmin,100.0*lmin/maxi(1,n_min),int(r.x),int(tx),WARM[h.state] if h.state >= 0 else "-","%.2f" % h.headroom if h.headroom >= 0.0 else "-","%d%%" % h.battery if h.battery >= 0 else "-"])
	cur.fill(0)
	t_min = 0.0
	wmin = 0.0
	lmin = 0
	n_min = 0
	write()
func text() -> String:
	var L := head.duplicate()
	L.append("picture  %s, %d a second%s" % [Q.NAMES[clampi(int(G.cfg.quality),0,Q.NAMES.size()-1)],int(G.cfg.get("fps",60)),", chosen by the game" if G.cfg.auto else ", chosen by hand"])
	if said != "":
		L.append("note     "+said)
	L.append("")
	L.append("start    title after %.1f s, game after %.1f s more" % [title_ms/1000.0,play_ms/1000.0] if play_ms > 0 else "start    title after %.1f s" % (title_ms/1000.0))
	L.append("played   %.1f minutes, %d pictures, %s, %s" % [t_play/60.0,n_all,"by itself" if walking else "by hand",end])
	if n_all > 0:
		var r := ram()
		L.append("pictures %.1f a second   median %.1f ms   p95 %.1f ms   p99 %.1f ms   worst %.0f ms (%s)" % [n_all/maxf(.001,t_play),at(all,50),at(all,95),at(all,99),worst,worst_at])
		L.append("late     %.2f%% of all pictures, %d longer than 50 ms" % [100.0*late/maxi(1,n_all),hitch])
		L.append("memory   at most %d MB, pictures on the graphics chip at most %d MB" % [int(maxf(peak_ram,r.y)),int(maxf(peak_tex,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0))])
		L.append("heat     %s" % (WARM[hot]+" at most" if warm().state >= 0 or hot > 0 else "this device does not tell"))
	if falls > 0:
		L.append("falls    %d" % falls)
	if not ways.is_empty():
		var T := []
		for q in ways:
			T.append(q[2])
		T.sort()
		L.append("ways     %d, median %.1f s, longest %.1f s in the dark" % [T.size(),T[T.size()/2]/1000.0,T[-1]/1000.0])
	if not place.is_empty():
		L.append("")
		L.append("place      pictures  median   p95   p99 (ms)")
		for z in place:
			var n := 0
			for q in place[z]:
				n += q
			L.append("%-9s %9d  %6.1f %5.1f %5.1f" % [z,n,at(place[z],50),at(place[z],95),at(place[z],99)])
	if not mins.is_empty():
		L.append("")
		L.append("min.  place    pic/s  median  p95   p99  worst   late     MB tex-MB  heat      room  batt")
		L.append_array(mins)
	if not ways.is_empty():
		L.append("")
		L.append("way                       dark s  waited s")
		for q in ways.slice(maxi(0,ways.size()-60)):
			L.append("%-24s %6.2f  %6.2f" % ["%s -> %s" % [q[0],q[1]],q[2]/1000.0,q[3]/1000.0])
	return "\n".join(L)+"\n"
func write() -> void:
	var f := FileAccess.open(FILE,FileAccess.WRITE)
	if f:
		f.store_string(text())
		f.close()
	# the same where a file manager and a cable can find it
	if OS.get_name() == "Android":
		var p := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS,false)
		if p != "":
			DirAccess.make_dir_recursive_absolute(p)
			var g := FileAccess.open(p.path_join("measure.txt"),FileAccess.WRITE)
			if g:
				g.store_string(text())
	var o := FileAccess.open(OPEN,FileAccess.WRITE)
	if o:
		o.store_string("after %.1f minutes, in %s" % [t_play/60.0,zone()])
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_EXIT_TREE:
		if m == null:
			return
		if end == "still running" and w != NOTIFICATION_APPLICATION_PAUSED:
			end = "ended by the player"
		write()
		if FileAccess.file_exists(OPEN):      # put away is a goodbye too: what the phone does then is not a crash
			DirAccess.remove_absolute(OPEN)
		if w == NOTIFICATION_EXIT_TREE:
			I = null
	elif w == NOTIFICATION_APPLICATION_RESUMED:
		last = 0
# ------------------------------------------------------------------ the walk without hands
const WALK := [["village",Vector2(900,INF)],["wood",Vector2(4300,INF)],["chapel",Vector2(7300,INF)],["lake",Vector2(9900,INF)],["house",Vector2(27900,-4)],["inn",Vector2(31000,-4)],["mill",Vector2(78200,-4)],["crypt",Vector2(21400,-4)],["under",Vector2(70300,-4)],["cistern",Vector2(34400,-4)],["keep",Vector2(61900,INF)],["castle",Vector2(52600,-4)],["roof",Vector2(56300,-1470)],["black",Vector2(13900,-484)],["spirit",Vector2(46300,-4)],["attic",Vector2(42700,-4)]]
func walk(minutes: float, stay := 11.0) -> void:
	## the same way on every phone: sixteen places, running, jumping, light. The player's own night is not touched
	if walking or m.playing:
		return
	walking = true
	G.lent = true
	G.d = G.fresh()
	G.d.cp = "village"
	G.d["items"] = ["lantern","key","letter","brooch","feather"]
	for f in ["woke","lan","attic","flare","home_in","letter_done","hide_on","hide_done","inn_up","millopen","race","race_in","crypt_in","plate","beam","crack","road_in","weeper","cist_in","cist_gate","cist_twins","wood_in","met_corbeau","bells","spirit_in","keep_done","candles","march","chased","boss_seen","boss","castle_done","tower_lamp","birds","see_light"]:
		G.d.flags[f] = true
	m.start(true)
	while not m.playing or m.busy or m.loader.live:
		await get_tree().process_frame
	var w: World = m.world
	for t in w.trigs:
		t.done = true
	w.gaze.cd = 1e9
	var i := 0
	while walking and t_play < minutes*60.0 and m.world == w and is_instance_valid(w):
		var q: Array = WALK[i%WALK.size()]
		i += 1
		if not m.paused:
			await m.wipe(func():
				w.pl.place(Vector2(q[1].x,q[1].y if q[1].y != INF else w.gy(q[1].x)-4.0)))
		var e := 0.0
		var s := 0
		while walking and e < stay and m.world == w and is_instance_valid(w):
			await get_tree().process_frame
			if m.paused:
				continue
			e += get_process_delta_time()
			w.pl.inv = 9.0
			G.d.hp = 5
			var k := int(e/2.2)
			hold("right",k%2 == 0)
			hold("left",k%2 == 1)
			if int(e/1.4) > s:
				s = int(e/1.4)
				tap("jump" if s%3 != 0 else "strike")
				if s%5 == 4:
					tap("flare")
	for a in ["left","right"]:
		Input.action_release(a)
	end = "the walk is done" if t_play >= minutes*60.0 else "the walk was stopped"
	minute()
	if m.world != null and m.playing:
		await m.to_title()
	G.lent = false
	G.d = G.fresh()
func alone(minutes: float) -> void:
	while m.tscreen == null or not is_instance_valid(m.tscreen):
		await get_tree().process_frame
	await walk(minutes,6.0)
	print("GAUGE\n"+text())
	get_tree().quit()
func hold(a: String, on: bool) -> void:
	if on != Input.is_action_pressed(a):
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
func tap(a: String) -> void:
	Input.action_press(a)
	get_tree().create_timer(.12).timeout.connect(func(): Input.action_release(a))
# ------------------------------------------------------------------ the hidden page (Menu, Credits)
class Knock extends Control:
	## seven taps on the name of the game
	signal seven
	var n := 0
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
	func _process(d: float) -> void:
		t -= d
		if t < 0.0:
			n = 0
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			n += 1
			t = 1.2
			if n >= 7:
				n = 0
				seven.emit()
static func page(q: Menu, w: float, y0: float, y: float) -> float:
	## what the Credits page shows: nothing, until somebody knocked. y0 is where the name stands, y where there is room. Returns the new y
	var k := Knock.new()
	q.put(k,Vector2(0,y0),Vector2(w,90))
	k.seven.connect(func():
		G.cfg["measure"] = not want()
		G.save_cfg()
		if G.cfg.measure:
			begin(G.main)
		elif I != null:
			I.queue_free()
		Snd.play("ui_skill",-4)
		q.show_tab(q.tab))
	if not want():
		return y
	var t := "Measuring. Play as you like: every minute the game writes down how fast it is, how warm the phone gets and how long the ways take. Nothing is sent anywhere."
	q.put(UI.para(t,UI.fb,UI.z(32),Color(.74,.79,.92)),Vector2(0,y),Vector2(w,60))
	y += UI.fb.get_multiline_string_size(t,0,w,UI.z(32)).y+20.0
	var c := Menu.Word.new("Copy the numbers",44)
	q.put(c,Vector2(0,y),Vector2(w,96))
	c.tapped.connect(func():
		if I != null:
			I.write()
			DisplayServer.clipboard_set(I.text())
			c.text = "Copied. Paste it into a message")
	y += 100.0
	if q.title:
		for z in [["Walk by itself, 4 minutes",4.0],["Walk by itself, 30 minutes",30.0]]:
			var b := Menu.Word.new(z[0],44)
			q.put(b,Vector2(0,y),Vector2(w,96))
			b.tapped.connect(func():
				begin(G.main)
				I.walk(z[1]))
			y += 100.0
	return y
