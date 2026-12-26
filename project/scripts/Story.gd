class_name Story extends RefCounted
## Everything that is said. [speaker, text, expression?] ; {"c":[[text, label],...]} ; {"l":label} ; {"go":label} ; {"do":Callable}
## Voices: Vautrin counts and closes doors. Bastien talks too fast because nobody stays. Corbeau knows, and is tired of it. Margaux is the elder: when she is afraid she gets angry.
## Every talk ends with the next step, and says it again when asked again (v_next, b_next, c_next).
const N := {"m":"Margaux","v":"Monsieur Vautrin","b":"Bastien","c":"Madame Corbeau","e":"Élodie","k":"The Keeper","?":"","s":""}
# ------------------------------------------------------------------ what she remembers
## one line for each small light, tied to the place where it was lying. The order is the order of the road, so nothing is remembered too early
const MEM := {
	"s2":"Élodie was born in the winter. I was three. I thought the snow had brought her.",
	"s1":"From the roofs you can see the lake. Mother said: look at it, but do not go.",
	"lamp_village":"Bastien let her light this lamp once. She was proud for a year.",
	"m1":"She was afraid of the dark. I told her the moon was our sister, and that it was watching.",
	"unseen3":"The old people pulled down their hats when the moon was full. We laughed at them.",
	"m2":"I found her letter by the fire. Paris, in the spring. Alone. I tore it up.",
	"hide":"She always hid where I could find her. I never told her that I knew.",
	"s11":"She painted moons on all the walls. I painted over them. She painted them again.",
	"siege_street":"I sewed her blue ribbon. I made it too long. She never told me.",
	"s12":"Mother sang here on Sundays. She left us the house, the music box and one lantern.",
	"s_sheet":"When she had bad dreams I lay down behind her. She said my feet were like ice.",
	"lamp_crypt":"That night I did not light the lamp. She sat down beside me in the dark anyway.",
	"siege_ossuary":"The lake froze early that winter. Nobody asked how deep.",
	"s6":"She asked me what is under the lake. I said: the same street, upside down.",
	"s7":"I told her nobody ever comes back from Paris. I wanted it to be true.",
	"under1":"The old people knew a road under the road. When we asked, they stopped talking.",
	"siege_under":"They wrote down everybody the lake took. They never wrote down what they were like.",
	"m3b":"The moth was Mother's. She was buried with it.",
	"s3":"We picked these flowers for Mother. They only open when somebody brings a light.",
	"lamp_wood":"We ran home through here once, with one coat over both of us.",
	"n_marks":"When we measured, I stood with my knees bent. I wanted her to catch up.",
	"siege_clearing":"I said a thing I cannot take back. I said it at the lake.",
	"lamps_a":"Bastien gave us burnt matches to draw with. Élodie drew moons. I drew doors.",
	"lamps_b":"The lamp by the chapel was out that night. It was only the wind. He never believed it.",
	"lamp_chapel":"You can see this lamp from the middle of the lake. When it is lit.",
	"s8":"In summer we lay up here and counted the bells. She always fell asleep at five.",
	"siege_graves":"There were flowers on the new grave. They were the ones I like.",
	"m3":"They ring nine when the lake has taken somebody. I counted. I did not ask who.",
	"n_ribbon":"She tied a ribbon to her bed, so that she could find it in the dark.",
	"keep1":"I remember running. I remember the sound the ice made.",
	"keep2":"I found her hand in the dark. I pushed.",
	"siege_keep":"The water was not cold. That is how I knew.",
	"siege_red":"I remember looking up. The moon was in the hole. It was still white.",
	"s10":"I fell for a long time. Then there was a window with a light in it.",
	"shore":"I came back for her. I think she was coming for me."}
## later the same pages say something else. Nobody tells her
const MEM2 := {
	"s2":"Élodie was born in the winter. I was three. One day she will be older than me.",
	"m1":"She was afraid of the dark. I told her there was nothing in it. I had not looked.",
	"unseen3":"The old people pull down their hats when I come past.",
	"hide":"She always hid where I could find her. Now she is the one who looks.",
	"s11":"She painted moons on all the walls. They were white. All of them were white.",
	"siege_street":"I sewed her blue ribbon. I made it too long. It was not long enough.",
	"lamp_wood":"It has not rained once since I woke up. My hair is still wet.",
	"s_sheet":"When she has bad dreams I lie down behind her. She says my name. She does not turn around.",
	"siege_ossuary":"The lake froze early that winter. Not all of it."}
static func mem(i: int) -> String:
	var id := String(G.d.shards[i]) if i >= 0 and i < G.d.shards.size() else ""
	if G.has("feather") and MEM2.has(id):
		return MEM2[id]
	return MEM.get(id,"Somebody is calling a name. I nearly know it.")
static func times(k: String) -> int:
	var n := int(G.d.get("t_"+k,0))+1
	G.d["t_"+k] = n
	return n
static func once(k: String) -> bool:
	if G.flag(k):
		return false
	G.d.flags[k] = true
	return true
static func seen(n: int) -> bool:
	return G.flag("read_"+["stone_1","stone_4","stone_6"][n-1])
static func paintings() -> int:
	return int(seen(1))+int(seen(2))+int(seen(3))
# ------------------------------------------------------------------ the next step, in three voices
static func v_next() -> Array:
	if G.has("feather"):
		return ["v","Go to the lake. I cannot be the one to tell you."]
	if G.flag("bells"):
		return ["v","Go back to the chapel. The altar is open now."]
	if G.qstep("main") >= 6:
		return ["v","The chapel is behind the wood. The lake is behind the chapel."]
	if not G.flag("home_in"):
		return ["v","The tall house, back up the street. You have the key."]
	if not G.flag("letter_done"):
		return ["v","Go home. Warm the lantern at your fire. Her room is upstairs."]
	if not seen(3):
		return ["v","One of her paintings hangs at the inn, upstairs. Go past the well."]
	if paintings() < 3:
		return ["v","She painted the nights. The others hang in your house."]
	return ["v","You have seen all three. Then go home, and turn the cellar door."]
static func b_next() -> Array:
	if not G.has("key"):
		return ["b","Ask Monsieur Vautrin. He sees everybody. Up the street, the tall hat."]
	if not G.flag("home_in"):
		return ["b","Your house is up the street. The tall one. There was a light in your window."]
	if G.flag("letter_done") and not seen(3):
		return ["b","Her painting? At the inn. Right behind me, up the stairs."]
	return ["b","Go home, mademoiselle. Stay by the fire. That is what I would do."]
static func c_next() -> Array:
	if G.has("feather"):
		return ["c","Go to the lake. It closes before morning."]
	if G.flag("bells"):
		return ["c","The altar is open. Go and kneel."]
	if G.flag("salted") or not G.has("salt"):
		return ["c","Go to the bells. Listen first. Then ring your song."]
	return ["c","Three open graves, by the chapel. Salt first. Then the bells."]
# ------------------------------------------------------------------ Monsieur Vautrin
static func vautrin() -> Array:
	if G.flag("b_note") and once("v_b"):
		return [["v","There is a light on by the chapel. I can see it from here."],["m","Bastien lit it.","sad"],["v","He came for matches this evening. He thanked me. I thought: good, he is working again."],["s","He takes off his hat and holds it. There is nothing under it. You look away first."],v_next()]
	if G.has("feather"):
		if G.flag("white") and once("v_white"):
			return [["v","You are wearing the dress."],["m","Whose dress is it?","fear"],["v","There were four of us to carry the box. One would have been enough."],v_next()]
		return [["v","You rang the bells. They have not rung since the funeral."],["m","Whose funeral?","fear"],v_next()]
	if G.flag("bells") and once("v_bells"):
		return [["v","I heard the bells. We ring nine when the lake takes somebody."],["m","I rang six.",""],["v","Yes. I counted. That was worse."],v_next()]
	if G.flag("wood_in"):
		if once("v_wood"):
			return [["v","You went down through your cellar, and you came in through the gate."],["m","There is a street under this street.","fear"],["v","That was Saint-Lune, before. It had a red moon too."],v_next()]
		return [["v","I count everybody at night. There is always one too many now."],v_next()]
	if G.has("key"):
		if G.flag("home_in"):
			if once("v_home"):
				return [["v","You came out again. I had already counted you as home."],v_next()]
			return [["v","I count everybody at night. There is always one too many now."],v_next()]
		var n := times("v")
		if n <= 1:
			return [["v","If something in there talks with her voice, do not answer."],v_next()]
		if n == 2:
			return [["v","You carried her up those steps when she was small. You dropped her once."],["m","I never told anybody that.","fear"],v_next()]
		return [["v","The tall house. Back up the. The tall."],["s","The dark under his hat does not move when he speaks. It has not moved once."],["v","You have the key. You have the key. You have the key."]]
	if not G.flag("oil_done"):
		if G.has("oil"):
			G.set_flag("oil_done")
			G.d.items.erase("oil")
		elif G.flag("oil_ask"):
			return [["v","Still dark. Still a voice."],["v","Oil. Bastien has it. Further down the street, by the well."]]
		else:
			return [["v","Stop there. My lamp is out. I cannot see who you are."],["m","I am looking for my sister. Élodie Aubert.","sad"],["v","I know that voice. That is worse."],["v","I do not open doors for a voice. Bring me oil for the lamp, and let me look at you."],["m","Where is there oil?",""],["v","Bastien has it. Further down the street, by the well."],["v","He will want to show you something first. Let him. He is alone too much."],{"do":func(): G.set_flag("oil_ask"); G.quest("main",1); G.quest_changed.emit()}]
	G.quest("main",1)
	return [["s","The oil takes the flame. The light climbs up to his hat, and finds nothing under it but two small lamps."],["v","Now lift your lantern. Let me see your face."],{"c":[["Lift the lantern","up"],["Keep it down","dn"]]},
		{"l":"up"},["s","You lift it. He looks for a long time."],["v","There is still a light in you. Here. Take some of the oil back. It will burn longer."],["v","But keep it down when the moon opens its eye. It learns faces. It keeps the ones it knows."],{"do":func(): G.set_flag("v_up")},{"go":"z"},
		{"l":"dn"},["v","No? … Good. Somebody taught you well."],["v","The moon learns faces, and it keeps the ones it knows. We all put ours away the night it turned red."],["v","It will need longer to find yours."],{"do":func(): G.set_flag("v_down")},{"go":"z"},
		{"l":"z"},["m","And my sister?","sad"],["v","Nine nights ago I counted two girls going to the lake. I counted one coming back."],["m","That was me.","fear"],["v","It has not rained for nine nights."],["s","He is looking at the stones under your feet."],["v","She goes to the lake every night. She has a lantern, and she calls a name until her voice is gone."],["m","What name?","fear"],["v","… Take the key. It opens your house."],["v","The wood is barred. The only way to the lake goes down through your cellar."],["v","The tall house, back up the street. Warm yourself first. You look cold."],{"do":func(): G.give("key"); G.quest("main",2)}]
# ------------------------------------------------------------------ Bastien
static func bastien() -> Array:
	if G.flag("oil_ask") and not G.flag("oil_done") and not G.has("oil"):
		if not G.flag("straw"):
			if G.flag("straw_on"):
				return [["b","The straw man. There. Three taps, then a heavy one, then lift him."],{"do":func(): G.main.world.road.straw.start()}]
			return [["b","Oh! You are all wet. I am cold just looking at you."],["b","Oil? For Monsieur Vautrin? Yes. Yes, I have oil."],["b","But you walked here in the dark. When a lamp goes out, they come closer. You have to be ready."],["b","Hit my straw man. He does not mind. He is the only one who stays."],["b","Three taps. Then hold, and let go. Then lift him."],{"do":func(): G.set_flag("straw_on"); G.quest_changed.emit(); G.main.world.road.straw.start()}]
		return [["b","He felt that! Did you see? He felt that."],["b","And hit them when their eyes flash. Everybody forgets that."],["b","Here is the oil. It is warm. Keep it under your coat."],{"do":func(): G.give("oil"); G.quest_changed.emit()},
			["b","My own lamp will not catch, and I am so cold. … Can you stay a minute? Only until it burns?"],{"c":[["Stay a minute","s"],["I have to go","g"]]},
			{"l":"s"},["s","He strikes a match, and another. The wind comes from the lake. You put your hands around the flame."],{"do":func(): G.set_flag("b_stay"); G.main.world.light_lamp("village")},["b","There. … Look at that."],["b","Nobody has stood here with me for nine nights. Take the matches. Three left. For when yours goes out."],{"do":func(): G.d["matches"] = 3; G.give("matches")},{"go":"z"},
			{"l":"g"},["b","Yes. Yes, of course. Everybody has to be somewhere."],{"go":"z"},
			{"l":"z"},["b","Straight up the street, to Monsieur Vautrin. Quick, while it is warm."]]
	if G.has("oil"):
		return [["b","Up the street, to Monsieur Vautrin. Quick, while it is warm."]]
	if G.flag("letter_done") and once("b_told"):
		return [["b","Mademoiselle Margaux … did it hurt?"],["m","Did what hurt?","fear"],["b","Nothing. Nothing. I was late that night. The lamp by the chapel was out, and I was a little late."],["b","You can see it from the ice. If it is lit."],["m","Bastien. What did you see?","anger"],["b","I am going to light it. Tonight. I promise."],b_next()]
	if G.flag("b_stay") and once("b_lit"):
		return [["b","It is still burning! I look at it all the time."],["b","Three more went cold: one under the village, one in the wood, one by the chapel. If your lantern can burn, wake them up."],{"do":func(): G.quest("lamps",0)},b_next()]
	if G.qstep("lamps") < 0:
		return [["b","Oh! You are all wet. I am cold just looking at you."],["b","I light the lamps. Four of them went cold: this one, one under the village, one in the wood, one by the chapel."],["b","If your lantern can burn, wake them up. The dead are slower where there is light."],{"do":func(): G.quest("lamps",0)},b_next()]
	var n := times("b")
	if n == 1:
		return [["b","It is cold tonight. Is it always this cold?"],["b","If your lantern can burn, wake my lamps up. The dead are slower where there is light."],b_next()]
	if n == 2:
		return [["b","Oh! You are all wet."],["m","You said that before.",""],["b","You were wet before."],b_next()]
	return [["b","I light the lamps. Four of them went cold. This one. This one. This one. This one."],["m","Bastien?","fear"],["b","Oh! You are all wet."],b_next()]
# ------------------------------------------------------------------ Madame Corbeau
static func corbeau() -> Array:
	if not G.flag("met_corbeau"):
		G.set_flag("met_corbeau")
		var L := [["c","Sit, sit. No? The new ones never sit."],["m","The new what?","anger"],["c","Then stay off my carpet. You are dripping."],["c","I tell fortunes. Yours is short. Your sister is alive."],["m","Alive! Then where is she?","fear"],["c","One question, child. I am old, and it is late."],{"c":[["Where is Élodie?","up"],["Why am I so cold?","cold"]]},
			{"l":"up"},["c","Above you. When it is darkest, look up. There will be a light, and she will be holding it."],{"do":func(): G.set_flag("c_up")},{"go":"z"},
			{"l":"cold"},["c","Because nobody dried your hair."],["c","Give me your hand. A black thread, round the wrist. When you fall, hold on to it."],{"do":func(): G.give("thread")},{"go":"z"},
			{"l":"z"},["c","Now something for me. Three graves by the chapel are standing open. The bells will wake what is in them."],["c","Take this salt. One hand of it for each grave, before you play the bells."],["m","It burns my fingers.","fear"],["c","I know. Carry it in the bag. Salt first. Then the bells."],{"do":func(): G.give("salt"); G.quest("salt",0)}]
		if G.flag("b_note"):
			L += [["m","You covered somebody. Outside.","sad"],["c","It was cold. He would have said so himself."]]
			L.append(c_next())
			G.d.flags["c_b"] = true
		return L
	if int(G.d.crows) >= 3 and not G.flag("petal"):
		return [["c","All three. You bled for them. Good girl."],["c","Hold still. I am sewing them to your shadow."],{"do":func(): G.set_flag("petal"); G.d.hp = G.max_hp(); G.quest("crows",2); G.changed.emit()},["m","My shadow is heavy. It is heavier than me.","fear"],["c","Yes. That is your trouble."],c_next()]
	if G.flag("b_note") and once("c_b"):
		return [["c","He came by at dusk. He wanted me to read his hand. I said my eyes were tired."],["m","Were they?","anger"],["c","No."],c_next()]
	if G.has("feather"):
		if once("c_white"):
			return [["c","So. Now you know where you are."],["m","Say it.","anger"],["c","No. That is for her to say."],c_next()]
		return [["c","Nine nights, child. This is the ninth."],c_next()]
	if G.flag("bells"):
		return [["c","That is not how we ring for the dead. … It was better."],c_next()]
	if G.flag("salted") and once("c_salt"):
		return [["c","I heard them lie down. Thank you."],["c","You have until morning. A soul gets nine nights. This is the ninth."],["m","Whose soul?","fear"],c_next()]
	var n := times("c")
	if n == 1:
		return [["c","I lost three feathers: one over the roofs, one under the village, one above this road."],["c","Bring them, and I will sew you a stronger shadow."],{"do":func(): G.quest("crows",0)},c_next()]
	if n == 2:
		return [["c","Sit, sit. No? The new ones never sit."],["m","I was here a moment ago.","fear"],["c","Were you? Then who is sitting there?"],["s","The chair beside the fire is empty. The seat is wet."],c_next()]
	return [["c","Walk softly between the graves. The tall one has no eyes. Only ears."],c_next()]
# ------------------------------------------------------------------ everything else
static func get_(id: String) -> Array:
	match id:
		"vautrin":
			return vautrin()
		"bastien":
			return bastien()
		"corbeau":
			return corbeau()
		"wake":
			return [["m","My bed is wet.","fear"],["m","Élodie? … Élodie!","fear"],["s","The house does not answer. A lantern is burning on the desk."]]
		"attic_lan":
			return [["m","Her lantern. She never goes out without it.","sad"],["m","So why is it here?","fear"]]
		"attic_bed":
			return [["s","Lake water runs out of the sheets. There is ice in it."]]
		"attic_mirror":
			return [["s","The bed. The desk. The window."],["m","Where am I?","fear"]]
		"attic_door":
			return [["m","It will not open. Somebody nailed it shut.","anger"],["m","From the outside.","fear"],["m","The window, then.",""]]
		"attic_door2":
			return [["s","Something is standing on the other side. You can see its feet."]]
		"street":
			return [["m","The moon is still red. It is in the same place as last night.","fear"],["m","Somebody in this street knows where my sister is.","anger"]]
		"ribbon":
			return [["m","Her ribbon. It is still warm.","sad"],["m","No. My hands are cold.","fear"]]
		"well":
			return [["m","There is a red moon at the bottom.",""],["m","It should show me too. It does not.","fear"]]
		"gate_locked":
			return [["m","Barred from the other side.",""]]
		"home_locked":
			return [["m","Our front door. Locked. Monsieur Vautrin keeps the keys of empty houses.","sad"],["m","But this house is not empty.","anger"]]
		"home_in":
			return [["m","The door closed by itself.","fear"],["m","Nothing has moved. The clock. The table. Even the fire is burning.","sad"],["s","Nine nights, and nobody has put wood on it."]]
		"clock":
			return [["s","It stopped at nine. The hands are shaking."]]
		"hearth":
			return [["s","The flame in the lantern leans toward the fire. It knows this place."],["m","She was afraid of the dark. And I …","sad"]]
		"bed":
			return [["m","This is Élodie's bed. It is dry.","sad"],["m","Mine is the wet one.","fear"]]
		"desk":
			return [["s","A page, half burnt. Élodie wrote it. Somebody tore it to pieces."],["m","I know who tore it.","sad"]]
		"letter":
			return [["m","She was going away. She was afraid to tell me.","sad"],["m","I found the letter first. I remember what I said to her.","fear"]]
		"hide0":
			return [["s","The lamps go down, all of them, the way they did when somebody said: ready?"],["?","Count to nine, Margaux. No looking."],["m","We played this every winter.","sad"],["m","She is at the lake. She is not in this house.","fear"],["s","Somewhere in the house, somebody starts to hum."]]
		"hide1":
			return [["s","Her winter coat, on a hook. It is warm. It has been standing in here, breathing."],["m","Élodie?",""],["?","Colder."],["s","Small feet run down the stairs. There is nobody on the stairs."]]
		"hide2":
			return [["s","Behind the pendulum there is a gap as wide as a child. Wet fingers have held on to the wood."],["m","She was six. She does not fit in there any more.","fear"],["?","You are bad at this. Think. Where would you hide?"]]
		"hide3":
			return [["s","Dust. A blue button. And somebody lying on her back, very still, the way you do when you do not want to be found."],["s","She is wearing your scarf."],["?","Found you."],["m","No. I was looking for her.","fear"],["?","You were always the one who was hiding."]]
		"hide4":
			var L := [["s","The lamps come back. There is only dust under the bed, and a blue button."],["m","I counted to nine. Why did I count to nine?","fear"]]
			if paintings() < 3:
				L.append(["m","Three moons on the cellar door. She painted three: one up here, one by the fire, one at the inn.",""])
			return L
		"paint1":
			return painted([["s","Élodie painted this. A thin moon, bright on the right side. One scratch in the paint."]])
		"paint2":
			return painted([["s","A full moon. The paint looks wet. Two scratches."]])
		"paint3":
			return painted([["s","A half moon, bright on the left side. Three scratches. Somebody used their nails."],["m","There were two sisters in this picture. Now there is one.","fear"]])
		"mill":
			return [["s","This door was not here before. Three rings of moons, one inside the other."],["m","It does not want a key. It wants the right nights.",""],["s","Turn the rings with your finger. Each ring pulls the next one."],mill_next()]
		"mill2":
			return [mill_next()]
		"patrons":
			return [["m","Good evening …?",""],["s","Nobody lifts a glass. Nobody has for nine nights."],["s","Water drips on the table from the dark under every hat."]]
		"sheet":
			return [["m","Somebody is lying here.","fear"],["s","Your hand finds the edge of the sheet."]]
		"sheet3":
			return [["s","There is nobody under it. Only two hollows in the mattress, side by side. One of them is wet."],["m","We always slept like that.","sad"]]
		"sheet2":
			return [["m","I am not looking again.","fear"]]
		"crypt_in":
			return [["m","It smells of the lake down here.","fear"],["s","Far away, under the stone, a woman is crying."]]
		"cist_in":
			return [["m","Roofs. There are roofs down here.","fear"],["s","A whole street, under the street. Crooked houses. A well. A lamp that still burns."],["m","They built our village on top of this one.","sad"],["s","Two figures walk between the pillars. Their eyes are sewn shut."],["m","They are listening. Walk, Margaux. Do not run.","fear"]]
		"cist_gate":
			return [["s","Two brass wheels open this gate, one at each end of the street. They are going to be loud."]]
		"plate":
			return [["m","The stone goes down, then up again. It needs something heavy.",""]]
		"weeper":
			return [["?","Do not look away."],["?","Everybody looks away."]]
		"brooch":
			return [["s","A silver moth on the altar cloth. It opens its wings against your hand."],["m","I felt that. I have not felt anything for days.","sad"],["m","Mother had one like this.","fear"]]
		"wood_in":
			return [["m","The wood. I climbed for so long. Did I climb at all?","fear"],["m","The chapel is on the other side. Then the lake.",""]]
		"veil":
			return [["m","The light pushes me back. The bells want something first.",""],["s","A moon hangs over every bell. Play the music box from your bag, and listen."]]
		"statue":
			if G.has("feather"):
				return [["s","AUBERT. The first name is scratched out, but you know the letters now. There is an M."],["m","She did this. So that the moon cannot read it.","sad"]]
			return [["s","A new grave. AUBERT. Somebody scratched out the first name."],["m","An uncle. We had uncles.","fear"]]
		"cliff":
			return [["m","The lake is up there. I can hear the ice. I would have to weigh nothing at all.",""]]
		"bells":
			return [["m","Our song. Every bell knew it.","sad"],["m","Who taught them?","fear"],["s","In the chapel, the light goes out. The altar is free."]]
		"feather":
			return [["s","A silver feather on the altar. The candles have not burned down in nine nights."]]
		"chase":
			return [["k","THE DROWNED DO NOT GO BACK TO THE SHORE."]]
		"boss":
			return [["k","I KNOW YOUR FACE. THE OLD MAN HELD A LIGHT TO IT."] if G.flag("v_up") else ["k","YOU HIDE YOUR FACE. SO DID ALL OF THEM."],["k","I KEEP THE ICE CLOSED. I KEEP HER SAFE FROM YOU."],["m","What did you do to my sister?","anger"],["k","… TO HER?"]]
		"boss_after":
			return [["k","GO, THEN. LOOK DOWN."],["k","SHE COMES EVERY NIGHT. SHE BRINGS YOU A LIGHT."],{"do":func(): G.shard("shore")}]
		"cross":
			return [["s","A stone angel in the ice. It hides its face. Somebody has wound a red scarf round its neck."],["m","That is my scarf.","fear"],["s","MARGAUX AUBERT.  1877 – 1893."]]
		"spirit_in":
			return [["m","The candles went out.","fear"],["s","There is no wall. There is no chapel. Somewhere below you, there may be a floor."],["m","Élodie hated the dark. I always said there was nothing in it.","sad"],["?","There is."]]
		"sp_door":
			return [["s","The door is listening. It has not heard enough of her voice."]]
		"castle_in":
			return [["m","This is not my coat.","fear"],["m","It is the white dress. It was in the box.","sad"],["s","Red light falls through tall windows. High above, something shakes out its wings."],["m","I know these stairs. This is our house. It was never this big.","fear"]]
		"k_gate":
			return [["m","A gate, and a winch without a handle.",""],["s","On the shelf above the pot something shines. There is no ladder."],["m","The clock is ticking. It is the only thing in this house that is.","fear"]]
		"k_clock":
			return [["m","The candles are whole again.","fear"],["s","It is the same room, on another night. What you do here has already happened by the time you go back."]]
		"k_pot0":
			return [["s","Dry earth, pressed flat by a small thumb. There is a seed in it."],["m","It only wants water.",""]] if not G.flag("kseed") else [["s","The earth is dark and wet now."]]
		"k_pot1":
			return [["s","A seed that waited five nights for somebody."]] if not G.flag("kseed") else [["s","Two green leaves. They lean toward the window."]]
		"k_pot2":
			return [["s","Dust. Whatever was in it gave up a long time ago."]]
		"k_pour":
			return [["s","The earth drinks all of it."],["m","Élodie did this every spring. I told her nothing grows in this house.","sad"]]
		"kwater":
			return [["s","Rain from the broken roof, in a silver bowl. You take it with you."]]
		"kcrank":
			return [["s","A brass handle, wrapped in a doll's blanket. Somebody hid it so that nobody could leave."]]
		"k_win0":
			return [["s","New iron, still oiled. The handle is missing."]]
		"k_win1":
			return [["s","The teeth are already orange."]] if not G.flag("kcrank") else [["s","The handle fits, but the rust holds it. It would have turned a few nights ago."]]
		"k_win2":
			return [["s","Rusted into one piece. It has not moved for years. Or for nine nights."]]
		"k_open":
			return [["s","It turns like a clock. On every later night, this gate has always been open."],["m","So something can still be changed.",""]]
		"k_stat":
			return [["s","Two stone girls on turning plinths, and a lamp on a rail. Behind them, a wall that was painted white."],["m","They are not looking at each other.","sad"]]
		"k_hands":
			return [["s","On the wall they are as tall as the house. They reach out, and their hands meet."],["m","Hold on.","sad"],["s","One of the shadows lets go."]]
		"k_seal2":
			return [["m","It will not open. Something down there is still listening.","fear"]]
		"k_seal":
			return [["s","A round seal, nine small moons. It listens to the room below. The two girls down there are still apart."]]
		"road_in":
			return [["s","Steps. They are older than the crypt, and the crypt is older than the street."],["m","Somebody came down here every day. The middle of every step is worn away.",""]]
		"road_moon":
			return [["s","A moon is carved into the wall. Its eyes are closed. The paint in it is red. Under the red there is white."],["m","So this has happened before.","fear"]]
		"book":
			return [["s","A book as heavy as a child. The pages turn by themselves. They are looking for somebody."],["s","Names. Everyone the water ever took, in the same careful hand. The ink of the last line is still wet."],["m","Aubert.","fear"],["s","The page after it has been torn out."],["m","Then nobody has written it yet.","anger"],["s","It closes, and it lifts itself off the iron, and it waits beside your shoulder."]]
		"salted":
			return [["s","Three white lines in the dark. The earth lets out its breath and lies down."],["m","Now the bells.",""]]
		"b_last":
			var L := [["s","The last lamp is already burning. He lit it himself. Then he put everything else down beside it."],["s","A white sheet, pulled up as far as it goes. An orange scarf, folded the way you fold something for somebody who will need it."],["m","Bastien …","sad"],["s","There is a page under the scarf. The letters are very neat."],["?","\"I lit the last one. I can see the whole road now, and I can see who is not on it. It is nobody's fault. Please leave one on for me.\""]]
			if G.flag("b_stay"):
				L.append(["?","\"Mademoiselle Margaux stayed until the match caught. That was a good minute.\""])
			L += [["m","He said he was cold. I never asked him why.","sad"],["s","You stay a while. You fix the corner of the sheet. The lamp does not flicker once."],["m","I will leave it on.","sad"]]
			return L
		"cas_gate":
			return [["s","Four candle stands, and a gate that wants them all burning. Each candle talks to the ones next to it."]]
		"see_light":
			return [["m","There. On the lake. A small light.","sad"],["m","She is out there again. She is walking on the ice.","fear"],["s","The light stops. It lifts, the way somebody lifts a lantern to look at a window."]]
		"castle_out":
			return [["m","I am coming, Élodie.",""],["s","The cliff is close. Now you weigh almost nothing."]]
		"last":
			var L := [["k","YOU KNOW NOW. AND STILL YOU PULL AT HER HAND."]]
			if String(G.d.get("choice","")) == "mask":
				L = [["k","YOU WORE OUR DARK FOR ONE BREATH. IT DID NOT HURT."],["m","I forgot her name. That hurt.","anger"]]
			return L+[["k","THE WATER STILL RUNS OUT OF YOUR SLEEVES. YOU NEVER LEFT THE LAKE."],["k","IF SHE HOLDS ON, SHE FALLS IN. EVERY ONE OF US WAS HELD BY SOMEBODY."],["m","Let me go up. Only to say goodbye.","sad"],["k","THAT IS WHAT WE ALL SAID."]]
		"last_after":
			return [["k","… IT IS SO WARM, YOUR LANTERN."],["k","GO. SHE IS BREAKING THE ICE."],["m","No. Élodie, no. Stay up there!","fear"]]
	return Traces.text(id)
static func painted(L: Array) -> Array:
	## she painted what she remembered. Everybody else has only the red one to look at
	if paintings() == 0:
		L.append(["m","It is white. I had forgotten that it was ever white.","sad"])
	return L
static func mill_next() -> Array:
	if paintings() < 3:
		return ["m","I do not know the nights yet. Élodie painted them. I need all three paintings.",""]
	return ["m","Élodie's paintings. One scratch is the outer ring. Then two. Then three.",""]
