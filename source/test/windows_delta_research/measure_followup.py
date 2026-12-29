import hashlib,zlib,json,pathlib,struct,resource,sys
if len(sys.argv)!=4: raise SystemExit('usage: measure_followup.py OLD_ZIP NEW_EXPORT_DIR OUTPUT_DIR')
old_zip,root,D=map(pathlib.Path,sys.argv[1:]);P=root/'MaSoeurLaLune.pck';M=1024**2
recipe=json.loads((D/'random-recipe.json').read_text()); scan=json.loads((D/'measure.json').read_text())
# Independently compress every previously verified literal asset, measure exact transfer sizes.
# Bounded 8MiB raw buffer, no archive or large writes; include raw fallback if compression larger.
def transfer(path,spans):
 buf=bytearray();raw=compressed=0;assets=0
 def flush():
  nonlocal raw,compressed,assets
  if not buf:return
  n=len(buf);q=len(zlib.compress(buf,6));raw+=n;compressed+=min(n,q);assets+=1;buf.clear()
 with path.open('rb') as f:
  for off,size in spans:
   f.seek(off)
   while size:
    n=min(size,8*M-len(buf));b=f.read(n);assert len(b)==n;buf.extend(b);size-=n
    if len(buf)==8*M:flush()
 flush();return raw,compressed,assets
pos=0;spans=[]
for op in recipe['ops']:
 if 'data_offset'in op:spans.append((pos,op['size']))
 pos+=op['size']
assert pos==recipe['target_bytes'];p=transfer(P,spans);assert p[0]==recipe['literal_bytes'];print('PCK compressed literal',p,flush=True)
oldkeys={(n,sha)for row in scan.values() for _,n,sha in row.get('old',[])}
exe=root/'MaSoeurLaLune.exe';esp=[(o,n) for o,n,sha in scan[exe.name]['new'] if (n,sha) not in oldkeys]
e=transfer(exe,esp);console=root/'MaSoeurLaLune.console.exe';c=transfer(console,[(0,console.stat().st_size)])
print('EXE compressed literal',e,'console',c,'total compressed+manifest',p[1]+e[1]+c[1]+len((D/'random-recipe.json').read_bytes())+64,'assets',p[2]+e[2]+c[2],flush=True)
# Synthetic shifted-layout one-script mutation using *actual current PCK* as base.
# No game code is executed or changed on disk. Add 16 bytes to payload and move
# all later file offsets and the directory; new digest and directory computed.
with P.open('rb') as f:
 header=f.read(112);base,di=struct.unpack_from('<QQ',header,24);assert base==112;f.seek(di);directory=bytearray(f.read());count=struct.unpack_from('<I',directory)[0];at=4;items=[]
 for i in range(count):
  n=struct.unpack_from('<I',directory,at)[0];s=directory[at+4:at+4+n].rstrip(b'\0').decode();k=at+4+n;o,size,md5,flags=struct.unpack_from('<QQ16sI',directory,k);items.append((s,o+base,size,k));at=k+36
 s,resource_off,size,k=next(x for x in items if x[0]=='scripts/GoalGuide.gdc');assert size==1719
 f.seek(resource_off);old_data=f.read(size);assert len(old_data)==size
 new_data=old_data+b'\x91SYNTHETIC-PATCH';assert len(new_data)==size+16
 struct.pack_into('<Q',directory,k+8,len(new_data));directory[k+16:k+32]=hashlib.md5(new_data).digest()
 for name,off,n,k in items:
  if off>resource_off:struct.pack_into('<Q',directory,k,off-base+16)
 newhead=bytearray(header);struct.pack_into('<Q',newhead,32,di+16)
 # Signed target is exact sequence from base ranges and literals. Hash entire stream.
 ops=[('literal',bytes(newhead)),('copy',(112,resource_off-112)),('literal',new_data),('copy',(resource_off+size,di-(resource_off+size))),('literal',bytes(directory))]
 target=hashlib.sha256();oldwhole=hashlib.sha256();length=0;missing=0;compressed=0;fixed_reuse=0;old_digests={};snap=[];buf=bytearray()
 # Actual old fixed-chunk hashes.
 f.seek(0)
 while b:=f.read(8*M):oldwhole.update(b);old_digests[(len(b),hashlib.sha256(b).digest())]=True
 def consume(b):
  global length,fixed_reuse
  target.update(b);length+=len(b);buf.extend(b)
  while len(buf)>=8*M:
   x=bytes(buf[:8*M]);del buf[:8*M]
   if (len(x),hashlib.sha256(x).digest())in old_digests:fixed_reuse+=len(x)
 for typ,val in ops:
  if typ=='literal':missing+=len(val);compressed+=min(len(val),len(zlib.compress(val,6)));consume(val)
  else:
   off,n=val;f.seek(off)
   while n:
    b=f.read(min(n,M));assert b;n-=len(b);consume(b)
 if buf and (len(buf),hashlib.sha256(buf).digest())in old_digests:fixed_reuse+=len(buf)
 assert length==P.stat().st_size+16
 print('SYNTHETIC_SHIFT_ONE_SCRIPT','base_sha',oldwhole.hexdigest(),'target_sha',target.hexdigest(),'target_bytes',length,'literal_raw',missing,'compressed_literals',compressed,'fixed8MiB_reuse',fixed_reuse,'fixed8MiB_missing',length-fixed_reuse,'copy_ops',2,'literal_ops',3,flush=True)
