#!/usr/bin/env python3
"""Fail-closed rotation gate, consuming actual SDK tool output from the built APK."""
import argparse
from pathlib import Path
import re

OLD = "58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81"
PACKAGE = "com.vc351.masoeurlalune"
MIN_CODE = 135
APIS = (29, 30, 31, 32, 33, 34, 35, 36)
CAPS = {"installed data": "true", "shared UID": "false", "permission": "false",
        "rollback": "false", "auth": "false"}

def fingerprint(s):
    s = s.strip().replace(":", "").lower()
    if not re.fullmatch(r"[0-9a-f]{64}", s):
        raise ValueError("Invalid SHA-256 certificate fingerprint")
    return s

def verify_cert(text, new):
    if not re.search(r"^Verified using v3 scheme .*: true$", text, re.M):
        raise ValueError("Expected APK signature scheme v3")
    certs = re.findall(r"^Signer #\d+ certificate SHA-256 digest:\s*([a-fA-F0-9:]+)\s*$", text, re.M)
    if len(certs) != 1 or fingerprint(certs[0]) != new:
        raise ValueError("Active APK signer differs from independently pinned new certificate")

def verify_lineage(text, old, new):
    matches = list(re.finditer(r"^Signer #(\d+) in lineage certificate SHA-256 digest:\s*([a-fA-F0-9:]+)\s*$", text, re.M))
    if len(matches) != 2 or [m.group(1) for m in matches] != ["1", "2"]:
        raise ValueError("Expected exactly two ordered certificates in the APK's embedded lineage")
    if [fingerprint(m.group(2)) for m in matches] != [old, new]:
        raise ValueError("Embedded signer lineage does not match old and pinned new certificates")
    old_block = text[matches[0].end():matches[1].start()]
    for key, expected in CAPS.items():
        found = re.findall(r"^Has "+re.escape(key)+r" capability\s*:\s*(true|false)\s*$", old_block, re.M)
        if found != [expected]:
            raise ValueError("Unexpected old signer "+key+" capability")

def verify_badge(text, version, code, previous, package=PACKAGE, require_arm64=True):
    if not str(code).isdigit() or not str(previous).isdigit() or not (MIN_CODE <= int(previous) < int(code) <= 2_100_000_000):
        raise ValueError("Invalid or non-increasing Android versionCode")
    rows = re.findall(r"^package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", text, re.M)
    if rows != [(package,str(code),version)]:
        raise ValueError("APK package or release version mismatch")
    if re.findall(r"^sdkVersion:'([^']+)'", text, re.M) != ["29"]:
        raise ValueError("APK must declare Android 10 API 29")
    if re.search(r"^application-debuggable", text, re.M):
        raise ValueError("Debuggable APK cannot be a stable release")
    if require_arm64 and not re.search(r"^native-code:.*'arm64-v8a'", text, re.M):
        raise ValueError("ARM64 runtime missing")

def verify_signing(verify_outputs, lineage, expected_new, old=OLD):
    old,new=fingerprint(old),fingerprint(expected_new)
    if old==new or new==OLD:
        raise ValueError("The exposed old certificate must never be the current signer")
    for text in verify_outputs:
        verify_cert(text,new)
    verify_lineage(lineage,old,new)
    return new

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--expected-new",required=True)
    p.add_argument("--previous-code",required=True)
    p.add_argument("--build-code",required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--badging",required=True,type=Path)
    p.add_argument("--evidence-dir",required=True,type=Path)
    a=p.parse_args()
    try:
        # Require one check for every currently supported API from 29 through 36,
        # plus default verifier coverage (manifest's SDK through supported max).
        verify_signing([(a.evidence_dir / f"verify-{i}.txt").read_text() for i in APIS]+[(a.evidence_dir/"verify-default.txt").read_text()], (a.evidence_dir/"embedded-lineage.txt").read_text(), a.expected_new)
        verify_badge(a.badging.read_text(),a.version,a.build_code,a.previous_code)
        print("Verified migrated APK: active new signer, restricted old lineage, SDK29 and strictly increasing versionCode.")
    except (ValueError,OSError) as exc:
        p.exit(1,f"Migration release blocked: {exc}\n")
