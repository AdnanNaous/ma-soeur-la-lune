"""Verify Windows x64 PE/PCK structure and create release-preview ZIP/evidence."""
import argparse
import hashlib
import json
import pathlib
import struct
import zipfile

def pe_machine(path):
    with path.open("rb") as file:
        first=file.read(64)
        if len(first)<64 or first[:2]!=b"MZ":
            raise ValueError(f"Not a Windows executable: {path.name}")
        offset=struct.unpack_from("<I",first,60)[0]
        if offset<64 or offset>path.stat().st_size-6 or offset>16*1024*1024:
            raise ValueError("Invalid PE offset")
        file.seek(offset)
        hdr=file.read(6)
        if hdr[:4]!=b"PE\0\0":
            raise ValueError("Missing PE signature")
        return struct.unpack_from("<H",hdr,4)[0]

def sha(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(4*1024*1024),b""): h.update(b)
    return h.hexdigest()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder",type=pathlib.Path)
    parser.add_argument("--zip",type=pathlib.Path)
    parser.add_argument("--report",type=pathlib.Path,required=True)
    args=parser.parse_args()
    required=["MaSoeurLaLune.exe","MaSoeurLaLune.pck"]
    for name in required:
        p=args.folder/name
        if not p.is_file() or p.stat().st_size<1024: raise ValueError("Missing/invalid "+name)
    for path in args.folder.iterdir():
        if path.suffix.lower() in (".exe",".dll") and pe_machine(path)!=0x8664:
            raise ValueError("Expected Windows AMD64 binary: "+path.name)
    angle = [(args.folder/n).is_file() for n in ("libEGL.dll","libGLESv2.dll")]
    if any(angle) and not all(angle):
        raise ValueError("Incomplete dynamic ANGLE pair")
    # Official 4.6.3 x64 export template contains static ANGLE, not DLLs.
    # Binary marker check distinguishes this from an ANGLE-disabled template;
    # real driver initialization remains a separate Windows device test.
    if not all(angle):
        binary=(args.folder/"MaSoeurLaLune.exe").read_bytes()
        if b"opengl3_angle" not in binary or b"EGL_PLATFORM_ANGLE_TYPE_D3D11_ANGLE" not in binary:
            raise ValueError("ANGLE compatibility backend not present")
    with (args.folder/"MaSoeurLaLune.pck").open("rb") as f:
        if f.read(4)!=b"GDPC": raise ValueError("Invalid split PCK")
    report={"platform":"Windows x64 Compatibility","files":{}}
    for file in sorted(args.folder.iterdir()):
        if file.is_file(): report["files"][file.name]={"bytes":file.stat().st_size,"sha256":sha(file)}
    if args.zip:
        with zipfile.ZipFile(args.zip,"x",compression=zipfile.ZIP_DEFLATED,compresslevel=3) as pack:
            for file in sorted(args.folder.iterdir()):
                if file.is_file():
                    pack.write(file,"MaSoeurLaLune/"+file.name)
        with zipfile.ZipFile(args.zip) as pack:
            if pack.testzip() is not None: raise ValueError("ZIP integrity failed")
        report["zip"]={"bytes":args.zip.stat().st_size,"sha256":sha(args.zip)}
        if args.zip.stat().st_size>=2147483648: raise ValueError("Preview archive exceeds future GitHub asset limit")
    args.report.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(json.dumps(report.get("zip",report["files"]),indent=2))
if __name__=="__main__":
    main()
