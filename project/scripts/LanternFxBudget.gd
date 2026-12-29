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

## A visible connected additive light stroke, at most the existing mobile sample cap.
static func trail_style(samples: Array, colour: Color, age: float, weight: float) -> Dictionary:
	var points := PackedVector2Array()
	var glow := PackedColorArray()
	var core := PackedColorArray()
	var count := mini(samples.size(),trail_samples(true,false))
	var fade := 1.0-clampf(age,0.0,1.0)
	if count >= 2:
		for i in count:
			var k := float(i)/float(count-1)
			var p: Vector2 = samples[samples.size()-count+i]
			points.append(p)
			var alpha := smoothstep(0.0,1.0,k)*fade
			glow.append(Color(colour.r,colour.g,colour.b,.50*alpha))
			core.append(Color(lerpf(colour.r,1.0,.7),lerpf(colour.g,.97,.7),lerpf(colour.b,.92,.7),.95*alpha))
	var strength := 1.0+.12*clampf(weight,0.0,4.0)
	return {"points":points,"glow":glow,"core":core,"outer_width":26.0*strength,"inner_width":8.0*strength}
