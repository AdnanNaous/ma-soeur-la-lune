#!/usr/bin/env python3
"""Fail-closed verification of the immutable candidate, without executing it.

Production pins come from completed workflow 52643021913 and byte-verified
evidence artifact 18199790222. Only the exact preview package is retained.
The helper reads one outer ZIP and writes its sole inner ZIP; it never
extracts executable contents, starts the game, signs, deploys, or publishes.
"""
import base64
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import zipfile

ARTIFACT_BYTES = 1044223622
ARTIFACT_HASH = "bb51b8ef850b9f2904aba76aa930970b31ba407375a2c960d75a9ac34fd8a51d"
PACKAGE = "MaSoeurLaLune-Windows-Preview.zip"
PACKAGE_BYTES = 1044223442
PACKAGE_HASH = "a21a2564fc00e9424cd2c7bc823ede912caa1bb85c1fb7d255e25150b49210cd"
MANIFEST_BYTES = 30517
MANIFEST_HASH = "37ae8fa76ce207073af2759595142480a4d5e31bb795ff3e3b83a504c0717891"
SIGNATURE_BYTES = 64
SIGNATURE_HASH = "6c9b513805a420dd4e9d78c75d5e392047540f3497c0a5b44ba69a62cca40394"
PUBLISHER_SPKI_SHA256 = "4ed6525661aa2b8f037c9eca4f3c8afacb27705c617f61de902e9c23097c6312"
GAME = {
    "MaSoeurLaLune.console.exe": (172032, "9d937f182dc3a5f2bebff549a9c63186c59fbcf17bc11b4010b6c8750ca2a2d8"),
    "MaSoeurLaLune.exe": (104640512, "48a506e9b2db310d1dbe076792e437bb28dee54d653874b925f6e2850e4c5084"),
    "MaSoeurLaLune.pck": (1971844132, "e19ec4b80ff525da4b52aae9529d7d77270536bdd6feff887f89dc8b7d9d35a4"),
}

def require(condition, message):
    if not condition:
        raise ValueError(message)

def stream_hash(source, target=None, limit=None):
    result = hashlib.sha256()
    total = 0
    while True:
        chunk = source.read(1024 * 1024)
        if not chunk:
            break
        total += len(chunk)
        require(limit is None or total <= limit, "stream grew beyond pinned length")
        result.update(chunk)
        if target is not None:
            target.write(chunk)
    return total, result.hexdigest()

def check_file(path, pinned):
    require(path.is_file() and path.stat().st_size == pinned[0], "wrong file length")
    with path.open("rb") as source:
        require(stream_hash(source, limit=pinned[0]) == pinned, "wrong file digest")

def strict_entries(pack, expected):
    items = pack.infolist()
    require(len(items) == len(expected) and {i.filename for i in items} == expected,
            "unexpected or duplicate ZIP member")
    for i in items:
        require(not i.is_dir() and not (i.flag_bits & 1), "directory/encrypted member")
        typ = stat.S_IFMT(i.external_attr >> 16)
        require(typ in (0, stat.S_IFREG), "non-regular ZIP member")
    return {i.filename: i for i in items}

def check_member(pack, member, pinned):
    require(pack.getinfo(member).file_size == pinned[0], "unexpected member length")
    with pack.open(member) as source:
        require(stream_hash(source, limit=pinned[0]) == pinned, "unexpected member hash")

def verify_signature(manifest, signature, public_pem, expected_spki, work):
    # openssl is installed on standard Ubuntu runners. The key is public.
    public = work / "publisher-public.pem"
    raw = work / "preview-manifest.json"
    sig = work / "preview-manifest.sig"
    for path, content in [(public, public_pem), (raw, manifest), (sig, signature)]:
        with path.open("xb") as f:
            f.write(content)
    der = subprocess.run(
        ["openssl", "pkey", "-pubin", "-in", str(public), "-outform", "DER"],
        check=True, capture_output=True,
    ).stdout
    require(hashlib.sha256(der).hexdigest() == expected_spki, "wrong publisher public key")
    subprocess.run(
        ["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", str(public),
         "-sigfile", str(sig), "-rawin", "-in", str(raw)],
        check=True, capture_output=True,
    )

def extract_package(outer, output, artifact_pin, package_pin):
    check_file(outer, artifact_pin)
    with zipfile.ZipFile(outer) as z:
        i = strict_entries(z, {output.name})[output.name]
        require(i.file_size == package_pin[0], "wrong inner ZIP length")
        with z.open(i) as source, output.open("xb") as destination:
            require(stream_hash(source, destination, limit=package_pin[0]) == package_pin,
                    "wrong inner ZIP digest")
    check_file(output, package_pin)

def verify_inner(output, work, key, manifest_pin, signature_pin, game, expected_spki):
    prefix = "MaSoeurLaLune/"
    version = "4.2.1"
    m = prefix + "manifests/" + version + ".json"
    sig = prefix + "manifests/" + version + ".sig"
    launcher = prefix + "MaSoeurLaLuneLauncher.exe"
    pointer = prefix + "current.json"
    readme = prefix + "READ ME.txt"
    paths = {prefix + "versions/" + version + "/" + name: pin for name, pin in game.items()}
    expected = {m, sig, launcher, pointer, readme} | set(paths)
    with zipfile.ZipFile(output) as z:
        entries = strict_entries(z, expected)
        check_member(z, m, manifest_pin)
        check_member(z, sig, signature_pin)
        raw, signature = z.read(m), z.read(sig)
        manifest = json.loads(raw)
        require(manifest["schema"] == 2 and manifest["version"] == version, "wrong manifest version")
        mf = manifest["files"]
        require(len(mf) == len(game), "wrong manifest member count")
        require({f["name"]: (f["size"], f["sha256"]) for f in mf} == game, "wrong manifest member identity")
        require(entries[pointer].file_size < 256 and
                json.loads(z.read(pointer)) == {"active": version, "previous": None}, "wrong preview pointer")
        require(entries[readme].file_size < 4096 and
                b"This preview is offline-only and cannot install public updates." in z.read(readme),
                "missing offline-only preview label")
        verify_signature(raw, signature, key, expected_spki, work)
        for name, pin in paths.items():
            check_member(z, name, pin)
        require(0 < entries[launcher].file_size < 512 * 1024 * 1024, "invalid launcher size")
        # Inner package SHA pins this launcher's exact original bytes. A full
        # streaming read also exercises its CRC; no process is executed.
        with z.open(launcher) as source:
            count, _ = stream_hash(source, limit=entries[launcher].file_size)
            require(count == entries[launcher].file_size, "incomplete launcher")

if __name__ == "__main__":
    require(len(sys.argv) == 3, "usage: helper OUTER_ZIP PRIVATE_WORK_DIRECTORY")
    outer = Path(sys.argv[1])
    work = Path(sys.argv[2])
    output = work / PACKAGE
    key = base64.b64decode(os.environ["WINDOWS_UPDATE_PUBLIC_KEY_PEM_B64"], validate=True)
    extract_package(outer, output, (ARTIFACT_BYTES, ARTIFACT_HASH), (PACKAGE_BYTES, PACKAGE_HASH))
    verify_inner(output, work, key, (MANIFEST_BYTES, MANIFEST_HASH),
                 (SIGNATURE_BYTES, SIGNATURE_HASH), GAME, PUBLISHER_SPKI_SHA256)
    print("Exact Windows preview outer archive, inner ZIP, manifest and signature verified.")

