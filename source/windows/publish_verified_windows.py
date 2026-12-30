"""Protected, manually approved publication to a dedicated Windows stable draft only.

Default is read-only verification. Only protected explicit publication creates a dedicated prerelease chunk namespace; never edits latest or
clobbers a mismatching asset. Upload manifest last so clients ignore partial
sets. The signed manifest and all bytes must verify before any upload.
"""
import argparse
import hashlib
import json
import os
import pathlib
import subprocess
import zipfile

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat, load_pem_public_key
from publisher_trust import EXPECTED_SPKI_SHA256
from validate_package import pe_machine
from launcher import windows_stable_tag, SETUP_NAME
from update_core import (CHUNK, MAX_MANIFEST, MANIFEST_NAME, SIGNATURE_NAME,
    authenticate_manifest, chunk_name, chunk_origin, version, UpdateError, CHUNK_NAMESPACE)

REPO="AdnanNaous/ma-soeur-la-lune"
ZIP_NAME="MaSoeurLaLune-Windows.zip"

def hash_file(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def gh_json(*args):
    r=subprocess.run(["gh","api",*args],check=True,capture_output=True,text=True)
    return json.loads(r.stdout)

def assets_of(release_id):
    pages=gh_json("--paginate","--slurp",f"repos/{REPO}/releases/{release_id}/assets?per_page=100")
    result={}
    for page in pages:
        for asset in page:
            name=asset["name"]
            if name in result:
                raise UpdateError("Duplicate remote release asset")
            result[name]=asset
    return result

def validate_zip(path, manifest, raw, sig):
    prefix="MaSoeurLaLune/"
    release=manifest["version"]
    expected={prefix+"MaSoeurLaLuneLauncher.exe",prefix+"READ ME.txt",prefix+"current.json",
        prefix+"manifests/"+release+".json",prefix+"manifests/"+release+".sig"}
    expected.update(prefix+"versions/"+release+"/"+f["name"] for f in manifest["files"])
    with zipfile.ZipFile(path) as z:
        names=z.namelist()
        if len(names)!=len(set(names)) or set(names)!=expected:
            raise UpdateError("Unexpected portable ZIP entries")
        if z.getinfo(prefix+"current.json").file_size>2048 or json.loads(z.read(prefix+"current.json"))!={"active":release,"previous":None}:
            raise UpdateError("Portable version pointer mismatch")
        if z.getinfo(prefix+"manifests/"+release+".json").file_size!=len(raw) or z.getinfo(prefix+"manifests/"+release+".sig").file_size!=64 or z.read(prefix+"manifests/"+release+".json")!=raw or z.read(prefix+"manifests/"+release+".sig")!=sig:
            raise UpdateError("Portable embedded signed metadata mismatch")
        for f in manifest["files"]:
            path_=prefix+"versions/"+release+"/"+f["name"]
            if z.getinfo(path_).file_size!=f["size"]:
                raise UpdateError("Portable file length mismatch")
            h=hashlib.sha256()
            with z.open(path_) as entry:
                for block in iter(lambda:entry.read(CHUNK),b""):
                    h.update(block)
            if h.hexdigest()!=f["sha256"]:
                raise UpdateError("Portable file digest mismatch")

def validate_bootstrap_launcher(full_zip,setup):
    # The easy offline-install migration asset must be exactly the same
    # launcher packaged in the verified initial install; no arbitrary exe.
    if setup.name!=SETUP_NAME or not 0<setup.stat().st_size<128*1024*1024 or pe_machine(setup)!=0x8664:
        raise UpdateError("Invalid launcher-only setup")
    with zipfile.ZipFile(full_zip) as z:
        path="MaSoeurLaLune/MaSoeurLaLuneLauncher.exe"
        if z.getinfo(path).file_size!=setup.stat().st_size:
            raise UpdateError("Setup size differs from portable launcher")
        with z.open(path) as f:
            if hashlib.file_digest(f,"sha256").hexdigest()!=hash_file(setup):
                raise UpdateError("Setup differs from portable launcher bytes")

def preflight(folder, full_zip, key, setup=None):
    pub=load_pem_public_key(key)
    if not isinstance(pub,Ed25519PublicKey) or hashlib.sha256(pub.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise UpdateError("Publisher fingerprint mismatch")
    raw=(folder/MANIFEST_NAME).read_bytes()
    sig=(folder/SIGNATURE_NAME).read_bytes()
    manifest=authenticate_manifest(raw,sig,key)
    if manifest["schema"]!=2 or manifest.get("chunk_namespace")!=CHUNK_NAMESPACE:
        raise UpdateError("Separate signed chunk namespace required")
    if full_zip.name!=ZIP_NAME or not 0<full_zip.stat().st_size<2147483648:
        raise UpdateError("Invalid full installer ZIP")
    validate_zip(full_zip,manifest,raw,sig)
    if setup is not None:
        validate_bootstrap_launcher(full_zip,setup)
    expected={}
    reused={}
    for f in manifest["files"]:
        for c in f["chunks"]:
            name=chunk_name(c["sha256"])
            origin=chunk_origin(c,manifest["version"])
            if origin!=manifest["version"]:
                reused[(origin,name)]=(c["size"],c["sha256"])
                continue
            if name in expected and expected[name][1]!=c["size"]:
                raise UpdateError("Inconsistent chunk length")
            expected[name]=(folder/name,c["size"],c["sha256"])
    for name,(p,n,h) in expected.items():
        if not p.is_file() or p.stat().st_size!=n or hash_file(p)!=h:
            raise UpdateError("Missing or invalid signed chunk "+name)
    new_chunks=expected
    if len(new_chunks)>1000:
        raise UpdateError("GitHub single release asset count exceeded")
    expected={}
    expected[ZIP_NAME]=(full_zip,full_zip.stat().st_size,hash_file(full_zip))
    if setup is not None:
        expected[SETUP_NAME]=(setup,setup.stat().st_size,hash_file(setup))
    for name in (SIGNATURE_NAME,MANIFEST_NAME):
        p=folder/name
        expected[name]=(p,p.stat().st_size,hash_file(p))
    return manifest,expected,new_chunks,reused

def matches(asset, expectation):
    return (asset.get("state")=="uploaded" and asset.get("size")==expectation[1]
            and asset.get("digest")=="sha256:"+expectation[2])

def get_release(tag):
    try:
        return gh_json(f"repos/{REPO}/releases/tags/{tag}")
    except subprocess.CalledProcessError as exc:
        if "(HTTP 404)" in (exc.stderr or ""):
            return None
        raise

def chunk_release_assets(tag, allow_draft=False):
    rel=get_release(tag)
    if rel is None:
        return None,{}
    if rel.get("tag_name")!=tag or rel.get("prerelease") is not True or (rel.get("draft") is not False and not allow_draft):
        raise UpdateError("Chunk namespace must be dedicated non-latest prerelease")
    return rel,assets_of(rel["id"])

def verify_assets(remote,expected,exclusive=False):
    if exclusive and set(remote)-set(expected):
        raise UpdateError("Unexpected asset in immutable chunk release")
    for name,spec in expected.items():
        if name in remote and not matches(remote[name],spec):
            raise UpdateError("Conflicting remote asset; no clobber: "+name)
    return [n for n in expected if n not in remote]

def android_metadata_gate(rel,remote,expected):
    # Use actual metadata plus conservative per-new-asset estimate. Preserve
    # 16 KiB headroom under the legacy 256 KiB Android response cap.
    if len(remote)+sum(n not in remote for n in expected)>1000:
        raise UpdateError("Stable release asset count exceeded")
    if any(n.startswith("winchunk-") for n in remote):
        raise UpdateError("Stable release must not contain Windows chunks")
    sizes=[len(json.dumps(a).encode()) for a in remote.values()] or [4096]
    estimate=len(json.dumps(rel).encode())+sum(max(4096,max(sizes)) for n in expected if n not in remote)
    if estimate>240*1024:
        raise UpdateError("Stable metadata would exceed legacy Android budget")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--chunks",type=pathlib.Path,required=True)
    p.add_argument("--zip",type=pathlib.Path,required=True)
    p.add_argument("--launcher-setup",type=pathlib.Path,help="Exact small launcher-only migration executable")
    p.add_argument("--publisher-public-key",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--commit-sha")
    p.add_argument("--publish",action="store_true")
    p.add_argument("--confirm-version")
    a=p.parse_args()
    version(a.version)
    manifest,expected,new_chunks,reused=preflight(a.chunks,a.zip,a.publisher_public_key.read_bytes(),a.launcher_setup)
    if manifest["version"]!=a.version:
        raise UpdateError("Explicit approved version differs from signed manifest")
    tag=windows_stable_tag(a.version)
    rel=get_release(tag)
    # Existing stable draft required for new publication; an existing public
    # release may only be checked, never amended with a partial asset set.
    if rel is None or rel.get("tag_name")!=tag or rel.get("prerelease") is not False:
        raise UpdateError("Expected reviewed stable release draft or published stable tag")
    by_version={}
    for (origin,name),(size,sha) in reused.items():
        if origin not in by_version:
            prior,assets=chunk_release_assets(CHUNK_NAMESPACE+origin)
            if prior is None:
                raise UpdateError("Prior immutable chunk release missing")
            by_version[origin]=assets
        if not matches(by_version[origin].get(name,{}),(None,size,sha)):
            raise UpdateError("Reused remote chunk missing or wrong digest")
    remote=assets_of(rel["id"])
    android_metadata_gate(rel,remote,expected)
    missing=verify_assets(remote,expected,True)
    if MANIFEST_NAME in remote and missing:
        raise UpdateError("Existing manifest before all signed assets")
    chunk_tag=CHUNK_NAMESPACE+a.version
    chunk_rel,chunk_remote=chunk_release_assets(chunk_tag,True)
    chunk_missing=verify_assets(chunk_remote,new_chunks,True)
    if chunk_rel and chunk_rel.get("draft") is False and chunk_missing:
        raise UpdateError("Incomplete immutable public chunk release")
    print("Verified version",a.version,"stable assets",len(expected),"new chunks",len(new_chunks),"reused",len(reused),"missing",len(missing)+len(chunk_missing))
    if not a.publish:
        return
    import re
    if a.launcher_setup is None or a.confirm_version!=a.version or os.environ.get("WINDOWS_RELEASE_PUBLICATION_APPROVED")!="yes" or not re.fullmatch("[0-9a-f]{40}",a.commit_sha or ""):
        raise UpdateError("Publication requires exact explicit approval and commit SHA")
    if rel.get("draft") is not True or rel.get("target_commitish")!=a.commit_sha:
        raise UpdateError("Stable draft must target exact approved commit; never amend public releases")
    if new_chunks:
        if chunk_rel is None:
            subprocess.run(["gh","release","create",chunk_tag,"--draft","--prerelease","--latest=false","--target",a.commit_sha,"--title","Windows chunks "+a.version,"--notes","Authenticated game content blocks, not a standalone installer.","--repo",REPO],check=True)
            chunk_rel,chunk_remote=chunk_release_assets(chunk_tag,True)
            if chunk_rel is None or chunk_rel.get("draft") is not True or chunk_rel.get("target_commitish")!=a.commit_sha:
                raise UpdateError("New immutable chunk draft not found")
        for name in chunk_missing:
            subprocess.run(["gh","release","upload",chunk_tag,str(new_chunks[name][0]),"--repo",REPO],check=True)
        if verify_assets(assets_of(chunk_rel["id"]),new_chunks,True):
            raise UpdateError("Incomplete verified chunk upload")
        if chunk_rel.get("draft") is True:
            subprocess.run(["gh","release","edit",chunk_tag,"--draft=false","--prerelease","--latest=false","--repo",REPO],check=True)
        published,chunk_remote=chunk_release_assets(chunk_tag)
        if published is None or verify_assets(chunk_remote,new_chunks,True):
            raise UpdateError("Public immutable chunk verification failed")
    order=[ZIP_NAME,SETUP_NAME,SIGNATURE_NAME,MANIFEST_NAME]
    for name in order:
        if name in remote:
            continue
        if name==MANIFEST_NAME:
            remote=assets_of(rel["id"])
            if verify_assets(remote,{n:expected[n] for n in order[:-1]}):
                raise UpdateError("Refusing metadata before verified dependencies")
        subprocess.run(["gh","release","upload",tag,str(expected[name][0]),"--repo",REPO],check=True)
    remote=assets_of(rel["id"])
    if verify_assets(remote,expected,True):
        raise UpdateError("Stable draft incomplete")
    refreshed=get_release(tag)
    android_metadata_gate(refreshed,remote,expected)
    print("Verified immutable chunks and stable draft; owner must separately promote Windows-only stable draft with Latest disabled",tag)
if __name__=="__main__":
    main()
