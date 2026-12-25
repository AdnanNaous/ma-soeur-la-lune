class_name Lens extends ColorRect
## The glass between player and story. Blood and frost gather on it; the player's finger wipes it clean.
## The mask is kept as the exact bytes the texture needs, so an update is one small upload instead of a 9000-step loop.
const W := 80
const H := 45
const K := W/128.0
var img: Image
var tx: ImageTexture
var d := PackedByteArray()
var dirty := true
var frost_on := false
var t := 0.0
var wiped := 0.0
var tip := false
var row := 0
var edge := PackedFloat32Array()
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.resize(W*H*2)
	for j in H:
		for i in W:
			var ex := absf(i-W/2.0)/(W/2.0)
			var ey := absf(j-H/2.0)/(H/2.0)
			edge.append(((maxf(ex,ey)*.75+ex*ey*.5)-.42)*1.15*255.0)
	img = Image.create(W,H,false,Image.FORMAT_RG8)
	tx = ImageTexture.create_from_image(img)
	material = FX.mat("lens",{"mask":tx})
	resized.connect(func(): (material as ShaderMaterial).set_shader_parameter("asp",size.x/maxf(1,size.y)))
func splat(x0: float, y0: float, r0: float, a: float) -> void:
	## coordinates in the original 128x72 space
	var x := x0*K
	var y := y0*K
	var r := r0*K
	for j in range(maxi(0,int(y-r*1.3)),mini(H,int(y+r*1.3)+1)):
		for i in range(maxi(0,int(x-r)),mini(W,int(x+r)+1)):
			var q := Vector2(i-x,(j-y)*.9).length()/r
			if q < 1:
				var k := (j*W+i)*2
				d[k] = mini(255,d[k]+int(255.0*a*(1.0-q*q)))
	dirty = true
func rim(side: int, amt: float) -> void:
	## blood soaks in from the frame of the glass; it never dots the middle of the view
	for i in 9:
		var u := randf()
		var x := 0.0
		var y := 0.0
		match side:
			0:
				x = -2.0
				y = u*72.0
			1:
				x = 130.0
				y = u*72.0
			2:
				x = u*128.0
				y = -2.0
			_:
				x = u*128.0
				y = 74.0
		splat(x,y,randf_range(6,13)*(.55+amt*.6),randf_range(.45,.85))
func blood(amt := .5) -> void:
	rim(randi()%2,amt*.55)
	if amt > .6:
		rim(2+randi()%2,amt*.45)
	if not G.cfg.wiped and G.cfg.tips and G.main.playing:
		G.cfg.wiped = true
		G.save_cfg()
		G.main.hud.hint("Wipe the blood from the glass with your finger","hand")
func smear(both: bool) -> void:
	rim(0 if randf() < .5 else 1,1.0)
	if both:
		rim(0,.9)
		rim(1,.9)
func wipe(uv: Vector2, r0 := 7.0) -> void:
	var x := uv.x*W
	var y := uv.y*H
	var r := r0*K
	var any := 0
	for j in range(maxi(0,int(y-r*1.2)),mini(H,int(y+r*1.2)+1)):
		for i in range(maxi(0,int(x-r)),mini(W,int(x+r)+1)):
			var q := Vector2(i-x,j-y).length()/r
			if q < 1:
				var k := (j*W+i)*2
				var g := 1.0-minf(1.0,(1.0-q*q)*1.3)
				any += d[k]
				d[k] = int(d[k]*g)
				d[k+1] = int(d[k+1]*g)
	if any > 60:
		dirty = true
		wiped += any/255.0
		if wiped > 6.0:
			wiped = 0.0
			Snd.play("wipe",-9,1.0,.2)
			FX.buzz(6,.12)
func clear() -> void:
	d.fill(0)
	dirty = true
func frost(v: float) -> void:
	for k in W*H:
		d[k*2+1] = int(v*255)
	dirty = true
func _process(dt: float) -> void:
	t += dt
	if t > .066:
		t = 0
		var up := 0
		for n in 6:
			row = (row+1)%H
			var j := H-1-row
			for i in W:
				var c := j*W+i
				var k := c*2
				var b := d[k]
				if b > 0:
					if j < H-1 and b > 190 and (i*7+j)%5 == 0:
						d[k+W*2] = mini(255,d[k+W*2]+56)
					d[k] = maxi(0,b-26)
					up += 1
				var f := d[k+1]
				if frost_on:
					if f < edge[c]:
						d[k+1] = mini(255,f+3)
						up += 1
				elif f > 0:
					d[k+1] = maxi(0,f-14)
					up += 1
		if up > 0:
			dirty = true
	if dirty:
		dirty = false
		img.set_data(W,H,false,Image.FORMAT_RG8,d)
		tx.update(img)
