#!/usr/bin/env python3
"""Android-only cold set resource reblock; exact 4.2.2 public input bytes.
Native Godot 4.6.3 RSCC offsets/content unchanged. Requires actual native
ArrayMesh and authored scene checks before any signed candidate."""
import argparse,hashlib,json,pathlib,struct,zipfile
import zstandard as zs
BLOCK=262144
CANDIDATE_BLOCKS=(65536,131072,BLOCK)
# Verified SHA256 of immutable 4.2.2 Lite stored APK resources, run 52724973705.
EXPECTED={
'attic':'1fca5206e06bc1871f97c800d74090813a298c1e5417b5a62185d4e107c537bd',
'castle':'0b98afbabff27949e9e572da1f548b8044434315ba052f237677c309d2d9030c',
'crypt':'06e324700868dc26446a38e38ebefa700e5087c57b2910d12ec62bc1dd559c60',
'house':'a871bffea6c47e1692917a897e8c7b8f10cf4e031042a9779ad32891c16ee6cd',
'inn':'008de3213dbc96864ba9beb4f656baa56e6e5c06943aef92dc36c5387d328d37',
'mill':'5667ad47c613cbaa6d448159f4ab205a3b3796a8d23a9cb5e69e1637d3c2a0e4',
'under':'b653b48511b1ee157bfcc00f7f9515eebb7f3c6860af5aaf4bad8b527fab34d5'}
def sha(data):return hashlib.sha256(data).hexdigest()
def decode(a):
    if len(a)<24 or a[:4]!=b'RSCC' or a[-4:]!=b'RSCC':raise ValueError('not native RSCC')
    mode,block,total=struct.unpack_from('<III',a,4)
    if mode!=2 or block not in (4096,*CANDIDATE_BLOCKS) or not 0<total<=40000000:raise ValueError('unsupported block/size')
    count=total//block+1;off=16+4*count
    if off+4>len(a):raise ValueError('truncated index')
    sizes=struct.unpack_from('<'+'I'*count,a,16)
    if off+sum(sizes)+4!=len(a):raise ValueError('wrong index length')
    out=bytearray();dec=zs.ZstdDecompressor()
    for n in sizes:
        expected=min(block,total-len(out))
        if n<=0 or n>block*2+4096:raise ValueError('compressed block bounds')
        frame=a[off:off+n]
        # Zstd-written native resources have declared frame size.
        if zs.get_frame_parameters(frame).content_size!=expected:raise ValueError('frame content length differs from index')
        part=dec.decompress(frame,max_output_size=max(expected,1))
        if len(part)!=expected:raise ValueError('decoded block length mismatch')
        out.extend(part);off+=n
    if len(out)!=total:raise ValueError('wrong decoded total')
    return bytes(out),block
def reblock(raw,block=BLOCK):
    enc=zs.ZstdCompressor(level=9,write_content_size=True)
    chunks=[enc.compress(raw[i*block:(i+1)*block]) for i in range(len(raw)//block+1)]
    return b'RSCC'+struct.pack('<III',2,block,len(raw))+struct.pack('<'+'I'*len(chunks),*(len(x) for x in chunks))+b''.join(chunks)+b'RSCC'
def stage(project,proof):
    rows={};total=0
    # Validate all originals and generate exact candidates before writing any.
    candidates={}
    for name,s in EXPECTED.items():
        p=project/'set'/(name+'.res')
        if not p.is_file():raise ValueError('missing resource '+name)
        data=p.read_bytes()
        if sha(data)!=s:raise ValueError('original resource does not match official 4.2.2 APK '+name)
        raw,block=decode(data)
        if block!=4096:raise ValueError('unexpected original block size')
        options={block_:reblock(raw,block_) for block_ in CANDIDATE_BLOCKS}
        # Prefer smallest granularity giving >=95% of the 256 KiB saving.
        best256=len(data)-len(options[BLOCK])
        chosen=next(b for b in CANDIDATE_BLOCKS if len(data)-len(options[b])>=best256*.95)
        candidate=options[chosen];decoded,b=decode(candidate)
        if decoded!=raw or b!=chosen or len(candidate)>=len(data):raise ValueError('reblock not exact or smaller '+name)
        total+=len(data)-len(candidate);candidates[p]=candidate
        rows[name]={'path':'assets/set/'+name+'.res','source_sha256':s,'before_bytes':len(data),
                    'after_bytes':len(candidate),'after_sha256':sha(candidate),
                    'decoded_sha256':sha(raw),'decoded_bytes':len(raw),'old_block':block,'new_block':chosen,'option_bytes':{str(n):len(v) for n,v in options.items()}}
    if total<10_000_000:raise ValueError('less than measured useful savings')
    for p,data in candidates.items():
        # Only write this disposable Android checkout, never source repository.
        tmp=p.with_suffix('.stage')
        if tmp.exists():raise ValueError('pre-existing temp')
        tmp.write_bytes(data);tmp.replace(p)
    proof.write_text(json.dumps({'format':1,'source_commit':'9c55cf88ddf8ee31b7430954cc223ad51b8cde7a','entries':rows,'saving_bytes':total},indent=2)+'\n')
    print('LITE_SET_REBLOCK_CHECKS=7 SAVED_BYTES='+str(total))
def verify(apk,proof):
    report=json.loads(proof.read_text());rows=report['entries']
    if set(rows)!=set(EXPECTED):raise ValueError('wrong allowlist')
    total=0
    with zipfile.ZipFile(apk) as z:
        if len(z.namelist())!=len(set(z.namelist())):raise ValueError('duplicate archive entries')
        for name,r in rows.items():
            data=z.read(r['path']);info=z.getinfo(r['path'])
            if r['source_sha256']!=EXPECTED[name] or info.compress_type!=zipfile.ZIP_STORED or sha(data)!=r['after_sha256'] or len(data)!=r['after_bytes']:raise ValueError('signed resource mismatch')
            raw,b=decode(data)
            if b!=r['new_block'] or b not in CANDIDATE_BLOCKS or len(raw)!=r['decoded_bytes'] or sha(raw)!=r['decoded_sha256']:raise ValueError('signed native content mismatch')
            total+=r['before_bytes']-len(data)
    if total!=report['saving_bytes'] or total<10_000_000:raise ValueError('signed saving mismatch')
    print('LITE_SIGNED_SET_REBLOCK_CHECKS=7 SAVED_BYTES='+str(total))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--project',type=pathlib.Path);p.add_argument('--apk',type=pathlib.Path);p.add_argument('--proof',type=pathlib.Path,required=True)
    a=p.parse_args()
    if (a.project is None)==(a.apk is None):p.error('choose exactly one project or apk')
    if a.project:stage(a.project,a.proof)
    else:verify(a.apk,a.proof)
