extends Node
## Audio: buses, cross-faded music, ambience, pooled one-shots.
var cache := {}
var pool: Array[AudioStreamPlayer] = []
var mus: Array[AudioStreamPlayer] = []
var amb: Array[AudioStreamPlayer] = []
var danger: AudioStreamPlayer
var heart: AudioStreamPlayer
var cur := ""
var cur_amb := ""
var mi := 0
var ai := 0
var danger_t := 0.0
var duck := 0.0
var tw := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Music","SFX","Amb"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count-1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, lim)
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.85
	rv.damping = 0.6
	rv.wet = 0.0
	rv.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), rv)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20500
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), lp)
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		mus.append(p)
		var a := AudioStreamPlayer.new()
		a.bus = "Amb"
		add_child(a)
		amb.append(a)
	danger = AudioStreamPlayer.new()
	danger.bus = "Music"
	danger.volume_db = -60
	add_child(danger)
	heart = AudioStreamPlayer.new()
	heart.bus = "SFX"
	heart.volume_db = -60
	add_child(heart)
	volumes()
func volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, G.cfg.music*0.8)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(0.0001, G.cfg.sfx)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Amb"), linear_to_db(maxf(0.0001, G.cfg.sfx*0.9)))
const SOFT := {"sting":"dread"}   # no stabs: what used to jump now rises
func st(n: String, loop := false) -> AudioStream:
	n = SOFT.get(n,n)
	if not cache.has(n):
		var p := "res://audio/%s.ogg" % n
		if not ResourceLoader.exists(p):
			push_warning("no audio "+n)
			return null
		var s = load(p)
		cache[n] = s
	if loop and cache[n] is AudioStreamOggVorbis:
		# a looping copy, so one-shots of the same sound still end
		if not cache.has(n+"@loop"):
			var c: AudioStreamOggVorbis = cache[n].duplicate()
			c.loop = true
			cache[n+"@loop"] = c
		return cache[n+"@loop"]
	return cache[n]
func play(n: String, vol := 0.0, pitch := 1.0, vary := 0.05) -> AudioStreamPlayer:
	var s := st(n)
	if s == null:
		return null
	var best: AudioStreamPlayer = null
	var far := -1.0
	for p in pool:
		if not p.playing:
			best = p
			break
		if p.get_playback_position() > far:
			far = p.get_playback_position()
			best = p
	best.stream = s
	best.volume_db = vol
	best.pitch_scale = maxf(0.05, pitch*randf_range(1.0-vary, 1.0+vary))
	best.play()
	return best
func at(n: String, pos: Vector2, vol := 0.0, pitch := 1.0) -> void:
	var c: Vector2 = FX.cam
	var dist := absf(pos.x-c.x)
	if dist > 1900:
		return
	play(n, vol - clampf((dist-300)/75.0, 0, 24), pitch)
func _fade(p: AudioStreamPlayer, db: float, t: float, stop := false) -> void:
	if tw.has(p) and tw[p] and tw[p].is_valid():
		tw[p].kill()
	var w := create_tween()
	tw[p] = w
	w.tween_property(p, "volume_db", db, t).set_trans(Tween.TRANS_SINE)
	if stop:
		w.tween_callback(p.stop)
func music(n: String, t := 2.2) -> void:
	if n == cur:
		return
	cur = n
	_fade(mus[mi], -60, t, true)
	mi = 1-mi
	if n == "":
		return
	var p := mus[mi]
	if tw.has(p) and tw[p] and tw[p].is_valid():
		tw[p].kill()
	p.stream = st(n, n != "outro")
	p.volume_db = -40
	p.play()
	_fade(p, 0, t)
func ambience(n: String, t := 2.5) -> void:
	if n == cur_amb:
		return
	cur_amb = n
	_fade(amb[ai], -60, t, true)
	ai = 1-ai
	if n == "":
		return
	var p := amb[ai]
	if tw.has(p) and tw[p] and tw[p].is_valid():
		tw[p].kill()
	p.stream = st(n, true)
	p.volume_db = -40
	p.play()
	_fade(p, -2, t)
func set_space(crypt: bool) -> void:
	var rv: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0)
	rv.wet = 0.32 if crypt else 0.05
var hushed := 0.0
func hush(db: float) -> void:
	## the music and the wind hold their breath
	hushed = db
var hv := 0.0
var near := 0.0
func threat(v: float) -> void:
	danger_t = maxf(danger_t, v)
func _process(dt: float) -> void:
	if absf(hv-hushed) > .05:
		hv = lerpf(hv,hushed,1.0-exp(-dt/maxf(.05,Engine.time_scale)*(9.0 if hushed < hv else 1.6)))
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, G.cfg.music*0.8))+hv)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Amb"), linear_to_db(maxf(0.0001, G.cfg.sfx*0.9))+hv)
	danger_t = maxf(0, danger_t - dt*0.45)
	var on := clampf(danger_t, 0, 1)
	if on > 0.02 and not danger.playing:
		danger.stream = st("danger", true)
		danger.play()
	var target := linear_to_db(maxf(0.0008, on*0.75))
	danger.volume_db = lerpf(danger.volume_db, target, 1.0-exp(-dt*2.5))
	if on <= 0.0 and danger.volume_db < -55 and danger.playing:
		danger.stop()
	var low := maxf(maxf(near,danger_t) if maxf(near,danger_t) > .22 else 0.0, .7 if G.d.hp <= 1 else 0.0) if (G.main and G.main.playing and not G.main.busy) else 0.0
	heart.pitch_scale = lerpf(heart.pitch_scale,.82+.95*low,1.0-exp(-dt*3.0))
	if low > 0 and not heart.playing:
		heart.stream = st("heartbeat", true)
		heart.play()
	heart.volume_db = lerpf(heart.volume_db, lerpf(-17.0,-1.0,low) if low > 0 else -60.0, 1.0-exp(-dt*2.0))
	if low == 0 and heart.playing and heart.volume_db < -50:
		heart.stop()
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index("Music"), 0)
	lp.cutoff_hz = lerpf(lp.cutoff_hz, 900.0 if duck > 0.5 else 20500.0, 1.0-exp(-dt*4.0))
