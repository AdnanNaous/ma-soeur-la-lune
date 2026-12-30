class_name ApkDelta extends RefCounted
## Portable exact-byte reconstruction. Run only on a WorkerThreadPool task,
## off the render loop, and only with pinned release metadata and a user-confirmed
## download. This class neither downloads arbitrary URLs nor installs packages.
const MAGIC := "MSLLD1"
const LIMIT := 2147483647
const CHUNK := 1048576
const MAX_OPS := 200000
const HEADER_SIZE := 92
# Android's Godot filesystem bridge denies /data/app even for the app's own
# readable installed APK. Use public Java NIO with positional bounded reads,
# never a full duplicate APK, and accept only the current app's own code path.
class JavaBaseReader extends RefCounted:
	var wrapper: Variant
	var raf: Variant
	var channel: Variant
	var out: Variant
	var dst: Variant
	var length := 0
	var position := 0
	var failed := false
	func begin(path: String) -> bool:
		if path.is_empty() or path != ApkDelta.installed_base_path(): return false
		wrapper = Engine.get_singleton("JavaClassWrapper")
		var klass = wrapper.wrap("java.io.RandomAccessFile")
		if klass == null or wrapper.get_exception() != null: return false
		raf = AndroidApkIdentity.invoke(wrapper,klass,"RandomAccessFile",[path,"r"])
		if raf == null: return false
		var size = AndroidApkIdentity.invoke(wrapper,raf,"length")
		if not size is int or size <= 0 or size > ApkDelta.LIMIT:
			close()
			return false
		length = size
		channel = AndroidApkIdentity.invoke(wrapper,raf,"getChannel")
		var out_class = wrapper.wrap("java.io.ByteArrayOutputStream")
		var channels = wrapper.wrap("java.nio.channels.Channels")
		if channel == null or out_class == null or channels == null or wrapper.get_exception() != null:
			close()
			return false
		# ByteBuffer.array() is exposed as JavaObject by Godot 4.6.3.
		# ByteArrayOutputStream.toByteArray() is a typed byte[] on API29/35.
		out = AndroidApkIdentity.invoke(wrapper,out_class,"ByteArrayOutputStream",[ApkDelta.CHUNK])
		if out == null:
			close()
			return false
		dst = AndroidApkIdentity.invoke(wrapper,channels,"newChannel",[out])
		if dst == null:
			close()
			return false
		return true
	func get_length() -> int: return length
	func get_position() -> int: return position
	func seek(offset: int) -> void:
		if offset < 0 or offset > length:
			failed = true
			return
		position = offset
	func get_buffer(count: int) -> PackedByteArray:
		if failed or raf == null or count <= 0 or count > ApkDelta.CHUNK or count > length-position:
			failed = true
			return PackedByteArray()
		AndroidApkIdentity.invoke(wrapper,out,"reset")
		var empty_size = AndroidApkIdentity.invoke(wrapper,out,"size")
		if not empty_size is int or empty_size != 0:
			failed = true
			return PackedByteArray()
		var got := 0
		while got < count:
			var part = AndroidApkIdentity.invoke(wrapper,channel,"transferTo",[position+got,count-got,dst])
			if not part is int or part <= 0 or part > count-got:
				failed = true
				return PackedByteArray()
			got += part
		var output_size = AndroidApkIdentity.invoke(wrapper,out,"size")
		if not output_size is int or output_size != count:
			failed = true
			return PackedByteArray()
		var bytes = AndroidApkIdentity.invoke(wrapper,out,"toByteArray")
		if not bytes is PackedByteArray or bytes.size() != count:
			failed = true
			return PackedByteArray()
		position += count
		return bytes
	func close() -> void:
		if dst != null:
			AndroidApkIdentity.invoke(wrapper,dst,"close")
		if out != null:
			AndroidApkIdentity.invoke(wrapper,out,"close")
		if raf != null:
			AndroidApkIdentity.invoke(wrapper,raf,"close")
		raf = null
		channel = null
		out = null
		dst = null
		wrapper = null

static func installed_base_path() -> String:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"): return ""
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var pkg := AndroidApkIdentity.java_text(wrapper,AndroidApkIdentity.invoke(wrapper,activity,"getPackageName"))
	if pkg != AndroidApkIdentity.PACKAGE: return ""
	var path := AndroidApkIdentity.java_text(wrapper,AndroidApkIdentity.invoke(wrapper,activity,"getPackageCodePath"))
	return path if path.is_absolute_path() and path.ends_with("/base.apk") else ""

static func open_base(path: String) -> Variant:
	if OS.has_feature("android"):
		if path.is_empty() or path != installed_base_path(): return null
		var reader := JavaBaseReader.new()
		return reader if reader.begin(path) else null
	return FileAccess.open(path,FileAccess.READ)

static func base_size(path: String) -> int:
	var reader = open_base(path)
	if reader == null: return -1
	var length: int = reader.get_length()
	reader.close()
	return length if length > 0 and length <= LIMIT else -1

static func hash_reader(reader: Variant) -> String:
	if reader == null: return ""
	var size: int = reader.get_length()
	if size <= 0 or size > LIMIT: return ""
	reader.seek(0)
	if reader.get_position() != 0: return ""
	var hash := HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256) != OK: return ""
	var remaining := size
	while remaining > 0:
		var count := mini(remaining,CHUNK)
		var bytes: PackedByteArray = reader.get_buffer(count)
		if bytes.size() != count or hash.update(bytes) != OK: return ""
		remaining -= count
	if reader.get_position() != size: return ""
	return hash.finish().hex_encode()

static func hash_base(path: String) -> String:
	var reader = open_base(path)
	if reader == null: return ""
	var digest := hash_reader(reader)
	reader.close()
	return digest

static func close_inputs(base: Variant, delta: FileAccess) -> void:
	if base != null: base.close()
	if delta != null: delta.close()

static func sha_valid(hex: String) -> bool:
	return hex.length() == 64 and RegEx.create_from_string("^[0-9a-fA-F]{64}$").search(hex) != null
static func error_msg(message: String) -> Dictionary:
	return {"ok":false,"error":message}
static func reconstruct(base_path: String, patch_path: String, output_path: String, expected_patch: String, expected_target: String, expected_bytes: int) -> Dictionary:
	if not sha_valid(expected_patch) or not sha_valid(expected_target) or expected_bytes <= 0 or expected_bytes > LIMIT:
		return error_msg("invalid release digest or size")
	# Never overwrite the old APK or any previous output.
	var partial := output_path+".partial"
	if base_path == patch_path or output_path in [base_path,patch_path] or partial in [base_path,patch_path] or FileAccess.file_exists(output_path) or FileAccess.file_exists(partial):
		return error_msg("output path already exists or overlaps input")
	var base = open_base(base_path)
	var delta := FileAccess.open(patch_path,FileAccess.READ)
	if base == null or delta == null:
		close_inputs(base,delta)
		return error_msg("installed APK or patch unreadable")
	var bsize: int = base.get_length()
	var dsize := delta.get_length()
	if bsize <= 0 or bsize > LIMIT or dsize < HEADER_SIZE or dsize > LIMIT or FileAccess.get_sha256(patch_path).to_lower() != expected_patch.to_lower():
		close_inputs(base,delta)
		return error_msg("patch length or SHA mismatch")
	var magic := delta.get_buffer(8)
	if magic != PackedByteArray([77,83,76,76,68,49,0,0]):
		close_inputs(base,delta)
		return error_msg("unsupported delta format")
	var old_bytes := delta.get_64()
	var new_bytes := delta.get_64()
	var old_sha := delta.get_buffer(32).hex_encode()
	var new_sha := delta.get_buffer(32).hex_encode()
	var count := delta.get_32()
	if old_bytes != bsize or new_bytes != expected_bytes or old_sha != hash_reader(base) or new_sha != expected_target.to_lower() or count <= 0 or count > MAX_OPS:
		close_inputs(base,delta)
		return error_msg("wrong installed APK or target")
	var out := FileAccess.open(partial,FileAccess.WRITE)
	if out == null:
		close_inputs(base,delta)
		return error_msg("not enough writable storage")
	var result := patch_stream(base,delta,out,bsize,dsize,new_bytes,count)
	out.flush()
	out.close()
	close_inputs(base,delta)
	if result.is_empty() and FileAccess.get_sha256(partial).to_lower() != new_sha:
		result = "reconstructed SHA mismatch"
	if result.is_empty():
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(partial),ProjectSettings.globalize_path(output_path)) != OK:
			result = "could not commit verified APK"
	if not result.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(partial))
		return error_msg(result)
	return {"ok":true,"path":output_path,"bytes":new_bytes,"sha256":new_sha}
static func patch_stream(base: Variant, delta: FileAccess, out: FileAccess, bsize: int, dsize: int, new_bytes: int, count: int) -> String:
	var written := 0
	for i in count:
		if delta.get_position() >= dsize:
			return "truncated operation"
		var op := delta.get_8()
		var offset := 0
		var n := 0
		var source: Variant
		var source_size := 0
		if op == 0:
			if dsize-delta.get_position() < 16:
				return "truncated copy"
			offset = delta.get_64()
			n = delta.get_64()
			source = base
			source_size = bsize
		elif op == 1:
			if dsize-delta.get_position() < 8:
				return "truncated literal"
			n = delta.get_64()
			offset = delta.get_position()
			source = delta
			source_size = dsize
		else:
			return "unknown operation"
		# No unchecked addition or allocation from an untrusted uint64.
		if offset < 0 or n <= 0 or offset > source_size or n > source_size-offset or n > new_bytes-written:
			return "operation range invalid"
		source.seek(offset)
		if source.get_position() != offset: return "seek failed"
		var left := n
		while left > 0:
			var take := mini(left,CHUNK)
			var b: PackedByteArray = source.get_buffer(take)
			if b.size() != take:
				return "read failed"
			out.store_buffer(b)
			if out.get_error() != OK:
				return "storage write failed"
			left -= take
		written += n
	if written != new_bytes or delta.get_position() != dsize:
		return "wrong output length or trailing data"
	return ""
