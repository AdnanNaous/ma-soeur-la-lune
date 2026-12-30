class_name TransitionBudget extends RefCounted
## Keep transition work bounded on mobile. These are conservative starting budgets, not device guarantees.
const MIB := 1048576

static func pressured(free_ratio: float, squeeze: float) -> bool:
	return free_ratio < 0.12 or squeeze < 0.7

static func worker_limit(mobile: bool, wide: bool, free_ratio: float, squeeze: float) -> int:
	if not mobile:
		return 12 if wide else 2
	if free_ratio < 0.07 or squeeze <= 0.45:
		return 1
	return 2 if pressured(free_ratio, squeeze) or not wide else 3

static func upload_cap_mb(mobile: bool, wide: bool, free_ratio: float, squeeze: float) -> float:
	if not mobile:
		return 64.0 if wide else 24.0
	if pressured(free_ratio, squeeze):
		return 8.0
	return 16.0 if wide else 12.0

static func max_pending_bytes(free_ratio: float, squeeze: float) -> int:
	return (16 if pressured(free_ratio, squeeze) else 32) * MIB

static func can_queue(mobile: bool, inflight: int, pending: int, next_file_bytes: int, free_ratio: float, squeeze: float) -> bool:
	if not mobile:
		return true
	# A single oversized texture may proceed alone; otherwise drain before reading another.
	# The source payload is a conservative estimate, not total driver/GPU memory.
	return inflight == 0 or pending + maxi(0, next_file_bytes) <= max_pending_bytes(free_ratio, squeeze)

static func light_loader(mobile: bool, quality: int, free_ratio: float, squeeze: float) -> bool:
	return mobile and (quality <= 2 or pressured(free_ratio, squeeze))

static func room_build_usec(mobile: bool, wide: bool) -> int:
	# Yield after this much main-thread construction time. Not a guaranteed frame cap:
	# an individual operation (mesh creation, upload) can still exceed the budget.
	if not wide:
		return 4000
	return 10000 if mobile else 24000

## Reduce only physical world render pixels on mobile Medium. Logical viewport,
## texture quality, lights, water, object visibility, and desktop are unchanged.
static func medium_world_scale(mobile: bool, quality: int, logical_height: float, original_scale: float) -> float:
	if mobile and quality == 2 and logical_height > 0.0:
		return minf(original_scale,720.0/logical_height)
	return original_scale

## Do not upload an oversized detail upgrade while the player is moving.
## Initial art, downgrades and the loading curtain must proceed; no starvation.
static func defer_resident_upgrade(mobile: bool, wide: bool, resident_upgrade: bool, size_mb: float, cap_mb: float, calm: bool, age_ms: int) -> bool:
	return mobile and not wide and resident_upgrade and size_mb > cap_mb and not calm and age_ms < 6000

## First village render-only safeguard for a manually chosen mobile preset.
## No Q/ease, lighting, shadow, water, geometry, texture residency or puzzle changes.
const VILLAGE_SCALES := [1.0,.90,.80,.70]
static func village_scale(rung: int) -> float:
	return VILLAGE_SCALES[clampi(rung,0,VILLAGE_SCALES.size()-1)]

static func village_step(rung: int, good_seconds: float, observed_seconds: float, median_ms: float, p95_ms: float, late_share: float, budget_ms: float) -> Dictionary:
	var n := clampi(rung,0,VILLAGE_SCALES.size()-1)
	var good := maxf(0.0,good_seconds)
	if budget_ms <= 0.0 or median_ms <= 0.0 or observed_seconds <= 0.0:
		return {"rung":n,"good":good}
	var severe := median_ms > budget_ms*1.35 or (late_share > .25 and p95_ms > budget_ms*1.60)
	if severe:
		return {"rung":mini(n+1,VILLAGE_SCALES.size()-1),"good":0.0}
	if median_ms <= budget_ms*1.03 and p95_ms <= budget_ms*1.25 and late_share < .04:
		good += observed_seconds
		if n > 0 and good >= 30.0:
			return {"rung":n-1,"good":0.0}
	else:
		good = 0.0
	return {"rung":n,"good":minf(good,30.0)}

## The final grade/paint/ripple shader is more expensive than a simple blit.
## Reuse the existing intermediate only on mobile Low/Medium when display
## height warrants it. No quality rung, water shader, light or map changes.
static func mobile_post_height(mobile: bool, quality: int, preset_height: float) -> float:
	if mobile and quality in [1,2]:
		return minf(preset_height,720.0)
	return preset_height
