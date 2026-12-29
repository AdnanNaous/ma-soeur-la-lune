class_name DesktopQuality extends RefCounted
## First-run suggestion only. Compatibility renderer remains selected on
## all hardware, every preset remains manually available, no FPS promise.
static func tier(adapter: String, ram_gib: float) -> int:
	var a := adapter.to_lower()
	var q := 1 # Unrecognized adapters start Low, never Extreme.
	if a.is_empty() or "llvmpipe" in a or "softpipe" in a or "swiftshader" in a or "basic render" in a or "gdi generic" in a or "software rasterizer" in a or "dummy" in a:
		q = 0
	elif "intel" in a:
		if "arc" in a and RegEx.create_from_string("arc[^a-z0-9]*[ab]\\d{3}").search(a):
			q = 3
		elif "iris xe" in a or "arc graphics" in a:
			q = 2
		elif "iris" in a or "uhd" in a:
			q = 1
		elif "hd graphics" in a or "intel(r) hd" in a:
			q = 0 if "2000" in a or "3000" in a else 1
	elif "geforce" in a or "nvidia" in a:
		var r := RegEx.create_from_string("(rtx|gtx|gt)[ -]*(\\d{3,4})").search(a)
		if r:
			var family := r.get_string(1)
			var model := int(r.get_string(2))
			if family == "rtx":
				q = 3 if model in [2050,2060,3050,4050,5050] else 4
			elif family == "gtx":
				q = 3 if model >= 1060 and model not in [1050,1630] else 2
			else:
				q = 1
	elif "radeon" in a or "amd" in a:
		var rx := RegEx.create_from_string("rx[ -]*(\\d{3,4})").search(a)
		if rx:
			q = 4 if int(rx.get_string(1)) >= 5000 else 3
		elif "780m" in a or "680m" in a or "880m" in a or "890m" in a or "vega" in a:
			q = 2
		elif "radeon graphics" in a or "radeon(tm) graphics" in a or "radeon r" in a:
			q = 1
	# System RAM is not VRAM; only cap the conservative initial preset.
	var cap := 1 if not is_finite(ram_gib) or ram_gib <= 0.0 else (0 if ram_gib < 4.5 else (1 if ram_gib < 6.5 else (2 if ram_gib < 10.0 else (3 if ram_gib < 14.0 else 4))))
	return mini(q,cap)

static func fps_for(initial_tier: int) -> int:
	return 30 if initial_tier <= 1 else 60

## Optional Windows-only quality ceiling. The existing detection still selects
## High for RTX 3050 class laptops and never selects Extreme automatically.
## The mobile tables, logic, shader quality defines and assets are unchanged.
static func render_value(key: String, tier: int, fallback: Variant, windows: bool) -> Variant:
	if not windows or tier < 3:
		return fallback
	var i := clampi(tier,3,5)-3
	match key:
		"lines": return [1440.0,2160.0,2880.0][i]
		"glow_h": return [320.0,420.0,480.0][i]
		"k3aa": return [1,2,3][i] # 2x / 4x / optional 8x MSAA in 3D rooms
		_: return fallback

## Cap optional supersampling on wide displays before allocating the world
## viewport. A normal 4K 16:9 screen can use native 2160 or 2700 Extreme;
## extreme ultrawide is bounded by width. No mobile call should use this.
static func bound_world_scale(requested: float, logical: Vector2) -> float:
	if not is_finite(requested) or requested <= 0.0 or logical.x <= 0.0 or logical.y <= 0.0:
		return requested
	return minf(requested,minf(7680.0/logical.x,4320.0/logical.y))
