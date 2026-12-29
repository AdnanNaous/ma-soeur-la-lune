#!/usr/bin/env python3
"""Fail closed if APK export re-imported, omitted or duplicated any staged WebP."""
import argparse,hashlib,json,pathlib,re,zipfile
def verify(apk,manifest):
    m=json.loads(pathlib.Path(manifest).read_text())
    entries=m["entries"]
    if not entries or m["files_checked"]!=len(entries) or not str(m.get("engine","")).startswith("4.6.3"):
        raise ValueError("Missing or inconsistent WebP staging evidence")
    with zipfile.ZipFile(apk) as z:
        names=z.namelist()
        for e in entries:
            if not e["source"].startswith("res://tex/") or not e["cache"].startswith("res://.godot/imported/"):
                raise ValueError("Invalid resource path in evidence")
            raw="assets/"+e["source"].removeprefix("res://")
            cache="assets/"+e["cache"].removeprefix("res://")
            if raw in names or names.count(cache)!=1 or names.count(raw+".import")!=1:
                raise ValueError("Raw duplicate, missing or duplicated cache: "+raw)
            remap = z.getinfo(raw+".import")
            if remap.file_size > 4096:
                raise ValueError("Unexpected export remap size: "+raw)
            paths = re.findall(r'(?m)^path="([^"]+)"$',z.read(remap).decode("utf-8"))
            if paths != [e["cache"]]:
                raise ValueError("Export resource remap does not point to verified cache: "+raw)
            if z.getinfo(cache).file_size!=e["after_bytes"]:
                raise ValueError("Export cache size differs from staged bytes: "+cache)
            h=hashlib.sha256()
            with z.open(cache) as f:
                while chunk:=f.read(1024*1024):
                    h.update(chunk)
            if h.hexdigest()!=e["cache_sha256"]:
                raise ValueError("Export regenerated or altered compact cache: "+cache)
    return {"files_verified":len(entries),"saving_bytes":m["saving_bytes"]}
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("apk",type=pathlib.Path)
    p.add_argument("manifest",type=pathlib.Path)
    a=p.parse_args()
    print(json.dumps(verify(a.apk,a.manifest),sort_keys=True))
