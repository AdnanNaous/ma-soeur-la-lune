class_name CombatReadability extends RefCounted
## Mobile action readability rules. Kept independent from scene state for deterministic tests.
const WALK_STATES := ["idle","chase","alert","listen","hunt","flee","stun"]
static func escape_damage(mobile: bool, immortal: bool, hp: int) -> int:
	return maxi(1,hp) if mobile and not immortal else 1
static func separable(state: String, hanging: bool, lift: float, lying: float) -> bool:
	return not hanging and lift <= 0.0 and lying <= .12 and state in WALK_STATES
static func spacing_impulse(dx: float, min_gap: float, own_id: int, other_id: int) -> float:
	if absf(dx) >= min_gap or min_gap <= 0.0:
		return 0.0
	var side := signf(dx) if absf(dx) >= .1 else (1.0 if own_id > other_id else -1.0)
	return side*(1.0-absf(dx)/min_gap)
static func rhythm_delay(spb: float) -> float:
	# The rhythm guides the next cue, never decides whether a gesture succeeds.
	return clampf(spb*.24,.13,.22)
static func phrase_lead(spb: float) -> float:
	return clampf(spb*.75,.46,.66)+spb

## Only actual directions/objects from authored quest dialogue. No blanket word coloring.
const HINTS := ["salt first. then the bells","one hand of it for each grave","the only way to the lake goes down through your cellar","turn the cellar door","the tall house, back up the street","bring me oil for the lamp","warm the lantern at your fire","go to the bells. listen first","at the inn, upstairs","right behind me, up the stairs","by the well","take the key","in the bag","upstairs"]
static func highlight_range(line: String) -> Vector2i:
	var low := line.to_lower()
	for clue in HINTS:
		var at := low.find(clue)
		if at >= 0:
			return Vector2i(at,clue.length())
	return Vector2i(-1,0)
