"""Build portable full initial installation; optionally use signed metadata.

Preview mode contains no publisher key, and launcher cannot update online.
Stable packaging requires the independently signed initial manifest and key.
"""
import argparse
import json
import pathlib
import zipfile

from update_core import (MANIFEST_NAME,SIGNATURE_NAME,authenticate_manifest,
                         json_bytes,verified_folder,version)
from validate_package import pe_machine,sha

def package(game, launcher, target, release, notes, preview, metadata=None, key=None):
    version(release)
    if not launcher.is_file() or pe_machine(launcher)!=0x8664:
        raise ValueError("Expected native x64 launcher")
    if not (game/"MaSoeurLaLune.exe").is_file() or not (game/"MaSoeurLaLune.pck").is_file():
        raise ValueError("Missing game")
    for path in game.iterdir():
        if not path.is_file():
            raise ValueError("Unexpected nested game file")
        if path.suffix.lower() in (".exe",".dll") and pe_machine(path)!=0x8664:
            raise ValueError("Wrong architecture: "+path.name)
    if metadata is not None or key:
        if metadata is None or not key:
            raise ValueError("Signed initial install requires manifest and publisher key")
        raw=(metadata/MANIFEST_NAME).read_bytes()
        sig=(metadata/SIGNATURE_NAME).read_bytes()
        manifest=authenticate_manifest(raw,sig,key)
        if manifest["version"]!=release or not verified_folder(game,manifest):
            raise ValueError("Initial install does not match signed manifest")
    elif not preview:
        raise ValueError("Stable initial installer requires publisher signature")
    if notes.get("version")!=release:
        raise ValueError("Patch notes do not match build")
    prefix="MaSoeurLaLune/"
    with zipfile.ZipFile(target,"x",compression=zipfile.ZIP_DEFLATED,compresslevel=3) as pack:
        pack.write(launcher,prefix+"MaSoeurLaLuneLauncher.exe")
        pack.writestr(prefix+"current.json",json_bytes({"active":release,"previous":None}))
        for f in sorted(game.iterdir()):
            pack.write(f,prefix+"versions/"+release+"/"+f.name)
        if metadata is not None:
            pack.writestr(prefix+"manifests/"+release+".json",raw)
            pack.writestr(prefix+"manifests/"+release+".sig",sig)
        text="Ma Soeur, la Lune - Windows x64 "+release+"\r\nExtract all files together to your own writable folder. Open MaSoeurLaLuneLauncher.exe.\r\n"
        text+=("This preview is offline-only and cannot install public updates.\r\n" if preview else "The launcher automatically checks for a new Windows version before launch. If one is available, it shows the exact download size and waits for Update or Later. No game-data download is automatic. Use --offline to skip checking; use --rollback to return to the previous verified build.\r\n")
        text+="The launcher preserves game data in the separate AppData save directory. Keep the full folder. Start with Potato/Low on older graphics. Actual device FPS is not guaranteed.\r\n"
        pack.writestr(prefix+"READ ME.txt",text)
    with zipfile.ZipFile(target) as pack:
        if pack.testzip() is not None:
            raise ValueError("Portable package ZIP failed CRC")
    if target.stat().st_size>=2147483648:
        raise ValueError("Package exceeds GitHub asset ceiling")
    print("Portable package",target.stat().st_size,"bytes",sha(target))
    return {"bytes":target.stat().st_size,"sha256":sha(target)}

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--game",type=pathlib.Path,required=True)
    p.add_argument("--launcher",type=pathlib.Path,required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--notes",type=pathlib.Path,required=True)
    p.add_argument("--report",type=pathlib.Path,required=True)
    p.add_argument("--preview",action="store_true")
    p.add_argument("--signed-manifest-dir",type=pathlib.Path)
    p.add_argument("--publisher-public-key",type=pathlib.Path)
    a=p.parse_args()
    key=a.publisher_public_key.read_bytes() if a.publisher_public_key else None
    report=package(a.game,a.launcher,a.out,a.version,json.loads(a.notes.read_text(encoding="utf-8")),a.preview,a.signed_manifest_dir,key)
    a.report.write_text(json.dumps(report,indent=2),encoding="utf-8")
