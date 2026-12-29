"""Authenticated, version-directory Windows update core.

No shell, extraction, downloaded scripts, administrative operations or save
directory writes. The launcher supplies the embedded publisher trust key.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import pathlib
import re
import shutil
import stat
import tempfile
from typing import Callable

from cryptography.hazmat.primitives.serialization import load_pem_private_key, load_pem_public_key
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

CHUNK = 8 * 1024 * 1024
MAX_MANIFEST = 2 * 1024 * 1024
MAX_TOTAL = 8 * 1024**3
NAMES = {"MaSoeurLaLune.exe", "MaSoeurLaLune.console.exe", "MaSoeurLaLune.pck", "libEGL.dll", "libGLESv2.dll", "accesskit.x86_64.dll"}
REQUIRED = {"MaSoeurLaLune.exe", "MaSoeurLaLune.pck"}
ANGLE_PAIR = {"libEGL.dll", "libGLESv2.dll"}
VERSION_RE = re.compile(r"(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\Z")
SHA_RE = re.compile(r"[0-9a-f]{64}\Z")
MANIFEST_NAME = "MaSoeurLaLune-Windows-update.json"
SIGNATURE_NAME = "MaSoeurLaLune-Windows-update.sig"

class UpdateError(RuntimeError):
    pass

def version(value: str) -> tuple[int, int, int]:
    if not isinstance(value, str) or not VERSION_RE.fullmatch(value):
        raise UpdateError("Invalid version")
    return tuple(map(int, value.split(".")))

def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def json_bytes(payload: dict) -> bytes:
    return json.dumps(payload, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")

def safe_entry(path: pathlib.Path) -> bool:
    """Reject symbolic links / Windows junctions before touching a target."""
    try:
        mode = path.lstat()
    except FileNotFoundError:
        return True
    return not (stat.S_ISLNK(mode.st_mode) or getattr(mode, "st_file_attributes", 0) & getattr(stat, "FILE_ATTRIBUTE_REPARSE_POINT", 0x400))

def require_plain(path: pathlib.Path) -> None:
    if not safe_entry(path):
        raise UpdateError("Unsafe install path")

def file_hash(path: pathlib.Path) -> str:
    require_plain(path)
    h = hashlib.sha256()
    with path.open("rb") as handle:
        for b in iter(lambda: handle.read(CHUNK), b""):
            h.update(b)
    return h.hexdigest()

def validate_manifest(payload: dict) -> dict:
    if not isinstance(payload, dict) or set(payload) != {"schema", "version", "chunk_bytes", "files", "changes"}:
        raise UpdateError("Unexpected manifest fields")
    if type(payload["schema"]) is not int or payload["schema"] != 1 or payload["chunk_bytes"] != CHUNK:
        raise UpdateError("Unknown manifest schema")
    version(payload["version"])
    changes = payload["changes"]
    if not isinstance(changes, list) or len(changes) > 8 or any(not isinstance(x, str) or not x.strip() or len(x) > 180 or "\r" in x or "\n" in x for x in changes):
        raise UpdateError("Invalid patch notes")
    files = payload["files"]
    if not isinstance(files, list) or not files or len(files) > len(NAMES):
        raise UpdateError("Invalid file manifest")
    seen: set[str] = set()
    total = 0
    for f in files:
        if not isinstance(f, dict) or set(f) != {"name", "size", "sha256", "chunks"}:
            raise UpdateError("Invalid file entry")
        name, size, sha, chunks = (f[k] for k in ("name", "size", "sha256", "chunks"))
        if not isinstance(name, str) or name not in NAMES or name in seen:
            raise UpdateError("Unapproved or duplicate file")
        seen.add(name)
        if type(size) is not int or size <= 0 or size > MAX_TOTAL or not isinstance(sha, str) or not SHA_RE.fullmatch(sha):
            raise UpdateError("Invalid file size/digest")
        total += size
        if total > MAX_TOTAL or not isinstance(chunks, list) or len(chunks) != (size + CHUNK - 1) // CHUNK:
            raise UpdateError("Invalid total/chunk count")
        remain = size
        for chunk in chunks:
            if not isinstance(chunk, dict) or set(chunk) != {"sha256", "size"}:
                raise UpdateError("Invalid chunk entry")
            if not isinstance(chunk["sha256"], str) or not SHA_RE.fullmatch(chunk["sha256"]) or type(chunk["size"]) is not int or chunk["size"] != min(remain, CHUNK):
                raise UpdateError("Invalid chunk length/digest")
            remain -= chunk["size"]
        if remain != 0:
            raise UpdateError("Chunk lengths mismatch")
    if not REQUIRED <= seen:
        raise UpdateError("Missing executable or data")
    if seen & ANGLE_PAIR and not ANGLE_PAIR <= seen:
        raise UpdateError("Incomplete dynamic ANGLE pair")
    return payload

def authenticate_manifest(raw: bytes, signature: bytes, pinned_public_key_pem: bytes) -> dict:
    if not pinned_public_key_pem or len(signature) != 64 or not 0 < len(raw) <= MAX_MANIFEST:
        raise UpdateError("Missing publisher trust or manifest signature")
    try:
        key = load_pem_public_key(pinned_public_key_pem)
        if not isinstance(key, Ed25519PublicKey):
            raise UpdateError("Expected pinned Ed25519 publisher key")
        key.verify(signature, raw)
        def no_dupes(pairs):
            result = {}
            for k, v in pairs:
                if k in result:
                    raise UpdateError("Duplicate JSON key")
                result[k] = v
            return result
        payload = json.loads(raw, object_pairs_hook=no_dupes)
        return validate_manifest(payload)
    except (ValueError, TypeError, UnicodeError, KeyError) as e:
        raise UpdateError("Invalid signed manifest") from e
    except Exception as e:
        if isinstance(e, UpdateError):
            raise
        raise UpdateError("Publisher signature verification failed") from e

def chunk_name(sha: str) -> str:
    if not isinstance(sha, str) or not SHA_RE.fullmatch(sha):
        raise UpdateError("Malformed chunk digest")
    return f"winchunk-{sha}.bin"

def build_manifest(game_dir: pathlib.Path, out: pathlib.Path, release: str, changes: list[str], signing_key: bytes | None) -> dict:
    version(release)
    require_plain(game_dir)
    out.mkdir(parents=True, exist_ok=False)
    files = []
    try:
        for name in sorted(NAMES):
            path = game_dir / name
            if not path.exists():
                if name in REQUIRED:
                    raise UpdateError(f"Missing exported {name}")
                continue
            require_plain(path)
            h = hashlib.sha256()
            n = 0
            chunks = []
            with path.open("rb") as file:
                for data in iter(lambda: file.read(CHUNK), b""):
                    n += len(data)
                    if n > MAX_TOTAL:
                        raise UpdateError("Build exceeds update limit")
                    h.update(data)
                    sha = digest(data)
                    target = out / chunk_name(sha)
                    if not target.exists():
                        with target.open("xb") as part:
                            part.write(data)
                    chunks.append({"sha256": sha, "size": len(data)})
            files.append({"name": name, "size": n, "sha256": h.hexdigest(), "chunks": chunks})
        if len({c["sha256"] for f in files for c in f["chunks"]}) > 980:
            raise UpdateError("Too many chunk assets for GitHub release")
        manifest = validate_manifest({"schema": 1, "version": release, "chunk_bytes": CHUNK, "files": files, "changes": changes})
        raw = json_bytes(manifest)
        if len(raw) > MAX_MANIFEST:
            raise UpdateError("Manifest exceeds limit")
        (out / MANIFEST_NAME).write_bytes(raw)
        if signing_key:
            key = load_pem_private_key(signing_key, password=None)
            if not isinstance(key, Ed25519PrivateKey):
                raise UpdateError("Publisher key must be Ed25519")
            (out / SIGNATURE_NAME).write_bytes(key.sign(raw))
        return manifest
    except Exception:
        # Exclusively owned output directory created just above.
        shutil.rmtree(out)
        raise

def read_pointer(root: pathlib.Path) -> dict:
    p = root / "current.json"
    require_plain(p)
    if p.stat().st_size > 2048:
        raise UpdateError("Invalid current pointer size")
    raw = json.loads(p.read_bytes())
    if not isinstance(raw, dict) or set(raw) != {"active", "previous"}:
        raise UpdateError("Invalid installed pointer")
    version(raw["active"])
    if raw["previous"] is not None:
        version(raw["previous"])
    return raw

def atomic_pointer(root: pathlib.Path, new: dict) -> None:
    # Same volume, closed file, fsync before replacement. The installed
    # game and old version remain available if the write/rename fails.
    with tempfile.NamedTemporaryFile(dir=root, prefix=".current-", delete=False) as f:
        temp = pathlib.Path(f.name)
        try:
            f.write(json_bytes(new))
            f.flush()
            os.fsync(f.fileno())
        except BaseException:
            f.close()
            temp.unlink(missing_ok=True)
            raise
    try:
        require_plain(root / "current.json")
        os.replace(temp, root / "current.json")
    finally:
        temp.unlink(missing_ok=True)

def save_authenticated_metadata(root: pathlib.Path, release: str, raw: bytes, sig: bytes) -> None:
    version(release)
    manifest_dir = root / "manifests"
    require_plain(manifest_dir)
    manifest_dir.mkdir(exist_ok=True)
    for suffix, data in ((".json", raw), (".sig", sig)):
        target = manifest_dir / (release + suffix)
        require_plain(target)
        with tempfile.NamedTemporaryFile(dir=manifest_dir,prefix=".manifest-",delete=False) as f:
            temp = pathlib.Path(f.name)
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
        try:
            os.replace(temp,target)
        finally:
            temp.unlink(missing_ok=True)

def authenticated_installed_manifest(root: pathlib.Path, release: str, pinned_key: bytes) -> dict:
    version(release)
    directory = root / "manifests"
    require_plain(directory)
    manifest = directory / (release+".json")
    signature = directory / (release+".sig")
    require_plain(manifest)
    require_plain(signature)
    if not manifest.is_file() or not signature.is_file() or manifest.stat().st_size > MAX_MANIFEST or signature.stat().st_size != 64:
        raise UpdateError("Installed version metadata missing or invalid")
    data = authenticate_manifest(manifest.read_bytes(),signature.read_bytes(),pinned_key)
    if data["version"] != release:
        raise UpdateError("Installed manifest version mismatch")
    return data

def verified_folder(folder: pathlib.Path, manifest: dict) -> bool:
    require_plain(folder)
    if not folder.is_dir():
        return False
    names = {f["name"] for f in manifest["files"]}
    if {p.name for p in folder.iterdir()} != names:
        return False
    return all(safe_entry(folder/f["name"]) and (folder/f["name"]).is_file() and (folder/f["name"]).stat().st_size == f["size"] and file_hash(folder/f["name"]) == f["sha256"] for f in manifest["files"])

def local_chunk_index(folder: pathlib.Path) -> dict:
    require_plain(folder)
    result = {}
    for name in NAMES:
        path = folder / name
        if not path.is_file():
            continue
        require_plain(path)
        if path.stat().st_size > MAX_TOTAL:
            continue
        with path.open("rb") as f:
            while True:
                offset = f.tell()
                b = f.read(CHUNK)
                if not b:
                    break
                result[digest(b)] = (path, offset, len(b))
    return result

def apply_update(root: pathlib.Path, raw: bytes, sig: bytes, pinned_key: bytes,
                 fetch: Callable[[str, int], bytes]) -> dict:
    """Verify signed manifest first, reuse local chunks, stage whole version,
    then atomically switch pointer. Call when launcher owns update lock.
    """
    manifest = authenticate_manifest(raw, sig, pinned_key)
    require_plain(root)
    root = root.resolve(strict=True)
    pointer = read_pointer(root)
    old, new = pointer["active"], manifest["version"]
    if version(new) <= version(old):
        raise UpdateError("Refusing downgrade or same-version update")
    versions = root / "versions"
    require_plain(versions)
    current = versions / old
    require_plain(current)
    if not current.is_dir():
        raise UpdateError("Installed version is missing")
    final = versions / new
    require_plain(final)
    if final.exists():
        if not verified_folder(final, manifest):
            raise UpdateError("Existing target version is not verified")
        save_authenticated_metadata(root,new,raw,sig)
        atomic_pointer(root, {"active": new, "previous": old})
        return {"version": new, "downloaded": 0, "reused": 0, "changes": manifest["changes"]}
    if shutil.disk_usage(versions).free < sum(f["size"] for f in manifest["files"]) + CHUNK:
        raise UpdateError("Not enough disk space to preserve rollback copy")
    index = local_chunk_index(current)
    stage = pathlib.Path(tempfile.mkdtemp(prefix=".staging-", dir=versions))
    downloaded = reused = 0
    try:
        for item in manifest["files"]:
            h = hashlib.sha256()
            target = stage / item["name"]
            with target.open("xb") as f:
                for chunk in item["chunks"]:
                    sha, length = chunk["sha256"], chunk["size"]
                    data = None
                    if sha in index:
                        old_path, offset, known_len = index[sha]
                        require_plain(old_path)
                        if known_len == length:
                            with old_path.open("rb") as prev:
                                prev.seek(offset)
                                b = prev.read(length)
                            if len(b) == length and digest(b) == sha:
                                data = b
                                reused += len(data)
                    if data is None:
                        data = fetch(chunk_name(sha), length)
                        if not isinstance(data, bytes) or len(data) != length or digest(data) != sha:
                            raise UpdateError("Chunk length or SHA256 mismatch")
                        downloaded += len(data)
                    h.update(data)
                    f.write(data)
                f.flush()
                os.fsync(f.fileno())
            if target.stat().st_size != item["size"] or h.hexdigest() != item["sha256"]:
                raise UpdateError("Final file SHA256 mismatch")
        if not verified_folder(stage, manifest):
            raise UpdateError("Complete staged version did not verify")
        # Do not overwrite the old version or a concurrently created target.
        if final.exists():
            raise UpdateError("Version target appeared concurrently")
        stage.rename(final)
        save_authenticated_metadata(root,new,raw,sig)
        atomic_pointer(root, {"active": new, "previous": old})
        return {"version": new, "downloaded": downloaded, "reused": reused, "changes": manifest["changes"]}
    finally:
        if stage.exists() and safe_entry(stage):
            shutil.rmtree(stage)

def rollback(root: pathlib.Path, pinned_key: bytes) -> None:
    require_plain(root)
    current = read_pointer(root)
    previous = current["previous"]
    if previous is None:
        raise UpdateError("No previous version")
    versions = root / "versions"
    require_plain(versions)
    folder = versions / previous
    require_plain(folder)
    manifest = authenticated_installed_manifest(root,previous,pinned_key)
    if not verified_folder(folder,manifest):
        raise UpdateError("Previous install not verified")
    atomic_pointer(root, {"active": previous, "previous": current["active"]})

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Build chunked Windows release manifest")
    parser.add_argument("--game-dir", type=pathlib.Path, required=True)
    parser.add_argument("--out", type=pathlib.Path, required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--notes", type=pathlib.Path, required=True)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--sign-key", type=pathlib.Path)
    mode.add_argument("--unsigned-preview", action="store_true")
    args = parser.parse_args()
    notes = json.loads(args.notes.read_text(encoding="utf-8"))
    if notes.get("version") != args.version:
        raise UpdateError("Notes do not match target version")
    result = build_manifest(args.game_dir, args.out, args.version, notes["changes"], args.sign_key.read_bytes() if args.sign_key else None)
    print("WINDOWS UPDATE MANIFEST",result["version"],"files",len(result["files"]),"signed",bool(args.sign_key))
