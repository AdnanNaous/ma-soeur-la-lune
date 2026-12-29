class_name Strophe extends Control
## The rhythm moment. Time holds its breath, the Keeper stands over her with all his arms, and every hand he brings down
## lands on a beat of the lullaby. Where it will strike a light gathers: small lights drift in and meet on the beat.
## Touch it then and she throws the hand back, and one note of the song rings. There is no text and no counting:
## the song that comes out is the score.
## Patterns are written like this: "0R 1L 2Rh1 4C< 5L"  beat, place (Left, Right, Centre), then h1 = hold one beat, or < > ^ v = draw that way
signal over(ok)
signal hit(n, q)             # a note was answered: q 3 clean, 2 good, 1 late or early, 0 missed
const PAT := {
	"lake":[["0R 1L 2R 3L","0L 1R 2L 3R 4L"],["0R 1L 2Rh1 4L 5R","0L 1R 2L 3Rh1 5L"],["0R 1L 2R< 3L 4R 5L>","0L 1R 2L> 3R 4Lh1 6R<"]],
	"last":[["0R 1L 1.5R 2L 3R^ 4L 5Rh1","0L 1R 2L 2.5R 3L> 4Rh1 6L"],["0R .5L 1R 2L> 3Rh1 4.5L 5R 6L","0L .5R 1L 2R< 3Lh1 4.5R 5L 5.5R 6C^"],["0R .5L 1R 1.5L 2C^ 3Rh1 3.5L 4.5R 5L> 6R 6.5L 7R","0L .5R 1L 2Rh1 2.5L 3.5R 4L 4.5R 5C^ 6L 6.5R 7L<"]]}
const TUNE := [3,4,2,0,1,2]  # four, five, three, one, two, three
const DIRS := {"<":Vector2(-1,0),">":Vector2(1,0),"^":Vector2(0,-1),"v":Vector2(0,1)}
const ICO := {"<":"left",">":"right","^":"up","v":"down"}
var live := false
var w: World
var beat: Beat
var N: Array = []
var ease := 1.0              # mercy makes the windows wider, nobody is told
var need := .55              # how much of the song has to come out
var far := 1.2               # seconds a light needs to gather
var ts := .15                # how slow the world is
var surge := 0.0             # and how it jumps forward when a hand is thrown back
var a := 0.0
var t := 0.0
var ring_i := 0
var F: Array = []            # flares that fade: place, age, quality
var G_: Array = []           # places where a finger touched nothing
var hold_id := {}            # finger -> note it rests on
var acc := {}                # finger -> way it has gone
var teach := false           # the first light of all waits for her
var fin := {}                # the last blow
var done_ := false
## Phones present one directional command at a time; desktop keeps the authored rhythm.
var swipe_mode := false
var swipe_finger: Variant = null
var swipe_used := false
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	resized.connect(reset_swipe)
func reset_swipe() -> void:
	if swipe_mode:
		acc.clear()
		swipe_finger = null
		swipe_used = false
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		reset_swipe()
static func read(s: String, mirror := false) -> Array:
	var o: Array = []
	for q in s.split(" ",false):
		var i := 0
		while i < q.length() and q[i] in "0123456789.":
			i += 1
		var n := {"b":float(q.substr(0,i)),"s":{"L":-1,"R":1,"C":0}[q[i]],"k":"tap","d":"","l":0.0,"q":-1,"held":-1.0,"on":false}
		var r := q.substr(i+1)
		if r.begins_with("h"):
			n.k = "hold"
			n.l = float(r.substr(1))
		elif r != "":
			n.k = "swipe"
			n.d = r
		if mirror:
			n.s = -int(n.s)
			n.d = {"<":">",">":"<"}.get(n.d,n.d)
		o.append(n)
	return o
func start(wd: World, b: Beat, notes: Array, t0: float, o := {}) -> void:
	w = wd
	beat = b
	N = notes
	ease = o.get("ease",1.0)
	need = o.get("need",.55)
	ts = o.get("ts",.15)
	teach = o.get("teach",false)
	swipe_mode = bool(o.get("swipe_mode",OS.has_feature("mobile")))
	swipe_finger = null
	swipe_used = false
	far = clampf(b.spb*2.0,1.05,1.7)
	fin = {}
	F.clear()
	hold_id.clear()
	acc.clear()
	surge = 0.0
	t = 0.0
	ring_i = 0
	done_ = false
	var last := {-1:0,0:0,1:0}
	for i in N.size():
		var n: Dictionary = N[i]
		n["t"] = t0+float(n.b)*b.spb
		if swipe_mode:
			n.k = "swipe"
			n.d = PuzzleRules.swipe_direction(i,str(n.d))
			n.l = 0.0
		n["i"] = i
		n["y"] = [.50,.66,.42][int(last[n.s])%3]+(-.06 if n.s == 0 else 0.0)
		n["x"] = .5+.29*n.s+[0.0,.035,-.03][int(last[n.s])%3]*n.s
		last[n.s] += 1
	if teach and not swipe_mode and not N.is_empty():
		N[0]["wait"] = true
	live = true
	visible = true
	FX.stop_t = 0.0
func pending_swipe() -> Dictionary:
	for n in all_():
		if n.q < 0:
			return n
	return {}
func swipe_ready(n: Dictionary) -> bool:
	return not n.is_empty() and beat != null and beat.now() >= float(n.t)-.10
func accept_swipe(n: Dictionary) -> void:
	if not live or not swipe_ready(n):
		return
	settle(n,3)
	# Each note is its own gesture: nothing depends on a precise music beat.
	var following := pending_swipe()
	if not following.is_empty():
		following.t = beat.now()+.22
func place(n: Dictionary) -> Vector2:
	if n.has("at"):
		return (w.to_uv(n.at)*size).clamp(Vector2(size.x*.24,size.y*.26),Vector2(size.x*.76,size.y*.70))
	return Vector2(float(n.x)*size.x,float(n.y)*size.y)
func spot(n: Dictionary) -> Vector2:
	## the same place in the world: this is where his hand comes down
	return w.cam.position+(place(n)/size-Vector2(.5,.5))*w.view/w.cam_z
func ratio() -> float:
	var s := 0.0
	for n in N:
		s += [0.0,.34,.82,1.0][maxi(0,int(n.q))]
	return s/maxf(1.0,N.size())
func open(at: Vector2, kind: String, d := "") -> void:
	## he has lost the song: one light in his chest, and this one waits a little
	fin = {"b":0.0,"s":0,"k":kind,"d":d,"l":1.0,"q":-1,"held":-1.0,"on":false,"i":N.size(),"at":at,"x":.5,"y":.5,"fin":true}
	fin["t"] = beat.next(beat.spb*1.8,1.0)
	if swipe_mode:
		fin.k = "swipe"
		fin.d = PuzzleRules.swipe_direction(N.size(),d)
		fin.l = 0.0
		fin.t = beat.now()+.4
func reach(n: Dictionary, p: Vector2) -> bool:
	var u := p.x/maxf(1.0,size.x)
	if n.has("fin"):
		return true
	return u < .46 if n.s < 0 else (u > .54 if n.s > 0 else (u > .22 and u < .78))
func all_() -> Array:
	return N if fin.is_empty() else N+[fin]
func pick(p: Vector2, kinds: Array, any := false) -> Dictionary:
	## the light this finger means: the one nearest in time among those in reach of it
	var b := {}
	var bd := 9.0
	for n in all_():
		if n.q >= 0 or n.on or not n.k in kinds or not (any or reach(n,p)):
			continue
		var e: float = beat.now()-float(n.t)
		if n.has("wait"):
			if e > -far*.8:
				return n
			continue
		var lim: float = -.42 if not n.has("fin") else -.60
		if e > lim and absf(e) < bd:
			bd = absf(e)
			b = n
	return b
func judge(n: Dictionary, e: float) -> int:
	if n.has("wait"):
		return 3
	if n.has("fin"):
		return 3 if absf(e) < .11 else (2 if e > -.32 else 1)
	return maxi(1,Beat.quality(e,ease))
func touch(p: Vector2, down: bool, id := 0) -> void:
	if not live:
		return
	if swipe_mode:
		if down:
			if swipe_finger == null and swipe_ready(pending_swipe()):
				swipe_finger = id
				swipe_used = false
				acc[id] = Vector2.ZERO
		elif swipe_finger == id:
			acc.erase(id)
			swipe_finger = null
			swipe_used = false
		return
	if down:
		acc[id] = Vector2.ZERO
		var n := pick(p,["tap","hold"])
		if n.is_empty():
			if pick(p,["swipe"]).is_empty():
				G_.append([p,0.0])
			return
		strike(n,id)
	else:
		acc.erase(id)
		if hold_id.has(id):
			let_go(hold_id[id])
			hold_id.erase(id)
func strike(n: Dictionary, id := 0) -> void:
	var e: float = beat.now()-float(n.t)
	var q := judge(n,e)
	if q == 1 and n.has("fin"):
		return                    # too early for the last blow costs nothing
	if n.k == "hold" and q > 1:
		n.on = true
		n.held = maxf(beat.pos,float(n.t)-.02)
		n["q0"] = q
		hold_id[id] = n
		ring(n,q,-5.0)
		FX.buzz(26,.5)
		return
	settle(n,q)
func let_go(n: Dictionary) -> void:
	if not n.on or n.q >= 0:
		return
	n.on = false
	var left: float = float(n.t)+float(n.l)*beat.spb-beat.now()
	if n.has("fin") and left > .22:
		n.held = -1.0             # try again, he is still open
		n.t = maxf(float(n.t),beat.next(.2,1.0))
		return
	settle(n,int(n.q0) if left < .22 else 1)
func drag(p: Vector2, rel: Vector2, id := 0) -> void:
	if not live:
		return
	if swipe_mode:
		if swipe_finger != id or swipe_used:
			return
		var current := pending_swipe()
		if not swipe_ready(current):
			return
		var movement := (acc.get(id,Vector2.ZERO) as Vector2)+rel
		acc[id] = movement
		# One full gesture from a held finger. A wrong direction asks for a new swipe.
		if PuzzleRules.swipe_matches(str(current.d),movement):
			swipe_used = true
			accept_swipe(current)
		elif movement.length() >= 95.0:
			swipe_used = true
			G_.append([p,0.0])
		return
	acc[id] = (acc.get(id,Vector2.ZERO) as Vector2)+rel
	var n := pick(p-rel,["swipe"])
	if n.is_empty():
		acc[id] = (acc[id] as Vector2)*.6 if (acc[id] as Vector2).length() > 90.0 else acc[id]
		return
	var d: Vector2 = DIRS[n.d]
	var v: Vector2 = acc[id]
	if v.dot(d) > 52.0 and v.dot(d) > absf(v.dot(d.orthogonal()))*1.1:
		acc[id] = Vector2.ZERO
		var q := judge(n,beat.now()-.04-float(n.t))
		if not (q == 1 and n.has("fin")):
			settle(n,q)
func key(on: bool, dir := "") -> void:
	## a keyboard or a pad has no place, only a moment
	if swipe_mode:
		var current := pending_swipe()
		if on and swipe_ready(current) and dir == current.d:
			accept_swipe(current)
		return
	if on:
		var n := pick(size*.5,["tap","hold"] if dir == "" else ["tap","hold","swipe"],true)
		if not n.is_empty() and (n.k != "swipe" or n.d == dir or n.d == "^"):
			strike(n,-9)
	elif hold_id.has(-9):
		let_go(hold_id[-9])
		hold_id.erase(-9)
func poke(q := 0) -> void:
	## for the test players: one touch in the right place, whenever they like
	if swipe_mode:
		var current := pending_swipe()
		if swipe_ready(current):
			accept_swipe(current)
		return
	var n := {}
	for z in all_():
		if z.q < 0 and not z.on and beat.pos-float(z.t) > -.42:
			n = z
			break
	if n.is_empty():
		return
	if q > 0:
		if n.k == "hold":
			n.on = true
			n.held = beat.pos
			n["q0"] = q
			ring(n,q,-5.0)
		else:
			settle(n,q)
	elif n.k == "swipe":
		drag(place(n),(DIRS[n.d] as Vector2)*70.0,-7)
	else:
		touch(place(n),true,-7)
func settle(n: Dictionary, q: int) -> void:
	n.q = q
	n.on = false
	n["at_t"] = beat.pos
	F.append([place(n),0.0,q,n.has("fin")])
	if q >= 2:
		surge = 1.0
		ring(n,q)
		FX.buzz(34 if q == 3 else 24,.9 if q == 3 else .6)
	elif q == 1:
		Snd.play("thud",-7,.8)
		FX.buzz(12,.3)
	hit.emit(n,q)
func ring(n: Dictionary, q: int, v := 0.0) -> void:
	## the answer of her blade is a note of the box she wound for her sister every night
	if not n.is_empty():
		Liquid.dip(place(n),.24+.16*q,430.0,.1)
	var i: int = TUNE[ring_i%6]
	ring_i += 1
	Snd.play("mbox_%d" % (i+1),(3.0 if q == 3 else -2.0)+v,1.0,0.0)
	if q == 3:
		Snd.play("mbox_%d" % (i+1),-7.0+v,2.0,0.0)
	if not n.on:
		Snd.play("parry",-7.0 if q == 3 else -10.0,[1.0,.94,1.06][ring_i%3])
func stop(ok: bool) -> void:
	if not live:
		return
	live = false
	hold_id.clear()
	acc.clear()
	swipe_finger = null
	over.emit(ok)
func _process(dt: float) -> void:
	if swipe_mode and G.main != null and G.main.away:
		reset_swipe()
		return
	var rd := dt/maxf(.001,Engine.time_scale)
	a = move_toward(a,1.0 if live else 0.0,rd*(3.0 if live else 2.2))
	for i in range(F.size()-1,-1,-1):
		F[i][1] += rd*1.9
		if F[i][1] > 1.0:
			F.remove_at(i)
	for i in range(G_.size()-1,-1,-1):
		G_[i][1] += rd*3.0
		if G_[i][1] > 1.0:
			G_.remove_at(i)
	visible = a > .002 or not F.is_empty()
	if visible:
		queue_redraw()
	if not live:
		return
	t += rd
	surge = maxf(0.0,surge-rd*6.5)
	if FX.stop_t <= 0:
		Engine.time_scale = lerpf(ts,1.0,surge*surge)
	if not is_instance_valid(w) or w.pl == null:
		stop(false)
		return
	var open_n := 0
	if swipe_mode:
		var current := pending_swipe()
		open_n = 0 if current.is_empty() else 1
		if G.bot and swipe_ready(current):
			accept_swipe(current)
	else:
		for n in all_():
			if n.q >= 0:
				continue
			open_n += 1
			var e: float = beat.now()-float(n.t)
			if n.on:
				if e >= float(n.l)*beat.spb-.03:
					settle(n,int(n.q0))
				continue
			if G.bot and e > -.01:
				poke(3)
				continue
			if n.has("wait"):
				# the very first light: it stays on the beat until she has understood
				if e > 0.0:
					shift(beat.spb*BARW)
				continue
			if n.has("fin"):
				if e > beat.spb*3.0:
					n.q = 0
					stop(false)
					return
				continue
			if e > Beat.WEAK*ease:
				settle(n,2 if rd > .20 else 0)      # a stutter of the phone is not her mistake
	if fin.is_empty() and open_n == 0 and not done_:
		done_ = true
		if ratio() < need:
			stop(false)
		else:
			hit.emit({},9)            # the Keeper opens; he calls open()
	elif not fin.is_empty() and fin.q > 0:
		stop(true)
const BARW := 1.0
func shift(s: float) -> void:
	for n in N:
		if n.q < 0:
			n.t = float(n.t)+s
func _unhandled_input(e: InputEvent) -> void:
	if not live:
		return
	for q in [["left","<"],["right",">"],["up","^"],["down","v"],["jump",""],["strike",""],["use",""],["flare",""],["dash",""]]:
		if e.is_action_pressed(q[0]):
			key(true,q[1])
		elif e.is_action_released(q[0]):
			key(false,q[1])
# ------------------------------------------------------------------ what the eye sees: light on dark, and nothing with an edge
const COOL := Color(.66,.80,1.0)
const WARM := Color(1.0,.88,.72)
const LOST := Color(.62,.10,.07)
func _draw() -> void:
	var k := size.y/1080.0
	for q in G_:
		UI.dot(self,q[0],(40.0+50.0*float(q[1]))*k,Color(.5,.6,.8,.18*(1.0-float(q[1]))))
	for q in F:
		var u: float = q[1]
		var v := 1.0-u
		var o: Vector2 = q[0]
		var big := 1.7 if q[3] else 1.0
		if q[2] >= 2:
			var c := WARM.lerp(COOL,smoothstep(0.0,.5,u))
			var s := 1.0 if q[2] == 3 else .66
			UI.dot(self,o,(150.0+330.0*sqrt(u))*k*s*big,Color(c.r,c.g,c.b,.55*v*v))
			Liquid.pool(self,o,(64.0*v+6.0)*k*s*big,Color(1,1,1,.95*v*v),1.2,1.5)
			for j in 2:          # it rings: waves on still water
				var x := clampf(u*1.2-j*.18,0.0,1.0)
				if x > 0.0:
					Liquid.ripple(self,o,(40.0+400.0*(1.0-pow(1.0-x,1.9)))*k*s*big,(14.0+30.0*x)*k*s,Color(c.r,c.g,c.b,.95*(1.0-x)*(1.0-x)),1.0,j*2.4)
		elif q[2] == 1:
			UI.dot(self,o,(90.0+60.0*u)*k,Color(.55,.50,.52,.34*v*v))
		else:
			UI.dot(self,o,(150.0+420.0*u)*k,Color(LOST.r,LOST.g,LOST.b,.62*v*v))
			UI.dot(self,o,(120.0+200.0*u)*k,Color(.004,.003,.006,.75*v))
	if not live or beat == null:
		return
	if swipe_mode:
		var current := pending_swipe()
		if swipe_ready(current):
			var o := place(current)
			UI.dot(self,o,160.0*k,Color(.005,.008,.016,.78*a))
			UI.icon(self,ICO[str(current.d)],o,95.0*k,Color(.94,.97,1.0,a))
			UI.txtc(self,UI.fi,o+Vector2(0,95.0*k),"Swipe "+str(ICO[str(current.d)]).capitalize(),maxi(22,roundi(42.0*k)),Color(.93,.96,1.0,a),0)
		return
	var L := all_()
	for i in range(L.size()-1,-1,-1):
		var n: Dictionary = L[i]
		if n.q < 0:
			light(n,k)
func light(n: Dictionary, k: float) -> void:
	var e: float = beat.pos-float(n.t)
	if e < -far and not n.on:
		return
	var big := 1.5 if n.has("fin") else 1.0
	var u := clampf(1.0+e/far,0.0,1.0)                 # 0 far away, 1 on the beat
	var on := smoothstep(0.0,.28,u)*a
	var o := place(n)
	var late := clampf(e/(Beat.WEAK*ease),0.0,1.0) if not n.has("wait") and not n.has("fin") else 0.0
	var c := COOL.lerp(WARM,smoothstep(.70,1.0,u)).lerp(LOST,late)
	var r := 74.0*k*big
	var flick := 1.0+.05*sin(t*11.0+float(n.i)*2.0)
	# a piece of night, so the light is seen over snow and cloth
	UI.dot(self,o,r*3.0,Color(.003,.005,.014,.62*on))
	if n.on:
		# her finger rests on it: the light runs in and fills
		var h := clampf((beat.pos-float(n.held))/maxf(.05,float(n.l)*beat.spb),0.0,1.0)
		UI.dot(self,o,r*(3.4-1.5*h)*flick,Color(COOL.r,COOL.g,COOL.b,.26+.20*h))
		Liquid.fill(self,o,r*1.18*flick,Color(lerpf(.72,1.0,h),lerpf(.84,.96,h),lerpf(1.0,.90,h),.95),h,2.2)
		for j in 7:
			var ph := fposmod(t*.9+j/7.0,1.0)
			var an := j*TAU/7.0+t*1.6+ph*2.0
			UI.dot(self,o+Vector2.from_angle(an)*r*2.5*(1.0-ph),r*.26*(1.0-ph*.5),Color(1,1,1,.60*sin(ph*PI)))
		return
	UI.dot(self,o,r*lerpf(4.2,1.7,pow(u,.8))*flick,Color(c.r,c.g,c.b,(.08+.34*u*u)*on*(1.0-.5*late)))
	if n.k == "hold":
		Liquid.fill(self,o,r*lerpf(.50,1.10,pow(u,2.0)),Color(c.r,c.g,c.b,(.35+.60*pow(u,3.0))*on*(1.0-.6*late)),.10,1.0)
	else:
		Liquid.pool(self,o,r*lerpf(.36,.74,pow(u,3.0)),Color(c.r,c.g,c.b,(.30+.65*pow(u,4.0))*on*(1.0-.6*late)),1.3,1.2,float(n.i))
	var m := 1.0-u
	if n.k == "swipe":
		# they all come from one side and mean to go on to the other
		var d: Vector2 = DIRS[n.d]
		for j in 6:
			var f := m+j*.085
			var y := ((j%3)-1)*.34
			UI.dot(self,o-d*r*4.6*f+d.orthogonal()*r*y*minf(1.0,f*2.2),r*(.36-.03*j),Color(1,1,1,(.86-.11*j)*on*(1.0-late)))
		for j in 3:
			var ph := fposmod(t*1.1-j*.20,1.0)
			UI.icon(self,ICO[n.d],o+d*r*(.4+2.3*ph),r*.50,Color(.92,.95,1.0,.62*on*sin(ph*PI)*(1.0-late)))
	else:
		var cnt := 5 if n.k == "tap" else 8
		for j in cnt:
			var an := j*TAU/cnt+float(n.i)*1.3+m*.9
			var p := o+Vector2.from_angle(an)*r*4.3*m
			var w0 := r*(.34 if n.k == "tap" else .27)
			UI.dot(self,p,w0*1.9,Color(c.r,c.g,c.b,.26*on))
			Liquid.pool(self,p,w0*.62,Color(1,1,1,.88*on*(1.0-late)),1.6,2.0,j*1.7)
		# the wave they ride on. It closes on the beat
		Liquid.ripple(self,o,r*(.95+3.35*m),r*lerpf(.12,.30,m),Color(c.r,c.g,c.b,.80*on*(1.0-late)),1.0+u,float(n.i)*1.9)
	if n.has("wait") or (teach and int(n.i) < 3 and n.k == "tap"):
		UI.icon(self,"hand",o+Vector2(0,r*(1.5+.35*(1.0-beat.pulse()))),r*.72,Color(1,1,1,.80*on))
	elif n.k == "hold" and hints.has("hold"):
		UI.icon(self,"hand",o+Vector2(0,r*1.5),r*.72,Color(1,1,1,.70*on))
var hints := {}
# ------------------------------------------------------------------ his arms
class Limb extends Node2D:
	## one arm out of the dark: two long bones and a hand, always long enough
	static var tx := {}
	var st: Strophe
	var i := 0                   # 0 1 the upper pair, 2 3 the lower
	var sd := 1.0
	var root := Vector2.ZERO     # the shoulder, set by the Keeper every frame
	var h := Vector2.ZERO        # the hand
	var hv := Vector2.ZERO
	var from := Vector2.ZERO
	var n := {}
	var vis_ := 0.0
	var want := 0.0
	var mt: ShaderMaterial
	var up: Sprite2D
	var fo: Sprite2D
	var ha: Sprite2D
	var li: PointLight2D
	var kk := 1.0
	var open_ := 0.0
	var drop := 0.0              # after the song: they fall
	static func tex(q: String) -> CanvasTexture:
		if not tx.has(q):
			var c := CanvasTexture.new()
			c.diffuse_texture = FX.tex(q)
			c.normal_texture = FX.tex(q+"_n")
			tx[q] = c
		return tx[q]
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		sd = -1.0 if i%2 == 0 else 1.0
		z_index = 13 if i < 2 else 4
		mt = FX.mat("lit",{"gain":1.55,"rimk":.55,"rimc":Color(.60,.72,1.0),"dissolve":1.0,"edge":Color(1,.30,.14)})
		up = part("limb_u",Vector2(-50,-24))
		up.z_index = 1-z_index       # it grows out of his back
		fo = part("limb_f",Vector2(-50,-20))
		ha = part("limb_h",Vector2(-140,-378))
		ha.region_rect = Rect2(0,0,280,400)
		li = FX.light(Color(.74,.86,1.0),0.0,330.0)
		add_child(li)
	func part(q: String, off: Vector2) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = Limb.tex(q)
		s.centered = false
		s.offset = off
		s.material = mt
		if q == "limb_h":
			s.region_enabled = true
		add_child(s)
		return s
	func rest() -> Vector2:
		var o := Vector2(230.0*sd,-250.0) if i < 2 else Vector2(300.0*sd,-10.0)
		return root+o*kk+Vector2(sin(FX.t*1.7+i*1.9)*16.0,cos(FX.t*1.3+i*2.3)*18.0)
	func _process(dt: float) -> void:
		var rd := dt/maxf(.001,Engine.time_scale)
		var goal := rest()
		var stiff := 7.0
		var fr := 0.0
		var glow := 0.0
		want = 0.0
		if not n.is_empty() and st.beat != null and is_instance_valid(st.w):
			var spb := st.beat.spb
			var u: float = (st.beat.pos-float(n.t))/spb
			var tg := st.spot(n)
			var wind := tg+Vector2(sd*150.0,-190.0 if i < 2 else -70.0)*kk
			var held: bool = n.on
			if u < -.34:
				want = smoothstep(-2.1,-1.3,u)
				goal = rest().lerp(wind,smoothstep(-1.6,-.5,u))
				from = h
				fr = 0.0
			elif n.q < 0:
				want = 1.0
				var z := clampf(1.0+u/.34,0.0,1.0)
				h = from.lerp(tg,z*z*z) if not held and z < 1.0 else tg+Vector2(randf_range(-4,4),randf_range(-4,4))
				goal = h
				fr = lerpf(0.0,2.0,z)+(1.0 if held else 0.0)
			else:
				var z: float = (st.beat.pos-float(n.get("at_t",st.beat.pos)))/spb
				if n.q >= 2:
					# thrown back, wide open
					want = 1.0-smoothstep(.45,1.15,z)
					goal = tg+Vector2(sd*330.0,-300.0+260.0*z)*kk
					stiff = 13.0
				elif n.q == 1:
					want = 1.0-smoothstep(.3,.9,z)
					goal = tg+Vector2(sd*120.0,-60.0)
					fr = 2.0
				else:
					# it got through, and closes on her
					want = 1.0-smoothstep(.7,1.4,z)
					goal = st.w.pl.position+Vector2(sd*20.0,-86.0)
					stiff = 11.0
					fr = 5.0 if z > .18 else 2.0
			glow = smoothstep(-1.4,0.0,u) if n.q < 0 else 0.0
			if n.q >= 2:
				glow = 2.4*maxf(0.0,1.0-(st.beat.pos-float(n.get("at_t",0.0)))/(spb*.6))
			li.position = tg
		if drop > 0:
			drop += rd
			want = 1.0-smoothstep(.2,1.1,drop)
			goal = Vector2(h.x+sd*40.0*rd,Keeper.GY+20.0)
			stiff = 3.0
		h = h.lerp(goal,1.0-exp(-rd*stiff))
		vis_ = move_toward(vis_,want,rd*(3.4 if want > vis_ else 2.2))
		visible = vis_ > .01
		if not visible:
			li.energy = 0.0
			return
		li.energy = lerpf(li.energy,glow*1.5,1.0-exp(-rd*14.0))
		mt.set_shader_parameter("dissolve",clampf(1.0-vis_,0.0,1.0))
		# the elbow goes out and up, a little too far
		var d := h-root
		var D := maxf(d.length(),60.0)
		var seg := maxf(D*.53,150.0*kk)
		var bend := sqrt(maxf(0.0,seg*seg-D*D*.25))+26.0*kk
		var el := root+d*.5+Vector2(d.y,-d.x).normalized()*bend*sd*(1.0 if i < 2 else -.8)
		var wr := h-(h-el).normalized()*96.0*kk      # h is the palm, the wrist comes before it
		bone(up,root,el,1.0)
		bone(fo,el,wr,.92)
		open_ = lerpf(open_,fr,1.0-exp(-rd*16.0))
		ha.region_rect.position.x = 280.0*clampi(roundi(open_),0,5)
		ha.position = wr
		ha.rotation = (h-el).angle()+PI*.5
		ha.scale = Vector2(sd*1.0,1.0)*.72*kk
	func bone(s: Sprite2D, p: Vector2, q: Vector2, wd: float) -> void:
		s.position = p
		s.rotation = (q-p).angle()-PI*.5
		s.scale = Vector2(.62*wd*kk,(q-p).length()/372.0)
