extends Node
## Looks at every picture the player would see and says when one of them is not true yet: she hangs in the air behind the fade, the camera
## is still on its way, the wrong music plays, she stands there without a movement, the words speak in the dark, the hands stay locked.
## Runs beside every test, and beside the pilot and the random hands with --watch. Prints WATCH BAD. Not part of the exported game.
##   --trail   also writes every state a save can have to user://trail.jsonl, one line each (used by the test "trail")
var m: Node
var T := 0.0
var was := 1.0               # how much of the last picture was covered
var view_was := ""
var bad := {}
var firsts := 0
var quiet := {}              # when each complaint was printed last
var n := {}                  # how long each trouble has lasted
var lock_t := -1.0           # since when the picture is open and the hands are still tied
var trail: FileAccess = null
var last_state := ""
var loud := true
var only_dark := false
var od_was := false
var off := false             # a test stages something no player can see
const SEEN := .97
func go(mm: Node) -> void:
	m = mm
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000      # after everybody else has moved: this is what gets drawn
	if "--trail" in OS.get_cmdline_user_args():
		trail = FileAccess.open("user://trail.jsonl",FileAccess.WRITE)
func complain(k: String, s := "") -> void:
	bad[k] = int(bad.get(k,0))+1
	if T-float(quiet.get(k,-99.0)) > 4.0 or bad[k] == 1:
		quiet[k] = T
		if loud:
			print("WATCH BAD %6.1fs %s: %s  [%s]" % [T,k,s,where()])
func where() -> String:
	var w = m.world
	if w == null or not is_instance_valid(w) or w.pl == null:
		return "no world"
	var p = w.pl
	return "zone %s at %d,%d st %s anim %s busy %s ctl %s dlg %s cine %s" % [w.zone,p.position.x,p.position.y,p.st,p.act.anim,m.busy,p.ctl,m.dlg.live,m.cine.on]
func since(k: String, on: bool, dt: float) -> float:
	n[k] = float(n.get(k,0.0))+dt if on else 0.0
	return n[k]
func ink_v() -> float:
	if not m.ink.visible:
		return 0.0
	var t = m.ink.material.get_shader_parameter("t")
	return float(t) if t != null else 0.0
func scene_v() -> float:
	## the painted way between two places
	if m.loader == null or not m.loader.live:
		return 0.0
	return (1.0-m.loader.melt) if m.loader.going else (1.0 if m.loader.covered else m.loader.gather)
func loading() -> bool:
	return m.lscreen != null and is_instance_valid(m.lscreen) and m.lscreen.is_inside_tree() and not m.lscreen.is_queued_for_deletion() and m.lscreen.visible
func curtain() -> float:
	## how much of the world is covered right now, 0..1
	var c := 0.0
	if m.blk.visible:
		c = maxf(c,m.blkv)
	c = maxf(c,ink_v())
	only_dark = c < .5 and m.darkv > .5       # the game put out the light on purpose: she may be running through it
	c = maxf(c,m.darkv)
	c = maxf(c,scene_v())
	if loading():
		c = maxf(c,m.lscreen.modulate.a)
	return c
func view() -> String:
	## what lies under the curtain
	if m.cine.pics.cur != null and is_instance_valid(m.cine.pics.cur):
		return "picture"
	if m.world != null and is_instance_valid(m.world) and m.world.visible and m.world.pl != null and not m.world.touring:
		for l in m.get_children():
			if l is CanvasLayer:
				for z in l.get_children():
					if z is Finale or z is Epilogue:
						return "finale"
		return "world"
	return "other"
func _process(dt: float) -> void:
	var rd := dt/maxf(.02,Engine.time_scale)
	T += rd
	if m == null or off or m.away:       # in the pocket nobody looks
		return
	record()
	var c := curtain()
	var v := view()
	if since("menu talk",m.paused and v == "world" and (m.dlg.live or m.cine.on or m.qte_ui.live),rd) > .4:
		complain("the story goes on behind the menu","")
		n["menu talk"] = -99.0
	if v == "world" and not m.paused:
		if c < SEEN and (was >= SEEN or view_was != "world"):
			if view_was != "world" and view_was != "" and was < .5:
				complain("hard cut","the world appears without a fade (after %s)" % view_was)
			first()
		always(c,rd)
	else:
		lock_t = -1.0
	was = c
	od_was = only_dark
	view_was = v
func first() -> void:
	## the first picture of the world after something covered it
	firsts += 1
	lock_t = 0.0
	var w: World = m.world
	var p: Player = w.pl
	if p.st == "dead":
		return
	if w.process_mode == Node.PROCESS_MODE_DISABLED:
		complain("first: world asleep","visible but not running")
	var runs := od_was and p.ctl
	if not p.is_on_floor() and not p.st in ["climb"] and not runs:
		complain("first: in the air","velocity %s" % p.velocity)
	if p.act.anim in ["air","jump","djump","land","dash","death","hit"] and not runs:
		complain("first: wrong pose",p.act.anim)
	pose("first")
	if not p.visible or not p.act.visible or p.act.spr.modulate.a < .5 or fdis(p) > .05:
		complain("first: she is not there","visible %s dissolve %.2f" % [p.act.visible,fdis(p)])
	if w.zone != w.zone_at(p.position.x):
		complain("first: zone","is %s, should be %s" % [w.zone,w.zone_at(p.position.x)])
	camera("first")
	sound("first")
	var a: Color = w.get_meta("amb") if w.has_meta("amb") else World.ZN[w.zone].amb
	var q: Color = World.ZN[w.zone].amb
	if absf(a.r-q.r)+absf(a.g-q.g)+absf(a.b-q.b) > .06 and not (w.keeper and is_instance_valid(w.keeper) and w.keeper.active):
		complain("first: light of another room","%s, should be %s" % [a,q])
	if absf(Engine.time_scale-1.0) > .02 and not m.qte_ui.live and FX.stop_t <= 0:
		complain("first: slow time",str(Engine.time_scale))
	for e in w.enemies:
		if is_instance_valid(e) and e.alive and e.visible and not e.hang and absf(e.position.x-p.position.x) < 170.0 and absf(e.position.y-p.position.y) < 120.0 and p.ctl and w.fight == null:
			complain("first: enemy on top of her","%s %s at %d" % [e.kind,e.st,int(e.position.x-p.position.x)])
func fdis(p: Player) -> float:
	var d = p.act.mat.get_shader_parameter("dissolve")
	return float(d) if d != null else 0.0
func pose(k: String) -> void:
	var a: Actor = m.world.pl.act
	if a.anim == "" or not a.A.anims.has(a.anim):
		complain(k+": no movement","'%s'" % a.anim)
	elif a.spr.region_rect.size.x < 8.0 or a.spr.texture == null:
		complain(k+": empty picture of her",str(a.spr.region_rect))
	var want: String = ["margaux_g","margaux","margaux_w"][G.outfit()]
	if ResourceLoader.exists("res://tex/ch_%s.png" % want) and Actor.atlases.get(want,{}) != a.A:
		complain(k+": wrong dress","should be "+want)
func zoom_to() -> float:
	return m.world.zoom_want()
func camera(k: String) -> void:
	var w: World = m.world
	var p: Player = w.pl
	if w.focus == null and w.focus_w <= 0.01:
		var d := w.cam_pos.distance_to(w.cam_target())
		if d > 60.0:
			complain(k+": camera still on its way","%d px from its place" % int(d))
		var z := zoom_to()
		if absf(w.cam_z/z-1.0) > .10 and p.act.anim != "wake":
			complain(k+": camera still zooming","%.2f, wants %.2f" % [w.cam_z,z])
	var u := w.to_uv(p.position+Vector2(0,-70))
	if w.focus == null and (u.x < .02 or u.x > .98 or u.y < .04 or u.y > .99):
		complain(k+": she is outside the picture","at %.2f,%.2f of the screen" % [u.x,u.y])
	if w.cam == null or not w.cam.is_current():
		complain(k+": another camera is on","")
func sound(k: String) -> void:
	var w: World = m.world
	if w.fight != null or (w.keeper and is_instance_valid(w.keeper) and w.keeper.active) or m.cine.on or m.busy and Snd.cur == "":
		return
	var q = World.ZN[w.zone]
	if w.zone == "mill" and Snd.cur == "":       # the music holds its breath until she is over the boards
		return
	if Snd.cur != q.mus and not Snd.cur in ["memory","boss"]:
		complain(k+": music of another place","'%s', should be '%s'" % [Snd.cur,q.mus])
	if Snd.cur_amb != q.am:
		complain(k+": air of another place","'%s', should be '%s'" % [Snd.cur_amb,q.am])
func waiting() -> bool:
	## something on the screen waits for the player's finger, or tells a story
	if m.dlg.live or m.cine.on or m.qte_ui.live or m.paused:
		return true
	for c in m.ui.get_children():
		if c != m.tscreen and c != m.lscreen and c is Control and c.visible and not c.is_queued_for_deletion() and c.modulate.a > .05:
			return true
	return false
func always(c: float, rd: float) -> void:
	var w: World = m.world
	var p: Player = w.pl
	if is_nan(p.position.x) or is_nan(w.cam_pos.x) or is_nan(w.cam_z):
		complain("not a number",str(p.position))
		return
	if since("no room",c < SEEN and Set3.ALL.has(w.zone) and not (Set3.ALL[w.zone].up and Set3.ALL[w.zone].whole),rd) > (.6 if m.arriving else .25):      # the loading scene has .35 s to come (Main.arrive)
		var r3: Set3 = Set3.ALL[w.zone]
		complain("the place is not there","%s up %s whole %s, room %s, arriving %s, loader %s, curtain %.2f, busy %s, at %s" % [w.zone,r3.up,r3.whole,w.rooms.R.get(w.zone),m.arriving,m.loader.live,c,m.busy,p.position])
		n["no room"] = -60.0
	if c >= SEEN:
		if since("dark talk",m.dlg.live and maxf(m.blkv if m.blk.visible else 0.0,ink_v()) > .985,rd) > .6:
			complain("words in the dark","'%s'" % m.dlg.tx.text.left(40))
		if since("long dark",not waiting() and not m.loader.live and not m.arriving and m.dlg.ct <= 0,rd) > 3.0:
			complain("long dark","nothing to see for %.1f s" % n["long dark"])
			n["long dark"] = 0.0
		return
	n["dark talk"] = 0.0
	n["long dark"] = 0.0
	pose("always")
	# the hands: free soon after the picture opens, unless somebody speaks
	if lock_t >= 0.0:
		if p.ctl and not m.busy:
			lock_t = -1.0
		elif waiting() or p.st == "dead" or w.focus != null or p.act.anim == "wake":
			lock_t = 0.0
		else:
			lock_t += rd
			if lock_t > 2.6:
				complain("hands tied after a fade","%.1f s" % lock_t)
				lock_t = -1.0
	var u := w.to_uv(p.position+Vector2(0,-70))
	if since("outside",w.focus == null and w.focus_w < .1 and p.st != "dead" and (u.x < .012 or u.x > .988 or u.y < -.05 or u.y > 1.02),rd) > .5:
		complain("she left the picture","at %.2f,%.2f of the screen" % [u.x,u.y])
		n["outside"] = 0.0
	if p.st == "move":
		var fl := p.is_on_floor()
		if since("ground air",fl and p.act.anim in ["air","jump","djump"] and p.att <= 0,rd) > .35:
			complain("air pose on the ground",p.act.anim)
			n["ground air"] = 0.0
		if since("slide",fl and p.act.anim == "idle" and absf(p.velocity.x) > 160.0 and p.att <= 0,rd) > .3:
			complain("slides without a step","%d px/s" % int(p.velocity.x))
			n["slide"] = 0.0
		if since("hover",not fl and absf(p.velocity.y) < 5.0 and absf(p.velocity.x) < 5.0 and w.process_mode != Node.PROCESS_MODE_DISABLED,rd) > .6:
			complain("hangs in the air","")
			n["hover"] = 0.0
	if since("shown",m.playing and not m.busy and p.ctl and not m.hud.shown,rd) > 1.0:
		complain("no buttons on the screen","")
		n["shown"] = 0.0
func record() -> void:
	if trail == null or not m.playing or m.world == null or not is_instance_valid(m.world) or m.world.pl == null:
		return
	var s := JSON.stringify([G.d.cp,G.d.q,G.d["items"],G.d.flags,G.d.skills,G.d.lamps,G.d.shards,G.d.crows,G.d.get("hide_i",0),G.d.get("khp",3),G.d.get("lhp",4)])
	if s == last_state:
		return
	last_state = s
	trail.store_line(JSON.stringify({"t":snappedf(T,.1),"zone":m.world.zone,"x":int(m.world.pl.position.x),"y":int(m.world.pl.position.y),"busy":m.busy,"d":G.d}))
	trail.flush()
func report() -> int:
	print("WATCH END %d first pictures, %d kinds of trouble" % [firsts,bad.size()])
	for k in bad:
		print("WATCH SUM %s x%d" % [k,bad[k]])
	return bad.size()
func _exit_tree() -> void:
	if loud:
		report()
