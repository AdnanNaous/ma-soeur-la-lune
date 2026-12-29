extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
func _initialize() -> void:
	check(GoalGuide.target("Take the lantern from the desk.","attic") == "attic_lan")
	check(GoalGuide.target("Climb out of the window.","attic") == "attic_win")
	check(GoalGuide.target("Go left. Bring Monsieur Vautrin the oil.","village") == "vautrin")
	check(GoalGuide.target("Go right, past the well. Ask Bastien for oil.","village") == "bastien")
	check(GoalGuide.target("Read the torn page on the desk.","house") == "desk")
	check(GoalGuide.target("Go upstairs. Read the page on the desk.","house") == "")
	check(GoalGuide.target("Look at Élodie's painting.","inn") == "p3")
	check(GoalGuide.target("Take the silver moth from the stone table.","crypt") == "brooch")
	check(GoalGuide.target("Collect the silver feather from the stone table in the chapel.","chapel") == "altar")
	check(GoalGuide.target("Listen to our song. Ring it on the bells.","chapel") == "")
	check(GoalGuide.target("Somebody is hiding. Follow the humming.","house") == "")
	check(GoalGuide.target("Collect the silver feather from the stone table in the chapel.","village") == "")
	check(GoalGuide.target("","attic") == "")
	var bounds := Rect2(50,50,900,450)
	check(GoalGuide.on_screen(Vector2(500,200),bounds))
	check(not GoalGuide.on_screen(Vector2(10,200),bounds))
	check(not GoalGuide.on_screen(Vector2(500,600),bounds))
	check(not GoalGuide.on_screen(Vector2(INF,200),bounds))
	print("GOAL_GUIDE_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
