class_name HDBackgroundPack extends RefCounted
## Optional, image-only background pack. The APK's normal pictures remain
## the fallback; this helper makes no request, mount, extraction or GPU upload.
## Read one pinned uncompressed PNG at a time, from a verified open handle.
const FILE_NAME := "ma-soeur-la-lune-hd-backgrounds-v1.zip"
const LOCAL_PATH := "user://hd-backgrounds-v1.zip"
const RAW_BASE := "https://raw.githubusercontent.com/AdnanNaous/ma-soeur-la-lune/c91920858b1798e59200a2f526ab7f0f27088574/project/tex/"
const RAW_BYTES := 5672746
const RAW_PREFIX := "user://hd-background-v1-"
const PACK_BYTES := 5673152
const PACK_SHA256 := "05ead0a56d2fb3a22516d0efbb47ac0af56a6848e393e9a3da75a37206fb6260"
const MAX_PNG_BYTES := 2100000
const MAX_WIDTH := 2048
const MAX_HEIGHT := 700
const HASH_CHUNK := 65536
# ZIP_STORED payload offsets, exact byte lengths, SHA256, width and height.
# These four original distant pictures are the entire approved surface.
const PICTURES := {
	"mount":[39,1230328,"a148787361007e775921f49f90cb9d61737250a51c10ccb5613e9057f78512fd",2048,600],
	"conif_a":[1230408,2025953,"e26a86d0cf3a88c436c4bc1c61687db2e14cc1bd9a75533a4310b9e0916e300a",2048,700],
	"conif_b":[3256402,1011939,"e52286fadbef53b77b95ad38224b04235fc24ba17dbb62ce978078aaba4e8f6f",2048,460],
	"roofs":[4268380,1404526,"872e66ebd4cfe312dd314779777c42388903b622c2e022c998e6fe6a53b1ebed",2048,460]
}
const PNG_SIGNATURE := [137,80,78,71,13,10,26,10]
var archive: FileAccess
var last_error := ""

static func download_offer(opt_in: bool, unmetered: bool, allow_metered: bool, free_bytes: int, remaining_bytes := RAW_BYTES) -> Dictionary:
	# A future UI must present bytes and obtain consent. Unknown network
	# class counts as metered; a separate explicit override is necessary.
	var why := ""
	if not opt_in:
		why = "Consent required"
	elif not unmetered and not allow_metered:
		why = "Wi-Fi or explicit cellular consent required"
	elif remaining_bytes < 0 or remaining_bytes > RAW_BYTES:
		why = "Invalid pinned byte budget"
	elif free_bytes < remaining_bytes*2:
		why = "Not enough verified free space"
	return {"allowed":why.is_empty(),"reason":why,"bytes":remaining_bytes}

func close() -> void:
	if archive:
		archive.close()
	archive = null

func reject(reason: String) -> bool:
	close()
	last_error = reason
	return false

func open_verified(path := LOCAL_PATH) -> bool:
	# Read-only, using the same open handle for hash and future byte reads.
	# Do not pass remote URLs/URI or mount arbitrary PCK/ZIP resource packs.
	close()
	last_error = ""
	if path.contains("://") and not path.begins_with("user://"):
		return reject("Not a local app file")
	archive = FileAccess.open(path,FileAccess.READ)
	if archive == null:
		return reject("Pack missing")
	if archive.get_length() != PACK_BYTES:
		return reject("Pack length mismatch")
	var h := HashingContext.new()
	if h.start(HashingContext.HASH_SHA256) != OK:
		return reject("Cannot start pack hash")
	var remaining := PACK_BYTES
	while remaining > 0:
		var n := mini(remaining,HASH_CHUNK)
		var b := archive.get_buffer(n)
		if b.size() != n or h.update(b) != OK:
			return reject("Pack could not be read")
		remaining -= n
	if h.finish().hex_encode() != PACK_SHA256:
		return reject("Pack checksum mismatch")
	return true

static func be32(b: PackedByteArray, o: int) -> int:
	return (int(b[o]) << 24) | (int(b[o+1]) << 16) | (int(b[o+2]) << 8) | int(b[o+3])

static func png_matches(b: PackedByteArray, length: int, sha: String, width: int, height: int) -> bool:
	# Exact pinned compressed byte length and digest; check PNG metadata
	# before the decoder can allocate pixels. No path or format guessing.
	if length < 33 or length > MAX_PNG_BYTES or b.size() != length:
		return false
	if width < 1 or height < 1 or width > MAX_WIDTH or height > MAX_HEIGHT:
		return false
	for i in PNG_SIGNATURE.size():
		if b[i] != PNG_SIGNATURE[i]:
			return false
	if be32(b,8) != 13 or b.slice(12,16).get_string_from_ascii() != "IHDR":
		return false
	if be32(b,16) != width or be32(b,20) != height:
		return false
	if b[24] != 8 or b[25] != 6 or b[26] != 0 or b[27] != 0 or b[28] != 0:
		return false # RGBA8, non-interlaced PNG only
	var h := HashingContext.new()
	if h.start(HashingContext.HASH_SHA256) != OK or h.update(b) != OK:
		return false
	return h.finish().hex_encode() == sha

func read_image(name_: String) -> Image:
	if archive == null or not PICTURES.has(name_):
		return null
	var item: Array = PICTURES[name_]
	var offset: int = item[0]
	var length: int = item[1]
	# Canonical ZIP_STORED archive is verified by its whole digest first.
	# No ZIPReader or decompression of ZIP entries: read only pinned offsets.
	if offset < 0 or length < 33 or length > MAX_PNG_BYTES or offset+length > PACK_BYTES:
		return null
	archive.seek(offset)
	var bytes := archive.get_buffer(length)
	if not png_matches(bytes,length,item[2],item[3],item[4]):
		last_error = "Image checksum or dimensions mismatch"
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty() or img.get_width() != item[3] or img.get_height() != item[4] or img.get_format() != Image.FORMAT_RGBA8:
		last_error = "Image decode failed"
		return null
	return img

static func raw_url(name_: String) -> String:
	return RAW_BASE+name_+".png" if PICTURES.has(name_) else ""

static func raw_path(name_: String) -> String:
	return RAW_PREFIX+name_+".png" if PICTURES.has(name_) else ""

static func part_path(name_: String) -> String:
	return raw_path(name_)+".part" if PICTURES.has(name_) else ""

static func verified_raw_bytes(name_: String, partial := false) -> PackedByteArray:
	if not PICTURES.has(name_):
		return PackedByteArray()
	var path := part_path(name_) if partial else raw_path(name_)
	var item: Array = PICTURES[name_]
	var length: int = item[1]
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null:
		return PackedByteArray()
	if f.get_length() != length or length > MAX_PNG_BYTES:
		f.close()
		return PackedByteArray()
	var bytes := f.get_buffer(length)
	f.close()
	return bytes if png_matches(bytes,length,item[2],item[3],item[4]) else PackedByteArray()

static func missing_files() -> Array[String]:
	var missing: Array[String] = []
	for name_ in PICTURES:
		if verified_raw_bytes(name_).is_empty():
			missing.append(name_)
	return missing

static func missing_bytes(missing: Array[String]) -> int:
	var bytes := 0
	var seen := {}
	for name_ in missing:
		if not PICTURES.has(name_) or seen.has(name_):
			return -1
		seen[name_] = true
		bytes += int(PICTURES[name_][1])
	return bytes

static func all_ready() -> bool:
	# All four pinned images must be verified; mere existence is not enough.
	return missing_files().is_empty()

static func image_for(name_: String) -> Image:
	# On-demand worker API for an explicitly opted-in, persisted pack.
	# Never mix a partially downloaded pack with the active HD option.
	if not PICTURES.has(name_) or not all_ready():
		return null
	var bytes := verified_raw_bytes(name_)
	if bytes.is_empty():
		return null
	var item: Array = PICTURES[name_]
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty() or img.get_width() != item[3] or img.get_height() != item[4] or img.get_format() != Image.FORMAT_RGBA8:
		return null
	return img
