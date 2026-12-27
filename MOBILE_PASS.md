# MOBILE QUALITY PASS (the owner's words, 26 Dec 2026)
Continue from the existing Godot 4.6 project. Preserve the complete story, original Gothic art, 2.5D composition, combat, puzzles, saves and existing six quality presets. Do not restart the game or downgrade the source artwork.
1. Fix the Main.gd / post.gdshader motion-blur uniform mismatch (mb vs mblur), and audit all shader parameters and quality-tier switches. Keep blur optional.
2. Harden Stream.gd: never mark failed texture reads as ready. Add bounded retries, verified fallback assets, reliable prefetch, measured upload budgets and true resource-memory monitoring. Keep high-resolution masters and protect alpha/normal-map quality when evaluating ASTC/ETC2 variants.
3. Profile the dual 3D castle viewports, lighting, shadows, transparency and fullscreen post-processing. Reduce wasted passes first; preserve foreground depth and the character silhouette.
4. Implement optional sustained-performance adaptation using thermal state and measured frame pacing. Respect manual quality settings. Target stable 60 FPS on proven capable devices and 30 FPS on weaker devices; offer 120 FPS only when measured.
5. Improve lantern lighting, contact shadows, local atmospheric depth, foreground branch occlusion, subtle parallax and physically plausible reflections. Keep the approved art direction and dry materials dry.
6. Test landscape ratios, notches, foldables, simultaneous touch inputs, configurable thumb reach, readable dialogue, vibration, pause/resume, calls, process recreation and save recovery.
7. Keep OpenGL Compatibility as the working baseline. Evaluate Godot Mobile/Vulkan only in a separate reversible branch and compare actual Android builds before adopting it.
8. Extend the current pilot, touch, probe and regression tests. Capture matching before/after screenshots and a motion clip. Measure cold boot, transitions, median/p95/p99 frame time, peak memory and sustained thermal behavior over a full 30-minute session on real Android devices. Label unavailable device tests as pending.
Do not publish a new APK until the existing gameplay and mobile validation gates pass. Continue the roadmap after the mobile quality pass.
Order of the owner before that: first the complete phone version, then the PC version.

## Gates for 4.1.0 (27 Dec 2026)
Everything here ran on computers without a phone. What needs a real phone is PENDING, not passed.

| Gate | Result |
|---|---|
| Whole game, start to credits | 6 of 6 automatic runs, skill 1 to .45, one with fingers on the glass, 29.6 to 32.7 min, 0 to 3 deaths, nobody stuck |
| Random hands (mill, crypt, castle, hidden road, lake, cliff; mash, pogo) | 0 rules broken |
| Touch, reach, fold and cut-outs, phone (calls, pauses) | 16, 45, 67, 52 ok, 0 failed |
| Doors, loading, rooms, inside, broken files | 236, 85, 92, 90 ok, 0 failed |
| Cutscenes, moments, title, Keeper, trail, edges, sound | 78, 384, 27, 103, 116, 136, 10 ok, 0 failed |
| 5 and 240 pictures a second | 23 and 23 ok |
| Adaptation to heat and slowness (simulated) | 16 ok |
| Two hours of play, memory | ends level: +40 MB after two hours, a cache that fills once. She touched stone from all sides for 3 frames once in the cistern; 93 more minutes there with other hands: never |
| Pictures of all seven 3D rooms | looked at, one by one |
| Frame rate, heat, battery, memory on a real phone | PENDING |
| A 30 minute session on a real phone | PENDING |
| The Windows build on a real PC | PENDING |
