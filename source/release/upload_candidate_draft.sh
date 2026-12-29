#!/usr/bin/env bash
set -euo pipefail
: "${VER:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}" "${RUNNER_TEMP:?}"
test -e "$RUNNER_TEMP/signed-evidence/verified.ok"
N=$(stat -c %s out/MaSoeurLaLune.apk)
test "$N" -lt 1000000000
T=ma-soeur-la-lune-$VER
if gh release view "$T" >/dev/null 2>&1; then
  echo "::error::Version already exists; refuse to overwrite."
  exit 1
fi
gh release create "$T" --target "$GITHUB_SHA" --draft --title "Ma Soeur, la Lune ($VER)" --notes-file RELEASE-CANDIDATE.md
gh release upload "$T" out/MaSoeurLaLune.apk
DIGEST="sha256:$(sha256sum out/MaSoeurLaLune.apk | cut -d ' ' -f 1)"
RID=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq ".[] | select(.tag_name == \"$T\") | .id")
[[ "$RID" =~ ^[0-9]+$ ]]
gh api "repos/$GITHUB_REPOSITORY/releases/$RID" > "$RUNNER_TEMP/draft.json"
python3 - "$RUNNER_TEMP/draft.json" "$N" "$DIGEST" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
a=[x for x in d.get("assets",[]) if x.get("name")=="MaSoeurLaLune.apk"]
assert d.get("draft") is True and len(a)==1
assert a[0].get("state")=="uploaded" and a[0].get("size")==int(sys.argv[2]) and a[0].get("digest")==sys.argv[3]
PY
echo "Verified complete signed draft; no public release advanced."
