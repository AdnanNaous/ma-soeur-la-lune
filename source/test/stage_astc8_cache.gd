extends SceneTree
# Android export staging only. Pinned 4.6.3 Image compressor; no authored file,
# normalized geometry, logical size, normal map or desktop cache is changed.
const NAMES := ["tree_a","tree_b","tree_c","tree_d","tree_e","fir_a","fir_b","fir_c",
	"fg_canopy_a","fg_canopy_b","fg_branch_a","fg_branch_b","fg_trunk","rootsv","rocks_b","tent","laundry_pole"]
const META := {"compress/mode":2,"compress/high_quality":true,"compress/normal_map":2,
	"compress/channel_pack":0,"mipmaps/generate":true,"mipmaps/limit":-1,"roughness/mode":0,
	"process/channel_remap/red":0,"process/channel_remap/green":1,"process/channel_remap/blue":2,
	"process/channel_remap/alpha":3,"process/fix_alpha_border":true,"process/premult_alpha":false,
	"process/normal_map_invert_y":false,"process/hdr_as_srgb":false,"process/hdr_clamp_exposure":false,
	"process/size_limit":0,"detect_3d/compress_to":0}
var why := ""
func fail(s: String) -> Dictionary:
	why=s
	push_error(s)
	return {}
func _initialize() -> void:
	call_deferred("run")
func level(w: int,h: int,block: int) -> int:
	return ceili(float(w)/block)*ceili(float(h)/block)*16
func chain(w: int,h: int,m: int,block: int) -> int:
	var n:=0
	for i in m+1:
		n+=level(w,h,block)
		w=maxi(4,w>>1)
		h=maxi(4,h>>1)
	return n
func write_file(p: String,b: PackedByteArray) -> bool:
	var f:=FileAccess.open(p,FileAccess.WRITE)
	if not f:
		return false
	f.store_buffer(b)
	f.close()
	return true
func multi_md5(paths: Array) -> String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for p in paths:
		var f:=FileAccess.open(str(p),FileAccess.READ)
		if not f:
			return ""
		while f.get_position()<f.get_length():
			ctx.update(f.get_buffer(mini(1048576,f.get_length()-f.get_position())))
		f.close()
	return ctx.finish().hex_encode()
func decoded_base(im: Image,block: int,logical: Vector2i) -> Image:
	var raw:=im.get_data()
	var n:=level(im.get_width(),im.get_height(),block)
	var result:=Image.create_from_data(im.get_width(),im.get_height(),false,im.get_format(),raw.slice(0,n))
	if not result or result.decompress()!=OK or result.is_compressed():
		return null
	result.convert(Image.FORMAT_RGBA8)
	result.resize(logical.x,logical.y,Image.INTERPOLATE_BILINEAR)
	return result
func metric(a: Image,b: Image,half: bool) -> Dictionary:
	var aa:=a.duplicate() as Image
	var bb:=b.duplicate() as Image
	if half:
		aa.resize(maxi(1,aa.get_width()/2),maxi(1,aa.get_height()/2),Image.INTERPOLATE_LANCZOS)
		bb.resize(aa.get_width(),aa.get_height(),Image.INTERPOLATE_LANCZOS)
	var d:=aa.get_data()
	var e:=bb.get_data()
	var u:=0
	var both:=0
	var active_error:=0.0
	var alpha_error:=0.0
	var samples:=0
	# Deterministic full pixel coverage, including transparent silhouettes.
	for i in range(0,d.size(),4):
		var da:=int(d[i+3])
		var ea:=int(e[i+3])
		samples+=1
		alpha_error+=abs(da-ea)
		if da>=128 or ea>=128:
			u+=1
			if da>=128 and ea>=128:
				both+=1
			for channel in 3:
				active_error+=abs(int(d[i+channel])*da-int(e[i+channel])*ea)
	if not u or not samples:
		return {}
	return {"alpha_iou":float(both)/u,"alpha_mae":alpha_error/(samples*255.0),
		"premult_mae_active":active_error/(u*3.0*65025.0)}
func check_one(name: String) -> Dictionary:
	var src:="res://tex/"+name+".png"
	var cfg:=ConfigFile.new()
	if cfg.load(src+".import")!=OK or cfg.get_value("remap","importer","")!="texture" or cfg.get_value("remap","type","")!="CompressedTexture2D":
		return fail("Unexpected importer: "+src)
	for key in META:
		if cfg.get_value("params",key,null)!=META[key]:
			return fail("Unexpected import transform: "+src+" "+key)
	var cache:=str(cfg.get_value("remap","path.astc",""))
	var dest: Array=cfg.get_value("deps","dest_files",[])
	if not cache.begins_with("res://.godot/imported/"+name+".png-") or not cache.ends_with(".astc.ctex") or cfg.get_value("deps","source_file","")!=src or dest.count(cache)!=1:
		return fail("Unexpected cache path: "+src)
	for path in dest:
		if not str(path).begins_with(cache.trim_suffix(".astc.ctex")+".") or not str(path).ends_with(".ctex") or not FileAccess.file_exists(str(path)):
			return fail("Unexpected destination: "+str(path))
	var old:=FileAccess.get_file_as_bytes(cache)
	if old.size()<52 or old.slice(0,4).get_string_from_ascii()!="GST2" or old.decode_u32(4)!=1 or old.decode_u32(36)!=0 or old.decode_u32(48)!=Image.FORMAT_ASTC_4x4:
		return fail("Unexpected baseline CTEX: "+src)
	var logical:=Vector2i(old.decode_u32(8),old.decode_u32(12))
	var physical:=Vector2i(old.decode_u16(40),old.decode_u16(42))
	var mips:=old.decode_u32(44)
	if logical.x<=0 or logical.y<=0 or physical.x<=0 or physical.y<=0 or mips<2 or old.size()!=52+chain(physical.x,physical.y,mips,4):
		return fail("Broken baseline mip chain: "+src)
	var mdpath:=cache.trim_suffix(".astc.ctex")+".md5"
	var mdtext:=FileAccess.get_file_as_string(mdpath)
	var oldmd:=multi_md5(dest)
	var srcmd:=FileAccess.get_md5(src)
	if oldmd.is_empty() or mdtext.count("dest_md5=\""+oldmd+"\"")!=1 or mdtext.count("source_md5=\""+srcmd+"\"")!=1:
		return fail("Import checksum mismatch: "+src)
	var source_sha:=FileAccess.get_sha256(src)
	var sidecar_sha:=FileAccess.get_sha256(src+".import")
	var source:=Image.load_from_file(ProjectSettings.globalize_path(src))
	if not source or source.is_empty() or source.get_size()!=logical:
		return fail("Unexpected authored dimensions: "+src)
	source.convert(Image.FORMAT_RGBA8)
	source.fix_alpha_edges()
	source.generate_mipmaps()
	var baseline:=source.duplicate() as Image
	if baseline.compress(Image.COMPRESS_ASTC,Image.COMPRESS_SOURCE_SRGB,Image.ASTC_FORMAT_4x4)!=OK or baseline.get_size()!=physical or baseline.get_mipmap_count()!=mips or baseline.get_data()!=old.slice(52):
		return fail("Cannot reproduce original cache exactly: "+src)
	var compact:=source.duplicate() as Image
	if compact.compress(Image.COMPRESS_ASTC,Image.COMPRESS_SOURCE_SRGB,Image.ASTC_FORMAT_8x8)!=OK or compact.get_format()!=Image.FORMAT_ASTC_8x8 or compact.get_mipmap_count()!=mips:
		return fail("Compact encoding failed: "+src)
	var extent:=compact.get_size()
	if extent!=Vector2i(ceili(float(logical.x)/8)*8,ceili(float(logical.y)/8)*8):
		return fail("Unexpected ASTC8 padding: "+src)
	var data:=compact.get_data()
	if data.size()!=chain(extent.x,extent.y,mips,8):
		return fail("Broken compact mip chain: "+src)
	# Stream.cut_of keeps >=64px and has two provisional cuts. Check every
	# possible cut down to >=16px, never arbitrary last 1px terminal sub-mips.
	var w:=extent.x
	var h:=extent.y
	var offset:=0
	var cuts:=0
	for cut in mips+1:
		if mini(w,h)<16 or mips<cut+2:
			break
		var n:=chain(w,h,mips-cut,8)
		var im:=Image.create_from_data(w,h,mips>cut,Image.FORMAT_ASTC_8x8,data.slice(offset))
		if not im or im.is_empty() or n!=data.size()-offset or im.get_data_size()!=n:
			return fail("Stream cut failed: "+src+" "+str(cut))
		# Engine computes mip count based on actual cut dimensions.
		if im.get_mipmap_count()!=mips-cut:
			return fail("Stream mip count failed: "+src)
		cuts+=1
		offset+=level(w,h,8)
		w=maxi(4,w>>1)
		h=maxi(4,h>>1)
	var a:=decoded_base(baseline,4,logical)
	var b:=decoded_base(compact,8,logical)
	if not a or not b:
		return fail("Base level decode failed: "+src)
	var full:=metric(a,b,false)
	var half:=metric(a,b,true)
	if full.is_empty() or half.is_empty():
		return fail("Missing visible art: "+src)
	var row:={"source":src,"cache":cache,"source_sha256":source_sha,"sidecar_sha256":sidecar_sha,
		"before_bytes":old.size(),"after_bytes":old.size(),"before_sha256":FileAccess.get_sha256(cache),
		"logical":[logical.x,logical.y],"physical_before":[physical.x,physical.y],
		"physical_after":[extent.x,extent.y],"mips":mips,"stream_cuts":cuts,
		"full":full,"half":half,"replaced":false}
	# Tight alpha and premultiplied RGB limits on actual opaque silhouettes.
	# Per-asset fail closed: original unchanged whenever quality is insufficient.
	if full.alpha_iou<0.965 or full.premult_mae_active>0.025 or full.alpha_mae>0.012 or half.alpha_iou<0.980 or half.premult_mae_active>0.015 or half.alpha_mae>0.008:
		row.cache_sha256=row.before_sha256
		return row
	var replacement:=old.slice(0,52)
	replacement.encode_u16(40,extent.x)
	replacement.encode_u16(42,extent.y)
	replacement.encode_u32(48,Image.FORMAT_ASTC_8x8)
	replacement.append_array(data)
	if replacement.size()>=old.size():
		return fail("Not smaller: "+src)
	var temp:=cache+".stage.ctex"
	if FileAccess.file_exists(temp) or not write_file(temp,replacement):
		return fail("Cannot write temporary cache: "+src)
	var loaded:=CompressedTexture2D.new()
	if loaded.load(temp)!=OK or Vector2i(loaded.get_size())!=logical:
		return fail("Godot CTEX loader changed logical dimensions: "+src)
	loaded=null
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(cache))!=OK:
		return fail("Atomic cache replacement failed: "+src)
	var newmd:=multi_md5(dest)
	if newmd.is_empty() or newmd==oldmd or not write_file(mdpath,mdtext.replace("dest_md5=\""+oldmd+"\"","dest_md5=\""+newmd+"\"").to_utf8_buffer()):
		return fail("Cannot update combined cache MD5: "+src)
	if FileAccess.get_sha256(src)!=source_sha or FileAccess.get_sha256(src+".import")!=sidecar_sha or FileAccess.get_file_as_bytes(cache)!=replacement:
		return fail("Authored source or remap mutated: "+src)
	row.replaced=true
	row.after_bytes=replacement.size()
	row.cache_sha256=FileAccess.get_sha256(cache)
	return row
func run() -> void:
	var version:=Engine.get_version_info()
	var args:=OS.get_cmdline_user_args()
	var manifest:=""
	var names:=NAMES.duplicate()
	for arg in args:
		if arg.begins_with("--manifest="):
			manifest=arg.trim_prefix("--manifest=")
		# Fixture-only, requires explicit allow-listed single name.
		if arg.begins_with("--fixture="):
			var name:=arg.trim_prefix("--fixture=")
			if not NAMES.has(name):
				quit(2)
				return
			names=[name]
	if manifest.is_empty() or version.major!=4 or version.minor!=6 or version.patch!=3:
		quit(2)
		return
	var rows: Array[Dictionary]=[]
	var before:=0
	var after:=0
	var replaced:=0
	for name in names:
		var row:=check_one(name)
		if row.is_empty():
			quit(1)
			return
		rows.append(row)
		before+=row.before_bytes
		after+=row.after_bytes
		if row.replaced:
			replaced+=1
		print("ASTC8 ",name," replaced=",row.replaced," saving=",row.before_bytes-row.after_bytes," full=",row.full," half=",row.half)
	var report:={"engine":version.string,"entries":rows,"before_bytes":before,"after_bytes":after,"saving_bytes":before-after,"files_replaced":replaced}
	if not write_file(manifest,(JSON.stringify(report,"  ")+"\n").to_utf8_buffer()):
		quit(1)
		return
	print("ASTC8_CACHE_CHECKS=",rows.size()," REPLACED=",replaced," SAVED_BYTES=",before-after)
	quit(0)
