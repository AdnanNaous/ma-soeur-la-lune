# Lite presentation review — 2026-12-30

Base: published Lite source `ca409dc6cb572e3a5447743e3c4fee16fb6d5011`. This isolated source review is not a release or a new APK. No action IDs, controls, story catalogs, quest conditions, world map geometry, textures, save/version identifiers, release markers or workflows changed.

Owner device feedback addressed:
- Explicit **Back** in the title settings/updates menu; **Language** instead of Letters. The `text` settings identifier is unchanged.
- Keep authored navigation geometry and touch/focus behavior. Arabic labels align right inside their own lanes, with fitted sizes and matching selection highlight. Arabic settings titles align with their wrapped descriptions. English retains the established layout.
- Center the Arabic subtitle under the logo, without splitting Arabic lettering.
- Keep the last two short Arabic dialogue words joined for presentation only (one ordinary space becomes a nonbreaking space in the displayed RTL string). Canonical dialogue text and character positions used by typing remain intact. Both speaker name and body receive the same inset.
- Replace the existing yellow current-objective ring with a small soft silver diamond and downward pointer. All existing mobile/tips/control/visibility/combat/puzzle/valid-target conditions are unchanged; no new scene objects, reveal or light.
- Raise the contrast of existing world writing with muted rose/silver type and dark outline; preserve exact clue, rotation, position and scene lighting. This is visual polish, not a world layout redesign.

## Cloud source verification
Godot 4.6.3 official; bundled Arabic and four Latin font Git blob hashes matched the published commit. Exact modified source inputs and Arabic catalogs matched that commit. Source-only import reported no script/parse/compile errors.
- Actual Arabic story/menu/layout tests: 232 passed, 0 failures, including both owner-reported style dialogue samples at four widths, navigation at three widths at large font size, title centering and unchanged English.
- General bilingual integration tests: 31 passed, 0 failures.
- Arabic UI catalog: 2,407 passed, 0 failures; 782 entries.
- Goal guide target and marker geometry: 57 passed, 0 failures.

## Before publishing a new Lite build
Headless test evidence is not a screenshot or real-device test: the cloud source fixture has no world art or active display. On the user's Android phone, compare old and new settings in both languages at normal and maximum text scale; inspect title and first dialogue including the final line, right-to-left focus/scroll, on-screen marker against dark and bright scenery, world writing contrast, and normal interactions/tips-off/puzzle/combat. Verify identical save/update identity and no unintended gameplay change. Review package size and distribution gate separately. Do not promote until owner tests exact candidate.
