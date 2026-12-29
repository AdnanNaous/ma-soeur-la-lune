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
	require(is_equal_approx(Budget.medium_world_scale(true,2,1080.0,838.0/1080.0),720.0/1080.0),"Medium phone world render height limited")
	require(is_equal_approx(Budget.medium_world_scale(false,2,1080.0,.8),.8),"PC Medium render unchanged")
	require(is_equal_approx(Budget.medium_world_scale(true,4,1080.0,.8),.8),"mobile Ultra unchanged")
	require(is_equal_approx(Budget.medium_world_scale(true,2,1080.0,.5),.5),"already lower render scale remains lower")
	require(Budget.defer_resident_upgrade(true,false,true,15.0,12.0,false,100),"oversized resident upgrade deferred")
	require(not Budget.defer_resident_upgrade(true,false,false,15.0,12.0,false,100),"first visible art or downgrade never delayed")
	require(not Budget.defer_resident_upgrade(true,true,true,15.0,12.0,false,100),"loading curtain never delayed")
	require(not Budget.defer_resident_upgrade(true,false,true,15.0,12.0,true,100),"calm upload permitted")
	require(not Budget.defer_resident_upgrade(true,false,true,15.0,12.0,false,6000),"upgrade never starves")
	require(not Budget.defer_resident_upgrade(false,false,true,15.0,12.0,false,100),"desktop scheduling unchanged")

	require(Budget.village_scale(0)==1.0 and Budget.village_scale(3)==.70,"first village bounded pixel-scale policy")
	var first := Budget.village_step(0,0.0,4.0,29.0,51.0,.35,16.67)
	require(first.rung==1 and first.good==0.0,"observed severe frame-time lowers only one rung")
	require(Budget.village_step(3,0.0,4.0,70.0,90.0,.9,16.67).rung==3,"severe never passes floor")
	require(Budget.village_step(2,24.0,4.0,16.1,19.2,.01,16.67).rung==2,"no premature recovery")
	var restored := Budget.village_step(2,28.0,4.0,16.2,19.0,.02,16.67)
	require(restored.rung==1 and restored.good==0.0,"recover only after 30 stable seconds")
	require(Budget.village_step(2,28.0,4.0,19.0,25.0,.1,16.67).good==0.0,"unstable window resets recovery")
	require(Budget.village_step(2,4.0,0.0,0.0,0.0,0.0,16.67).rung==2,"invalid sample leaves rung unchanged")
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
