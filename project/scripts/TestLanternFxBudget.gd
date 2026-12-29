extends SceneTree
const Budget = preload("res://scripts/LanternFxBudget.gd")
var checks := 0
var failures := 0
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	expect(Budget.trail_samples(true,false)==18,"mobile lantern trail cap")
	expect(Budget.trail_samples(false,false)==60,"desktop trail unchanged")
	expect(Budget.trail_samples(true,true)==12,"mobile plunge trail cap")
	expect(Budget.trail_samples(false,true)==26,"desktop plunge unchanged")
	expect(Budget.trail_dots(true)==5,"mobile pools of light")
	expect(Budget.splats(true,14)==3,"limit mobile decals")
	expect(Budget.splats(true,1)==1,"small count preserved")
	expect(Budget.splats(false,14)==14,"desktop splats unchanged")
	expect(Budget.blood_particles(true,34)==8,"mobile particles capped")
	expect(Budget.blood_particles(false,34)==34,"desktop particles unchanged")
	expect(not Budget.split_death(true) and Budget.split_death(false),"only mobile leaves no severed bodies")
	expect(Budget.bits_life(true)==2.0 and Budget.bits_life(false)==5.5,"mobile fragments fade early")
	var samples: Array = []
	for i in 24:
		samples.append(Vector2(i*10.0,0.0))
	var stroke := Budget.trail_style(samples,Color(1,.6,.3),0.0,2.0)
	expect(stroke.points.size()==18 and stroke.points[0]==samples[6] and stroke.points[17]==samples[23],"bounded connected newest samples")
	expect(stroke.glow.size()==18 and stroke.core.size()==18,"two complete colour strips")
	expect(stroke.core[0].a==0.0 and stroke.core[17].a>=.94 and stroke.glow[17].a>=.49,"visible bright core and glow ease from tail")
	expect(stroke.outer_width>stroke.inner_width and stroke.inner_width>=8.0,"legible width")
	var faded := Budget.trail_style(samples,Color.WHITE,1.0,2.0)
	expect(faded.core[17].a==0.0 and faded.glow[17].a==0.0,"complete fade")
	expect(Budget.trail_style([Vector2.ZERO],Color.WHITE,0.0,1.0).points.is_empty(),"no degenerate single sample")
	print("LANTERN_FX_CHECKS=",checks," FAILURES=",failures)
	quit(1 if failures else 0)
