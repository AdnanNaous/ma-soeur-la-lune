extends SceneTree
## Isolated test: copy this script and the two production helper scripts into a minimal Godot project.
const Budget = preload("res://scripts/TransitionBudget.gd")
const Card = preload("res://scripts/MobileTransitionCard.gd")
var failures := 0
var checks := 0

func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	require(Budget.worker_limit(false,true,0.02,0.3)==12,"desktop wide unchanged")
	require(Budget.worker_limit(false,false,0.02,0.3)==2,"desktop normal unchanged")
	require(Budget.upload_cap_mb(false,true,0.02,0.3)==64.0,"desktop wide upload unchanged")
	require(Budget.upload_cap_mb(false,false,0.02,0.3)==24.0,"desktop normal upload unchanged")
	require(Budget.worker_limit(true,true,0.4,1.0)==3,"mobile wide concurrency")
	require(Budget.worker_limit(true,false,0.4,1.0)==2,"mobile normal concurrency")
	require(Budget.worker_limit(true,true,0.09,0.7)==2,"mobile pressure concurrency")
	require(Budget.worker_limit(true,true,0.04,0.4)==1,"critical memory concurrency")
	require(Budget.upload_cap_mb(true,true,0.4,1.0)==16.0,"mobile wide upload cap")
	require(Budget.upload_cap_mb(true,false,0.4,1.0)==12.0,"mobile normal upload cap")
	require(Budget.upload_cap_mb(true,true,0.1,0.7)==8.0,"mobile pressure upload cap")
	require(Budget.can_queue(true,2,16*Budget.MIB,16*Budget.MIB,0.5,1.0),"exact pending cap")
	require(not Budget.can_queue(true,2,16*Budget.MIB,17*Budget.MIB,0.5,1.0),"pending budget rejects excess")
	require(Budget.can_queue(true,0,0,50*Budget.MIB,0.05,0.4),"oversized read can progress alone")
	require(not Budget.can_queue(true,1,50*Budget.MIB,1,0.05,0.4),"oversized read stays alone")
	require(not Budget.can_queue(true,1,15*Budget.MIB,2*Budget.MIB,0.1,0.7),"pressure cap")
	require(Budget.can_queue(false,2,80*Budget.MIB,80*Budget.MIB,0.1,0.7),"desktop queue unchanged")
	require(Budget.light_loader(true,2,0.5,1.0),"mid-range mobile card")
	require(Budget.light_loader(true,5,0.1,0.7),"under pressure even high tier uses card")
	require(not Budget.light_loader(true,4,0.5,1.0),"healthy high tier retains painted loader")
	require(not Budget.light_loader(false,0,0.02,0.3),"desktop painted loader retained")
	require(Budget.room_build_usec(false,true)==24000,"desktop wide build slices unchanged")
	require(Budget.room_build_usec(false,false)==4000,"desktop normal build slices unchanged")
	require(Budget.room_build_usec(true,true)==10000,"mobile wide build yields before 60Hz frame time")
	require(Budget.room_build_usec(true,false)==4000,"mobile normal build slices unchanged")
	var card := Card.new()
	root.add_child(card)
	card.update_card("Saint-Lune","Loading…",0.618,0.8)
	require(card.heading=="Saint-Lune" and is_equal_approx(card.progress,0.618),"card displays real progress")
	require(is_equal_approx(card.modulate.a,0.8),"card alpha")
	card.update_card("Village","Loading…",2.0,4.0)
	require(card.progress==1.0 and card.modulate.a==1.0,"clamp overflow")
	card.update_card("Village","Loading…",-1.0,-0.2)
	require(card.progress==0.0 and card.modulate.a==0.0,"clamp underflow")
	require(card.get_child_count()==0 and card.material==null,"no extra render surface or shader")
	await process_frame
	card.queue_free()
	print("TRANSITION_BUDGET_TEST checks=",checks," failures=",failures)
	quit(1 if failures else 0)
