# Windows incremental-update research (not a release)

**Keep the existing authenticated schema-2 launcher and first-install package.** These Linux-only scripts investigate future Windows resource-level updates. They never create an executable, launch a game, publish a release, change an installed game, read publisher secrets, or retain a signing key. No original game assets or binaries are included. The candidate evaluated here was the exact preliminary 4.2.0 cross-export, not a physical Windows compatibility test or the final release candidate.

## Reproduce

Requirements: Linux, Python 3 with `cryptography`, C compiler, the owner's authentic legacy Windows ZIP and verified new Windows export directory (EXE, console EXE, PCK). Output must be a new empty path. Read-only source files; approximately 100 MiB peak RAM for the deflate-checkpoint proof. Several full sequential reads and compression passes will take time; do not run repeatedly on a user's laptop. No large extraction: output contains only logs, small research recipe and compiled helper.

```bash
bash source/test/windows_delta_research/run.sh OLD_ZIP NEW_EXPORT_DIR NEW_OUTPUT_DIR
```

These are exact-fixture research scripts using assertions; do not invoke Python with `-O`. The synthetic last experiment expects the exact `scripts/GoalGuide.gdc` resource and size in the measured export; it deliberately alters bytes without making a valid playable script. Do not attempt to run that synthetic target. For other exports, use the first two measurement scripts and adapt the synthetic fixture explicitly.

## Results

See `MEASURED-RESULTS.txt` for original execution output (paths removed; hashes and exact numbers retained). Source format verified against Godot 4.6.3's official `core/io/file_access_pack.cpp` lines 267–328: https://github.com/godotengine/godot/blob/4.6.3-stable/core/io/file_access_pack.cpp. Only plain standalone unencrypted PCK v3 with exact engine version was measured. All 1,048 reused resources were confirmed byte-for-byte, not trusted merely because directory MD5 matched. A random-access streaming reconstruction reproduced the full PCK SHA-256 from actual old copied bytes and actual new literal bytes, including all padding, header, index and reordered resources. The old ZIP's CRC was checked by the deflate checkpoint pass; all three original/new file SHA-256 values were recorded separately. No old archive was extracted. Gear CDC min 4/target ~8/max 16 MiB reused only 10.91%, versus previous fixed 8MiB measurement 9.69%.

| Quantity | Exact bytes |
|---|---:|
| Original legacy compressed ZIP | 1,011,903,931 |
| New PCK | 1,971,803,984 |
| Exact old PCK resource bytes reused | 871,693,487 |
| PCK literals before compression | 1,100,110,497 |
| PCK literals, compressed independently | 518,100,884 |
| EXE literals compressed | 4,798,974 |
| Console literals compressed | 146,480 |
| PCK experimental signed recipe (64-byte signature) | 168,673 |
| Total measured transfer + PCK signed recipe | 523,215,011 |

132 PCK literal assets, 2 EXE assets, 1 console asset, each at most 8 MiB uncompressed. The experiment used a freshly generated in-memory synthetic Ed25519 key; signature verification passed and no key/signature was persisted. **The measured recipe is not a release-ready signed wire protocol:** compressed transport hashes and lengths, full signed EXE/console copy recipes, metadata overhead and publisher trust integration are not implemented. Therefore 523,215,011 bytes excludes the small additional manifest overhead for those fields. The old-to-new comparison is diagnostic, not a promise for arbitrary future releases.

For a deterministic synthetic single-resource length change (+16 bytes), raw literal bytes 176,647 and compressed literals 83,096, while fixed chunk reuse misses 1,795,643,232 bytes. This is not a genuine game change or a performance claim; it demonstrates why changing offsets should not force a whole-PCK download.

## Future launcher integration plan (not enabled)

1. Continue distributing an authenticated full initial installer; existing schema-2 fixed chunk updater stays supported. Legacy 4.1.0 players perform the normal one-time migration, not an unauthenticated patch. Do not introduce a new manifest schema into an old launcher silently.
2. Pin the existing Ed25519 publisher trust key. A future launcher explicitly supports a signed versioned resource recipe, advertised separately from schema 2. Use an exact authenticated installed base version and complete base PCK SHA-256/size, and an exact signed target file SHA-256/size. Select only a recipe for that base; unknown/altered base shows the signed fixed chunk/full option with exact byte estimate and explicit user consent. No silent full fallback, rollback/downgrade, unverified executable download or private-key access.
3. CI builds the target reproducibly from a fixed Godot version, import options and deterministic stable resource packs. Treat plain PCK v3 index metadata only as candidate hints, require bounded entries/offsets and compare every prospective reuse SHA-256 and bytes at build time. Reject encrypted/sparse/unknown flag formats or malformed ranges. Build copy operations from approved source file offsets only, not arbitrary paths or file names. Record every target span in order, include header/directory/padding literals and check exact signed target length and hash before release. Old/new source order need not match.
4. Recipe contains base and target identity, monotonic release version, file-level target identity (approved names only), bounded operations (`copy_offset`, `size`, raw SHA-256 or `data_offset`, `size`), literal assets with immutable release origin, raw length and SHA-256, compressed length and SHA-256, compression mode (`raw` or independent zlib), a full concatenated literal SHA-256, and localized changes. Canonical JSON ≤2 MiB, ≤980 release assets, explicit per-file operation count cap (e.g. 20k), total file sizes ≤ existing 8 GiB cap. Every integer checked before arithmetic, no duplicate keys, no unbounded allocation/decompression. Validate signed metadata first; reject unknown flags/version/fields, negative/overflowed offsets, duplicate/ambiguous assets, overlapping/incorrect target coverage, trailing bytes and invalid compression stream termination.
5. Each literal asset is independently bounded to ≤8 MiB expanded bytes, verified compressed SHA and length before decode, hard output limit before allocation or write, exact end-of-stream/no trailing bytes, verified raw SHA and length. Persist only complete authenticated assets; incomplete downloads may be discarded or resumed only with verified range semantics. Plan metered transfer and storage before download, include target staging plus missing compressed/decoded data and reserve; preserve existing installed files and saves. If an asset/change fails, stop and offer retry. Do not silently fetch entire game.
6. Reconstruct each file by streaming exact local random-access copy offsets (verify complete base once and each copy digest) and signed literals into an exclusive new staging version directory. Verify full target file length/SHA-256 and all required files; no in-place patching. Flush and atomically activate existing launcher version pointer only after successful validation; preserve previous launchable version and user saves. Never run reconstructed executable or load PCK prior to complete authentication. Rollback only to a known locally authenticated prior version; no arbitrary path traversal/symlink reparse points.
7. Before production: independent security review plus property tests for altered signature/hash/base/offset, malformed ZIP/PCK indexes, integer overflow, duplicate JSON keys, incorrect/truncated/trailing compressed stream, decompression bomb, duplicate chunk/source version, insufficient disk space, interrupted download, cancelled user consent, concurrent updates, failed final digest, atomic activation failure and rollback. Run tests against two real signed published builds and a clean/updated Windows device with real launch/save continuity. Gate production adoption, first collect actual no-change and small genuine script-change export results. Keep existing fixed chunk fallback until the new launcher has passed device and security gates.

Prefer separating authored content into stable deterministic packs in later releases: per-world art/audio remains cached while small code/localization packs change independently. Do not rebuild or reimport unchanged assets just to publish a small patch. Patch durability takes precedence over a small byte-size claim.
