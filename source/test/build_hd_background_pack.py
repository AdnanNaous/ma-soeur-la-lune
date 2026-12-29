#!/usr/bin/env python3
"""Build a deterministic, pinned image-only optional pack from original game art.

Does not contact a network, auto-download, publish, extract or read other art.
"""
import argparse
import hashlib
import pathlib
import re
import struct
import zipfile

PIN_SOURCE = pathlib.Path(__file__).resolve().parents[2] / "project/scripts/HDBackgroundPack.gd"

def get_pins():
    # The embedded runtime manifest is the single source of truth.
    source = PIN_SOURCE.read_text(encoding="utf-8")
    expected_size = int(re.search(r"const PACK_BYTES := (\d+)", source)[1])
    expected_hash = re.search(r'const PACK_SHA256 := "([0-9a-f]{64})"', source)[1]
    expected_filename = re.search(r'const FILE_NAME := "([\w.-]+)"', source)[1]
    pictures = {
        match[0]: (int(match[1]), int(match[2]), match[3], int(match[4]), int(match[5]))
        for match in re.findall(r'"(mount|conif_a|conif_b|roofs)":\[(\d+),(\d+),"([0-9a-f]{64})",(\d+),(\d+)\]', source)
    }
    if list(pictures) != ["mount", "conif_a", "conif_b", "roofs"]:
        raise ValueError("Pin whitelist/order drifted")
    return expected_filename, expected_size, expected_hash, pictures

def sha(data):
    return hashlib.sha256(data).hexdigest()

def build(tex_dir, out_dir):
    filename, size, digest, pictures = get_pins()
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / filename
    temp = out.with_suffix(".tmp")
    if temp.exists():
        raise FileExistsError(f"Refusing to overwrite {temp}")
    try:
        # Exclusive creation; no input archive extraction.
        with zipfile.ZipFile(temp, "x", compression=zipfile.ZIP_STORED, allowZip64=False) as pack:
            for name, (offset, length, image_sha, width, height) in pictures.items():
                path = tex_dir / f"{name}.png"
                if path.stat().st_size != length:
                    raise ValueError(f"{name}: length mismatch")
                data = path.read_bytes()
                if sha(data) != image_sha or data[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR":
                    raise ValueError(f"{name}: checksum or type mismatch")
                if struct.unpack(">II", data[16:24]) != (width, height) or data[24:29] != b"\x08\x06\x00\x00\x00":
                    raise ValueError(f"{name}: PNG header mismatch")
                info = zipfile.ZipInfo(name+".png", date_time=(1980,1,1,0,0,0))
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                info.compress_type = zipfile.ZIP_STORED
                pack.writestr(info,data)
                if info.header_offset+30+len(info.filename.encode("ascii")) != offset:
                    raise ValueError(f"{name}: payload offset mismatch")
        if temp.stat().st_size != size or sha(temp.read_bytes()) != digest:
            raise ValueError("Pack archive pin mismatch; do not publish")
        if out.exists():
            if out.stat().st_size != size or sha(out.read_bytes()) != digest:
                raise ValueError(f"Refusing to replace different archive {out}")
        else:
            temp.rename(out)
        print(f"{out}: {size} bytes, SHA256 {digest}")
        return out
    finally:
        if temp.exists():
            temp.unlink()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tex-dir", type=pathlib.Path, required=True)
    parser.add_argument("--out-dir", type=pathlib.Path, required=True)
    args = parser.parse_args()
    build(args.tex_dir, args.out_dir)
