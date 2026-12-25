class_name Beat extends Node
## The clock of the Keeper's music (source/art/music3.py). It says where the song really is in the player's ear: what the
## speaker has played, not what the mixer has prepared. Everything he does lands on it, and every tap is measured against it.
## Times are seconds of the song, counted on over the end of the loop, so they only ever grow.
const SONG := {"keeper1":{"bpm":72.0,"beats":96},"keeper2":{"bpm":90.0,"beats":144},"keeper3":{"bpm":108.0,"beats":144}}
const PERFECT := .070        # windows in seconds to either side, wide enough for a phone
const GOOD := .140
const WEAK := .230           # touched, but the song does not ring
const BAR := 3               # it is a lullaby
signal tick(n)               # one beat has begun
var song := ""
var spb := .8333             # seconds in a beat
var L := 80.0                # length of the loop
var pos := 0.0
var trust := true            # false when nobody listens (tests without sound): then the clock runs by itself
var lat := 0.0
var lt := 0.0
var bn := -1
func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
func _ready() -> void:
	trust = DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"
func play(n: String, fade := .4, bar := 0) -> void:
	## starts the song (or stays with it when it is already playing) and follows it
	var q: Dictionary = SONG[n]
	var fresh := Snd.cur != n or not Snd.mus[Snd.mi].playing
	if fresh:
		Snd.cur = ""
		Snd.music(n,fade)
		if bar > 0:
			Snd.mus[Snd.mi].seek(bar*BAR*60.0/float(q.bpm))
	if fresh or song != n:
		song = n
		spb = 60.0/float(q.bpm)
		L = spb*int(q.beats)
		pos = bar*BAR*spb
		bn = int(floor(pos/spb+.001))-1
func heard() -> float:
	## where the needle is, or -1
	var p: AudioStreamPlayer = Snd.mus[Snd.mi]
	if not trust or Snd.cur != song or not p.playing:
		return -1.0
	return p.get_playback_position()+AudioServer.get_time_since_last_mix()-lat
func _process(dt: float) -> void:
	if song == "":
		return
	var rd := dt/maxf(.001,Engine.time_scale)
	pos += rd
	lt -= rd
	if lt <= 0:
		lt = 1.0
		lat = clampf(AudioServer.get_output_latency(),0.0,.35)
	var h := heard()
	if h >= 0.0:
		var e := wrapf(h-fposmod(pos,L),-L*.5,L*.5)
		# small errors are pulled in without a jump, a real gap (a call, a stutter) is closed at once
		pos += e if absf(e) > .10 else e*minf(1.0,rd*3.0)
	var b := int(floor(pos/spb))
	if b != bn:
		bn = b
		tick.emit(b)
func now() -> float:
	## the moment a finger meant: the player's own delay (settings, "tap_ms") is taken off
	return pos-float(G.cfg.get("tap_ms",0))*.001
func next(ahead := 0.0, grid := 1.0) -> float:
	## the first beat (grid 1), half beat (.5) or bar (3) that is at least so many seconds away
	var g := spb*grid
	return ceilf((pos+ahead)/g-.0001)*g
func pulse() -> float:
	## 1 on the beat, falling to 0 before the next
	return pow(1.0-fposmod(pos/spb,1.0),2.0)
static func quality(d: float, ease := 1.0) -> int:
	## d: seconds away from the beat. 3 perfect, 2 good, 1 weak, 0 not this one
	d = absf(d)/maxf(.1,ease)
	return 3 if d <= PERFECT else (2 if d <= GOOD else (1 if d <= WEAK else 0))
func until(x: float) -> void:
	## waits for a moment of the song, in real time
	while is_inside_tree() and pos < x:
		await get_tree().process_frame
