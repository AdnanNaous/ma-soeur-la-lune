extends SceneTree
## Android export staging only. The pinned Godot 4.6 CTEX v1 container embeds one
## RIFF WebP payload for disk-lossless textures. Preserve the already-authored
## compressed stream instead of re-encoding its decoded pixels. No game code,
## source image, resource path, dimensions, mipmap flags or GPU format changes.
const HEADER := 56
const WEBP_FORMAT := 2
const VERSION := 1
var failure := ""
func _initialize() -> void:
	call_deferred("run")
func report_error(message: String) -> void:
	failure = message
	push_error(message)
func hash_bytes(data: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish().hex_encode()
func eligible(name: String) -> bool:
	return name.ends_with(".webp") and (name.begins_with("load_") or name.begins_with("ls_") or name.begins_with("still_"))
func write_file(path: String, bytes: PackedByteArray) -> bool:
	var out := FileAccess.open(path,FileAccess.WRITE)
	if not out:
		return false
	out.store_buffer(bytes)
	out.close()
	return true
func verify_one(name: String) -> Dictionary:
	var src := "res://tex/"+name
	var config := ConfigFile.new()
	if config.load(src+".import") != OK or config.get_value("remap","importer","") != "texture" or config.get_value("remap","type","") != "CompressedTexture2D":
		report_error("Unexpected source import: "+src)
		return {}
	var must := {"compress/mode":0,"mipmaps/generate":false,"detect_3d/compress_to":0,"process/size_limit":0,"process/fix_alpha_border":false,"process/premult_alpha":false,"process/normal_map_invert_y":false,"process/channel_remap/red":0,"process/channel_remap/green":1,"process/channel_remap/blue":2,"process/channel_remap/alpha":3}
	for key in must:
		if config.get_value("params",key,null) != must[key]:
			report_error("Unsupported transform for "+src+": "+key)
			return {}
	var cache := str(config.get_value("remap","path",""))
	var dest: Array = config.get_value("deps","dest_files",[])
	if not cache.begins_with("res://.godot/imported/"+name+"-") or not cache.ends_with(".ctex") or config.get_value("deps","source_file","") != src or dest.size()!=1 or dest[0]!=cache:
		report_error("Unexpected remap destination: "+src)
		return {}
	var old := FileAccess.get_file_as_bytes(cache)
	var raw := FileAccess.get_file_as_bytes(src)
	if old.size()<HEADER or old.slice(0,4).get_string_from_ascii() != "GST2" or old.decode_u32(4) != VERSION or old.decode_u32(36) != WEBP_FORMAT or old.decode_u32(44)!=0 or old.decode_u32(16)&(1<<23) or old.decode_u32(52)!=old.size()-HEADER:
		report_error("CTEX header/format/mipmap/length mismatch: "+src)
		return {}
	if raw.size()<12 or raw.slice(0,4).get_string_from_ascii()!="RIFF" or raw.slice(8,12).get_string_from_ascii()!="WEBP" or raw.decode_u32(4)+8!=raw.size():
		report_error("Unsupported WebP RIFF: "+src)
		return {}
	var authored := Image.new()
	var imported := Image.new()
	if authored.load_webp_from_buffer(raw)!=OK or imported.load_webp_from_buffer(old.slice(HEADER))!=OK:
		report_error("Godot WebP decode failed: "+src)
		return {}
	var fmt := old.decode_u32(48)
	var wh := Vector2i(old.decode_u16(40),old.decode_u16(42))
	if authored.get_size()!=wh or imported.get_size()!=wh or Vector2i(old.decode_u32(8),old.decode_u32(12))!=wh or fmt not in [Image.FORMAT_L8,Image.FORMAT_LA8,Image.FORMAT_RGB8,Image.FORMAT_RGBA8]:
		report_error("CTEX dimensions/format mismatch: "+src)
		return {}
	authored.convert(fmt)
	imported.convert(fmt)
	if authored.get_data()!=imported.get_data():
		report_error("Decoded pixel/alpha mismatch: "+src)
		return {}
	var md5_path := cache.trim_suffix(".ctex")+".md5"
	var md5_text := FileAccess.get_file_as_string(md5_path)
	var old_md5 := FileAccess.get_md5(cache)
	var source_md5 := FileAccess.get_md5(src)
	if md5_text.count("source_md5=\""+source_md5+"\"")!=1 or md5_text.count("dest_md5=\""+old_md5+"\"")!=1:
		report_error("Import MD5 metadata mismatch: "+src)
		return {}
	var row := {"source":src,"cache":cache,"metadata":md5_path,"old_md5":old_md5,"source_sha256":FileAccess.get_sha256(src),"source_sidecar_sha256":FileAccess.get_sha256(src+".import"),"before_bytes":old.size(),"after_bytes":HEADER+raw.size(),"decoded_sha256":hash_bytes(authored.get_data()),"size":[wh.x,wh.y],"format":fmt}
	# An already efficient lossless source may be larger than Godot's encoding.
	# Keep the original cache when repack would not reduce bytes.
	row["replaced"] = row.after_bytes < row.before_bytes
	return row
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var manifest_path := ""
	var local_test := "--allow-newer-test-engine" in args
	for arg in args:
		if arg.begins_with("--manifest="):
			manifest_path = arg.trim_prefix("--manifest=")
	var v := Engine.get_version_info()
	if manifest_path.is_empty() or v.major!=4 or (not local_test and (v.minor!=6 or v.patch!=3)):
		report_error("Requires pinned Godot 4.6.3 and --manifest=PATH (newer engine only in isolated local tests)")
		quit(2)
		return
	var names := DirAccess.get_files_at("res://tex")
	var rows: Array[Dictionary] = []
	for name in names:
		if eligible(name):
			var row := verify_one(name)
			if row.is_empty():
				quit(2)
				return
			rows.append(row)
	if rows.is_empty():
		report_error("No approved source WebPs found")
		quit(2)
		return
	var total_before := 0
	var total_after := 0
	var count := 0
	# Every candidate was proven pixel-identical before any cache write.
	for row in rows:
		total_before += row.before_bytes
		if row.replaced:
			var old := FileAccess.get_file_as_bytes(row.cache)
			var raw := FileAccess.get_file_as_bytes(row.source)
			if FileAccess.get_md5(row.cache)!=row.old_md5 or hash_bytes(raw)!=row.source_sha256:
				report_error("Cache or source changed after verification")
				quit(2)
				return
			var out := old.slice(0,HEADER)
			out.encode_u32(52,raw.size())
			out.append_array(raw)
			if not write_file(row.cache+".stage",out) or DirAccess.rename_absolute(ProjectSettings.globalize_path(row.cache+".stage"),ProjectSettings.globalize_path(row.cache)) != OK:
				report_error("Cache rewrite failed: "+row.cache)
				quit(2)
				return
			var old_meta := FileAccess.get_file_as_string(row.metadata)
			var new_md5 := FileAccess.get_md5(row.cache)
			var new_meta := old_meta.replace("dest_md5=\""+row.old_md5+"\"","dest_md5=\""+new_md5+"\"")
			if new_meta==old_meta or not write_file(row.metadata,new_meta.to_utf8_buffer()):
				report_error("Import MD5 refresh failed")
				quit(2)
				return
			count += 1
		row.cache_sha256 = FileAccess.get_sha256(row.cache)
		row.after_bytes = FileAccess.get_file_as_bytes(row.cache).size()
		total_after += row.after_bytes
		if FileAccess.get_sha256(row.source)!=row.source_sha256 or FileAccess.get_sha256(row.source+".import")!=row.source_sidecar_sha256:
			report_error("Authored source or remap metadata changed unexpectedly")
			quit(2)
			return
	var result := {"engine":v.string,"files_checked":rows.size(),"files_replaced":count,"before_bytes":total_before,"after_bytes":total_after,"saving_bytes":total_before-total_after,"entries":rows}
	if not write_file(manifest_path,(JSON.stringify(result,"  ")+"\n").to_utf8_buffer()):
		report_error("Cannot write audit manifest")
		quit(2)
		return
	print("WEBP_CACHE_CHECKS=",rows.size()," EXACT_DECODE_MATCHES=",rows.size()," REPLACED=",count," SAVED_BYTES=",total_before-total_after)
	quit(0)
