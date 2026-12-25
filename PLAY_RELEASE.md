# Google Play, step by step (for later)

Nothing here is needed for the download on GitHub. Check every number against the current Play Console help before you start: Google changes them.

## 1. Before anything else
- [ ] A Google Play developer account (one payment). New personal accounts must run a closed test with testers for some days before they may publish.
- [ ] A private signing key: run `source/new_key.sh`, store the file and password in two safe places. In Play this becomes the **upload key**; let Google keep the app signing key (Play App Signing).
- [ ] Choose the final package name in `project/export_presets.cfg` (`package/unique_name`). It can never change after the first upload.

## 2. The file
- [ ] Play wants an **Android App Bundle (.aab)**, not an APK. In Godot: Project > Install Android Build Template, then in the export preset switch on Gradle build and choose the AAB format.
- [ ] The base download of a bundle is limited to about 200 MB. The game is larger, so the pictures and sounds go into **Play Asset Delivery** packs:
  - an *install-time* pack holds everything, so the player notices nothing. Godot can put its data file into such a pack when "Use APK expansion / asset pack" is chosen for the bundle.
  - do not shrink the art to fit the limit.
- [ ] Target the Android version Play asks for in that year (`gradle_build/target_sdk`). The minimum stays Android 11 (30).
- [ ] Raise `version/code` with every upload. The GitHub build does this by itself (100 + build number).
- [ ] 64-bit (`arm64-v8a`) must be included. It is.
- [ ] Check that the native libraries are aligned for 16 KB memory pages (recent Android versions need it).

## 3. The store page
- [ ] Icon 512 x 512: `project/icon.png`.
- [ ] Feature graphic 1024 x 500: crop `shots/title.jpg`.
- [ ] At least four screenshots from the running game, landscape, no edits.
- [ ] Short text (80 signs): *A sad, beautiful horror story. Nine nights, two sisters, one moon that does not move.*
- [ ] Long text: use the first lines of `README.md`. No spoilers, no "best game" claims.
- [ ] A short video is optional and helps.

## 4. Forms
- [ ] **Content rating**: blood, violence against monsters and human-like figures, dead bodies, fear, a suicide that is mentioned but never shown, death of a young person. Answer honestly; expect an adult rating in most countries.
- [ ] **Data safety**: the game collects nothing, sends nothing and has no ads or purchases. It needs only the vibration permission.
- [ ] **Privacy policy**: a public page is required even if nothing is collected. Text to use:

> Ma Sœur, la Lune does not collect, store or share any personal data. It has no accounts, no advertising and no analytics, and it works without an internet connection. Your progress and settings are saved only on your device and disappear when you remove the app. Questions: (your contact address).

- [ ] Target audience: adults. Do not tick any age group below 18.

## 5. Tests before the public release
- [ ] The automatic player finishes the game at `--skill=1` and `--skill=.45` without errors.
- [ ] One full play on a recent flagship, one on a three-year-old phone, one on a tablet or foldable.
- [ ] Start, leave with the home button in a fight, come back; take a call; turn the sound off; low battery mode.
- [ ] Look at the pre-launch report in Play Console and fix every crash in it.
- [ ] Release to 10 % of players first.
