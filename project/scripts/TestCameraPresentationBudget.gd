extends SceneTree
const B = preload("res://scripts/CameraPresentationBudget.gd")
var checks := 0
var failures := 0
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func lamp(id: int, p: Vector2, r: float, energy := 1.0, essential := false) -> Dictionary:
	return {"id":id,"position":p,"radius":r,"energy":energy,"essential":essential}
func _initialize() -> void:
	var v := Vector2(500,300)
	var lamps := [lamp(0,Vector2(20,0),100),lamp(1,Vector2(40,0),100),lamp(2,Vector2(0,600),100),lamp(3,Vector2(0,0),100,0),lamp(4,Vector2(400,0),100,1,true),lamp(5,Vector2(2000,0),100,1,true),lamp(6,Vector2(-40,0),100),lamp(7,Vector2(640,0),100)]
	var a := B.select_lights(lamps,Vector2.ZERO,v,2)
	expect(a.size()==3 and a.has(0) and a.has(1) and a.has(4),"two decorative plus essential")
	expect(not a.has(2),"light vertically offscreen excluded")
	expect(not a.has(3),"zero-energy light excluded")
	expect(not a.has(5),"offscreen essential light not rendered")
	expect(not a.has(6),"stable tie-break")
	var b := B.select_lights(lamps,Vector2.ZERO,v,10)
	expect(b.has(7),"light whose radius intersects screen remains visible")
	var c := B.select_lights(lamps,Vector2(2000,0),v,2)
	expect(c.size()==1 and c.has(5),"teleport recomputes immediately, no stale frame threshold")
	var d := B.select_lights(lamps,Vector2.ZERO,v,0)
	expect(d.size()==1 and d.has(4),"essential survives zero decorative budget")
	expect(B.foreground_visible(0,500,600,50),"foreground edge overlap preserved")
	expect(not B.foreground_visible(0,500,1200,50),"far foreground skipped")
	expect(lamps.size()==8 and lamps[3].energy==0,"presentation leaves original world data unchanged")
	print("CAMERA_PRESENTATION_CHECKS=",checks," FAILURES=",failures)
	quit(1 if failures else 0)
