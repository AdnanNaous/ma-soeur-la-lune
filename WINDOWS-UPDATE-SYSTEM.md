# Windows updates: independent stable channel and one-time launcher migration

## User experience

The ordinary Windows download remains a complete portable game. Extract the
folder once and open **MaSoeurLaLuneLauncher.exe**. The game launcher checks for a
new Windows version automatically on startup, authenticates signed metadata,
and shows a small Update/Later window with the exact download bytes and
decimal MB, plus rollback-safe disk requirement. No game-data download is
automatic (including if old settings had opted in). Later, close, or an
unavailable prompt keeps the current game. Offline startup remains supported.

A verified resource patch is preferred when available for the exact installed
release. Missing patch metadata allows an explicit fixed-block offer with its
new byte estimate; corrupted or interrupted resource data never silently
falls back. The full-data case is labeled and requires the same explicit
approval. The new game is activated only after complete signed verification;
current/previous remain available, and the separate AppData saves are never
touched by the update transaction. Every new version must remain a complete
standalone Windows archive for fresh installation.

**Existing 4.2.1 offline package:** that particular launcher cannot acquire
network capability remotely. A small official **MaSoeurLaLune-Launcher-Setup.exe**
is the one-time route once independently staged and approved. Run it, select
your existing extracted game folder, and choose Install launcher. It verifies
the embedded signed schema-2 manifest and every game file, requires the
game to be closed and holds the native launcher lock. It copies only the
launcher atomically, preserves the old offline launcher as a backup, and
launches the new one. It refuses unsigned, altered or unrelated installations.
No re-download of unchanged game assets. Legacy unsigned flat ZIP installations
still require one full official install; no untrusted migration is attempted.

## Release identity

The new official desktop tag is **ma-soeur-la-lune-windows-4.2.1** (and
ma-soeur-la-lune-windows-X.Y.Z for later versions), stable, **Latest disabled**.
Its exact assets are MaSoeurLaLune-Windows.zip,
MaSoeurLaLune-Launcher-Setup.exe (same binary as embedded in the full portable),
MaSoeurLaLune-Windows-update.json and MaSoeurLaLune-Windows-update.sig.
These are the only player-facing release assets; put only the full direct
download on the repository README, with the one-time launcher setup link only
where legacy migration applies.

Read-only discovery recognizes legacy shared numeric stable tags and dedicated
numeric stable desktop tags, ignores Lite, chunks, resource transport, and
offline retention tags, and scans bounded stable release history even if
Android Latest contains historical Windows metadata. Equal versions with
conflicting manifest/signature identity are rejected. Android Latest remains
independent. Stable-not-Latest is an official release, not a preview.

Existing separate chunk and resource transport tags remain prerelease
transport namespaces, not user-facing packages. Never delete referenced
immutable payloads. Keep the stable API metadata small; do not attach all
chunks to Android Latest. New chunks, then optional resource transport, then
the stable desktop release are verified/published in dependency order.
Stable draft promotion is separate owner approval, with Latest disabled.

## First online candidate without re-cooking

The currently retained exact 4.2.1 offline Windows package (release ID
503257117) is 1,044,223,442 bytes SHA-256
a21a2564fc00e9424cd2c7bc823ede912caa1bb85c1fb7d255e25150b49210cd.
Its exact signed manifest independently recorded SHA-256
37ae8fa76ce207073af2759595142480a4d5e31bb795ff3e3b83a504c0717891
and detached signature SHA-256
6c9b513805a420dd4e9d78c75d5e392047540f3497c0a5b44ba69a62cca40394.
All 250 unique blocks originate at 4.2.1; total signed game bytes 2,076,656,676.

`.github/workflows/windows-online-bootstrap-stage.yml` is isolated,
contents-read only. The owner/root may intentionally activate it with a
separate marker-only commit to branch
`kiriko/windows-update-system-20261230`:

```text
WINDOWS-ONLINE-STAGE-APPROVED
STAGE-ONLY-WINDOWS-421-503257117-NO-PUBLICATION
```

This fetches the exact public offline ZIP, checks the independent digest,
pinned public publisher key, signed manifest, each game byte/chunk and the
actual recorded identities. It does not recook/re-export the game or use a
private signing key. It builds the new Windows x64 launcher, packages the exact
same signed game, retains the identical launcher setup executable, and runs
native Windows migration, actual save creation, preservation and frozen
launcher authentication in disposable AppData. Artifacts are private staging
only. Workflow cannot publish. The existing offline release remains untouched.

The new stage enables resource capability in the **private candidate** only.
Before production publication, prove native graphical acceptance and two
actual signed game releases through download, reconstruction, restart, save,
rollback, offline startup, denial/cancellation and data-metered decision.
Current synthetic tests exercise the real algorithms but do not prove those
physical native flows or a real measured game-to-game patch. Never claim the
currently public offline release already has online updates. No new signing
keys or local heavy work.

Future `windows-stable-stage.yml` keeps exact protected revision/signer
gates and produces setup plus full signed ZIP/chunks. The resource-stage
workflow selects the new canonical Windows base tag. The original PCK/quality
art is retained; PC launcher work never changes Android builds.

## Protected release sequence (not dispatched)

1. Verify exact private native candidate evidence + checksums. Preserve the
   existing reviewed signing key and its public fingerprint.
2. In a separate protected publication job only, create an exact owner-approved
   Windows stable **draft** targeting the reviewed commit, with
   `--latest=false`. Run `publish_verified_windows.py` with `--chunks`,
   `--zip`, `--launcher-setup`, `--publisher-public-key`, `--version`.
   It defaults to read-only and requires explicit `--publish`,
   `--confirm-version`, `--commit-sha` and
   `WINDOWS_RELEASE_PUBLICATION_APPROVED=yes` to stage assets.
   It verifies setup is byte-identical to the packaged launcher, uploads and
   verifies current immutable blocks, then full ZIP/setup/signature/manifest
   (manifest last). It refuses to amend public stable releases.
3. For each supported prior exact signed full release, generate PCK recipe via
   the existing protected resource stage. Use
   `publish_verified_windows_resource.py` with `--recipe`, `--base-meta`,
   `--target-meta`, `--publisher-public-key`; it authenticates both signed
   manifest bindings, exact decoded literals and asset identities. Explicit
   approval, base/target version, reviewed target commit and
   `WINDOWS_RELEASE_PUBLICATION_APPROVED=yes` are required to publish
   exact dedicated transport. No overwrite, no Latest change.
4. Only after the full dependency and native acceptance gate, separately
   promote the Windows stable draft with Latest disabled. Verify all exact
   metadata and existing Android/old release identities again, then update
   the README's Windows direct download and one-time migration link.
   Current owner has not asked this implementation worker to publish.

Cloud source/synthetic tests: Windows update 30 passed, PCK resource 27 passed
(one optional real fixture skipped), resource launcher/publication 17 passed.
YAML parses; no native candidate workflow run or public mutation is claimed.
