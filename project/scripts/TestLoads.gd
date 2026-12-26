extends Node
## Save, quit, load, in every place and every state of the story: is she on the ground, in the right room, in the right dress, does the
## goal fit, is there something to do, do doors and enemies stand where the story left them, does she walk.
var t
## name -> [preset, changes, zone it must open in, the thing the player needs next (or "")]
func table() -> Dictionary:
	return {
		"woke":["",{"flags":["woke"]},"attic","attic_lan"],
		"lantern taken":["",{"flags":["woke","lan"]},"attic","attic_win"],
		"street":["",{"flags":["woke","lan","attic"]},"village","vautrin"],
		"oil asked":["",{"flags":["woke","lan","attic","oil_ask"]},"village","bastien"],
		"oil":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw"],"items":["oil"]},"village","vautrin"],
		"key":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done"],"items":["key"],"q":2,"cp":"village"},"village","home"],
		"home":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in"],"items":["key"],"q":3,"cp":"house"},"house","hearth"],
		"hearth lit":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare"],"items":["key","musicbox"],"q":4,"cp":"house"},"house","desk"],
		"letter":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare","letter_done"],"items":["key","musicbox","letter"],"q":5,"cp":"house"},"house",""],
		"hiding":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare","letter_done","hide_on"],"items":["key","musicbox","letter"],"q":5,"cp":"house"},"house",""],
		"hiding, half found":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare","letter_done","hide_on"],"items":["key","musicbox","letter"],"q":5,"cp":"house","hide_i":2},"house",""],
		"paintings":["",{"flags":["woke","lan","attic","oil_ask","straw_on","straw","oil_done","home_in","flare","letter_done","hide_on","hide_done","read_stone_1","read_stone_4","read_stone_6","inn_up"],"items":["key","musicbox","letter"],"q":5,"cp":"house"},"house","cellar"],
		"under the mill":["mill",{},"mill","raceout"],
		"crypt":["crypt",{"flags":["crypt_in"]},"crypt",""],
		"crypt, plate":["crypt",{"flags":["crypt_in","plate"]},"crypt",""],
		"crypt, beam":["crypt",{"flags":["crypt_in","plate","beam"]},"crypt","brooch"],
		"crypt, moth":["crypt",{"flags":["crypt_in","plate","beam","weeper"],"items":["brooch"]},"crypt","lift"],
		"hidden road":["crypt",{"flags":["crypt_in","crack"],"cp":"under"},"under",""],
		"stair, below":["cistern",{"flags":["cist_in"]},"cistern","valve0"],
		"stair, gate":["cistern",{"flags":["cist_in","cist_gate"]},"cistern",""],
		"stair, twins":["cistern",{"flags":["cist_in","cist_gate","cist_twins"]},"cistern",""],
		"wood":["wood",{"flags":["wood_in"]},"wood",""],
		"wood shrine":["wood",{"flags":["wood_in"],"cp":"wood"},"wood",""],
		"chapel":["chapel",{},"chapel",""],
		"chapel, salt":["chapel",{"items":["salt"],"flags":["met_corbeau","b_note"]},"chapel","salt0"],
		"chapel, bells":["chapel",{"flags":["bells"]},"chapel","altar"],
		"the Dark":["spirit",{},"spirit","sp_door0"],
		"the Dark, heard":["spirit",{"flags":["voice0","voice1","voice2"]},"spirit","sp_door"],
		"keep":["keep",{},"keep","kclock"],
		"keep, gate":["keep",{"flags":["kwater","kseed","kcrank","kgate"]},"keep","kst0"],
		"keep, shadow":["keep",{"flags":["kwater","kseed","kcrank","kgate","kshadow"]},"keep",""],
		"castle":["castle",{},"castle","cand0"],
		"castle, candles":["castle",{"flags":["candles"]},"castle",""],
		"roof":["castle",{"flags":["candles","siege_red"],"cp":"roof"},"roof",""],
		"roof, big lamp":["roof",{"flags":["tower_lamp"]},"roof",""],
		"roof, light":["castle",{"flags":["candles","siege_red","birds","tower_lamp","see_light"],"cp":"roof"},"roof","roof_out"],
		"out of the castle":["cliff",{},"chapel",""],
		"lake":["lake",{},"lake",""],
		"lake, the march is over":["lake",{"flags":["march"]},"lake",""],
		"lake, hunted":["lake",{"flags":["chased"],"q":11},"lake",""],
		"keeper wounded":["lake",{"flags":["chased","boss_seen"],"q":12,"khp":1,"kd":3},"lake",""],
		"keeper gone":["lake",{"flags":["chased","boss_seen","boss"],"q":13},"lake",""],
		"black ice":["lake",{"flags":["chased","boss_seen","boss","last"],"q":13,"lhp":2,"ld":1},"black",""]}
func run() -> void:
	var L := table()
	for k in L:
		if t.skip(k):
			continue
		await one(k,L[k])
	# every shrine and every point she can wake at, at the end of the story and in the middle
	for cp in World.CP:
		if not t.skip("point "+cp):
			await one("point "+cp,["lake",{"cp":cp},"",""])
	await t.title()
func one(k: String, q: Array) -> void:
	t.look()
	var d: Dictionary = t.state(q[0],q[1])
	var up: bool = await t.start(d)
	if not up:
		await t.calm(40.0)
	var s: String = t.stuck()
	if not t.ok(k+": opens",s == "",s):
		return
	var w: World = t.w()
	var p: Player = t.p()
	var e := []
	if q[2] != "" and w.zone != q[2]:
		e.append("she is in %s, not in %s" % [w.zone,q[2]])
	if not p.is_on_floor():
		e.append("not on the ground")
	if q[3] != "":
		var hit := false
		for i in w.inters:
			if i.id == q[3] and (not i.c.is_valid() or i.c.call()) and w.zone_at(i.p.x) == w.zone:
				hit = true
		if not hit:
			e.append("'%s' is not there" % q[3])
	if G.goal() == "":
		e.append("no goal")
	e.append_array(doors(w))
	for x in w.enemies:
		if is_instance_valid(x) and x.alive and not x.hang and absf(x.position.x-p.position.x) < 200 and absf(x.position.y-p.position.y) < 150:
			e.append("%s waits %d px from her" % [x.kind,int(absf(x.position.x-p.position.x))])
	var lost: Array = d.flags.keys().filter(func(f): return G.flag(f) != d.flags[f])
	if not lost.is_empty():
		e.append("forgot %s" % str(lost))
	t.ok(k+": true",e.is_empty(),", ".join(e) if not e.is_empty() else "%s, \"%s\"" % [w.zone,G.goal()])
	s = await t.sound_()
	t.ok(k+": plays",s == "",s)
	await t.secs(1.0)
	s = t.seen()
	t.ok(k+": pictures",s == "",s)
func doors(w: World) -> Array:
	## what the story opened must be open, what it did not must be shut
	var e := []
	if (w.crypt_gate_b.collision_layer == 0) != G.flag("plate"):
		e.append("the crypt gate")
	if (w.lk.cgate2b.collision_layer == 0) != G.flag("beam"):
		e.append("the gate behind the mirrors")
	if (w.gate_b.collision_layer == 0) != G.flag("gate"):
		e.append("the village gate")
	if (w.deep.gate_b.collision_layer == 0) != G.flag("candles"):
		e.append("the gate of the candles")
	if w.veil.visible == G.flag("bells"):
		e.append("the veil in the chapel")
	if G.flag("boss") and not G.flag("last") and w.keeper != null and is_instance_valid(w.keeper) and w.keeper.active:
		e.append("the Keeper is back")
	return e
