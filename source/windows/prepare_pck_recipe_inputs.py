"""Read only approved signed portable ZIPs; stage exact PCK + signed metadata.

No archive extraction of arbitrary paths, no execution or publisher private key.
An unsigned legacy ZIP cannot qualify as an installed base.
"""
import argparse
import base64
import hashlib
import pathlib
import shutil
import zipfile
import os
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,load_pem_public_key
from publisher_trust import EXPECTED_SPKI_SHA256
from publish_verified_windows import validate_zip
import update_core as U
import pck_delta as D

def stage(zip_path:pathlib.Path,release:str,out:pathlib.Path,key:bytes):
    U.version(release)
    D.plain_chain(zip_path);D.plain_chain(out)
    if not zip_path.is_file() or not 0<zip_path.stat().st_size<2147483648:
        raise U.UpdateError("Invalid portable archive")
    prefix="MaSoeurLaLune/"
    meta=prefix+"manifests/"+release
    with zipfile.ZipFile(zip_path) as z:
        names=z.namelist()
        if len(names)!=len(set(names)) or meta+".json" not in names or meta+".sig" not in names:
            raise U.UpdateError("No exact unique signed metadata in archive")
        if not 0<z.getinfo(meta+".json").file_size<=U.MAX_MANIFEST or z.getinfo(meta+".sig").file_size!=64:
            raise U.UpdateError("Signed metadata archive bound exceeded")
        raw=z.read(meta+".json");sig=z.read(meta+".sig")
    manifest=U.authenticate_manifest(raw,sig,key)
    if manifest["schema"]!=2 or manifest["version"]!=release or manifest.get("chunk_namespace")!=U.CHUNK_NAMESPACE:
        raise U.UpdateError("Expected exact signed schema2 Windows version")
    validate_zip(zip_path,manifest,raw,sig)
    identity=D.identity(manifest)
    if shutil.disk_usage(out.parent).free<identity["size"]+D.RESERVE:
        raise U.UpdateError("Insufficient space for verified PCK staging")
    out.mkdir(exist_ok=False)
    p=out/D.PCK
    with zipfile.ZipFile(zip_path) as z:
        with z.open(prefix+"versions/"+release+"/"+D.PCK) as source,p.open("xb") as target:
            remaining=identity["size"];h=hashlib.sha256()
            while remaining:
                data=source.read(min(U.CHUNK,remaining))
                if not data:raise U.UpdateError("Truncated signed PCK")
                target.write(data);h.update(data);remaining-=len(data)
            if source.read(1) or h.hexdigest()!=identity["sha256"]:
                raise U.UpdateError("Staged PCK digest mismatch")
    (out/U.MANIFEST_NAME).write_bytes(raw)
    (out/U.SIGNATURE_NAME).write_bytes(sig)
    return identity

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--zip",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    a=p.parse_args()
    key=base64.b64decode(os.environ.get("WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64",""),validate=True)
    pub=load_pem_public_key(key)
    if not isinstance(pub,Ed25519PublicKey) or hashlib.sha256(pub.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise U.UpdateError("Expected pinned publisher fingerprint")
    print("Verified portable PCK",a.version,stage(a.zip,a.version,a.out,key))
if __name__=="__main__":main()
