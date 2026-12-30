#!/usr/bin/env bash
# Exact verified Full + edition-specific patch assets, private until native Android acceptance.
set -euo pipefail
: "${VER:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}" "${RUNNER_TEMP:?}" "${EDITION:?}"
test "$VER" = 4.2.3
test -e "$RUNNER_TEMP/signed-evidence/verified.ok"
N=$(stat -c %s out/MaSoeurLaLune.apk)
case "$EDITION" in
 full) T=ma-soeur-la-lune-4.2.3; A=MaSoeurLaLune.apk; test "$N" -le 1010000000 ;;
 lite) T=ma-soeur-la-lune-4.2.3-lite; A=MaSoeurLaLune-Lite.apk; test "$N" -le 665000000; test -s "$RUNNER_TEMP/lite-signed-proof.log"; mv "out/MaSoeurLaLune.apk" "out/$A" ;;
 *) exit 2 ;;
esac
test -s "$RUNNER_TEMP/delta-proof.json"
# Keep prior QA-only drafts untouched. Only the reviewer may assign canonical public tags.
T="$T-native-${GITHUB_SHA:0:12}"
if gh release view "$T" >/dev/null 2>&1; then echo "::error::Refuse overwrite of existing tag"; exit 1; fi
shopt -s nullglob
files=("out/$A" out/edition-deltas/*.msld)
python3 - "$EDITION" "out/$A" "${files[@]:1}" <<'PY'
import hashlib,json,pathlib,re,sys
edition=sys.argv[1]; target=pathlib.Path(sys.argv[2]); prefix="MaSoeurLaLune-Lite" if edition=="lite" else "MaSoeurLaLune"
def h(p):
    v=hashlib.sha256()
    with p.open('rb') as f:
        for b in iter(lambda:f.read(1024*1024),b''):v.update(b)
    return v.hexdigest()
target_sha=h(target)
expected_base={'full':'abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21','lite':'a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115'}[edition]
assert len(sys.argv[3:])==1, 'one verified direct 4.2.2 patch required'
seen=set()
for raw in sys.argv[3:]:
    p=pathlib.Path(raw)
    m=json.loads(pathlib.Path(raw+".json").read_text())
    assert re.fullmatch(re.escape(prefix)+r"-from-4\.2\.2-vc139-base-[a-f0-9]{64}\.msld",p.name)
    assert m['status']=='verified' and m['edition']==edition and m['target_code']==139 and m['target_version']=='4.2.3' and m['target_sha256']==target_sha
    assert m['name']==p.name and m['patch_bytes']==p.stat().st_size and m['patch_sha256']==h(p)
    assert m['base_sha256']==expected_base and m['base_code']==138 and m['base_version']=='4.2.2'
    assert m['base_sha256'] not in seen and p.name.endswith(m['base_sha256']+".msld") and m['patch_bytes']*5<target.stat().st_size*4
    seen.add(m['base_sha256'])
PY
cat > "$RUNNER_TEMP/delta-notes.md" <<'MD'
Private Android 4.2.3 acceptance candidate. Revised Arabic controls and creator credit; bounded mobile upload and ordinary memory cleanup policy; original artwork, post-processing, water and light/shadow puzzles retained. The exact same-edition 4.2.2 delta has been reconstructed and verified against the signed APK. Software renderer scene/regression evidence is not a physical phone performance guarantee. This package is private pending reviewer promotion and is not the public update channel.
MD
gh release create "$T" --target "$GITHUB_SHA" --draft --title "Ma Sœur, la Lune 4.2.3 ($EDITION)" --notes-file "$RUNNER_TEMP/delta-notes.md"
gh release upload "$T" "${files[@]}"
RID=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq ".[] | select(.tag_name == \"$T\") | .id")
[[ "$RID" =~ ^[0-9]+$ ]]
gh api "repos/$GITHUB_REPOSITORY/releases/$RID" > "$RUNNER_TEMP/delta-draft.json"
python3 - "$RUNNER_TEMP/delta-draft.json" "${files[@]}" <<'PY'
import hashlib,json,pathlib,sys
d=json.load(open(sys.argv[1])); assert d['draft'] is True
def pin(p):
    h=hashlib.sha256()
    with p.open('rb') as f:
        for b in iter(lambda:f.read(1024*1024),b''): h.update(b)
    return p.stat().st_size,"sha256:"+h.hexdigest()
expected={pathlib.Path(f).name:pin(pathlib.Path(f)) for f in sys.argv[2:]}
actual={a["name"]:(a["size"],a["digest"]) for a in d["assets"] if a["state"]=="uploaded"}
assert actual==expected and len(d["assets"])==len(expected)
print("DELTA_SYSTEM_DRAFT_VERIFIED",d["id"],d["html_url"],json.dumps(actual,sort_keys=True))
PY
