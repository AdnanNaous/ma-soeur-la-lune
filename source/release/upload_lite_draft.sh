#!/usr/bin/env bash
set -euo pipefail
: "${VER:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}" "${RUNNER_TEMP:?}"
test "$VER" = 4.2.0
test -e "$RUNNER_TEMP/signed-evidence/verified.ok"
test -s "$RUNNER_TEMP/lite-signed-proof.log"
N=$(stat -c %s out/MaSoeurLaLune.apk)
test "$N" -le 665000000
T=ma-soeur-la-lune-4.2.0-lite
if gh release view "$T" >/dev/null 2>&1; then
 echo "::error::Lite tag already exists; refuse to overwrite."; exit 1
fi
# The saved Full release and the Windows asset are never edited.
cat > "$RUNNER_TEMP/lite-notes.md" <<'MD'
Official Android Lite edition of Ma Sœur, la Lune 4.2.0.
Same complete adventure, maps, puzzles, story, cinematic timeline and Android package ID/version as Full. Reduced top texture detail for selected characters and decorative assets; protected puzzle, lighting, water and map assets retained. Automated signed-package and renderer verification completed; physical-device performance and migration remain unverified.
Recommended for limited storage; Android 10+.
MD
mv out/MaSoeurLaLune.apk out/MaSoeurLaLune-Lite.apk
gh release create "$T" --target "$GITHUB_SHA" --draft --title "Ma Sœur, la Lune (4.2.0 Lite)" --notes-file "$RUNNER_TEMP/lite-notes.md"
gh release upload "$T" out/MaSoeurLaLune-Lite.apk
DIGEST="sha256:$(sha256sum out/MaSoeurLaLune-Lite.apk | cut -d ' ' -f 1)"
RID=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq ".[] | select(.tag_name == \"$T\") | .id")
[[ "$RID" =~ ^[0-9]+$ ]]
gh api "repos/$GITHUB_REPOSITORY/releases/$RID" > "$RUNNER_TEMP/lite-draft.json"
python3 - "$RUNNER_TEMP/lite-draft.json" "$N" "$DIGEST" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
a=d.get("assets",[])
assert d.get("draft") is True and len(a)==1
assert a[0].get("name")=="MaSoeurLaLune-Lite.apk" and a[0].get("state")=="uploaded" and a[0].get("size")==int(sys.argv[2]) and a[0].get("digest")==sys.argv[3]
print("LITE_DRAFT_ASSET_VERIFIED",a[0]["size"],a[0]["digest"])
PY
