extends Node
## Global state: save data, inventory, quests, skills, settings.
signal changed
signal toast(kind, title, text)
signal quest_changed

const SAVE := "user://save.json"
const CFG := "user://settings.json"
var d := {}
var cfg := {"music":0.85, "sfx":0.9, "quality":3, "auto":false, "wiped":false,"ended":false,"cv":2, "haptics":true, "shake":true, "tilt":true, "text":1, "scale":1.0, "tips":true, "crt":true, "hz":true}
var main: Node = null
var bot := false

const ITEMS := {
	"lantern":["Élodie's Lantern","It was burning in my room when I woke up. It gives light, but it is not warm."],
	"ribbon":["Blue Ribbon","I tied it in her hair every morning, until she said she was too old for it."],
	"key":["The House Key","The key to our own front door. Monsieur Vautrin did not let our fingers touch."],
	"musicbox":["The Music Box","Six notes: four, five, three, one, two, three. She could not sleep without it."],
	"letter":["The Burnt Letter","\"I am going to Paris in the spring, and I am going alone. Please do not be angry, Margaux.\""],
	"brooch":["Moth Brooch","A silver moth. When I hold my breath, it holds its breath too."],
	"crow":["Black Feathers","Madame Corbeau says they are hers. They are warm, and they have a heartbeat."],
	"feather":["Silver Feather","It weighs nothing. I think I weigh nothing too."],
	"oil":["A Flask of Oil","It is warm. Bastien said to keep it under my coat. For Monsieur Vautrin's lamp."],
	"salt":["A Bag of Salt","For three open graves by the chapel. Before the bells, Madame Corbeau said. Not after."],
	"book":["The Book of Names","Every name the lake ever learned. It is angry, and it is on my side."],
	"mask":["White Mask","There is no face on it yet. It fits me perfectly."]}
const SKILLS := {
	"l1":{"n":"Wider Glow","b":0,"c":1,"r":"","t":"The lantern reaches a third further into the dark."},
	"l2":{"n":"Thrifty Flame","b":0,"c":1,"r":"l1","t":"A flare burns less moonlight."},
	"l3":{"n":"Lingering Dawn","b":0,"c":2,"r":"l2","t":"Each flare leaves light on the ground that burns the Hollow."},
	"l4":{"n":"Eclipse","b":0,"c":2,"r":"l3","t":"The flare grows wider and strikes twice as hard."},
	"o1":{"n":"Soft Step","b":1,"c":1,"r":"","t":"The Hollow must be closer to hear you."},
	"o2":{"n":"Long Wing","b":1,"c":1,"r":"o1","t":"Moth Step carries you further."},
	"o3":{"n":"Afterimage","b":1,"c":2,"r":"o2","t":"Nothing can touch you during Moth Step."},
	"o4":{"n":"Swarm","b":1,"c":2,"r":"o3","t":"Moth Step wounds whatever it passes through."},
	"m1":{"n":"Another Petal","b":2,"c":1,"r":"","t":"One more petal of life."},
	"m2":{"n":"Keen Ear","b":2,"c":1,"r":"m1","t":"Nearby memories chime and glow through the dark."},
	"m3":{"n":"Steady Hands","b":2,"c":2,"r":"m2","t":"Timed prompts close more slowly."},
	"m4":{"n":"Her Hand in Mine","b":2,"c":2,"r":"m3","t":"Once between shrines, she catches you when you fall."}}
const QUESTS := {
	"salt":{"n":"Salt","main":false,"s":[
		"Lay salt on the three open graves by the chapel, before you play for the bells.",
		"The graves are closed. What was in them will stay there."]},
	"lamps":{"n":"The Lamplighter","main":false,"s":[
		"Four lamps went cold: the street, the crypt, the wood, the chapel. Wake them with a flare.",
		"All four lamps burn. Tell Bastien.",
		"Bastien can see the road again."]},
	"crows":{"n":"Three Black Feathers","main":false,"s":[
		"Madame Corbeau lost three feathers: over the roofs, under the village, above the wood road.",
		"I have all three feathers. Take them to her tent.",
		"She sewed them to my shadow."]},
	"main":{"n":"Nine Nights","main":true,"s":[
		"Go down the street to the man with the lamp. He sees everybody who passes.",
		"Ask Monsieur Vautrin about Élodie.",
		"Open our front door with the key. It is the tall house, back up the street.",
		"Warm the lantern at the fire in our kitchen.",
		"Search Élodie's room, upstairs.",
		"The cellar door has three moons. Find Élodie's three paintings.",
		"Go through the crypt. The crying comes from the other end.",
		"There is a second village down here. Climb out of it.",
		"Cross the Hollow Wood.",
		"Play our song on the chapel bells.",
		"Climb the cliff behind the chapel, up to the lake.",
		"Run.",
		"Face the Keeper.",
		"Go to her."]}}

func fresh() -> Dictionary:
	return {"v":3,"cp":"start","hp":5,"items":["lantern"],"q":{"main":0},"skills":[],"pts":0,"shards":[],"flags":{},"lamps":[],"deaths":0,"crows":0,"time":0.0,"choice":""}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	d = fresh()
	load_cfg()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			bot = true
	_inputs()

func load_cfg() -> void:
	if not FileAccess.file_exists(CFG):
		return
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(CFG)) != OK or not js.data is Dictionary:
		return
	var c: Dictionary = js.data
	for k in c:
		if cfg.has(k) and (num(cfg[k]) and num(c[k]) or cfg[k] is bool and c[k] is bool):   # a setting that makes no sense stays as it was
			cfg[k] = c[k]
	# older versions lowered the picture by themselves and saved that: the best picture is the setting now, and it stays
	if not num(c.get("cv",1)) or int(c.get("cv",1)) < 2:
		cfg.quality = 3
	cfg.auto = false
	cfg.cv = 2
	cfg.quality = clampi(int(cfg.quality),0,3)
	for k in ["music","sfx"]:
		cfg[k] = clampf(float(cfg[k]),0.0,1.0)
	cfg.scale = clampf(float(cfg.scale),.7,1.35)
func _inputs() -> void:
	var m := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE],"flare":[KEY_L,KEY_F],"dash":[KEY_K,KEY_SHIFT],"use":[KEY_E,KEY_ENTER],"strike":[KEY_X,KEY_J],"menu":[KEY_ESCAPE,KEY_TAB]}
	var j := {"jump":JOY_BUTTON_A,"flare":JOY_BUTTON_RIGHT_SHOULDER,"strike":JOY_BUTTON_X,"dash":JOY_BUTTON_B,"use":JOY_BUTTON_Y,"menu":JOY_BUTTON_START,"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN}
	for a in m:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.3)
		for k in m[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		var b := InputEventJoypadButton.new()
		b.button_index = j[a]
		InputMap.action_add_event(a, b)
	for ax in [["left",JOY_AXIS_LEFT_X,-1.0],["right",JOY_AXIS_LEFT_X,1.0],["up",JOY_AXIS_LEFT_Y,-1.0],["down",JOY_AXIS_LEFT_Y,1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = ax[1]
		e.axis_value = ax[2]
		InputMap.action_add_event(ax[0], e)

const LATER := {"book":"The page after mine is still empty. I look every time.","lantern":"It was burning beside the hole in the ice. It gives light, but it is not warm.","ribbon":"It is tied in a knot I do not know how to make.","key":"The key to our own front door. It has never opened from this side.","musicbox":"Six notes. I do not remember who used to wind it. I do not remember my own hands on it.","brooch":"A silver moth. I have been holding my breath for a long time."}
func item_text(i: String) -> String:
	## the things in the bag do not change. What she knows about them does
	return LATER[i] if has("feather") and LATER.has(i) else ITEMS[i][1]
func bot_skip_intro() -> bool:
	return bot and not "--intro" in OS.get_cmdline_user_args()
func has_save() -> bool:
	return not read_save(SAVE).is_empty() or not read_save(SAVE+".bak").is_empty()
func save() -> void:
	## written beside the old one first; the last good save is kept, so a dead battery costs one shrine at most
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	if not read_save(SAVE).is_empty():
		DirAccess.copy_absolute(SAVE, SAVE + ".bak")
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)
func read_save(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(p)) != OK:
		return {}
	var x = js.data
	if not (x is Dictionary) or not x.has("cp") or int(x.get("v",0)) != 3:
		return {}
	var b := mend(x)
	if not World.CP.has(b.cp):
		b.cp = "start"
	if b.cp == "start" and b.flags.get("woke",false) and not b.flags.get("attic",false):
		b.cp = "attic"   # older saves: she never left her room
	if b.items.is_empty():
		b.items = ["lantern"]
	return b
static func num(v) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT]
func mend(x: Dictionary) -> Dictionary:
	## a damaged field falls back to the value of a new game, and what nobody knows is left out
	var b := fresh()
	for k in x:
		var v = x[k]
		if v == null:
			continue
		if b.has(k):
			if num(b[k]) != num(v) or not num(v) and typeof(v) != typeof(b[k]):
				continue
		elif (k in ["hour","hide_i","khp","lhp","kd","ld","unseen"] or String(k).begins_with("t_")) and not num(v):
			continue
		elif k == "kturn" and not (v is Array and v.size() == 2 and v.all(func(z): return num(z))):
			continue
		b[k] = v
	b.hp = clampi(int(b.hp),1,9)
	for k in ["pts","crows","deaths"]:
		b[k] = maxi(0,int(b[k]))
	var q := {"main":0}
	for k in b.q:
		if QUESTS.has(k) and num(b.q[k]):
			q[k] = clampi(int(b.q[k]),0,QUESTS[k].s.size()-1)
	b.q = q
	var f := {}
	for k in b.flags:
		f[k] = true if b.flags[k] else false
	b.flags = f
	# the phone may have closed the game between a door and the words behind it: the goal belongs to the place she wakes in
	b.q.main = maxi(b.q.main,{"crypt":6,"under":6,"cistern":7,"woodin":8,"wood":8,"chapel":9,"spirit":10,"keep":10,"castle":10,"roof":10,"lake":10}.get(b.cp,0))
	b["items"] = known(b["items"],ITEMS)
	b.skills = known(b.skills,SKILLS)
	b.lamps = known(b.lamps)
	b.shards = known(b.shards)
	return b
func known(L: Array, D := {}) -> Array:
	var o := []
	for i in L:
		if i is String and not i in o and (D.is_empty() or D.has(i)):
			o.append(i)
	return o
func load_save() -> bool:
	for p in [SAVE,SAVE+".bak"]:
		var b := read_save(p)
		if not b.is_empty():
			if p != SAVE:
				print("REPAIR save restored from the copy")
			d = b
			return true
	return false
func wipe_save() -> void:
	for p in [SAVE,SAVE+".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
func save_cfg() -> void:
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(cfg))

func flag(k: String) -> bool:
	return d.flags.get(k, false)
func set_flag(k: String, v := true) -> void:
	d.flags[k] = v
	changed.emit()
func outfit() -> int:
	return 2 if flag("white") else (1 if flag("attic") or not flag("woke") else 0)
func has(i: String) -> bool:
	return i in d.items
func skill(s: String) -> bool:
	return s in d.skills
func max_hp() -> int:
	return 5+(1 if skill("m1") else 0)+(1 if flag("petal") else 0)
func give(i: String, show := true) -> void:
	if not i in d.items:
		d.items.append(i)
	if show:
		toast.emit("item", ITEMS[i][0], i)
	changed.emit()
func quest(id: String, step: int) -> void:
	if int(d.q.get(id, -1)) >= step:
		return
	d.q[id] = step
	quest_changed.emit()
	changed.emit()
	if step > 0 or id != "main":
		toast.emit("quest", QUESTS[id].n, QUESTS[id].s[step])
func goal() -> String:
	if not has("key") and flag("oil_ask"):
		if has("oil"):
			return "Take the oil to Monsieur Vautrin, up the street."
		return "Hit Bastien's straw man." if flag("straw_on") and not flag("straw") else "Ask Bastien for oil. He is by the well, further down the street."
	## what to do now, in one line
	if flag("spirit_in") and not flag("white"):
		return "Find three pieces of her voice in the dark."
	if flag("white") and not flag("keep_done") and main and main.world and main.world.zone == "keep":
		if not flag("kgate"):
			return "The clock on the landing remembers other nights." if flag("kclock") else "Go up the great stair."
		return "Make their shadows hold hands." if not flag("kshadow") else "Leave by the door at the end."
	if flag("white") and not flag("castle_done"):
		return "Get out of the Red House." if flag("candles") else "Light all four candles at the same time."
	if flag("bells") and not has("feather"):
		return "The way behind the altar is open. Kneel there."
	if flag("hide_on") and not flag("hide_done"):
		return "Somebody is hiding. Follow the humming."
	return QUESTS.main.s[clampi(qstep("main"),0,QUESTS.main.s.size()-1)]
func qstep(id: String) -> int:
	return int(d.q.get(id, -1))
func shard(id: String) -> void:
	if id in d.shards:
		return
	d.shards.append(id)
	toast.emit("shard", "I remember", Story.mem(d.shards.size()-1))
	changed.emit()
func learn(s: String) -> bool:
	var k = SKILLS[s]
	if s in d.skills or d.pts < k.c or (k.r != "" and not k.r in d.skills):
		return false
	d.pts -= k.c
	d.skills.append(s)
	if s == "m1":
		d.hp += 1
	changed.emit()
	return true
