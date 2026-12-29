"""Build offline preview or publisher-key-pinned Windows launcher."""
import argparse
import hashlib
import pathlib
import shutil
import subprocess
import sys
import tempfile

from cryptography.hazmat.primitives.serialization import load_pem_public_key, Encoding, PublicFormat
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from publisher_trust import EXPECTED_SPKI_SHA256

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out",type=pathlib.Path,required=True)
    p.add_argument("--preview",action="store_true")
    p.add_argument("--enable-resource-delta",action="store_true",help="Only reviewed stable builds after native signed patch gates")
    p.add_argument("--publisher-public-key",type=pathlib.Path,required=True)
    a=p.parse_args()
    if a.preview and a.enable_resource_delta:
        raise ValueError("Resource updates cannot be enabled in preview")
    trust=a.publisher_public_key.read_bytes()
    key=load_pem_public_key(trust)
    if not isinstance(key,Ed25519PublicKey) or hashlib.sha256(key.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise ValueError("Publisher key must match the owner-approved fingerprint")
    a.out.mkdir(exist_ok=True,parents=True)
    out=a.out.resolve()
    if (out/"MaSoeurLaLuneLauncher.exe").exists():
        raise FileExistsError("Refusing to overwrite existing launcher")
    with tempfile.TemporaryDirectory(prefix="msll-launcher-") as tmp:
        path=pathlib.Path(tmp)
        here=pathlib.Path(__file__).resolve().parent
        for f in ("launcher.py","update_core.py","pck_delta.py"):
            shutil.copyfile(here/f,path/f)
        (path/"publisher_trust.py").write_text("PINNED_PUBLISHER_PUBLIC_KEY_PEM = "+repr(trust)+"\nPREVIEW_BUILD = "+repr(a.preview)+"\nRESOURCE_DELTA_ENABLED = "+repr(a.enable_resource_delta)+"\n",encoding="utf-8")
        subprocess.run([sys.executable,"-m","PyInstaller","--onefile","--console","--noconfirm","--name","MaSoeurLaLuneLauncher","--distpath",str(out),"--workpath",str(path/"build"),"--specpath",str(path),str(path/"launcher.py")],cwd=path,check=True)
    if not (out/"MaSoeurLaLuneLauncher.exe").is_file():
        raise RuntimeError("Launcher not produced")
    print("Windows launcher created; online updates", "disabled" if a.preview else "publisher-trust pinned")

if __name__=="__main__":
    main()
