class_name Story extends RefCounted
## Dialogue in plain words. [speaker, text, expression?] ; {"c":[[text, label],...]} ; {"l":label} ; {"go":label} ; {"do":Callable}
const N := {"m":"Margaux","v":"Monsieur Vautrin","b":"Bastien","c":"Madame Corbeau","e":"Élodie","k":"The Keeper","?":"","s":""}
## one line for each small light she finds: what comes back, in the order it comes back
const MEM := ["Élodie was born in the winter. I was four. I thought the snow had brought her.","She was afraid of the dark. I told her the moon was our sister, and that it was watching.","Mother left us the house, the music box and one lantern.","I sewed her blue ribbon. I made it too long. She never told me.","She painted moons all over the walls. I painted over them. She painted them again.","The lake froze early that year.","I found the letter by the fire. Paris, in the spring. Alone.","I tore it up. I am not sorry. I am sorry.","I said a thing I cannot take back. I said it at the lake.","I remember running. I remember the sound the ice made.","The water was not cold. That is how I knew.","I found her hand. I pushed.","I remember looking up. There was a hole full of stars.","I heard nine bells through the water.","I fell for a long time. Then there was a window with a light in it.","I came back for her. I think she was coming for me."]
## later the same pages say something else. Nobody tells her
const MEM2 := {0:"I was born in the winter. Élodie says the snow brought me.",1:"I was afraid of the dark. She told me the moon was our sister, and that it was watching.",3:"She sewed my red scarf. She made it too long. I never told her.",4:"There were never any moons on the walls.",5:"The lake did not freeze that year. Not all of it."}
static func mem(i: int) -> String:
	var k := i%MEM.size()
	return MEM2.get(k,MEM[k]) if G.has("feather") else MEM[k]
static func times(k: String) -> int:
	var n := int(G.d.get("t_"+k,0))+1
	G.d["t_"+k] = n
	return n
static func get_(id: String) -> Array:
	match id:
		"wake":
			return [["m","My bed is wet.","fear"],["m","Élodie? … Élodie!","fear"],["s","The house does not answer. A lantern is burning on the desk."]]
		"attic_lan":
			return [["m","Her lantern. She never goes out without it.","sad"],["m","So why is it here?","fear"]]
		"attic_bed":
			return [["s","Lake water runs out of the sheets. There is ice in it."]]
		"attic_mirror":
			return [["s","The bed. The desk. The window."],["m","Where am I?","fear"]]
		"attic_door":
			return [["m","It will not open. Somebody nailed it shut.","anger"],["m","From the outside.","fear"]]
		"attic_door2":
			return [["s","Something is standing on the other side. You can see its feet."]]
		"street":
			return [["m","The moon is in the same place as last night.","fear"],["m","Somebody in this street knows where my sister is.","anger"]]
		"ribbon":
			return [["m","Her ribbon. It is still warm.","sad"],["m","No. My hands are cold.","fear"]]
		"well":
			return [["m","I can see the moon at the bottom.",""],["m","I cannot see myself.","fear"]]
		"gate_locked":
			return [["m","Barred from the other side.",""]]
		"home_locked":
			return [["m","Our front door. Locked. Monsieur Vautrin keeps the keys of empty houses.","sad"],["m","But this house is not empty.","anger"]]
		"vautrin":
			if G.has("feather"):
				return [["v","You rang the bell. It has not rung since the funeral."],["m","Whose funeral?","fear"],["v","Go to the lake. I cannot be the one to tell you."]]
			if G.has("key") and int(G.d.get("t_v",0)) >= 1:
				if times("v") == 2:
					return [["v","The tall house, back up the street. You know the way."],["v","You carried her up those steps when she was small. You dropped her once."],["m","I never told anybody that.","fear"]]
				return [["v","The tall house. Back up the. The tall."],["s","The dark under his hat does not move when he speaks. It has not moved once."],["v","You know the way. You know the way. You know the way."]]
			if G.has("key"):
				times("v")
				return [["v","The tall house, back up the street. You know the way."],["v","If something in there talks with her voice, do not answer."]]
			if not G.flag("oil_done"):
				if G.has("oil"):
					G.set_flag("oil_done")
					G.d.items.erase("oil")
				elif G.flag("oil_ask"):
					return [["v","Still dark. Still a voice."],["v","Oil. Bastien has it. Down the street, by the well."]]
				else:
					return [["v","Stop there. My lamp is out. I cannot see who you are."],["m","I am looking for my sister. Élodie Aubert.","sad"],["v","I know that voice. That is worse."],["v","I do not open doors for a voice. Bring me oil for the lamp, and let me look at you."],["m","Where do I find oil?",""],["v","Bastien keeps it. Down the street, by the well. He will want to see you swing that lantern first. Let him."],{"do":func(): G.set_flag("oil_ask"); G.quest("main",1); G.quest_changed.emit()}]
			G.quest("main",1)
			return [["s","The oil takes the flame. The light climbs up to his hat, and finds nothing under it but two small lamps."],["v","Now. Let me see your face."],["v","Ah. There is still a light in it."],["m","I am looking for my sister. Élodie Aubert. Dark hair, a blue ribbon.","sad"],{"c":[["Have you seen her?","a"],["Where are your faces?","b"]]},
				{"l":"a"},["v","Every night. She walks to the lake with a lantern, and she calls a name until she has no voice left."],["m","What name?","fear"],["v","… You should have hidden yours, child."],{"go":"z"},
				{"l":"b"},["v","We put them away, so the moon cannot learn them. It keeps the ones it knows."],["v","Nine nights ago, it learned one of the Aubert girls."],{"go":"z"},
				{"l":"z"},["v","Take this. It is the key to your house. The way to the lake starts in the cellar now."],["v","Do not let the Hollow touch you. They want what you have not lost yet."],{"do":func(): G.give("key"); G.quest("main",2)}]
		"bastien":
			if G.flag("oil_ask") and not G.flag("oil_done") and not G.has("oil"):
				if not G.flag("straw"):
					if G.flag("straw_on"):
						return [["b","The straw man. There. Three taps, then a heavy one, then lift him."],{"do":func(): G.main.world.road.straw.start()}]
					return [["b","Oh! You are all wet."],["b","Oil? For Monsieur Vautrin? Yes. Yes, I have oil."],["b","But his lamp went out, and when a lamp goes out they come closer. You have to be ready."],["b","Hit my straw man. Three taps. Then hold, and let go. Then lift him. He does not mind. He is the only one here who listens."],{"do":func(): G.set_flag("straw_on"); G.quest_changed.emit(); G.main.world.road.straw.start()}]
				return [["b","Ha! He felt that. Did you see? He felt that."],["b","Here. It is warm. Keep it under your coat, and go straight back up the street to Monsieur Vautrin."],["b","And when their eyes flash, hit them first. Everybody forgets that. I forgot that."],{"do":func(): G.give("oil"); G.quest("lamps",0); G.quest_changed.emit()}]
			if G.has("oil"):
				return [["b","Up the street. Under your coat. Quick, while it is warm."]]
			if G.qstep("lamps") == 2:
				return [["b","Can you hear it? Somebody is singing, out on the ice."]]
			if G.d.lamps.size() >= 4:
				return [["b","I can see the road again! All of it. I forgot it went anywhere."],["b","Mademoiselle Margaux … did it hurt?"],["m","Did what hurt?","fear"],["b","Nothing. The light is so nice."],["b","Here. I kept these for you. They are yours."],{"do":func(): G.quest("lamps",2); G.shard("lamps_a"); G.shard("lamps_b")}]
			if G.qstep("lamps") >= 0 and times("b") >= 2:
				if int(G.d["t_b"]) == 2:
					return [["b","Oh! You are all wet."],["m","You said that before."],["b","You were wet before."]]
				return [["b","I light the lamps. Four of them went cold. This one. This one. This one. This one."],["m","Bastien?","fear"],["b","Oh! You are all wet."]]
			return [["b","Oh! You are all wet."],["b","I light the lamps. Four of them went cold: this one, one under the village, one in the wood, one by the chapel."],["b","If your lantern can burn, wake them up. The dead walk slower where there is light."],{"do":func(): G.quest("lamps",0)}]
		"corbeau":
			if G.flag("met_corbeau"):
				if int(G.d.crows) >= 3 and not G.flag("petal"):
					return [["c","All three. You bled for them. Good girl."],["c","Hold still. I am sewing them to your shadow."],{"do":func(): G.set_flag("petal"); G.d.hp = G.max_hp(); G.quest("crows",2); G.changed.emit()},["m","My shadow is heavy. It is heavier than me.","fear"],["c","Yes. That is your trouble."]]
				if times("c") == 2:
					return [["c","Sit, sit. No? The new ones never sit."],["m","I was here a moment ago.","fear"],["c","Were you? Then who is sitting there?"],["s","The chair beside the fire is empty. The seat is wet."]]
				return [["c","The chapel is near. It opens for a song."],["c","Walk softly between the graves. The bell ringer has no eyes. Only ears."]]
			G.set_flag("met_corbeau")
			return [["c","Sit, sit. No? The new ones never sit."],["m","The new what?","anger"],["c","I will tell your fortune. It is short. Your sister is alive."],["m","Alive! Then where is she?","fear"],["c","Ask where you are."],["c","Three graves by the chapel are standing open. The song will wake what is in them. Take this salt. One hand of it for each grave, before you play for the bells."],["c","And I lost three feathers. One over the roofs, one under the village, one above this road. Bring them, and I will make you stronger."],["m","You covered somebody. Outside.","sad"] if G.flag("b_note") else ["m","Salt. Three graves. Then the bells.",""],["c","It was cold. He would have said so himself."] if G.flag("b_note") else ["c","Good. You listen. They never listen."],{"do":func(): G.give("salt"); G.quest("salt",0); G.quest("crows",1 if int(G.d.crows) >= 3 else 0)}]
		"home_in":
			return [["m","The door closed by itself.","fear"],["m","Nothing has moved. The clock. The table. Even the fire is burning.","sad"],["s","Nine nights, and nobody has put wood on it."]]
		"home_dark":
			return [["s","…"]]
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
			return [["s","The lamps come back. There is only dust under the bed, and a blue button."],["m","I counted to nine. Why did I count to nine?","fear"]]
		"paint1":
			return [["s","Élodie painted this. A thin moon, bright on the right side. One scratch in the paint."]]
		"paint2":
			return [["s","A full moon. The paint looks wet. Two scratches."]]
		"paint3":
			return [["s","A half moon, bright on the left side. Three scratches. Somebody used their nails."],["m","There were two sisters in this picture. Now there is one.","fear"]]
		"mill":
			return [["s","This door was not here before. Three rings of moons, one inside the other."],["m","It does not want a key. It wants the right night.",""],["s","Turn the rings with your finger. Each ring pulls the next one."]]
		"mill2":
			return [["m","Élodie's paintings. One scratch, two, three.",""]]
		"patrons":
			return [["m","Good evening …?",""],["s","Nobody lifts a glass. Nobody has for years."],["s","Water drips on the table from the dark under every hat."]]
		"sheet":
			return [["m","Somebody is lying here.","fear"],["s","Your hand finds the edge of the sheet."]]
		"sheet3":
			return [["s","There is nobody under it. There is only the shape somebody left in the mattress."],["m","It is my size.","fear"]]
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
			return [["s","A silver moth on the altar cloth. It opens its wings against your hand."],["m","I felt that. I have not felt anything for days.","sad"]]
		"wood_in":
			return [["m","The wood. I climbed for so long. Did I climb at all?","fear"],["m","The chapel is on the other side. Then the lake.",""]]
		"veil":
			return [["m","The light pushes me back. The bells want something first.",""],["s","A moon hangs over every bell. Play the music box from your bag, and listen."]]
		"statue":
			return [["s","A new grave. AUBERT. Somebody scratched out the first name."]]
		"cliff":
			return [["m","The lake is up there. I can hear the ice. I would have to weigh nothing at all.",""]]
		"bells":
			return [["m","Our song. Every bell knew it.","sad"],["m","Who taught them?","fear"]]
		"feather":
			return [["s","A silver feather on the altar. The candles have not burned down in nine nights."]]
		"chase":
			return [["k","THE DROWNED DO NOT GO BACK TO THE SHORE."]]
		"boss":
			return [["k","I KEEP THE ICE CLOSED. I KEEP HER SAFE FROM YOU."],["m","What did you do to my sister?","anger"],["k","… TO HER?"]]
		"boss_after":
			return [["k","GO, THEN. LOOK DOWN."],["k","SHE COMES EVERY NIGHT. SHE BRINGS YOU A LIGHT."]]
		"cross":
			return [["s","A cross in the ice. A red scarf is tied to it."],["m","That is my scarf.","fear"],["s","MARGAUX AUBERT.  1873 – 1893."]]
		"spirit_in":
			return [["m","The candles went out.","fear"],["s","There is no wall. There is no chapel. Somewhere below you, there may be a floor."],["m","Élodie hated the dark. I always said there was nothing in it.","sad"],["?","There is."]]
		"sp_door":
			return [["s","The door is listening. It has not heard enough of her voice."]]
		"castle_in":
			return [["m","This is not my coat.","fear"],["m","It is a white dress. It is the one from the box.","sad"],["s","Red light falls through tall windows. High above, something shakes out its wings."]]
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
			return [["s","A moon is carved into the wall. Its eyes are closed. Somebody was very careful about that."]]
		"book":
			return [["s","A book as heavy as a child. The pages turn by themselves. They are looking for somebody."],["s","Names. Everyone the water ever took, in the same careful hand. The ink of the last line is still wet."],["m","Aubert.","fear"],["s","The page after it has been torn out."],["m","Then nobody has written it yet.","anger"],["s","It closes, and it lifts itself off the iron, and it waits beside your shoulder."]]
		"salted":
			return [["s","Three small white crosses in the dark. The earth lets out its breath and lies down."],["m","Now the bells.",""]]
		"b_last":
			return [["s","The last lamp is already burning. He lit it himself. Then he put everything else down beside it."],["s","A white sheet, pulled up as far as it goes. An orange scarf, folded the way you fold something for somebody who will need it."],["m","Bastien …","sad"],["s","There is a page under the scarf. The letters are very neat."],["b","I lit them all. I can see the whole road now, and I can see who is not on it. It is nobody's fault. Please leave one on for me."],["m","He said he was cold. Every time. I never asked him why.","sad"],["s","You stay a minute. You fix the corner of the sheet. The lamp does not flicker once."],["m","I will leave it on.","sad"]]
		"cas_gate":
			return [["s","Four candle stands, and a gate that wants them all burning. Each candle talks to the ones next to it."]]
		"see_light":
			return [["m","There. On the lake. A small light.","sad"],["m","She is out there again. She is walking on the ice.","fear"],["s","The light stops. It lifts, the way somebody lifts a lantern to look at a window."]]
		"castle_out":
			return [["m","I am coming, Élodie.",""],["s","The cliff is close. Now you weigh almost nothing."]]
		"last":
			return [["k","YOU KNOW NOW. AND STILL YOU PULL AT HER HAND."],["k","IF SHE HOLDS ON, SHE FALLS IN. EVERY ONE OF US WAS HELD BY SOMEBODY."],["m","Let me go up. Only to say goodbye.","sad"],["k","THAT IS WHAT WE ALL SAID."]]
		"last_after":
			return [["k","… IT IS SO WARM, YOUR LANTERN."],["k","GO. SHE IS BREAKING THE ICE."],["m","No. Élodie, no. Stay up there!","fear"]]
	return [["s","…"]]
