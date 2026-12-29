class_name Goals extends RefCounted
## The one line in the corner: where to go and what to do, for somebody who has read nothing. About nine words, never stale:
## it is worked out from the story, the place and where she stands, every time it is asked for.
## In front of a puzzle it names the task, never the answer: the slow help of the puzzle itself (Pz.want) may say more, and then it goes first.
static func now() -> String:
	var w: World = G.main.world if G.main and is_instance_valid(G.main.world) else null
	var q := G.qstep("main")
	var p: Vector2 = World.CP.get(G.d.cp,World.CP.start)
	if w and w.pl and is_instance_valid(w.pl):
		p = w.pl.position
	var z := w.zone if w and w.zone != "" else at(p.x)
	# The zone boundary is at x8640, before the cliff face. A player
	# standing on the lower chapel road is not yet on the lake road.
	if OS.has_feature("mobile") and z == "lake" and p.x < 8800.0 and p.y > -430.0:
		z = "chapel"
	if G.flag("last"):
		return "Get past the Keeper. Élodie is above you."
	if z == "attic" or (w == null and q <= 0 and not G.flag("attic") and G.d.shards.is_empty() and not G.flag("oil_ask")):
		return "Climb out of the window." if G.flag("lan") else "Take the lantern from the desk."
	if w and w.fight != null:
		return "Stay alive. The thorns open when they are gone."
	if z == "mill":
		return "Go right, over the old boards. Slowly."
	if z == "under":
		return "Cross the hanging stones, to the other side." if not G.has("book") else "Go right, and climb out."
	if G.flag("spirit_in") and not G.flag("white"):
		var n := 0
		for i in 3:
			n += int(G.flag("voice%d" % i))
		return "Find her voice in the dark: %d of 3." % n if n < 3 else "Go right. The door will open now."
	if G.flag("white") and not G.flag("keep_done"):
		return keep()
	if G.flag("white") and not G.flag("castle_done"):
		if z == "roof":
			if G.flag("see_light"):
				return "Leave by the door at the end."
			if OS.has_feature("mobile") and not G.flag("tower_lamp"):
				return "Stand on the marked side of the lamp. Use Moon Flare." if p.x > Flame.R+Flame.LAMP-420.0 else "Go right. Recover light behind the stones."
			return "Light the big lamp at the end of the roof." if not G.flag("tower_lamp") and w and w.inters.any(func(i): return i.id == "towerlamp") else "Go right, along the roof."
		return "Light all four candles at the same time." if not G.flag("candles") else "Go right, and climb the tower."
	if G.has("feather") and not G.flag("spirit_in"):
		return "Follow the silver feather into the dark."
	if q >= 13:
		return "Walk right, over the ice, to her light."
	if q == 12:
		return "Wait until the Keeper opens. Then strike."
	if G.flag("castle_done") or q >= 10:
		if G.flag("chased"):
			return "Keep going right, over the ice."
		if w and w.keeper and is_instance_valid(w.keeper) and w.keeper.mode == "chase":
			return "Run."
		if OS.has_feature("mobile") and G.flag("castle_done") and G.has("feather") and p.x >= 8180.0 and p.x <= 8800.0 and p.y > -430.0:
			return "Go right. Tap Climb at the rock face."
		if z == "lake":
			return "Walk right, out on the ice, to her light."
		return "Go right. Climb the cliff: jump, and jump again."
	match z:
		"crypt":
			return crypt(p)
		"cistern":
			return cistern(w,p)
		"wood":
			if p.x > 4650.0 and p.x < 5960.0 and not (G.flag("flower0") and G.flag("flower1")):
				return "Wake the big flowers with the Moon Flare."
			return "Go right. Speak to the woman by the tent." if not G.flag("met_corbeau") and p.x < 6640.0 else "Go right, to the chapel."
		"chapel":
			if G.flag("bells"):
				return "Collect the silver feather from the stone table in the chapel."
			if G.has("salt"):
				var n := 0
				for i in 3:
					n += int(G.flag("salt%d" % i))
				return "Lay salt on the open graves: %d of 3." % n
			return "Listen to our song. Ring it on the bells."
	if q >= 8:
		return "Go right, through the wood, to the chapel." if z == "village" else "Go back out to the street."
	if q == 7:
		return cistern(w,p)
	return village(z,p)
static func at(x: float) -> String:
	for k in World.ZN:
		if x >= World.ZN[k].x[0] and x < World.ZN[k].x[1]:
			return k
	return "village"
static func to(x: float, p: Vector2) -> String:
	return "Go right" if x > p.x else "Go left"
# ------------------------------------------------------------------ the street, the house, the inn
static func village(z: String, p: Vector2) -> String:
	var up := p.y < -300.0
	if not G.has("key"):
		if z != "village":
			return "Go back out to the street."
		if not G.flag("oil_ask"):
			return to(2010.0,p)+". Speak to the man in the tall hat."
		if G.has("oil") or G.flag("oil_done"):
			return to(2010.0,p)+". Bring Monsieur Vautrin the oil."
		if G.flag("straw"):
			return "Speak to Bastien again."
		return "Hit the straw man, the way Bastien says." if G.flag("straw_on") else to(2560.0,p)+", past the well. Ask Bastien for oil."
	if z == "inn" and (Story.seen(3) or not G.flag("letter_done")):
		return "Go back out to the street."
	if z == "village" and not (G.flag("letter_done") and Story.seen(1) and Story.seen(2) and not Story.seen(3)):
		# everything that is still to do is at home
		if not G.flag("home_in"):
			return to(905.0,p)+". Unlock the tall house. It is yours."
		return "Go home, and "+("kneel at the fire." if not G.flag("flare") else ("read the page on Élodie's desk." if not G.flag("letter_done") else ("look at Élodie's paintings." if Story.paintings() < 3 else "turn the moons on the cellar door.")))
	if not G.flag("flare"):
		return "Go down, and kneel at the fire." if up else to(28040.0,p)+". Kneel at the fire."
	if not G.flag("letter_done"):
		return "Read the torn page on the desk." if up else "Go upstairs. Read the page on the desk."
	if G.flag("hide_on") and not G.flag("hide_done"):
		return "Somebody is hiding. Follow the humming."
	if z == "house":
		if not Story.seen(2) and (up or Story.seen(1)):
			return "Look at Élodie's painting, by the window." if up else "Go upstairs. Look at Élodie's painting."
		if not Story.seen(1):
			return "Look at the painting beside the fire." if not up else "Go down. Look at the painting by the fire."
		if not Story.seen(3):
			return "The last painting is at the inn. Go outside."
		return "Turn the moons on the cellar door." if not up else "Go down. Turn the moons on the cellar door."
	if z == "inn":
		return "Look at Élodie's painting." if up else "Go upstairs. Look at Élodie's painting."
	return to(2765.0,p)+", past the well, into the inn."
# ------------------------------------------------------------------ below
static func crypt(p: Vector2) -> String:
	if not G.flag("plate"):
		return "Open the gate. The stone in the floor wants weight."
	if not G.flag("beam"):
		return "Go right. Follow the crying." if p.x < 22300.0 else "Follow the light. The mirrors can turn."
	return "Take the silver moth from the stone table." if not G.has("brooch") else "Go down, behind the stone table."
static func cistern(w: World, p: Vector2) -> String:
	if w and w.cist and w.cist.rising:
		return "Climb, faster than the water."
	if not G.flag("cist_gate"):
		return "Go right. Cross the thorns with the Moth Step." if p.x < 35700.0 else "Open the gate. It has two brass wheels."
	return "Go right, to the foot of the shaft." if p.x < 38900.0 else "Climb to the top of the shaft."
# ------------------------------------------------------------------ the Stair of Nine Nights: what is missing, not where it is
static func keep() -> String:
	if not G.flag("kgate"):
		if not G.flag("kclock"):
			return "Go up the stairs. Turn the hands of the clock."
		if not G.flag("kwater") and not G.flag("kseed"):
			return "The seed is dry. Find water, on another night."
		if not G.flag("kseed"):
			return "Water the seed, on the first night."
		if not G.flag("kcrank"):
			return "Let it grow. Then climb to the high shelf."
		return "Turn the winch, before it was rusted."
	if not G.flag("kshadow"):
		return "Two stone girls and one lamp. Bring them together."
	return "Go right, and open the last door."
