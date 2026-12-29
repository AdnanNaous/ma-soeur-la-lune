# Final bounded software-render proof correction

Review base: `c8c08c1ab457ce4f532a84c90ffe42c2e1200be1`. Evidence: completed Android candidate run `52579616522`, artifact `18172450842`, `second-stage-baseline/areas.log`. That signed candidate retained first-stage textures and measured 1,064,487,262 bytes. Its cinematic and signing verification succeeded. Optional stage2 was not applied; this correction does not claim it will pass.

## Measured failure, not a texture residency fault

At house coordinate `28040:-4`, the first renderer attempt consumed 50.825s for two accepted draws; real texture uploads then finished in 5ms. The retry consumed 51.943s and reached 102.773s cumulative real wall time, with two draws accepted before the original 90s limit rejected the last draw. The final proof state had no issues, correct Ultra quality and location, full texture and room readiness, and zero pending/queued/flying work. Earlier eight captures were measured at 11.578–37.760s per point.

This changes only the **editor-only 90s wall deadline to 180s** (77.227s above the measured failing wall time). The distinct cumulative texture residency budget stays 45s, maximum attempts and required consecutive actual post-draw frames stay three, and every readiness, location, unchanged camera/player, exact renderer dimensions, non-blank and pixel-comparison threshold remains unchanged. `Shots.gd` remains excluded by both shipping export presets.

## Process bounds and unchanged coverage

The first five and next three measured points remain grouped. `28040:-4` and `31300:-474` run alone; remaining unmeasured points are paired to bound independent renderer startup/memory and work. All 20 original positions and order are unchanged, and both baseline and compact use the identical plan and isolated Ultra settings. No more than 420s per independent renderer process; a 35-minute sweep work budget shortens the final process timeout if needed (original 15s termination grace is retained). The candidate's existing 120-minute job cap is unchanged. These are finite upper bounds, not measured runtime for the new complete sweep; the actual whole sweep must still be captured in CI before any compact texture proof is accepted.

## Local validation (not actual rendered game evidence)

- Godot 4.6.3 exact helper-source fixture: 24 checks, zero failures.
- Actual shell-plan invocation: 3 groups; 20 exact ordered unique positions, singleton heavy points, later pairs, caps and three post-draw frame checks enforced; `bash -n` passed.
- Strict synthetic capture verifier: 5 groups passed; full-scene comparison verifier group passed, including blank rejection. Actual scene/pixel verification still required.
- Android workflow YAML parsed, unchanged 120-minute job cap; new regression tests execute before real optional stage2 capture.

No runtime asset, gameplay, Windows export, signing, publication, marker, or released file has been modified in this review.
