"""Read-only discover latest prior signed Windows release, for dedup only."""
import argparse
import base64
import hashlib
import json
import os
import pathlib

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,load_pem_public_key
from publisher_trust import EXPECTED_SPKI_SHA256
from update_core import MANIFEST_NAME,SIGNATURE_NAME,authenticate_manifest,version,digest,UpdateError,CHUNK_NAMESPACE
from launcher import LIST_API,MAX_RELEASE_PAGES,MAX_RELEASE_JSON,bounded_get,stable_release

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--target-version",required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    a=p.parse_args()
    target=version(a.target_version)
    public=base64.b64decode(os.environ.get("WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64",""),validate=True)
    key=load_pem_public_key(public)
    if not isinstance(key,Ed25519PublicKey) or hashlib.sha256(key.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise UpdateError("Unexpected public publisher key fingerprint")
    found=None
    for page in range(1,MAX_RELEASE_PAGES+1):
        values=json.loads(bounded_get(LIST_API+str(page),MAX_RELEASE_JSON))
        if not isinstance(values,list):
            raise UpdateError("Invalid release list")
        for value in values:
            result=stable_release(value,"0.0.0")
            if result and version(result[0])<target and (found is None or version(result[0])>version(found[0])):
                found=result
        if len(values)<5:
            break
    a.out.mkdir(parents=True,exist_ok=False)
    if not found:
        print("No prior signed Windows manifest; first signed publication")
        return
    release,assets=found
    def fetch(name):
        url,size,sha=assets[name]
        content=bounded_get(url,size,asset=True,exact=size)
        if digest(content)!=sha:
            raise UpdateError("Prior manifest metadata checksum mismatch")
        return content
    raw,sig=fetch(MANIFEST_NAME),fetch(SIGNATURE_NAME)
    prior=authenticate_manifest(raw,sig,public)
    if prior["version"]!=release or prior.get("schema")!=2 or prior.get("chunk_namespace")!=CHUNK_NAMESPACE:
        raise UpdateError("Prior release manifest mismatch")
    (a.out/MANIFEST_NAME).write_bytes(raw)
    (a.out/SIGNATURE_NAME).write_bytes(sig)
    print("Verified prior stable Windows manifest",release)

if __name__=="__main__":
    main()
