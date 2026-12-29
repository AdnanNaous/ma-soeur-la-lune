extends Node
## Source-only integration check of real Strophe gesture sequencing.
## Suppress actual Snd/FX callbacks; no rendered world or device validation.
class SilentStrophe extends Strophe:
	func settle(n: Dictionary, q: int) -> void:
		n.q = q
		n.on = false
class SilentQTE extends QTE:
	var strikes := 0
	func hit() -> void:
		strikes += 1
var checks := 0
var errors: Array[String] = []
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors.append(label)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var beat := Beat.new()
	beat.pos = 0.0
	var st := SilentStrophe.new()
	st.size = Vector2(1920,1080)
	var notes := Strophe.read("0R 1L 2Rh1 4L^")
	st.start(null,beat,notes,0.0,{"swipe_mode":true,"teach":true})
	check(st.swipe_mode and st.N[0].k == "swipe" and st.N[2].k == "swipe","phone replaces taps and holds")
	check(st.pending_swipe().d == "<","first arrow")
	beat.pos = 60.0
	check(st.swipe_ready(st.pending_swipe()),"prompt still ready after a long delay")
	st.drag(Vector2.ZERO,Vector2.LEFT*120.0,8)
	check(st.N[0].q < 0,"unowned drag ignored")
	st.touch(Vector2.ZERO,true,1)
	st.drag(Vector2.ZERO,Vector2.RIGHT*120.0,1)
	check(st.N[0].q < 0,"wrong direction keeps first prompt")
	st.touch(Vector2.ZERO,false,1)
	st.touch(Vector2.ZERO,true,2)
	st.drag(Vector2.ZERO,Vector2.LEFT*35.0,2)
	check(st.N[0].q < 0,"partial gesture does not complete")
	st.drag(Vector2.ZERO,Vector2.LEFT*35.0,9)
	check(st.N[0].q < 0,"wrong finger ignored")
	st.drag(Vector2.ZERO,Vector2.LEFT*35.0,2)
	check(st.N[0].q == 3 and st.pending_swipe().d == ">","correct swipe advances one arrow")
	beat.pos += 3.0
	st.drag(Vector2.ZERO,Vector2.RIGHT*120.0,2)
	check(st.N[1].q < 0,"held finger cannot consume next prompt")
	st.reset_swipe()
	st.touch(Vector2.ZERO,true,3)
	st.drag(Vector2.ZERO,Vector2.RIGHT*120.0,3)
	check(st.N[1].q == 3,"reset permits next fresh gesture")
	st.touch(Vector2.ZERO,false,3)
	beat.pos += 3.0
	st.key(true,"v")
	check(st.N[2].q < 0,"wrong keyboard direction ignored")
	st.key(true,"^")
	check(st.N[2].q == 3,"matching keyboard direction accepted")
	beat.pos += 300.0
	st.key(true,"^")
	check(st.N[3].q == 3 and st.pending_swipe().is_empty(),"late final arrow succeeds")
	st.open(Vector2.ZERO,"hold","<")
	check(st.fin.k=="swipe" and st.fin.d=="<","finisher is directional")
	beat.pos += 300.0
	st.key(true,"<")
	check(st.fin.q==3,"finisher can wait without precise beat")
	st.start(null,beat,Strophe.read("0R 1Lh1 2R^"),beat.pos,{"swipe_mode":false,"teach":true})
	check(not st.swipe_mode and st.N[0].k=="tap" and st.N[1].k=="hold" and st.N[2].k=="swipe","desktop rhythm unchanged")
	check(st.N[0].has("wait"),"desktop tutorial unchanged")
	var short := SilentQTE.new()
	short.st = Strophe.new()
	short.live = true
	short.swipe_mode = true
	short.kind = "swipe"
	short.dir = "up"
	short.drag(Vector2.ZERO,Vector2.UP*120.0,2)
	check(short.strikes == 0,"generic QTE ignores orphaned drag")
	short.touch(Vector2.ZERO,true,1)
	short.drag(Vector2.ZERO,Vector2.DOWN*120.0,1)
	check(short.strikes == 0,"generic QTE wrong direction harmless")
	short.touch(Vector2.ZERO,false,1)
	short.touch(Vector2.ZERO,true,2)
	short.drag(Vector2.ZERO,Vector2.UP*70.0,2)
	check(short.strikes == 1,"generic QTE correct direction accepted")
	short.drag(Vector2.ZERO,Vector2.UP*120.0,2)
	check(short.strikes == 1,"generic QTE one swipe per finger")
	short.reset_swipe()
	short.touch(Vector2.ZERO,true,3)
	short.drag(Vector2.ZERO,Vector2.UP*70.0,3)
	check(short.strikes == 2,"generic QTE fresh gesture after focus reset")
	short.st.free()
	short.free()
	st.free()
	beat.free()
	for e in errors:
		printerr(e)
	print("MOBILE_SWIPE_CHECKS=%d FAILURES=%d" % [checks,errors.size()])
	get_tree().quit(0 if errors.is_empty() else 1)
