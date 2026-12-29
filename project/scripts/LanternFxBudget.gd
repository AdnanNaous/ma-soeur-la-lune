class_name LanternFxBudget extends RefCounted
## Phone effects preserve the physical lantern, hit reach and timing, but avoid
## sword-like painted crescents, long-lived body parts and persistent blood decals.
static func trail_samples(mobile: bool, plunge: bool) -> int:
	return (12 if plunge else 18) if mobile else (26 if plunge else 60)

static func trail_dots(mobile: bool) -> int:
	return 5 if mobile else 0

static func splats(mobile: bool, requested: int) -> int:
	return mini(requested,3) if mobile else requested

static func blood_particles(mobile: bool, requested: int) -> int:
	return mini(requested,8) if mobile else requested

static func split_death(mobile: bool) -> bool:
	return not mobile

static func bits_life(mobile: bool) -> float:
	return 2.0 if mobile else 5.5
