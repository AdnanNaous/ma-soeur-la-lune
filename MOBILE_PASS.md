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
