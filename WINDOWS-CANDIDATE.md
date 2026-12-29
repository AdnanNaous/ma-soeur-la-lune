# Windows x64 candidate — Ma Sœur, la Lune

Same game, scenes, story, assets (including full original textures), audio,
save model and Arabic/English support; no separate remake. Candidate source is
based on 4c096b0c6b83d5238765631da07edd9d1948cd41. The bundled notes version
4.2.0 is the preview version; BUILD remains the published mobile sentinel.

## Compatibility
Godot 4.6.3 official Windows x64 template, GL Compatibility/OpenGL 3.3 baseline;
ANGLE (OpenGL ES via Direct3D 11) fallback support. No Vulkan or D3D12
requirement. Official 4.6.3 Windows template has static ANGLE markers;
dynamic custom templates require the complete EGL/GLES DLL pair.
Exact Windows hardware support, GPU driver startup, and frame-rate require
device tests. Godot's engine minimum is not an asserted game minimum.
All six quality presets remain available, including Extreme. A first-run
adapter/RAM heuristic starts software/unknown and older iGPU systems at
Potato/Low; stronger adapters at Medium/High/Ultra as appropriate.
Saved user choices are not overwritten. Potato retains the game's core
geometry, puzzles and lighting mechanics; reduced visual decoration is
distinct from the authored game state. Keyboard/mouse/gamepad use the
existing native input mapping; focus loss clears all held game actions.

Sources:
- https://docs.godotengine.org/en/4.6/about/system_requirements.html
- https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html
- https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_windows.html
- https://github.com/godotengine/godot/blob/4.6.3-stable/platform/windows/export/export_plugin.cpp

## Preview gate
The separate `.github/workflows/windows-candidate.yml` runs only on the
isolated Windows candidate branch/manual dispatch. It uses native Windows CI,
original art, desktop S3TC/BPTC import, Compatibility, and ANGLE support.
It has read-only contents permission and uploads only temporary artifacts,
never an Android package, a public release, or a latest alias. It gates
the portable preview on actual keyboard/mouse/gamepad source tests,
binary/package validation, an actual exported Windows headless smoke
through the signed launcher and a saved game. Headless smoke is not
GPU-performance evidence. Preview launcher verifies the full installed
signed manifest and deliberately cannot contact public updates.
A signed publisher manifest is **not Authenticode**; Windows SmartScreen
or other OS warnings may occur if the executable is not separately signed.

## Incremental PC updates (stable candidate foundation)
A first install is a full launcher + `current.json` + `versions/<version>`
portable package, with the initial signed manifest and signature in
`manifests/`. A stable launcher embeds only the independently provisioned
Ed25519 publisher public key (owner-approved SPKI SHA256
`4ed6525661aa2b8f037c9eca4f3c8afacb27705c617f61de902e9c23097c6312`).
The CI signing process sees a protected private key only in memory; it prints
no private material and compares derived public key and pinned fingerprint.

On each stable launch the launcher checks the existing repository's latest
stable release for the paired Windows manifest and signature. New manifests
must be exact valid SemVer greater than the installed version and carry a valid
publisher signature. No unsigned manifest, draft, prerelease, alternate host,
arbitrary path, unapproved file, unsigned remote code or ZIP extraction.
The launcher checks a process lock and actual known game process before
updating; use the launcher to start the game. Reuse local 8 MiB chunks by
SHA256; fetch only missing hashes from exact GitHub release paths via TLS,
with at most one exact release CDN redirect and strict byte bounds.
Every chunk's size/hash and each reconstructed file's final size/hash are
verified. The new full version is staged in the same install volume, fully
verified, then the active pointer is atomically switched; the current install
stays intact if network, verification or pointer write fails. If a prior
switch was interrupted after staging, a verified completed version can be
activated without re-download. The launcher starts the new game after update,
holds the lock during the game, and exposes `--offline` and `--rollback`.
Rollback re-verifies the previous manifest and files; separate Godot AppData
save data is never modified by the updater. Future incompatible save-format
migrations need their own backward compatibility plan. The game displays its
bundled installed patch notes once per stable version.

The fixed chunk layout makes downloads incremental, but a PCK with shifted
offsets may change many chunks; no guaranteed patch size. Staging constructs
a complete new copy so rollback is possible, requiring enough free disk
space for it. The launcher does not overwrite the running executable.
It doesn't self-update; a new bootstrap release is required for future
launcher protocol changes.

## Stable publication boundary (not authorized in this preview)
Protected GitHub secret `WINDOWS_UPDATE_SIGNING_KEY_PEM_B64`, public variable
`WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64`. Use source/windows/publisher_sign.py with
the exact exported PC folder, matching notes version, and fresh output dir.
It verifies the private/public key pair and the manifest; signature is raw
64-byte Ed25519. Build stable launcher with
`source/windows/build_launcher.py --publisher-public-key <public.pem> --out <dir>`
(no --preview); stage stable export with `source/windows/stage_windows.py
--stable` into a fresh checkout and package with `package_install.py`, passing
the signed initial manifest and publisher public key.
Never create a private key in Git, bundle one with the launcher, reuse Android's
signing key, accept an unsigned update or publish under a rolling mutable alias.
Upload the full installer ZIP, signed manifest, signature and every unique
`winchunk-<sha256>.bin` to a reviewed stable release. Verify all remote asset
sizes/digests against local signed manifest before promotion. Preliminary
release/version must already have its trusted publisher key and real Windows
device testing; this preview does not publish or establish those device claims.
