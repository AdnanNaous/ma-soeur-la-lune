# Ma Sœur, la Lune — Android 4.2.3 verified candidate checkpoint

## Authoritative bases and scope
- Public Android 4.2.2 source: `9c55cf88ddf8ee31b7430954cc223ad51b8cde7a`.
- Full official tag `ma-soeur-la-lune-4.2.2`: 995,158,607 bytes, SHA-256 `abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21`.
- Lite official tag `ma-soeur-la-lune-4.2.2-lite`: 642,796,190 bytes, SHA-256 `a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115`.
- Existing Android application identity and signing lineage are unchanged. Stable Android code 138 advances to 139; no Windows build, source-art deletion, public release or canonical link change.
- Candidate source starts at exact owner-name correction `57b58954cebb7289ff6377ca286a50a700daef8e`. All previous Arabic strings including the corrected creator credit are retained. Four new release-note strings are translated.

## Verified prior runtime evidence
- Godot 4.6.3 integrated review [run 52733248529](https://github.com/AdnanNaous/ma-soeur-la-lune/actions/runs/52733248529), source `2c86ed58291b77d2cc260c0f09459654101f5fda`.
- Artifact 18237486917: 24,976,963 bytes, SHA-256 `509997b28c0a6ca36fe0e166855910702fd537ccf92ece7ae21d711c6241c0e6`.
- Existing source suite, 36 frame-pacing checks, 10 Cool sample checks, and five strict actual paired scene comparisons passed.
- The real 100-draw software traversal at 960×400 had matching texture readiness of 1.0 in both lanes and no scheduling trigger. Median 7199.878 → 7191.890 ms; p95 8739.949 → 8602.479 ms; p99 8999.358 → 8984.288 ms. Result `INCONCLUSIVE_NO_SCHEDULING_TRIGGER`. These are software wall-clock values, not device FPS, not proof that a physical phone stutter is fixed.
- Original direct post-processing is retained. The rejected intermediate post-resolution candidate is not included.
- Static/native imported-resource closure passed for 25 exact 1K alternate assets; no assets were omitted in that proof. Potential stored payload reduction 23,075,708 bytes. The final Lite-only disposable staging step must independently repeat the closure, quarantine only the allowlist, compare all existing Full/Lite scenes, and verify final signed absence and all other critical resources. If the pre-staging audit fails, retain all files. No source asset is deleted.
- Lossless RSCC reblock is deferred; do not trade frame pacing for download savings.

## Final acceptance workflow
One explicitly authorized Full+Lite matrix, each uses the proven Godot 4.6.3 Android import and signing path. Exact source blob pins, original CI gates, Arabic name/UI, mip integrity, actual scenes/lantern/touch/cinematics, APK signature/API29–36, original identity/installer permission, and exact same-edition 4.2.2→4.2.3 reconstructed signed delta. Each continuation must retain both signed candidate APKs and delta proofs. A patch that is absent or at least 80% of target is rejected; measure actual bytes before any public claims.

Private drafts only, never publish by automation. Do not assign canonical tags or change the official chooser/Latest until separate reviewer authorization. Physical Android smoothness and actual game save preservation are not established by the software renderer; retain prior native updater fixture evidence separately and state hardware verification honestly.
