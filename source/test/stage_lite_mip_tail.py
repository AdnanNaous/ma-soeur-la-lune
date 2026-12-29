#!/usr/bin/env python3
"""Android Lite export only. Retain exact already-approved lower mip bytes.
No source PNG, geometry, gameplay data, lights, masks, water or normal maps
outside the explicit decorative/actor allowlist are changed.
"""
import argparse, hashlib, json, pathlib, re, struct
from check_compact_imports import chain_bytes, FORMAT_BLOCKS, EIGHT_BYTE_BLOCKS
# Exact Godot BPTC (desktop software-render proof only).
FORMAT_BLOCKS[22]=4

HERE=pathlib.Path(__file__).resolve().parent
ALLOW=json.loads((HERE/'lite-mip-allowlist.json').read_text())
PROTECTED=re.compile(r"(?:water|shadow|mask|light|gobo|lamp|mirror|moon|statue|altar|bell|gate|door|chest|wheel|cistern|chapel|house|crypt|mill|spire|pool)",re.I)

def sha(s): return hashlib.sha256(s).hexdigest()
def fields(raw):
    if len(raw)<52 or raw[:4]!=b'GST2' or struct.unpack_from('<I',raw,4)[0]!=1:
        raise ValueError('bad GST2 header')
    logical=struct.unpack_from('<II',raw,8)
    mode=struct.unpack_from('<I',raw,36)[0]
    real=struct.unpack_from('<HH',raw,40)
    mips,fmt=struct.unpack_from('<II',raw,44)
    if mode!=0 or fmt not in (22,35,37) or min(logical)<=0 or min(real)<=0 or mips<1:
        raise ValueError('unsupported GPU texture')
    if len(raw)!=52+chain_bytes(real,mips,fmt):
        raise ValueError('invalid imported mip chain')
    return logical,real,mips,fmt

def trim(raw,cut):
    logical,real,mips,fmt=fields(raw)
    if cut not in (1,2) or mips<cut+2 or min(real)>>cut<64:
        return raw,0
    w,h=real;off=52;block=FORMAT_BLOCKS[fmt];size=8 if fmt in EIGHT_BYTE_BLOCKS else 16
    for _ in range(cut):
        off+=((w+block-1)//block)*((h+block-1)//block)*size
        w,h=max(4,w//2),max(4,h//2)
    out=bytearray(raw[:52])
    struct.pack_into('<HHI',out,40,w,h,mips-cut)
    out.extend(raw[off:])
    new=bytes(out)
    assert fields(new)==(logical,(w,h),mips-cut,fmt)
    assert new[52:]==raw[off:] and len(new)<len(raw)
    return new,off

def multimd5(paths):
    h=hashlib.md5()
    for p in paths:
        with p.open('rb') as f:
            while (b:=f.read(1024*1024)):
                h.update(b)
    return h.hexdigest()

def stage(project,allow=ALLOW,min_saving=250_000_000):
    rows={};before=after=0
    for base,cut in allow.items():
        if PROTECTED.search(base):
            raise ValueError('protected filename in Lite allowlist: '+base)
        src=project/'tex'/(base+'.png')
        side=src.with_suffix('.png.import')
        if not src.is_file() or not side.is_file():
            raise ValueError('missing authored asset '+base)
        source_sha=sha(src.read_bytes());side_bytes=side.read_bytes();side_sha=sha(side_bytes);t=side_bytes.decode()
        assert 'importer="texture"' in t and 'mipmaps/generate=true' in t
        paths=re.findall(r'(?m)^path\.astc="res://([^"]+)"$',t)
        if len(paths)!=1: raise ValueError('ambiguous Android ASTC cache '+base)
        rel=paths[0];p=project/rel
        if not rel.startswith('.godot/imported/'+base+'.png-') or not rel.endswith('.astc.ctex'):
            raise ValueError('unexpected cache path '+base)
        m=re.search(r'(?m)^dest_files=\[(.*)\]$',t)
        if not m: raise ValueError('missing dest files '+base)
        dest=[project/x.removeprefix('res://') for x in re.findall(r'"([^"]+)"',m[1])]
        if dest.count(p)!=1 or not all(x.is_file() and x.parent==p.parent for x in dest):
            raise ValueError('invalid cache destinations '+base)
        meta=p.with_name(p.name.removesuffix('.astc.ctex')+'.md5')
        metadata=meta.read_text()
        old_md5=multimd5(dest)
        if metadata.count('dest_md5="'+old_md5+'"')!=1 or metadata.count('source_md5="'+hashlib.md5(src.read_bytes()).hexdigest()+'"')!=1:
            raise ValueError('source/cache metadata drift '+base)
        raw=p.read_bytes();logical,real,mips,fmt=fields(raw)
        out,offset=trim(raw,cut)
        applied=cut if offset else 0
        _,new_real,new_mips,_=fields(out)
        editor=None
        if applied:
            tmp=p.with_suffix('.stage')
            if tmp.exists(): raise ValueError('unexpected temp '+base)
            tmp.write_bytes(out);tmp.replace(p)
            # If Linux also imported BPTC, stage its exact tail as well so the
            # software GL proof compares before/after using the same codec.
            for other in dest:
                if other==p or not other.name.endswith('.bptc.ctex'): continue
                eraw=other.read_bytes();el,ereal,em,ef=fields(eraw)
                if el!=logical or ef!=22: raise ValueError('unexpected editor cache '+base)
                enew,eoff=trim(eraw,applied)
                if not eoff: raise ValueError('editor tail unavailable '+base)
                etmp=other.with_suffix('.stage')
                if etmp.exists(): raise ValueError('unexpected editor temp '+base)
                etmp.write_bytes(enew);etmp.replace(other)
                _,ea,em2,_=fields(enew)
                editor={'cache':'res://'+other.relative_to(project).as_posix(),'logical':el,'real':ea,'mips':em2,'format':ef,'bytes':len(enew)}
            meta.write_text(metadata.replace('dest_md5="'+old_md5+'"','dest_md5="'+multimd5(dest)+'"'))
        assert sha(src.read_bytes())==source_sha and sha(side.read_bytes())==side_sha
        rows[base]={'cache':'res://'+rel,'cut':applied,'logical':logical,'real_before':real,'real_after':new_real,'mips_before':mips,'mips_after':new_mips,'format':fmt,'before_bytes':len(raw),'after_bytes':len(out),'before_sha256':sha(raw),'after_sha256':sha(out),'tail_sha256':sha(out[52:]),'source_sha256':source_sha,'sidecar_sha256':side_sha,'source_offset':offset,'editor':editor}
        before+=len(raw);after+=len(out)
        print('LITE_TAIL',base,'cut',applied,'saved',len(raw)-len(out))
    # Record protected cache bytes before export: verify any corresponding asset
    # in the actual APK remained byte-identical across the Lite staging.
    chosen={r['cache'].removeprefix('res://') for r in rows.values()}
    protected={}
    for p in sorted((project/'.godot/imported').glob('*.ctex')):
        rel=p.relative_to(project).as_posix()
        if rel not in chosen and p.name.endswith(('.astc.ctex','.etc2.ctex')):
            protected['assets/'+rel]=sha(p.read_bytes())
    report={'format':1,'entries':rows,'protected_ctex':protected,'before_bytes':before,'after_bytes':after,'saving_bytes':before-after}
    (project/'data/mobile_lite_tail.json').write_text(json.dumps({'format':1,'entries':{n:{'cut':r['cut'],'cache':r['cache'],'logical':r['logical'],'real':r['real_after'],'mips':r['mips_after'],'format':r['format'],'bytes':r['after_bytes'],'editor':r['editor']} for n,r in rows.items()}},indent=2)+'\n')
    if before-after<min_saving: raise ValueError('insufficient measured Lite mip saving')
    print('LITE_TAIL_CHECKS=',len(rows),'SAVED_BYTES=',before-after)
    return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--project',type=pathlib.Path,required=True);p.add_argument('--proof',type=pathlib.Path,required=True)
    a=p.parse_args();a.proof.write_text(json.dumps(stage(a.project),indent=2)+'\n')
