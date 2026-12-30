# One-time Android Lite 4.2.0 → 4.2.2 helper candidate

This separate, small native Java APK is **not the permanent in-game updater**.
The installed 4.2.0 Lite build has its delta feature disabled; no server-side
change can add capability to that APK. The helper can bridge exactly one
legacy version without a 643 MB redownload, after actual Android acceptance.

## Exact immutable pins

| item | bytes | SHA-256 |
| --- | ---: | --- |
| Existing 4.2.0 Lite APK | 642,779,806 | 639ef7b52883498565b413534c206bad4aa8a5084979110217c33f45d496e22f |
| 4.2.2 Lite target APK | 642,792,094 | 3b89e5d77ea1dbb390996701b61e0f513d165db4a9fe02cf46f003a517fa3bbf |
| Exact MSLLD1 patch | 51,444,920 | 03e8b9bed7a4b3534cda4d9929d134aaf6a3e0cc68b9c59676f3c512cc1dd3c2 |

Download is approximately 8% of the full APK. Helper itself is guarded to
less than 1 MB in candidate CI. No production claim until compiled and
actually tested. It supports only exact, unsplit 4.2.0 **Lite**, package
com.vc351.masoeurlalune, versionCode 136, active migrated game signer. It
reconstructs exact code 138, same package, same active signer. Other releases
(Full, repackaged, split, wrong signed builds) fail before download.

* Native Android 10+ API29. No root, no access to game saves, no game deletion.
* Manifest has only INTERNET and REQUEST_INSTALL_PACKAGES, plus a narrow
  package visibility query. No analytics/credentials/JavaScript or SDKs.
* The source file is Android PackageManager's real installed APK. On the
  user's deliberate button press, validate active certificate, size, exact
  SHA-256, and available free storage before network. Fixed HTTPS GitHub
  asset URL, bounded official CDN redirects, exact patch size/SHA-256.
* Stream MSLLD1 operations through bounded buffers with cancellation,
  range/operation/length/header/SHA checks and atomic same-directory output.
  No automatic full download.
* Recheck source and target before opening Android native installer, grant
  only the exact private, read-only verified APK content URI. Package
  installer permission must be granted separately, and the user must
  explicitly confirm the update. No silent install. No uninstall.
* The retained verified APK may be reused; patch removed after reconstruction.
  Allow patch + two target APKs + 64MiB headroom (~1.4 GB free). The helper
  does not copy/save/export other user data.
* APK update-in-place normally preserves saves, but this is not a promise
  about real device save migration. Never clear/uninstall the game.

## Build, test, candidate workflow

Run `bash source/android/patch-helper/run-jvm-tests.sh` under JDK 8+;
canonical existing Python producer builds a separate fixture, then native
Java verifies exact reconstruction, rejection of malformed/corrupt/cancelled
patches, no partial output and strict URL policy. 28 checks were actually
run in cloud OpenJDK 21 (ECJ 3.40 compiler, Java 8 compatibility): zero failures.

Compile with official JDK 17+ and SDK platform36/build-tools36.0.0:
`bash source/android/patch-helper/build.sh out` produces an unsigned,
aligned APK unless separate HELPER_KEYSTORE, HELPER_KEY_ALIAS,
HELPER_STOREPASS and HELPER_KEYPASS are supplied. **Never sign the helper
with the game signing key.** Candidate CI creates an ephemeral dedicated
test key, masks password, never exposes or persists the keystore. No
production signing, publishing or game rebuild. For a long-lived public
helper, independently provision a distinct durable signer.

The review branch includes the marker-gated candidate workflow
`.github/workflows/android-patch-helper-candidate.yml`. The workflow **does
not dispatch until an explicit, reviewed marker is committed**:
`ANDROID-PATCH-HELPER-CANDIDATE` containing
`LITE-420-422-HELPER-PRIVATE-TEST-ONLY` and a newline. It compiles SDK
code, runs JVM tests, signs two separate private test APKs with a distinct
CI key and tests on disposable hosted emulators only.

1. API29: exact native PackageManager read of a different actually installed
   signed fixture APK, reconstruct and hash an independently signed target,
   confirm identity and active cert. This proves the API29 mechanisms without
   trying to install the ARM-only game on unsupported x86_64. The fixture's
   dynamic test pins exist only in the instrumentation APK.
2. API30: official Google APIs x86_64 emulator supports ARM translation
   (Android Emulator 30.0.0 release notes). Download exact 4.2.0 Lite only
   inside hosted CI, independently verify immutable SHA and signature, install
   it, then run the real helper instrumentation (PackageManager identity,
   source APK read, exact private fixture (or separately published fixed URL), byte-exact target and cert, provider
   read-only/exact path). Retain target inside isolated emulator. The device
   test then uses real UI and Android system installer confirmation to install
   code138, verifies installed target SHA, unchanged UID and firstInstallTime.
   Emulator-only appops grant simulates the user granting permission; not
   used by production helper or on a person's phone.
3. Retain only exact verified tiny helper as private Actions artifact, logs,
   no automatic public release. A real Android 10 device and recent owner
   phone still need hands-on acceptance; API29 fixture is not actual game
   acceptance, emulator test is not physical save/FPS testing.

If any gate fails, inspect exact error; never disable signature/hash checks
or replace the old game. No fallback full download without user direction.

Primary Android sources:
- https://developer.android.com/studio/releases/emulator (30.0.0 notes)
- https://developer.android.com/reference/android/content/pm/PackageManager
- https://developer.android.com/reference/android/content/ContentProvider
- https://developer.android.com/reference/android/content/pm/SigningInfo
- https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls()

The 4.2.2 candidate fixture may still be a private draft. The hosted runner verifies exact release ID 503596905, patch metadata, size and SHA before downloading with its repository-only token. It streams the verified patch from a fixed emulator-shell test fixture using separate instrumentation, not through the production helper's network URL. No token, private asset URL, or test shell interface is included in the helper. This checks actual Android reconstruction/cert/native installer; direct public network fetch requires later acceptance after publication.

Android API29 private fixture reproduced the archive inspection pitfall: AOSP Android10's `getPackageArchiveInfo` collects verified certificates only when the GET_SIGNATURES bit is present. Query both public flags, then still require current `signingInfo.getApkContentsSigners()` with the exact pinned signer (never trust deprecated signatures or history). Reference: https://android.googlesource.com/platform/frameworks/base/+/android-10.0.0_r1/core/java/android/content/pm/PackageManager.java .
