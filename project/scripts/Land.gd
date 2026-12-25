class_name Land extends RefCounted
## What makes ground out of a line: stones that lie where they fell, footings under houses, earth that comes towards the lens, roots, gravel, leaves.
## Everything here is dressing. Nothing of it can be touched, so no path ever changes.
const STONES := [["rocks_a",.16,.52,.34],["rocks_b",.10,.34,.30],["rubble",.30,.70,.22],["rocks_a",.10,.24,.42],["rocks_b",.14,.26,.44],["stump",.28,.46,.30]]
const STREET := [["rubble",.26,.62,.24],["rocks_a",.10,.30,.40],["rocks_b",.08,.22,.40],["rubble",.18,.34,.40],["rocks_a",.24,.44,.44]]
static var _m := {}
static func mat(bury: float, gain: float, haze := 0.0) -> ShaderMaterial:
	var k := "%.2f_%.2f_%.2f" % [bury,gain,haze]
	if not _m.has(k):
		_m[k] = FX.mat("env",{"gain":gain,"wet":1.0,"bury":bury,"haze":haze,"relief":1.6})
	return _m[k]
static func stone(w: World, n: String, x: float, y: float, sc: float, z: int, bury: float, rot: float, gain := 1.1, flip := false, par: Node = null) -> Sprite2D:
	## one stone, part of it under the earth, with the damp shadow it lies in
	var s := w.prop(n,x,y,sc,z,flip,0.0,gain,false,par if par else w.dress(x))
	var h: float = float(w.meta(n).oy)*absf(s.scale.y)
	s.position.y += h*bury
	s.rotation = rot
	s.material = mat(snappedf(bury,.06),gain)
	return s
static func damp(w: World, x: float, y: float, wd: float, a: float, z: int) -> void:
	var t := FX.tex("smoke")
	var s := Sprite2D.new()
	s.texture = t
	s.modulate = Color(.004,.006,.014,a)
	s.position = Vector2(x,y)
	s.scale = Vector2(wd/float(t.get_width()),wd*.24/float(t.get_height()))*1.7
	s.rotation = atan2(w.gy(x+30.0,y)-w.gy(x-30.0,y),60.0)
	s.z_index = z
	s.light_mask = 0
	w.dress(x).add_child(s)
static func strew(w: World, x0: float, x1: float, sd: int, gap: float, set_ := STONES, ny := INF, gain := 1.0) -> void:
	## stones as they really lie: in small families, never two alike side by side, at every depth of the road, each one sunk and leaning its own way
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var x := x0+r.randf()*gap
	var last := -1
	while x < x1:
		var fam := 1+int(r.randf()*r.randf()*4.6)
		var row := r.randi()%5
		var cx := x
		for i in fam:
			var k := r.randi()%set_.size()
			if k == last:
				k = (k+1+r.randi()%(set_.size()-1))%set_.size()
			last = k
			var q: Array = set_[k]
			var px := cx+r.randfn(0,34)
			if px < x0 or px > x1:
				continue
			var g := w.gy(px,ny)
			# at the back edge, along the wall side, on the way (very small only), at the lip, on the slope before the lens
			var dy: float = [-58.0,-34.0,8.0,30.0,64.0][row]+r.randf_range(-9,9)
			var big: float = [.80,.72,.34,.80,1.25][row]*(1.0 if i == 0 else r.randf_range(.35,.75))
			var z: int = [-6,-5,-1,3,10][row]
			var sc := lerpf(q[1],q[2],r.randf())*big
			var y := g+dy
			var s := stone(w,q[0],px,y,sc,z,clampf(q[3]+r.randf_range(-.12,.16),.12,.62),r.randf_range(-.24,.24)+atan2(w.gy(px+30.0,ny)-w.gy(px-30.0,ny),60.0),gain*[.85,1.0,1.1,.95,.60][row]*r.randf_range(.8,1.12),r.randf() < .5)
			damp(w,px,y+3.0,float(w.meta(q[0]).w)*absf(s.scale.x)*r.randf_range(.8,1.1),.55 if row < 4 else .7,z)
		x += gap*r.randf_range(.45,1.7)
static func footing(w: World, x: float, wd: float, sd: int, y := INF) -> void:
	## the stones a house stands on. Some have come out, earth and rubble lie against the wall
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var px := x-wd*.5
	while px < x+wd*.5:
		var n: String = ["rubble","rocks_b","rubble","rocks_a"][r.randi()%4]
		var sc: float = {"rubble":r.randf_range(.34,.72),"rocks_b":r.randf_range(.14,.27),"rocks_a":r.randf_range(.16,.32)}[n]
		var g := w.gy(px) if y == INF else y
		stone(w,n,px,g-r.randf_range(4,17),sc,-12,r.randf_range(.24,.5),r.randf_range(-.12,.12),.95,r.randf() < .5)
		px += r.randf_range(34,150)
	damp(w,x,(w.gy(x) if y == INF else y)-8.0,wd*1.05,.75,-12)
static func blades(w: World, L: Node, f: float, x0: float, x1: float, dens: float, h0: float, h1: float, yf: Callable, z: int, sd: int, dark := 1.0, near := 1.0, reeds := .25) -> void:
	## grass on ground that is nearer to the lens than the road: heavier blades in clumps, a few reeds with seed heads standing above them
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var m := FX.mat("grass",{"near":near,"stiff":1.15})
	var x := x0
	while x < x1:
		var xe := minf(x+520.0,x1)
		var V := PackedVector3Array()
		var U := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		var n := int((xe-x)*dens/100.0)
		var cx := x
		var ch := 1.0
		for i in n:
			if i%9 == 0:
				cx = r.randf_range(x,xe)
				ch = r.randf_range(.35,1.0)
			var bx := clampf(cx+r.randfn(0,26),x0,x1)
			var reed := r.randf() < reeds*.35
			var h := r.randf_range(h0,h1)*ch*(1.55 if reed else 1.0)
			var by: float = yf.call(bx)+r.randf_range(2,16)
			var wd := (r.randf_range(2.2,5.2) if not reed else 1.5)*f
			var ln := r.randf_range(-.42,.42)*h*(.4 if reed else 1.0)
			var c := (Color(.085,.095,.090) if r.randf() < .8 else Color(.14,.12,.09))*r.randf_range(.6,1.2)*dark
			c.a = clampf(h/160.0,.02,1.0)
			var u := r.randf()
			var b := V.size()
			for s in 6:
				var t := s/6.0
				var q := wd*(1.0-pow(t,1.8))+.3
				for k in [-1.0,1.0]:
					V.append(Vector3(bx*f+ln*t*t+q*k,by-h*t,0))
					U.append(Vector2(u,t))
					C.append(c)
				if s < 5:
					var a := b+s*2
					I.append_array([a,a+1,a+2,a+1,a+3,a+2])
			V.append(Vector3(bx*f+ln,by-h,0))
			U.append(Vector2(u,1))
			C.append(c)
			I.append_array([b+10,b+11,b+12])
			if reed:
				var o := V.size()
				for k in 7:
					var t := k/6.0
					var q := 4.6*f*sin(t*PI)*(.8+.2*sin(k*2.0))+.4
					for e in [-1.0,1.0]:
						V.append(Vector3(bx*f+ln*(1.0-.16*(1.0-t))+q*e,by-h*(.86+.16*t),0))
						U.append(Vector2(u,.99))
						C.append(Color(c.r*1.5,c.g*1.15,c.b*.95,c.a))
					if k < 6:
						var a := o+k*2
						I.append_array([a,a+1,a+2,a+1,a+3,a+2])
		if V.size() > 0:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = V
			arr[Mesh.ARRAY_TEX_UV] = U
			arr[Mesh.ARRAY_COLOR] = C
			arr[Mesh.ARRAY_INDEX] = I
			var me := ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
			var mi := MeshInstance2D.new()
			mi.mesh = me
			mi.material = m
			mi.z_index = z
			L.add_child(mi)
		x = xe
static func ivy(w: World, x: float, y: float, sc: float, z := -13, flip := false, gain := .9) -> void:
	w.prop("fg_canopy_a" if int(x)%2 else "fg_canopy_b",x,y,sc,z,flip,.010,gain)
static func windowlight(w: World, x: float, y: float, wd: float, ln: float, rot: float, pw := .5) -> void:
	## what a lit window does to the fog in front of it
	w.shaft(w,x-wd*.5,y,wd,ln,rot,pw,5,Color(1.0,.62,.30))
static func village(w: World) -> void:
	for q in [[1000,560,3],[1750,640,4],[2690,480,5]]:
		footing(w,q[0],q[1],q[2])
	strew(w,-380,3440,11,190,STREET,INF,1.0)
	for q in [[1142,-250,130,430,.42],[1520,-250,120,420,.40],[2609,-240,130,420,.44]]:
		windowlight(w,q[0],w.gy(q[0])+q[1],q[2],q[3],q[4],.42)
static func wood(w: World) -> void:
	strew(w,3520,4960,21,150)
	strew(w,5960,6680,22,150)
static func chapel(w: World) -> void:
	strew(w,6720,8660,31,170)
	footing(w,8290,620,8)
static func front(w: World, N: Node2D, L: Node2D) -> void:
	## the near slope: the road does not end in a wall, it goes down into weeds towards us
	var y1 := func(x: float) -> float: return w.bank_y(x,NB,1.06)
	blades(w,N,1.10,-880,3500,13.0,26,92,y1,1,71,.80,1.0,.16)
	blades(w,N,1.10,3460,4920,30.0,30,120,y1,1,72,.85,1.0,.30)
	blades(w,N,1.10,6000,8590,30.0,30,120,y1,1,73,.85,1.0,.30)
	# big firs that stand between us and her for a moment, like in the title
	for q in [[3560,"fir_a",1.02],[4420,"fir_c",1.10],[4905,"fir_b",.98],[6060,"fir_c",1.06],[6760,"fir_a",1.12],[7560,"fir_b",1.02],[8480,"fir_a",1.08]]:
		w.fg(L,1.22,q[1],q[0],w.bank_y(q[0],292,1.10)+w.seat(q[1],q[2])+40.0,q[2],int(q[0])%40==0,.010,.8,.10)
const NB := 112.0            # how far under the road the near slope begins
