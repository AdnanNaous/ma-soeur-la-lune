extends SceneTree
const U = preload("res://scripts/UpdateCheck.gd")
var checks := 0
var failed := 0
func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)
func sample(ver := "4.1.2") -> Dictionary:
	var tag := U.TAG_PREFIX+ver
	return {"tag_name":tag,"draft":false,"prerelease":false,"assets":[{"name":U.ASSET,"state":"uploaded","size":2021819656,"digest":"sha256:"+"a".repeat(64),"browser_download_url":U.DOWNLOAD_BASE+tag+"/"+U.ASSET}]}
func denied(p: Variant, installed := "4.1.1") -> bool:
	return U.inspect_release(p,installed).state == "unavailable"
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	require(U.compare_versions("4.1.2","4.1.10")==-1,"numeric patch comparison")
	require(U.compare_versions("5.0.0","4.99.999")==1,"major comparison")
	require(U.compare_versions("4.1.2","4.1.2")==0,"same version")
	require(U.compare_versions("4.1.2-dev","4.1.1")==-2,"reject previews")
	require(U.compare_versions("04.1.2","4.1.1")==-2,"reject noncanonical version")
	require(U.compare_versions("4.1","4.1.1")==-2,"reject truncated version")
	require(U.compare_versions("4.1.2 ","4.1.1")==-2,"reject whitespace")
	require(U.compare_versions("9999999.1.0","4.1.1")==-2,"reject huge version")
	var p := sample()
	var got := U.inspect_release(p,"4.1.1")
	require(got.state=="available" and got.version=="4.1.2","real newer stable asset")
	require(got.bytes==2021819656 and got.url==U.DOWNLOAD_BASE+U.TAG_PREFIX+"4.1.2/"+U.ASSET,"exact size and fixed release URL")
	require(U.inspect_release(p,"4.1.2").state=="current","no same version update")
	require(U.inspect_release(p,"4.2.0").state=="current","no downgrade")
	require(denied(p,"invalid"),"unknown installed version")
	require(denied(null),"null feed")
	require(denied([]),"wrong feed type")
	var q := sample()
	q.prerelease=true
	require(denied(q),"reject prerelease")
	q=sample()
	q.draft=true
	require(denied(q),"reject draft")
	q=sample()
	q.tag_name="newest"
	require(denied(q),"reject rolling test tag")
	q=sample()
	q.assets=[]
	require(denied(q),"reject absent APK")
	q=sample()
	q.assets[0].name="next.apk"
	require(denied(q),"reject temporary asset")
	q=sample()
	q.assets[0].state="starter"
	require(denied(q),"reject partial upload")
	q=sample()
	q.assets[0].browser_download_url="https://evil.invalid/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.1.2/MaSoeurLaLune.apk"
	require(denied(q),"reject malicious host")
	q=sample()
	q.assets[0].browser_download_url += "?redirect=evil"
	require(denied(q),"reject extra redirect/query")
	q=sample()
	q.assets[0].digest=""
	require(denied(q),"reject missing digest")
	q=sample()
	q.assets[0].digest="sha256:"+"g".repeat(64)
	require(denied(q),"reject nonhex digest")
	q=sample()
	q.assets[0].size=0
	require(denied(q),"reject empty asset")
	q=sample()
	q.assets[0].size=2147483648
	require(denied(q),"reject giant invalid GitHub asset")
	q=sample()
	q.assets[0].size=15.3
	require(denied(q),"reject fractional size")
	q=sample()
	q.assets.append(q.assets[0].duplicate())
	require(denied(q),"reject duplicate named assets")
	require(U.auto_due(0,-1,"idle",true),"first eligible title")
	require(not U.auto_due(0,-1,"idle",false),"disabled or gameplay never polls")
	require(not U.auto_due(600000,0,"checking",true),"no overlapping requests")
	require(not U.auto_due(599999,0,"current",true),"no rapid polling")
	require(U.auto_due(600000,0,"current",true),"title interval")
	require(not U.auto_due(119999,0,"offline",true),"offline retry backoff")
	require(U.auto_due(120000,0,"offline",true),"bounded offline retry")
	require(not U.auto_due(10,20,"current",true),"monotonic clock guard")
	var checker := U.new()
	root.add_child(checker)
	checker.installed="4.1.1"
	require(checker.download()==ERR_UNAVAILABLE,"no download when none checked")
	checker.finished(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
	require(checker.state=="offline" and checker.summary().contains("offline"),"offline remains playable")
	checker.finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(sample()).to_utf8_buffer())
	require(checker.state=="available" and checker.summary().contains("2.02 GB"),"response shows version and size")
	checker.available.url="https://evil.invalid/"
	require(checker.download()==ERR_INVALID_DATA,"final URL revalidation before consent")
	checker.finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),"not-json".to_utf8_buffer())
	require(checker.state=="unavailable","malformed payload denied")
	if FileAccess.file_exists("res://live_release.json"):
		var live = JSON.parse_string(FileAccess.get_file_as_string("res://live_release.json"))
		var verified := U.inspect_release(live,"4.1.1")
		require(verified.state=="available" and verified.version=="4.1.2","real published release metadata")
		require(verified.digest=="sha256:80e9373610ac1731084beac3d9117ff5dc2ade19f155886eafec64991330867e","published digest")
	var note_payload := {"version":"4.1.2","changes":["Fixed a transition.","Improved loading."]}
	require(U.inspect_notes(note_payload,"4.1.2").size()==2,"installed patch notes")
	require(U.inspect_notes(note_payload,"4.1.1").is_empty(),"no misleading newer notes")
	require(U.inspect_notes(note_payload,"4.1.3").is_empty(),"no stale notes")
	require(U.inspect_notes({"version":"UNRELEASED","changes":["Candidate"]},"UNRELEASED").is_empty(),"no candidate notes as released")
	require(U.inspect_notes({"version":"4.1.2","changes":[""]},"4.1.2").is_empty(),"no blank notes")
	require(U.inspect_notes({"version":"4.1.2","changes":["a".repeat(181)]},"4.1.2").is_empty(),"bounded note")
	require(U.inspect_notes({"version":"4.1.2","changes":["a\nb"]},"4.1.2").is_empty(),"no multiline injection")
	require(U.inspect_notes({"version":"4.1.2","changes":[9]},"4.1.2").is_empty(),"notes must be text")
	checker.installed="4.1.2"
	checker.notes=U.inspect_notes(note_payload,checker.installed)
	require(checker.has_unseen_notes("4.1.1"),"show once after update")
	require(not checker.has_unseen_notes("4.1.2"),"do not reopen after acknowledged")
	require(not checker.has_unseen_notes("4.1.3"),"do not reopen after downgrade")
	require(checker.has_unseen_notes(""),"migration or first install shows matching notes")
	checker.notes.clear()
	require(not checker.has_unseen_notes("4.1.1"),"no empty or unreleased summary")
	checker.queue_free()
	await process_frame
	print("UPDATE_CHECK_TEST checks=",checks," failures=",failed)
	quit(1 if failed else 0)
