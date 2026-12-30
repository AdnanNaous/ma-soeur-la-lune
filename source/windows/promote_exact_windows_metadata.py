"""Metadata-only promotion of the exact native-verified Windows 4.2.1 drafts.

No private signer, build, asset upload/replacement or main mutation. The
root must subsequently publish the exact verified index and README links.
"""
from __future__ import annotations
import argparse,base64,hashlib,json,os,pathlib,subprocess,zipfile
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,load_pem_public_key
import launcher as L
import update_core as U
import pck_delta as D
from publisher_trust import EXPECTED_SPKI_SHA256
from publish_verified_windows import REPO,gh_json,assets_of
PINS={
 "chunks":(503621179,"ma-soeur-la-lune-windows-chunks-4.2.1",True,250,2076656676,"3e2c5a6cc67866b703fd46f778ffeb277379f235b521d648a61b20f47f33e473"),
 "resource":(503621214,"ma-soeur-la-lune-windows-pck-delta-4.2.0-to-4.2.1",True,198,712772630,"61760025d2aac3cc6e746fc39dab5218e2988e11f92a1454a97eedaf5d49a230"),
 "stable":(503621239,"ma-soeur-la-lune-windows-4.2.1",False,4,1063076482,"b7130c383824af858725e8c67b7a32d5a1f814920e5b8c98fb97ae1abdc0eb75")}
LATEST=503186306
TARGET="995e4a54679bdc8c8f707473170865d11454d3aa"
ART_SHA="1d6833e3062fad8ae40763dab0dd744314aee4b47c0e214b4caaa0ea8ad4497f"
INDEX_SHA="b6efc9d8ab1518c0f4511b1908030796cb0dacbbb59d94953e2d217e23b017a6"
def check_latest():
    if gh_json(f"repos/{REPO}/releases/latest")["id"]!=LATEST:
        raise U.UpdateError("Unexpected global latest release; abort")
def evidence(path):
    if path.stat().st_size!=58355 or U.file_hash(path)!=ART_SHA:
        raise U.UpdateError("Exact native staging evidence archive pin failed")
    with zipfile.ZipFile(path) as z:
        d=json.loads(z.read("private-drafts/draft-evidence.json"))
        a=json.loads(z.read("native-resource/evidence/acceptance.json"))
        idx=z.read("private-drafts/windows-releases.candidate.json")
        prior=json.loads(z.read("prior-private-drafts.json"))
    if d["android_latest_id"]!=LATEST or d["target_commit"]!=TARGET or d["prior_chunk_assets_preserved"] is not True or prior[0]["asset_ids"]!=d["chunks"]["asset_ids"]:
        raise U.UpdateError("Exact private draft proof mismatch")
    flags=("native_headless_save_migration","decline_zero_payload","interruption_kept_base_save","frozen_offline_verify_base_target_rollback","setup_only_preserved_game_pointer_save","resource_update_exact_signed_target","scoped_fixture_transport_not_live","canonical_index_and_legacy_discovery")
    if any(a.get(k) is not True for k in flags) or a["resource_download_bytes"]!=716662961 or a["full_zip_bytes"]!=1047273135 or a["fixed_download_bytes"]!=1866941476:
        raise U.UpdateError("Exact native resource acceptance not proven")
    if len(idx)!=285 or U.digest(idx)!=INDEX_SHA:
        raise U.UpdateError("Exact channel index pin mismatch")
    parsed=L.channel_index(idx)
    for group,(ident,tag,pre,count,total,h) in PINS.items():
        e=d[group];expected=d["expected_assets"][group]
        if e["id"]!=ident or e["tag"]!=tag or e["draft"] is not True or e["assets"]!=count or e["bytes"]!=total or len(expected)!=count or set(expected)!=set(e["asset_ids"]) or sum(x["size"] for x in expected.values())!=total or U.digest(json.dumps(expected,sort_keys=True,separators=(",",":")).encode())!=h:
            raise U.UpdateError("Exact evidence asset pins mismatch: "+group)
    return d,a,idx,parsed
def checked_release(group,d,*,public_only=False):
    ident,tag,pre,count,total,_=PINS[group]
    r=gh_json(f"repos/{REPO}/releases/{ident}")
    if r["id"]!=ident or r["tag_name"]!=tag or r["target_commitish"]!=TARGET or r["prerelease"] is not pre or type(r["draft"]) is not bool or (public_only and r["draft"]):
        raise U.UpdateError("Unexpected exact release identity/state: "+group)
    remote=assets_of(ident);expected=d["expected_assets"][group];ids=d[group]["asset_ids"]
    if set(remote)!=set(expected) or len(remote)!=count:
        raise U.UpdateError("Unexpected exact release asset set: "+group)
    for n,p in expected.items():
        a=remote[n]
        if a["id"]!=ids[n] or a["name"]!=n or a["state"]!="uploaded" or a["size"]!=p["size"] or a["digest"]!="sha256:"+p["sha256"]:
            raise U.UpdateError("Exact asset identity mismatch: "+n)
        if not r["draft"] and a.get("browser_download_url")!=L.BASE+tag+"/"+n:
            raise U.UpdateError("Public canonical asset URL mismatch: "+n)
    return r,remote
def promote(group,d):
    check_latest()
    r,remote=checked_release(group,d)
    ident,tag,pre,*_=PINS[group]
    if r["draft"]:
        payload={"draft":False,"prerelease":pre,"make_latest":"false"}
        got=subprocess.run(["gh","api","--method","PATCH",f"repos/{REPO}/releases/{ident}","--input","-"],input=json.dumps(payload),text=True,capture_output=True,check=True)
        response=json.loads(got.stdout)
        if response["id"]!=ident or response["draft"] is not False:
            raise U.UpdateError("Exact publication response mismatch: "+group)
    checked_release(group,d,public_only=True)
    check_latest()
    print("Public exact immutable release verified",group,ident,tag,flush=True)
def tiny(group,name,d):
    _,tag,*_=PINS[group];p=d["expected_assets"][group][name]
    b=L.bounded_get(L.BASE+tag+"/"+name,p["size"],asset=True,exact=p["size"])
    if U.digest(b)!=p["sha256"]:raise U.UpdateError("Public live metadata digest mismatch: "+name)
    return b
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--evidence",type=pathlib.Path,required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    a=p.parse_args()
    if os.getenv("WINDOWS_METADATA_PROMOTION_APPROVED")!="yes":
        raise U.UpdateError("Exact public metadata promotion not approved")
    key=base64.b64decode(os.environ.get("WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64",""),validate=True)
    pub=load_pem_public_key(key)
    if not isinstance(pub,Ed25519PublicKey) or hashlib.sha256(pub.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise U.UpdateError("Publisher fingerprint mismatch")
    d,acceptance,idx,index=evidence(a.evidence)
    check_latest()
    # Preflight every draft before any visibility mutation, including exact pins.
    for group in PINS:checked_release(group,d)
    promote("chunks",d)
    promote("resource",d)
    rr=tiny("resource",D.RECIPE_NAME,d);rs=tiny("resource",D.SIGNATURE_NAME,d)
    recipe=D.authenticate_recipe(rr,rs,key)
    if recipe["base_version"]!="4.2.0" or recipe["target_version"]!="4.2.1" or recipe["target_manifest_sha256"]!=index["manifest_sha256"] or recipe["target"]["sha256"]!=acceptance["target_pck_sha256"]:
        raise U.UpdateError("Public signed recipe differs from verified target")
    # All dependencies must be public+canonical before stable is visible.
    for group in ("chunks","resource"):checked_release(group,d,public_only=True)
    promote("stable",d)
    raw=tiny("stable",U.MANIFEST_NAME,d);sig=tiny("stable",U.SIGNATURE_NAME,d)
    m=U.authenticate_manifest(raw,sig,key)
    if m["version"]!="4.2.1" or m["schema"]!=2 or m["chunk_namespace"]!=U.CHUNK_NAMESPACE or U.digest(raw)!=index["manifest_sha256"] or U.digest(sig)!=index["signature_sha256"] or D.identity(m)!=recipe["target"]:
        raise U.UpdateError("Public signed manifest/index mismatch")
    expected_chunks={}
    for f in m["files"]:
        for c in f["chunks"]:
            if U.chunk_origin(c,m["version"])!="4.2.1":raise U.UpdateError("Unexpected reused chunk namespace")
            expected_chunks[U.chunk_name(c["sha256"])]={"size":c["size"],"sha256":c["sha256"]}
    if expected_chunks!=d["expected_assets"]["chunks"]:
        raise U.UpdateError("Signed public manifest/immutable chunks mismatch")
    # Live unauthenticated exact stable metadata route uses the production launcher.
    payload=json.loads(L.bounded_get(L.TAG_API+index["tag"],L.MAX_STABLE_RELEASE_JSON))
    found=L.stable_release(payload,"4.2.0")
    if found is None or found[0]!="4.2.1":raise U.UpdateError("Public launcher stable metadata not eligible")
    for name in (L.FULL_ZIP_NAME,U.MANIFEST_NAME,U.SIGNATURE_NAME):
        spec=d["expected_assets"]["stable"][name]
        if found[1][name]!=(L.BASE+index["tag"]+"/"+name,spec["size"],spec["sha256"]):
            raise U.UpdateError("Public launcher stable pins mismatch")
    check_latest()
    for group in PINS:checked_release(group,d,public_only=True)
    a.out.mkdir(exist_ok=False)
    (a.out/"windows-releases.json").write_bytes(idx)
    proof={"public_releases":{k:{"id":v[0],"tag":v[1],"prerelease":v[2],"assets":v[3],"bytes":v[4]} for k,v in PINS.items()},
        "latest_id":LATEST,"verified_public_manifest_signature":True,"verified_public_resource_signature":True,
        "public_launcher_metadata":True,"index_sha256":INDEX_SHA,"index_bytes":len(idx),
        "stable_pins":d["expected_assets"]["stable"],"asset_ids":d["stable"]["asset_ids"],"native_resource_download_bytes":acceptance["resource_download_bytes"],"target_commit":TARGET}
    (a.out/"promotion-proof.json").write_text(json.dumps(proof,indent=2),encoding="utf8")
    print(json.dumps(proof,indent=2))
if __name__=="__main__":main()
