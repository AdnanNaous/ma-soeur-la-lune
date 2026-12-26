class_name Traces extends Node2D
## Small things nobody has to look at. Each one is true, none of them explains itself, and looking gives a little warmth back.
var w: World
# id, where, reach, the word over it, a memory it wakes (optional)
const AT := [
	["t_wall",Vector2(-170,0),84,"Look",""],
	["t_coat",Vector2(2686,0),56,"Look",""],
	["t_guest",Vector2(31300,-470),70,"Read",""],
	["t_drawers",Vector2(21130,0),70,"Look",""],
	["t_well",Vector2(36800,0),66,"Look",""],
	["t_marks",Vector2(6060,0),62,"Look","n_marks"],
	["t_ribbon",Vector2(47800,0),80,"Look","n_ribbon"],
	["t_table",Vector2(52470,0),84,"Look",""],
	["t_candles",Vector2(10060,-480),80,"Look",""]]
static func text(id: String) -> Array:
	match id:
		"t_wall":
			return [["s","Carts, a door, a church bench. The village built this wall in one night."],["m","The nails point this way.","fear"]]
		"t_coat":
			return [["s","Somebody has buttoned a coat around the straw man, all the way up, so that he will not be cold."],["m","That is Bastien's coat.","fear"]]
		"t_guest":
			return [["s","The guest book. The same name, eight nights in a row: É. Aubert. One bed."],["m","Why would she sleep here? We live across the street.","fear"]]
		"t_drawers":
			return [["s","Names in the wall. AUBERT: one drawer is closed. Two are still open."],["m","Mother is in the first one.","sad"]]
		"t_well":
			return [["s","A well, under the well. Far up there is a round piece of the street, and a red moon in it."],["m","Somebody in a tall hat looks down. He does not see me.","fear"]]
		"t_marks":
			return [["s","Lines cut into the bark, one every winter. An É and an M, side by side. The É has a new one. The M does not."],["m","She did not call me for it.","sad"]]
		"t_ribbon":
			return [["s","A blue ribbon, tied from pillar to pillar, so as not to get lost. It ends here."],["m","She came in here. Alone. In the dark.","sad"]]
		"t_table":
			return [["s","The table is laid for three. One chair is turned to the wall. One chair is wet."],["m","That is how we sat.","sad"]]
		"t_candles":
			return [["s","Candle ends, in a row on the pier. Nine of them. The last one is still soft."],["m","She was here tonight.","fear"]]
	return [["s","…"]]
func build() -> void:
	for q in AT:
		var z: Array = q
		var p: Vector2 = z[1]
		if p.x < 17000.0 and p.y > -400.0:
			p.y = w.gy(p.x)
		w.inter(z[0],p,z[2],z[3],func(): await look(z[0],z[4]),func(): return open(z[0]))
	# the guest book lies on the cabinet
	var b := Sprite2D.new()
	b.texture = w.ctex("pr_book_open")
	b.scale = Vector2.ONE*.15
	b.position = Vector2(31345,-470-212)
	b.z_index = -9
	b.material = FX.mat("lit",{"gain":1.2,"cel":1.0})
	w.add_child(b)
	Set3.ALL.inn.pin(b,-3.2)
	# three drawers in the wall of the crypt, under one name (source/art/drawers.py)
	var d := Sprite2D.new()
	d.texture = w.ctex("pr_drawers")
	d.scale = Vector2.ONE*.31
	d.position = Vector2(21130,-176)
	d.z_index = -9
	d.material = FX.mat("lit",{"gain":1.15})
	w.add_child(d)
	# the ribbon in the Dark: only a flare shows how far it goes
	for q in [[Vector2(47560,-118),Vector2(47735,-126)],[Vector2(47735,-126),Vector2(47900,-110)]]:
		var l := Line2D.new()
		for i in 13:
			var u := i/12.0
			l.add_point((q[0] as Vector2).lerp(q[1],u)+Vector2(0,sin(u*PI)*22.0))
		l.width = 7.0
		l.default_color = Color(.20,.38,.86)
		l.z_index = -7
		l.material = FX.mat("lit",{"use_nrm":0.0,"gain":1.7})
		w.add_child(l)
	var k := Marks.new()
	k.w = self.w
	w.add_child(k)
	w.prop("table_set",52470,-2,1.0,-8,false,0.0,1.5)
func open(id: String) -> bool:
	return id != "t_coat" or G.flag("wood_in")
func look(id: String, memory: String) -> void:
	await w.read_note(id)
	if not Story.once(id):
		return
	if int(G.d.hp) < G.max_hp():
		G.d.hp = int(G.d.hp)+1
		G.changed.emit()
	if memory != "":
		G.shard(memory)
	G.save()
class Marks extends Node2D:
	## what is cut, scratched or burnt down, too small to be a picture of its own
	var w: World
	func _ready() -> void:
		z_index = -8
		light_mask = 0
	func _process(_d: float) -> void:
		if w.zone in ["wood","crypt","lake"]:
			queue_redraw()
	func _draw() -> void:
		var y := w.gy(6060)
		var c := Color(.46,.52,.66,.55)
		if w.zone == "wood":
			for i in 7:   # two children, one tree, seven winters
				var h := y-62.0-i*13.0
				draw_line(Vector2(6044,h),Vector2(6058,h-1),c,2.0,true)
				if i < 6:
					draw_line(Vector2(6066,h-17),Vector2(6080,h-18),c,2.0,true)
		elif w.zone == "crypt":
			for i in 2:       # the open ones breathe, very slowly, and not together
				var u := .5+.5*sin(FX.t*(.52+.09*i)+i*2.0)
				var o := Vector2(21130.0+i*93.0,-158.0)
				UI.dot(self,o+Vector2(0,6.0+10.0*u),30.0+16.0*u,Color(.42,.56,.86,.10*(1.0-u*.6)),15.0+8.0*u)
		elif w.zone == "lake":
			for i in 9:
				var x := 10000.0+i*15.0
				var h := 5.0+(i*7)%6
				draw_line(Vector2(x+3,-486),Vector2(x+3+sin(i*2.3)*.8,-486-h),Color(.56,.55,.55,.9),5.2,true)
				UI.dot(self,Vector2(x+3,-486-h),4.4,Color(.86,.84,.80,.8),2.2)
				UI.dot(self,Vector2(x+3,-485),8.0,Color(.60,.60,.62,.6),2.4)
				if i == 8:
					UI.dot(self,Vector2(x+3,-494-h),20.0+2.0*sin(FX.t*7.0),Color(1,.66,.34,.55))
					UI.dot(self,Vector2(x+3,-493-h),4.0,Color(1,.88,.66,.95))
