extends SceneTree
const U := preload("res://scripts/UpdateCheck.gd")
var checks := 0
var failures := 0
func validate(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	var tag := U.TAG_PREFIX+"4.3.0"
	var base_hash := "c".repeat(64)
	var name := U.DELTA_PREFIX+"4.2.0-vc136-base-"+base_hash+".msld"
	var a := {"name":U.ASSET,"state":"uploaded","size":900000000,"digest":"sha256:"+"a".repeat(64),"browser_download_url":U.DOWNLOAD_BASE+tag+"/"+U.ASSET}
	var d := {"name":name,"state":"uploaded","size":120000000,"digest":"sha256:"+"b".repeat(64),"browser_download_url":U.DOWNLOAD_BASE+tag+"/"+name}
	var p := {"draft":false,"prerelease":false,"tag_name":tag,"assets":[a,d]}
	var got := U.inspect_release(p,"4.2.0")
	validate(got.state=="available" and got.delta.bytes==120000000 and got.delta.target_bytes==900000000 and got.delta.target_code==136,"exact delta asset")
	validate(got.delta.base_version=="4.2.0" and got.delta.base_digest==base_hash and got.delta.edition==U.FULL_EDITION and got.delta.target_digest==a.digest,"base/target pinned")
	validate(not U.inspect_release(p,"4.1.2").has("delta"),"no delta for other installed version")
	for key in ["browser_download_url","digest","state","size"]:
		var q := p.duplicate(true)
		q.assets[1][key] = {"browser_download_url":"https://evil.invalid/","digest":"bad","state":"starter","size":800000000}[key]
		var rejected := U.inspect_release(q,"4.2.0")
		validate(rejected.state=="available" and not rejected.has("delta"),"untrusted optional delta "+key)
	var twice := p.duplicate(true)
	twice.assets.append(d)
	validate(not U.inspect_release(twice,"4.2.0").has("delta"),"duplicate delta rejected")
	var invalid := p.duplicate(true)
	invalid.assets[1].name = U.DELTA_PREFIX+"4.2.0-vc2147483648-base-"+base_hash+".msld"
	invalid.assets[1].browser_download_url = U.DOWNLOAD_BASE+tag+"/"+invalid.assets[1].name
	validate(not U.inspect_release(invalid,"4.2.0").has("delta"),"invalid target versionCode denied")
	var conflicting := p.duplicate(true)
	var other := d.duplicate(true)
	other.name = U.DELTA_PREFIX+"4.2.0-vc137-base-"+base_hash+".msld"
	other.browser_download_url = U.DOWNLOAD_BASE+tag+"/"+other.name
	conflicting.assets.append(other)
	validate(not U.inspect_release(conflicting,"4.2.0").has("delta"),"conflicting target versionCode denied")
	print("APK_DELTA_METADATA_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)

