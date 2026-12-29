import ctypes as c, hashlib as h, zipfile, pathlib, json,time,sys
from collections import defaultdict
if len(sys.argv)!=4: raise SystemExit('usage: measure_cdc.py OLD_ZIP NEW_EXPORT_DIR OUTPUT_DIR')
zip_path,path,d=map(pathlib.Path,sys.argv[1:]); d.mkdir(parents=True,exist_ok=True)
lib=c.CDLL(str(d/'cdc.so')); lib.init();lib.cut.argtypes=[c.c_char_p,c.c_size_t,c.c_size_t,c.c_size_t,c.c_uint64];lib.cut.restype=c.c_size_t
M=1024**2
# mean ~8MiB: min 4MiB + expected 4MiB to hit, hard max16MiB.
MIN=4*M;MAX=16*M;MASK=4*M-1
names=['MaSoeurLaLune.exe','MaSoeurLaLune.pck']
def chunks(f):
    off=0; buf=b''; full=h.sha256(); out=[]
    while True:
        if len(buf)<MAX:
            extra=f.read(MAX-len(buf));buf+=extra
        if not buf:break
        n=lib.cut(buf,len(buf),MIN,MAX,MASK); data=buf[:n]; digest=h.sha256(data).hexdigest();full.update(data);out.append((off,n,digest));off+=n;buf=buf[n:]
    return out,full.hexdigest(),off
def scan():
    ans={}; old_pool=defaultdict(list)
    with zipfile.ZipFile(zip_path) as z:
        for name in names:
            with z.open('MaSoeurLaLune/'+name) as f:
                old,old_sha,os=chunks(f)
            for offset,size,digest in old:old_pool[(size,digest)].append((name,offset))
            ans[name]={'old':old,'old_sha':old_sha,'old_bytes':os};print('old',name,len(old),old_sha,flush=True)
    for name in names+['MaSoeurLaLune.console.exe']:
        with (path/name).open('rb') as f:new,new_sha,ns=chunks(f)
        row=ans.setdefault(name,{})
        row.update(new=new,new_sha=new_sha,new_bytes=ns)
        reusable=sum(size for offset,size,digest in new if (size,digest) in old_pool)
        reusable_forward=0; pointer=0
        for offset,size,digest in new:
            opts=[o for n,o in old_pool.get((size,digest),[]) if n==name and o>=pointer]
            if opts: pointer=min(opts)+size; reusable_forward+=size
        row.update(reusable=reusable,missing=ns-reusable,reusable_forward=reusable_forward)
        print('new',name,len(new),new_sha,ns,reusable,ns-reusable,reusable_forward,flush=True)
    (d/'measure.json').write_text(json.dumps(ans))
    return ans,old_pool
if __name__=='__main__':
    ans,pool=scan()
    total=sum(v['new_bytes'] for v in ans.values()); reused=sum(v['reusable'] for v in ans.values()); print('TOTAL',total,reused,total-reused,reused/total, 'assets',sum(len(v['new']) for v in ans.values()),flush=True)
    # Forward-only old zip verification. Each selected old chunk is read and
    # byte-for-byte compared with its corresponding target chunk; every missing
    # range uses actual new bytes; stream hash reconstructs target without writes.
    with zipfile.ZipFile(zip_path) as z:
        for name,row in ans.items():
            old=z.open('MaSoeurLaLune/'+name) if name in names else None
            out=h.sha256(); oldpos=0; reused=0
            with (path/name).open('rb') as f:
                for offset,size,digest in row['new']:
                    target=f.read(size); assert h.sha256(target).hexdigest()==digest
                    options=[p for nm,p in pool.get((size,digest),[]) if nm==name and p>=oldpos]
                    if old and options:
                        p=min(options); old.seek(p); actual=old.read(size);oldpos=p+size
                        assert actual==target; out.update(actual); reused+=size
                    else:out.update(target)
            if old:old.close()
            assert out.hexdigest()==row['new_sha']; assert reused==row['reusable_forward']
            print('EXACT_STREAM_RECONSTRUCTION',name,row['new_sha'],'reused_forward',reused,flush=True)
