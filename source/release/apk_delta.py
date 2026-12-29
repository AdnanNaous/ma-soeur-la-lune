#!/usr/bin/env python3
"""Build/apply a bounded byte-for-byte APK delta. No APK signing or installation.
Only raw identical ZIP-entry payloads are reused; all headers, changes, signing
blocks and central directories come from the verified target. Exact SHA256 gate.
"""
import argparse, hashlib, json, os, pathlib, struct, tempfile, zipfile
MAGIC=b"MSLLD1\0\0"
HEADER=struct.Struct("<8sQQ32s32sI")
COPY=struct.Struct("<BQQ")
DATA=struct.Struct("<BQ")
LIMIT=2_147_483_647
CHUNK=1<<20
MAX_OPS=200000
MAX_ENTRIES=50000

def digest(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(CHUNK),b""):h.update(b)
    return h.digest()

def copy_range(src,dst,offset,count,h=None):
    src.seek(offset)
    while count:
        b=src.read(min(CHUNK,count))
        if not b:raise ValueError("unexpected EOF")
        dst.write(b)
        if h:h.update(b)
        count-=len(b)

def raw_hash(f,offset,count):
    h=hashlib.sha256()
    f.seek(offset)
    while count:
        b=f.read(min(CHUNK,count))
        if not b:raise ValueError("truncated ZIP entry")
        h.update(b);count-=len(b)
    return h.digest()

def spans(path):
    result={}
    with zipfile.ZipFile(path) as z,path.open("rb") as f:
        infos=z.infolist()
        if len(infos)>MAX_ENTRIES:raise ValueError("too many entries")
        for i in infos:
            if i.filename in result:raise ValueError("duplicate ZIP entry")
            if i.is_dir() or not i.compress_size:continue
            f.seek(i.header_offset);h=f.read(30)
            if len(h)!=30 or h[:4]!=b"PK\x03\x04":raise ValueError("invalid local ZIP header")
            size_name,size_extra=struct.unpack_from("<HH",h,26)
            off=i.header_offset+30+size_name+size_extra
            if off+i.compress_size>path.stat().st_size:raise ValueError("invalid raw ZIP range")
            result[i.filename]=(off,i.compress_size,i.compress_type,i.CRC)
    return result

def operations(base,target):
    old,new=spans(base),spans(target)
    ops=[];cursor=0
    with base.open("rb") as a,target.open("rb") as b:
        for name,(off,size,codec,crc) in sorted(new.items(),key=lambda x:x[1][0]):
            if off<cursor:raise ValueError("overlapping ZIP payloads")
            if off>cursor:ops.append((1,cursor,off-cursor))
            previous=old.get(name)
            if previous and previous[1:]==(size,codec,crc) and raw_hash(a,previous[0],size)==raw_hash(b,off,size):
                ops.append((0,previous[0],size))
            else:ops.append((1,off,size))
            cursor=off+size
        if cursor<target.stat().st_size:ops.append((1,cursor,target.stat().st_size-cursor))
    # Merge adjacent operations where source ranges are contiguous.
    merged=[]
    for op,off,n in ops:
        if merged and merged[-1][0]==op and merged[-1][1]+merged[-1][2]==off:
            p=merged.pop();merged.append((op,p[1],p[2]+n))
        else:merged.append((op,off,n))
    return merged

def require_sizes(base,target):
    b,n=base.stat().st_size,target.stat().st_size
    if not 0<b<=LIMIT or not 0<n<=LIMIT:raise ValueError("APK size bound exceeded")
    return b,n

def build(base,target,patch):
    b,n=require_sizes(base,target)
    ops=operations(base,target)
    if not 0<len(ops)<=MAX_OPS:raise ValueError("operation count bound exceeded")
    bd,nd=digest(base),digest(target)
    tmp=patch.with_name(patch.name+".partial")
    if patch.exists() or tmp.exists():raise FileExistsError(patch)
    try:
        with tmp.open("xb") as out,target.open("rb") as f:
            out.write(HEADER.pack(MAGIC,b,n,bd,nd,len(ops)))
            for op,off,count in ops:
                if op==0:out.write(COPY.pack(0,off,count))
                else:
                    out.write(DATA.pack(1,count));copy_range(f,out,off,count)
        if tmp.stat().st_size>=n:
            raise ValueError("delta not smaller than full APK")
        tmp.rename(patch)
    finally:
        tmp.unlink(missing_ok=True)
    return {"format":1,"base_bytes":b,"target_bytes":n,"base_sha256":bd.hex(),"target_sha256":nd.hex(),"patch_bytes":patch.stat().st_size,"patch_sha256":digest(patch).hex()}

def exact(f,n):
    b=f.read(n)
    if len(b)!=n:raise ValueError("delta truncated")
    return b

def apply(base,patch,target,expected_patch,expected_target):
    if target.exists() or target.with_name(target.name+".partial").exists():
        raise FileExistsError(target)
    if not 0<patch.stat().st_size<=LIMIT or digest(patch).hex()!=expected_patch:
        raise ValueError("patch SHA mismatch")
    tmp=target.with_name(target.name+".partial")
    try:
        with base.open("rb") as bf,patch.open("rb") as pf:
            magic,b,n,bd,nd,ops=HEADER.unpack(exact(pf,HEADER.size))
            if magic!=MAGIC or not 0<b<=LIMIT or not 0<n<=LIMIT or not 0<ops<=MAX_OPS or b!=base.stat().st_size or digest(base)!=bd or nd.hex()!=expected_target:
                raise ValueError("wrong base or target")
            h=hashlib.sha256();written=0
            with tmp.open("xb") as out:
                for _ in range(ops):
                    op=exact(pf,1)[0]
                    if op==0:off,count=struct.unpack("<QQ",exact(pf,16))
                    elif op==1:
                        count=struct.unpack("<Q",exact(pf,8))[0];off=pf.tell()
                    else:raise ValueError("invalid operation")
                    if not 0<count<=n-written or off+count>(b if op==0 else patch.stat().st_size):raise ValueError("range overflow")
                    copy_range(bf if op==0 else pf,out,off,count,h)
                    written+=count
                if written!=n or pf.read(1) or h.digest()!=nd:raise ValueError("target SHA/length mismatch or trailing bytes")
                out.flush();os.fsync(out.fileno())
        tmp.rename(target)
    finally:tmp.unlink(missing_ok=True)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    sub=p.add_subparsers(dest="command",required=True)
    c=sub.add_parser("build");c.add_argument("base",type=pathlib.Path);c.add_argument("target",type=pathlib.Path);c.add_argument("patch",type=pathlib.Path)
    c=sub.add_parser("apply");c.add_argument("base",type=pathlib.Path);c.add_argument("patch",type=pathlib.Path);c.add_argument("target",type=pathlib.Path);c.add_argument("--patch-sha",required=True);c.add_argument("--target-sha",required=True)
    a=p.parse_args()
    if a.command=="build": print(json.dumps(build(a.base,a.target,a.patch),indent=2))
    else:apply(a.base,a.patch,a.target,a.patch_sha,a.target_sha)
