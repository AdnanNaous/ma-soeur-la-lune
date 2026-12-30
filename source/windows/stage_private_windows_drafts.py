"""Stage immutable, verified Windows assets in private drafts only.

Explicit marker gate, exact source commitment and existing publisher signer.
No public release promotion, tag edit, Android Latest change, or channel write.
"""
from __future__ import annotations
import argparse,json,os,pathlib,re,subprocess
from launcher import windows_stable_tag,channel_index,FULL_ZIP_NAME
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
        raise UpdateError("Expected existing exact private draft; no replacement or recreation: "+tag)
    if r.get("tag_name")!=tag or r.get("draft") is not True or r.get("prerelease") is not pre or r.get("target_commitish")!=commit:
        raise UpdateError("Existing release is not the exact private draft: "+tag)
    return r

def stage(r,expected,last=(),*,must_be_complete=False):
    tag=r["tag_name"]
    remote=assets_of(r["id"])
    missing=verify_assets(remote,expected,exclusive=True)
    if must_be_complete and missing:
        raise UpdateError("Original 250 uploaded chunks are incomplete; no reupload authorized")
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
    # GitHub draft browser_download_url may be transient/untagged. The
    # current asset list was fetched by exact private release ID, and all
    # expected name/state/size/digest values verified above. Never advertise
    # or accept its browser URL as a public route before promotion.
    for n in expected:
        asset=remote[n]
        if asset.get("name")!=n or type(asset.get("id")) is not int or asset["id"]<=0:
            raise UpdateError("Private draft asset identity mismatch")
    after=gh_json(f"repos/{REPO}/releases/{r['id']}")
    if after.get("draft") is not True or after.get("tag_name")!=tag or after.get("target_commitish")!=r["target_commitish"] or after.get("prerelease") is not r["prerelease"]:
        raise UpdateError("Draft was unexpectedly changed")
    return {"id":r["id"],"tag":tag,"draft":True,"assets":len(remote),
            "bytes":sum(v[1] for v in expected.values()),"url_policy":"Private release ID/name/digest/size only; canonical public URLs must be verified after promotion",
            "asset_ids":{n:remote[n]["id"] for n in expected}}

def inspect_existing(commit):
    tags=((CHUNK_NAMESPACE+"4.2.1",True,250),
          (D.release_tag("4.2.0","4.2.1"),True,0),
          (windows_stable_tag("4.2.1"),False,0))
    result=[]
    for tag,pre,count in tags:
        r=require_draft(tag,commit,pre,"","")
        assets=assets_of(r["id"])
        if len(assets)!=count:
            raise UpdateError("Unexpected prior staging asset count for "+tag)
        for n,a in assets.items():
            if a.get("name")!=n or a.get("state")!="uploaded" or type(a.get("id")) is not int or a["id"]<=0 or type(a.get("size")) is not int or not 0<a["size"] or not isinstance(a.get("digest"),str) or re.fullmatch("sha256:[0-9a-f]{64}",a["digest"]) is None:
                raise UpdateError("Unexpected prior staging asset identity")
        result.append({"id":r["id"],"tag":tag,"draft":True,"prerelease":pre,"target_commit":commit,
                       "asset_count":len(assets),"asset_ids":{n:a["id"] for n,a in assets.items()}})
    print(json.dumps(result,indent=2))
    return result

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("chunks","zip","setup","base-meta","recipe","publisher-public-key","evidence","out"):
        p.add_argument("--"+name,type=pathlib.Path,required=True)
    p.add_argument("--commit",required=True)
    a=p.parse_args()
    if os.getenv("WINDOWS_PRIVATE_DRAFT_APPROVED")!="yes" or re.fullmatch("[0-9a-f]{40}",a.commit) is None:
        raise UpdateError("Private exact-commit draft staging not approved")
    if a.commit!="995e4a54679bdc8c8f707473170865d11454d3aa":
        raise UpdateError("Existing drafts must retain original reviewed source target")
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
    if acceptance["resource_download_bytes"]!=716662961 or acceptance["signed_recipe_sha256"]!="f3dfb6bff8910f4988b27e83812b9fe8cc8e4165c08f8503eb2f5c0589f21161" or acceptance["signed_recipe_signature_sha256"]!="19cab45386d888f2587d285d878fc0bcaf1bd01f931cf4ef47ec2ec9a05789fe":
        raise UpdateError("Recovered deterministic signed recipe differs from prior native evidence")
    before=inspect_existing(a.commit)
    latest=gh_json(f"repos/{REPO}/releases/latest")["id"]
    # Stage dependencies first. Every release remains PRIVATE pending owner verification.
    ctag=CHUNK_NAMESPACE+"4.2.1"
    ptag=D.release_tag("4.2.0","4.2.1")
    stag=windows_stable_tag("4.2.1")
    c=require_draft(ctag,a.commit,True,"Windows 4.2.1 content blocks","Authenticated launcher transport; no standalone game download.")
    pch=require_draft(ptag,a.commit,True,"Windows 4.2.0 to 4.2.1 resource update","Authenticated resource transfer used by the game launcher.")
    sr=require_draft(stag,a.commit,False,"Ma Sœur, la Lune — Windows 4.2.1","Official Windows game. Download the ZIP for a new installation. Existing extracted, signed Windows 4.2.0/4.2.1 users can install the small launcher setup without replacing the game or saves. Updates require explicit consent; availability and exact transfer size appear in the launcher.")
    result={"chunks":stage(c,blocks,must_be_complete=True),"resource":stage(pch,patch,(D.SIGNATURE_NAME,D.RECIPE_NAME)),
            "stable":stage(sr,stable,(SIGNATURE_NAME,MANIFEST_NAME))}
    if gh_json(f"repos/{REPO}/releases/latest")["id"]!=latest:
        raise UpdateError("Global Latest changed during draft staging")
    result["android_latest_id"]=latest;result["target_commit"]=a.commit
    assert result["chunks"]["asset_ids"]==before[0]["asset_ids"]
    result["prior_chunk_assets_preserved"]=True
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
    print(json.dumps({k:({x:y for x,y in v.items() if x!="asset_ids"} if isinstance(v,dict) else v) for k,v in result.items() if k!="expected_assets"},indent=2))
if __name__=="__main__":main()
