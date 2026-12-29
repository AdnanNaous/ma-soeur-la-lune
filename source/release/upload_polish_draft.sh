#!/usr/bin/env bash
set -euo pipefail
: "${VER:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}" "${RUNNER_TEMP:?}" "${EDITION:?}"
test "$VER" = 4.2.1
test -e "$RUNNER_TEMP/signed-evidence/verified.ok"
N=$(stat -c %s out/MaSoeurLaLune.apk)
case "$EDITION" in
 full) T=ma-soeur-la-lune-4.2.1; A=MaSoeurLaLune.apk; test "$N" -le 1010000000 ;;
 lite) T=ma-soeur-la-lune-4.2.1-lite; A=MaSoeurLaLune-Lite.apk; test "$N" -le 665000000; test -s "$RUNNER_TEMP/lite-signed-proof.log"; mv "out/MaSoeurLaLune.apk" "out/$A" ;;
 *) exit 2 ;;
esac
if gh release view "$T" >/dev/null 2>&1; then echo "::error::Refuse overwrite of existing tag"; exit 1; fi
cat > "$RUNNER_TEMP/polish-notes.md" <<'MD'
Android 4.2.1 repair candidate: continuous lantern strike, entry village render-only adaptation, bounded texture upload scheduling, clearer Language and Back labels, improved Arabic dialogue and objective cues. Complete adventure. Automated renderer and signer checks required; actual old-phone/owner performance and save testing still pending. This is a new private candidate, not a replacement for the existing Full, Lite or Windows release.
MD
gh release create "$T" --target "$GITHUB_SHA" --draft --title "Ma Sœur, la Lune 4.2.1 ($EDITION)" --notes-file "$RUNNER_TEMP/polish-notes.md"
gh release upload "$T" "out/$A"
DIGEST="sha256:$(sha256sum "out/$A" | cut -d ' ' -f 1)"
RID=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq ".[] | select(.tag_name == \"$T\") | .id")
[[ "$RID" =~ ^[0-9]+$ ]]
gh api "repos/$GITHUB_REPOSITORY/releases/$RID" > "$RUNNER_TEMP/polish-draft.json"
python3 - "$RUNNER_TEMP/polish-draft.json" "$N" "$DIGEST" "$A" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]));a=d.get("assets",[])
assert d.get("draft") is True and len(a)==1
assert a[0]["name"]==sys.argv[4] and a[0]["state"]=="uploaded" and a[0]["size"]==int(sys.argv[2]) and a[0]["digest"]==sys.argv[3]
print("POLISH_DRAFT_VERIFIED",a[0]["name"],a[0]["size"],a[0]["digest"])
PY
