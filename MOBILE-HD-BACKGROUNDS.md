# Optional HD Backgrounds v1 — immutable original art

The four approved distant backgrounds are the game's unchanged, originally
authored PNGs: `mount.png`, `conif_a.png`, `conif_b.png`, `roofs.png`.
No scripts, PCK mounts, character assets, normal maps, executables, third-party
art, or extraction. All four are 2048 px wide, at most 700 px high, RGBA8,
non-interlaced. Each original's Git blob matches the candidate tree.

Runtime download is pinned to the fixed, public, owner-controlled source commit
`c91920858b1798e59200a2f526ab7f0f27088574`, using the exact raw PNG path for
each approved name. The embedded manifest pins each exact byte length,
SHA256 and dimensions. Total new download: **5,672,746 bytes** (5.67 MB /
5.41 MiB). Missing/invalid files only are fetched on retry; fully verified
files are preserved. A complete verified inventory is required before
returning any HD image. No redirects or external URLs are accepted.

## Offline artifact, optional
A deterministic archive is also available for local testing and distribution:
`ma-soeur-la-lune-hd-backgrounds-v1.zip`, 5,673,152 bytes, SHA256
`05ead0a56d2fb3a22516d0efbb47ac0af56a6848e393e9a3da75a37206fb6260`.
This archive is not necessary for the runtime direct-image download, is not
hosted by this patch, and is not mounted as a resource pack. No separate
GitHub release needs to be created, avoiding /latest update-check disruption.

From a native source checkout containing the original assets:
```sh
python3 source/test/build_hd_background_pack.py --tex-dir project/tex --out-dir /tmp/msll-pack
GODOT=godot bash source/test/run-hd-background-checks.sh /tmp/msll-pack/ma-soeur-la-lune-hd-backgrounds-v1.zip
```
The builder verifies every original against the embedded pins, uses fixed
timestamps/order/permissions and ZIP_STORED, and checks the complete output
hash. The source fixture exercises real PNG decode, malformed bytes, partial
verification, resume bandwidth, simulated redirect rejection and all-or-nothing
activation. It does not issue an actual HTTP request.

## Integrated candidate and real-device gate

The title's Picture settings now offer an explicit Download/Cancel row. It
displays the remaining bytes, asks permission to use the current connection,
and recommends Wi-Fi. A complete verified pack is decoded on a worker only
when the player starts a High, Ultra or Extreme game. Four images total less
than 20 MB decoded; textures upload one per loading frame, outside active
gameplay, and only replace the distant background sheets as a complete set.
The bundled assets remain the fallback. Android gameplay installation,
network cancellation/resume and visual quality require device testing.

Executed 52/52 Godot source checks and separately requested each exact
immutable raw URL over HTTPS: every response was 200, non-redirected, with
the pinned byte length and SHA-256. This verifies hosting, not actual Android
network behavior. The source PNGs and player atlases are unchanged.

Source:
- https://docs.godotengine.org/en/4.8/classes/class_httprequest.html
