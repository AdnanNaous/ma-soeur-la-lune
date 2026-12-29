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
	var center := Vector2(500,220)
	for phase in [0.0,0.75,1.5,3.0,6.0]:
		var pts := GoalGuide.marker_points(center,phase)
		check(pts.size()==5 and pts[0]==pts[4])
		check(pts[0].x==center.x and pts[2].x==center.x)
		check(absf(pts[1].x+pts[3].x-center.x*2.0)<.001)
		for point in pts:
			check(point.distance_to(center)<24.0)
	print("GOAL_GUIDE_CHECKS=%d FAILURES=%d" % [checks,failures])
	quit(failures)
