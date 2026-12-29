extends SceneTree
## Validate actual staged Android caches and every usable retained mip cut.
func level_bytes(w:int,h:int,fmt:int)->int:
	var b:=8 if fmt==Image.FORMAT_ASTC_8x8 else 4
	return ceili(float(w)/b)*ceili(float(h)/b)*16
func _initialize()->void:
	var doc=JSON.parse_string(FileAccess.get_file_as_string("res://data/mobile_lite_tail.json"))
	if not doc is Dictionary or not doc.get("entries") is Dictionary or doc.entries.size()!=117:
		quit(1);return
	var checks:=0
	for n in doc.entries:
		var e:Dictionary=doc.entries[n]
		var path:String=e.cache
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_buffer(4).get_string_from_ascii()!="GST2" or f.get_length()!=int(e.bytes):
			push_error("Lite actual cache missing "+n);quit(1);return
		var t:=CompressedTexture2D.new()
		if t.load(path)!=OK or Vector2i(t.get_size())!=Vector2i(e.logical[0],e.logical[1]):
			push_error("Lite logical dimensions invalid "+n);quit(1);return
		f.seek(40)
		var w:=f.get_16();var h:=f.get_16();var m:=f.get_32();var fmt:=f.get_32();var offset:=52
		for cut in m+1:
			if mini(w,h)<16 or m<cut+2:break
			f.seek(offset)
			var data:=f.get_buffer(f.get_length()-offset)
			var im:=Image.create_from_data(w,h,m>cut,fmt,data)
			if not im or im.is_empty() or im.get_data_size()!=data.size() or im.get_mipmap_count()!=m-cut:
				push_error("Lite actual mip read invalid "+n);quit(1);return
			checks+=1
			offset+=level_bytes(w,h,fmt);w=maxi(4,w>>1);h=maxi(4,h>>1)
	print("LITE_NATIVE_ACTUAL_CUTS=",checks," FAILURES=0 FILES=",doc.entries.size())
	quit(0)
