"""Measure changed 8 MiB payload chunks across two actual Windows packages.

Old archive is read-only; no extraction. Current game directory is an
actual Windows export. This reports network payload reuse, not disk writes,
and includes no speculative bsdiff ratios.
"""
import argparse
import hashlib
import json
import pathlib
import zipfile
from update_core import CHUNK, MAX_TOTAL, NAMES, REQUIRED

def chunks(stream):
    while True:
        data=stream.read(CHUNK)
        if not data: break
        yield hashlib.sha256(data).hexdigest(),len(data)

def measure(previous:pathlib.Path, current:pathlib.Path):
    available=set()
    old_files={}
    with zipfile.ZipFile(previous) as archive:
        for name in sorted(NAMES):
            matches=[i for i in archive.infolist() if i.filename == "MaSoeurLaLune/"+name]
            if not matches:
                if name in REQUIRED: raise ValueError("Previous package missing "+name)
                continue
            if len(matches)!=1 or not 0<matches[0].file_size<=MAX_TOTAL:
                raise ValueError("Previous package malformed "+name)
            old_files[name]=matches[0].file_size
            with archive.open(matches[0]) as f:
                available.update(chunks(f))
    report={"chunk_bytes":CHUNK,"previous_bytes":sum(old_files.values()),"new_bytes":0,"reused_bytes":0,"download_bytes":0,"files":[]}
    for name in sorted(NAMES):
        p=current/name
        if not p.is_file():
            if name in REQUIRED: raise ValueError("Current package missing "+name)
            continue
        if not 0<p.stat().st_size<=MAX_TOTAL: raise ValueError("New package malformed "+name)
        reused=needed=0
        with p.open("rb") as file:
            for item in chunks(file):
                if item in available: reused+=item[1]
                else: needed+=item[1]
        report["files"].append({"name":name,"new_bytes":p.stat().st_size,"reused_bytes":reused,"download_bytes":needed})
        report["new_bytes"]+=p.stat().st_size
        report["reused_bytes"]+=reused
        report["download_bytes"]+=needed
    assert report["new_bytes"]==report["reused_bytes"]+report["download_bytes"]
    report["avoided_download_fraction"]=report["reused_bytes"]/report["new_bytes"]
    return report

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--previous-zip",type=pathlib.Path,required=True)
    p.add_argument("--current-game",type=pathlib.Path,required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    a=p.parse_args()
    r=measure(a.previous_zip,a.current_game)
    a.out.write_text(json.dumps(r,indent=2),encoding="utf-8")
    print(json.dumps(r,indent=2))
