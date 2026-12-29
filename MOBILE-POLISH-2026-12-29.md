# Ma Sœur, la Lune — Mobile polish candidate

**Not a published release.** This is an incremental source candidate on top of
the transition and updater branches. It preserves the existing Godot project,
story, save format, characters, map, and approved stable 4.1.2 APK.
The user-facing patch notes are intentionally marked UNRELEASED until a tested,
signed package with a new BUILD version is ready.

## Changes in source

- **Region transitions and rendering:** Mobile room construction yields after
  a 10 ms work budget instead of 24 ms behind the curtain (not a hard upper
  bound on expensive individual work). Stream workers and upload budgets are
  memory-pressure-aware; frame measurements are accumulated without scanning
  the whole sample window each frame, reset after loading and pauses, and
  bounded. Loading uses a native lightweight card on lower/pressured devices.
- **Camera presentation:** For mobile, point-light candidates are selected against
  the current two-dimensional camera rectangle and their actual light radius.
  Budget only visible decorative lights; preserve on-screen interaction/rest/
  puzzle lights. No stale prior-frame threshold at doors or fast turns. Hidden
  foreground art skips unnecessary fade updates; it reappears using current
  camera bounds and a conservative overlap margin. Logical enemies, collision,
  triggers, story timers and near-camera prefetch remain independent of render
  visibility. The existing Stream requests nearby cells and bounded predictive
  residency, not only pixels currently visible.
- **Controls:** Fresh finger ownership, unlock/pause cleanup, buffered short
  jump taps, repeated-flare throttling before spending resources or spawning
  effects, and collision-validated recovery to authored stair landings in
  both directions. Recovery refuses an obstructed landing.
- **Combat presentation:** The mobile lantern retains the real animated prop
  and hit reach/timing; the wide slash is replaced by short light trails.
  Blood particles/decals are bounded and fade, mobile defeated shades dissolve
  rather than spawning severed body objects, and abandoned spawn beams are
  cleaned up on reset/death. Desktop combat presentation remains unchanged.
- **Puzzles:** One forgiving three-note response, with correct progress kept
  on mistakes and no explicit wrong-answer enemy wave. The shadow puzzle
  suppresses the obstructing foreground eye while solving, restores the
  relevant cart light when supported, and provides directional text feedback
  independently of quality settings. Existing puzzle flags are unchanged.
- **Ending and action:** Mobile rhythm and generic QTE use fresh directional
  swipes instead of precise beat timing. Wrong directions do not take progress
  away. The final letter comes before the mobile credits, is fully readable
  and scrollable, and can be closed at the player's pace. Credits are shorter
  and skippable; the final hold is shorter. Desktop timing and authored text
  remain intact.
- **Visual theme:** Reviewed the actual cross, angel and casket textures.
  Swapped explicitly reviewed decorative props for existing neutral stones,
  rubble and pillars. Preserved the ending reveal with a moon-marked memorial
  and Margaux's red scarf; rest-point prompts use neutral fantasy language.
  The ten unused named textures are excluded from the Android export, not
  deleted from the original source. Other baked scenes and 3D decoration
  still require visual inspection.
- **Settings and updater:** Recoverable atomic settings writes with a bounded
  reader, last-good backup and unchanged-write avoidance. The Android title
  checks the latest published stable APK; the next actually installed version
  shows its matching bundled change summary. No forced install, no downgrade,
  no test keys for public APKs, no stale mutable prerelease download pointer.
  The release gate checks package ID, versionName, increasing versionCode,
  ARM64 ABI and pinned previous signing certificate; publish only after the
  exact asset is uploaded and its SHA-256/size match.

- **Mobile guidance:** A small, optional screen-space gold halo identifies only
  the active, visible, named interaction in the current location. It checks the
  real interaction predicate, leaves hidden puzzles unmarked, hides in combat,
  dialogue and timed actions, and consumes no world-light budget. Both mobile
  timed-action interfaces now show a fixed, high-contrast arrow, explicit
  SWIPE direction, swipe-anywhere instruction and progress instead of a
  shrinking timing indicator. A wrong gesture can be retried; desktop rhythm
  remains unchanged. Full-device UI readability still requires visual testing.

## Verified source regression evidence

Godot 4.8 headless source-only suite, no complete game art download:

| Checks | Passed |
| --- | ---: |
| Official release metadata parser / updater | 49 |
| Recoverable settings store | 12 |
| Transition budgets | 30 |
| Puzzle rules | 97 |
| Lantern effects limits | 12 |
| Current-camera presentation rules | 11 |
| Real production input/player classes and authored stair colliders | 96 |
| Frame sampling | 10 |
| Mobile swipe states | 22 |
| Ending boundaries | 11 |
| Context-safe quest marker rules | 17 |
| **Total Godot assertions** | **367** |

Python tests cover release identity negatives, neutral decoration references,
and APK size reporting. The tests are shipped as source, not included in
the Android or Windows game package. The CI uses the project's Godot 4.6.3
to rerun this suite prior to export; that exact engine's release workflow
has not been executed here. This is not a benchmark or a full-playthrough
claim.

Run the source suite:
```sh
GODOT=godot bash source/test/run-mobile-source-checks.sh
```

## Pinned Studio Research Lab route

Applied principles from the owner's public [GAME-STUDIO-DEV-KIT Research Lab,
commit 499326d](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/tree/499326dbbcd19cff8725405a36b45aa19f46b288/research):
[streaming and persistent world](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/blob/499326dbbcd19cff8725405a36b45aa19f46b288/research/STREAMING-WORLD.md),
[embodied motion](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/blob/499326dbbcd19cff8725405a36b45aa19f46b288/research/EMBODIED-MOTION.md),
[native game UI](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/blob/499326dbbcd19cff8725405a36b45aa19f46b288/research/NATIVE-GAME-UI.md),
[resource management](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/blob/499326dbbcd19cff8725405a36b45aa19f46b288/RESOURCE-MANAGEMENT.md),
and [small-agent protocol](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT/blob/499326dbbcd19cff8725405a36b45aa19f46b288/SMALL-AGENT-PROTOCOL.md).
No educational fixtures, duplicate assets or engine changes are imported into the game.
The current-camera presentation test covers two-axis light culling, protected essential
lights, radius overlap, stable ties, rapid camera relocation, and unchanged logical data.
Visibility rules are not evidence of measured FPS; profile the actual game as above.

## Size audit and next build

The current published Android APK is **2,021,819,656 bytes**. Git tree blob
sizes (source files, NOT resulting imported APK size):

| Source group | Approx. decimal MB |
| --- | ---: |
| Textures (including character atlas source ~397 MB) | 768 |
| Cinematic video | 94 |
| Baked set scenes | 80 |
| 3D textures | 45 |
| Models | 32 |
| Audio | 29 |

The actual packaged texture sizes may differ greatly due to ASTC/ETC2 and
mipmaps. Do **not** rescale character atlas source sheets blindly: their
frame rectangles, skeletal offsets and texture overrides use authored sizes.
The source exclusions remove ~5.2 MB of reviewed unused PNG source plus
whatever the Android import would otherwise package; no measured new APK
size yet. The workflow now writes a small actual ZIP-entry size report
without extracting files. Use it to measure and compare any future lower
resolution/quality or shorter video export candidate. Keep original art
and audio, prefer safe Android-specific derived variants, and measure
actual GPU/quality/level parity on devices before switching the default.
The user's 0.5–1 GB goal remains a target, not a verified reduction.

## Gate before delivery to players

1. Verify the original signing certificate and versionCode from the actual
   installed 4.1.2 package; configure CI's non-secret identity variables with
   those verified values, never guessing the signer or changing the app ID.
2. Set a new version and replace UNRELEASED notes with only tested changes.
3. Build using Godot 4.6.3 and the original signing identity. Review the
   package size report, verify APK contents/ABI/signature and all CI play tests.
4. On Galaxy A55 and another real Android phone, perform cold boot, repeated
   zone transitions and fast movement/turns, repeated jumps and flare,
   all stairs, touch release after pause, puzzle visibility at Battery/Low,
   boss swipes, letter and credits, save recovery, 30-minute thermal and
   frame-time measurements, and installation over 4.1.2 without uninstall.
5. For the known A55 black screen, collect the actual transition log
   (destination, adapter, memory pressure, pending data). The existing
   watchdog may still expose an unready room; do not assert a universal
   fix until reproduced and validated. Keep the old working release
   available, use a verified retry/recovery design for failures.
6. Only then advance the stable download. The updater checks on opening
   the title and provides a versioned full APK download with Android
   installation consent; it does not currently implement binary deltas or
   background push alerts. Efficient signed asset/differential patches
   require a separate update channel and complete end-to-end tests.

A native Windows port, deeper animation/art revisions, and an exactly
20-minute replayable experience remain later work, not claimed completed.
