extends Node
## Source-only migration fixture using the actual G.load_save/G.save path.
## The save is synthetic 4.1.0 schema v3; never uses a real person's saves.
var checks := 0
var failures := 0
func check(label: String, good: bool) -> void:
	checks += 1
	print("LEGACY SAVE ", "OK " if good else "FAIL ",label)
	if not good: failures += 1
func _ready() -> void:
	Desk.set_process(false)
	Desk.set_process_input(false)
	call_deferred("run")
func run() -> void:
	# Test harness must set a disposable user:// before launching this scene.
	var old := {"v":3,"cp":"chapel","hp":4,"items":["lantern","key","musicbox","brooch"],"q":{"main":9},"skills":["l1"],"pts":3,"shards":["m1"],"flags":{"lan":true,"attic":true,"flare":true,"wood_in":true},"lamps":["village","chapel"],"deaths":2,"crows":1,"time":1800.5,"choice":""}
	var original := JSON.stringify(old)
	var file := FileAccess.open(G.SAVE,FileAccess.WRITE)
	file.store_string(original)
	file.close()
	file = FileAccess.open(G.CFG,FileAccess.WRITE)
	file.store_string(JSON.stringify({"quality":2,"fps":60,"music":.7,"sfx":.8,"cv":3,"full":false}))
	file.close()
	check("4.1.0 schema recognized",G.has_save() and G.load_save())
	check("checkpoint progress health retained",G.d.cp=="chapel" and G.qstep("main")==9 and G.d.hp==4)
	check("inventory and skill retained",G.has("key") and G.has("brooch") and G.skill("l1"))
	check("flags lamps and deaths retained",G.flag("flare") and G.d.lamps==["village","chapel"] and G.d.deaths==2)
	check("playtime retained",is_equal_approx(float(G.d.time),1800.5))
	check("reading did not rewrite original save",FileAccess.get_file_as_string(G.SAVE)==original)
	G.load_cfg()
	check("old manual quality and FPS retained",G.cfg.quality==2 and G.cfg.fps==60)
	check("new language defaults to English",G.cfg.language=="en")
	G.save()
	check("old save has byte-exact backup",FileAccess.get_file_as_string(G.SAVE+".bak")==original)
	check("new saved progress still readable",G.load_save() and G.d.cp=="chapel" and G.qstep("main")==9)
	print("LEGACY_SAVE_CHECKS=",checks," FAILURES=",failures)
	get_tree().quit(1 if failures else 0)
