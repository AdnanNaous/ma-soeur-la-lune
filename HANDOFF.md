# Handoff: Ma Sœur, la Lune

Read this first if you continue the game in another session.

## What the owner wants
One compact, finished 10 to 20 minute horror metroidvania for Android phones, in the spirit of modern side-view gothic action games, with original art and characters only. Real 3D scenery and characters seen from the side (pre-rendered 3D sprites with normal maps, lit live by the red moon), several depth planes, foreground objects that pass the camera and fade when they would hide the player, uneven ground, enterable buildings with upper floors, a dungeon, a boss, an open ending. Keep the story, UI and portraits. Target 60 fps on mobile, full screen on every ratio. Free (CC0) assets or code only, no AI images.

## How it works
- Edit `source/scripts_src/*.gd` (compact one-line style). `source/art/build.sh` copies and expands them into `project/scripts/`; `source/art/fixinfer.py` repairs type inference and prints parse errors. The scripts contain absolute paths from the original workspace: change them to your clone.
- World layout by x: village -9000..3500, wood 3500..6700, chapel 6700..8640, lake 8640..17000, crypt 19000..26000, Maison Aubert 26000..29500, inn 29500..33000.
- Flow: street, watchman gives the house key, home, hearth (Moon Flare), Élodie's room (letter puzzle), three paintings, cellar moon lock, crypt (weights, mirrors, Weeping Woman, dash), wood, chapel bells (double jump), cliff, lake chase, Keeper, ending.
- Dev flags: `-- --bot` plays dialogue and puzzles by itself, `--intro` keeps the intro, `--at=900,2080` saves screenshots at those x positions.
- `source/art/env.py` renders the scenery from 3D models in Blender (colour, normal, emission), `rchar.py` the characters, `envpack.py` and `pack.py` pack them, `texset.py` sets texture compression.

## Unfinished at this snapshot
1. New interior and foreground art still rendering; until then those props are missing.
2. The restructured world compiles but has not been played from start to end.
3. Lighting pass, before and after screenshots, APK build.

The Android signing key is private and is not in this repository. An update to an installed APK must be signed with the same key.
