extends Node
var checks := 0
var failures := 0
func check(ok: bool, id: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(id)
func _ready() -> void:
	for hp in range(1,8):
		check(CombatReadability.escape_damage(true,false,hp)==hp,"ordinary mobile escape finishes attacker")
		check(CombatReadability.escape_damage(true,true,hp)==1,"immortal narrative enemy retains existing damage")
		check(CombatReadability.escape_damage(false,false,hp)==1,"desktop damage unchanged")
	for state in ["idle","chase","alert","listen","hunt","flee","stun"]:
		check(CombatReadability.separable(state,false,0,0),"ground spacing allowed "+state)
	for state in ["drop","grab","vault","attack","dead","warn"]:
		check(not CombatReadability.separable(state,false,0,0),"spacing never interrupts "+state)
	check(not CombatReadability.separable("chase",true,0,0),"hanging")
	check(not CombatReadability.separable("stun",false,1,0),"airborne")
	check(not CombatReadability.separable("stun",false,0,.6),"knocked")
	for dx in [-120.0,-10.0,0.0,10.0,120.0]:
		check(is_equal_approx(CombatReadability.spacing_impulse(dx,84,1,2),-CombatReadability.spacing_impulse(-dx,84,2,1)),"opposed spacing "+str(dx))
	check(CombatReadability.spacing_impulse(84,84,1,2)==0,"no spacing when separated")
	check(CombatReadability.spacing_impulse(-42,84,1,2)==-.5,"proportional smooth push")
	for tempo in [.55,.66,.83]:
		check(CombatReadability.rhythm_delay(tempo)>=.13 and CombatReadability.rhythm_delay(tempo)<=.22,"prompt gap limited")
		check(CombatReadability.phrase_lead(tempo)<1.5,"mobile intro bounded")
	var line := "Now take the key. It opens your house."
	var r := CombatReadability.highlight_range(line)
	check(line.substr(r.x,r.y)=="take the key","quest clue exact text")
	check(CombatReadability.highlight_range("I am cold. It is dark.").x<0,"no generic story highlighting")
	check(CombatReadability.highlight_range("Salt first. Then the bells.")==Vector2i(0,"Salt first. Then the bells".length()),"bell clue spans both instructions")
	print("COMBAT_READABILITY_CHECKS=",checks," FAILURES=",failures)
	get_tree().quit(1 if failures else 0)
