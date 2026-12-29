#!/usr/bin/env python3
"""Classify actual APK entries without extracting the package or reading asset content."""
import argparse
import collections
import json
import pathlib
import zipfile


def group(name: str) -> str:
    normalized = name.lower()
    leaf = pathlib.PurePosixPath(normalized).name
    if normalized.startswith("lib/"):
        return "native_runtime"
    if not normalized.startswith("assets/"):
        return "android_package"
    if leaf.startswith("ch_") and (".ctex" in leaf or ".png" in leaf):
        return "character_atlases"
    if leaf.endswith(".ogv"):
        return "cinematics"
    if leaf.endswith((".ogg", ".wav", ".oggvorbisstr", ".sample")) or ".ogg-" in leaf or ".wav-" in leaf:
        return "audio"
    if leaf.endswith(".pck"):
        return "packed_game_data"
    if ".ctex" in leaf:
        return "other_textures"
    if leaf.endswith((".res", ".scn", ".glb", ".gltf")):
        return "scenes_and_models"
    return "other_game_data"


def summarize(path: pathlib.Path) -> dict:
    groups = collections.defaultdict(lambda: {"zip_bytes": 0, "unpacked_bytes": 0, "entries": 0})
    with zipfile.ZipFile(path) as apk:
        files = [info for info in apk.infolist() if not info.is_dir()]
        for info in files:
            row = groups[group(info.filename)]
            row["zip_bytes"] += info.compress_size
            row["unpacked_bytes"] += info.file_size
            row["entries"] += 1
        largest = sorted(files, key=lambda x: x.compress_size, reverse=True)[:20]
        return {
            "apk_bytes": path.stat().st_size,
            "entries": len(files),
            "groups": dict(sorted(groups.items(), key=lambda x: x[1]["zip_bytes"], reverse=True)),
            "largest_entries": [
                {"path": info.filename, "zip_bytes": info.compress_size, "unpacked_bytes": info.file_size}
                for info in largest
            ],
            "note": "ZIP entry groups, not peak runtime memory. A packed PCK cannot be subdivided by this report.",
        }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=pathlib.Path)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    args = parser.parse_args()
    result = summarize(args.apk)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(f"APK size: {result['apk_bytes']/1e6:.1f} MB")
    for name, row in result["groups"].items():
        print(f"{name}: {row['zip_bytes']/1e6:.1f} MB")
