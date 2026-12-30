class_name Cool extends Node
## A long evening. When the phone gets hot, or cannot keep its beat, the picture becomes a little easier for a while, one small step at a
## time, and comes back when the phone has rested. What the player has set stays what the player has set: nothing of this is saved, and it
## is off as soon as somebody chooses a level by hand (G.cfg.cool, "Keep it cool" in the settings, switches it on again).
## Only when the game itself has chosen the level (G.cfg.auto) does it learn from a whole evening and begin the next one easier.
##   what it looks at: the time of every frame of real play (middle, 95 of 100, share that came late), and the heat where Android tells it
##   what it does: STEPS below; the number of pictures a second last of all, because half as many that are steady are better than a stumble
## A hundred and twenty pictures a second are only offered after this phone has shown for a few seconds that it can hold them (trial()).
const STEPS := [[1.0,0,1],[.90,0,1],[.80,0,1],[.80,1,1],[.72,1,1],[.72,1,2]]      # sharpness, levels lower, only every n-th picture
const LOOK := 4.0                    # seconds of play in one look
var m: Node
var rung := 0
var F := PackedFloat32Array()        # ms of every frame since the last look
var sampled_ms := 0.0               # running total, not a scan of the window on every frame
var last := 0
var skip := 60                       # frames that do not count: something has just been put up
var slow := 0                        # looks in a row that were too slow
var good := 0.0                      # seconds without any trouble
var rest := 90.0                     # how long it must be good before a step back is tried; longer after every try that failed
var tried := -1.0                    # seconds since the last step back, -1: none is on trial
var on_rung := 0.0                   # seconds on this step
var heat := {"state":-1,"headroom":-1.0}
var heat_t := 0.0
var med := 0.0
var p95 := 0.0
var p99 := 0.0
var late := 0.0
var trial_t := 0.0                   # > 0 while a hundred and twenty are being tried
var trial_done := false
var steady := 0.0                    # seconds at sixty without a stumble
var said := false
# Independent mobile-village safety scale; never changes the chosen quality
# or Q.ease. Manual settings retain their art/puzzle features; only pixel count
# adapts after sustained actual frame lateness, with 30-second recovery.
var village_rung := 0
var village_good := 0.0
func village_scale() -> float:
	return TransitionBudget.village_scale(village_rung) if OS.has_feature("mobile") and not G.cfg.cool and m.world != null else 1.0
func village_guard(sec: float,b: float) -> void:
	var active := FramePacing.adaptive_active(OS.has_feature("mobile"),G.cfg.cool,m.world != null,m.world != null and m.world.zone == "village",village_rung)
	var prior := village_rung
	if active:
		var next := TransitionBudget.village_step(village_rung,village_good,sec,med,p95,late,b)
		village_rung = int(next.rung)
		village_good = float(next.good)
	else:
		village_rung = 0
		village_good = 0.0
	if prior != village_rung:
		print("VILLAGE render scale ",TransitionBudget.village_scale(village_rung)," median ",med," p95 ",p95," p99 ",p99)
		m.resize()
		skip = 40

func _init() -> void:
	name = "Cool"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -900
# ------------------------------------------------------------------ how many pictures a second
func screen() -> float:
	var s := DisplayServer.screen_get_refresh_rate()
	return s if s > 1.0 else 60.0
static func can() -> bool:
	## may a hundred and twenty be offered? On a computer always, on a phone only when it has been measured
	return not OS.has_feature("mobile") or int(G.cfg.get("can120",0)) == 1
func fps() -> int:
	if trial_t > 0.0:
		return 120
	var f := int(G.cfg.fps)
	if f > 60 and not can():
		f = 60
	return maxi(30,f/int(STEPS[rung][2]))
func level() -> int:
	## how many levels lower than the setting, just now
	return int(STEPS[rung][1])
# ------------------------------------------------------------------ looking
func counts() -> bool:
	return m.playing and not m.paused and not m.busy and not m.away and not m.arriving and not m.loader.live and m.world != null and m.world.visible and Engine.time_scale > .9
func record_frame(ms: float) -> void:
	F.append(ms)
	sampled_ms += ms
func reset_samples() -> void:
	F.clear()
	sampled_ms = 0.0
func interrupt_samples() -> void:
	# Pauses, transitions and loading delimit observations; never blend two scenes into one measurement.
	skip = 60
	reset_samples()
	if trial_t > 0.0:
		trial_t = 5.0  # resume a full uninterrupted high-refresh trial
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now-last)/1000.0
	last = now
	if not counts():
		interrupt_samples()
		return
	if skip > 0:
		skip -= 1
		return
	record_frame(ms)
	heat_t -= ms/1000.0
	if heat_t <= 0.0:
		heat_t = 12.0          # Android does not like to be asked more often
		heat = Gauge.warm()
	if trial_t > 0.0:
		trial_t -= ms/1000.0
		if trial_t <= 0.0:
			judge()
		return
	if F.size() >= 20 and sampled_ms >= LOOK*1000.0:
		look(sampled_ms/1000.0)
static func share(L: PackedFloat32Array, p: float) -> float:
	var S := L.duplicate()
	S.sort()
	return S[clampi(int(S.size()*p),0,S.size()-1)] if S.size() > 0 else 0.0
func beat() -> float:
	## how long one picture may take, in ms
	return 1000.0/minf(float(fps()),screen())
func look(sec: float) -> void:
	var measured := FramePacing.percentiles(F)
	med = measured.median
	p95 = measured.p95
	p99 = measured.p99
	var n := 0
	var b := beat()
	for x in F:
		n += 1 if x > b*1.5 else 0
	late = float(n)/F.size()
	reset_samples()
	decide(sec)
func decide(sec: float) -> void:
	var b := beat()
	village_guard(sec,b)
	var tired := late > .12 or med > b*1.15
	var hot: bool = int(heat.state) >= 2 or float(heat.headroom) >= .95
	var fresh: bool = int(heat.state) <= 1 and float(heat.headroom) < .85 and late < .03
	on_rung += sec
	if not tired and not hot and rung == 0 and int(G.cfg.fps) >= 60:
		steady += sec
		if steady > 45.0:
			trial()
	elif tired or hot:
		steady = 0.0
	if not G.cfg.cool:
		# the hand has chosen. Nothing is changed behind its back; only once, when it can hardly be played, a word about it
		if rung > 0:
			step(0)
		slow = slow+1 if med > 45.0 else 0
		if slow >= 4 and not said:
			said = true
			m.hud.hint("The phone cannot keep up with this picture. A lower one is in the settings.","")
		return
	if tried >= 0.0:
		tried += sec
	if tired:
		slow += 1
	else:
		slow = 0
	if slow >= 2 or hot and on_rung > 30.0:
		if rung < STEPS.size()-1:
			if tried >= 0.0 and tried < 60.0:
				rest = minf(rest*2.0,900.0)       # the last step back was too early
			tried = -1.0
			step(rung+1)
		slow = 0
		good = 0.0
	elif fresh:
		good += sec
		if rung > 0 and good > rest:
			good = 0.0
			tried = 0.0
			step(rung-1)
	else:
		good = 0.0
	if G.cfg.auto and rung >= 3 and on_rung > 180.0:
		learn()
var due := false                     # the level itself is changed behind the next curtain, never in the middle of a step
func step(n: int) -> void:
	var was := rung
	rung = n
	on_rung = 0.0
	print("COOL step %d -> %d  middle %.1f ms, p95 %.1f ms, p99 %.1f ms, late %.0f%%, heat %s" % [was,n,med,p95,p99,late*100.0,heat])
	due = int(STEPS[was][1]) != int(STEPS[n][1]) or due
	apply()
func apply() -> void:
	m.cool_k = float(STEPS[rung][0])
	if due and (m.stream.wide or m.paused or m.loader.live or not counts()):
		curtain()
	else:
		m.resize()
	skip = 40
func curtain() -> void:
	## Main says that nobody can see anything now
	if due:
		due = false
		if Q.ease != level():
			Q.ease = level()
			m.level()
func learn() -> void:
	## a whole evening on the lower steps: the game chose too high, and begins easier from now on
	if Q.set_n() > 0:
		G.cfg.quality = Q.set_n()-1
		if int(STEPS[rung][2]) > 1:
			G.cfg.fps = maxi(30,int(G.cfg.fps)/2)
		G.save_cfg()
		print("COOL the level is %s from now on" % Q.NAMES[Q.set_n()])
	rung = 0
	on_rung = 0.0
	good = 0.0
	rest = 90.0
	due = true
	apply()
func fresh_start() -> void:
	## the player has touched the settings: begin again from there
	rung = 0
	slow = 0
	good = 0.0
	on_rung = 0.0
	tried = -1.0
	steady = 0.0
	village_rung = 0
	village_good = 0.0
	var cancel_trial := trial_t > 0.0
	trial_t = 0.0
	reset_samples()
	trial_done = false
	due = false
	m.cool_k = 1.0
	if cancel_trial:
		Q.screen(fps())
		m.pace()
# ------------------------------------------------------------------ a hundred and twenty
func trial() -> void:
	## five seconds in the middle of quiet play. Nobody notices more than that everything runs a little smoother
	# The displayed refresh rate can be 60 precisely because we requested 60.
	# Ask for 120 once, then judge the actually reported refresh and measured frames.
	if trial_done or can() or m.world.fight != null:
		return
	trial_done = true
	trial_t = 5.0
	reset_samples()
	skip = 20
	Q.screen(120)
	m.pace()
static func trial_passed(middle: float, late_share: float, samples: int, display_hz: float, mobile: bool) -> bool:
	return samples >= 120 and middle > 0.0 and middle < 9.3 and late_share < .08 and (not mobile or display_hz >= 100.0)
func judge() -> void:
	trial_t = 0.0
	var measured := FramePacing.percentiles(F)
	med = measured.median
	p95 = measured.p95
	p99 = measured.p99
	var n := 0
	for x in F:
		n += 1 if x > 12.5 else 0
	late = float(n)/maxf(1.0,F.size())
	var samples := F.size()
	var hz := screen()
	reset_samples()
	G.cfg.can120 = 1 if trial_passed(med,late,samples,hz,OS.has_feature("mobile")) else 0
	print("COOL a hundred and twenty: middle %.1f ms, 95 of 100 under %.1f, late %.0f%%, display %.1f Hz, %d frames -> %s" % [med,p95,late*100.0,hz,samples,"offered" if G.cfg.can120 == 1 else "not offered"])
	G.save_cfg()
	Q.screen(fps())
	m.pace()
	skip = 60
