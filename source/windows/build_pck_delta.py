"""Protected CI-only optional resource patch generator; no automatic publication.

Uses the same authorized Ed25519 publisher key/fingerprint as publisher_sign.
Both previous installed release and target full manifests must already be
verified signed schema-2 releases. Do not use an unsigned legacy install.
"""
import argparse
import base64
import hashlib
import os
from pathlib import Path
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey,Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,load_pem_private_key,load_pem_public_key
from publisher_trust import EXPECTED_SPKI_SHA256
import update_core as U
import pck_delta as D


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--base-game',type=Path,required=True)
    p.add_argument('--base-meta',type=Path,required=True)
    p.add_argument('--target-game',type=Path,required=True)
    p.add_argument('--target-meta',type=Path,required=True)
    p.add_argument('--out',type=Path,required=True)
    a=p.parse_args()
    try:
        private=base64.b64decode(os.environ.pop('WINDOWS_UPDATE_SIGNING_KEY_PEM_B64',''),validate=True)
        public=base64.b64decode(os.environ.get('WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64',''),validate=True)
        key=load_pem_private_key(private,password=None);verify=load_pem_public_key(public)
        if not isinstance(key,Ed25519PrivateKey) or not isinstance(verify,Ed25519PublicKey):raise ValueError
        der=verify.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)
        if hashlib.sha256(der).hexdigest()!=EXPECTED_SPKI_SHA256 or key.public_key().public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)!=der:raise ValueError
    except Exception:
        raise SystemExit('Publisher signing key missing or fingerprint mismatch; no patch generated') from None
    def metadata(directory):return D.bounded_read(directory/U.MANIFEST_NAME,U.MAX_MANIFEST),D.bounded_read(directory/U.SIGNATURE_NAME,64,64)
    br,bs=metadata(a.base_meta);tr,ts=metadata(a.target_meta)
    recipe=D.build_recipe(a.base_game/D.PCK,a.target_game/D.PCK,br,bs,tr,ts,public,key.sign,a.out)
    print('Verified resource patch',D.release_tag(recipe['base_version'],recipe['target_version']),
          'compressed literal bytes',sum(x['size'] for x in recipe['assets']),
          'raw literal bytes',recipe['literal_bytes'],'unique assets',len(recipe['assets']))

if __name__=='__main__':main()
