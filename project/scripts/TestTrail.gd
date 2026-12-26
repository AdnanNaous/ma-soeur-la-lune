extends Node
## Every state a real save ever had: source/test/trail.jsonl was written by a test player on its way from the bed to the last ice (--trail).
## Each line is loaded as if the phone had closed the game at that moment. With --walk the pilot then plays on for a while and must get further.
##   --trail-file=PATH   --step=3 (only every third line)
var t
func run() -> void:
	var f := "res://../source/test/trail.jsonl"
	var step := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trail-file="):
			f = a.substr(13)
		if a.begins_with("--step="):
			step = maxi(1,int(a.substr(7)))
	f = ProjectSettings.globalize_path(f)
	if not t.ok("the trail is there",FileAccess.file_exists(f),f):
		return
	var L := FileAccess.get_file_as_string(f).split("\n",false)
	for i in range(t.sd%step,L.size(),step):
		var q = JSON.parse_string(L[i])
		var k := "%d, %s at %d" % [i,q.zone,int(q.x)]
		if t.skip(k):
			continue
		await one(k,q)
	await t.title()
func one(k: String, q: Dictionary) -> void:
	await t.title()
	t.look()
	G.wipe_save()
	G.d = q.d
	G.save()
	var up: bool = await t.start({},false)
	if not up:
		up = await t.calm(40.0)
	var s: String = t.stuck()
	if s == "" and G.d.flags.size() < q.d.flags.size():
		s = "forgot something"
	if s == "":
		s = await t.sound_()
	if s == "":
		s = t.seen()
	if s == "":
		s = next()
	t.ok(k,s == "",s if s != "" else "-> %s: %s" % [t.w().zone,G.goal()])
func next() -> String:
	## the pilot knows what a player would do from here. The thing must exist, and it must be possible to use it
	var pi = load("res://scripts/Pilot.gd").new()
	pi.m = t.m
	pi.w = t.w()
	pi.p = t.p()
	var g: Dictionary = pi.goal()
	pi.free()
	if not g.has("k"):
		return "" if not g.has("wait") or t.w().zone == "crypt" else "nothing to do in %s" % t.w().zone
	for i in t.w().inters:
		if i.id == g.k and t.w().zone_at(i.p.x) == t.w().zone:
			return "" if not i.c.is_valid() or i.c.call() else "'%s' cannot be used" % g.k
	return "'%s' is not in %s" % [g.k,t.w().zone]
