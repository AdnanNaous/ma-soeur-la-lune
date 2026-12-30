# Windows native signed-update acceptance

This review branch is isolated from the previous Windows bootstrap stage. It does not publish, edit Latest, require a private signing key, access user save data, or export the game again.

## Run gate

Only a separate, explicitly authorized marker-only commit on this branch triggers the workflow:
`WINDOWS-NATIVE-UPDATE-ACCEPTANCE-APPROVED`

Exact file content (one line):
```
VERIFY-SIGNED-WINDOWS-420-421-NO-PUBLICATION
```

## What native CI verifies

- Exact public offline 4.2.0 (1,044,228,557 bytes) and 4.2.1 (1,044,223,442 bytes) ZIP checksums, and both authentic version manifests under the already-approved manufacturer key.
- Disposable native Windows 4.2.0 headless engine creates a save. Launcher-only migration preserves the signed installed data, pointer, existing launcher backup and save. Frozen launcher validates offline.
- Decline results in zero game payload; an interrupted request retains the installed version and save.
- Actual signed v2 updater reads only changed/reusable-content-addressed chunks from a scoped archive-backed fixture transport; checks exact size and SHA-256, duplicates, activation, native target launch, preserved save and authenticated rollback.
- Measured resource-level reuse/compressed literals against identical exact signed PCKs, with exact reconstructed target SHA. This is an unsigned diagnostic only, not accepted by the updater or a downloadable patch. To test genuine v3 resource transfer end to end requires a preexisting authorized publisher signer to generate and sign the real recipe, then staging and native acceptance. The fixture never changes production transport or accepts unsigned metadata.
- Actual original 4.2.0 and 4.2.1 signed content only; no test trust in native runtime. Python patching is restricted to the test transport and decision prompt; it does not change production source or pinned key.
- A physical graphical device test and public network-path acceptance remain separate gates. The fixed transfer may be large given an offset-shifting PCK export; do not promise a small real download until reported evidence exists.

Result artifact: `Windows-native-420-421-evidence`. Inspect `acceptance.json`, logs, exact downloads and reuse before authorizing any public production channel.

## Canonical Windows channel

The launcher first reads a bounded 4 KiB canonical discovery index at the exact repo main-branch raw URL. It resolves the exact Windows numeric tag through a separate 64 KiB metadata cap; all metadata hashes and byte lengths must agree and the existing pinned-signature check is mandatory. Missing index or actual network unavailability falls back to the existing bounded stable-history discovery. Corrupt/mismatched index fails closed. It never downloads payload without explicit approval.

After an official stable release and every referenced current or reused signed chunk are available and verified, the maintainer can use `source/windows/emit_windows_channel_index.py` with exact staged ZIP, launcher, metadata/chunks, and already pinned public key. It verifies the complete local package and immutable GitHub remote asset hashes, sizes, URLs, and stable release state before emitting small canonical JSON. It never publishes. Only an explicitly authorized subsequent main commit may place that exact file at `windows-releases.json`; never publish the index before its signed payloads and native acceptance gates. No index is added to main or this review branch.
