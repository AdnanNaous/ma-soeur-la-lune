"""Release gate: the bundled, offline change summary must match the packaged version."""
import json
import pathlib
import re
import sys


def valid(notes, version):
    if not re.fullmatch(r"(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})", version):
        return False
    if not isinstance(notes, dict) or notes.get("version") != version:
        return False
    changes = notes.get("changes")
    return isinstance(changes, list) and 0 < len(changes) <= 8 and all(
        isinstance(line, str) and line.strip() and len(line) <= 180
        and "\n" not in line and "\r" not in line
        and not line.lower().startswith("candidate only:")
        for line in changes
    )


if __name__ == "__main__":
    data = pathlib.Path("project/data/patch_notes.json")
    version = pathlib.Path("BUILD").read_text().strip()
    if data.stat().st_size > 16384 or not valid(json.loads(data.read_text()), version):
        sys.exit("Release blocked: write real patch notes for the exact BUILD version.")
    print(f"Patch notes verified for {version}")
