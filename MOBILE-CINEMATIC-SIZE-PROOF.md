# Android-only cinematic size proof

Review base: `0a55fd8d0e3c87b7298afce930631834333a0219`. All eleven original clip bytes independently match that commit's Git blob IDs. The source and Windows clips remain unchanged. Only the disposable Android candidate CI checkout is optimized, after existing quality gates and before its signed export. No gameplay, dialogue, music, audio resources, geometry, or player textures are altered by this pass.

The source manifest contains exactly eleven silent Theora OGV clips. Each candidate preserves the original codec, 1280×720 dimensions, 24 fps, aspect, pixel format, timestamps for every decoded frame, format and stream durations, color metadata, and any audio streams/packets (none in these originals). The first accepted candidate is quality 6, otherwise quality 7; an unacceptable or unavailable encode keeps the exact original bytes. Both quality settings are accepted only at all-frame SSIM mean >= 0.975, every frame >= 0.950; luminance mean >= 0.970 and every frame >= 0.940; with at least 5% measured size saving. No frame dropping, timing or dimension changes are allowed. CI retains detailed per-clip proof and checks exact staged hashes and sizes in the signed Android APK.

## Local actual authored clip evidence

On FFmpeg 7.1.6, all eleven pass, including the title after quality 6 correctly failed and quality 7 passed. Exact Godot 4.6.3 headless playback reached the authored completion and emitted `finished` for every optimized clip (11/11); the independent FFmpeg all-frame SSIM proof covered all 4,284 frames. A real-payload ZIP fixture with all eleven optimized OGVs verifies the complete exact-byte packaging check; this fixture is not a signed APK. Four unit test groups and workflow YAML parsing pass.

| Clip | Original bytes | Android staged bytes | Accepted quality | Mean SSIM | Frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| keeper2.ogv | 4,438,482 | 1,915,485 | 6 | 0.979766 | 144 |
| keeper3.ogv | 6,013,516 | 2,448,353 | 6 | 0.978388 | 144 |
| s_bed.ogv | 2,003,603 | 1,110,094 | 6 | 0.990690 | 336 |
| s_fall.ogv | 8,928,592 | 4,765,630 | 7 | 0.982895 | 384 |
| s_grave.ogv | 9,996,968 | 5,739,683 | 7 | 0.981017 | 372 |
| s_ice.ogv | 3,839,814 | 1,857,131 | 6 | 0.990116 | 468 |
| s_last.ogv | 9,238,385 | 3,416,437 | 6 | 0.979916 | 480 |
| s_quarrel.ogv | 13,002,723 | 5,265,601 | 6 | 0.978974 | 372 |
| s_rise.ogv | 17,375,586 | 8,587,948 | 7 | 0.979077 | 480 |
| s_two.ogv | 6,267,643 | 2,763,481 | 6 | 0.987493 | 528 |
| title.ogv | 13,041,042 | 6,583,440 | 7 | 0.981822 | 576 |

Total: 94,146,354 → 44,453,283 bytes, saving **49,693,071 bytes (52.8%)** for the eleven raw OGV streams. Worst accepted clip mean SSIM 0.978388, lowest individual frame SSIM 0.974651, worst clip mean luma SSIM 0.971521, lowest individual frame luma SSIM 0.965100. The existing optional second-stage texture gate is independent; actual complete signed APK size is unknown pending the next fully integrated CI candidate. These results are not a physical-phone FPS or playback-performance claim.
