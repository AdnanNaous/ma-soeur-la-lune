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
static func damp(w: World, x: float, y: float, wd: float, a: float, z: int) -> Sprite2D:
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
	return s
const HANGS := ["rootsv","chains","chandelier","iwindow","wheel","bell","mirror","p_wood","p_branch","p_stone","p_stone_s","p_brick","balcony","wallcrypt","iwall","ifloor","ibeam","istairs","sign_inn","lantern","thorns","gate_door","fg_canopy_a","fg_canopy_b"]
static func stand(w: World, s: Sprite2D, n: String, x: float, y: float, z: int) -> void:
	## whatever stands presses a dark place into the ground, so the eye sees that it has weight
	if n in HANGS or n.begins_with("portrait") or n.begins_with("fg_"):
		return
	var m := w.meta(n)
	var k := absf(s.scale.x)
	var foot: float = y+float(m.fb)*k
	var g := w.gy(x,y)
	if absf(foot-g) > 46.0:
		return
	var bare := x > 26000 and x < 33000 or x > 41500 and x < 44500
	var wd: float = (float(m.fr)-float(m.fl))*k
	# out of doors the road is drawn over the feet of what stands behind it: the shadow lies on the edge of the road
	if bare or z >= -2:
		damp(w,x,foot-3.0,wd*1.12,.62,z-1)
	else:
		damp(w,x,g-38.0,wd*1.10,.60,-1)
static func cord(w: World, x: float, top: float, wd: float, z := -12) -> void:
	## a picture hangs on a cord, and the cord on a nail
	var l := Line2D.new()
	l.width = 2.2
	l.default_color = Color(.05,.042,.036)
	l.points = PackedVector2Array([Vector2(x-wd*.32,top+5.0),Vector2(x,top-30.0),Vector2(x+wd*.32,top+5.0)])
	l.z_index = z
	l.material = FX.mat("env",{"use_nrm":0.0,"gain":1.6})
	w.add_child(l)
	var d := FX.tex("dot")
	for q in [[9.0,Color(.01,.01,.014,.9)],[5.0,Color(.30,.27,.24)]]:
		var s := Sprite2D.new()
		s.texture = d
		s.modulate = q[1]
		s.position = Vector2(x,top-31.0)
		s.scale = Vector2.ONE*float(q[0])*2.0/float(d.get_width())
		s.z_index = z
		w.add_child(s)
static func pipe(w: World, x: float, y: float, z := -6) -> void:
	## the iron a wheel sits on: a pipe out of the floor, a flange, a stay into the wall
	var iron := Color(.115,.120,.140)
	for q in [[PackedVector2Array([Vector2(x,w.gy(x,y+128.0)-10.0),Vector2(x,y)]),17.0,iron],[PackedVector2Array([Vector2(x-3.5,w.gy(x,y+128.0)-10.0),Vector2(x-3.5,y)]),3.0,iron*2.2],[PackedVector2Array([Vector2(x-24,y+52),Vector2(x+24,y+52)]),12.0,iron*1.15],[PackedVector2Array([Vector2(x,y+26),Vector2(x-46,y+6)]),9.0,iron*.9],[PackedVector2Array([Vector2(x-46,y-12),Vector2(x-46,y+24)]),8.0,iron*1.1]]:
		var l := Line2D.new()
		l.points = q[0]
		l.width = q[1]
		l.default_color = Color(q[2].r,q[2].g,q[2].b,1)
		l.z_index = z
		l.material = FX.mat("env",{"use_nrm":0.0,"gain":1.7})
		w.add_child(l)
	damp(w,x,w.gy(x,y+128.0)-30.0,70.0,.7,-1)
static func strew(w: World, x0: float, x1: float, sd: int, gap: float, set_ := STONES, ny := INF, gain := 1.0) -> void:
	## stones as they really lie: in small families, never two alike side by side, at every depth of the road, each one sunk and leaning its own way
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var x := x0+r.randf()*gap
	var last := -1
	while x < x1:
		var fam := 1+int(r.randf()*r.randf()*4.6)
		var row := r.randi()%4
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
			var dy: float = [-56.0,-36.0,8.0,27.0][row]+r.randf_range(-9,9)
			var big: float = [.80,.72,.32,.52][row]*(1.0 if i == 0 else r.randf_range(.35,.75))
			var z: int = [-6,-5,-1,3][row]
			var sc := lerpf(q[1],q[2],r.randf())*big
			var y := g+dy
			var s := stone(w,q[0],px,y,sc,z,clampf(q[3]+r.randf_range(-.12,.16),.12,.62),r.randf_range(-.24,.24)+atan2(w.gy(px+30.0,ny)-w.gy(px-30.0,ny),60.0),gain*[.85,1.0,1.1,.95][row]*r.randf_range(.8,1.12),r.randf() < .5)
			damp(w,px,y+3.0,float(w.meta(q[0]).w)*absf(s.scale.x)*r.randf_range(.8,1.1),.55,z if row > 1 else -2)
		x += gap*r.randf_range(.45,1.7)
static func yard(w: World, tx: String, x0: float, x1: float, gain := 1.0, h := 150.0, z := -19, lip := -26.0) -> void:
	## seven metres of real ground behind the road. It starts under the far edge of the road and ends in the fog
	var V := PackedVector3Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var m := w.meta(tx)
	var per := float(m.w)/float(m.ppm)*100.0
	var R := 9
	var n := int((x1-x0)/40.0)
	for i in n+1:
		var x := lerpf(x0,x1,float(i)/n)
		var g := w.gy(x)+lip
		var g2 := (w.gy(x-260.0)+w.gy(x)*2.0+w.gy(x+260.0))*.25+lip      # far away the land is calmer than under her feet
		var e := smoothstep(0.0,140.0,minf(x-x0,x1-x))
		for r in R:
			var t := float(r)/(R-1)
			V.append(Vector3(x,lerpf(g,g2,t)-h*t,0))
			U.append(Vector2(x/per,1.0-t))
			C.append(Color(1,.012+.105*t,t,e))
		if i < n:
			for r in R-1:
				var a := i*R+r
				I.append_array([a,a+R,a+1,a+R,a+R+1,a+1])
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
	mi.material = FX.mat("yard",{"tex":FX.tex(tx),"nrm":FX.tex(tx+"_n"),"gain":gain})
	mi.z_index = z
	w.add_child(mi)
	w.move_child(mi,0)
	if tx == "g_ice":
		mi.material.set_shader_parameter("ice",1.0)
		w.lk["icem"] = mi.material
static func footing(w: World, x: float, wd: float, sd: int, y := INF) -> void:
	## the stones a house stands on. Some have come out, earth and rubble lie against the wall
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var px := x-wd*.5
	while px < x+wd*.5:
		var n: String = ["rubble","rocks_b","rubble","rocks_a"][r.randi()%4]
		var sc: float = {"rubble":r.randf_range(.34,.72),"rocks_b":r.randf_range(.14,.27),"rocks_a":r.randf_range(.16,.32)}[n]
		var g := w.gy(px) if y == INF else y
		var st := stone(w,n,px,g-r.randf_range(4,17),sc,-12,r.randf_range(.24,.5),r.randf_range(-.12,.12),.95,r.randf() < .5)
		if x < 17000.0:
			w.par.append([st,px,w.yard_par(-14)])   # the house slides a little against the road, and its stones go with it
		px += r.randf_range(34,150)
	damp(w,x,(w.gy(x) if y == INF else y)-8.0,wd*1.05,.75,-12)
static func blades(w: World, L: Node, f: float, x0: float, x1: float, dens: float, h0: float, h1: float, yf: Callable, z: int, sd: int, dark := 1.0, near := 1.0, reeds := .25, stiff := 1.15) -> void:
	## grass on ground that is nearer to the lens than the road: heavier blades in clumps, a few reeds with seed heads standing above them
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var m := FX.mat("grass",{"near":near,"stiff":stiff})
	var x := x0
	while x < x1:
		var xe := minf(x+520.0,x1)
		var V := PackedVector3Array()
		var U := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		var n := int((xe-x)*dens*float(Q.v("grass"))/100.0)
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
static func turf(w: World, x0: float, x1: float, sd: int) -> void:
	## short dense grass right in front of her: it does not bend far, so her feet are always in it and never on it
	var y0 := func(x: float) -> float: return w.gy(x)+4.0
	blades(w,w,1.0,x0,x1,150.0,13,30,y0,7,sd,1.0,.35,0.0,2.4)
static func ivy(w: World, x: float, y: float, sc: float, z := -13, flip := false, gain := .9) -> void:
	w.prop("fg_canopy_a" if int(x)%2 else "fg_canopy_b",x,y,sc,z,flip,.010,gain)
static func windowlight(w: World, x: float, y: float, wd: float, ln: float, rot: float, pw := .5) -> void:
	## what a lit window does to the fog in front of it
	w.shaft(w,x-wd*.5,y,wd,ln,rot,pw,5,Color(1.0,.62,.30))
static func village(w: World) -> void:
	yard(w,"g_yard",-700,3560)
	# what stands in the yards between the houses: [what, where, how big, how far back, mirrored]
	for q in [["wall_low",-60,.95,-15,false],["wall_low",470,.88,-16,true],["fir_b",660,.80,-18,false],["fir_c",1395,.86,-18,true],["woodpile",1372,.95,-13,false],["fir_a",2130,.84,-18,false],["wall_low",2210,.92,-15,false],["fir_b",2395,.72,-18,true],["fence_iron",2990,.95,-14,false],["wall_low",3190,.90,-16,true],["fir_c",3020,.90,-18,false],["fir_a",3420,.98,-17,true],["fir_a",-380,1.0,-17,false],["fir_b",40,.78,-18,true]]:
		w.gprop(q[0],q[1],-10,q[2],q[3],q[4],.009 if q[0].begins_with("fir") else 0.0)
	strew(w,-380,3440,11,190,STREET,INF,1.0)
	for q in [[1182,-262,130,430,.42],[1564,-262,120,420,.40],[2651,-262,130,420,.44]]:
		windowlight(w,q[0],w.gy(q[0])+q[1],q[2],q[3],q[4],.42)
static func wood(w: World) -> void:
	yard(w,"g_wild",3380,5060)
	yard(w,"g_wild",5850,6900)
	strew(w,3520,4960,21,150)
	strew(w,5960,6680,22,150)
static func graves(w: World) -> void:
	## the churchyard: nobody dug these in a line. Some stand by the road, most of them further back, and the ground has moved under all of them
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var K := ["grave_a","grave_c","grave_a","grave_b","grave_c"]
	var last := -1
	for row in [[-18,.58,150.0],[-17,.66,170.0],[-15,.76,200.0],[-9,.90,250.0]]:
		var x: float = 6730.0+r.randf()*90.0
		while x < 8140.0:
			var n := r.randi()%K.size()
			if n == last:
				n = (n+1)%K.size()
			last = n
			if not (row[0] == -9 and (absf(x-6862.0) < 90.0 or absf(x-7545.0) < 95.0 or absf(x-8010.0) < 100.0)):
				var s := w.gprop(K[n],x,r.randf_range(-12,6)+(10.0 if row[0] != -9 else -4.0),float(row[1])*r.randf_range(.84,1.10),row[0],r.randf() < .5)
				s.rotation = r.randfn(0,.045)
			x += float(row[2])*r.randf_range(.45,1.75)
	w.gprop("grave_d",7330,w.seat("grave_d",1.12),1.12,-16)          # stone angels keep the graves
	w.gprop("grave_d",6862,w.seat("grave_d",.92),.92,-9)
	w.gprop("grave_d",7545,w.seat("grave_d",1.0),1.0,-9,true)
	for q in [[6905,4,61],[7590,6,62],[8050,5,63]]:
		wax(w,q[0],q[1],q[2],.40)
static func chapel(w: World) -> void:
	yard(w,"g_wild",6780,8740,1.05)
	# a wall goes round the dead, as far as it still stands
	for q in [["wall_low",6880,.86,-18,false],["wall_low",7440,.90,-18,true],["wall_low",7930,.88,-18,false],["tomb",7075,.98,-16,false],["tomb",7800,.86,-17,true],["fence_iron",6700,.98,-12,false],["fence_iron",7215,.92,-12,true],["fir_c",7330,.92,-18,false],["fir_b",7980,.86,-18,true],["fir_a",8640,1.0,-17,false]]:
		w.gprop(q[0],q[1],-8,q[2],q[3],q[4],.009 if q[0].begins_with("fir") else 0.0)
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
static func breach(w: World, x: float, y: float, r: float, sd: int, floor_y := INF, z := -18) -> void:
	## a place where the wall gave way: darkness, the stones that still hold round it, and the ones that do not
	var q := RandomNumberGenerator.new()
	q.seed = sd
	var c := ColorRect.new()
	c.size = Vector2(r,r)*3.1
	c.position = Vector2(x,y)-c.size*.5
	c.material = FX.mat("breach",{"at":Vector2(x,y),"r":r,"seed":q.randf()*9.0})
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.light_mask = 0
	c.z_index = z
	w.dress(x).add_child(c)
	if floor_y != INF:
		for i in 5:
			stone(w,["rubble","rocks_b","rocks_a"][i%3],x+q.randfn(0,r*.7),floor_y-q.randf_range(2,26),q.randf_range(.14,.52)*(1.0 if i > 0 else 1.5),-11,q.randf_range(.2,.45),q.randf_range(-.25,.25),1.0,q.randf() < .5)
		damp(w,x,floor_y-6.0,r*2.4,.7,-12)
static func near(w: World, zone: String, x0: float, x1: float, tx: String, sd: int, dark := .30, off := NB, things := ["rubble","rocks_a","rocks_b"]) -> void:
	## the broken floor between us and her: rubble, a pillar now and then, all of it only a shape
	var keep_ := w.lay_z
	w.lay_z = zone
	var N := w.layer(1.10,31,1.05)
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
		var s := w.root(N,1.10,n,x,w.bank_y(x,off,1.05)+r.randf_range(4,26),sc,{"fog":.06,"fog_col":Color(.030,.040,.062),"bright":.38,"lod":.4,"rim":.40},r.randf() < .5)
		s.rotation = r.randf_range(-.16,.16)
		x += r.randf_range(90,340)
	w.bank(N,1.10,x0,x1,off,1.05,tx,dark,1.0)
static func hall(w: World, zone: String, x0: float, x1: float, sd: int, tx := "g_crypt", ny := INF, gain := 1.0, st := 170.0) -> void:
	strew(w,x0,x1,sd,st,STREET,ny,gain)
	near(w,zone,x0-60.0,x1+60.0,tx,sd+9)
static func nets(w: World, L: Array) -> void:
	## webs only where two things meet: [corner x, corner y, size, which way it runs]
	for q in L:
		web(w,q[0],q[1],q[2],q[3],1.0,q[4] if q.size() > 4 else -6,.9)
static func wax(w: World, x: float, n: int, sd: int, light := .42) -> void:
	## candles on the floor, at the foot of the wall
	var g := w.gy(x)
	damp(w,x,g-27.0,26.0+13.0*n,.65,-2)
	Candles.at(w,x,g-29.0,n,sd,light,-2)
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
	hall(w,"crypt",19960,21980,41)
	hall(w,"crypt",22290,24600,42)
	nets(w,[[23104,-306,62,1.0],[23536,-262,62,-1.0],[23874,-306,62,1.0]])
	for q in [[20260,-300,120,1],[21130,-420,150,2],[22230,-360,110,3],[23420,-520,140,4],[24330,-430,120,5]]:
		breach(w,q[0],q[1],q[2],q[3],w.gy(q[0]))
	for q in [[20120,-6,5,11],[21560,-4,7,12],[22740,-4,4,13],[24170,-6,6,14],[24420,-6,5,15]]:
		wax(w,q[0],q[2],q[3],.45)
	for q in [[20900,-900,230,900,.10,.42],[21800,-900,300,900,.06,.38],[23250,-900,260,900,-.05,.40]]:
		w.shaft(w,q[0],q[1],q[2],q[3],q[4],q[5],-4,Color(.55,.70,1.0))
static func cistern(w: World) -> void:
	hall(w,"cistern",34040,34700,51)
	hall(w,"cistern",35710,38740,52)
	for q in [[34340,-430,140,21],[34620,-300,90,22],[38420,-460,130,23]]:
		breach(w,q[0],q[1],q[2],q[3],0.0)
	for q in [[34560,-4,5,31],[36120,-4,4,32],[37330,-4,6,33],[38330,-4,5,34]]:
		wax(w,q[0],q[2],q[3])
	for q in [[35050,-900,240,900,.08,.40],[37680,-900,300,900,-.06,.45]]:
		w.shaft(w,q[0],q[1],q[2],q[3],q[4],q[5],-4,Color(.50,.68,1.0))
static func under(w: World, R: float) -> void:
	hall(w,"under",R+40,R+1000,61)
	hall(w,"under",R+3580,R+5520,62)
	for q in [[420,-330,120,41],[4460,-520,150,42],[5080,-420,120,43]]:
		breach(w,R+q[0],q[1],q[2],q[3],w.gy(R+q[0]))
	for q in [[760,-4,5,44],[3720,-4,5,45],[4180,-4,9,46],[5200,-4,6,47]]:
		wax(w,R+q[0],q[2],q[3],.40)
static func redhouse(w: World, C: float) -> void:
	hall(w,"castle",C+40,C+2660,81,"g_crypt",INF,1.05,150)
	hall(w,"castle",C+2740,C+3400,82)
	for q in [[140,760],[860,1340],[1500,2060],[2180,2400]]:
		carpet(w,C+q[0],C+q[1])
	for q in [[560,-560,150,1],[1440,-640,170,2],[2560,-420,140,3],[2320,-680,120,4]]:
		breach(w,C+q[0],q[1],q[2],q[3],w.gy(C+q[0]))
	for x in [670,2210]:   # it runs out of the wall
		breach(w,C+x,-770,95,int(x))
	# the house keeps its candles burning for somebody. They stand wherever there was room
	for q in [[160,6,11],[470,9,12],[905,12,13],[1330,7,14],[1560,5,15],[1780,12,16],[2150,8,17],[2560,9,18],[2800,6,19],[3330,7,20]]:
		wax(w,C+q[0],q[1],q[2],.60)
static func rooms(w: World) -> void:
	for q in [[27020,28980,71],[30020,31980,72]]:
		var x0: float = q[0]
		var x1: float = q[1]
		for k in 5:
			web(w,[x0+16,x1-16,x0+16,x1-16,(x0+x1)*.5-300][k],[-930.0,-930.0,-458.0,-458.0,-458.0][k],[220,190,170,210,130][k],[1.0,-1.0,1.0,-1.0,1.0][k],1.0,-8,.9)
	for q in [[27325,-714,3,1],[28098,-203,3,2],[31285,-714,3,5],[31388,-203,3,6]]:
		Candles.at(w,q[0],q[1],q[2],q[3],.34,-7)
static func roof(w: World, R: float) -> void:
	## the terrace between the towers: battlements that lost some of their teeth, and behind them the slates and spires of the whole house
	for i in 2:
		var b := w.prop("battle",R+560.0+i*1280.0,-1488.0,1.0,-9,false,0.0,1.0)
		b.material = w.litm(0.0,1.0,.05)
	for q in [["spire_a",300,.92,-14,false],["spire_b",905,.96,-15,false],["spire_a",1500,.80,-15,true],["spire_b",1830,.86,-16,true],["spire_a",1210,.60,-17,true],["spire_a",40,.62,-17,false],["spire_a",690,.50,-18,false]]:
		var s := w.prop(q[0],R+q[1],-1440.0+(18.0+q[3])*-14.0,q[2],q[3],q[4],0.0,.95)
		w.emis(q[0],s,.9,.10)
	strew(w,R+40,R+1880,91,170,STREET,INF,.95)
	near(w,"roof",R-60,R+1960,"g_village",92,.34,NB+6.0,["rubble","rocks_b","rocks_a"])
static func ice(w: World) -> void:
	## the lake runs back into the night. What was frozen into it stands at every distance
	yard(w,"g_ice",9760,16900,1.0,300.0,-4,34.0)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var K := ["rocks_a","log","tree_c","rocks_b","stump","tree_a","rocks_a","tree_e"]
	var last := ""
	var x := 10150.0
	while x < 16200.0:
		var n: String = K[r.randi()%K.size()]
		if n == last:
			n = K[(K.find(n)+3)%K.size()]
		last = n
		var t := r.randf_range(.16,.86)
		var sc := lerpf(.62,.24,t)*r.randf_range(.8,1.15)
		var y := -480.0+34.0-300.0*t
		var s := w.prop(n,x,y,sc,-3,r.randf() < .5,.006 if n.begins_with("tree") else 0.0,.9,true)
		s.material.set_shader_parameter("haze",.10+.38*t)
		s.material.set_shader_parameter("bury",.10)
		for q in [s,damp(w,x,y-6.0,float(w.meta(n).w)*absf(s.scale.x)*(.4 if n.begins_with("tree") else .8),.45,-3)]:
			w.par.append([q,x,.012+.105*t])
		x += r.randf_range(140,620)
static func lake(w: World) -> void:
	yard(w,"g_snow",8660,9990,1.0)
	strew(w,8780,9860,95,170,STONES,INF,1.0)
