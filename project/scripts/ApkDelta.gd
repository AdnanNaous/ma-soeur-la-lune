class_name ApkDelta extends RefCounted
## Portable exact-byte reconstruction. Run only on a WorkerThreadPool task,
## off the render loop, and only with pinned release metadata and a user-confirmed
## download. This class neither downloads arbitrary URLs nor installs packages.
const MAGIC := "MSLLD1"
const LIMIT := 2147483647
const CHUNK := 1048576
const MAX_OPS := 200000
const HEADER_SIZE := 92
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
	var base := FileAccess.open(base_path,FileAccess.READ)
	var delta := FileAccess.open(patch_path,FileAccess.READ)
	if base == null or delta == null:
		return error_msg("installed APK or patch unreadable")
	var bsize := base.get_length()
	var dsize := delta.get_length()
	if bsize <= 0 or bsize > LIMIT or dsize < HEADER_SIZE or dsize > LIMIT or FileAccess.get_sha256(patch_path).to_lower() != expected_patch.to_lower():
		return error_msg("patch length or SHA mismatch")
	var magic := delta.get_buffer(8)
	if magic != PackedByteArray([77,83,76,76,68,49,0,0]):
		return error_msg("unsupported delta format")
	var old_bytes := delta.get_64()
	var new_bytes := delta.get_64()
	var old_sha := delta.get_buffer(32).hex_encode()
	var new_sha := delta.get_buffer(32).hex_encode()
	var count := delta.get_32()
	if old_bytes != bsize or new_bytes != expected_bytes or old_sha != FileAccess.get_sha256(base_path).to_lower() or new_sha != expected_target.to_lower() or count <= 0 or count > MAX_OPS:
		return error_msg("wrong installed APK or target")
	var out := FileAccess.open(partial,FileAccess.WRITE)
	if out == null:
		return error_msg("not enough writable storage")
	var result := patch_stream(base,delta,out,bsize,dsize,new_bytes,count)
	out.flush()
	out.close()
	base.close()
	delta.close()
	if result.is_empty() and FileAccess.get_sha256(partial).to_lower() != new_sha:
		result = "reconstructed SHA mismatch"
	if result.is_empty():
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(partial),ProjectSettings.globalize_path(output_path)) != OK:
			result = "could not commit verified APK"
	if not result.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(partial))
		return error_msg(result)
	return {"ok":true,"path":output_path,"bytes":new_bytes,"sha256":new_sha}
static func patch_stream(base: FileAccess, delta: FileAccess, out: FileAccess, bsize: int, dsize: int, new_bytes: int, count: int) -> String:
	var written := 0
	for i in count:
		if delta.get_position() >= dsize:
			return "truncated operation"
		var op := delta.get_8()
		var offset := 0
		var n := 0
		var source: FileAccess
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
		var left := n
		while left > 0:
			var take := mini(left,CHUNK)
			var b := source.get_buffer(take)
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
