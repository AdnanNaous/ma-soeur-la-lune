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
var music_names := ["",""]
var music_loops := [false,false]
var regional_track := ""
var region_rest := -1.0
var ai := 0
var danger_t := 0.0
var duck := 0.0
var tw := {}
var ear: AudioListener3D
var pool3: Array[AudioStreamPlayer3D] = []
var bed: AudioStreamPlayer
var cur_bed := ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# World: sounds with a place. Far: the same, behind a wall of air. Both end in SFX, which holds the echo of the room
	for n in ["Music","SFX","Amb","World","Far"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count-1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master" if not n in ["World","Far"] else "SFX")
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
	var dl := AudioEffectDelay.new()        # the first answer of the walls, a little later in the other ear
	dl.dry = 1.0
	dl.tap1_active = true
	dl.tap1_pan = -.75
	dl.tap2_active = true
	dl.tap2_pan = .75
	dl.feedback_active = false
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), dl)
	var fl := AudioEffectLowPassFilter.new()
	fl.cutoff_hz = 1500
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Far"), fl)
	var wd := AudioEffectStereoEnhance.new()  # the air is wider than the head
	wd.pan_pullout = 1.35
	wd.surround = .22
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Amb"), wd)
	var co := AudioEffectCompressor.new()     # the music makes room for a blow
	co.threshold = -24.0
	co.ratio = 3.0
	co.attack_us = 900.0
	co.release_ms = 320.0
	co.sidechain = "SFX"
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), co)
	ear = AudioListener3D.new()
	add_child(ear)
	ear.make_current()
	for i in 20:
		var q := AudioStreamPlayer3D.new()
		q.bus = "World"
		q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		q.panning_strength = 1.0
		q.max_db = 6.0
		q.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(q)
		pool3.append(q)
	bed = AudioStreamPlayer.new()
	bed.bus = "Amb"
	bed.volume_db = -60
	add_child(bed)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		mus.append(p)
		p.finished.connect(_music_finished.bind(i))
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
func put(p: AudioStreamPlayer3D) -> void:
	## where it is, seen from the lens: left and right, up and down, and a little in front. Headphones and surround both use this
	var r: Vector2 = (p.get_meta("w") as Vector2)-(FX.cam as Vector2)
	var dist := absf(r.x)
	p.position = Vector3(r.x/120.0,-r.y/170.0,-2.6-float(p.get_meta("z")))
	p.volume_db = float(p.get_meta("v"))-clampf((dist-300)/75.0,0,24)-clampf((absf(r.y)-420.0)/90.0,0,14)
	p.bus = "Far" if dist > 1000.0 or absf(r.y) > 900.0 else "World"
func at(n: String, pos: Vector2, vol := 0.0, pitch := 1.0, z := 0.0) -> void:
	## z > 0: in the depth of the picture, z < 0: behind the player's back
	if not pos.is_finite() or not is_finite(vol) or not FX.cam.is_finite():
		push_error("a sound without a place: %s at %s, %s dB, lens %s" % [n,pos,vol,FX.cam])
		return
	if absf(pos.x-FX.cam.x) > 1900:
		return
	var s := st(n)
	if s == null:
		return
	var best: AudioStreamPlayer3D = null
	var far := -1.0
	for p in pool3:
		if not p.playing:
			best = p
			break
		if p.get_playback_position() > far:
			far = p.get_playback_position()
			best = p
	best.stream = s
	best.pitch_scale = maxf(.05,pitch*randf_range(.95,1.05))
	best.set_meta("w",pos)
	best.set_meta("v",vol)
	best.set_meta("z",z*3.0)
	put(best)
	best.play()
func _fade(p: AudioStreamPlayer, db: float, t: float, stop := false) -> void:
	if tw.has(p) and tw[p] and tw[p].is_valid():
		tw[p].kill()
	var w := create_tween()
	tw[p] = w
	w.tween_property(p, "volume_db", db, t).set_trans(Tween.TRANS_SINE)
	if stop:
		w.tween_callback(p.stop)
func _music_fade(p: AudioStreamPlayer, target: float, duration: float, stop := false) -> void:
	if tw.has(p) and tw[p] and tw[p].is_valid():
		tw[p].kill()
	var from := db_to_linear(p.volume_db) if p.playing else 0.0
	var w := create_tween().set_ignore_time_scale(true)
	tw[p] = w
	w.tween_method(func(u: float): p.volume_db = MusicBlend.db(from,target,u),0.0,1.0,maxf(.01,duration))
	if stop:
		w.tween_callback(p.stop)
func music(n: String, t := 2.2) -> void:
	# Story, combat and Beat own immediate score changes and cancel ambience rests.
	regional_track = ""
	region_rest = -1.0
	_set_music(n,t,n != "outro")
func region_music(n: String, t := 3.2) -> void:
	# The Keeper's songs and scripted silence never enter the ambience scheduler.
	if not OS.has_feature("mobile") or not MusicBlend.rests(n):
		music(n,t)
		return
	if regional_track == n:
		return
	regional_track = n
	region_rest = -1.0
	_set_music(n,t,false)
func _set_music(n: String, t: float, looping: bool) -> void:
	if n == "":
		cur = n
		for p in mus:
			if p.playing: _music_fade(p,0,t,true)
		return
	if cur == n and mus[mi].playing and music_names[mi] == n and music_loops[mi] == looping:
		return
	var stream := st(n,looping)
	if stream == null:
		return
	var active := [mus[0].playing,mus[1].playing]
	var gains := [db_to_linear(mus[0].volume_db),db_to_linear(mus[1].volume_db)]
	var slot := MusicBlend.slot(music_names,active,gains,n)
	var p := mus[slot]
	var reuse: bool = p.playing and music_names[slot] == n and music_loops[slot] == looping
	for j in mus.size():
		if j != slot and mus[j].playing: _music_fade(mus[j],0,t,true)
	if not reuse:
		if tw.has(p) and tw[p] and tw[p].is_valid(): tw[p].kill()
		p.stop()
		p.stream = stream
		p.volume_db = -60.0
		p.play()
		music_names[slot] = n
		music_loops[slot] = looping
	mi = slot
	cur = n
	_music_fade(p,1.0,t)
func _music_finished(index: int) -> void:
	if index == mi and regional_track != "" and cur == regional_track and music_names[index] == regional_track:
		region_rest = MusicBlend.REST
func ambience(n: String, t := 2.5) -> void:
	if n == "":
		still(t)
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
## every place answers in its own voice: size, softness of the walls, how much, first echo in ms and dB, second layer
const SPACE := {
	"village":[.42,.70,.07,95.0,-22.0,"bed_village"],"wood":[.60,.85,.09,170.0,-20.0,"bed_wood"],"chapel":[.72,.55,.14,210.0,-18.0,"bed_village"],"lake":[.95,.35,.15,380.0,-15.0,"bed_lake"],"black":[.98,.30,.20,430.0,-14.0,"bed_lake"],
	"crypt":[.86,.45,.30,64.0,-15.0,"bed_crypt"],"cistern":[.95,.30,.36,120.0,-13.0,"bed_crypt"],"under":[.97,.40,.40,190.0,-13.0,"bed_under"],"castle":[.93,.35,.32,110.0,-15.0,"bed_castle"],"keep":[.94,.34,.34,120.0,-14.0,"bed_castle"],"roof":[.60,.80,.08,240.0,-20.0,"bed_wood"],
	"house":[.26,.80,.10,18.0,-19.0,"bed_house"],"inn":[.30,.85,.09,20.0,-20.0,"bed_house"],"attic":[.18,.85,.09,12.0,-19.0,"bed_house"],"spirit":[.05,1.0,.0,10.0,-60.0,""]}
func set_space(z: String) -> void:
	var q: Array = SPACE.get(z,SPACE.village)
	var rv: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0)
	var dl: AudioEffectDelay = AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 1)
	var t := create_tween().set_parallel(true)
	t.tween_property(rv,"room_size",q[0],1.4)
	t.tween_property(rv,"damping",q[1],1.4)
	t.tween_property(rv,"wet",q[2],1.4)
	rv.hipass = .06
	rv.spread = 1.0
	rv.predelay_msec = clampf(float(q[3])*.35,8.0,90.0)
	dl.tap1_delay_ms = q[3]
	dl.tap2_delay_ms = float(q[3])*1.37
	t.tween_property(dl,"tap1_level_db",q[4],1.4)
	t.tween_property(dl,"tap2_level_db",float(q[4])-4.0,1.4)
	if q[5] == "":
		still(1.2)
	elif q[5] != cur_bed:
		cur_bed = q[5]
		bed_n += 1
		var my := bed_n
		_fade(bed,-60.0,1.2)
		get_tree().create_timer(1.3).timeout.connect(func():
			if my == bed_n and st(q[5],true) != null:   # still the same place, and still in the game
				bed.stream = st(q[5],true)
				bed.play(randf()*20.0)
				_fade(bed,-5.0,3.0))
var bed_n := 0
func still(t := 1.2) -> void:
	## the second layer of the air goes out, and one that was about to begin never does
	bed_n += 1
	cur_bed = ""
	_fade(bed,-60.0,t,true)
var hushed := 0.0
func hush(db: float) -> void:
	## the music and the wind hold their breath
	hushed = db
var hv := 0.0
var near := 0.0
func threat(v: float) -> void:
	danger_t = maxf(danger_t, v)
func _process(dt: float) -> void:
	if region_rest >= 0.0 and regional_track != "" and not (G.main and G.main.away):
		region_rest -= dt/maxf(.05,Engine.time_scale)
		if region_rest <= 0.0:
			region_rest = -1.0
			_set_music(regional_track,3.2,false)
	for p in pool3:
		if p.playing:
			put(p)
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
