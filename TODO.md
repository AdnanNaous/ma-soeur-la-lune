# To do

Open work, most important first. Remove a line when it is done and tested.

## Needs a person
- [ ] Play it on a real phone. Everything so far was tested by the automatic player and with pictures from a computer without a graphics card. Frame rate, heat, memory and a 30-minute session can only be measured there (hidden switch "measure", see `HANDOFF.md`).
- [ ] Decide the licence. There is none yet, which means: all rights reserved by default, but nobody is told so.
- [ ] Add the three signing secrets (see "Signing" in `HANDOFF.md`). Until then downloads are signed with the public test key.
- [ ] Delete the empty draft release "2.1.0" on the Releases page.

## Small faults, found by a reviewer on pull request #5 and confirmed in the code
- [ ] `Main.set_fps()` calls `cool.fresh_start()` but, unlike `set_quality()`, does not set `Q.ease = 0` and call `level()`. Whoever changes "Pictures a second" while the phone is cooling down keeps the lower picture until the quality is set again or the game restarts.
- [ ] `Cool.trial()` asks `screen() < 100` while the game itself has asked the phone for 60. A 120 Hz phone that obeys is then never tried at 120, and the choice never appears. Ask for the fast screen first, look a second later, or read the supported modes.

## Known limits
- [ ] The check of the outdoor places for anything flat or floating is not finished (village, wood, chapel, lake, cliff).
- [ ] The high-end PC version is not started (see "Where things stand" in `HANDOFF.md`).
- [ ] The cistern is still flat inside (a 3D model is begun in `sets.py`).
- [ ] The two layers of the 3D castle are drawn at 55 to 100 % of the screen resolution; check the front pillars on a large screen.
- [ ] Text is English only.
- [ ] The first start prepares every area behind the loading screen; on slow storage this can take more than half a minute.

## Would make it better
- [ ] More drawings for the talking animations of the people in the village.
- [ ] A few more events on the way through the wood.
