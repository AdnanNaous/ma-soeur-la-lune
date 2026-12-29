"""CI-only owner-approved Ed25519 signing; never writes the private key.

Public key and independent private key are supplied by protected CI variables.
The manifest signature is verified with the pinned public fingerprint before
this process returns. Preview package still cannot contact public updates.
"""
import argparse
import base64
import hashlib
import json
import os
import pathlib

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import (Encoding, PublicFormat,
    load_pem_private_key, load_pem_public_key)
from publisher_trust import EXPECTED_SPKI_SHA256
from update_core import MANIFEST_NAME, SIGNATURE_NAME, authenticate_manifest, build_manifest

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--game",type=pathlib.Path,required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    p.add_argument("--public-output",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--notes",type=pathlib.Path,required=True)
    p.add_argument("--prior-dir",type=pathlib.Path)
    a=p.parse_args()
    try:
        private=base64.b64decode(os.environ.pop("WINDOWS_UPDATE_SIGNING_KEY_PEM_B64",""),validate=True)
        public=base64.b64decode(os.environ.get("WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64",""),validate=True)
        k=load_pem_private_key(private,password=None)
        v=load_pem_public_key(public)
        if not isinstance(k,Ed25519PrivateKey) or not isinstance(v,Ed25519PublicKey):
            raise ValueError
        der=v.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)
        if hashlib.sha256(der).hexdigest()!=EXPECTED_SPKI_SHA256 or k.public_key().public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)!=der:
            raise ValueError
    except Exception:
        raise SystemExit("Publisher key missing, malformed or fingerprint mismatch; no signed candidate") from None
    notes=json.loads(a.notes.read_text(encoding="utf-8"))
    if notes.get("version")!=a.version:
        raise SystemExit("Patch note version mismatch")
    previous=[]
    if a.prior_dir:
        old_manifest=a.prior_dir/MANIFEST_NAME
        old_signature=a.prior_dir/SIGNATURE_NAME
        if old_manifest.exists() or old_signature.exists():
            if not old_manifest.is_file() or not old_signature.is_file() or old_manifest.stat().st_size>2*1024*1024 or old_signature.stat().st_size!=64:
                raise SystemExit("Incomplete prior signed manifest")
            previous.append(authenticate_manifest(old_manifest.read_bytes(),old_signature.read_bytes(),public))
    manifest=build_manifest(a.game,a.out,a.version,notes["changes"],private,previous)
    verified=authenticate_manifest((a.out/MANIFEST_NAME).read_bytes(),(a.out/SIGNATURE_NAME).read_bytes(),public)
    if manifest!=verified:
        raise SystemExit("Signed candidate verification failed")
    a.public_output.write_bytes(public)
    print("Verified publisher-signed Windows candidate manifest; public fingerprint",EXPECTED_SPKI_SHA256)

if __name__=="__main__":
    main()
