extends SceneTree
## Real Godot decoder smoke for all 11 staged Theora streams; virtual 60 Hz.
## Run on isolated fixture with hardlinked authored clip directory, no game autoloads.
func fail(reason: String) -> void:
	push_error("CINEMATIC_DECODE_FAIL "+reason)
	quit(1)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var manifest := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--manifest="):
			manifest = arg.trim_prefix("--manifest=")
	var proof = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	if not proof is Dictionary or not proof.get("files") is Array or proof.files.size() != 11:
		fail("missing proof manifest")
		return
	var total_frames := 0
	for row in proof.files:
		var file: String = row.clip
		if file.get_file() != file or not file.ends_with(".ogv"):
			fail("invalid file "+file)
			return
		var stream = load("res://clip/"+file)
		if not stream is VideoStreamTheora:
			fail("not a Theora stream "+file)
			return
		var player := VideoStreamPlayer.new()
		root.add_child(player)
		player.stream = stream
		player.loop = false
		var duration := player.get_stream_length()
		if duration <= 0 or duration > 300:
			fail("unexpected video duration "+file)
			return
		if row.get("video") is Dictionary and absf(duration-float(row.video.duration)) > .042:
			fail("duration mismatch "+file)
			return
		var ended := [false]
		player.finished.connect(func(): ended[0] = true)
		player.play()
		var seen_progress := false
		var peak := 0.0
		for frame in range(ceili(duration*60)+180):
			await process_frame
			peak = maxf(peak,player.get_stream_position())
			if peak >= minf(.5,duration*.2):
				seen_progress = true
			if ended[0]:
				break
		if not ended[0] or not seen_progress or peak < maxf(0,duration-.15):
			fail("decoder did not finish at authored endpoint "+file+" pos="+str(peak)+" duration="+str(duration))
			return
		print("CINEMATIC_DECODE "+file+" duration="+str(duration)+" finished=true")
		player.queue_free()
		await process_frame
		total_frames += int(row.get("frames",0)) if row.get("frames") != null else 0
	print("MOBILE_CINEMATIC_DECODER_CHECKS=11 FAILURES=0 AUTHORED_FRAMES="+str(total_frames))
	quit()
