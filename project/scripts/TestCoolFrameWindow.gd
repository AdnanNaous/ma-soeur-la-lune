extends Node
## Deterministic sample-window regression. No real thermal or frame-rate claim.
var failures := 0
var checks := 0
func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var monitor := Cool.new()
	for i in 240:
		monitor.record_frame(16.65)
	require(monitor.F.size() == 240,"all samples retained for quantiles")
	require(absf(monitor.sampled_ms - 3996.0) < .01,"rolling elapsed calculation")
	monitor.record_frame(16.65)
	require(monitor.sampled_ms > 4000.0,"ordinary measurement threshold")
	require(absf(Cool.share(monitor.F,.5) - 16.65) < .001,"percentile samples unchanged")
	monitor.interrupt_samples()
	require(monitor.F.is_empty() and monitor.sampled_ms == 0.0,"scene interruption discards stale samples")
	require(monitor.skip == 60,"warm-up resumes after interruption")
	monitor.record_frame(33.3)
	require(absf(monitor.sampled_ms - 33.3) < .001 and monitor.F.size() == 1,"new scene sample independent")
	monitor.trial_t = 2.4
	monitor.interrupt_samples()
	require(monitor.trial_t == 5.0 and monitor.sampled_ms == 0.0,"aborted high-refresh trial restarts its full window")
	monitor.trial_t = 0.0
	monitor.interrupt_samples()
	require(monitor.trial_t == 0.0,"ordinary play does not start a trial")
	monitor.record_frame(8.3)
	monitor.reset_samples()
	require(monitor.F.is_empty() and monitor.sampled_ms == 0.0,"explicit reset clears both fields")
	monitor.free()
	print("COOL_SAMPLE_TEST checks=",checks," failures=",failures)
	get_tree().quit(1 if failures else 0)
