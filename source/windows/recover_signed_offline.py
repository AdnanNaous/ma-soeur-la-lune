"""Recover a previously signed offline game and exact current chunks, without re-export.

Only the independently pinned full package may be used. No private signing
key or executable run. The bootstrap is rebuilt under its separate CI gate.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import pathlib
import zipfile

from cryptography.hazmat.primitives.serialization import load_pem_public_key, Encoding, PublicFormat
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from publisher_trust import EXPECTED_SPKI_SHA256
from update_core import (CHUNK, CHUNK_NAMESPACE, MANIFEST_NAME, SIGNATURE_NAME,
    MAX_MANIFEST, UpdateError, authenticate_manifest, version, digest, chunk_name, file_hash)

PREFIX="MaSoeurLaLune/"

def recover(package:pathlib.Path,game:pathlib.Path,chunks:pathlib.Path,public:bytes,release:str,expected_size:int,expected_sha:str,
            *,expected_fingerprint:str=EXPECTED_SPKI_SHA256)->dict:
    version(release)
    key=load_pem_public_key(public)
    if not isinstance(key,Ed25519PublicKey) or hashlib.sha256(key.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=expected_fingerprint:
        raise UpdateError("Publisher fingerprint mismatch")
    if not package.is_file() or not 0<expected_size<2147483648 or package.stat().st_size!=expected_size or file_hash(package)!=expected_sha:
        raise UpdateError("Offline package size/digest mismatch")
    if game.exists() or chunks.exists() or game.absolute()==chunks.absolute():
        raise UpdateError("Use separate new output directories")
    with zipfile.ZipFile(package) as pack:
        meta=PREFIX+"manifests/"+release
        for name,limit,exact in ((meta+".json",MAX_MANIFEST,None),(meta+".sig",64,64),(PREFIX+"current.json",2048,None)):
            info=pack.getinfo(name)
            if not 0<info.file_size<=limit or exact is not None and info.file_size!=exact:
                raise UpdateError("Offline package metadata bounds")
        raw,sig=pack.read(meta+".json"),pack.read(meta+".sig")
        m=authenticate_manifest(raw,sig,public)
        if m["version"]!=release or m["schema"]!=2 or m["chunk_namespace"]!=CHUNK_NAMESPACE:
            raise UpdateError("Unexpected signed offline manifest")
        expected={PREFIX+"MaSoeurLaLuneLauncher.exe",PREFIX+"READ ME.txt",PREFIX+"current.json",meta+".json",meta+".sig"}
        expected.update(PREFIX+"versions/"+release+"/"+f["name"] for f in m["files"])
        names=pack.namelist()
        if len(names)!=len(set(names)) or set(names)!=expected:
            raise UpdateError("Unexpected or duplicate archive member")
        if json.loads(pack.read(PREFIX+"current.json"))!={"active":release,"previous":None}:
            raise UpdateError("Offline package pointer mismatch")
        if any(c["source_version"]!=release for f in m["files"] for c in f["chunks"]):
            raise UpdateError("This offline-only bootstrap requires all chunks to originate in the package version")
        # Exact known paths; never use extractall or execute ZIP members.
        game.mkdir(parents=True,exist_ok=False)
        chunks.mkdir(parents=True,exist_ok=False)
        for f in m["files"]:
            info=pack.getinfo(PREFIX+"versions/"+release+"/"+f["name"])
            if info.file_size!=f["size"]:
                raise UpdateError("Offline game member size mismatch")
            h=hashlib.sha256()
            with pack.open(info) as inf,(game/f["name"]).open("xb") as outf:
                for c in f["chunks"]:
                    data=inf.read(c["size"])
                    if len(data)!=c["size"] or digest(data)!=c["sha256"]:
                        raise UpdateError("Offline game chunk digest mismatch")
                    h.update(data);outf.write(data)
                    target=chunks/chunk_name(c["sha256"])
                    if target.exists():
                        if target.stat().st_size!=len(data) or file_hash(target)!=c["sha256"]:
                            raise UpdateError("Conflicting duplicate chunk")
                    else:
                        with target.open("xb") as out:out.write(data)
                if inf.read(1) or h.hexdigest()!=f["sha256"]:
                    raise UpdateError("Offline game file digest mismatch")
        (chunks/MANIFEST_NAME).write_bytes(raw)
        (chunks/SIGNATURE_NAME).write_bytes(sig)
        return {"version":release,"package_sha256":expected_sha,"game_bytes":sum(f["size"] for f in m["files"]),
            "unique_chunks":len({c["sha256"] for f in m["files"] for c in f["chunks"]}),
            "manifest_sha256":digest(raw),"signature_sha256":digest(sig)}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--offline-zip",type=pathlib.Path,required=True)
    p.add_argument("--game",type=pathlib.Path,required=True)
    p.add_argument("--chunks",type=pathlib.Path,required=True)
    p.add_argument("--publisher-public-key",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--expected-size",type=int,required=True)
    p.add_argument("--expected-sha256",required=True)
    a=p.parse_args()
    r=recover(a.offline_zip,a.game,a.chunks,a.publisher_public_key.read_bytes(),a.version,a.expected_size,a.expected_sha256)
    print(json.dumps(r,sort_keys=True))
if __name__=="__main__":
    main()
