class_name Pz extends RefCounted
## What all the riddles share: the lines they need, and help that comes slowly.
## First something in the picture breathes. Then a voice. The plain sentence is the last thing, and only for whoever is really stuck.
const SAY := {
	"mill":[["s","This door was not here before. Three moons, one inside the other, and a small lamp that shines on them."],["m","It does not want a key. It wants the right night.",""],["m","The outer one is red. It will not turn.","fear"]],
	"mill2":[["m","Three paintings. One scratch, two, three.",""]],
	"mill0":[["m","One of these moons is only a dark circle to me. I have not seen all of her paintings.",""]],
	"plate0":[["s","A stone in the floor, made to go down under a weight. You stand on it. Nothing moves."],["m","As if nobody was standing here.","fear"]],
	"plate1":[["s","It went down a hand's width and stopped. The gate hangs open as high as a child."],["m","Not enough. It needs something heavier.",""]],
	"plinth":[["s","Two stone feet, broken off above the ankle. Whoever stood here got tired of standing."]],
	"her":[["s","She does not cry any more. The light lies in her hands, and she holds it up, the way you hold something for a child."],["m","That was all she wanted. Somebody to look.","sad"]],
	"cist_wheel":[["s","A brass wheel. Behind the wall, a lot of water is waiting."]],
	"cist_high":[["s","The other wheel sits high under the roofs. There is a ring of dry weed on the wall below it. The water stood there once."]],
	"cist_gate":[["s","A gate with a chain. The chain goes up to a second wheel, high over the street. Nobody left a ladder."]],
	"swim":[["m","The water is not cold.","fear"]],
	"flame0":[["s","The wind comes in long breaths from the lake. It has eaten every light up here but the ones behind the stones."],["m","There is a big lamp at the end of the roof.",""],["m","If it burned, she could see it from the ice.","sad"]],
	"flame1":[["s","The big lamp has taken the flame, and it does not let go of it again."]],
	"flame2":[["s","A lamp as tall as two men. The side that looks at the lake is broken. The wind goes in and out."],["m","Every flame I put in there will only live for a moment.",""]],
	"duet0":[["m","Somebody is singing. Up there, on the ice.","fear"],["m","She only sings the first half. Then she waits.","sad"]],
	"veil":[["m","The light pushes me back. The bells want something first.",""]],
	"race_in":[["s","An old mill, under the house. Black water runs below the floor, and every board is soft."],["m","Slowly.",""]],
	"race_out":[["s","Behind you the last board lets go."],["m","Then I am not going back this way.","fear"]],
	"march0":[["s","A bell. Then steps, many of them, all at the same time."],["m","Somebody is coming. I do not want to be seen.","fear"]],
	"march1":[["s","The last one stops for a moment. He puts his hand on the place where you were hiding, the way you touch a bed to see if it is still warm."],["m","They were not looking for me. They were looking for somebody to carry.","fear"]]}
static func lines(id: String) -> Array:
	return SAY.get(id,[["s","…"]])
static func tell(id: String) -> void:
	await G.main.dlg.run(lines(id))
static func note(w: World, id: String) -> void:
	w.lock()
	await tell(id)
	w.lock(false)
## the goal line may be borrowed by the riddle she stands in front of
static var goal := ""
static func want(s: String, now := true) -> void:
	if goal == s:
		return
	goal = s
	if s != "" and now and G.main and G.main.hud:
		G.main.hud.quest_t = 5.0
		G.quest_changed.emit()
class Help extends RefCounted:
	## t runs only while she is near, awake and not getting anywhere. step() is called for every thing that goes right
	var t := 0.0
	var n := 0
	var at: Array = [22.0,45.0,75.0]
	var f: Array = []
	func _init(steps: Array, times: Array = []) -> void:
		f = steps
		if not times.is_empty():
			at = times
	func step() -> void:
		t = 0.0
		n = 0
	func run(dt: float, near := true) -> void:
		if not near or G.main.busy or n >= f.size():
			return
		t += dt
		if t > float(at[n]):
			n += 1
			(f[n-1] as Callable).call()
