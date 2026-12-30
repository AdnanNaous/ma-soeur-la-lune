"""Emit a small canonical index only after the exact public stable assets verify.
Read-only GitHub checks, no publication. Use the pinned publisher key already
provisioned and the exact staged files; no private signer is requested.
"""
from __future__ import annotations
import argparse,json,pathlib
from launcher import channel_index,windows_stable_tag,BASE
from publish_verified_windows import preflight,get_release,assets_of,verify_assets,chunk_release_assets,matches
from update_core import UpdateError,CHUNK_NAMESPACE,MANIFEST_NAME,SIGNATURE_NAME

def prepare(chunks,full_zip,key,setup):
    manifest,expected,new,reused=preflight(chunks,full_zip,key,setup)
    release=manifest["version"];tag=windows_stable_tag(release)
    remote=get_release(tag)
    if not remote or remote.get("tag_name")!=tag or remote.get("draft") is not False or remote.get("prerelease") is not False:
        raise UpdateError("Canonical Windows stable release not public")
    assets=assets_of(remote["id"])
    if verify_assets(assets,expected,exclusive=True):
        raise UpdateError("Stable Windows release incomplete")
    for name in expected:
        if assets[name].get("browser_download_url")!=BASE+tag+"/"+name:
            raise UpdateError("Noncanonical stable asset URL")
    if new:
        namespace=CHUNK_NAMESPACE+release
        _,published=chunk_release_assets(namespace)
        if verify_assets(published,new,exclusive=True):
            raise UpdateError("Current signed chunk namespace incomplete")
        for name in new:
            if published[name].get("browser_download_url")!=BASE+namespace+"/"+name:
                raise UpdateError("Noncanonical current chunk URL")
    origins={}
    for (origin,name),(size,sha) in reused.items():
        namespace=CHUNK_NAMESPACE+origin
        if origin not in origins:
            _,origins[origin]=chunk_release_assets(namespace)
        entry=origins[origin].get(name,{})
        if not matches(entry,(None,size,sha)) or entry.get("browser_download_url")!=BASE+namespace+"/"+name:
            raise UpdateError("Reused signed chunk unavailable")
    data={"schema":1,"version":release,"tag":tag,
          "manifest_bytes":expected[MANIFEST_NAME][1],"manifest_sha256":expected[MANIFEST_NAME][2],
          "signature_bytes":expected[SIGNATURE_NAME][1],"signature_sha256":expected[SIGNATURE_NAME][2]}
    raw=(json.dumps(data,sort_keys=True,separators=(",",":"))+"\n").encode("ascii")
    channel_index(raw)
    return raw

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("chunks","zip","publisher-public-key","launcher-setup","out"):
        p.add_argument("--"+name,type=pathlib.Path,required=True)
    a=p.parse_args()
    raw=prepare(a.chunks,a.zip,a.publisher_public_key.read_bytes(),a.launcher_setup)
    with a.out.open("xb") as f:f.write(raw)
    print(raw.decode("ascii"),end="")
if __name__=="__main__":main()
