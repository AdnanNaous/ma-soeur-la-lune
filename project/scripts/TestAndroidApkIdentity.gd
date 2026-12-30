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
