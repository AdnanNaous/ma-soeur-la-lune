# Handoff: Ma Sœur, la Lune

A complete guide for whoever continues this game, person or program. No code from outside is needed to follow it. It contains spoilers.

Other files: `ROADMAP.md` (plans), `TODO.md` (open work), `PLAY_RELEASE.md` (Google Play), `RELEASE.md` (notes shown with every download).

## Where things stand (27 Dec 2026): read this first
**Done.** Version 4.1.0, the phone version: complete from start to credits, seven rooms in 3D, every cutscene a rendered film, mobile quality pass. What was tested and how: the table in `MOBILE_PASS.md`. Pull request #5 brings it to `main`; the owner merges.

**Order of work the owner has set:** 1. phone version (done), 2. a teaser of 10 seconds without spoilers for X (done: `teaser/teaser.mp4`; `source/art/bl/shots4.py` draws it, `source/art/tease.py` puts it together; the owner posts it), 3. the PC version last.

**Next, in this order**
1. Play it on a real phone. Nothing here has ever run on one: speed, heat, battery, memory are unknown.
2. The two small faults at the top of `TODO.md`, then version 4.1.1.
3. The cistern as a 3D room (`sets.py` already has a function `cistern`, unfinished).
4. PC version: Forward+ renderer only for Windows (phones keep GL Compatibility): light from HDRI pictures, normal and roughness maps on everything, contact shadows, depth in the air, reflections, filmic tone, soft bloom, TAA, motion blur. Pictures from the same place before and after, until the difference is plain on a phone screen.

**To test:** `source/test/run.sh` runs the suites; `source/test/run.sh long` also plays the whole game (about an hour). In the cloud: `source/test/run.sh --jobs NAMES > source/test/look.json`, wrap it as `{"jobs":[...]}` like the file that is there, push; the results are artifacts of the run. Before every push: `python3 source/test/levels.py` and `python3 source/test/shader_params.py`.
**To build:** raise the number in `BUILD` and push. The build publishes the APK and the Windows zip behind the download buttons of the README. After the merge, `main` only marks that release as the latest; it refuses if anything inside `project/` has changed since, and then the number must be raised again.

**Traps that cost hours**
- The APK is 2.02 GB. GitHub takes no file above 2.147 GB, so about 120 MB are left. Before anything large is added, something must go: first look for flat art of rooms that are 3D now.
- New room pictures need: import, `python3 source/art/texset.py`, **import again**, commit the `.import` files. Without the second import they take four times the memory. `levels.py` and the `rooms` test notice it.
- Never cut an import short. Never send on a picture that shows an empty or scrambled place.
- Room models and pictures are installed only with `source/art/bl/put_set.py`, which stamps them as one set.
- Packing `under` needs about 6 GB of memory: one at a time.
- A picture run on a machine without a graphics card can need minutes for its first frame. That is not a hang.

## What the owner wants
One finished horror adventure for Android flagship phones, about half an hour with a real ending, in the spirit of modern side-view gothic action games (Bloodstained, Hollow Knight, Silksong, Little Nightmares, Limbo), with original art and characters only. Several depth planes, uneven ground, enterable buildings, underground places, one castle in real 3D, a boss, a true ending. Heavy is fine: never cut the picture for speed, a game of several gigabytes is acceptable. Full screen on every ratio, foldables included. Free (CC0) assets or code only, no AI images. No stats, no skill tree, no map; shrines give the skills. Simple English. Restraint: sad and quiet, never cheap.

## Quick start
1. Godot 4.6.3 (standard build, no C#). Open `project/project.godot`. The first import takes a while (about 1 GB of textures are compressed).
2. Play in the editor, or build the APK by raising the number in `BUILD` and pushing (see Building the APK).
3. Before you push, run the test player (see Checking it).

| Folder | What is in it |
|---|---|
| `project/scripts` | all game code (GDScript), one class per file |
| `project/shaders` | `lit` lights every sprite, `post` is the lens, `slash` the blows, `logo` the title, the rest is weather and water |
| `project/tex`, `project/audio`, `project/fonts` | finished 2D art, sounds and music, fonts |
| `project/tex3`, `project/m3` | textures and models of the 3D castle |
| `project/data` | frames and joints of the characters (`ch_*.json`), size and foot point of every prop (`env.json`) |
| `source/art` | every script that made the art and the sounds |
| `.github/workflows/apk.yml` | the build |

## Look (decided from the owner's notes, keep to it)
- **Characters** are ink drawings made from 3D shapes: a large head that is only darkness with two glowing eyes, thin limbs, big simple cloth shapes, hair in thick clumps, hard steps of light and shadow, a black line around everything. No detailed faces, ever: feeling comes from the eyes, the body, the hair and the cloth. Palette: ivory `E4EAF0`, blue grey `5B7F9E`, slate `1F344D`, one amber, and red only for the scarf, blood, danger.
- Nothing floats. Foreground weeds and graves stand in earth banks (`bank()`, `root()`, `seat()`), branches and chains hang from the top of the frame (`hang()`), platforms have posts, columns or chains, a light without a lantern has no visible orb (`lamp_light(..., false)`).
- No dark slab may cross the picture: a near object must read as what it is, or stay out.
- Cold blue and grey. Red belongs to the moon, blood and danger. Blood on the lens is rare and fades.
- Materials show relief: `lit.gdshader` takes raking light from the normal maps; `mist.gdshader` rolls ground mist round her; `WallShadow` and `FoeShadow` throw moving shadows in rooms.
- Lettering is quiet: pale, small, no shouting capitals.
- Buttons and signs have no rings, outlines or strong colour. Under every word and sign lies a small piece of night (`UI.Aura`, `aura.gdshader`); touched, moonlight runs through it in thin threads. The menu is words on the world, which goes out of focus behind them (`Menu.gd`, `veil.gdshader`). Every control also has a soft light for keys and pads (`UI.keys`, `Btn.focused()`).
- Psychological horror, no jump scares and no stingers (`Snd.SOFT` turns the old one into a slow swell). Fear comes from things that are a little wrong: `Dread.gd`.
- Rooms are real 3D models with rendered surfaces (see "Rooms in 3D"). Nothing flat may be hung into them without `pin()`.

## Rooms in 3D (house, inn, attic, crypt, Red House, mill, hidden road)
The rooms are built in Blender from code and shown by a real 3D camera; she walks on the plane z = 0 in front of the model. One metre is 100 pixels.
1. `source/art/bl/sets.py` holds one function per room (`house`, `inn`, `attic`, `crypt`, `castle`). x runs along the street, y up, z towards the lens. Everything is an *item* (`with s.it('name')`); `part='gate1'` makes a piece the story can move on its own, `part='cloth'` moves in the draught, `shell=True` marks walls and floors. Lights with more blue than red (or `g='cold'`) are the moon, the others are fire; the game mixes the two. Look at a room with `python sets.py view house out.png 5.5 2.7`.
2. `setkit.py render` photographs every layer of the room without perspective from the front and four tilted sides, denoised, with everything else invisible but still throwing light and shadow. On the build machines: put `{"sets":["house"],"spp":40,"ppm":160,"shards":14}` into `source/art/bl/job.json` and push.
3. `setkit.py pack NAME IN OUT` throws away what no camera of the game ever sees, thins the rest, gives every face the photograph that sees it best and writes one mesh and three pictures (cold light, warm light, bare colour).
4. `godot --headless --path project --script source/art/bl/set_res.gd -- NAME.bin res://set/NAME.res`, copy the `.webp` files to `project/set`, import, `python3 source/art/texset.py`, import again.
5. `Set3.gd` shows it: `Set3.put(world,"house",x0,length)`, `light()` for the light on people, `pin(node,z)` for anything still drawn flat, `part()`, `shift()`, `turn()`, `gates`. The front view (the near stair rail) is only drawn while she is on the stairs.
Furniture comes from Poly Haven (CC0) and is fetched when it is missing.

## How it works
- **`project/scripts/*.gd` is the only copy of the game code.** The compact copy in `source/scripts_src` is gone: the two had drifted apart and the shipped one was the older. After an edit run `source/art/build.sh /path/to/godot`; it repairs type inference and prints parse errors.
- World layout by x: village -9000..3500, wood 3500..6700, chapel 6700..8640, lake 8640..17000, crypt 19000..26000, Maison Aubert 26000..29500, inn 29500..33000, the Drowned Stair 33500..40600, her bedroom 41500..44500, the Dark 45500..50500, the Red House 51500..55440, its roof 55440..58500, the Stair of Nine Nights (3D) 60000..67560, the hidden road 70000..75560.
- Flow: street, Monsieur Vautrin wants oil, Bastien's straw man (the fighting lesson), oil back, house key, home, hearth (Moon Flare), Elodie's room (letter puzzle), hide and seek (`Seek.gd`), three paintings, street ambush, cellar moon lock, crypt (a hollow wall on the far left opens the hidden road and the Book of Names, optional; weights, mirrors, Weeping Woman, Moth Step), Drowned Stair (thorn pits, two valves among the deaf, the twins, the flood), wood, the funeral (`Dread.Walkers`), Madame Corbeau's salt, Bastien's last lamp, three open graves, chapel bells (double jump), the Dark, the Stair of Nine Nights, the Red House and its roof, graveyard ambush, cliff, lake chase, Keeper, ending.
- `Blade.gd`: the table of every blow (`MV`: time, reach, weight, arc, sound), impact by material (flesh, bone, spirit, stone), pieces with physics (`Bits`), charge, shockwave. `Player.strikes()` picks the blow: tap chain, hold = heavy, up + tap = lift, in the air, down + tap in the air = fall, out of the Moth Step = thrust.
- `Road.gd`: the errands (straw man, salt, last lamp), the hollow wall, the hidden road (`Lift` moves, `Crumble` falls), the book as a second weapon (`Tome` hovers behind her; `Blade.of()` changes every blow while the flag `book_on` is set, the Bag switches it), and the bodies in the world.
- `Keep.gd`: the castle in real 3D. One metre is 100 pixels, and the 3D camera sits exactly where the 2D camera sits, so she stands on real steps and her lantern is a real light with shadows. Two viewports: behind her and in front of her. Three nights of the same room (`hour()`), then a shadow puzzle.
- `Actor.gd`: a figure: sheet, normal map (its blue channel marks what shines by itself, the eyes), scarf (`Cloth`), the dark that leaks out of the face (`Aura`), the lantern. `INSTEAD` says what to do when a figure never learned a movement. `wear()` changes Margaux's outfit and unloads the others.
- Camera (`World.watch`): a point with a dead zone, look-ahead only when she really runs, steady height through a jump, a spring without overshoot, zoom from the fight and the room.
- `Main.settle()`: every fade, door, cutscene and fall waits here until she stands on the ground in a real pose, the camera has arrived and frames come on time. Use it for any new transition.
- `Medic.gd`: the watchdog. Repairs a stuck moment, slow time, lost controls, dark screen, a body in a wall, a fight without enemies; prints `REPAIR ...`. The save keeps a second copy (`save.json.bak`).
- `QTE.gd`: the slow grey moment (tap, hold, swipe). Used for grabs, throwing a blow back (`Shade.riposte`, at most every 24 s), the last enemy of an ambush (`Shade.execute`), the chase, the Keeper's reach and wounds. Keep it rare.
- `Snd.gd`: `at()` puts a sound into a 3D space in front of the listener (stereo, headphones, surround); far sounds go through the `Far` bus; `SPACE` holds echo and second layer (`bed_*.ogg`, made by `beds.py`) of every area.
- `Keeper.gd`: `struck()` weighs a blow by when it lands (`opening()`, `telling()`), counts `anger` against hammering and answers with `shrug`. He freezes and lurches, speaks with the sister's voice (`VOICE`), gets longer and darker with each wound (`gloom`), sends a false Élodie (`Lure`), long arm (`reach`, `seize`). Wounds stay after a death (`khp`, `lhp`), and he eases off after each defeat (`mercy` from `kd`, `ld`).
- `Dread.gd`: voices with a place (`SAY`), figures on the rim of the picture (`Rim`), rooms and writing that change unseen, the loop in the Dark, humming that stops, the low tone that cuts out (`silence`). `Story.MEM2` and `G.LATER` rewrite the journal and the bag after the silver feather. Memories belong to places (`Story.MEM` is keyed by the id of the light), so nothing is remembered too early.
- `Hunt.gd`: the moon's gaze and its cover list, ambush arenas, traps, falling stones, hauntings. `Cistern.gd`: the Drowned Stair. `Deep.gd`: the Dark (flare lights the level through `reveal`), the Red House, `Bird`. `Shade.gd`: all enemies.
- `Q.gd`: the six picture levels (Battery, Low, Medium, High, Ultra, Extreme). One table says what each level does; ask `Q.v("rays")`, or in a shader `#if LQ >= 3` (needs the four lines with `#ifndef LQ` at its top; `FX.shader` writes the level in). The level is `G.cfg.quality` 0..5, the pictures a second `G.cfg.fps` (30, 60, 120); change them only through `Main.set_quality()` and `Main.set_fps()`. Old settings files are translated by `Q.migrate()`.
- `Stream.gd`: pictures come and go. `FX.tex(name)` returns an empty shell with the right size; its pixels are read in a second thread when the camera comes near something that uses it (`at`, `doors`), and are given back when the memory of the level is full. Nothing has to be registered: `scan()` finds by itself which node needs what. A big picture asked for in the middle of the game appears a moment later; use `Stream.I.want([names])` some time before.
  A picture that can not be read is never "ready": three tries with a pause in between, then a smaller part of the same file, then what nobody would call wrong (the same face, calm; another piece of earth), at the very end a drawn dark shape, so an enemy or a plank is never invisible. `--test=stream` damages files on purpose. How much is sent to the graphics chip in a frame follows from the time the last megabytes took (12 % of a frame); a very large picture comes small first and whole when she stands still. `Stream.real()` is what the chip holds in all, `weigh()` gives memory back when the phone runs low. `report()` tells how many pictures came in time.
  The masters are packed as ASTC 4x4 and stay so (`source/test/compress.gd`, Margaux: colour 41.7 dB, outline 33.0 dB, relief 1.9 degrees off). ETC2 needs the same memory and bends the relief four times as much (7.9 degrees), ASTC 8x8 needs a quarter and loses the outline (22.4 dB). The two lowest levels read the halved copy out of the same file.
- `Cool.gd`: the long evening ("Keep it cool" in the settings). It looks at the time of every frame of real play (middle, 95 of 100, share that came late) and at the heat where Android tells it, makes the picture softer step by step, then one level lower behind the next curtain, then steady thirty, and gives everything back after a rest. Never saved. Off as soon as a level is chosen by hand; only when the game itself chose the level does it learn from an evening. 120 pictures a second are offered only after five seconds of play have shown that this phone holds them. `--test=cool`.
- `Rooms.gd`: places that are put up only when she comes near (the 3D castle), and rest for everything that stands in another part of the world (no thinking, no physics, nothing drawn). New heavy places: `rooms.add(zone, up, down)`.
- `Main.settle()` begins with `arrive()`: it waits until the place and its pictures are there. If that takes longer than a third of a second it opens the loading scene (`Main.loader`, may be null).
- `Main.background()`: phone put away or window left: saved, silent, nothing drawn, no time passes; the game comes back in the menu. Under an open menu the world is not drawn and the phone rests at 30 pictures a second.
- `Attic.gd`: the room she wakes in. `Cine.gd` + `Pics.gd`: the cutscenes, films from `project/clip`. `Epilogue.gd`: credits, television, letter, last moon; it wipes the save, sets `G.cfg.ended` and quits, and the title screen then offers the letter. `World.last_fight()`: the second fight, zone `black` held by `zlock`.
- `Story.gd`: every talk is a function of what has happened. Each person has a voice and a want (see the head of the file), and every talk ends with the next step (`v_next`, `b_next`, `c_next`), which they say again when asked again.
- `Goals.gd`: the line in the corner. It is worked out from flags, zone and position each time it is asked for, so it cannot be stale; at most about nine words. New flags or puzzles need a line there. `--pilot` prints `GOAL [zone x] line` whenever it changes.
- Choices that come back: Vautrin's lantern (`v_up`: light returns faster and the Keeper knows her face; `v_down`: the moon needs longer to find her), Bastien's minute (`b_stay`: the first lamp burns, three matches in the bag that refill the lantern, one more line on his page), Madame Corbeau's question (`c_up`: a flare lasts longer in the Dark and her words return under the ice; `thread`: catches one fatal fall), the hands in the dark (`G.d.choice`: the Keeper's first line in the last fight).
- `Traces.gd`: nine small things nobody has to look at.
- `Road.refresh()`: body, sheet, last lamp, straw man and the "Speak" sign follow the flag `wood_in` the moment it changes.
- `--do=words` measures every line, goal, hint, memory and page against its place and prints FAIL for what does not fit; with a picture driver it also photographs the longest lines.
- Story truth: Margaux (16) drowned saving Élodie (13) and fell back as a soul. Élodie breaks the ice on the ninth night and dies holding her. The village rings nine when the lake takes somebody, and a soul has nine nights. It happened before: the drowned village under the crypt had a red moon too. There is only one lantern: Élodie carries it, Margaux carries its light. The box they buried held only the white dress. Black lake water runs off Margaux (`Drip.gd`); others see it, she does not, and the Keeper names it at the end. Mother lies in the crypt with her moth. Nobody wears a mask: faces are put away into the dark under hats, and what the lake offers is that dark. Words stay simple.
- The moon in the text: white in memories and in Élodie's paintings, white in the hole until she goes under, then red and still for nine nights, white and moving again after the last picture. Nobody explains it and nobody says "blood moon".
- `Loader.gd`: the scene between two places. `await loader.open("crypt", progress)` returns when the old place is covered, `await loader.close()` waits for the red thread and lets the scene thin into the world. `Main.wipe()` opens it whenever a door leads to another place, `on_death()` shows the water. Pictures: `source/art/loadscenes.py` (the baker) and `loadplaces.py` (sixteen compositions, one function each) write `tex/ls_*` and `data/loadscenes.json`; every place has one thing that swings and one that is gone when you look again (`extra('swing'|'gone')`). Layers called `tex/load_<place>_0..n.webp` are used instead when they exist. After baking: import, `python loadscenes.py --set`, import.
- Settings of the interface live in `UI.CONF` (`bright sharp text_scale ui_scale btn btn_a tap_ms fps reach lefty`). `UI.z(n)` is a letter size in the size the player asked for; `UI.read(n, millimetres)` is the same for sentences that are read while playing: never smaller than so many millimetres on the real glass (`UI.mm`, from the density of the screen). `UI.cutout()` is what the camera hole and round corners take away on each side; `Hud` looks again twice a second, because turning the phone round changes nothing else. `Hud.HOME` holds the places of the buttons from the corner, `reach` moves them in, `lefty` mirrors them and the stick. `Menu.look()` lets the menu step aside so a setting can be judged on the game.
- `TitleFilm.gd`: the title is a film (`clip/title.ogv`) shown inside the world's own picture, with fog and snow of the game before it; without the film, or when a phone cannot play it, the living scene of `Stage.build_title()` stands there (`--living` shows it, `--film=NAME` any other film).
- `--test=reach` (`TestReach.gd`): six shapes of phone, camera holes on either side, both hands, near and far from the corner; every button is touched where it is drawn, letters are measured in millimetres, and the phone is folded under two thumbs.
- `UiShots.gd` (`--ui=load:crypt:1.4`, `title`, `set:pic`, `game:hud`, `stress`): pictures of every screen, and a test that opens the menu in every kind of moment and prints UI OK or UI FAIL.
- Missing art never breaks the game: `FX.tex` returns a blank and logs `missing art: name` once.

## Checking it
- `godot --headless --fixed-fps 60 --path project -- --pilot` plays from the first step to the credits with real button presses and logs every fight, death and stall. `--from=crypt|cistern|wood|chapel|spirit|castle|cliff|lake` starts later, `--skill=.45` plays like a slow thumb.
- `--wrong=monkey --secs=400 --seed=3 [--from=wood]` plays with random hands and prints `BROKEN` when a rule of the world breaks (an area without its key, outside a fight, inside stone, below the world). `--wrong=mash`, `--wrong=pogo` and `--wrong=corner` try to beat the Keeper the cheap way; they must lose. Run them after every change to fights, gates or movement (`Wrong.gd`, not part of the exported game).
- `-- --bot --fast --at=900,28040:-4` saves screenshots to `user://shots`; `--do=gaze|siege|strike` stages a moment, `--do=cine:memory1` photographs a cutscene, `--do=clean` hides the HUD, `--do=blows[:one,heavy]`, `--do=keeper`, `--do=dread`, `--do=last`, `--do=ui:menu_set:pic,qte_any,dlg_wake` stage fights and screens, `--do=touch` puts real fingers on every control and prints OK or FAIL (part of the build), `--do=audit` lists every prop whose foot does not reach the ground. `--bot --probe[=village,keep]` prints time, memory, nodes and draw calls while loading and in every place, `--levels` with it tries every pair of picture levels. `--bot` answers dialogue and puzzles by itself.

## Art, and how every asset was made
Python 3.11 with `numpy opencv-python skia-python numba fonttools scipy` is enough for everything under `toon`; `bpy` (Blender as a Python package) for the scenery.

- **Characters** (`source/art/toon`): no body model and no 3D program at run time. `skel.npz` holds the joints of 78 movements from the Quaternius Universal Animation Library 1 and 2 (CC0), written once by `skel.py`. `core.py` bends them to our proportions, builds limbs, cloth and hair as shapes for each frame, rasterises them with its own depth buffer, shades them in hard steps and inks them. `cast.py` is the wardrobe: one class per figure. `acts.py` says which movement each figure uses, how many drawings, how it leans and where the hair goes. `build.py NAME` or `build.py all` writes `tex/ch_NAME.png`, `_n.png`, `data/ch_NAME.json` (two minutes per figure). `t.py out.png margaux:run:4 shade:idle:0` previews single drawings.
- `portrait3.py` the faces in conversations, `scenes.py` the people in the painted cutscenes, `icon3.py` icon, `logo.py` title lettering, `props.py` bodies, hands, the sheet, `book.py` the book, `button.py` the download button. They all use the same figures, so a change in `cast.py` changes everything.
- **Films** (`project/clip/*.ogv`, the cutscenes, the picture behind the title of a finished game, the Keeper's two turns): real 3D scenes in Blender, `source/art/bl`. `shots.py`, `shots2.py`, `shots3.py` hold one class per film (`build` the place, `step` the moment, `camera`, `post` the air); `set3.py` ground, snow, grass, trees, firs, figures and how they move through a shot (`Take`, `pose`, `ik`, `grip`); `town.py` houses, stone angels (`setangel`, shapes from `angel.py`), old stones, snow drifts against their feet (`drift`), lanterns; `places.py` the loading pictures `tex/load_<place>_n.webp`, one render for every depth band; `drift.py` hair and cloth in water; `air.py` everything between the things and the lens, calculated from the depth of the picture: fog, light shafts cut by a shadow picture, sky, moon, snow, dust, bubbles, glow. It has no noise, so it never flickers. No figure is ever pasted in. Rendering happens on the build machines (`job.json`: `{"shots":["s_bed"],"shards":18,"res":[1280,720],"spp":22}` for a film, `{"shots":[],"test":{"s_bed":[2,10]},"shards":2,...}` for stills at those seconds); Blender draws every 2nd to 4th picture (`every`), the ones between are carried along the optical flow, fog and snow are calculated for all 24 a second. `DRY=1 python shots.py s_bed 3` runs all the Python without rendering. Frames become films with `ffmpeg -framerate 24 -i %05d.jpg -c:v libtheora -q:v 9 -g 48`; `s_last` and `title` go round (their last two seconds are melted into the first: `xfade` of the clip without its first 48 pictures with those 48). `Pics.gd` plays them, holds the last frame while the words need it, and shows one frame of it (`tex/still_NAME.webp`) when a film is missing or cannot be decoded. Set textures: Poly Haven, CC0 (`bl/set`).
- **Scenery**: 3D models from Poly Haven (CC0, fetched by `ph.py`), rendered from the side in Blender Cycles by `env.py`, `env2.py`, `env3.py`, `hd.py` to colour, normal and glow maps, packed by `envpack.py`. `softfg.py` bakes the blurred foreground, `footprint.py` finds where a prop touches the ground.
- **Castle**: Poly Haven models and textures in `m3` and `tex3`, geometry built in code by `Keep.gd`, glass windows by `glass3.py`, the two stone girls by `statue.py`. `tex3set.py` sets their import options.
- **Illustrated 2D** (landscapes of the cutscenes, paper, interface signs): `draw.py`.
- **Sound and music**: synthesised with numpy in `sfx.py`, `sfx2.py`, `sfx3.py`, `beds.py`, `voices.py`, `music.py`, `music2.py`; a few basic hits from the SFXMint set (CC0).
- After new pictures: import once, `python3 source/art/texset.py` (compression), import again, commit the `.import` files too.

| Asset | Source | Licence |
|---|---|---|
| Characters, portraits, cutscene pictures, icon, lettering, interface | made for this game by the scripts above | belongs to the owner |
| Skeleton motion | Quaternius, Universal Animation Library 1 and 2 | CC0 |
| Models and textures of scenery and castle | Poly Haven | CC0 |
| Moon map | NASA Scientific Visualization Studio | public domain |
| Fonts | Cormorant Garamond, EB Garamond | OFL |
| Music and most sounds | made for this game | belongs to the owner |
| Some basic sounds | GAME STUDIO DEV KIT, SFXMint | CC0 |

## Building the APK
Raise the version in `BUILD` and push: the workflow checks the game, exports it and publishes a pre-release (a full release from `main`). Every build also replaces the file behind the fixed address `releases/download/newest/MaSoeurLaLune.apk`, the one the README button uses. Without sign-in it only opens while the repository is public.

## Not verified
Nothing here has run on a real phone yet: frame rate, heat, touch feel and vibration need a device.

## Signing
A phone only accepts an update signed with the same key as the installed app.

- The build looks for three repository secrets: `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`. If they exist, it signs with that key.
- If they do not exist it falls back to `source/ci-test.keystore`. That key is public. It is good for testing and must never be used for a store release: anybody could sign a file that installs over a test build.
- `source/new_key.sh` makes a private key and prints the three values to paste. Keep the file and the password somewhere safe; without them no update is possible.
- The first build with a new key cannot update an app signed with the old one: remove the app once, then install.
