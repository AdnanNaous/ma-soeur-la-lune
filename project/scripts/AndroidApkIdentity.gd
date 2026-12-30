class_name AndroidApkIdentity extends RefCounted
## Public Android API adapter. Godot 4.6.3 JavaObject exposes methods (not
## instance fields); use only public reflection for PackageInfo fields.
## Every inaccessible/null/exception result denies delta install. The feature
## remains disabled until tested on real API29+ hardware.
const PACKAGE := "com.vc351.masoeurlalune"
const ACTIVE_CERT := "ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204"
const GET_SIGNING_CERTIFICATES := 0x08000000 # PackageManager, API28+
# API29 getPackageArchiveInfo only collects certs when this legacy bit is also set.
# We still inspect only modern signingInfo.getApkContentsSigners, never legacy signatures.
const GET_SIGNATURES := 0x00000040
const ARCHIVE_SIGNER_FLAGS := GET_SIGNING_CERTIFICATES | GET_SIGNATURES
const MAX_VERSION_CODE := 2100000000
static func valid_code(code: Variant) -> bool:
	return code is int and code > 0 and code <= MAX_VERSION_CODE
# Godot 4.6.3 JNI returns Java primitive booleans as int 0/1 on Android.
# Accept exactly those values or a native bool, never truthiness of unknown data.
static func java_boolean(value: Variant) -> Variant:
	if value is bool: return value
	if value is int and (value == 0 or value == 1): return value == 1
	return null
static func java_true(value: Variant) -> bool:
	var normalized = java_boolean(value)
	return normalized is bool and normalized
static func deny(why: String) -> Dictionary:
	return {"ok":false,"error":why}
static func verify_metadata(installed: Variant, archive: Variant, version: String, code: int) -> Dictionary:
	if not installed is Dictionary or not archive is Dictionary:
		return deny("Android package identity unavailable")
	if not valid_code(code) or not valid_code(installed.get("code")) or code <= int(installed.code):
		return deny("Invalid or non-increasing Android versionCode")
	for row in [installed,archive]:
		if row.get("package") != PACKAGE:
			return deny("Wrong package identity")
		if not row.get("multiple") is bool or row.get("multiple") != false or not row.get("signers") is Array or row.signers.size() != 1 or row.signers[0] != ACTIVE_CERT:
			return deny("Active signing certificate is not the pinned private release signer")
	if archive.get("version") != version or archive.get("code") != code:
		return deny("Wrong target versionName or versionCode")
	return {"ok":true}
static func invoke(wrapper: Variant, obj: Variant, method: String, args: Array = []) -> Variant:
	# JavaObject.callp checks Godot methods first and falls back to Java;
	# Field.get(Object) is not a Godot property-get argument. If resolution
	# or conversion fails, the caller sees null and refuses installation.
	if wrapper == null or not wrapper is Object or not wrapper.has_method("get_exception") or obj == null or not obj is Object or not obj.has_method("has_java_method") or not obj.has_java_method(method):
		return null
	var value = obj.callv(method,args)
	if wrapper.get_exception() != null:
		return null
	return value
static func public_field(wrapper: Variant, obj: Variant, name_: String) -> Variant:
	var klass = invoke(wrapper,obj,"getClass")
	var field = invoke(wrapper,klass,"getField",[name_])
	return invoke(wrapper,field,"get",[obj])
static func java_text(wrapper: Variant, value: Variant) -> String:
	if value is String: return value
	var result = invoke(wrapper,value,"toString")
	return result if result is String else ""
static func certificate_sha(bytes: PackedByteArray) -> String:
	if bytes.is_empty() or bytes.size()>65536: return ""
	var h := HashingContext.new()
	if h.start(HashingContext.HASH_SHA256) != OK or h.update(bytes) != OK: return ""
	return h.finish().hex_encode()
static func read_info(wrapper: Variant, info: Variant) -> Variant:
	if info == null: return null
	var package := java_text(wrapper,public_field(wrapper,info,"packageName"))
	var version := java_text(wrapper,public_field(wrapper,info,"versionName"))
	var code = invoke(wrapper,info,"getLongVersionCode")
	var signing = public_field(wrapper,info,"signingInfo")
	var multiple = java_boolean(invoke(wrapper,signing,"hasMultipleSigners"))
	var signers = invoke(wrapper,signing,"getApkContentsSigners")
	if package.is_empty() or version.is_empty() or not valid_code(code) or not multiple is bool or multiple or not signers is Array or signers.size()!=1:
		return null
	var bytes = invoke(wrapper,signers[0],"toByteArray")
	# Godot 4.6.3 converts Java byte[] to PackedByteArray, and Signature[]
	# to Array of JavaObject; reject any other representation.
	if not bytes is PackedByteArray: return null
	var digest := certificate_sha(bytes)
	if digest.is_empty(): return null
	return {"package":package,"version":version,"code":code,"multiple":multiple,"signers":[digest]}
static func installed_identity() -> Variant:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"): return null
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var pm = invoke(wrapper,activity,"getPackageManager")
	return read_info(wrapper,invoke(wrapper,pm,"getPackageInfo",[PACKAGE,GET_SIGNING_CERTIFICATES]))
static func verify_archive(path: String, version: String, code: int) -> Dictionary:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper") or not FileAccess.file_exists(path):
		return deny("Android package verifier unavailable")
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	var pm = invoke(wrapper,activity,"getPackageManager")
	if pm == null: return deny("Android PackageManager unavailable")
	var installed = invoke(wrapper,pm,"getPackageInfo",[PACKAGE,GET_SIGNING_CERTIFICATES])
	var apk = invoke(wrapper,pm,"getPackageArchiveInfo",[ProjectSettings.globalize_path(path),ARCHIVE_SIGNER_FLAGS])
	return verify_metadata(read_info(wrapper,installed),read_info(wrapper,apk),version,code)
