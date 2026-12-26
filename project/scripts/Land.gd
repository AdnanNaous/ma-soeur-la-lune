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
			var dy: float = [-58.0,-34.0,8.0,34.0,78.0][row]+r.randf_range(-9,9)
			var big: float = [.80,.72,.32,.58,.78][row]*(1.0 if i == 0 else r.randf_range(.35,.75))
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
	blades(w,N,1.10,-880,3500,26.0,44,128,y1,1,71,1.25,.7,.20)
	blades(w,N,1.10,3460,4920,46.0,54,170,y1,1,72,1.25,.7,.34)
	blades(w,N,1.10,6000,8590,46.0,54,170,y1,1,73,1.25,.7,.34)
	# big firs that stand between us and her for a moment, like in the title
	for q in [[3560,"fir_a",1.02],[4420,"fir_c",1.10],[4905,"fir_b",.98],[6060,"fir_c",1.06],[6760,"fir_a",1.12],[7560,"fir_b",1.02],[8480,"fir_a",1.08]]:
		w.fg(L,1.22,q[1],q[0],w.bank_y(q[0],292,1.10)+w.seat(q[1],q[2])+40.0,q[2],int(q[0])%40==0,.010,.8,.10)
const NB := 112.0            # how far under the road the near slope begins

# ------------------------------------------------------------------ under roofs and under the ground
static func web(w: World, x: float, y: float, s: float, fx := 1.0, fy := 1.0, z := -3, a := 1.0) -> void:
	## hangs in a corner: fx, fy say where the threads run to
	var r := ColorRect.new()
	r.size = Vector2(s,s)
	r.position = Vector2(x,y)
	r.scale = Vector2(fx,fy)
	r.material = FX.mat("web",{"seed":fposmod(x*.173+y*.31,9.0),"col":Color(.42,.50,.68,a)})
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.light_mask = 0
	r.z_index = z
	w.dress(x).add_child(r)
static func breach(w: World, x: float, y: float, r: float, sd: int, floor_y := INF, z := -17, gain := .85) -> void:
	## a place where the wall gave way: darkness, the stones that still hold round it, and the ones that do not
	var q := RandomNumberGenerator.new()
	q.seed = sd
	var t := FX.tex("smoke")
	for i in 4:
		var s := Sprite2D.new()
		s.texture = t
		s.modulate = Color(.002,.003,.008,.95)
		s.position = Vector2(x+q.randfn(0,r*.22),y+q.randfn(0,r*.22))
		s.scale = Vector2.ONE*r*q.randf_range(1.3,2.0)/float(t.get_width())
		s.rotation = q.randf()*6.0
		s.z_index = z
		s.light_mask = 0
		w.dress(x).add_child(s)
	var n := 9
	for i in n:
		var a := TAU*(i+q.randf_range(-.3,.3))/n
		var k := q.randf_range(.10,.22)*r/110.0
		var st := stone(w,["rocks_b","rocks_a","rocks_b","rubble"][q.randi()%4] if i < n else "rubble",x+cos(a)*r*q.randf_range(.72,1.0),y+sin(a)*r*q.randf_range(.62,.9),k,z,.0,a+q.randf_range(-.5,.5),gain,q.randf() < .5)
		st.material = w.litm(0.0,gain,.16)
	if floor_y != INF:
		for i in 5:
			stone(w,["rubble","rocks_b","rocks_a"][i%3],x+q.randfn(0,r*.7),floor_y-q.randf_range(2,26),q.randf_range(.14,.52)*(1.0 if i > 0 else 1.5),-11,q.randf_range(.2,.45),q.randf_range(-.25,.25),1.0,q.randf() < .5)
		damp(w,x,floor_y-6.0,r*2.4,.7,-12)
static func near(w: World, zone: String, x0: float, x1: float, tx: String, sd: int, dark := .30, off := NB, things := ["rubble","rocks_a","rocks_b"], tall := "pillar", tn := 1500.0) -> void:
	## the broken floor between us and her: rubble, a pillar now and then, all of it only a shape
	var keep_ := w.lay_z
	w.lay_z = zone
	var N := w.layer(1.10,31,1.05)
	var L := w.layer(1.24,35,1.12)
	w.lay_z = keep_
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var x := x0+80.0
	var last := ""
	while x < x1-80.0:
		var n: String = things[r.randi()%things.size()]
		if n == last:
			n = things[(things.find(n)+1)%things.size()]
		last = n
		var sc: float = {"rubble":r.randf_range(.5,1.1),"rocks_a":r.randf_range(.2,.6),"rocks_b":r.randf_range(.16,.42)}.get(n,r.randf_range(.5,.8))
		var s := w.root(N,1.10,n,x,w.bank_y(x,off,1.05)+r.randf_range(4,26),sc,{"fog":.06,"fog_col":Color(.030,.040,.062),"bright":.34,"lod":.4,"rim":.7},r.randf() < .5)
		s.rotation = r.randf_range(-.16,.16)
		x += r.randf_range(90,340)
	w.bank(N,1.10,x0,x1,off,1.05,tx,dark,1.0)
	x = x0+tn*.45
	while x < x1-200.0 and tall != "":
		w.fg(L,1.24,tall,x,w.bank_y(x,230.0,1.10)+w.seat(tall,1.6),r.randf_range(1.45,1.8),r.randf() < .5,0.0,1.0,.05)
		x += tn*r.randf_range(.75,1.3)
static func hall(w: World, zone: String, x0: float, x1: float, top: float, sd: int, tx := "g_crypt", webs := 9, ny := INF, gain := 1.0, st := 170.0) -> void:
	strew(w,x0,x1,sd,st,STREET,ny,gain)
	var r := RandomNumberGenerator.new()
	r.seed = sd+5
	for i in webs:
		web(w,r.randf_range(x0,x1),top+r.randf_range(0,130),r.randf_range(90,210),[-1.0,1.0][r.randi()%2],1.0,[-3,-9][r.randi()%2],r.randf_range(.6,1.0))
	near(w,zone,x0-60.0,x1+60.0,tx,sd+9)
static func carpet(w: World, x0: float, x1: float, dy0 := -52.0, dy1 := 26.0, tint := Color(.36,.030,.050)) -> void:
	var V := PackedVector2Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var n := int((x1-x0)/40.0)
	for i in n+1:
		var x := lerpf(x0,x1,float(i)/n)
		var y := w.gy(x)
		var e := smoothstep(0.0,90.0,minf(x-x0,x1-x))
		for k in 2:
			V.append(Vector2(x,y+[dy0,dy1][k]+sin(x*.021+k)*3.0))
			U.append(Vector2(x/100.0,k))
			C.append(Color(1,1,1,e))
		if i < n:
			I.append_array([i*2,i*2+2,i*2+1,i*2+2,i*2+3,i*2+1])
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
	mi.material = FX.mat("rag",{"tint":tint})
	mi.z_index = -1
	w.add_child(mi)
static func crypt(w: World) -> void:
	hall(w,"crypt",19960,21980,-640,41,"g_crypt",8)
	hall(w,"crypt",22290,24600,-640,42,"g_crypt",9)
	for q in [[20260,-300,120,1],[21130,-420,150,2],[22230,-360,110,3],[23420,-520,140,4],[24330,-430,120,5]]:
		breach(w,q[0],q[1],q[2],q[3],w.gy(q[0]))
	for q in [[20120,-6,5,11],[21560,-4,7,12],[22740,-4,4,13],[24170,-6,6,14],[24420,-6,5,15]]:
		Candles.at(w,q[0],w.gy(q[0])+q[1],q[2],q[3],.45,-7)
	for q in [[20900,-900,230,900,.10,.42],[21800,-900,300,900,.06,.38],[23250,-900,260,900,-.05,.40]]:
		w.shaft(w,q[0],q[1],q[2],q[3],q[4],q[5],-4,Color(.55,.70,1.0))
static func cistern(w: World) -> void:
	hall(w,"cistern",34040,34700,-640,51,"g_crypt",4)
	hall(w,"cistern",35710,38740,-620,52,"g_crypt",10)
	for q in [[34340,-430,140,21],[34620,-300,90,22],[38420,-460,130,23]]:
		breach(w,q[0],q[1],q[2],q[3],0.0)
	for q in [[34560,-4,5,31],[36120,-4,4,32],[37330,-4,6,33],[38330,-4,5,34]]:
		Candles.at(w,q[0],w.gy(q[0])+q[1],q[2],q[3],.42,-7)
	for q in [[35050,-900,240,900,.08,.40],[37680,-900,300,900,-.06,.45]]:
		w.shaft(w,q[0],q[1],q[2],q[3],q[4],q[5],-4,Color(.50,.68,1.0))
static func under(w: World, R: float) -> void:
	hall(w,"under",R+40,R+1000,-620,61,"g_crypt",5)
	hall(w,"under",R+3580,R+5520,-760,62,"g_crypt",9)
	for q in [[420,-330,120,41],[4460,-520,150,42],[5080,-420,120,43]]:
		breach(w,R+q[0],q[1],q[2],q[3],w.gy(R+q[0]))
	for q in [[760,-4,5,44],[3720,-4,5,45],[4180,-4,9,46],[5200,-4,6,47]]:
		Candles.at(w,R+q[0],w.gy(R+q[0])+q[1],q[2],q[3],.40,-7)
static func redhouse(w: World, C: float) -> void:
	hall(w,"castle",C+40,C+2660,-560,81,"g_crypt",12,INF,1.05,150)
	hall(w,"castle",C+2740,C+3400,-420,82,"g_crypt",3)
	for q in [[140,760],[860,1340],[1500,2060],[2180,2400]]:
		carpet(w,C+q[0],C+q[1])
	for q in [[560,-560,150,1],[1440,-640,170,2],[2560,-420,140,3],[2320,-680,120,4]]:
		breach(w,C+q[0],q[1],q[2],q[3],w.gy(C+q[0]))
	# the house keeps its candles burning for somebody. They stand wherever there was room
	for q in [[160,6,11],[470,9,12],[905,12,13],[1330,7,14],[1560,5,15],[1780,12,16],[2150,8,17],[2560,9,18],[2800,6,19],[3330,7,20]]:
		Candles.at(w,C+q[0],w.gy(C+q[0])-3.0,q[1],q[2],.62,-6,q[1]*11.0)
	for q in [[905,-196,5,21],[1780,-196,5,22],[2500,-196,4,23]]:
		Candles.at(w,C+q[0],q[1],q[2],q[3],.35,-7)
static func rooms(w: World) -> void:
	for q in [[27020,28980,71],[30020,31980,72]]:
		var x0: float = q[0]
		var x1: float = q[1]
		for k in 5:
			web(w,[x0+16,x1-16,x0+16,x1-16,(x0+x1)*.5-300][k],[-930.0,-930.0,-458.0,-458.0,-458.0][k],[220,190,170,210,130][k],[1.0,-1.0,1.0,-1.0,1.0][k],1.0,-8,.9)
	for q in [[27340,-470-196,4,1],[28130,-154,3,2],[27230,-4,4,3],[28560,-4,3,4],[31300,-470-196,4,5],[31420,-154,3,6],[30560,-4,4,7],[31960,-4,4,8],[31180,-474,3,9]]:
		Candles.at(w,q[0],q[1],q[2],q[3],.34,-7)
static func roof(w: World, R: float) -> void:
	strew(w,R+40,R+1880,91,170,STREET,INF,.95)
	near(w,"roof",R-60,R+1960,"g_village",92,.34,NB+6.0,["rubble","rocks_b","rocks_a"],"",900)
static func lake(w: World) -> void:
	strew(w,8780,9860,95,170,STONES,INF,1.0)
