extends Node
## The phone throws the game out of its memory while it is in the background: a real kill, a real new start (source/test/mobile.sh).
##   --step=die --moment=3     plays to a moment, is put away, and is killed      --step=live --moment=3   the next start: is everything there
##   --step=write              saves as fast as it can until somebody kills it     --step=read              the save must be whole
var t
var base := {"cp":"village","items":["oil","ribbon"],"flags":["met_corbeau","crack","road_in"]}
func moments() -> Array:
	var m = t.m
	return [
		["standing","village",func(): t.put(700.0)],
		["in the middle of a talk","village",func(): t.w().talk("vautrin")],
		["behind a door","village",func(): t.w().door_to(Vector2(27150,-2),1)],
		["on her knees","village",func(): t.w().kneel("village")],
		["in a painted scene","village",func(): t.w().lock(); await m.cine.play("memory3"); t.w().lock(false)],
		["falling","village",func(): t.put(35000.0,-4.0); t.p().position.y = t.w().kill_y(t.p().position)+4.0],
		["dying","village",func(): t.put(700.0); G.d.hp = 1; t.p().inv = 0; t.p().hurt(t.p().position+Vector2(50,0))],
		["in an ambush","village",func(): t.put(1500.0); t.w().siege("test",1000.0,2000.0,[["shade"]])],
		["on the way into the Dark","spirit",func(): t.w().deep.enter_dark(); await t.secs(3.5)],
		["on the way out of the Dark","keep",func(): t.w().deep.out_of_dark(); await t.secs(2.5)],
		["in the menu","village",func(): m.open_menu()],
		["in the slow moment","village",func(): t.put(700.0); m.qte(3,"Test",3.0,t.p().position,"any")]]
func arg(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+k+"="):
			return a.substr(k.length()+3)
	return ""
func die() -> void:
	OS.execute("kill",["-9",str(OS.get_process_id())])
func run() -> void:
	match arg("step"):
		"die":
			var q: Array = moments()[int(arg("moment"))]
			await t.start(t.state("lake",base))
			t.quiet_world()
			q[2].call()
			await t.secs(.9 if not "way" in q[0] else 3.8)
			t.phone(NOTIFICATION_APPLICATION_FOCUS_OUT)
			t.phone(NOTIFICATION_APPLICATION_PAUSED)
			await t.frames(3)
			FileAccess.open("user://expect.json",FileAccess.WRITE).store_string(JSON.stringify(G.d))
			die()
		"live":
			var q: Array = moments()[int(arg("moment"))]
			var x: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://expect.json"))
			t.ok(q[0]+": Continue is there",G.has_save())
			await t.start({},false)
			await t.calm(30.0)
			var lost: Array = x.flags.keys().filter(func(f): return x.flags[f] and not G.flag(f))
			var gone: Array = x["items"].filter(func(i): return not G.has(i))
			t.ok(q[0]+": nothing is forgotten",lost.is_empty() and gone.is_empty(),"%s %s" % [lost,gone])
			var s: String = t.stuck()
			if s == "":
				s = await t.sound_()
			t.ok(q[0]+": she plays on",s == "" and t.w().zone == q[1],"%s, in %s" % [s,t.w().zone])
			s = t.seen()
			t.ok(q[0]+": pictures",s == "",s)
		"write":
			G.d = t.state("wood")
			var i := 0
			while true:
				i += 1
				G.d["n"] = i
				G.d.flags["f%d" % (i%400)] = true
				G.save()
				if i%50 == 0:
					await get_tree().process_frame
		"read":
			var a := G.read_save(G.SAVE)
			var b := G.read_save(G.SAVE+".bak")
			t.ok("killed while saving",not a.is_empty() or not b.is_empty(),"save %s, copy %s, number %s" % ["whole" if not a.is_empty() else "BROKEN","whole" if not b.is_empty() else "broken",a.get("n",b.get("n",-1))])
