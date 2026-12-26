# Roadmap

The game is complete: it has a beginning, an end and no "to be continued". Updates make it better, not longer for its own sake.

## Now: 4.1, the phone version finished
1. **Everything has depth.** Rooms are real 3D models (house, inn, attic, crypt, Red House are done; mill, hidden road and cistern follow). Outdoors every prop has side and top faces. Nothing floats, nothing is out of place.
2. **Films** instead of painted cutscenes, a film behind the title, a loading scene for every place.
3. **The mobile quality pass** (`MOBILE_PASS.md`): streaming that never shows a picture that failed, fewer wasted passes, optional adaptation to heat, light and air, every shape of phone, measured on the build machines and, where only a real phone can tell, marked as pending.
4. No new APK before every gate of `source/test/run.sh long` and `source/test/mobile.sh` is green.

## Next: 4.2, the PC version
The Windows build gets its own renderer (Forward+); the phone keeps OpenGL Compatibility.
- Light from an HDRI night sky, physically based materials with normal and roughness sheets (`setkit.py` writes them), contact shadows, depth of air, accurate reflections, cinematic tone mapping, quiet bloom, temporal anti-aliasing, motion blur by velocity. Applied to every object.
- Pictures from the same spot before and after. It goes on until the difference is obvious even on a phone screen. The way it plays does not change.

## Then: reach
- Languages: Arabic, French and Spanish texts. All text lives in `Story.gd`, `Words.gd`, `Goals.gd`, `G.gd`, `Epilogue.gd` and `Menu.gd`.
- Accessibility: a calmer mode for the slow moments, a warning screen for sensitive scenes that can be switched off.

## Google Play
- Everything in `PLAY_RELEASE.md`: private key, app bundle, asset packs, store page, rating, privacy policy.
- A closed test with at least a few different phones before the public release.

## Ideas, only if they serve the story
- A second look: after the ending, small things in the village are different.
- A boss fight you can repeat from the menu.
- A photo mode without the interface.
