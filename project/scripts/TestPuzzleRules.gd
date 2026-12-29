extends SceneTree
## Run without game art: godot --headless --path project --script res://scripts/TestPuzzleRules.gd
var checks := 0
var errors: Array[String] = []
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors.append(label)
func _initialize() -> void:
	var seq := [0,1,2]
	var i := 0
	for bell in [4,0,3,1,0,2]:
		i = PuzzleRules.bell_next(seq,i,bell)
	check(i == 3,"one correct three-note answer with mistakes between")
	check(PuzzleRules.bell_next(seq,1,4)==1,"wrong bell preserves progress")
	check(PuzzleRules.bell_next(seq,3,2)==3,"completed answer cannot advance twice")
	for a in 8:
		for b in 8:
			check(PuzzleRules.shadow_turns_match([a,b]) == (a in [7,0,1] and b in [3,4,5]),"statue pair %d %d" % [a,b])
	check(PuzzleRules.shadow_view_needed(4940.0,false),"foreground rock in puzzle obscures wall")
	check(PuzzleRules.shadow_view_needed(5040.0,false),"foreground pillar in puzzle obscures wall")
	check(not PuzzleRules.shadow_view_needed(4599.0,false),"outside puzzle retains foreground")
	check(not PuzzleRules.shadow_view_needed(5000.0,true),"solved puzzle retains foreground")
	check(PuzzleRules.shadow_hint([0,0],0.0,0.0,false).contains("right statue"),"orient right statue")
	check(PuzzleRules.shadow_hint([3,4],0.0,0.0,false).contains("left statue"),"orient left statue")
	check(PuzzleRules.shadow_hint([0,4],5000.0,4900.0,false).ends_with("left."),"lamp left")
	check(PuzzleRules.shadow_hint([0,4],4800.0,4900.0,false).ends_with("right."),"lamp right")
	check(PuzzleRules.shadow_hint([0,4],4900.0,4900.0,true).contains("met"),"aligned")
	for d in PuzzleRules.DIRECTIONS:
		var v: Vector2 = PuzzleRules.VECTOR[d]
		check(PuzzleRules.swipe_matches(d,v*70.0),"correct direction "+d)
		check(not PuzzleRules.swipe_matches(d,-v*110.0),"opposite direction "+d)
		check(not PuzzleRules.swipe_matches(d,(v+v.orthogonal())*100.0),"ambiguous diagonal "+d)
		check(not PuzzleRules.swipe_matches(d,v*30.0),"short drag "+d)
		check(PuzzleRules.swipe_direction(0,d)==d,"authored direction "+d)
	check(PuzzleRules.swipe_direction(5,"")==">","fallback directions cycle")
	for e in errors:
		printerr(e)
	print("PUZZLE_RULES_CHECKS=%d FAILURES=%d" % [checks,errors.size()])
	quit(0 if errors.is_empty() else 1)
