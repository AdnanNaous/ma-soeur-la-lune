# Optional Windows resource delta — standalone integration candidate

**Not enabled in the existing launcher, production CI or public releases.** The first new installer uses the already-reviewed signed schema-2 release model. An unsigned legacy install must never be accepted as a schema-3 base. The implementation here is a future optional fast path on top of two exact independently publisher-signed schema-2 releases, not a replacement for full-file/fixed-chunk recovery.

The underlying measured research is in `source/test/windows_delta_research/`. Real previous PCK bytes: 871,693,487 reused / 1,100,110,497 literal; 518,100,884 compressed PCK literal bytes and 132 assets; actual target SHA-256 `6d185a483173f4b4b020ccbb848aea7676c41121d319e9b9d98fb4e4121190b8`. The synthetic +16-byte script change demonstrated 83,096 compressed literal bytes rather than 1,795,643,232 fixed-chunk raw missing bytes. These are diagnostic measurements of the preliminary export, not a promise for future release sizes. Production schema3 additionally includes strict signed compressed asset identities and both full-manifest identities; recipe overhead differs slightly from the prior research prototype.

## Release-side generation

`build_pck_delta.py` is an explicit protected-CI entry point, not a workflow. It requires the same existing authorized Ed25519 key and pinned SPKI fingerprint as `publisher_sign.py`, supplied through the protected signing environment. It creates no key, never writes private key material, does not publish anything, and leaves the current release tools untouched. Run only after a preceding release and a new candidate have independently passed their full signed schema-2 manifest and real-device/release gates. The caller must authenticate official download origin and exact published metadata of the previous base, not use an unknown archive.

```bash
python source/windows/build_pck_delta.py \
  --base-game BASE_VERIFIED_GAME_DIR --base-meta BASE_SIGNED_METADATA_DIR \
  --target-game TARGET_VERIFIED_GAME_DIR --target-meta TARGET_SIGNED_METADATA_DIR \
  --out NEW_PATCH_OUTPUT_DIR
```

The generator verifies exact signed PCK sizes and SHA-256 values, accepts only plain standalone Godot 4.6.3 PCK v3, caps paths/entries/offsets, rejects duplicate paths/overlapping ranges/unsupported flags, and never extracts individual resource files by path. Candidate resource identity comes from directory metadata, but reuse requires actual byte equality and per-copy SHA-256. It includes header/index/padding bytes as literals and supports reordered source resources. Literal chunks are independent ≤8 MiB raw blocks, compressed deterministically with zlib level 6 when smaller (otherwise raw), deduplicated by raw SHA-256, with signed transport and raw size/digest. Canonical signed schema3 JSON ties exact base/target version and PCK identity to both original signed full-manifest SHA-256 values, plus exact ordered copy/literal operations and whole literal-stream digest. It is capped at 2 MiB and 980 unique assets. The generator reconstructs/hashes the exact target in streaming proof mode before writing signed metadata; no full target copy is generated for the proof. A patch larger than the full target PCK is not emitted.

Dedicated release tag proposed by `release_tag(base_version,target_version)` is `ma-soeur-la-lune-windows-pck-delta-BASE-to-TARGET`. This avoids inflating Android/latest release API assets, keeps the existing schema-2 full-release manifest/namespace stable, and bounds a patch's assets separately. Do not publish until the launcher owner has approved URL and discovery rules. The generator output has a fixed manifest/signature name and `winpck-<transport-sha256>.bin` names; there is no supplied URL or arbitrary filename in the recipe. Metadata and assets must be uploaded atomically to an authenticated owner-controlled exact prerelease first, then independently downloaded and verified. Keep immutable old full manifests for supported bases.

## Launcher integration contract

The launcher owner retains the existing msvcrt launcher lock and checks direct game process launches, uses the already embedded publisher public-key fingerprint, and obtains explicit user consent. The module's `launcher_lock_held=True` is a caller contract, not an independently acquired mutex. The owner should first fetch only bounded recipe metadata (≤2 MiB + 64-byte signature), using an exact known official GitHub release/tag/name and the pinned Ed25519 publisher. The target signed full schema-2 metadata is still required. Use normal signed fixed-chunk path if resource recipe is absent or base identity does not match; compute and show a **fresh** fallback byte/disk estimate and ask for consent. This module never downloads or silently chooses fallback.

```python
plan = pck_delta.plan_update(root, recipe_raw, recipe_sig, target_raw, target_sig, pinned_public_key)
# Show plan["missing_bytes"], plan["required_space"], plan["free_space"].
# Require explicit user consent; do not silently spend metered bandwidth.
result = pck_delta.apply_update(
    root, recipe_raw, recipe_sig, target_raw, target_sig, pinned_public_key,
    fetch_literal, fetch_fixed,
    approved_download_bytes=plan["missing_bytes"],
    approved_consent_id=plan["consent_id"],
    launcher_lock_held=True,
    progress=progress_callback,
    cancelled=cancel_callback,
)
# Optional cleanup only after successful activation, under the same lock:
update_core.prune_verified_old_versions(root, pinned_public_key)
```

- `fetch_literal(name, expected_bytes, exact_delta_tag)` must enforce the official repository, exact derived tag, HTTPS/approved GitHub redirect hosts and signed basename, request deadline and strict response byte cap **at the network boundary**. This module intentionally has no network provider; it checks exact signed compressed length/SHA-256 again before inflating. The existing `fetch_fixed(name, expected_bytes, source_version)` remains the verified schema-2 path for non-PCK file chunks. Never accept an arbitrary URL, filename or executable from metadata. A real launcher must authenticate and bind its configured SPKI fingerprint before calling these functions.
- A verified installed schema-2 base manifest/signature must be available in existing `manifests/`; the complete installed folder is verified against it before any fetch. The recipe's both full manifest digests, PCK identity, and monotonic version are bound. Altered/unsigned/unknown base is denied, not repaired silently. Planning does read-only authentication and disk estimation. The consent identity binds target/base/recipe and exact transfer requirement; stale approval fails. Full target size + unique compressed PCK payload + 64 MiB space is reserved conservatively to retain both prior and new versions; metadata overhead is small and fetched before this payload approval.
- Unique literal assets are downloaded once; repeated references reuse only an authenticated compressed cache file in an exclusive temporary directory. Each raw expansion is capped at signed length + 1 byte, and exact EOF/length/no trailing/no concatenated streams and raw digest are checked. A crash/interruption may require retrying completed transfers; no partial network resume or automatic whole-file fallback is promised. Cancellation checked between bounded I/O operations; actual network cancellation still depends on the launcher callback. A failed operation never flips the active pointer. An unexpected path/file in an owned staging directory is retained rather than recursively deleted.
- The PCK base is hashed on the same open handle that supplies random-access reads; every copy range is checked, and the whole literal stream and final target PCK hash must match. Non-PCK files use existing signed fixed chunks, with exact download consent. The full staged version is checked against the signed target schema-2 manifest, fsynced, renamed to a new version dir, metadata stored and active pointer atomically switched. No downloaded content is run or loaded by this module. Current and previous version folders and saves are not modified. If activation fails after verified rename, the inactive verified version is retained; a fresh plan can activate it with zero transfer. Rollback delegates to the existing authenticated rollback function under the launcher lock.
- This module deliberately does not prune any older folders. After successful activation only, owner may call `update_core.prune_verified_old_versions` to keep current + previous and remove only older fully authenticated exact managed folders. Unrelated/legacy/unfamiliar paths and saves remain untouched; current/previous always remain. Caller must not do pruning before activation.

## Verification and remaining gate

```bash
python source/test/test_windows_pck_delta.py
# Optional read-only source fixture, exact preliminary export only:
MSLL_REAL_PCK=PATH_TO_ACTUAL_PCK python source/test/test_windows_pck_delta.py
```

28 tests passed when the real source fixture was available. CI/default suite passed 27, one optional test skipped. The test signing material is the public RFC8032 section 7.1 vector, not a generated or production key. Tests include canonical signature and duplicate JSON rejection, wrong signed manifest identity, unsigned legacy/changed base, range/overlap/overflow/boolean/path restrictions, malformed PCK directory, zlib truncation/trailing/bomb/wrong raw/transport hash, dedup download-once, incorrect copy and complete target SHA, non-PCK corrupt asset, exact consent/lock/space, stale plan, interruption/cancellation cleanup, pointer failure retry, rollback and verified-only post-success pruning. The real PCK directory parser read 1,968 entries in the existing 1,971,803,984-byte export; the optional small packaging fixture uses the actual 1,719-byte GoalGuide.gdc resource, deliberately appends 16 nonplayable bytes to shift following offsets, and reconstructs exact target bytes (2,020 literal / 1,942 compressed bytes in the mini fixture). It is not a live game change or a real Windows execution test. Prior real full-PCK comparison is preserved separately; no unsigned legacy archive is accepted by this production generator and no production signer used in this task.

**Before enablement:** independent security review, strict callback URL/redirect/size enforcement, actual Windows launcher mutex/direct-launch testing, signed dedicated prerelease discovery and authenticated previous full manifests, tests on two real signed published builds including genuine small script update, actual Windows install/restart/save/rollback, and release gate approval. The module relies on the user-owned install tree and existing launcher lock, not an OS security boundary against local administrators actively racing filesystem handles. Python's path checks reject ordinary symlinks/reparse points but cannot by themselves eliminate every hostile local TOCTOU race; use install-directory ACLs/Windows handle-based defenses in a hardened launcher. No production publication or update behavior is enabled by this branch.


## Isolated launcher integration review

The reviewed optional launcher path now uses only the exact stable full v2
signed manifest pair and exact installed verified signed base before any
network update. It derives the exact patch API/release tag from those two
versions, requires a non-draft prerelease, authenticates recipe signature and
both manifest digests, and checks that all remote uploaded literal metadata
exactly matches the signed recipe. Canonical initial paths, one HTTPS
release-assets.githubusercontent.com redirect (verified real numeric-repo/UUID
path shape), strict response byte limits, no second redirect, and request
deadline protect the network boundary. No package-supplied URLs are accepted.
A missing exact patch tag (only canonical API HTTP 404) offers displayed
fixed-block size/disk plan with a fresh affirmative prompt. Invalid/tampered
metadata or interrupted resource download is reported and **never** silently
falls back; an explicit `--fixed-update` retry can ask for a fresh fixed-block
download. Declining a resource plan keeps the current game unchanged.

The resource path always asks fresh consent for exact compressed bytes and
rollback-safe space and reports transfer progress; after verified atomic
activation only, existing verified-only pruning runs under the launcher lock.
The launcher re-resolves the authenticated active executable for restart, and
the existing authenticated rollback restores the previous version; AppData is
never accessed by the update transaction. Preview and unreviewed stable
builds retain `RESOURCE_DELTA_ENABLED=False`. The explicit
`build_launcher.py --enable-resource-delta` flag is forbidden in previews.
Do not set it for production until two actual signed release builds and the
native Windows update/install/play/rollback gates pass. A stable disabled
launcher cannot magically acquire this feature later: ship the first public
resource-capable launcher only after this gate, or disclose any later
one-time launcher replacement. No unauthenticated bootstrap adoption.

Manual protected `.github/workflows/windows-resource-patch-stage.yml`
authenticates exact selected generator SHA, exact successful protected target
stable-staging run and head SHA, and exact older public stable signed full
portable ZIP. The latter is checked against trusted GitHub asset digest;
both portable ZIPs are authenticated against the pinned publisher key before
extracting only the named PCK and metadata to isolated scratch. A protected
signing step creates the deterministic recipe + bounded literal assets, and
the generator verifies reconstructed target SHA before emitting. Artifacts
are private workflow outputs; the workflow has contents/actions read only
and never creates or edits releases. The publication gate must separately
verify the signed artifact and publish the dedicated exact tag as prerelease,
with latest disabled, before any target stable release is promoted. This
review **does not enable the flag, run the signing workflow, or publish assets**.

Independent real selection fixtures use the public RFC8032 test vector only:
24/24 v2 tests; all 28 resource module tests with optional read-only corrected
PCK fixture; 16/16 launcher integration tests, including archive authentication,
exact URL/CDN boundary/404 handling/byte caps, no silent fallback, lock/base
trust, consent, exact restart path and rollback. Synthetic reordered 300KB
PCK + changed console transfer measured 187 bytes by resource recipe versus
300,319 bytes by fixed-block fallback. Real corrected PCK mini-resource
fixture (not a playable update) reconstructed exact bytes using 1,942
transport literal bytes. Two real signed release builds and native Windows
install/restart/rollback remain mandatory; no real small public patch claimed.
