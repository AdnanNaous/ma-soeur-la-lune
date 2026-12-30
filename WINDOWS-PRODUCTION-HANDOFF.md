# Protected Windows production staging and legacy migration

**Latest desktop channel and launcher migration:** see [WINDOWS-UPDATE-SYSTEM.md](WINDOWS-UPDATE-SYSTEM.md). Its dedicated desktop tag and explicit Update/Later policy supersede the historical shared-tag and automatic-download design below. The native stage is not yet run.
This is a draft follow-up to the exact signed preview run 52528879016.
Do not push it over the running preview or enable stable publication prematurely.

## Owner-controlled release safeguards
1. Create a protected GitHub Environment named `windows-release-signing`,
   restrict deployment to the reviewed stable Windows/main branch and require
   an owner reviewer. Move the independent private key secret into this
   environment **after** current preview verification completes; remove the
   repo-level signing secret when the environment configuration is verified.
   Public SPKI fingerprint: 4ed6525661aa2b8f037c9eca4f3c8afacb27705c617f61de902e9c23097c6312.
2. Add/merge the manual-only `windows-stable-stage.yml` after preview gates,
   select the reviewed ref, provide the exact expected commit SHA and version,
   and approve the protected signing environment. It checks matching SHA and
   bundled version, stages original PC imports, runs migration/desktop tests,
   makes a signed stable launcher (not preview), verifies signed initial install
   offline and launches the native exported game in headless smoke.
   This stages artifacts privately; it does not publish or modify latest.
3. A device reviewer must verify a real Windows install on supported hardware,
   first launch/save migration, graphics fallback, keyboard/mouse/gamepad,
   performance, and at least one real signed update and rollback. Headless
   Windows smoke does not establish a graphical/device minimum or FPS.
4. Once the owner explicitly approves stable publication, use a separate
   protected `windows-release-publish` environment (no private signing key,
   least GitHub contents write permission for publication only). Use the
   exact stage artifact and existing approved stable draft targeting the exact commit; verify signed
   manifests/ZIP/chunks with the pinned public key.
   `publish_verified_windows.py` defaults read-only, refuses conflicts and
   checks existing stable release metadata. Explicit `--publish`,
   `--confirm-version <same_version>`, and protected environment approval
   variable `WINDOWS_RELEASE_PUBLICATION_APPROVED=yes` are all required.
   It creates a dedicated chunk draft, uploads and verifies immutable chunks,
   exposes it as prerelease with latest disabled, then uploads the stable draft
   ZIP, signature and manifest last. It never promotes the stable draft, modifies
   latest or overwrites conflicting assets. Current preview does not call this script.

Example read-only verification after downloading the protected stage artifact:
```sh
python source/windows/publish_verified_windows.py --chunks path/to/windows-chunks --zip path/to/MaSoeurLaLune-Windows.zip --publisher-public-key path/to/publisher-public.pem --version 4.2.0
```
Only a separately owner-approved publication job sets the approval variable and
adds `--publish --confirm-version 4.2.0 --commit-sha <exact-reviewed-commit>`.

## Legacy Windows install
The previous verified public stable PC archive is
`ma-soeur-la-lune-4.1.0/MaSoeurLaLune-Windows.zip` (1,011,903,931 bytes,
SHA256 303db39d3cce2c281698fdc4e229d82507d17a55c88a0ca54a7c8292096c1ce3).
4.1.1 and 4.1.2 stable releases were Android-only. Legacy 4.1.0 used the same
`%APPDATA%\MaSoeurLaLune` custom user-data location for save.json/settings.json
and schema-v3 saves. The old flat ZIP cannot become a trusted installed version
without the publisher-signed manifest. Users perform one full install of
the new signed launcher package, keep their previous install and AppData
untouched, and start the new launcher. Subsequent verified updates are
incremental. The synthetic representative 4.1.0 schema-v3 migration fixture
uses the actual current save/load methods in disposable AppData; no private
saves are accessed.
A Windows launcher should search bounded recent stable release history when
the repository's latest release is Android-only, without creating a second
rolling latest alias. It picks the newest newer release with complete
publisher-signed Windows metadata. Actual first-install launcher bootstrap
trust comes from official distribution plus verified asset digest; Ed25519
manifest signatures cover game files/updates, not Windows Authenticode.

## Deduplicated release chunks (schema v2)
The signed manifest pins the exact fixed namespace
`ma-soeur-la-lune-windows-chunks-<source_version>` for each content hash.
Only newly introduced chunks are materialized. The publication script verifies
a prior content-addressed asset's exact uploaded length and SHA-256 in its
dedicated prerelease before reusing it. Publish all new chunks first as a
separate draft prerelease, verify them, then expose that immutable prerelease
with latest disabled, and verify again. Only after that does an explicitly
approved protected publishing operation upload the full ZIP, detached signature
and signed manifest (manifest last) to the owner-reviewed stable *draft*.
The owner must verify its Android APK and promote the stable draft last; the
script never promotes the stable release or changes latest. No overwrites.
Do not delete prior referenced chunk assets. No separate CDN or paid dependency.
Stable contains only the Windows ZIP and two metadata files, plus Android's
normal assets; it contains no chunk files. The live existing latest API was
16,935 bytes with one 1,690-byte serialized asset on the checked date. Adding
250 comparable assets could exceed Android's existing 256 KiB body cap.
The publication gate rejects stable chunk files, >=2 GiB installer, more than
1,000 assets per release, and projected stable metadata beyond 240 KiB.
Review the actual metadata byte size after owner-approved promotion.
The first authenticated release has no older supplier and uploads all chunks
once. Fixed-size PCK chunk reuse varies as resource offsets shift. The canonical
initial installer link must use the exact approved stable tag, never a chunk
tag. No automatic full redownload: signed metadata and local verified block
index preflight report exact missing unique bytes and staging disk requirement.
Default auto checks enabled, auto download disabled; even with auto downloads
enabled, full, >=100 MB, and unknown/metered network downloads require fresh
consent unless small unknown-network downloads are explicitly authorized.
Only verified current and previous managed versions are retained on a
successful atomic switch; signed older unchanged known-file versions may be
removed, but unrelated/legacy/tampered directories and AppData are preserved.
Launcher console UI remains English; game Arabic mode remains separate.
