# Bilingual text runtime

English remains the default and the original Latin font resources are
unchanged. Arabic is an explicit saved preference (`G.cfg.language`:
`en` or `ar`). `G.set_language("ar")` persists through SettingsStore
and emits `language_changed`; a settings screen may refresh its existing
spatial layout. Never use translation strings as gameplay identifiers or
flip the game controls/global scene direction.

## Catalog and rendering API
- `res://data/ar_ui.json` and `res://data/ar_story.json`: exact original
  English source string key, translated Arabic value. Unknown source stays
  English; no runtime translation/remote dependency. Keys containing
  positional/named placeholders retain the same exact placeholder sequence.
- `I18n.tr_text(source)`, `I18n.fmt(source, values)`, `UI.display_text`,
  `UI.display_font`, `UI.text_size` and `UI.paragraph_size` translate and
  measure with the same font/direction. Translate a format before formatting.
- `UI.label/para/txt/txtc/ink` and the standard button renderer use the
  display layer. `UI.Btn.text` stays an English source key to preserve
  keyboard/controller bindings and tests. Custom subclasses drawing text
  directly must use display helpers for both drawing and measuring.
- `UI.set_label_text(label, source, original_font)` updates existing
  Label text, font and explicit direction. Arabic paragraphs use right
  alignment; existing menu placement remains LTR. Dialogue names, choices,
  captions and RichTextLabel use the content-specific direction; Arabic
  typewriter uses after-shaping reveal, while custom ink uses a full-shaped
  fade to avoid broken letter joins.

## Font attribution
Amiri Regular (Arabic Naskh, version 1.002 as in Google Fonts metadata), 431,116
bytes, includes its exact upstream SIL Open Font License 1.1. Font SHA256:
`ab391c4147d054c48976e98322ad0eefe1427aa0e0502a12a4c75d80a70cfcd7`.
License SHA256:
`72de68e5954f4fdd24702292ef5a32f003ca960ec9330dc86e5eefb5dffb9b22`.
Sources:
- https://github.com/google/fonts/blob/main/ofl/amiri/Amiri-Regular.ttf
- https://github.com/google/fonts/blob/main/ofl/amiri/OFL.txt
- https://github.com/aliftype/amiri

The Arabic font is a project resource, not a computer-installed font.
Include `fonts/Amiri-OFL.txt` in both export presets' non-resource include
filters and identify Amiri/SIL OFL in credits. Keep this license alongside
the redistributed font.

## Verification
`GODOT=godot bash source/test/run-i18n-checks.sh` runs the source-only
fixture using disposable user data and synthetic catalog keys. It covers
English default/restoration, saved preference, exact lookup/fallback,
placeholder checks, actual Arabic font glyph, mixed Arabic/English shaping,
RTL wrap bounds, dialogue direction, and button identity. It does not
test actual catalog completeness or full game screenshots. Full localization
requires the translated catalogs and explicit display wrappers for all
custom surfaces; visual/device testing remains mandatory.
