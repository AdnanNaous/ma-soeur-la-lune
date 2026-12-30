# Windows final signed private staging

Exact acceptance baseline: 8affeaee0bc750417def26e37b04847119d1bc58; prior native run 52702463031, artifact 18219914405 (SHA-256 295f26ae27992a63e70fb9e011534f59417660f9c644c3a6e4fff1998e318347).

The prior signed fixed transfer was 1,866,941,476 bytes, larger than the compressed installer. This revision refuses any automatic update payload at or above verified full ZIP size; the current version and saves remain intact, and the user may explicitly open the smaller official complete download. It still refuses unverified transfer-size fallback.

The marker-only commit on this isolated branch triggers one protected native Windows CI job. It retrieves the exact original signed 4.2.0 and 4.2.1 ZIPs, builds only the updated launcher (no game recook), signs the real PCK recipe under the existing authorized publisher key, and verifies exact resource transfer, consent, interruption, save and rollback against both authentic games. Resource download must be smaller than complete ZIP, and fixed transfer must be larger for this known pair.

Only after all these gates pass does the job create/update three exact PRIVATE drafts: current content blocks, resource recipe transport, and stable Windows game/launcher. Every remote file's SHA and size are verified; dependencies precede metadata; no public promotion, main mutation, key exposure, or Android Latest change. The candidate canonical index and exact remote IDs/asset digests are saved in the small evidence artifact. The index is not valid for publishing until all transport/stable drafts are public and verified. Root must independently verify run, exact draft metadata, current Android Latest preservation, and authorize promotion in dependency order (chunks, resource transport, stable only with Latest disabled), then emit/check the public canonical index. Live network smoke and actual graphical device acceptance remain separately scoped.

Marker filename: WINDOWS-FINAL-SIGNED-STAGE-APPROVED

Exact line: STAGE-SIGNED-WINDOWS-420-421-PRIVATE-DRAFTS-ONLY

No other file may change in the marker commit.
