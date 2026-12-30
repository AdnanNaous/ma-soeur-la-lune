"""Stage immutable, verified Windows assets in private drafts only.

Explicit marker gate, exact source commitment and existing publisher signer.
No public release promotion, tag edit, Android Latest change, or channel write.
"""
from __future__ import annotations
import argparse,json,os,pathlib,re,subprocess
from launcher import windows_stable_tag,BASE,channel_index,FULL_ZIP_NAME
from update_core import CHUNK_NAMESPACE,MANIFEST_NAME,SIGNATURE_NAME,UpdateError,digest
import pck_delta as D
from publish_verified_windows import REPO,preflight,assets_of,verify_assets,gh_json,matches
from publish_verified_windows_resource import preflight_resource

def find(tag):
    pages=gh_json("--paginate","--slurp",f"repos/{REPO}/releases?per_page=100")
    results=[r for page in pages for r in page if r.get("tag_name")==tag]
    if len(results)>1:raise UpdateError("Duplicate release tag")
    return results[0] if results else None

def require_draft(tag,commit,pre,title,notes):
    r=find(tag)
    if r is None:
        payload={"tag_name":tag,"target_commitish":commit,"name":title,"body":notes,
                 "draft":True,"prerelease":pre,"make_latest":"false"}
        raw=subprocess.run(["gh","api","--method","POST",f"repos/{REPO}/releases","--input","-"],
                           input=json.dumps(payload),text=True,capture_output=True,check=True)
        r=json.loads(raw.stdout)
    if r.get("tag_name")!=tag or r.get("draft") is not True or r.get("prerelease") is not pre or r.get("target_commitish")!=commit:
        raise UpdateError("Existing release is not the exact private draft: "+tag)
    return r

def stage(r,expected,last=()):
    tag=r["tag_name"]
    remote=assets_of(r["id"])
    missing=verify_assets(remote,expected,exclusive=True)
    # Incomplete existing metadata cannot be silently amended.
    if any(n in remote for n in last) and any(n not in last for n in missing):
        raise UpdateError("Private draft metadata precedes incomplete payload")
    queued=[n for n in missing if n not in last]
    for i in range(0,len(queued),12):
        batch=queued[i:i+12]
        subprocess.run(["gh","release","upload",tag,*[str(expected[n][0]) for n in batch],"--repo",REPO],check=True)
    remote=assets_of(r["id"])
    if verify_assets(remote,{n:v for n,v in expected.items() if n not in last}):
        raise UpdateError("Private draft data incomplete")
    for name in last:
        if name not in remote:
            subprocess.run(["gh","release","upload",tag,str(expected[name][0]),"--repo",REPO],check=True)
    remote=assets_of(r["id"])
    if verify_assets(remote,expected,exclusive=True):
        raise UpdateError("Private draft verification failed")
    for n in expected:
        if remote[n].get("browser_download_url")!=BASE+tag+"/"+n:
            raise UpdateError("Private draft asset canonical URL mismatch")
    after=gh_json(f"repos/{REPO}/releases/{r['id']}")
    if after.get("draft") is not True or after.get("tag_name")!=tag:
        raise UpdateError("Draft was unexpectedly changed")
    return {"id":r["id"],"tag":tag,"draft":True,"assets":len(remote),
            "bytes":sum(v[1] for v in expected.values()),"url":after.get("html_url")}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("chunks","zip","setup","base-meta","recipe","publisher-public-key","evidence","out"):
        p.add_argument("--"+name,type=pathlib.Path,required=True)
    p.add_argument("--commit",required=True)
    a=p.parse_args()
    if os.getenv("WINDOWS_PRIVATE_DRAFT_APPROVED")!="yes" or re.fullmatch("[0-9a-f]{40}",a.commit) is None:
        raise UpdateError("Private exact-commit draft staging not approved")
    key=a.publisher_public_key.read_bytes()
    target,stable,blocks,reused=preflight(a.chunks,a.zip,key,a.setup)
    recipe,base,rtarget,patch,*metadata=preflight_resource(a.recipe,a.base_meta,a.chunks,key)
    if target!=rtarget or (base["version"],target["version"])!=("4.2.0","4.2.1") or reused or len(blocks)!=250:
        raise UpdateError("Unexpected pinned exact releases")
    acceptance=json.loads(a.evidence.read_text(encoding="utf8"))
    for flag in ("native_headless_save_migration","decline_zero_payload","interruption_kept_base_save",
                 "frozen_offline_verify_base_target_rollback","setup_only_preserved_game_pointer_save",
                 "resource_update_exact_signed_target","scoped_fixture_transport_not_live","canonical_index_and_legacy_discovery"):
        if acceptance.get(flag) is not True:raise UpdateError("Acceptance gate failed: "+flag)
    if not (0<acceptance["resource_download_bytes"]<stable[FULL_ZIP_NAME][1]<acceptance["fixed_download_bytes"]) or acceptance["full_zip_bytes"]!=stable[FULL_ZIP_NAME][1] or acceptance["signed_recipe_sha256"]!=patch[D.RECIPE_NAME][2] or acceptance["signed_recipe_signature_sha256"]!=patch[D.SIGNATURE_NAME][2]:
        raise UpdateError("Exact smaller signed transfer evidence mismatch")
    latest=gh_json(f"repos/{REPO}/releases/latest")["id"]
    # Stage dependencies first. Every release remains PRIVATE pending owner verification.
    ctag=CHUNK_NAMESPACE+"4.2.1"
    ptag=D.release_tag("4.2.0","4.2.1")
    stag=windows_stable_tag("4.2.1")
    c=require_draft(ctag,a.commit,True,"Windows 4.2.1 content blocks","Authenticated launcher transport; no standalone game download.")
    pch=require_draft(ptag,a.commit,True,"Windows 4.2.0 to 4.2.1 resource update","Authenticated resource transfer used by the game launcher.")
    sr=require_draft(stag,a.commit,False,"Ma Sœur, la Lune — Windows 4.2.1","Official Windows game. Download the ZIP for a new installation. Existing extracted, signed Windows 4.2.0/4.2.1 users can install the small launcher setup without replacing the game or saves. Updates require explicit consent; availability and exact transfer size appear in the launcher.")
    result={"chunks":stage(c,blocks),"resource":stage(pch,patch,(D.SIGNATURE_NAME,D.RECIPE_NAME)),
            "stable":stage(sr,stable,(SIGNATURE_NAME,MANIFEST_NAME))}
    if gh_json(f"repos/{REPO}/releases/latest")["id"]!=latest:
        raise UpdateError("Global Latest changed during draft staging")
    result["android_latest_id"]=latest;result["target_commit"]=a.commit
    result["signed_resource_download_bytes"]=acceptance["resource_download_bytes"]
    result["full_zip_bytes"]=stable[FULL_ZIP_NAME][1]
    result["setup_bytes"]=stable[a.setup.name][1]
    result["expected_assets"]={k:{name:{"size":v[1],"sha256":v[2]} for name,v in files.items()} for k,files in (("chunks",blocks),("resource",patch),("stable",stable))}
    # Not a published index: only a candidate for later verification via
    # emit_windows_channel_index.py AFTER all immutable drafts are public.
    idx={"schema":1,"version":"4.2.1","tag":stag,"manifest_bytes":stable[MANIFEST_NAME][1],
         "manifest_sha256":stable[MANIFEST_NAME][2],"signature_bytes":stable[SIGNATURE_NAME][1],
         "signature_sha256":stable[SIGNATURE_NAME][2]}
    index_raw=(json.dumps(idx,sort_keys=True,separators=(",",":"))+"\n").encode("ascii")
    channel_index(index_raw)
    a.out.mkdir(exist_ok=False)
    (a.out/"windows-releases.candidate.json").write_bytes(index_raw)
    (a.out/"draft-evidence.json").write_text(json.dumps(result,indent=2),encoding="utf8")
    print(json.dumps({k:v for k,v in result.items() if k!="expected_assets"},indent=2))
if __name__=="__main__":main()
