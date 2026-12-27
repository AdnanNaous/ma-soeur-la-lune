class_name Liquid extends RefCounted
## Everything round in the interface is a little water with light in it. No line, no circle: an edge that never holds still, that swells toward
## the finger, and that the moon glints on from one side only.
##   Liquid.pool(ci, place, radius, colour, soft, restless)        a drop, full
##   Liquid.ripple(ci, place, radius, width, colour, restless)     a soft wave that runs round a place
##   Liquid.fill(ci, place, radius, colour, how_full)              a drop that fills from below, its surface rocks
##   Liquid.moon(ci, place, radius, phase 0..8, colour)            a moon seen in water
##   Liquid.feel(event)  tells the water where the finger is       Liquid.dip(screen place, strength) lets it fall into the world as well
const MOON := -.95              # where the light comes from
static var at := Vector2(-9999,-9999)
static var vel := Vector2.ZERO
static var since := -99.0       # when the finger moved last
static var down := false
static func feel(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		at = e.position
		vel = Vector2.ZERO
		since = FX.t
		down = e.pressed
	elif e is InputEventScreenDrag:
		vel = vel.lerp(e.relative,.5)
		at = e.position
		since = FX.t
	elif e is InputEventMouseMotion and e.relative.length() > .5:
		at = e.position
		since = FX.t
static func wake() -> float:
	## how much the water still remembers the finger
	return 1.0 if down else exp(-(FX.t-since)*2.4)
static func dip(p: Vector2, k := .22, reach := 260.0, warm := 0.0) -> void:
	## the finger touches the glass, and the picture behind it is water
	var m = G.main
	if m == null or m.paused:
		return
	var w: World = m.world if m.world and is_instance_valid(m.world) and m.world.visible else (m.title if m.title and is_instance_valid(m.title) else null)
	if w == null or w.cam == null:
		return
	var s: Vector2 = m.hud.size
	Water.drop((p/s-Vector2(.5,.5))*w.view/w.cam_z+w.cam.position,k,reach/w.cam_z,.95,26.0/w.cam_z,warm)
static func wob(an: float, seed_: float, k: float) -> float:
	## three slow waves that never agree, -1..1
	return (sin(an*2.0+FX.t*.9+seed_)*.50+sin(an*3.0-FX.t*1.35+seed_*2.1)*.32+sin(an*5.0+FX.t*2.1+seed_*.7)*.18)*k
static var loc := Vector2(-9999,-9999)      # the finger, seen from the thing that is drawn now
static func here(ci: CanvasItem) -> void:
	loc = at-ci.get_global_transform().origin
static func pull(p: Vector2, _o: Vector2, r: float) -> float:
	## the edge swells toward the finger, and small waves run away from it. In pixels, along the ray from the middle
	var w := wake()
	if w < .01:
		return 0.0
	var d := p.distance_to(loc)
	var k := w*exp(-pow(d/(70.0+r*.55),2.0))
	return k*r*.16+w*sin(d*.060-(FX.t-since)*13.0)*exp(-d/230.0)*r*.035
static func mesh(ci: CanvasItem, V: PackedVector2Array, C: PackedColorArray, n: int, rows: int) -> void:
	## rows of n+1 points, each row a ring
	var I := PackedInt32Array()
	I.resize(n*(rows-1)*6)
	var q := 0
	for j in rows-1:
		for i in n:
			var a := j*(n+1)+i
			I[q] = a
			I[q+1] = a+1
			I[q+2] = a+n+1
			I[q+3] = a+1
			I[q+4] = a+n+2
			I[q+5] = a+n+1
			q += 6
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(),I,V,C)
static func many(r: float, part := 1.0) -> int:
	return clampi(int((20.0+sqrt(maxf(r,1.0))*3.2)*part),14,88)
const SKIN := [0.0,.55,.80,.93,1.0,1.08,1.20,1.38]     # a drop from its middle to where it is gone
const DEEP := [1.0,1.0,.97,.86,.62,.33,.10,0.0]
static func pool(ci: CanvasItem, o: Vector2, r: float, c: Color, soft := 1.0, k := 1.0, seed_ := 0.0) -> void:
	if r < .5 or c.a <= .003:
		return
	here(ci)
	var n := many(r)
	var V := PackedVector2Array()
	var C := PackedColorArray()
	for j in SKIN.size():
		var s: float = SKIN[j]
		if s > .93:
			s = lerpf(1.0,s,soft)
		var w := s*s
		for i in n+1:
			var an := TAU*i/n
			var d := Vector2(cos(an),sin(an))
			var e := o+d*r
			var p := o+d*(r*s*(1.0+wob(an,seed_+o.x*.01,.050*k)*w)+pull(e,o,r)*w)
			# lighter where the moon comes in, and once more, fainter, where it leaves
			var li := .72+.34*maxf(0.0,cos(an-MOON))*s+.10*maxf(0.0,cos(an-MOON-PI))*s
			V.append(p)
			C.append(Color(c.r*li,c.g*li,c.b*li,c.a*float(DEEP[j])))
	mesh(ci,V,C,n,SKIN.size())
const CREST := [-1.9,-1.25,-.75,-.35,0.0,.35,.75,1.25,1.9]
static func ripple(ci: CanvasItem, o: Vector2, r: float, w: float, c: Color, k := 1.0, seed_ := 0.0, a0 := 0.0, a1 := TAU, sq := 1.0, even := false) -> void:
	## w: half the width of the wave. a0, a1: only a part of it, with ends that thin out. even: no glint, the same light all round
	if r < 1.0 or c.a <= .003 or a1-a0 < .01:
		return
	here(ci)
	var whole := a1-a0 > TAU-.001
	var n := many(r,clampf((a1-a0)/TAU+.12,.2,1.0))
	for pass_ in 2:             # the trough first, dark, on the inner side. Then the crest
		var V := PackedVector2Array()
		var C := PackedColorArray()
		for x in CREST:
			var g := exp(-x*x*1.15)
			for i in n+1:
				var u := float(i)/n
				var an := lerpf(a0,a1,u)
				var d := Vector2(cos(an),sin(an)*sq)
				var e := o+d*r
				var off: float = wob(an,seed_+r*.013,w*.62*k)+pull(e,o,r)
				var br := 1.0+.30*wob(an*1.0,seed_*3.1+4.0,1.0)*k            # it is not equally wide everywhere
				var y: float = r+off+(x*w*br if pass_ == 1 else (x*w*1.25-w*1.35))
				V.append(o+d*y)
				var gl := 1.0 if even else .34+.66*pow(maxf(0.0,cos(an-MOON+.35*sin(FX.t*.6+seed_))),1.6)+.30*pow(maxf(0.0,cos(an-MOON-PI)),3.0)
				var end := 1.0 if whole else smoothstep(0.0,.16,u)*smoothstep(1.0,.84,u)
				if pass_ == 1:
					C.append(Color(c.r,c.g,c.b,c.a*g*gl*end))
				else:
					C.append(Color(.004,.006,.016,c.a*g*.42*end))
		mesh(ci,V,C,n,CREST.size())
static func fill(ci: CanvasItem, o: Vector2, r: float, c: Color, u: float, k := 1.0, seed_ := 0.0) -> void:
	## light that rises in a dark drop. Its surface rocks, more while it is being filled
	pool(ci,o,r,Color(.012,.018,.040,.80*c.a),1.0,k,seed_)
	if u > .004:
		var n := 26
		var V := PackedVector2Array()
		var C := PackedColorArray()
		var top := lerpf(1.02,-1.06,clampf(u,0.0,1.0))
		var rows := [0.0,.05,.16,.40,1.0]
		for q in rows:
			for i in n+1:
				var x := lerpf(-1.0,1.0,float(i)/n)
				var sf := top+(sin(x*3.4+FX.t*3.6+seed_)*.050+sin(x*6.1-FX.t*5.2)*.022)*(1.0-absf(top)*.4)*k
				var lo := sqrt(maxf(0.0,1.0-x*x))
				var y0 := clampf(sf,-lo,lo)
				var y := lerpf(y0,lo,q)
				var edge := smoothstep(0.0,.24,lo)
				var an := atan2(y,x)
				var f := .965+wob(an,seed_+o.x*.01,.045*k)
				V.append(o+Vector2(x,y)*r*f)
				var li: float = [0.0,1.15,1.0,.80,.52][rows.find(q)]
				C.append(Color(minf(1.0,c.r*li+.06),minf(1.0,c.g*li+.05),minf(1.0,c.b*li+.04),c.a*edge*(0.0 if q == 0.0 else .92)))
		mesh(ci,V,C,n,rows.size())
	ripple(ci,o,r*1.02,r*.075+2.0,Color(lerpf(.72,c.r,.4),lerpf(.84,c.g,.4),lerpf(1.0,c.b,.4),.80*c.a),k,seed_)
static func moon(ci: CanvasItem, o: Vector2, r: float, ph: float, c: Color, k := .5) -> void:
	## 0 dark, 4 full. The border between light and dark is a shore, not a cut
	ph = fposmod(ph,8.0)
	var full := 1.0-absf(ph-4.0)/4.0
	UI.dot(ci,o,r*(2.0+.4*full),Color(c.r,c.g,c.b,c.a*(.05+.24*full)))
	pool(ci,o,r,Color(.030,.036,.062,c.a),.8,k,o.y*.02)
	var n := 34
	var V := PackedVector2Array()
	var C := PackedColorArray()
	var kk := cos(ph/8.0*TAU)
	var s := 1.0 if ph < 4.0 else -1.0
	if full > .02:
		var S := [-.14,-.05,.03,.12,.45,.86,.97,1.05,1.16]          # across the lit part, from the shore to the rim
		var A := [0.0,.30,.74,.95,1.0,.98,.80,.34,0.0]
		for j in S.size():
			for i in n+1:
				var an := -PI*.5+PI*float(i)/n
				var lo := cos(an)
				var x0 := kk*lo                                             # the shore
				var x := lerpf(x0,lo,float(S[j]))
				var f := 1.0+wob(atan2(sin(an),s*x),o.x*.013,.030*k)
				var sea := .86+.14*sin(x*5.0+sin(an)*3.0+o.x)*sin(sin(an)*6.0-1.0)      # the old seas, faint
				var wd := smoothstep(.0,.22,absf(lo-x0))*smoothstep(-.02,.20,lo+.04)
				V.append(o+Vector2(s*x,sin(an))*r*f)
				C.append(Color(c.r*sea,c.g*sea,c.b*sea,c.a*float(A[j])*wd))
		mesh(ci,V,C,n,S.size())
	ripple(ci,o,r*1.03,r*.10+1.0,Color(c.r,c.g,c.b,c.a*.34),k,o.x*.02)
