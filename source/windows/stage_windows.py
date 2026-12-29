"""Stage Windows-only imports in a disposable checkout, never Android sources."""
import argparse
import pathlib
import re

def once(text, key, value):
    pattern=r"(?m)^"+re.escape(key)+r"=.*$"
    changed,count=re.subn(pattern,lambda _: key+"="+value,text)
    if count!=1:
        raise ValueError(f"Expected exactly one {key}, got {count}")
    return changed

def stage(project:pathlib.Path, version:str, preview=True):
    if not re.fullmatch(r"(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})",version):
        raise ValueError("Invalid semver")
    config=project/"project.godot"
    old=config.read_text(encoding="utf-8")
    s=once(old,"config/version",f'"{version}"')
    s=once(s,"textures/vram_compression/import_s3tc_bptc","true")
    s=once(s,"textures/vram_compression/import_etc2_astc","false")
    # Increase 3D texture filtering budget only in this disposable Windows export.
    # Materials which opt into anisotropic filtering get 8x instead of 4x.
    s=once(s,"textures/default_filters/anisotropic_filtering_level","3")
    if 'renderer/rendering_method="gl_compatibility"' not in s or 'gl_compatibility/fallback_to_angle=true' not in s:
        raise ValueError("Expected Compatibility and ANGLE fallback")
    preset=project/"export_presets.cfg"
    text=preset.read_text(encoding="utf-8")
    # Preserve Android preset verbatim.
    before,win=text.split("[preset.1]",1)
    if 'name="Windows"' not in win or 'binary_format/architecture="x86_64"' not in win:
        raise ValueError("Missing x64 Windows preset")
    win=once(win,"application/file_version",f'"{version}.0"')
    win=once(win,"application/product_version",f'"{version}.0"')
    win=once(win,"application/export_angle","1")
    win=once(win,"application/export_d3d12","2")
    win=once(win,"debug/export_console_wrapper","2")
    win=once(win,"custom_features",'"windows_preview"' if preview else '""')
    if "texture_format/s3tc_bptc=true" not in win or "texture_format/etc2_astc=false" not in win or "binary_format/embed_pck=false" not in win:
        raise ValueError("Expected split desktop S3TC/BPTC export")
    config.write_text(s,encoding="utf-8")
    preset.write_text(before+"[preset.1]"+win,encoding="utf-8")
    print("Windows "+("preview" if preview else "stable source-only candidate")+" staged: original textures unchanged; S3TC/BPTC, Compatibility, ANGLE DLL fallback")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project",type=pathlib.Path,required=True)
    p.add_argument("--version",required=True)
    p.add_argument("--stable",action="store_true",help="Stable candidate staging only; signing/publication are separate gates")
    a=p.parse_args()
    stage(a.project,a.version,not a.stable)
