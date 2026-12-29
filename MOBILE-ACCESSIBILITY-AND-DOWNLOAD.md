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
- The preview limits only four explicitly audited distant parallax sheets.
  Authored dimensions are restored in geometry; character atlas frame metadata
  is unchanged. The official source has 3,934 frame rectangles across 11
  characters and 12 pages; the intentionally half-resolution normal atlases
  are verified, not resized.

## Download and updates

The preview measures the **actual APK** against the 1,000,000,000-byte initial
download target. If the measure exceeds that limit it reports the measured
size and blocks publication of the preview as a compact build. The published
4.1.2 APK remains 2,021,819,656 bytes. Four background reductions alone are not
a guarantee of reaching the target. Keep the player quality and gameplay
truth first. Additional reductions must be based on measured APK entries,
validated visual parity and safe, version-pinned optional high-quality packs.
The user's existing progress must not be destroyed by an optimization.

Automatic checks use small release metadata requests on the title only;
ten-minute intervals (two-minute retry if offline). No APK is silently
downloaded over mobile data. The user can see the size before consenting.
The existing updater uses Android's installer and a matching bundled patch
summary; it does not yet implement binary deltas or automatic installation.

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

No stable update should be published with that key. A new securely provisioned
private release signer is required. An Android v3 proof-of-rotation migration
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
