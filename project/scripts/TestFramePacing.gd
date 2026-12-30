extends SceneTree
const Pacing = preload("res://scripts/FramePacing.gd")
const Budget = preload("res://scripts/TransitionBudget.gd")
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
	require(not Pacing.upload_yield(true,false,0,50000,2.0),"first required art remains eligible even after long main-thread work")
	require(Pacing.upload_yield(true,false,1,50000,2.0),"long first upload ends this frame's batch")
	require(not Pacing.upload_yield(true,false,1,1999,2.0),"fast completion retains available upload budget")
	require(Pacing.upload_yield(true,false,2,2000,2.0),"exact elapsed threshold")
	require(not Pacing.upload_yield(true,true,6,90000,2.0),"loading curtain unchanged")
	require(not Pacing.upload_yield(false,false,6,90000,2.0),"desktop unchanged")
	var pending := 10
	var frames := 0
	while pending > 0:
		var uploaded := 0
		while pending > 0 and not Pacing.upload_yield(true,false,uploaded,50000,2.0):
			pending -= 1
			uploaded += 1
		frames += 1
		require(uploaded==1,"first upload allowed each frame; no starvation after long operations")
	require(frames==10,"all required work eventually progresses")
	require(not Pacing.eviction_yield(true,false,0,90000,.5,1.0,100,100),"first eligible eviction progresses")
	require(not Pacing.eviction_yield(true,false,1,1999,.5,1.0,100,100),"second ordinary eviction allowed if fast")
	require(Pacing.eviction_yield(true,false,1,2000,.5,1.0,100,100),"ordinary expensive eviction ends batch")
	require(Pacing.eviction_yield(true,false,2,500,.5,1.0,100,100),"ordinary batch max two")
	require(not Pacing.eviction_yield(true,false,8,90000,.06,1.0,100,100),"critical free memory bypasses pacing")
	require(not Pacing.eviction_yield(true,false,8,90000,.5,.45,100,100),"critical memory squeeze bypass")
	require(not Pacing.eviction_yield(true,false,8,90000,.5,1.0,121,100),"over 20 percent excess bypass")
	require(not Pacing.eviction_yield(true,true,8,90000,.5,1.0,100,100),"curtain eviction unchanged")
	require(not Pacing.eviction_yield(false,false,8,90000,.5,1.0,100,100),"desktop eviction unchanged")
	require(Pacing.adaptive_active(true,false,true,true,0),"initial village eligible")
	require(Pacing.adaptive_active(true,false,true,false,2),"scale retained when leaving village")
	require(not Pacing.adaptive_active(true,false,true,false,0),"no unnecessary scale allocation outside village")
	require(not Pacing.adaptive_active(false,false,true,true,2),"desktop policy inactive")
	require(not Pacing.adaptive_active(true,true,true,true,2),"auto-cool independent")
	require(not Pacing.adaptive_active(true,false,false,true,2),"no active world")
	require(Budget.village_step(2,28.0,4.0,16.2,19.0,.02,16.67).rung==1,"actual scale recovery only after good samples")
	var samples := PackedFloat32Array()
	for i in range(100):
		samples.append(float(99-i))
	var m := Pacing.percentiles(samples)
	require(m.median==50.0 and m.p95==95.0 and m.p99==99.0,"actual window median/p95/p99")
	require(samples[0]==99.0,"source frame samples immutable")
	require(Pacing.percentiles(PackedFloat32Array()).p99==0.0,"empty safe")
	print("FRAME_PACING_TEST checks=",checks," failures=",failures)
	quit(1 if failures else 0)
