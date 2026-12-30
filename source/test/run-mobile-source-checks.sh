#!/usr/bin/env bash
# Source-only mobile regression suite: no art downloads, no device claims.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/msll-mobile-source.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/pure/scripts" "$tmp/game" "$tmp/.cache" "$tmp/.data" "$tmp/.config"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
cat > "$tmp/pure/project.godot" <<'GODOT'
[application]
config/name="MSLL Source Unit Tests"
[rendering]
renderer/rendering_method="gl_compatibility"
GODOT
for script in I18n MusicBlend TestMusicBlend GoalGuide TestGoalGuide TransitionBudget FramePacing TestFramePacing MobileTransitionCard UpdateCheck AndroidDeltaDownload ApkDelta AndroidApkIdentity SettingsStore PuzzleRules LanternFxBudget CameraPresentationBudget TestCameraPresentationBudget TestLanternFxBudget TestTransitionBudget TestUpdateCheck TestSettingsStore TestPuzzleRules; do
    cp "$repo/project/scripts/$script.gd" "$tmp/pure/scripts/"
done
# Optional verified public metadata fixture, never required to hit the live network in unit tests.
if [[ -n "${MSLL_RELEASE_FIXTURE:-}" ]]; then
    cp "$MSLL_RELEASE_FIXTURE" "$tmp/pure/live_release.json"
fi
run_test() {
    local dir="$1" expected="$2" label="$3"
    shift 3
    "$engine" --headless --path "$dir" "$@" 2>&1 | tee "$tmp/$label.log"
    grep -Eq "$expected" "$tmp/$label.log"
    if grep -Eq 'SCRIPT ERROR:|ERROR:' "$tmp/$label.log"; then
        echo "Source test errors in $label"
        exit 1
    fi
}
for project in pure; do
    "$engine" --headless --path "$tmp/$project" --editor --import --quit > "$tmp/import-$project.log" 2>&1 || { cat "$tmp/import-$project.log"; exit 1; }
    if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error|Failed to load script' "$tmp/import-$project.log"; then cat "$tmp/import-$project.log"; exit 1; fi
done
run_test "$tmp/pure" '^UPDATE_CHECK_TEST checks=[1-9][0-9]* failures=0$' updater --script res://scripts/TestUpdateCheck.gd
run_test "$tmp/pure" '^SETTINGS_STORE_TEST checks=[1-9][0-9]* failures=0$' settings --script res://scripts/TestSettingsStore.gd
run_test "$tmp/pure" '^TRANSITION_BUDGET_TEST checks=[1-9][0-9]* failures=0$' streaming --script res://scripts/TestTransitionBudget.gd
run_test "$tmp/pure" '^FRAME_PACING_TEST checks=[1-9][0-9]* failures=0=[1-9][0-9]* FAILURES=0$' rules --script res://scripts/TestPuzzleRules.gd
run_test "$tmp/pure" '^LANTERN_FX_CHECKS=[1-9][0-9]* FAILURES=0$' lantern --script res://scripts/TestLanternFxBudget.gd
run_test "$tmp/pure" '^CAMERA_PRESENTATION_CHECKS=[1-9][0-9]* FAILURES=0$' presentation --script res://scripts/TestCameraPresentationBudget.gd
run_test "$tmp/pure" '^GOAL_GUIDE_CHECKS=[1-9][0-9]* FAILURES=0$' goals --script res://scripts/TestGoalGuide.gd
run_test "$tmp/pure" '^MUSIC_BLEND_CHECKS=[1-9][0-9]* FAILURES=0$' music --script res://scripts/TestMusicBlend.gd
# These scenes exercise actual game classes with no production art or exported APK.
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/game/"
cp "$repo/source/test/ControlSafety.tscn" "$tmp/game/ControlSafety.tscn"
"$engine" --headless --path "$tmp/game" --editor --import --quit > "$tmp/import-game.log" 2>&1 || { cat "$tmp/import-game.log"; exit 1; }
if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error|Failed to load script' "$tmp/import-game.log"; then cat "$tmp/import-game.log"; exit 1; fi
run_test "$tmp/game" '^CONTROL END: [1-9][0-9]* passed; 0 failed$' controls res://ControlSafety.tscn -- --control-safety
run_test "$tmp/game" '^COOL_SAMPLE_TEST checks=[1-9][0-9]* failures=0$' thermal res://scripts/TestCoolFrameWindow.tscn -- --control-safety
run_test "$tmp/game" '^MOBILE_SWIPE_CHECKS=[1-9][0-9]* FAILURES=0$' swipe res://scripts/TestMobileSwipe.tscn -- --control-safety
run_test "$tmp/game" '^EPILOGUE_CHECKS=[1-9][0-9]* FAILURES=0$' epilogue res://scripts/TestEpilogue.tscn -- --control-safety
run_test "$tmp/game" '^MOBILE_HARDWARE_CHECKS=[1-9][0-9]* FAILURES=0$' hardware res://scripts/TestMobileHardware.tscn -- --control-safety
run_test "$tmp/game" '^COMBAT_READABILITY_CHECKS=[1-9][0-9]* FAILURES=0$' combat res://scripts/TestCombatReadability.tscn -- --control-safety
python3 -B "$repo/source/test/test_release_identity.py"
python3 -B "$repo/source/test/test_neutral_dressing.py"
python3 -B "$repo/source/test/test_apk_size_report.py"
python3 -B "$repo/source/test/test_check_compact_imports.py"
python3 -B "$repo/source/test/test_audit_texture_atlases.py"
python3 -B "$repo/source/test/test_stage_mobile_imports.py"
echo "MOBILE SOURCE SUITE PASSED"

 frame-pacing --script res://scripts/TestFramePacing.gd
run_test "$tmp/pure" '^PUZZLE_RULES_CHECKS=[1-9][0-9]* FAILURES=0$' rules --script res://scripts/TestPuzzleRules.gd
run_test "$tmp/pure" '^LANTERN_FX_CHECKS=[1-9][0-9]* FAILURES=0$' lantern --script res://scripts/TestLanternFxBudget.gd
run_test "$tmp/pure" '^CAMERA_PRESENTATION_CHECKS=[1-9][0-9]* FAILURES=0$' presentation --script res://scripts/TestCameraPresentationBudget.gd
run_test "$tmp/pure" '^GOAL_GUIDE_CHECKS=[1-9][0-9]* FAILURES=0$' goals --script res://scripts/TestGoalGuide.gd
run_test "$tmp/pure" '^MUSIC_BLEND_CHECKS=[1-9][0-9]* FAILURES=0$' music --script res://scripts/TestMusicBlend.gd
# These scenes exercise actual game classes with no production art or exported APK.
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/game/"
cp "$repo/source/test/ControlSafety.tscn" "$tmp/game/ControlSafety.tscn"
"$engine" --headless --path "$tmp/game" --editor --import --quit > "$tmp/import-game.log" 2>&1 || { cat "$tmp/import-game.log"; exit 1; }
if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error|Failed to load script' "$tmp/import-game.log"; then cat "$tmp/import-game.log"; exit 1; fi
run_test "$tmp/game" '^CONTROL END: [1-9][0-9]* passed; 0 failed$' controls res://ControlSafety.tscn -- --control-safety
run_test "$tmp/game" '^COOL_SAMPLE_TEST checks=[1-9][0-9]* failures=0$' thermal res://scripts/TestCoolFrameWindow.tscn -- --control-safety
run_test "$tmp/game" '^MOBILE_SWIPE_CHECKS=[1-9][0-9]* FAILURES=0$' swipe res://scripts/TestMobileSwipe.tscn -- --control-safety
run_test "$tmp/game" '^EPILOGUE_CHECKS=[1-9][0-9]* FAILURES=0$' epilogue res://scripts/TestEpilogue.tscn -- --control-safety
run_test "$tmp/game" '^MOBILE_HARDWARE_CHECKS=[1-9][0-9]* FAILURES=0$' hardware res://scripts/TestMobileHardware.tscn -- --control-safety
run_test "$tmp/game" '^COMBAT_READABILITY_CHECKS=[1-9][0-9]* FAILURES=0$' combat res://scripts/TestCombatReadability.tscn -- --control-safety
python3 -B "$repo/source/test/test_release_identity.py"
python3 -B "$repo/source/test/test_neutral_dressing.py"
python3 -B "$repo/source/test/test_apk_size_report.py"
python3 -B "$repo/source/test/test_check_compact_imports.py"
python3 -B "$repo/source/test/test_audit_texture_atlases.py"
python3 -B "$repo/source/test/test_stage_mobile_imports.py"
echo "MOBILE SOURCE SUITE PASSED"

