class_name Q extends RefCounted
## The six picture levels. One table says what each level does; everything that costs the phone something asks here.
##   Q.v("rays")  the value for the level that is on now      Q.n()  the level itself, 0..5
## In a shader: `#if LQ >= 3` (0..5, see dress()), or the global uniform `lq` with the same number.
const NAMES := ["Potato","Low","Medium","High","Ultra","Extreme"]
const SAY := ["For old phones, and for long evenings","For small phones","For most phones","For strong phones","For the newest phones","Everything there is. Very strong phones and computers"]
const FPS := [30,60,120]
const T := {
	#              Battery Low    Medium High   Ultra  Extreme
	"lines":      [500.0,  660.0, 840.0, 1080.0,1440.0,1800.0],   # the world is drawn with at most this many lines
	"over":       [1.0,    1.0,   1.0,   1.0,   1.0,   1.25],     # and at most this many pixels for one pixel of the screen
	"lens":       [640.0,  820.0, 1080.0,9999.0,9999.0,9999.0],   # the lens (bend, bloom, grain, colour) is worked out on at most this many lines, then laid on the screen
	"lights":     [5,      8,     12,    18,    32,    64],       # 2D lamps burning at the same time, the nearest first
	"parts":      [.30,    .50,   .75,   1.0,   1.25,  1.6],      # leaves, snow, dust, sparks, blood
	"title_fog":  [0,      1,     2,     3,     3,     3],       # only extra decorative title-film overlays
	"fog":        [.34,    .50,   .75,   1.0,   1.0,   1.0],      # share of the fog sheets
	"mist":       [.50,    .50,   1.0,   1.0,   1.0,   1.0],      # share of the ground mist
	"shaft":      [.40,    .60,   1.0,   1.0,   1.0,   1.0],      # share of the light shafts
	"front":      [1.30,   1.50,  9.0,   9.0,   9.0,   9.0],      # planes nearer to the lens than this are left out
	"far":        [.60,    .75,   1.0,   1.0,   1.0,   1.0],      # share of the trees in the far planes
	"grass":      [.50,    .70,   1.0,   1.0,   1.0,   1.0],      # share of the blades (when the world is built)
	"casts":      [0,      1,     2,     2,     2,     2],        # 0 a dark spot under the feet, 1 thrown on the ground, 2 also on the walls of rooms
	"glow":       [1,      1,     2,     2,     2,     2],        # bloom: 1 the narrow one, 2 the wide one too
	"glow_h":     [180.0,  216.0, 270.0, 270.0, 300.0, 360.0],    # lines of the picture the glow is worked out on
	"rays":       [0,      0,     1,     1,     1,     1],        # moonlight that fans out from the disc
	"rings":      [2,      3,     4,     6,     6,     6],        # rings on the water of the picture at one time (Water.gd)
	"mblur":      [0.0,    0.0,   .55,   .80,   1.0,   1.15],     # how long the shutter stays open when the camera moves
	"k3":         [.55,    .70,   .85,   1.0,   1.0,   1.0],      # the 3D castle: its picture against the picture of the world
	"k3f":        [.45,    .50,   .60,   .80,   1.0,   1.0],      # the pillars in front of the lens
	"k3aa":       [0,      0,     1,     1,     2,     2],        # MSAA of the castle and the rooms: off, 2, 4
	"k3sh":       [0,      0,     2048,  2048,  4096,  4096],     # the picture of the shadows her lantern throws in them; 0: none
	"k3l":        [.0,     .34,   1.0,   1.0,   1.0,   1.0],      # share of its small lights (candles, windows)
	"texd":       [1,      1,     0,     0,     0,     0],        # colour pictures: how many times halved
	"texn":       [2,      2,     1,     0,     0,     0],        # relief pictures: how many times halved
	"mem":        [130,    210,   380,   620,   900,   1500]}     # megabytes of pictures kept at the same time
static var ease := 0                 # levels lower than the setting, for a tired phone (Cool.gd). Never saved
static func n() -> int:
	return maxi(0,set_n()-ease)
static func set_n() -> int:
	return clampi(int(G.cfg.quality),0,5)
static func v(k: String):
	var tier := n()
	return DesktopQuality.render_value(k,tier,T[k][tier],OS.has_feature("windows") and not OS.has_feature("mobile"))
## a list thinned out evenly: is number i one of the share that stays?
static func keep(i: int, k: String) -> bool:
	var s := float(v(k))
	return s >= 1.0 or int((i+1)*s) > int(i*s)
# ------------------------------------------------------------------ shaders: the level is compiled in, so what is off costs nothing
static func dress(s: Shader) -> void:
	if not s.has_meta("src"):
		s.set_meta("src",s.code)
	var src: String = s.get_meta("src")
	if not "LQ" in src and not "air.gdshaderinc" in src:
		return
	var i := src.find(";")
	var c := src.substr(0,i+1)+"\n#define LQ %d\n" % n()+src.substr(i+1)
	if s.code != c:
		s.code = c
# ------------------------------------------------------------------ settings of older versions
static func migrate(c: Dictionary, cfg: Dictionary) -> void:
	var cv := int(c.get("cv",1)) if G.num(c.get("cv",1)) else 1
	if cv >= 3:
		return
	var yes := func(k: String) -> bool: return c[k] if c.get(k) is bool else true      # a damaged file may hold anything
	var old := int(c.quality) if G.num(c.get("quality")) else 3
	# 1: the game lowered the picture by itself and saved that. 2: four levels, Low Medium High Best
	cfg.quality = 4 if cv < 2 and yes.call("auto") else [1,2,3,4][clampi(old,0,3)]
	cfg.fps = 120 if yes.call("hz") else 60
	cfg.auto = false
	cfg.cv = 3
## the first evening: a level that should hold on this machine. From then on only the hand of the player changes it.
## The game never begins on Extreme: that is a wish, not a guess
static func guess() -> int:
	if not OS.has_feature("mobile"):
		return DesktopQuality.tier(RenderingServer.get_video_adapter_name(),float(OS.get_memory_info().get("physical",0))/1073741824.0)
	var suggested := rate(RenderingServer.get_video_adapter_name(),float(OS.get_memory_info().get("physical",0))/1073741824.0)
	# The Android 10 path is deliberately conservative. User can raise quality.
	return initial_tier(suggested,OS.get_version(),OS.has_feature("android"))
static func initial_tier(suggested: int, version: String, android: bool) -> int:
	var sdk := version.get_slice(".",0)
	return 0 if android and sdk.is_valid_int() and int(sdk) <= 29 else suggested
const ADRENO := [[830,4],[825,4],[820,3],[800,2],[740,4],[720,3],[710,2],[700,0],[650,3],[640,2],[630,2],[618,1],[610,0],[540,1],[0,0]]      # 750: Snapdragon 8 Gen 3, 830 and 840: 8 Elite
const MALI := [[715,4],[710,3],[620,3],[610,2],[310,0],[77,3],[76,2],[71,1],[68,1],[57,1],[0,0]]
static func rate(chip: String, ram := 0.0) -> int:
	var g := chip.to_lower()
	# Match the GPU family before its model: vendor/driver version numbers are not GPU models.
	var r := RegEx.create_from_string("(?:adreno|xclipse|immortalis[- ]?g|mali[- ]?g)\\D*(\\d+)").search(g)
	var num := int(r.get_string(1)) if r else 0
	var l := 1                    # undetected/unknown adapters start conservatively
	var L: Array = ADRENO if "adreno" in g else (MALI if "mali-g" in g or "mali g" in g or "immortalis" in g else [])
	for q in L:
		if num >= q[0]:
			l = q[1]
			break
	if "xclipse" in g:            # Samsung
		l = 4 if num >= 940 else (3 if num >= 920 else 1) # Xclipse 530 (A55) starts Low
	elif "powervr" in g:
		l = 3 if "d-series" in g or "dxt" in g else 0
	elif L.is_empty() and "mali" in g:
		l = 0
	if ram > 0.0:                 # a strong chip with little memory cannot keep the pictures
		l = mini(l,0 if ram < 2.6 else (1 if ram < 3.8 else (2 if ram < 5.6 else (3 if ram < 7.2 else 4))))
	return l
# ------------------------------------------------------------------ how many pictures a second
static func pace(want: int) -> void:
	## the setting is a promise about the most, never the least. When the screen itself runs at that speed the screen sets the beat
	var hz := DisplayServer.screen_get_refresh_rate()
	Engine.max_fps = 0 if hz > 1.0 and absf(hz-want) < 3.0 else want
static func surface_frame_rate_supported(version: String) -> bool:
	## Godot reports Android SDK level (not marketing version), followed by build.
	var sdk := version.get_slice(".",0)
	return sdk.is_valid_int() and int(sdk) >= 30
static func screen(want: int) -> void:
	## ask the phone for a screen that is fast enough (Android 11 and later). Every step may be missing on some phone, and then nothing happens
	if not OS.has_feature("android") or not surface_frame_rate_supported(OS.get_version()) or not Engine.has_singleton("AndroidRuntime"):
		return
	var a = Engine.get_singleton("AndroidRuntime").getActivity()
	if a == null:
		return
	var L := [a.getWindow().getDecorView()]
	var c := 0
	while not L.is_empty() and c < 60:
		c += 1
		var x = L.pop_front()
		if x == null:
			continue
		if x.has_java_method("getHolder"):
			var s = x.getHolder().getSurface()
			if s != null and s.has_java_method("setFrameRate"):
				s.setFrameRate(float(want),0)
			return
		if x.has_java_method("getChildCount"):
			for i in x.getChildCount():
				L.append(x.getChildAt(i))
