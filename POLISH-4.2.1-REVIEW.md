# 4.2.1 mobile repair and Windows fidelity candidate

Owner's physical 4.2.0 Lite test identified severe opening village stutter and missing weapon effects, not an APK-size problem. He also requested clearer Arabic/English UI, a better integrated objective cue and direct downloads. Current public Full, Lite and Windows builds remain immutable; this branch is an isolated candidate.

## Mobile Full and Lite
- Restore the connected, bright two-layer lantern strike trail. The old mobile path drew five faint pools and returned before slash rendering. Mobile keeps 18/12 sample bounds and avoids allocating the unused desktop slash shader. Desktop keeps its authored slash.
- Medium mobile world render height cap: 720 px, versus nearly native 838 px on the owner's screenshots (~26% fewer world pixels under that assumption). During actual sustained severe frame lateness in the manual-preset village, independently use temporary 0.90/0.80/0.70 render-only scale steps, restore after 30 stable seconds per step. Never switch Q tier, shadow or water flags, puzzle rules, geometry or visible-art residency thresholds. Existing opt-in thermal policy remains for its users. This is a measured-frame policy, not a claimed physical FPS improvement.
- Defer only oversized, already-resident detail upgrades while moving (bounded 6 seconds); first visible art, downgrades and loading transitions never wait on that policy. No changes to original map collisions, puzzle rules, audio or cinematics.
- Back and Language explicit, Arabic directional text lanes and line wraps improved, original canonical story text preserved. World cue lettering has more readable subtle outline; goal ring replaced with subdued silver diamond using existing targeting rules.

## Windows
- Keep original full art and Compatibility/ANGLE profile; High supports up to 1440p, Ultra native 2160p, Extreme up to 2880p vertical world resolution with existing 1.25x super-sampling, 7680px bounds for wide screens. Optional Extreme 8x room MSAA, smoother bloom and Windows-only 8x anisotropy budget for opted-in materials. Automatic RTX 3050-class High and other adapter recommendations unchanged. These are higher optional quality ceilings, not a claim of tested FPS or a switch to an unvalidated renderer.

## Verification
Native 4.6.3 focused tests (desktop 187, lantern 18, transition budget 47, Arabic/English source catalog, story, goal targeting); integrated source suite and full actual renderer/package gates. Actual Medium opening village framebuffer is tested at the owner's screenshot dimensions, with calibrated world-render pixels documented. Upload signed Android drafts separately (Full/Lite version 4.2.1 code 137, same signer), keep existing 4.2.0 links unchanged until actual package verification and physical owner acceptance. Windows candidate preserves old current public preview; additional physical testing required. No laptop heavy build. No automatic delta updater activation.
