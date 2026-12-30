extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func record(version: String,code: int) -> Dictionary:
	return {"package":AndroidApkIdentity.PACKAGE,"version":version,"code":code,"multiple":false,"signers":[AndroidApkIdentity.ACTIVE_CERT]}
func _initialize() -> void:
	var installed := record("4.2.0",136)
	var archive := record("4.3.0",137)
	check(AndroidApkIdentity.ACTIVE_CERT.length()==64,"pinned SHA-256 format")
	check(AndroidApkIdentity.java_boolean(false) is bool and AndroidApkIdentity.java_boolean(false) == false,"native false")
	check(AndroidApkIdentity.java_boolean(true) is bool and AndroidApkIdentity.java_boolean(true) == true,"native true")
	check(AndroidApkIdentity.java_boolean(0) is bool and AndroidApkIdentity.java_boolean(0) == false,"Godot JNI int 0")
	check(AndroidApkIdentity.java_boolean(1) is bool and AndroidApkIdentity.java_boolean(1) == true,"Godot JNI int 1")
	for unsupported in [null,-1,2,0.0,1.0,"0","true",[],{}]:
		check(AndroidApkIdentity.java_boolean(unsupported) == null,"reject non-boolean JNI value")
	check(AndroidApkIdentity.java_true(1) and AndroidApkIdentity.java_true(true),"only true and JNI int 1 grant install permission")
	for denied in [false,0,null,-1,2,1.0,"true"]:
		check(not AndroidApkIdentity.java_true(denied),"never grant unknown or false permission")
	check(AndroidApkIdentity.ARCHIVE_SIGNER_FLAGS == 0x08000040,"API29 archive cert collection flags")
	var unnormalized := archive.duplicate(true)
	unnormalized.multiple = 0
	check(not AndroidApkIdentity.verify_metadata(installed,unnormalized,"4.3.0",137).ok,"metadata must be canonical boolean")
	check(AndroidApkIdentity.verify_metadata(installed,archive,"4.3.0",137).ok,"exact package, code, version, active pin")
	for key in ["package","version","code","multiple","signers"]:
		var bad := archive.duplicate(true)
		bad[key] = {"package":"com.other.app","version":"4.2.9","code":138,"multiple":true,"signers":["a".repeat(64)]}[key]
		check(not AndroidApkIdentity.verify_metadata(installed,bad,"4.3.0",137).ok,"reject wrong "+key)
	check(not AndroidApkIdentity.verify_metadata(installed,archive,"4.3.0",136).ok,"reject non-increasing versionCode")
	check(not AndroidApkIdentity.verify_metadata(installed,null,"4.3.0",137).ok,"reject unavailable archive identity")
	check(not AndroidApkIdentity.verify_metadata(null,archive,"4.3.0",137).ok,"reject unavailable installed identity")
	var old := installed.duplicate(true)
	old.signers = ["58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81"]
	check(not AndroidApkIdentity.verify_metadata(old,archive,"4.3.0",137).ok,"old public install signer cannot authorize delta")
	archive.signers = [AndroidApkIdentity.ACTIVE_CERT,"b".repeat(64)]
	check(not AndroidApkIdentity.verify_metadata(installed,archive,"4.3.0",137).ok,"additional signer rejected")
	check(AndroidApkIdentity.invoke(null,null,"getPackageInfo")==null,"unavailable Java rejected")
	check(not AndroidApkIdentity.verify_archive("user://missing.apk","4.3.0",137).ok,"non-Android / inaccessible archive denied")
	check(AndroidApkIdentity.certificate_sha("abc".to_utf8_buffer())=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","byte-array SHA256")
	var receipt := {"edition":"lite","base_digest":"e".repeat(64),"target_code":137,"target_version":"4.3.0","target_bytes":1024,"target_digest":"sha256:"+"c".repeat(64)}
	check(AndroidDeltaDownload.receipt_matches_installed(receipt,record("4.3.0",137)),"cleanup only exact updated version/pin")
	check(not AndroidDeltaDownload.receipt_matches_installed(receipt,installed),"pending installer retained")
	var old_target := record("4.3.0",137); old_target.signers = old.signers
	check(not AndroidDeltaDownload.receipt_matches_installed(receipt,old_target),"old signing key never cleans verified update")
	check(AndroidDeltaDownload.receipt_matches_delta(receipt,receipt.duplicate()),"exact retained delta eligible for rehash")
	var altered := receipt.duplicate(); altered.target_digest = "sha256:"+"d".repeat(64)
	check(not AndroidDeltaDownload.receipt_matches_delta(receipt,altered),"changed official target never reuses cache")
	print("APK_DELTA_IDENTITY_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
