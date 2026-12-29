class_name PuzzleRules extends RefCounted
## Pure rules shared by the mobile puzzle interactions and deterministic tests.
const DIRECTIONS := ["<", ">", "^", "v"]
const VECTOR := {"<":Vector2.LEFT, ">":Vector2.RIGHT, "^":Vector2.UP, "v":Vector2.DOWN}

static func bell_next(notes: Array, progress: int, bell: int) -> int:
	if progress < 0 or progress >= notes.size():
		return clampi(progress,0,notes.size())
	return progress+1 if bell == int(notes[progress]) else progress

static func shadow_turns_match(turns: Array) -> bool:
	return turns.size() == 2 and int(turns[0]) in [7,0,1] and int(turns[1]) in [3,4,5]

static func shadow_view_needed(x: float, solved: bool) -> bool:
	# Foreground decor at 49.4m and 50.4m must not cover the riddle while solving.
	return not solved and x >= 4600.0 and x <= 5800.0

static func shadow_hint(turns: Array, cart: float, target: float, aligned: bool) -> String:
	if not shadow_turns_match(turns):
		if turns.size() == 2 and int(turns[0]) in [7,0,1]:
			return "Shadows: turn the right statue toward the left."
		if turns.size() == 2 and int(turns[1]) in [3,4,5]:
			return "Shadows: turn the left statue toward the right."
		return "Shadows: turn both statues toward each other."
	if aligned:
		return "Shadows: their hands have met."
	return "Shadows: move the lantern left." if cart > target else "Shadows: move the lantern right."

static func swipe_direction(index: int, authored: String) -> String:
	return authored if VECTOR.has(authored) else DIRECTIONS[posmod(index,DIRECTIONS.size())]

static func swipe_matches(direction: String, movement: Vector2, threshold := 65.0) -> bool:
	if not VECTOR.has(direction):
		return false
	var d: Vector2 = VECTOR[direction]
	return movement.dot(d) >= threshold and movement.dot(d) > absf(movement.dot(d.orthogonal()))*1.25
