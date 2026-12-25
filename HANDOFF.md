# Handoff: Ma Sœur, la Lune

Read this first if you continue the game in another session.

## What the owner wants
One finished horror metroidvania of 20 minutes or more for Android flagship phones, in the spirit of modern side-view gothic action games, with original art and characters only. Real 3D scenery and characters seen from the side (pre-rendered 3D sprites with normal maps, lit live by the red moon), several depth planes, foreground objects that pass the camera and fade when they would hide the player, uneven ground, enterable buildings with upper floors, a dungeon, a boss, an open ending. Heavy is fine: never cut the picture for speed, a game of several gigabytes is acceptable. Full screen on every ratio, foldables included. Free (CC0) assets or code only, no AI images: portraits, cutscene pictures and the icon are drawn by `draw.py`. No stats, no skill tree, no map; shrines give the skills.

## Look (decided from the owner's notes, keep to it)
- Nothing floats. Foreground weeds and graves stand in earth banks (`bank()`, `root()`, `seat()`), branches and chains hang from the top of the frame (`hang()`), platforms have posts, columns or chains, a light without a lantern has no visible orb (`lamp_light(..., false)`).
- No dark slab may cross the picture: a near object must read as what it is, or stay out.
- Cold blue and grey. Red belongs to the moon, blood and danger. Blood on the lens is rare and fades.
- Materials show relief: `lit.gdshader` takes raking light from the normal maps; `mist.gdshader` rolls ground mist round her; `WallShadow` and `FoeShadow` throw moving shadows in rooms.
- Lettering is quiet: pale, small, no shouting capitals.
- Buttons and signs have no rings, outlines or strong colour: faint mist at rest, moonlight while pressed (`UI.aura_c`, `UI.icon`, `UI.dot`, `UI.ray`). Menu and settings are words on the dark with a painting behind them (`Menu.gd`).
- Psychological horror, no jump scares and no stingers (`Snd.SOFT` turns the old one into a slow swell). Fear comes from things that are a little wrong: `Dread.gd`.
- Rooms need a second depth: `nook()` opens a wall onto another room that moves with parallax.

## How it works
- **`project/scripts/*.gd` is the only copy of the game code.** The compact copy in `source/scripts_src` is gone: the two had drifted apart and the shipped one was the older. After an edit run `source/art/build.sh /path/to/godot`; it repairs type inference and prints parse errors.
- World layout by x: village -9000..3500, wood 3500..6700, chapel 6700..8640, lake 8640..17000, crypt 19000..26000, Maison Aubert 26000..29500, inn 29500..33000, the Drowned Stair 33500..40600, her bedroom 41500..44500, the Dark 45500..50500, the Red House 51500..55440, its roof 55440..58500.
- Flow: street, watchman gives the house key, home, hearth (Moon Flare), Elodie's room (letter puzzle), hide and seek (`Seek.gd`), three paintings, street ambush, cellar moon lock, crypt (weights, mirrors, Weeping Woman, Moth Step), Drowned Stair (thorn pits, two valves among the deaf, the twins, the flood), wood, the funeral (`Dread.Walkers`), chapel bells (double jump), the Dark, the Red House and its roof, graveyard ambush, cliff, lake chase, Keeper, ending.
- `Blade.gd`: the table of every blow (`MV`: time, reach, weight, arc, sound), impact by material (flesh, bone, spirit, stone), pieces with physics (`Bits`), charge, shockwave. `Player.strikes()` picks the blow: tap chain, hold = heavy, up + tap = lift, in the air, down + tap in the air = fall, out of the Moth Step = thrust.
- `QTE.gd`: the slow grey moment (tap, hold, swipe). Used for grabs, throwing a blow back (`Shade.riposte`, at most every 24 s), the last enemy of an ambush (`Shade.execute`), the chase, the Keeper's reach and wounds. Keep it rare.
- `Keeper.gd`: freezes and lurches, speaks with the sister's voice (`VOICE`), gets longer and darker with each wound (`gloom`), sends a false Élodie (`Lure`), long arm (`reach`, `seize`). Wounds stay after a death (`khp`, `lhp`), and he eases off after each defeat (`mercy` from `kd`, `ld`).
- `Dread.gd`: voices with a place (`SAY`), figures on the rim of the picture (`Rim`), rooms and writing that change unseen, the loop in the Dark, humming that stops, the low tone that cuts out (`silence`). `Story.MEM2` and `G.LATER` rewrite the journal and the bag after the silver feather.
- `Hunt.gd`: the moon's gaze and its cover list, ambush arenas, traps, falling stones, hauntings. `Cistern.gd`: the Drowned Stair. `Deep.gd`: the Dark (flare lights the level through `reveal`), the Red House, `Bird`. `Shade.gd`: all enemies.
- `Attic.gd`: the room she wakes in. `Cine.gd` + `Pics.gd`: painted cutscenes (layers from `source/art/draw.py`). `Epilogue.gd`: credits, television, letter, last moon; it wipes the save, sets `G.cfg.ended` and quits, and the title screen then offers the letter. `World.last_fight()`: the second fight, zone `black` held by `zlock`.
- Story truth: Margaux drowned saving Élodie and fell back as a soul. Élodie breaks the ice on the ninth night and dies holding her. Words stay simple.
- Missing art never breaks the game: `FX.tex` returns a blank and logs `missing art: name` once.

## Checking it
- `godot --headless --fixed-fps 60 --path project -- --pilot` plays from the first step to the credits with real button presses and logs every fight, death and stall. `--from=crypt|cistern|wood|chapel|spirit|castle|cliff|lake` starts later, `--skill=.45` plays like a slow thumb.
- `-- --bot --fast --at=900,28040:-4` saves screenshots to `user://shots`; `--do=gaze|siege|strike` stages a moment, `--do=cine:memory1` photographs a cutscene, `--do=clean` hides the HUD, `--do=blows[:one,heavy]`, `--do=keeper`, `--do=dread`, `--do=last`, `--do=ui:menu_set:pic,qte_any,dlg_wake` stage fights and screens, `--do=touch` puts real fingers on every control and prints OK or FAIL (part of the build), `--do=audit` lists every prop whose foot does not reach the ground. `--bot` answers dialogue and puzzles by itself.

## Art
- `source/art/draw.py portraits|splash|paper|icons|glyphs` draws everything illustrated (needs `skia-python`). `music2.py` writes the letter's music.
- `source/art/env.py`, `env2.py`, `env3.py` render scenery from 3D models in Blender (colour, normal, emission), `rchar.py` the characters, `envpack.py` and `pack.py` pack them, `sfx2.py` and `sfx3.py` synthesize the newer sounds, `texset.py` sets texture compression. `hd.py` renders every scenery piece at 1.6 times the pixels with raking light, `glass.py` paints the mirror glass, `footprint.py` measures where each piece touches the ground, `softfg.py` bakes the blurred foreground copies. They expect a work folder at `/home/claude/work` with Poly Haven files fetched by `ph.py`; `pip install bpy` is enough, no Blender install needed.

## Building the APK
Raise the version in `BUILD` and push: the workflow checks the game, exports it and publishes a pre-release (a full release from `main`). Every build also replaces the file behind the fixed address `releases/download/newest/MaSoeurLaLune.apk`, the one the README button uses. Without sign-in it only opens while the repository is public.

## Not verified
Nothing here has run on a real phone yet: frame rate, heat, touch feel and vibration need a device.

The Android signing key is private and is not in this repository. An update to an installed APK must be signed with the same key.
