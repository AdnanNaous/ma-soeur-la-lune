extends SceneTree
const U = preload("res://scripts/UpdateCheck.gd")
const D = preload("res://scripts/AndroidDeltaDownload.gd")
var checks := 0
var failures := 0
func require(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

class RecordingChecker extends UpdateCheck:
	var calls: Array[String] = []
	func _fetch(url: String) -> void:
		calls.append(url)

class RecordingWorker extends AndroidDeltaDownload:
	var downloads := 0
	func begin_download() -> bool:
		downloads += 1
		state = "idle"
		set_process(false)
		return true

func release_for(kind: String,version := "4.2.2") -> Dictionary:
	var tag := U.tag_for(version,kind)
	var asset := U.asset_for(kind)
	var url := U.apk_url(version,kind)
	var name := U.delta_prefix_for(kind)+"4.2.1-vc138-base-"+"d".repeat(64)+".msld"
	var patch := U.patch_url("4.2.1",version,kind,138,"d".repeat(64))
	return {"tag_name":tag,"draft":false,"prerelease":false,"assets":[
		{"name":asset,"state":"uploaded","size":650000000,"digest":"sha256:"+"a".repeat(64),"browser_download_url":url},
		{"name":name,"state":"uploaded","size":51000000,"digest":"sha256:"+"b".repeat(64),"browser_download_url":patch}]}

func response(checker: UpdateCheck,payload: Variant,code := 200) -> void:
	checker.finished(HTTPRequest.RESULT_SUCCESS,code,PackedStringArray(),JSON.stringify(payload).to_utf8_buffer())

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var full := release_for(U.FULL_EDITION)
	var lite := release_for(U.LITE_EDITION)
	require(U.inspect_release(full,"4.2.1").edition == "full","default Full route preserved")
	require(U.inspect_release(lite,"4.2.1",U.LITE_EDITION).edition == "lite","Lite route")
	require(U.inspect_release(full,"4.2.1",U.LITE_EDITION).state=="unavailable","Full payload never accepted for Lite")
	require(U.inspect_release(lite,"4.2.1").state=="unavailable","Lite payload never accepted for Full")
	require(U.inspect_release(lite,"4.2.1",U.LITE_EDITION,"4.2.3").state=="unavailable","exact discovered target only")
	require(U.inspect_release(lite,"4.2.2",U.LITE_EDITION).state=="current","same version not downloadable")
	require(U.inspect_release(lite,"4.2.9",U.LITE_EDITION).state=="current","no downgrade")
	require(U.inspect_release(lite,"4.2.1","bogus").state=="unavailable","unknown edition fails closed")
	var plan := U.inspect_latest(full,"4.2.1",U.LITE_EDITION)
	require(plan.state=="lookup" and plan.version=="4.2.2" and plan.url==U.RELEASE_API+"tags/ma-soeur-la-lune-4.2.2-lite","exact second-stage Lite API")
	require(U.inspect_latest(lite,"4.2.1",U.LITE_EDITION).state=="unavailable","Latest must be Full, never implicit Lite lookup")
	require(U.inspect_latest(full,"4.2.2",U.LITE_EDITION).state=="current","current Lite has no second request")
	var altered := lite.duplicate(true)
	altered.assets[1] = full.assets[1]
	require(not U.inspect_release(altered,"4.2.1",U.LITE_EDITION).has("delta"),"cross-edition patch rejected")
	altered = lite.duplicate(true)
	altered.assets[1].name = U.LITE_DELTA_PREFIX+"4.2.1-vc138.msld"
	require(not U.inspect_release(altered,"4.2.1",U.LITE_EDITION).has("delta"),"legacy non-base-pinned patch rejected")
	altered = lite.duplicate(true)
	altered.assets[1].browser_download_url = full.assets[1].browser_download_url
	require(not U.inspect_release(altered,"4.2.1",U.LITE_EDITION).has("delta"),"cross-edition URL rejected")
	require(U.patch_url("4.2.1","4.2.2","lite",138,"D".repeat(64)).is_empty(),"base SHA canonical lowercase only")
	require(U.patch_url("4.2.1","4.2.0","lite",138,"d".repeat(64)).is_empty(),"downgrade patch URL impossible")
	var got := U.inspect_release(lite,"4.2.1",U.LITE_EDITION,"4.2.2")
	require(got.delta.edition=="lite" and got.delta.base_digest=="d".repeat(64) and got.delta.target_code==138,"patch exact base/target/edition")
	require(got.delta.bytes==51000000 and got.bytes==650000000,"patch and package byte counts remain distinct")
	var checker := RecordingChecker.new()
	root.add_child(checker)
	checker.installed = "4.2.1"
	checker.edition = U.LITE_EDITION
	checker.check()
	require(checker.calls == [U.API],"only first stable metadata query")
	response(checker,full)
	await process_frame
	require(checker.state=="checking" and checker.available.is_empty() and checker.calls.size()==2 and checker.calls[1]==plan.url,"no intermediate Full offer")
	response(checker,{},404)
	require(checker.state=="unavailable" and checker.available.is_empty() and checker.download()==ERR_UNAVAILABLE,"missing Lite release does not fallback to Full")
	checker.check()
	response(checker,full)
	await process_frame
	response(checker,lite)
	require(checker.state=="available" and checker.available.edition=="lite" and checker.size_text()=="650.0 MB","verified Lite fallback size")
	require(checker.delta_size_text()=="51.0 MB","verified patch size")
	require(checker.pending_notice_version("",true,true)=="4.2.2","automatic notice once for newer version")
	require(checker.pending_notice_version("4.2.2",true,true).is_empty(),"session dedupe")
	require(checker.pending_notice_version("",false,true).is_empty(),"auto disabled means no startup notice")
	require(checker.pending_notice_version("",true,false).is_empty(),"modal/play guard")
	require(checker.title_offer_summary().contains("Lite") and checker.title_offer_summary().contains("650.0 MB"),"title edition and exact offer size without delta worker")
	require(checker.notice_text().contains("Download starts only after confirmation."),"notice opens Updates, no forced download")
	I18n.set_language("ar")
	require(checker.title_offer_summary().contains("الخفيفة") and checker.notice_text().contains("لن يبدأ التنزيل إلا بعد موافقتك"),"localized edition and consent notice")
	require(I18n.tr_text("Check for updates")=="التحقق من التحديثات" and I18n.tr_text("Update now")=="التحديث الآن" and I18n.tr_text("Later")=="لاحقًا","translated manual check and notice actions")
	I18n.set_language("en")
	var worker_for_title := AndroidDeltaDownload.new()
	checker.add_child(worker_for_title)
	checker.delta_manager = worker_for_title
	# Disabled feature on this desktop test means fallback size, not a false patch claim.
	require(checker.offered_size_text()=="650.0 MB","unavailable delta remains full fallback")
	checker.delta_manager = null
	worker_for_title.queue_free()
	checker.check()
	require(checker.calls[-1]==U.API and checker.state=="checking","manual recheck available after offered update")
	response(checker,full)
	await process_frame
	response(checker,lite)
	checker.available.edition = "full"
	require(checker.download()==ERR_INVALID_DATA,"final edition check blocks wrong target URL")
	checker.available.edition = "lite"
	checker.available.url = full.assets[0].browser_download_url
	require(checker.download()==ERR_INVALID_DATA,"final URL check blocks cross-edition APK")
	checker.check()
	response(checker,full)
	await process_frame
	response(checker,full)
	require(checker.state=="unavailable" and checker.available.is_empty(),"wrong second-stage response rejected")
	checker.queue_free()
	var id := {"package":D.PACKAGE,"version":"4.2.1","code":137,"multiple":false,"signers":[AndroidApkIdentity.ACTIVE_CERT]}
	require(D.source_identity_ok(id,"4.2.1",138),"exact source identity and monotonic Android code")
	require(not D.source_identity_ok(id,"4.2.1",137),"same versionCode denied")
	require(not D.source_identity_ok(id,"4.2.0",138),"wrong source version denied")
	id.signers = ["0".repeat(64)]
	require(not D.source_identity_ok(id,"4.2.1",138),"wrong source active signer denied")
	var worker := RecordingWorker.new()
	root.add_child(worker)
	var file := "user://edition-base-fixture.bin"
	var f := FileAccess.open(file,FileAccess.WRITE)
	f.store_string("exact installed APK fixture")
	f.close()
	for digest in ["0".repeat(64),FileAccess.get_sha256(file)]:
		worker.candidate = {"base_path":file,"base_digest":digest}
		worker.state = "validating"
		worker.task = WorkerThreadPool.add_task(worker.verify_base.bind(worker.candidate.duplicate(true)))
		while not WorkerThreadPool.is_task_completed(worker.task): await process_frame
		# _process awaits the completed worker and decides whether to spend data.
		worker._process(0.0)
		if digest=="0".repeat(64):
			require(worker.state=="failed" and worker.downloads==0 and not worker.can_retry,"wrong base never starts network")
		else:
			require(worker.downloads==1,"exact base allows one patch request")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	worker.queue_free()
	await process_frame
	print("EDITION_UPDATE_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
