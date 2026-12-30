# Android 4.2.3 final signed candidate evidence

**Public stable 4.2.2 remains unchanged until review completes.** The signed production source is `de54753583683f000e9fbc91ad51872d777cdad5`; this document and the native test workflow are on a separate acceptance branch and are not the source/tag target.

## Exact signed candidates and same-edition updates

[Final Full/Lite matrix 52747202003](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52747202003) passed both jobs. Android package `com.vc351.masoeurlalune`, versionName 4.2.3, versionCode 139; new active official signing identity and existing restricted lineage were verified for API29–36. No Windows source/art/release was changed.

| Edition | Private draft ID | Signed APK bytes | SHA-256 | Verified same-edition 4.2.2 patch bytes | Patch SHA-256 |
|---|---:|---:|---|---:|---|
| Full | 503924523 | 995162860 | dc2fec08bff42bf69c516b212239281d7e199db67f17dac3875a5f5d2f19c969 | 51217974 | b54ae1b2a7bbcdd634ed8d1fce733d995b18f48377a2061d44eb1086631706a0 |
| Lite | 503933389 | 619708580 | 4db1a3f215daa609ab8e712edbca831c4373b69dc7cc74519d15a988eaeb5031 | 51197672 | 6eb91f55db8d2e19662502d192a89876e75f9e0827fe04fc51e494d081059a93 |

Full patch base SHA `abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21`; Lite patch base SHA `a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115`. Each patch reconstructs the exact signed target and passes signer/package/version checks. Lite is 23,087,610 bytes smaller than public 4.2.2 Lite. All 25 exact unused alternate assets were proved by static/native imported dependency closure, temporarily quarantined only in the Lite export checkout, and absent from the signed APK. Signed verification retained 829 required critical entries (854 original less 25 exact exclusions), 308 protected CTEX files, and 117 exact mip-tail files; source assets remain untouched. Original post-processing was retained, no RSCC recompression.

Evidence artifacts:
- Full 18242795051, 7,898,810 bytes, SHA-256 `80e9858bb5f409f0fb15e7389a15b52c54efe12b5dfe8caacdf58d6092e567f5`
- Lite 18241543459, 12,484,007 bytes, SHA-256 `6fa142eca6d9949bd6d9016b16c65587764b5100813fbf001093116a3437fc63`

Actual 4.6.3 prior integrated visual proof 5/5 scene pairs passed; real moving 100-frame software traversal did not trigger the changed scheduling policy, so it was inconclusive on stutter reduction. The 36 deterministic policy checks passed; no physical-phone FPS claim.

## Native actual package-manager acceptance

Run [52755978498](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52755978498), exact acceptance head `eac17f5c63f90414ff023a432b59b56cb2af2a1f` is pending at this checkpoint. It verifies the exact private draft metadata, public base and signed patch, reconstructs the candidate, performs an actual in-place package-manager upgrade, verifies installed APK bytes, package UID and original install time, and checks four synthetic valid game save/settings/backup files byte-for-byte on disposable API29/API35 hosted Android emulators. An emulator that cannot install the ARM-only official APK is an explicit blocked result, not a false pass. The optional launcher process diagnostic is not real hardware performance or proof of in-game save parsing.

## Promotion boundary

No release promotion, canonical tag, public README/download change or Latest update until the separate review decision. If approved, publish verified Lite canonical tag first without Latest; then verified Full canonical tag with Latest. Update only main README.md and ANDROID-DOWNLOADS.md links/sizes and matching 4.2.2 patch description, retaining Windows 4.2.1 and all earlier tags. The app reads GitHub latest Full and matching Lite release metadata; no separate update manifest.
