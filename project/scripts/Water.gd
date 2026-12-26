class_name Water extends RefCounted
## The air of this story behaves like still water. A blow, a flare, a heavy landing, a listening ear: each of them is a drop that falls into the picture.
## Soft rings run out from it, the world behind them bends, and the moon glints on their backs. Nothing is drawn: the lens itself does it (post.gdshader, `rip`).
##   Water.drop(place in the world, strength, reach in px, seconds, width of a ring in px, warm 0..1)
const MOST := 6
static var L: Array = []
static func drop(p: Vector2, k := 1.0, reach := 620.0, secs := 1.1, width := 44.0, warm := 0.0) -> void:
	if L.size() >= MOST:
		# the faintest one makes room, unless the new one is fainter still
		var w := 0
		for i in L.size():
			if now(L[i]) < now(L[w]):
				w = i
		if now(L[w]) > k:
			return
		L.remove_at(w)
	L.append({"p":p,"k":k,"r":reach,"s":secs,"w":width,"h":warm,"t":0.0,"n":randf()})
static func now(q: Dictionary) -> float:
	var u: float = q.t/q.s
	return q.k*pow(1.0-u,1.5)*smoothstep(0.0,.08,u+.02)
static func clear() -> void:
	L.clear()
## once a frame: what the lens has to know. rd is real time, so the rings also run while a blow holds the world still
static func pass_(w: World, m: ShaderMaterial, rd: float, most: int) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MOST)
	b.resize(MOST)
	var n := 0
	for i in range(L.size()-1,-1,-1):
		var q: Dictionary = L[i]
		q.t += rd
		if q.t >= q.s or w == null:
			L.remove_at(i)
			continue
		if n >= most:
			continue
		var u: float = q.t/q.s
		var c := w.to_uv(q.p)
		var z := w.cam_z/w.view.y            # px of the world -> share of the height of the picture
		var r: float = q.r*(1.0-pow(1.0-u,2.2))*z
		if c.x < -.6 or c.x > 1.6 or c.y < -1.0 or c.y > 2.0:
			continue
		a[n] = Vector4(c.x,c.y,r,now(q))
		b[n] = Vector4(maxf(.004,q.w*z*(.7+.9*u)),q.n,q.h,0)
		n += 1
	m.set_shader_parameter("rip_n",n)
	if n > 0:
		m.set_shader_parameter("rip",a)
		m.set_shader_parameter("rip2",b)
