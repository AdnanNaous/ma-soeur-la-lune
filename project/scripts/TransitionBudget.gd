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
