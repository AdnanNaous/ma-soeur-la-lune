# Game Studio Dev Kit integration

[GAME-STUDIO-DEV-KIT](https://github.com/AdnanNaous/GAME-STUDIO-DEV-KIT)
is the game's development reference, pinned as a Git submodule at
`tools/game-studio-dev-kit`. It is deliberately outside the Godot project:
none of the kit's sample content, tooling or documentation enters the APK.

## Reproduce the reference

```sh
git submodule update --init --depth 1 tools/game-studio-dev-kit
```

The pin records the exact reviewed upstream commit. To evaluate a new kit
revision, fetch it and inspect the changes before moving the pin:

```sh
git -C tools/game-studio-dev-kit fetch origin main
git -C tools/game-studio-dev-kit log --oneline HEAD..origin/main
# After review and game tests:
git -C tools/game-studio-dev-kit checkout --detach origin/main
git add tools/game-studio-dev-kit
```

Apply validated recommendations, not new asset downloads or wholesale
rewrites. Use the existing mission content, characters and lighting style.
Mobile acceptance prioritizes legible progression, correct collision,
camera visibility separated from state, and predictable loading and memory.
For release, the tested signed APK must be checked on actual old and new
Android devices; the source suite is not a substitute for device validation.
