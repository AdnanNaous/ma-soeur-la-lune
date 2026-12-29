class_name GoalGuide extends RefCounted
## Only explicitly named current objectives get a halo. Never guess a hidden
## object, a puzzle answer or an inactive interaction; no world lights spawned.
static func target(goal: String, zone: String) -> String:
	if zone in ["chapel","lake"] and goal == "Go right. Tap Climb at the rock face.":
		return "cliff_climb"
	match zone:
		"attic":
			if goal == "Take the lantern from the desk.": return "attic_lan"
			if goal == "Climb out of the window.": return "attic_win"
		"village":
			if goal.ends_with("Speak to the man in the tall hat.") or goal.ends_with("Bring Monsieur Vautrin the oil."): return "vautrin"
			if goal == "Speak to Bastien again." or goal.ends_with("Ask Bastien for oil."): return "bastien"
			if goal.ends_with("Unlock the tall house. It is yours.") or goal.begins_with("Go home, and "): return "home"
			if goal.ends_with("past the well, into the inn."): return "innd"
		"house":
			if goal.ends_with("Kneel at the fire.") and not goal.begins_with("Go down"): return "hearth"
			if goal == "Read the torn page on the desk.": return "desk"
			if goal == "Look at the painting beside the fire.": return "p1"
			if goal == "Look at Élodie's painting, by the window.": return "p2"
			if goal == "The last painting is at the inn. Go outside.": return "home_out"
			if goal == "Turn the moons on the cellar door.": return "cellar"
		"inn":
			if goal == "Look at Élodie's painting.": return "p3"
			if goal == "Go back out to the street.": return "inn_out"
		"crypt":
			if goal == "Take the silver moth from the stone table.": return "brooch"
			if goal == "Go down, behind the stone table.": return "lift"
		"wood":
			if goal == "Go right. Speak to the woman by the tent.": return "corbeau"
		"chapel":
			if goal == "Collect the silver feather from the stone table in the chapel.": return "altar"
		"spirit":
			if goal == "Go right. The door will open now.": return "sp_door"
		"roof":
			if goal == "Leave by the door at the end.": return "roof_out"
			if goal == "Light the big lamp at the end of the roof.": return "towerlamp"
	return ""
static func on_screen(point: Vector2, bounds: Rect2) -> bool:
	return point.is_finite() and bounds.has_point(point)

## A small empty silver lozenge, with a restrained breathing motion.
## Its pointer is centered on the existing goal position; no world effect.
static func marker_points(o: Vector2, phase: float) -> PackedVector2Array:
	var r := 12.0+1.5*sin(phase*2.1)
	var c := o-Vector2(0,8.0)
	return PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*.72,0),c+Vector2(0,r),c+Vector2(-r*.72,0),c+Vector2(0,-r)])
