"""Stage a signed PCK patch before the dedicated Windows target is published.

Requires both exact signed full manifests, immutable asset verification and
explicit owner-approved publication. No APK, launcher, or Latest mutation.
"""
import argparse
import hashlib
import json
import os
import pathlib
import re
import subprocess

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,load_pem_public_key
from publisher_trust import EXPECTED_SPKI_SHA256
import pck_delta as D
from update_core import MANIFEST_NAME,SIGNATURE_NAME,UpdateError,digest
from launcher import windows_stable_tag,TAG_PREFIX
from publish_verified_windows import REPO,assets_of,get_release,verify_assets,matches,hash_file,gh_json

def preflight_resource(folder,base_meta,target_meta,key,*,expected_fingerprint=EXPECTED_SPKI_SHA256):
    pub=load_pem_public_key(key)
    if not isinstance(pub,Ed25519PublicKey) or hashlib.sha256(pub.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=expected_fingerprint:
        raise UpdateError("Publisher fingerprint mismatch")
    raw=D.bounded_read(folder/D.RECIPE_NAME,D.MAX_MANIFEST)
    sig=D.bounded_read(folder/D.SIGNATURE_NAME,64,64)
    base_raw=D.bounded_read(base_meta/MANIFEST_NAME,D.MAX_MANIFEST)
    base_sig=D.bounded_read(base_meta/SIGNATURE_NAME,64,64)
    target_raw=D.bounded_read(target_meta/MANIFEST_NAME,D.MAX_MANIFEST)
    target_sig=D.bounded_read(target_meta/SIGNATURE_NAME,64,64)
    recipe=D.authenticate_recipe(raw,sig,key)
    base,target=D.bind_recipe(recipe,base_raw,base_sig,target_raw,target_sig,key)
    expected={}
    for a in recipe["assets"]:
        name=D.asset_name(a)
        p=folder/name
        data=D.bounded_read(p,a["size"],a["size"])
        D.decode_asset(data,a)
        expected[name]=(p,a["size"],a["sha256"])
    for name,blob in ((D.SIGNATURE_NAME,sig),(D.RECIPE_NAME,raw)):
        expected[name]=(folder/name,len(blob),digest(blob))
    if {p.name for p in folder.iterdir()}!=set(expected):
        raise UpdateError("Unexpected recipe output member")
    return recipe,base,target,expected,(base_raw,base_sig),(target_raw,target_sig)

def verify_full_release(tag,metadata,draft):
    release=get_release(tag)
    if not release or release.get("tag_name")!=tag or release.get("draft") is not draft or release.get("prerelease") is not False:
        raise UpdateError("Expected exact full release state: "+tag)
    remote=assets_of(release["id"])
    for name,blob in zip((MANIFEST_NAME,SIGNATURE_NAME),metadata):
        if not matches(remote.get(name,{}),(None,len(blob),digest(blob))):
            raise UpdateError("Remote signed full metadata differs: "+tag)
    return release

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--recipe",type=pathlib.Path,required=True)
    p.add_argument("--base-meta",type=pathlib.Path,required=True)
    p.add_argument("--target-meta",type=pathlib.Path,required=True)
    p.add_argument("--publisher-public-key",type=pathlib.Path,required=True)
    p.add_argument("--confirm-base")
    p.add_argument("--confirm-target")
    p.add_argument("--commit-sha")
    p.add_argument("--publish",action="store_true")
    a=p.parse_args()
    recipe,base,target,expected,bmeta,tmeta=preflight_resource(a.recipe,a.base_meta,a.target_meta,a.publisher_public_key.read_bytes())
    bv,tv=base["version"],target["version"]
    base_tag=windows_stable_tag(bv)
    if get_release(base_tag) is None: base_tag=TAG_PREFIX+bv
    verify_full_release(base_tag,bmeta,False)
    target_rel=verify_full_release(windows_stable_tag(tv),tmeta,True)
    tag=D.release_tag(bv,tv)
    rel=get_release(tag)
    if rel and (rel.get("tag_name")!=tag or rel.get("prerelease") is not True):
        raise UpdateError("Resource patch must use dedicated transport prerelease")
    remote=assets_of(rel["id"]) if rel else {}
    missing=verify_assets(remote,expected,True)
    if rel and rel.get("draft") is False and missing:
        raise UpdateError("Immutable public patch is incomplete")
    print("Verified resource patch",bv,"to",tv,"bytes",sum(v[1] for v in expected.values()),"missing",len(missing))
    if not a.publish:return
    if a.confirm_base!=bv or a.confirm_target!=tv or os.getenv("WINDOWS_RELEASE_PUBLICATION_APPROVED")!="yes" or not re.fullmatch("[0-9a-f]{40}",a.commit_sha or "") or target_rel.get("target_commitish")!=a.commit_sha:
        raise UpdateError("Explicit protected publication approval required")
    before=gh_json(f"repos/{REPO}/releases/latest")
    if rel is None:
        subprocess.run(["gh","release","create",tag,"--draft","--prerelease","--latest=false","--target",a.commit_sha,"--title","Windows update transport "+bv+" to "+tv,"--notes","Authenticated resource update transport. Game launcher uses this automatically.","--repo",REPO],check=True)
        rel=get_release(tag)
    if not rel or rel.get("target_commitish")!=a.commit_sha or rel.get("prerelease") is not True:
        raise UpdateError("Resource transport target revision mismatch")
    for name in [n for n in expected if n not in (D.SIGNATURE_NAME,D.RECIPE_NAME)]+[D.SIGNATURE_NAME,D.RECIPE_NAME]:
        if name not in missing:continue
        if rel.get("draft") is not True:
            raise UpdateError("Never amend public resource transport")
        if name==D.RECIPE_NAME and verify_assets(assets_of(rel["id"]),{n:v for n,v in expected.items() if n!=name}):
            raise UpdateError("Refuse recipe before verified dependencies")
        subprocess.run(["gh","release","upload",tag,str(expected[name][0]),"--repo",REPO],check=True)
    if verify_assets(assets_of(rel["id"]),expected,True):
        raise UpdateError("Incomplete resource transport")
    if rel.get("draft") is True:
        subprocess.run(["gh","release","edit",tag,"--draft=false","--prerelease","--latest=false","--repo",REPO],check=True)
    public=get_release(tag)
    if public.get("draft") is not False or public.get("prerelease") is not True or verify_assets(assets_of(public["id"]),expected,True):
        raise UpdateError("Published exact patch verification failed")
    after=gh_json(f"repos/{REPO}/releases/latest")
    if after.get("id")!=before.get("id"):
        raise UpdateError("Android Latest unexpectedly changed")
    print("Exact immutable patch transport available; target stable remains draft",tag)
if __name__=="__main__":
    main()
