# Android 4.2.3 final signed candidate evidence

**Public Android stable 4.2.3 is now officially published; previous Android and Windows releases are preserved.** The signed production source is `de54753583683f000e9fbc91ad51872d777cdad5`; this document and the native test workflow are on a separate acceptance branch and are not the source/tag target.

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

Run [52755978498](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52755978498), exact acceptance head `eac17f5c63f90414ff023a432b59b56cb2af2a1f`, has mixed terminal results:

- **Android 15 / API35: verified both exact production editions.** Actual hosted x86_64 emulator advertises `x86_64,arm64-v8a` with `libndk_translation.so`. Draft IDs and exact asset pin metadata were verified, then the public 4.2.2 package and corresponding signed patch reconstructed byte-identical 4.2.3. The package manager installed the actual base and updated in place to exact signed target code139/version4.2.3. Installed APK SHA-256 values matched the exact pins above. Full UID10209, Lite UID10210, and their original install times were unchanged across update. Four synthetic valid game-format files (save.json, its backup, settings.json and its backup) were all retained byte-for-byte for each edition. Both target launcher activities returned Status ok and remained alive after the diagnostic wait (Full PID4203, Lite PID4964). Artifact 18242018908, 14,148 bytes, SHA-256 `0a0b037822bc6a0f79c4c7b82b209c6e8b3b21ee44c0545f4040b7b4f2cce135`.
- **Android 10 / API29: infrastructure-blocked before any APK or patch download/install.** Actual Google APIs 32-bit x86 emulator advertised only `x86`, native bridge `0`. Exact evidence has an empty editions dictionary; no game code or installation was reached. This is not a demonstrated Android10 regression or device compatibility pass. Artifact 18242898900, 426 bytes, SHA-256 `41117b911c15b3c4a3310292dcc107df34e7bd94f50265ec97b036435b75d0f0`.
- Both actual signed 4.2.3 APK badging reports declare Android min SDK29, target/compile SDK36, exact native code ARM64 + ARMv7 only; neither includes x86. Both API29 apksigner reports say Verifies, APK v3 true, exact active certificate SHA-256 `ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204`. APIs29–36 and default signature/lineage validation passed the final signed gate. Minimum manifest SDK and cryptographic verification at API29 are not equivalent to actual old-hardware runtime validation.
- Prior native Godot updater fixture [52717297191](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52717297191), source `54eee6be6b9a443fba189a4bb95c0deabdd30233`, passed `GODOT_NATIVE_DELTA_INSTALL_AND_SAVE=PASS API=29` (job163154031395) and API35 (job163154030888). Its installed package was `com.vc351.msll.updatefixture`, unlike the actual game. This is native updater/installer-consent and save mechanism evidence on both APIs; do not treat it as an exact ARM game test on API29.

All referenced native/actual signed artifacts were fetched and their ZIP SHA-256 values independently verified. The API35 proof does not establish in-app save parsing, complete gameplay, actual old-phone operation or physical-device FPS; the prior render/source and mechanism checks remain separate evidence. Google’s [emulator release notes](https://developer.android.com/studio/releases/emulator) specifically advertise ARM translation for Android9 x86 and Android11+ system images, not the demonstrated Android10 x86 environment. Do not re-sign/repack an official APK, inject an unofficial native bridge, or blindly repeat a heavy architecture-incompatible fixture.

## Official promotion complete

Authorized ordered publication [run 52759041202](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52759041202), exact promotion head `dc980975af5da7f6b84d1ae47235986da7ea8ba1`, completed SUCCESS. Lite ID503933389 published first at canonical tag `ma-soeur-la-lune-4.2.3-lite` without changing Latest; Full ID503924523 published second at canonical tag `ma-soeur-la-lune-4.2.3` and became stable Latest. Both tags resolve to exact signed source `de54753583683f000e9fbc91ad51872d777cdad5`. No rebuild or re-signing. Prior Full/Lite4.2.2 and Windows4.2.1 release metadata remained unchanged.

All four public assets returned HTTP 200 via HEAD with exactly pinned Content-Length; public unauthenticated releases/latest and matching Lite tag independently returned draft=false, prerelease=false, exact asset SHA-256, sizes and direct canonical URLs. Promotion evidence artifact 18244621361, 1,718 bytes, SHA-256 `84a3ecac59966933b5601dc34040b2a8f22bd4b95af44f1ab578767282f51334`.

- [Public Lite 619.7 MB APK](https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.3-lite/MaSoeurLaLune-Lite.apk)
- [Public Full 995.2 MB APK](https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/ma-soeur-la-lune-4.2.3/MaSoeurLaLune.apk)
- [One-screen edition chooser](https://github.com/AdnanNaous/ma-soeur-la-lune/blob/main/ANDROID-DOWNLOADS.md)
- [Public Full stable release](https://github.com/AdnanNaous/ma-soeur-la-lune/releases/tag/ma-soeur-la-lune-4.2.3)
- [Public Lite stable release](https://github.com/AdnanNaous/ma-soeur-la-lune/releases/tag/ma-soeur-la-lune-4.2.3-lite)

Main README commit `13fbba014a3ca580a3dc414266d26f353d909133`; Android chooser commit `a28a0e54225f9a1ac6248460dbca73c777201fca`. Both read back with new direct links, 619.7/995.2 MB, matching approximately 51.2 MB 4.2.2 update through in-game Updates; Windows lines unchanged byte-for-byte. Preserve older releases, do not require full redownload from exact 4.2.2, no physical phone FPS or old ARM runtime claim. Actual Android 15 emulator installed exact signed updates/save files and launched both; Android10 exact ARM app remains untested due emulator ABI, while minSDK29, signing29 and separate updater fixture passed.

Future update discovery uses GitHub stable Full Latest and exact corresponding Lite release. No separate update manifest is required. Do not alter canonical release assets: a later patch must bind new exact base and target SHA-256 and versionCode.
