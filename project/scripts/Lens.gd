class_name Lens extends ColorRect
## The glass between player and story. Blood and frost gather on it; the player's finger wipes it clean.
const W := 128
const H := 72
var img: Image
var tx: ImageTexture
var b := PackedFloat32Array()
var f := PackedFloat32Array()
var dirty := true
var frost_on := false
var t := 0.0
var wiped := 0.0
var tip := false
var total := 0.0
var row := 0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.resize(W*H)
	f.resize(W*H)
	img = Image.create(W,H,false,Image.FORMAT_RG8)
	tx = ImageTexture.create_from_image(img)
	material = FX.mat("lens",{"mask":tx})
func splat(x: float, y: float, r: float, a: float) -> void:
	for j in range(maxi(0,int(y-r*1.3)),mini(H,int(y+r*1.3)+1)):
		for i in range(maxi(0,int(x-r)),mini(W,int(x+r)+1)):
			var d := Vector2(i-x,(j-y)*.9).length()/r
			if d < 1:
				b[j*W+i] = minf(1.0,b[j*W+i]+a*(1.0-d*d))
	dirty = true
	total += a
func blood(amt := .5) -> void:
	for i in int(5+amt*12):
		var e := randf()*TAU
		var q := randf_range(.62,1.05)
		splat(W/2.0+cos(e)*W*.52*q, H/2.0+sin(e)*H*.55*q, randf_range(2,9)*(.6+amt), randf_range(.5,1.0))
	if not tip and G.cfg.tips and G.main.playing:
		tip = true
		G.main.hud.hint("Wipe the blood from the glass with your finger","hand")
func smear(both: bool) -> void:
	for s in ([-1,1] if both else [1]):
		var cx = W/2.0+s*randf_range(26,40)
		var cy := H*randf_range(.36,.55)
		splat(cx,cy,7,1.0)
		for k in 4:
			var a := -PI/2+(k-1.5)*.32
			for u in 5:
				splat(cx+cos(a)*(6+u*2.6),cy+sin(a)*(6+u*2.6),2.5,.8)
		for u in 9:
			splat(cx+(randf()-.5)*8,cy+8+u*2.4,3.2,.55)
func wipe(uv: Vector2, r := 7.0) -> void:
	var x := uv.x*W
	var y := uv.y*H
	var any := 0.0
	for j in range(maxi(0,int(y-r*1.2)),mini(H,int(y+r*1.2)+1)):
		for i in range(maxi(0,int(x-r)),mini(W,int(x+r)+1)):
			var d := Vector2(i-x,j-y).length()/r
			if d < 1:
				var k := j*W+i
				var q := minf(1.0,(1.0-d*d)*1.3)
				any += b[k]*q
				b[k] *= 1.0-q
				f[k] *= 1.0-q
	if any > .4:
		dirty = true
		wiped += any
		if wiped > 14.0:
			wiped = 0.0
			Snd.play("wipe",-9,1.0,.2)
			FX.buzz(6,.12)
func clear() -> void:
	b.fill(0)
	f.fill(0)
	dirty = true
func _process(dt: float) -> void:
	t += dt
	if t > .05:
		t = 0
		var fr := frost_on
		for n in 9:
			row = (row+1)%H
			var j := H-1-row
			for i in W:
				var k := j*W+i
				if b[k] > .002:
					if j < H-1 and b[k] > .75 and (i*7+j)%5 == 0:
						b[k+W] = minf(1.0,b[k+W]+.22)
					b[k] = maxf(0,b[k]-.012)
					dirty = true
				var ex := absf(i-W/2.0)/(W/2.0)
				var ey := absf(j-H/2.0)/(H/2.0)
				var e := maxf(ex,ey)*.75+ex*ey*.5
				if fr and f[k] < (e-.42)*1.15:
					f[k] += .010
					dirty = true
				elif not fr and f[k] > 0:
					f[k] = maxf(0,f[k]-.05)
					dirty = true
	if dirty:
		dirty = false
		var d := PackedByteArray()
		d.resize(W*H*2)
		for k in W*H:
			d[k*2] = int(clampf(b[k],0,1)*255)
			d[k*2+1] = int(clampf(f[k],0,1)*255)
		img.set_data(W,H,false,Image.FORMAT_RG8,d)
		tx.update(img)
	(material as ShaderMaterial).set_shader_parameter("asp",size.x/maxf(1,size.y))
