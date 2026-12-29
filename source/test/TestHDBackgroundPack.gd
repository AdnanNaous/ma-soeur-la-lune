extends SceneTree
const Pack = preload("res://scripts/HDBackgroundPack.gd")
const Download = preload("res://scripts/HDBackgroundDownload.gd")
var passed := 0
var failed := 0
func check(label: String, ok: bool) -> void:
	if ok: passed += 1
	else: failed += 1
	print("HD ", "OK " if ok else "FAIL ",label)
func digest(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()
func put(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
func _initialize() -> void:
	var offer := Pack.download_offer(false,true,false,20_000_000)
	check("no implicit download",not offer.allowed)
	check("no metered auto download",not Pack.download_offer(true,false,false,20_000_000).allowed)
	check("metered explicit override",Pack.download_offer(true,false,true,20_000_000).allowed)
	check("disk space required",not Pack.download_offer(true,true,false,Pack.RAW_BYTES).allowed)
	offer = Pack.download_offer(true,true,false,Pack.RAW_BYTES*2)
	check("consent and space offer exact pinned bytes",offer.allowed and offer.bytes == Pack.RAW_BYTES)
	check("unknown name not resolved",Pack.raw_url("../mount") == "" and Pack.raw_path("../mount") == "" and Pack.part_path("player") == "")
	check("four immutable HTTPS URLs",Pack.raw_url("mount") == Pack.RAW_BASE+"mount.png" and Pack.RAW_BASE.begins_with("https://raw.githubusercontent.com/") and Pack.RAW_BASE.contains("/c91920858b1798e59200a2f526ab7f0f27088574/"))
	check("empty raw inventory incomplete",Pack.missing_files().size() == 4 and Pack.missing_bytes(Pack.missing_files()) == Pack.RAW_BYTES and not Pack.all_ready())
	check("invalid requested byte budget denied",not Pack.download_offer(true,true,false,20_000_000,-1).allowed and not Pack.download_offer(true,true,false,20_000_000,Pack.RAW_BYTES+1).allowed)
	check("no persisted complete pack no image",Pack.image_for("mount") == null)
	var dl := Download.new()
	get_root().add_child(dl)
	check("explicit consent enforced by manager",dl.start(false,true,false,40_000_000) == ERR_UNAUTHORIZED and not dl.active and dl.request == null)
	dl.free()
	var reader := Pack.new()
	check("missing pack rejected",not reader.open_verified("user://does-not-exist.zip"))
	check("remote URL rejected",not reader.open_verified("https://example.com/pack.zip"))
	check("unapproved paths rejected",reader.read_image("../mount") == null and reader.read_image("mount.png") == null and reader.read_image("player") == null)
	var f := Image.create(17,19,false,Image.FORMAT_RGBA8)
	f.fill(Color(.1,.2,.3,.5))
	var png := f.save_png_to_buffer()
	var h := digest(png)
	check("valid PNG header and digest accepted",Pack.png_matches(png,png.size(),h,17,19))
	check("wrong size rejected",not Pack.png_matches(png,png.size()+1,h,17,19))
	check("wrong digest rejected",not Pack.png_matches(png,png.size(),"0".repeat(64),17,19))
	check("wrong dimensions rejected",not Pack.png_matches(png,png.size(),h,19,17))
	check("oversized dimensions rejected",not Pack.png_matches(png,png.size(),h,8192,19))
	var bad := png.duplicate()
	bad[24] = 16
	check("wrong PNG type even with matching hash rejected",not Pack.png_matches(bad,bad.size(),digest(bad),17,19))
	bad = png.duplicate()
	bad[28] = 1
	check("interlaced PNG rejected",not Pack.png_matches(bad,bad.size(),digest(bad),17,19))
	bad = png.duplicate()
	bad[0] = 0
	check("wrong magic even with matching hash rejected",not Pack.png_matches(bad,bad.size(),digest(bad),17,19))
	check("truncated PNG rejected",not Pack.png_matches(png.slice(0,12),12,digest(png.slice(0,12)),17,19))
	put("user://garbage.zip",PackedByteArray([80,75,3,4]))
	check("short archive rejected",not reader.open_verified("user://garbage.zip"))
	var all := PackedByteArray()
	all.resize(Pack.PACK_BYTES)
	put("user://garbage.zip",all)
	check("same-sized malformed archive rejected",not reader.open_verified("user://garbage.zip"))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var path := String(args[0])
		check("original staged pack verified",reader.open_verified(path))
		for name_ in Pack.PICTURES:
			var img := reader.read_image(name_)
			var pin: Array = Pack.PICTURES[name_]
			check("original "+name_+" lazily decoded",img != null and img.get_width() == pin[3] and img.get_height() == pin[4] and img.get_format() == Image.FORMAT_RGBA8)
		check("unknown asset cannot access pack",reader.read_image("../mount") == null and reader.read_image("mount.png") == null and reader.read_image("player") == null)
		reader.close()
		check("closed pack cannot read assets",reader.read_image("mount") == null)
		var orig := FileAccess.get_file_as_bytes(path)
		if orig.size() == Pack.PACK_BYTES:
			# A malicious central-directory/header path cannot lead to a
			# traversal: this reader refuses any mutation and never extracts.
			for i in 9: orig[30+i] = "../abc.tx".unicode_at(i)
			put("user://garbage.zip",orig)
			check("same-length traversal-name mutation rejected",not reader.open_verified("user://garbage.zip"))
			orig = FileAccess.get_file_as_bytes(path)
			orig[Pack.PICTURES.mount[0]+20] = orig[Pack.PICTURES.mount[0]+20] ^ 1
			put("user://garbage.zip",orig)
			check("same-length payload mutation rejected",not reader.open_verified("user://garbage.zip"))
			var zip := ZIPReader.new()
			check("test fixture opens pinned local ZIP",zip.open(path) == OK)
			var mount := zip.read_file("mount.png")
			var bad_mount := mount.duplicate()
			bad_mount[128] = bad_mount[128] ^ 1
			put(Pack.part_path("mount"),bad_mount)
			check("invalid image partial cannot become final",not Download.persist_verified_partial("mount") and not FileAccess.file_exists(Pack.raw_path("mount")))
			put(Pack.part_path("mount"),mount)
			check("verified image partial persisted atomically",Download.persist_verified_partial("mount") and not FileAccess.file_exists(Pack.part_path("mount")))
			check("incomplete pack refuses activation",Pack.image_for("mount") == null and not Pack.all_ready())
			var outstanding := Pack.missing_files()
			check("retry omits verified mount",outstanding.size() == 3 and not outstanding.has("mount") and Pack.missing_bytes(outstanding) == Pack.RAW_BYTES-mount.size())
			var resume_offer := Pack.download_offer(true,true,false,Pack.RAW_BYTES*2,Pack.missing_bytes(outstanding))
			check("bandwidth consent shows only missing bytes",resume_offer.allowed and resume_offer.bytes == Pack.RAW_BYTES-mount.size())
			# Simulate a redirect callback locally, without making a request.
			put(Pack.part_path("conif_a"),PackedByteArray([1,2,3]))
			dl = Download.new()
			get_root().add_child(dl)
			dl.active = true
			dl.current = "conif_a"
			dl._completed(HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED,302,PackedStringArray(["Location: https://raw.githubusercontent.com/other"] ),PackedByteArray())
			check("every redirect rejected; verified earlier image preserved",not dl.active and not FileAccess.file_exists(Pack.part_path("conif_a")) and not Pack.verified_raw_bytes("mount").is_empty())
			dl.free()
			for name_ in outstanding:
				put(Pack.part_path(name_),zip.read_file(name_+".png"))
				check("persist verified "+name_,Download.persist_verified_partial(name_))
			zip.close()
			check("complete four-image pack available",Pack.all_ready() and Pack.missing_files().is_empty())
			for name_ in Pack.PICTURES:
				var image := Pack.image_for(name_)
				check("on-demand complete-pack image "+name_,image != null and image.get_width() == Pack.PICTURES[name_][3])
			check("unknown persisted image refused",Pack.image_for("../mount") == null)
			put(Pack.raw_path("mount"),bad_mount)
			check("mutated inventory disables all HD images",not Pack.all_ready() and Pack.image_for("roofs") == null and Pack.missing_files() == ["mount"])
			put(Pack.part_path("mount"),mount)
			check("verified retry replaces invalid image",Download.persist_verified_partial("mount") and Pack.all_ready())
			for name_ in Pack.PICTURES:
				DirAccess.remove_absolute(Pack.raw_path(name_))
				if FileAccess.file_exists(Pack.part_path(name_)):
					DirAccess.remove_absolute(Pack.part_path(name_))
		else:
			check("staged archive bytes present",false)
	else:
		print("HD NOTE actual pack test skipped: pass archive path")
	reader.close()
	DirAccess.remove_absolute("user://garbage.zip")
	print("HD END: ",passed," passed; ",failed," failed")
	quit(1 if failed else 0)
