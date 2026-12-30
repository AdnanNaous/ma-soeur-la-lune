class_name FramePacing extends RefCounted
## Mobile-only main-thread work shaping. A single upload can still exceed
## a frame; never pretend a non-preemptible GPU call has a hard deadline.
static func upload_yield(mobile: bool, wide: bool, uploaded: int, elapsed_usec: int, target_ms: float) -> bool:
	return mobile and not wide and uploaded > 0 and elapsed_usec >= int(maxf(1.0,target_ms)*1000.0)

static func eviction_yield(mobile: bool, wide: bool, dropped: int, elapsed_usec: int, free_ratio: float, squeeze: float, have: int, limit: int) -> bool:
	# A severely memory-constrained device must reclaim immediately, not wait
	# for cosmetic frame pacing. Ordinary excess drains over successive ticks.
	if not mobile or wide or free_ratio < .07 or squeeze <= .45 or have > int(float(limit)*1.20):
		return false
	return dropped >= 2 or (dropped > 0 and elapsed_usec >= 2000)

static func adaptive_active(mobile: bool, auto_cool: bool, playing_world: bool, village: bool, rung: int) -> bool:
	return mobile and not auto_cool and playing_world and (village or rung > 0)

static func percentiles(samples: PackedFloat32Array) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	var n := sorted.size()
	if n == 0:
		return {"median":0.0,"p95":0.0,"p99":0.0}
	return {"median":sorted[clampi(int(n*.5),0,n-1)],"p95":sorted[clampi(int(n*.95),0,n-1)],"p99":sorted[clampi(int(n*.99),0,n-1)]}

# Editor-only fixture switch. Exported games never accept a user override.
static func mobile_policy() -> bool:
	return OS.has_feature("mobile") or (OS.has_feature("editor") and "--mobile-frame-pacing-test" in OS.get_cmdline_user_args())

static func new_policy_enabled() -> bool:
	return not (OS.has_feature("editor") and "--mobile-frame-pacing-test" in OS.get_cmdline_user_args() and "--mobile-pacing-reference" in OS.get_cmdline_user_args())
