#!/usr/bin/env python3
"""Build a byte-identical, edition-specific APK delta. Never publishes.
Both exact base and target APKs must already be signed and hash-pinned.
"""
import argparse
import hashlib
import json
import pathlib
import re
import subprocess
import tempfile
from apk_delta import build, apply, digest

PACKAGE = "com.vc351.masoeurlalune"
CERT = "ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204"
HASH = re.compile(r"[a-f0-9]{64}\Z")
VERSION = re.compile(r"(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\Z")
CODE_LIMIT = 2100000000
PREFIX = {"full": "MaSoeurLaLune", "lite": "MaSoeurLaLune-Lite"}

def require(condition, message):
    if not condition:
        raise ValueError(message)

def version_tuple(s):
    require(VERSION.fullmatch(s) is not None, "invalid stable version")
    return tuple(map(int, s.split(".")))

def asset_name(edition, base_version, target_code, base_sha):
    require(edition in PREFIX, "unknown edition")
    version_tuple(base_version)
    require(type(target_code) is int and 0 < target_code <= CODE_LIMIT, "invalid target versionCode")
    require(HASH.fullmatch(base_sha) is not None, "invalid base SHA-256")
    return f"{PREFIX[edition]}-from-{base_version}-vc{target_code}-base-{base_sha}.msld"

def call(*args):
    return subprocess.run(args, check=True, capture_output=True, text=True).stdout

def package_info(aapt, apksigner, apk, expected_sha):
    require(HASH.fullmatch(expected_sha) is not None and digest(apk).hex() == expected_sha, "APK SHA mismatch")
    badging = call(aapt, "dump", "badging", str(apk))
    match = re.findall(r"^package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']+)'", badging, re.M)
    require(len(match) == 1 and match[0][0] == PACKAGE, "unexpected package identity")
    code = int(match[0][1])
    require(0 < code <= CODE_LIMIT, "invalid Android versionCode")
    version_tuple(match[0][2])
    result = call(apksigner, "verify", "--verbose", "--print-certs", "--min-sdk-version", "29", str(apk))
    active = re.findall(r"^Signer #[0-9]+ certificate SHA-256 digest: ([a-fA-F0-9]{64})\s*$", result, re.M)
    require([h.lower() for h in active] == [CERT], "active signer does not match official identity")
    return code, match[0][2]

def prepare(args):
    base, target = pathlib.Path(args.base), pathlib.Path(args.target)
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    base_code, base_version = package_info(args.aapt,args.apksigner,base,args.base_sha)
    target_code, target_version = package_info(args.aapt,args.apksigner,target,args.target_sha)
    require(base_version == args.base_version and target_version == args.target_version, "version mismatch")
    require(target_code > base_code and version_tuple(target_version) > version_tuple(base_version), "not an upgrade")
    name = asset_name(args.edition,base_version,target_code,args.base_sha)
    path = out/name
    require(not path.exists(), "refuse overwrite")
    with tempfile.TemporaryDirectory(dir=out) as temp:
        scratch = pathlib.Path(temp)
        patch = scratch/"patch.msld"
        try:
            result = build(base,target,patch)
        except ValueError as e:
            if str(e) == "delta not smaller than full APK":
                print(json.dumps({"edition":args.edition,"status":"no_saving","reason":str(e)}))
                return
            raise
        if result["patch_bytes"] * 5 >= result["target_bytes"] * 4:
            print(json.dumps({"edition":args.edition,"status":"too_large","patch_bytes":result["patch_bytes"],"target_bytes":result["target_bytes"]}))
            return
        rebuilt = scratch/"rebuilt.apk"
        apply(base,patch,rebuilt,result["patch_sha256"],args.target_sha)
        require(digest(rebuilt).hex() == args.target_sha and rebuilt.stat().st_size == target.stat().st_size, "target reconstruction mismatch")
        require(package_info(args.aapt,args.apksigner,rebuilt,args.target_sha)==(target_code,target_version), "reconstructed APK identity mismatch")
        patch.rename(path)
        result.update({"edition":args.edition,"status":"verified","name":name,"base_version":base_version,"base_code":base_code,"target_version":target_version,"target_code":target_code})
        (out/(name+".json")).write_text(json.dumps(result,indent=2)+"\n",encoding="utf-8")
        print(json.dumps(result))

if __name__ == "__main__":
    p=argparse.ArgumentParser(description=__doc__)
    for a in ("base","target","out","aapt","apksigner","base-sha","target-sha","base-version","target-version"):
        p.add_argument("--"+a,required=True)
    p.add_argument("--edition",choices=sorted(PREFIX),required=True)
    prepare(p.parse_args())
