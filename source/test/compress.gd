extends SceneTree
## What the phone formats do to the pictures: every sheet is packed as ASTC 4x4, ASTC 8x8 and ETC2 and unpacked again, and compared with the master.
##   godot --headless --path project --script ../source/test/compress.gd [-- ch_margaux tree_b ...]
## colour: PSNR where something is drawn. edge: PSNR of the transparency along the outline. relief: how far a normal turns, in degrees
const LIST := ["ch_margaux","ch_shade","ch_keeper","tree_b","fg_canopy_a","house_a","po_elodie","s_two_1","g_forest"]
func piece(im: Image) -> Image:
	## the busiest 1024x1024 of it
	var W := mini(1024,im.get_width()/8*8)
	var H := mini(1024,im.get_height()/8*8)
	var best := Rect2i(0,0,W,H)
	var bv := -1.0
	var s := im.duplicate() as Image
	s.resize(maxi(1,im.get_width()/32),maxi(1,im.get_height()/32),Image.INTERPOLATE_BILINEAR)
	for gy in 5:
		for gx in 5:
			var x := int((im.get_width()-W)*gx/4.0)/8*8
			var y := int((im.get_height()-H)*gy/4.0)/8*8
			var v := 0.0
			for j in range(y/32,(y+H)/32):
				for i in range(x/32,(x+W)/32):
					var a := s.get_pixel(mini(i,s.get_width()-1),mini(j,s.get_height()-1)).a
					v += a*(1.0-a)*4.0+a*.2
			if v > bv:
				bv = v
				best = Rect2i(x,y,W,H)
	return im.get_region(best)
func psnr(e: float, n: float) -> float:
	return 99.0 if n <= 0.0 or e <= 0.0 else 10.0*log(65025.0/(e/n))/log(10.0)
func _init() -> void:
	var L := Array(OS.get_cmdline_user_args())
	if L.is_empty():
		for n in LIST:
			L.append_array([n,n+"_n"])
	print("PACK %-16s %-16s %6s %8s %8s %9s %9s %8s" % ["picture","format","bits","colour","edge","relief","worst 5%","glow"])
	for n in L:
		var p := "res://tex/%s.png" % n
		if not FileAccess.file_exists(p):
			continue
		var m := Image.new()
		if m.load_png_from_buffer(FileAccess.get_file_as_bytes(p)) != OK:
			continue
		m.convert(Image.FORMAT_RGBA8)
		m = piece(m)
		var nrm: bool = n.ends_with("_n")
		for f in [["ASTC 4x4",Image.COMPRESS_ASTC,Image.ASTC_FORMAT_4x4,8.0],["ASTC 8x8",Image.COMPRESS_ASTC,Image.ASTC_FORMAT_8x8,2.0],["ETC2",Image.COMPRESS_ETC2,Image.ASTC_FORMAT_4x4,8.0],["half size",-1,0,2.0],["half, seen small",-2,0,2.0],["8x8, seen small",-3,0,2.0]]:
			var c := m.duplicate() as Image
			var ref := m
			if f[1] <= -2:       # on a small screen a figure covers half as many pixels: which of the two that need 2 bits looks better there?
				ref = m.duplicate()
				ref.resize(m.get_width()/2,m.get_height()/2,Image.INTERPOLATE_BILINEAR)
				if f[1] == -2:
					c = ref.duplicate()
					c.compress(Image.COMPRESS_ASTC,Image.COMPRESS_SOURCE_GENERIC,Image.ASTC_FORMAT_4x4)
				else:            # the first mipmap of the large 8x8 picture
					c = ref.duplicate()
					c.compress(Image.COMPRESS_ASTC,Image.COMPRESS_SOURCE_GENERIC,Image.ASTC_FORMAT_8x8)
			elif f[1] == -1:       # what Battery and Low hold: ASTC 4x4 of the picture halved, drawn large again
				c.resize(m.get_width()/2,m.get_height()/2,Image.INTERPOLATE_BILINEAR)
				c.compress(Image.COMPRESS_ASTC,Image.COMPRESS_SOURCE_GENERIC,Image.ASTC_FORMAT_4x4)
			else:
				c.compress(f[1],Image.COMPRESS_SOURCE_GENERIC,f[2])
			var fm := c.get_format()
			if c.decompress() != OK:
				print("PACK ",n," ",f[0]," can not be unpacked")
				continue
			c.convert(Image.FORMAT_RGBA8)
			if f[1] == -1:
				c.resize(m.get_width(),m.get_height(),Image.INTERPOLATE_BILINEAR)
			var A := ref.get_data()
			var B := c.get_data()
			var ec := 0.0
			var nc := 0.0
			var ea := 0.0
			var na := 0.0
			var eb := 0.0
			var ang: Array = []
			var sum := 0.0
			for i in range(0,A.size(),4):
				var a := A[i+3]
				if a > 8 or nrm:
					for k in 3:
						var d := A[i+k]-B[i+k]
						ec += d*d
					nc += 3.0
				if a > 4 and a < 251:
					var d := a-B[i+3]
					ea += d*d
					na += 1.0
				if nrm:
					var x0 := A[i]/127.5-1.0
					var y0 := A[i+1]/127.5-1.0
					var x1 := B[i]/127.5-1.0
					var y1 := B[i+1]/127.5-1.0
					var z0 := sqrt(maxf(0.0,1.0-x0*x0-y0*y0))
					var z1 := sqrt(maxf(0.0,1.0-x1*x1-y1*y1))
					if z0 < .995:          # flat places say nothing
						var g := rad_to_deg(acos(clampf((x0*x1+y0*y1+z0*z1)/maxf(.001,sqrt(x0*x0+y0*y0+z0*z0)*sqrt(x1*x1+y1*y1+z1*z1)),-1.0,1.0)))
						sum += g
						if i%28 == 0:
							ang.append(g)
					var db := A[i+2]-B[i+2]
					eb += db*db
			ang.sort()
			var cnt := maxf(1.0,ang.size()*7.0)
			print("PACK %-16s %-16s %6.1f %8s %8s %9s %9s %8s   (%d)" % [n,f[0],f[3],"%.1f dB" % psnr(ec,nc) if not nrm else "-","%.1f dB" % psnr(ea,na) if na > 500 and not nrm else "-","%.1f°" % (sum/cnt) if nrm else "-","%.1f°" % ang[int(ang.size()*.95)] if nrm and ang.size() > 20 else "-","%.1f dB" % psnr(eb,A.size()/4.0) if nrm else "-",fm])
	quit()
