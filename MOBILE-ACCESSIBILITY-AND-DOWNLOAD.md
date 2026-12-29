# Mobile accessibility and compact-download pass

Build candidate, not a published Android update. The original game, narrative,
player atlases and source art are retained.

## Gameplay and performance

- The post-bell route still requires the authored feather/spirit/castle story.
  The return cliff has a visible Climb interaction on mobile, with grounded
  entry, collision-validated landing and checkpoint-safe recovery. No story skip.
- The rooftop wind puzzle marks its exact sheltered side, restores enough
  lantern charge there and makes the next action clear.
- Mobile boss cues reuse the luminous control arrow style, with musical pulse,
  explicit swipe direction and a forgiving gesture. Successful ordinary enemy
  escapes kill their attacker, stale spawn/death effects are cleaned up, and
  nearby enemies maintain a modest same-ground gap.
- Highlighted quest phrases preserve the original dialogue. Ambient regional
  music uses equal-power crossfades and a seven-second rest after a track ends;
  scripted music and the Keeper's beat-clock retain immediate transitions.
- Android 10 (API 29) export target; older API paths do not call the Android 11
  display-rate API. Android 10 defaults to Potato, and unknown/A55 GPUs start
  conservatively. Users can still raise quality. Weak title effects are reduced.
- The candidate limits four audited distant parallax sheets, stores 166
  loading/fallback stills without VRAM-format bloat, and limits 35 explicitly
  named environment normal/PBR maps. A real framebuffer gate is required
  before reducing the eligible NPC and 21 baked room atlas pages; logical
  dimensions and authored frame coordinates are restored. All player atlases
  remain unmodified. The official source has 3,934 frame rectangles across 11
  characters and 12 pages; the intentionally half-resolution normal atlases
  are verified, not resized.

## Download and updates

The signed candidate measures the **actual APK** against the 1,000,000,000-byte initial
download target. If the measure exceeds that limit it reports the measured
size and blocks draft publication as a compact build. The published
4.1.2 APK remains 2,021,819,656 bytes. Four background reductions alone are not
a guarantee of reaching the target. Keep the player quality and gameplay
truth first. Additional reductions must be based on measured APK entries,
validated visual parity and safe, version-pinned optional high-quality packs.
The user's existing progress must not be destroyed by an optimization.

Automatic checks use small release metadata requests on the title only;
ten-minute intervals (two-minute retry if offline). No APK is silently
downloaded over mobile data. The user can see the size before consenting.
The updater uses Android's installer and shows a matching bundled patch
summary in the game's own menu; the player can dismiss it with ×. Android
controls stopping the old process, installation and launching the installed
version. The app does not silently install an APK or force a relaunch, and
does not yet implement binary deltas.

## Android release identity

The official 4.1.2 build was identified from
[its successful CI job](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52087458989/job/161058127528):
package `com.vc351.masoeurlalune`, versionCode 135, minSdk 30,
SHA-256 signer
`58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81`.
The workflow logged that no private release key was configured and used the
public repository test keystore. Its certificate independently matches the
published signing fingerprint. Do not treat that publicly exposed key as a
production trust root.

No stable update should be published with that key. A new private release
signer has been securely provisioned in the owner's repository secrets, with
an encrypted owner-controlled recovery backup. Its public SHA-256 is
`ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204`.
Actual official Build Tools 35.0.0 verified an isolated synthetic v3 lineage
with a new signer on API 29–36 and rejected an old-only signer. For production,
an Android v3 proof-of-rotation migration
from the old public signer would require a security review and actual upgrades
on API 29, 30 and modern devices (including rejection of a competing legacy
signature after rotation); the old key's exposure cannot be undone for
unmigrated installs. A new separate package may instead require save migration.
Do not tell users to uninstall an existing game or promise save preservation
before that transition is validated.

The isolated preview uses a distinct package ID
`com.vc351.masoeurlalune.preview`, an ephemeral non-production signer and
an explicit `mobile_preview` feature that disables public updates. It cannot
replace the installed game, does not modify Latest and never uses release
secrets. Android device testing and a secure release migration are mandatory.

## Development reference

[Game Studio Dev Kit integration](GAME-STUDIO-INTEGRATION.md) pins the
reviewed public development kit as an actual Git submodule outside the game
package. Its updates can be reviewed independently of the mobile release.

## Executed source evidence

The integrated Godot 4.8 source suite passed 506 assertions (57 updater,
12 settings, 30 transitions, 97 puzzle, 12 lantern, 11 camera presentation,
17 quest guidance, 31 audio-blend, 126 input/stairs/cliff/wind, 10 thermal,
22 swipe, 11 ending, 17 hardware and 53 combat readability). Python release
identity, decoration, package size, atlas and staging regression tests passed.
The full art header audit was also executed against the source: all 3,934
authored frame rectangles fit. This is not an Android install/FPS/size result.

## Optional scenery download

The four original background PNGs are already hosted at an immutable commit
in this public repository. Together they are 5,672,746 bytes. The Picture
settings on Android's title offer explicit Download/Cancel, progress and
retry of missing files only. The player sees the byte budget and consents,
including potential cellular data use. Each file has an embedded SHA-256,
exact byte length, dimensions and PNG format; no redirects, executable PCKs
or archive extraction. A fully verified pack is decoded on a bounded worker,
with one upload per loading frame, and only used on the next High, Ultra or
Extreme game start. Missing, invalid or incomplete images fall back to the
bundled background. Existing player assets are untouched. See
[MOBILE-HD-BACKGROUNDS.md](MOBILE-HD-BACKGROUNDS.md) for pack checks.

## Arabic localization

English source text and logic IDs remain unchanged. The language setting
selects English or Arabic; it persists in settings rather than altering
game controls or menu placement. Arabic dialogue, letter puzzles, ending,
credits, loading and menus use the bundled Amiri typeface (SIL OFL) with
shaped, measured RTL text. Source catalogs contain 670 narrative and 757 UI
keys, with 622 verified narrative source keys and 338 verified direct UI
keys, plus format checks. The full geometry suite passed 155 assertions,
and the language runtime passed 31; the existing 506 source regression
checks still passed. Unsupported or missing keys safely retain their English
text. Full interactive Arabic gameplay on actual phones remains unverified.

The secure candidate workflow builds the complete app with original package
identity, verifies the rotated private signer and its restricted embedded
legacy lineage, verifies all source/presentation gates and actual APK size,
and retains only a nonpublic draft if the APK is below 1,000,000,000 bytes.
It never replaces the last published release automatically.
