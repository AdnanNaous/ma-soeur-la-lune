class_name MusicBlend extends RefCounted
## Equal-power amplitude fade (not linear dB). Prevents the audible hole
## when crossing from one area score to the next.
const FLOOR := 0.001
const REST := 7.0
static func gain(from: float, to: float, progress: float) -> float:
	var u := clampf(progress,0.0,1.0)
	return sqrt(lerpf(maxf(0.0,from)*maxf(0.0,from),maxf(0.0,to)*maxf(0.0,to),u))
static func db(from: float, to: float, progress: float) -> float:
	return linear_to_db(maxf(FLOOR,gain(from,to,progress)))
## Never select a channel still playing the requested track if a quiet
## alternative exists. The other track can fade while this one resumes.
static func slot(names: Array, active: Array, gains: Array, track: String) -> int:
	for j in names.size():
		if active[j] and names[j] == track:
			return j
	for j in active.size():
		if not active[j]:
			return j
	return 0 if float(gains[0]) <= float(gains[1]) else 1
static func rests(track: String) -> bool:
	return track in ["village","wood","chapel","crypt"]
