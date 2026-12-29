# Native title keyboard regression: exact cause and correction

The second native Windows candidate (run 52538028974, job 162548262140,
head 5581ad9bfc9db5a0395474adc07756dbc3948312) passed original-art import,
desktop quality, legacy saves and the independent letter fixture, then
reported **64 passed / 1 failed** in the 65-check source interaction suite:
`DESK FAIL the title answers to the arrow keys Sound`. The exact first
candidate also reported the unexpected Sound choice.

The actual source explains the platform difference. Main.show_title
automatically opens unseen patch notes on Windows/Android for normal players,
unless Main.testing() or G.bot is true. The original Main.testing()
recognized bot/pilot/wrong/play/at/probe but omitted every --desk-test
route. Thus the native Windows source regression starts on the real
patch-note settings modal, not the root title. Linux does not auto-open
Windows patch notes. The unchanged subsequent Enter/settings interaction
succeeded on the native run, corroborating a modal state mismatch rather
than a generic keyboard failure.

The correction routes explicit --desk-test and --desk-test=<mode> through
the existing test-launch policy. Normal Windows and Android launches still
open unseen patch notes, acknowledged notes stay closed, Android's existing
poll policy remains, preview restrictions and bot restrictions remain.
Root-title keyboard/gamepad arrows traverse visible authored choices in
order even when the menu wraps to two rows; this avoids geometric jumps
when the Windows-only Updates button changes layout. Actual modals,
confirmations, letter reading, title transitions, touch and mobile are not
intercepted. Closing a modal restores the first root selection for
keyboard/pad. The actual existing Menu.close acknowledgment logic is
unchanged.

## Independent evidence

Run against actual shipped policy and exact extracted Desk.title_step source
in Godot 4.6.3 (official stable 7d41c59c4):

```
TITLE_POLICY_CHECKS=50 FAILURES=0
TITLE_DESK_ROUTING_CHECKS=20 FAILURES=0
```

The first tests normal/seen/preview/Android/Windows/test routes and authored
navigation. The second uses actual Godot Controls in one/two rows, an
intentionally reversed geometric collection list, visible choice filtering,
keyboard/pad order and modal/touch exclusions. No game art is required for
these deterministic independent fixtures.

The full DeskTest keeps all prior 65 checks but strengthens the title
assertion from a permissive nine-key lookup to exactly one Down arrow on the
root title. New separate `--desk-test=title` real-input fixture adds 12
assertions: actual root title first arrow, reversal, pad transfer, explicit
unseen note modal, keyboard Close and Picture navigation, persistent
one-time acknowledgment and root-title restoration. Native candidate and
protected stable-stage workflows add both independent pure tests and the
actual title interaction fixture (fresh disposable AppData), without
lowering any existing gates. YAML is parsed and test counts reviewed.

The isolated cloud's previous full-art cache was lost when it suspended;
the preceding exact corrected source had 65/65 Linux full interaction tests,
and native 64/65 before this specific policy correction. This review has not
yet rerun the entire full-art source interaction suite or native Windows
candidate after the title change, because the cloud must reacquire and
reimport original art. No third CI was triggered by this review and no
production release is approved. The real native title fixture and whole
65-check gate must pass before export, signed portable install/smoke and
publication. No laptop or production signer access.
