# Android incremental package updates (staged, not yet a release claim)

## Contract
The existing browser update remains available and requires a separate user
confirmation. A delta is offered only for the exact installed edition and version, an exact base APK SHA-256, and a uniquely named target Android versionCode; only when it is smaller than 80% of that edition’s complete APK. The runtime verifies the installed package identity, source versionCode and active signer, then hashes the base in a worker before spending any network bytes. Wrong bases fail safely before download. The patch contains the
previous and target APK lengths and SHA-256 hashes. The target SHA is pinned
by the official release API independently of the patch; the patch SHA is
also pinned by that API's immutable uploaded asset metadata.

A patch reuses raw **identical compressed ZIP entry bytes** from the prior
official APK and carries literal bytes for all changed entries, local
headers, APK signing blocks and central-directory material. It reconstructs
the exact signed target, not an altered APK. Reads/writes are streamed in
1 MiB chunks; a wrong base, malformed operation, incorrect length/hash or
partial write fails closed and removes the temporary output. The game does
not run the APK or bypass Android signature verification.

## Edition-aware discovery and player experience
- Stable Full release metadata at `/releases/latest` supplies the unique numeric version. Full uses its exact `MaSoeurLaLune.apk` asset. If the installed Android build has the `mobile_lite` feature, the application makes a second request to the exact `/releases/tags/ma-soeur-la-lune-X.Y.Z-lite` endpoint, only accepting `MaSoeurLaLune-Lite.apk`. Missing, draft, preview, wrong-version or malformed Lite metadata never falls back to Full.
- The Updates menu includes a persistent metadata-only **Check for updates** action separate from downloading, including when a newer version has already been found. Only an explicit player confirmation starts any patch or complete APK download. The primary offer shows the actual patch bytes where enabled; the separate optional fallback shows the matching edition’s complete package bytes.
- Automatic checking remains independently configurable. A newer release triggers a dismissible Update now/Later prompt only on the quiet title when automatic checking is enabled, at most once per version per app session. It opens Updates, not the downloader. The title keeps an Update available indicator with edition and bytes until the version is installed.
- Neither an older installed APK without the feature flag nor a private prerelease build can be remotely converted into a delta-capable client. This staged feature requires an updated signed baseline and actual Android installation/Java bridge tests before official release.

## Candidate-only Android enablement
- The included runtime is deliberately feature-gated. To test it, append
  `android_delta_enabled` to the Android export preset's custom_features
  (preserve any existing mobile_compact feature); add
  `android.permission.REQUEST_INSTALL_PACKAGES` to Android's
  permissions/custom_permissions. Never enable in mobile_preview.
- Godot 4.6 AndroidRuntime.getActivity() is the documented Java runtime
  interface. Android Context.getPackageCodePath() is a documented API for
  the current package's primary APK path, and the game verifies package
  identity and tries opening the APK. No root or shared storage permission
  is used. If either access or exact source digest is unavailable, patch
  fails safely. No assumption is made about split APK installs, app-store
  re-signing, or vendor-specific filesystem access. Do not retain a second
  large APK automatically merely to make future patches possible.
- Official Godot 4.6.3's GodotIO.openURI() converts absolute files to
  content URIs through the built-in app FileProvider, assigns MIME type via
  content resolver and launches ACTION_VIEW with temporary read permission.
  Its provider XML includes app-private files. The runtime uses an app-private
  .apk path, checks canRequestPackageInstalls() when available, and waits for
  explicit player consent before opening Android. The player must allow
  installation from this specific app in system settings when required.
  Android owns package signature verification, installation, process shutdown
  and app restart/opening; no silent installation or forced restart.
- Minimum Android SDK stays 29 (API29/Android 10), with the previously verified
  v3 signing lineage preserved. This feature does not change render quality,
  puzzles, collision, saves, signing identity or existing release gate.
- The current network transfer is restartable by user retry, not resumable.
  A failed or stalled download, cancellation, wrong base, or output mismatch
  removes incomplete files. No automatic full download is triggered. The
  separate full-package route repeats the exact bandwidth consent. Storage
  check budgets patch + target APK + installer staging copy + 64 MB.
- After successful OS install, the game's already-existing bundled versioned
  patch notes screen opens for unseen notes; the installer controls when app
  relaunches. Never uninstall or clear app data to apply a normal migration.

## Release pipeline
After the complete target is built, signed and independently verified:
1. Fetch only the immediate prior official release APK via the pinned GitHub
   asset URL and verify its known release SHA-256; do not trust filename alone.
2. Run `source/release/prepare_apk_delta.sh OLD.apk NEW.apk out` with
   AAPT, APKSIGNER, PREVIOUS_VERSION, PREVIOUS_APK_SHA256, TARGET_APK_SHA256.
   It validates both APK signatures, produces a delta only if useful,
   reconstructs and byte-compares the target, and checks its signature again.
3. Attach `MaSoeurLaLune-from-X.Y.Z-vcCODE-base-HASH.msld` (Full) or `MaSoeurLaLune-Lite-from-X.Y.Z-vcCODE-base-HASH.msld` (Lite), where HASH is the exact prior edition’s lowercase 64-character SHA-256, to that edition’s draft release together with
   the signed full APK and optional metadata JSON; verify the server's uploaded
   asset digest, length, state and URL before publication, exactly as the
   existing full APK gate does. Do not publish an unverified patch or update
   the "latest" release pointer without both matching edition releases and their verified APKs. Publish Lite first (not Latest); publish Full last and make it Latest only after an independent readback of Lite. Old versions with no direct useful patch retain the separate explicit matching-edition complete download.
4. Do not store whole patch/target data in git; CI staging only. Never distribute
   private signing keys or debug-signed APK through production update channel.

This change does not alter an existing CI workflow or automatically publish
anything. Existing optional signed/hash-pinned HD content packs remain a
separate non-code asset channel; they are not arbitrary executable PCKs.

## Tests and required device checks
`GODOT=/path/to/godot bash source/test/run-apk-delta-checks.sh`
runs Python producer/failure checks, then Godot actual byte reconstruction,
metadata and interruption/cleanup checks on a synthetic ZIP fixture.
Observed synthetic 1,049,270-byte target from a 501-byte patch (shared large
entry); NOT a measured production APK patch-size prediction.

Before setting android_delta_enabled on the public build, actually install
a signed, separately tested update on Galaxy Note9 Android 10/API29, A55
and a recent Android device. Verify primary APK is readable, exact base hash,
permission absent/granted, cancellation, interrupted/metered connection,
insufficient storage warning, install consent, package signing lineage,
unchanged save slots, relaunch with patch notes and old version/modified APK
full fallback. Test a real published release delta; verify installed package
versionCode and SHA. Do not call it production-ready before those pass.

## Primary sources
- https://docs.godotengine.org/en/4.6/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.html
- https://developer.android.com/reference/android/content/Context#getPackageCodePath()
- https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls()
- https://developer.android.com/reference/android/content/Intent
- https://github.com/godotengine/godot/blob/4.6.3-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotIO.java
- https://github.com/godotengine/godot/blob/4.6.3-stable/platform/android/java/lib/src/main/res/xml/godot_provider_paths.xml


## Package identity defense-in-depth

The pinned active private-release signer certificate SHA-256 is
`ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204`.
The release wrapper derives the target versionCode from the immutable signed
APK using aapt badging and includes it in the official delta artifact name.
Android's PackageManager receives GET_SIGNING_CERTIFICATES (API28+) for both
the installed app and the reconstructed APK archive. Require exact package,
one active signer matching the public pin, exact target versionName/code
and strictly newer versionCode. Never compare against signing history instead
of current APK contents signers; the compromised old certificate must not
qualify. No unverified path reaches OS.shell_open.

Godot 4.6.3 JavaObject methods, parent-class method traversal, exception
retrieval and Java byte[]/object-array conversions are confirmed from its
official source. Public PackageInfo instance fields require Java public
reflection (getClass/getField/Field.get), not guessed GDScript properties.
Every missing, exception, null, wrong type or unsupported reflection method
causes a safe denial. This adapter has pure metadata tests, not a physical
Android JNI bridge execution. Archive parsing is synchronous on explicit
install action (not ongoing gameplay); measure latency and memory on real
older phones during feature acceptance. If reflection cannot reliably
resolve on API29, use a reviewed native helper or keep the feature disabled,
rather than falling back to an unverified APK handoff.

A private bounded receipt records authenticated target code/version/hash/size.
Incomplete patch and partial reconstruction files are discarded at startup;
the retained verified APK is removed only when Android PackageManager
reports the exact installed target version/code/new active certificate, or
after explicit cancel or retry. If the same authenticated release is retried,
the retained file is rehashed in a worker instead of redownloading.

Official API references:
- https://developer.android.com/reference/android/content/pm/PackageManager#getPackageArchiveInfo(java.lang.String,int)
- https://developer.android.com/reference/android/content/pm/PackageInfo
- https://developer.android.com/reference/android/content/pm/SigningInfo
- https://docs.godotengine.org/en/4.6/classes/class_javaobject.html
- https://docs.godotengine.org/en/4.6/classes/class_javaclasswrapper.html
- https://github.com/godotengine/godot/blob/4.6.3-stable/platform/android/java_class_wrapper.cpp
