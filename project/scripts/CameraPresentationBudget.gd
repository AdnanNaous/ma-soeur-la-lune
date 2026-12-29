class_name CameraPresentationBudget extends RefCounted
## Presentation only. This never changes collision, timers, actor activity,
## world state, or streaming residency. Visible essential puzzle lights are
## protected; decorative lights use a deterministic current-camera budget.
static func intersects(center: Vector2, half_view: Vector2, position: Vector2, radius: Vector2, margin := 80.0) -> bool:
	var d := (position-center).abs()
	return d.x <= half_view.x+radius.x+margin and d.y <= half_view.y+radius.y+margin

static func select_lights(candidates: Array, center: Vector2, half_view: Vector2, decorative_cap: int) -> Dictionary:
	var selected := {}
	var ranked: Array = []
	for c in candidates:
		if float(c.energy) <= 0.0:
			continue
		var r := maxf(0.0,float(c.radius))
		if not intersects(center,half_view,c.position,Vector2.ONE*r):
			continue
		if c.get("essential",false):
			selected[c.id] = true
		else:
			ranked.append({"id":c.id,"distance":center.distance_squared_to(c.position)})
	ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return int(a.id) < int(b.id) if a.distance == b.distance else a.distance < b.distance)
	for i in mini(maxi(0,decorative_cap),ranked.size()):
		selected[ranked[i].id] = true
	return selected

static func foreground_visible(center_x: float, half_width: float, sprite_center: float, sprite_half_width: float) -> bool:
	# Conservative margin for camera shake, tilt, parallax and art edges.
	return absf(sprite_center-center_x) <= half_width+maxf(0.0,sprite_half_width)+180.0
