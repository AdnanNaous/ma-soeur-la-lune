class_name Story extends RefCounted
## Dialogue. [speaker, text, expression?] ; {"c":[[text, label],...]} ; {"l":label} ; {"go":label} ; {"do":Callable}
const N := {"m":"Margaux","v":"Monsieur Vautrin","b":"Bastien","c":"Madame Corbeau","e":"Élodie","k":"The Keeper","?":"","s":""}
static func get_(id: String) -> Array:
	match id:
		"wake":
			return [["m","Cold. My hair is wet.","sad"],["m","Élodie…? Élodie!","fear"],["s","Nine nights since my sister vanished. Nine nights the moon has not set."],["m","Someone in this street knows where she is.","anger"]]
		"ribbon":
			return [["m","Her ribbon. It's still warm.","sad"],["m","No. It's my hands that are cold.","fear"]]
		"well":
			return [["m","I can see the moon at the bottom.",""],["m","I can't see myself.","fear"]]
		"gate_locked":
			return [["m","Barred from the other side.",""]]
		"home_locked":
			return [["m","Our own door, locked. Vautrin keeps the keys of empty houses.","sad"],["m","But it isn't empty. It can't be.","anger"]]
		"vautrin":
			if G.has("feather"):
				return [["v","You rang it. It has not rung since the burial, mademoiselle."],["m","Whose burial?","fear"],["v","Go to the lake. It is not mine to say."]]
			if G.has("key"):
				return [["v","Up the street, the tall house with the slate roof. You used to know the way."],["v","If something in there uses her voice, do not answer it."]]
			G.quest("main",1)
			return [["v","Stop there. Let me see your face."],["v","Ah. You still have one."],["m","I'm looking for my sister. Élodie Aubert. Nineteen, dark hair, a blue ribbon.","sad"],{"c":[["Have you seen her?","a"],["Why the masks?","b"]]},
				{"l":"a"},["v","Every night. She goes down to the lake with a lantern and calls a name until her voice breaks."],["m","What name?","fear"],["v","…You should have worn a mask, child."],{"go":"z"},
				{"l":"b"},["v","So the moon cannot learn us. It takes the ones it recognises."],["v","Nine nights ago it learned one of the Aubert girls."],{"go":"z"},
				{"l":"z"},["v","Take this. The key to your house. The road to the lake begins in its cellar now."],["v","Do not let the Hollow touch you. They only want what you have not lost yet."],{"do":func(): G.give("key"); G.quest("main",2)}]
		"bastien":
			if G.qstep("lamps") == 2:
				return [["b","Can you hear it? Someone is humming, out on the ice."]]
			if G.d.lamps.size() >= 4:
				return [["b","I can see the road from here. All of it. I had forgotten it went anywhere."],["b","Mademoiselle Margaux… did it hurt?"],["m","Did what hurt?","fear"],["b","Nothing. The light is so nice."],["b","Here. I kept these for whoever came. They remember you."],{"do":func(): G.quest("lamps",2); G.shard("lamps_a"); G.shard("lamps_b")}]
			return [["b","Oh! You're all wet."],["b","I'm the lamplighter. I was. Four lamps went cold: this one, one under the village, one in the wood, one by the chapel. And there is something in the dark that breathes with my father's breath."],["b","If your lantern ever learns to burn, wake them. The Hollow walk slower for every lamp that is lit."],{"do":func(): G.quest("lamps",0)}]
		"corbeau":
			if G.flag("met_corbeau"):
				if int(G.d.crows) >= 3 and not G.flag("petal"):
					return [["c","All three. You climbed for them. You bled for them. Good."],["c","Hold still. I am sewing them into your shadow."],{"do":func(): G.set_flag("petal"); G.d.hp = G.max_hp(); G.quest("crows",2); G.changed.emit()},["m","It's heavier. My shadow is heavier than I am.","fear"],["c","Yes. That is the trouble with you."]]
				return [["c","The chapel is just ahead. It only opens to a lullaby."],["c","Walk softly among the graves. The ringer there has no eyes, only ears."]]
			G.set_flag("met_corbeau")
			return [["c","Sit, sit. No? They never sit, the new ones."],["m","The new what?","anger"],["c","I will tell you your fortune. It is short. Your sister is alive."],["m","Alive! Then where…","fear"],["c","Ask rather where you are."],["c","I have lost three feathers. One over the rooftops, one under the village, one above this very road. Bring them. I pay in heartbeats."],{"do":func(): G.quest("crows",1 if int(G.d.crows) >= 3 else 0)}]
		"home_in":
			return [["m","The door shut itself.","fear"],["m","Everything is as we left it. The clock, the table. The fire's still in.","sad"],["s","The hearth is burning low. Nine nights, and nobody has fed it."]]
		"home_dark":
			return [["s","…"]]
		"clock":
			return [["s","The hands stand at nine. They tremble, but they do not move."]]
		"hearth":
			return [["s","The lantern leans toward the embers as if it knows them."],["m","This flame was hers. She was afraid of the dark, and I…","sad"]]
		"bed":
			return [["m","The sheets are wet. They smell of river.","fear"],["m","This is Élodie's room. So why is it my side that's stained?","fear"]]
		"desk":
			return [["s","A sheet of paper, half burnt, in Élodie's hand. Someone tore it to pieces."],["m","I know who tore it.","sad"]]
		"letter":
			return [["m","She was leaving. She wrote it down because she was afraid to tell me.","sad"],["m","And I found it. I remember what I said to her.","fear"]]
		"paint1":
			return [["s","One of Élodie's paintings. A thin crescent, its light on the right. One scratch in the varnish."]]
		"paint2":
			return [["s","A full moon, painted so thick it looks wet. Two scratches."]]
		"paint3":
			return [["s","A half moon, its light on the left. Three scratches, made with fingernails."],["m","She gave this one to the innkeeper. It used to have two sisters in it.","sad"]]
		"mill":
			return [["s","A cellar door that was never here before. Three brass rings of moons, one inside the other."],["m","It wants a night, not a key.",""],["s","Turn the rings with your finger. Each ring drags the next one inward."]]
		"mill2":
			return [["m","Élodie's paintings. One scratch, two, three.",""]]
		"patrons":
			return [["m","Bonsoir…?",""],["s","Nobody lifts a glass. Nobody has lifted one in years."],["s","Under every mask, water is dripping onto the table."]]
		"sheet":
			return [["m","Someone is lying here.","fear"],["s","Your hand finds the edge of the sheet."]]
		"sheet2":
			return [["m","I'm not looking again.","fear"]]
		"crypt_in":
			return [["m","It smells of river. Of the inside of my own mouth.","fear"],["s","Far off, under the stone, a woman is crying."]]
		"cist_in":
			return [["m","Rooftops. There are rooftops down here.","fear"],["s","A whole street lies under the street: leaning houses, a drowned well, a lamp that still remembers being lit."],["m","They built our village on top of this one.","sad"],["s","Black water under the thorn. Two shapes in masks drift between the pillars. Their eyes are sewn shut."],["m","They're listening. Walk, Margaux. Don't run.","fear"]]
		"cist_gate":
			return [["s","Two brass wheels hold this gate, one at each end of the gallery. Neither has been oiled in a hundred years."]]
		"plate":
			return [["m","The slab sinks, then rises. Something heavier than me has to stay on it.",""]]
		"weeper":
			return [["?","Don't look away."],["?","Everyone looks away."]]
		"brooch":
			return [["s","A silver moth, pinned to the altar cloth. It opens its wings against your palm."],["m","I felt that. I haven't felt anything in days.","sad"]]
		"wood_in":
			return [["m","The wood. But the climb was so short. Did I climb at all?","fear"],["m","The chapel is on the far side. Then the lake.",""]]
		"veil":
			return [["m","The light won't let me near. The bells want something first.",""],["s","Bells with moons above them. Hum the music box from your satchel, and listen."]]
		"statue":
			return [["s","The plinth is freshly cut: AUBERT. The first name has been scratched away by fingernails."]]
		"cliff":
			return [["m","The lake is up there. I can hear the ice. I'd need to weigh nothing at all.",""]]
		"bells":
			return [["m","Our lullaby. Every bell knew it.","sad"],["m","Who taught it to them?","fear"]]
		"feather":
			return [["s","A silver feather on the altar, between candles that have not burned down in nine nights."]]
		"chase":
			return [["k","THE DROWNED DO NOT GO TO THE SHORE."]]
		"boss":
			return [["k","I kept the ice between you. I kept her safe from what you are."],["m","What did you do to my sister?","anger"],["k","…To HER?"]]
		"boss_after":
			return [["k","Go, then. Look down."],["k","She has come every night. She has brought you a light."]]
		"cross":
			return [["s","A cross, planted in the ice. A crimson scarf is tied to it."],["m","That's my scarf.","fear"],["s","MARGAUX AUBERT.  1873 – 1893."]]
	return [["s","…"]]
