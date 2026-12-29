import hashlib,zipfile,struct,pathlib,json,zlib,bisect,os,sys,time,resource
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
if len(sys.argv)!=4: raise SystemExit('usage: measure_pck.py OLD_ZIP NEW_EXPORT_DIR OUTPUT_DIR')
Z,export,D=map(pathlib.Path,sys.argv[1:]); P=export/'MaSoeurLaLune.pck'; N='MaSoeurLaLune/MaSoeurLaLune.pck'; C=1024**2
D.mkdir(parents=True,exist_ok=True)
def read(f,n):
 b=f.read(n); assert len(b)==n; return b
def u32(f):return struct.unpack('<I',read(f,4))[0]
def u64(f):return struct.unpack('<Q',read(f,8))[0]
def index(f,total):
 assert read(f,4)==b'GDPC'; assert u32(f)==3; major,minor,patch,flags=struct.unpack('<4I',read(f,16)); assert (major,minor,patch)==(4,6,3);assert flags==2
 base=u64(f); di=u64(f);assert 40<=base<di<total; f.seek(di); count=u32(f);assert 0<count<=100000; d={}
 for _ in range(count):
  n=u32(f);assert 0<n<8192; s=read(f,n).rstrip(b'\0').decode('utf8'); o=u64(f)+base; size=u64(f); md5=read(f,16); flags=u32(f);assert flags==0 and s not in d and base<=o<=di and 0<=size<=di-o; d[s]=(o,size,md5)
 return d
class RandomDeflate:
 def __init__(self,archive,info):
  assert info.compress_type==zipfile.ZIP_DEFLATED and not info.flag_bits&1
  self.fd=os.open(archive,os.O_RDONLY); h=os.pread(self.fd,30,info.header_offset); assert h[:4]==b'PK\x03\x04'; n,e=struct.unpack_from('<HH',h,26); self.start=info.header_offset+30+n+e; self.length=info.compress_size
  decoder=zlib.decompressobj(-15); ip=op=0; crc=0; self.points=[(0,0,decoder.copy())];self.offsets=[0]
  while ip<self.length:
   blob=os.pread(self.fd,min(2*C,self.length-ip),self.start+ip);assert blob;ip+=len(blob)
   for output in self.decode(decoder,blob):op+=len(output);crc=zlib.crc32(output,crc)
   if not decoder.eof and op>self.offsets[-1]: self.points.append((op,ip,decoder.copy()));self.offsets.append(op)
  assert decoder.eof and op==info.file_size and crc==info.CRC;self.total=op;print('Deflate checkpoint index',len(self.points),'uncompressed bytes',op,'CRC verified',flush=True)
 @staticmethod
 def decode(z,data):
  while True:
   b=z.decompress(data,C)
   if b:yield b
   data=z.unconsumed_tail
   if not data and len(b)<C:break
 def get(self,start,n):
  assert 0<=start<=self.total and 0<n<=self.total-start
  idx=bisect.bisect_right(self.offsets,start)-1;op,ip,z=self.points[idx];z=z.copy(); end=start+n
  while ip<self.length and op<end:
   data=os.pread(self.fd,min(C,self.length-ip),self.start+ip);assert data;ip+=len(data)
   for output in self.decode(z,data):
    hi=op+len(output);a=max(start,op)-op;b=min(end,hi)-op
    if b>a:yield output[a:b]
    op=hi
    if op>=end:return
  assert op>=end
 def close(self):os.close(self.fd)
with zipfile.ZipFile(Z) as z,z.open(N) as f:
 info=z.getinfo(N);old=index(f,info.file_size)
with P.open('rb') as f:new=index(f,P.stat().st_size)
candidates=sorted((n[0],n[1],o[0]) for s,n in new.items() if (o:=old.get(s)) and o[1:]==n[1:] and n[1]>0)
random=RandomDeflate(Z,info); target=hashlib.sha256();literal_sha=hashlib.sha256();literal_bytes=0;buf=bytearray();assets=[];ops=[];pos=0;reuse=0;out_hash=hashlib.sha256()
def data(g,count):
 global literal_bytes
 if not count:return
 ops.append({'data_offset':literal_bytes,'size':count});literal_bytes+=count
 while count:
  n=min(C,count);a=read(g,n);target.update(a);out_hash.update(a);literal_sha.update(a);buf.extend(a);count-=n
  while len(buf)>=8*C:
   b=bytes(buf[:8*C]);del buf[:8*C];assets.append({'sha256':hashlib.sha256(b).hexdigest(),'size':len(b)})
with P.open('rb') as g:
 for i,(newpos,size,oldpos) in enumerate(candidates):
  assert newpos>=pos;data(g,newpos-pos);re=hashlib.sha256();n=0
  for a in random.get(oldpos,size):
   b=read(g,len(a));assert a==b;target.update(b);out_hash.update(a);re.update(a);n+=len(a)
  assert n==size;ops.append({'copy_offset':oldpos,'size':size,'sha256':re.hexdigest()});reuse+=size;pos=newpos+size
  if i%200==0:print('verified random-copy operations',i+1,'reused bytes',reuse,flush=True)
 data(g,P.stat().st_size-pos)
if buf:assets.append({'sha256':hashlib.sha256(buf).hexdigest(),'size':len(buf)})
random.close();assert target.digest()==out_hash.digest();assert reuse+literal_bytes==P.stat().st_size
oldsha=json.loads((D/'measure.json').read_text())['MaSoeurLaLune.pck']['old_sha']
recipe={'schema':'msll-pck-delta-experiment-v1','base_sha256':oldsha,'base_bytes':info.file_size,'target_sha256':out_hash.hexdigest(),'target_bytes':P.stat().st_size,'literal_sha256':literal_sha.hexdigest(),'literal_bytes':literal_bytes,'assets':assets,'ops':ops}
raw=json.dumps(recipe,sort_keys=True,separators=(',',':')).encode();key=Ed25519PrivateKey.generate();sig=key.sign(raw);key.public_key().verify(sig,raw);assert len(raw)<2*C and len(assets)<980
(D/'random-recipe.json').write_bytes(raw)
print('EXACT_RANDOM_PCK_RECONSTRUCTION',out_hash.hexdigest(),'REUSE',reuse,'MISSING',literal_bytes,'ASSETS',len(assets),'SIGNED_MANIFEST_BYTES',len(raw)+len(sig),'OPS',len(ops),'MAX_RSS_KIB',resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,flush=True)
