# Handoff: Ma Sœur, la Lune

Read this first if you continue the game in another session.

## What the owner wants
One compact, finished 10 to 20 minute horror metroidvania for Android phones, in the spirit of modern side-view gothic action games, with original art and characters only. Real 3D scenery and characters seen from the side (pre-rendered 3D sprites with normal maps, lit live by the red moon), several depth planes, foreground objects that pass the camera and fade when they would hide the player, uneven ground, enterable buildings with upper floors, a dungeon, a boss, an open ending. Keep the story, UI and portraits. Target 60 fps on mobile, full screen on every ratio. Free (CC0) assets or code only, no AI images.

## How it works
- **`project/scripts/*.gd` is the only copy of the game code.** The compact copy in `source/scripts_src` is gone: the two had drifted apart and the shipped one was the older. After an edit run `source/art/build.sh /path/to/godot`; it repairs type inference and prints parse errors.
- World layout by x: village -9000..3500, wood 3500..6700, chapel 6700..8640, lake 8640..17000, crypt 19000..26000, Maison Aubert 26000..29500, inn 29500..33000, the Drowned Stair 33500..40600.
- Flow: street, watchman gives the house key, home, hearth (Moon Flare), Elodie's room (letter puzzle), three paintings, street ambush, cellar moon lock, crypt (weights, mirrors, Weeping Woman, Moth Step), Drowned Stair (thorn pits, two valves among the deaf, the twins, the flood), wood, chapel bells (double jump), graveyard ambush, cliff, lake chase, Keeper, ending.
- `Hunt.gd`: lantern swing, the moon's gaze and its cover list, ambush arenas, traps, falling stones, hauntings. `Cistern.gd`: the Drowned Stair. `Shade.gd`: all enemies.
- Missing art never breaks the game: `FX.tex` returns a blank and logs `missing art: name` once.

## Checking it
- `godot --headless --fixed-fps 60 --path project -- --pilot` plays from the first step to the credits with real button presses and logs every fight, death and stall. `--from=crypt|cistern|wood|chapel|cliff|lake` starts later, `--skill=.45` plays like a slow thumb.
- `-- --bot --fast --at=900,28040:-4` saves screenshots to `user://shots`; `--do=gaze|siege|strike` stages a moment. `--bot` answers dialogue and puzzles by itself.

## Art
- `source/art/env.py`, `env2.py`, `env3.py` render scenery from 3D models in Blender (colour, normal, emission), `rchar.py` the characters, `envpack.py` and `pack.py` pack them, `sfx2.py` synthesizes the newer sounds, `texset.py` sets texture compression. They expect a work folder at `/home/claude/work` with Poly Haven files fetched by `ph.py`; `pip install bpy` is enough, no Blender install needed.

## Building the APK
Raise the version in `BUILD` and push: the workflow checks the game, exports it and publishes a pre-release.

## Not verified
Nothing here has run on a real phone yet: frame rate, heat, touch feel and vibration need a device.

The Android signing key is private and is not in this repository. An update to an installed APK must be signed with the same key.
