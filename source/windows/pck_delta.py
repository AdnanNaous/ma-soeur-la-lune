"""Standalone signed PCK resource-delta transaction. Not wired to the launcher.

Schema 3 is an optional signed recipe linked to two independently signed
schema-2 full Windows manifests. The caller must hold the existing launcher
lock, refuse direct game processes, and obtain explicit transfer consent.
No downloaded executable or resource is executed here. No in-place writes.
"""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import tempfile
import zlib
from collections import Counter
from typing import Callable

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import load_pem_public_key
import update_core as U

PCK = 'MaSoeurLaLune.pck'
SCHEMA = 3
KIND = 'msll-windows-pck-resource-delta-v1'
CHUNK = U.CHUNK
MAX_MANIFEST = U.MAX_MANIFEST
MAX_TOTAL = U.MAX_TOTAL
MAX_ASSETS = 980
MAX_OPS = 24000
MAX_DIRECTORY_ENTRIES = 12000
MAX_PATH_BYTES = 4096
RESERVE = 64 * 1024**2
RECIPE_NAME = 'MaSoeurLaLune-Windows-pck-delta.json'
SIGNATURE_NAME = 'MaSoeurLaLune-Windows-pck-delta.sig'
UpdateError = U.UpdateError


def fail(message: str):
    raise UpdateError(message)


def integer(x, minimum, maximum):
    return type(x) is int and minimum <= x <= maximum


def sha_ok(x):
    return isinstance(x, str) and U.SHA_RE.fullmatch(x) is not None


def keys(x, names):
    return isinstance(x, dict) and set(x) == set(names)


def no_dupes(pairs):
    result = {}
    for k, v in pairs:
        if k in result:
            fail('Duplicate recipe JSON key')
        result[k] = v
    return result


def validate_recipe(r: dict) -> dict:
    expected = {'schema','kind','base_version','target_version','base_manifest_sha256','target_manifest_sha256',
                'base','target','literal_bytes','literal_sha256','assets','blocks','ops'}
    if not keys(r, expected) or type(r['schema']) is not int or r['schema'] != SCHEMA or r['kind'] != KIND:
        fail('Invalid resource recipe schema')
    if U.version(r['target_version']) <= U.version(r['base_version']):
        fail('Refusing same-version or downgrade recipe')
    if not all(sha_ok(r[k]) for k in ('base_manifest_sha256','target_manifest_sha256','literal_sha256')):
        fail('Invalid recipe identity digest')
    for field in ('base','target'):
        i = r[field]
        if not keys(i, {'size','sha256'}) or not integer(i['size'],1,MAX_TOTAL) or not sha_ok(i['sha256']):
            fail('Invalid PCK identity')
    if not integer(r['literal_bytes'],0,r['target']['size']):
        fail('Invalid literal stream length')
    assets, blocks, ops = r['assets'], r['blocks'], r['ops']
    if not isinstance(assets,list) or len(assets)>MAX_ASSETS or not isinstance(blocks,list) or not isinstance(ops,list) or not 1<=len(ops)<=MAX_OPS:
        fail('Resource recipe asset/operation limit')
    if len(blocks)!=(r['literal_bytes']+CHUNK-1)//CHUNK:
        fail('Invalid literal block count')
    raw_seen, transport_seen = set(), set()
    for a in assets:
        if not keys(a,{'codec','size','sha256','raw_size','raw_sha256'}) or a['codec'] not in ('raw','zlib') or not integer(a['size'],1,CHUNK) or not integer(a['raw_size'],1,CHUNK) or not sha_ok(a['sha256']) or not sha_ok(a['raw_sha256']):
            fail('Invalid literal asset descriptor')
        if a['sha256'] in transport_seen or a['raw_sha256'] in raw_seen:
            fail('Duplicate literal asset identity')
        transport_seen.add(a['sha256']); raw_seen.add(a['raw_sha256'])
        if a['codec']=='raw' and (a['size']!=a['raw_size'] or a['sha256']!=a['raw_sha256']):
            fail('Raw literal transport identity mismatch')
        if a['codec']=='zlib' and a['size']>=a['raw_size']:
            fail('Noncanonical compressed literal')
    remain = r['literal_bytes']; seen = set(); next_id = 0
    for b in blocks:
        if not integer(b,0,len(assets)-1) or assets[b]['raw_size']!=min(remain,CHUNK):
            fail('Invalid literal block reference/size')
        if b not in seen:
            if b!=next_id: fail('Noncanonical asset first-use order')
            next_id+=1;seen.add(b)
        remain-=assets[b]['raw_size']
    if remain!=0 or len(seen)!=len(assets):
        fail('Literal coverage or orphan asset')
    target_pos = literal_pos = 0; copies=[]
    for op in ops:
        if not isinstance(op,dict) or not integer(op.get('size'),1,r['target']['size']-target_pos):
            fail('Invalid target operation size/coverage')
        n = op['size'];target_pos+=n
        if keys(op,{'copy_offset','size','sha256'}):
            if not integer(op['copy_offset'],0,r['base']['size']-n) or not sha_ok(op['sha256']):
                fail('Invalid source copy offset/digest')
            copies.append((op['copy_offset'],op['copy_offset']+n))
        elif keys(op,{'data_offset','size'}):
            if not integer(op['data_offset'],0,r['literal_bytes']-n) or op['data_offset']!=literal_pos:
                fail('Literal operation offset gap/overlap')
            literal_pos+=n
        else: fail('Unknown resource operation')
    if target_pos != r['target']['size'] or literal_pos != r['literal_bytes']:
        fail('Target or literal stream coverage mismatch')
    copies.sort()
    if any(b[0]<a[1] for a,b in zip(copies,copies[1:])):
        fail('Overlapping source copy ranges')
    if not r['literal_bytes'] and r['literal_sha256']!=U.digest(b''):
        fail('Invalid empty literal digest')
    return r


def authenticate_recipe(raw: bytes, sig: bytes, pinned_key: bytes) -> dict:
    if not isinstance(raw,bytes) or not 0<len(raw)<=MAX_MANIFEST or not isinstance(sig,bytes) or len(sig)!=64:
        fail('Missing or oversized signed resource recipe')
    try:
        key=load_pem_public_key(pinned_key)
        if not isinstance(key,Ed25519PublicKey): fail('Expected pinned Ed25519 publisher key')
        key.verify(sig,raw)
        parsed=json.loads(raw.decode('utf-8'),object_pairs_hook=no_dupes,
                          parse_constant=lambda _: fail('Non-finite JSON number'))
        if U.json_bytes(parsed)!=raw: fail('Noncanonical signed recipe JSON')
        return validate_recipe(parsed)
    except UpdateError:
        raise
    except Exception as exc:
        raise UpdateError('Resource recipe signature or JSON invalid') from exc


def identity(manifest: dict) -> dict:
    f=next((f for f in manifest['files'] if f['name']==PCK),None)
    if f is None:fail('Missing PCK in signed full manifest')
    return {'size':f['size'],'sha256':f['sha256']}


def bind_recipe(recipe:dict,base_raw:bytes,base_sig:bytes,target_raw:bytes,target_sig:bytes,pinned:bytes):
    base=U.authenticate_manifest(base_raw,base_sig,pinned)
    target=U.authenticate_manifest(target_raw,target_sig,pinned)
    if base['schema']!=2 or target['schema']!=2:
        fail('Resource recipe needs authenticated schema-2 full manifests')
    if (recipe['base_version']!=base['version'] or recipe['target_version']!=target['version'] or
        recipe['base_manifest_sha256']!=U.digest(base_raw) or recipe['target_manifest_sha256']!=U.digest(target_raw) or
        recipe['base']!=identity(base) or recipe['target']!=identity(target)):
        fail('Resource recipe does not match both signed full manifests')
    return base,target


def asset_name(a: dict) -> str:
    if not sha_ok(a.get('sha256')): fail('Invalid transport digest')
    return 'winpck-'+a['sha256']+'.bin'


def release_tag(base_version:str,target_version:str)->str:
    if U.version(target_version)<=U.version(base_version):fail('Invalid patch release tag')
    return 'ma-soeur-la-lune-windows-pck-delta-'+base_version+'-to-'+target_version


def decode_asset(data:bytes,a:dict)->bytes:
    # Validate bounds independently of the caller before allocating output.
    if (not keys(a,{'codec','size','sha256','raw_size','raw_sha256'}) or
        a['codec'] not in ('raw','zlib') or not integer(a['size'],1,CHUNK) or
        not integer(a['raw_size'],1,CHUNK) or not sha_ok(a['sha256']) or not sha_ok(a['raw_sha256'])):
        fail('Literal descriptor bounds invalid')
    if a['codec']=='raw' and (a['size']!=a['raw_size'] or a['sha256']!=a['raw_sha256']):fail('Raw literal identity mismatch')
    if a['codec']=='zlib' and a['size']>=a['raw_size']:fail('Noncanonical compressed literal')
    # Verify signed transport identity before even attempting inflate.
    if not isinstance(data,bytes) or len(data)!=a['size'] or U.digest(data)!=a['sha256']:
        fail('Literal transport length/SHA-256 mismatch')
    if a['codec']=='raw': raw=data
    elif a['codec']=='zlib':
        try:
            z=zlib.decompressobj()
            raw=z.decompress(data,a['raw_size']+1)
        except zlib.error as exc:
            raise UpdateError('Literal decompression failed') from exc
        if len(raw)!=a['raw_size'] or not z.eof or z.unconsumed_tail or z.unused_data:
            fail('Literal decompression length/trailing data mismatch')
    else:fail('Unknown literal codec')
    if len(raw)!=a['raw_size'] or U.digest(raw)!=a['raw_sha256']:
        fail('Literal raw length/SHA-256 mismatch')
    return raw


def plain_chain(path:Path):
    # Existing launcher also holds a process lock. Defend against ordinary
    # path/junction traversal; not a security boundary against a local admin
    # racing file-system handles inside the user-owned install directory.
    for component in reversed(path.absolute().parents): U.require_plain(component)
    U.require_plain(path)


def verify_file(path:Path,i:dict):
    plain_chain(path)
    if not path.is_file() or path.stat().st_size!=i['size'] or U.file_hash(path)!=i['sha256']:
        fail('PCK does not match signed size and SHA-256')


def read_exact(f,n):
    b=f.read(n)
    if len(b)!=n: fail('Truncated PCK or source range')
    return b


def pck_index(path:Path)->dict:
    """Exact Godot 4.6.3 plain PCK v3 format, bounded, no extraction."""
    plain_chain(path); size=path.stat().st_size
    if not 112<size<=MAX_TOTAL:fail('Unsupported PCK size')
    with path.open('rb') as f:
        magic,fmt,major,minor,patch,flags,base,di=struct.unpack('<4s5I2Q',read_exact(f,40))
        if (magic,fmt,major,minor,patch,flags)!=(b'GDPC',3,4,6,3,2) or not 40<=base<di<size:
            fail('Only plain standalone Godot 4.6.3 PCK v3 supported')
        f.seek(di);count=struct.unpack('<I',read_exact(f,4))[0]
        if not 0<count<=MAX_DIRECTORY_ENTRIES:fail('PCK directory count limit')
        result={}; spans=[]
        for _ in range(count):
            n=struct.unpack('<I',read_exact(f,4))[0]
            if not 0<n<=MAX_PATH_BYTES or n%4:fail('PCK path length/alignment invalid')
            b=read_exact(f,n);raw=b.rstrip(b'\0')
            if not raw or b'\0' in raw:fail('Invalid PCK resource identity')
            try: name=raw.decode('utf-8').removeprefix('res://')
            except UnicodeError as exc:raise UpdateError('Invalid PCK UTF-8 path') from exc
            if ('\\' in name or ':' in name or any(ord(c)<32 or ord(c)==127 for c in name) or any(p in ('','.','..') for p in name.split('/')) or name in result):
                fail('Unsafe or duplicate PCK resource identity')
            offset,length,md5,entry_flags=struct.unpack('<QQ16sI',read_exact(f,36));offset+=base
            if entry_flags or not base<=offset<=di or not 0<=length<=di-offset:
                fail('Unsupported PCK flags or resource range')
            result[name]=(offset,length,md5)
            if length:spans.append((offset,offset+length))
        if f.tell()!=size:fail('Trailing PCK directory bytes')
        spans.sort()
        if any(b[0]<a[1] for a,b in zip(spans,spans[1:])):fail('Overlapping PCK resource data')
    return result


def compare_range(a,b,ao,bo,n):
    a.seek(ao);b.seek(bo);h=hashlib.sha256()
    remaining=n
    while remaining:
        size=min(remaining,CHUNK);x=read_exact(a,size);y=read_exact(b,size)
        if x!=y:return None
        h.update(x);remaining-=size
    return h.hexdigest()


def clean_owned(directory:Path,allowed:set[str]):
    """Never recursively delete arbitrary paths. Unexpected files are retained."""
    if not directory.exists():return
    U.require_plain(directory)
    entries=list(directory.iterdir())
    if any(p.name not in allowed or not U.safe_entry(p) or not p.is_file() for p in entries):return
    for p in entries:p.unlink()
    directory.rmdir()


def build_recipe(base_path:Path,target_path:Path,base_raw:bytes,base_sig:bytes,target_raw:bytes,target_sig:bytes,
                 pinned:bytes,sign:Callable[[bytes],bytes],out:Path)->dict:
    """CI generator: both full manifests and PCK inputs must authenticate.
    Deterministic JSON/asset order and independent compression. No key generation.
    The caller supplies the authorized signing function and a new output path.
    """
    base=U.authenticate_manifest(base_raw,base_sig,pinned);target=U.authenticate_manifest(target_raw,target_sig,pinned)
    if base['schema']!=2 or target['schema']!=2 or U.version(target['version'])<=U.version(base['version']):
        fail('Expected two increasing signed schema-2 releases')
    bi,ti=identity(base),identity(target);verify_file(base_path,bi);verify_file(target_path,ti)
    old,new=pck_index(base_path),pck_index(target_path)
    plain_chain(out);out.mkdir(parents=False,exist_ok=False)
    assets=[];blocks=[];ops=[];seen={};allowed=set();buf=bytearray();literal_bytes=0;literal_hash=hashlib.sha256()
    def flush():
        if not buf:return
        raw=bytes(buf);buf.clear();rh=U.digest(raw)
        if rh in seen:
            index=seen[rh]
            if assets[index]['raw_size']!=len(raw):fail('Literal digest length collision')
        else:
            compressed=zlib.compress(raw,6)
            codec,data=('zlib',compressed) if len(compressed)<len(raw) else ('raw',raw)
            a={'codec':codec,'size':len(data),'sha256':U.digest(data),'raw_size':len(raw),'raw_sha256':rh}
            index=len(assets)
            if index>=MAX_ASSETS:fail('Resource recipe asset cap exceeded')
            name=asset_name(a);allowed.add(name)
            with (out/name).open('xb') as f:f.write(data)
            seen[rh]=index;assets.append(a)
        blocks.append(index)
    def literal(f,start,n):
        nonlocal literal_bytes
        if not n:return
        ops.append({'data_offset':literal_bytes,'size':n});literal_bytes+=n;f.seek(start)
        while n:
            size=min(n,CHUNK-len(buf));x=read_exact(f,size);buf.extend(x);literal_hash.update(x);n-=size
            if len(buf)==CHUNK:flush()
    try:
        pos=0
        with base_path.open('rb') as a,target_path.open('rb') as b:
            for name,(offset,n,md5) in sorted(new.items(),key=lambda pair:pair[1][0]):
                prior=old.get(name)
                if not n or prior is None or prior[1:]!=(n,md5):continue
                sha=compare_range(a,b,prior[0],offset,n)
                if sha is None:continue  # metadata equality is not trusted
                literal(b,pos,offset-pos);ops.append({'copy_offset':prior[0],'size':n,'sha256':sha});pos=offset+n
                if len(ops)>MAX_OPS:fail('Resource recipe operation cap exceeded')
            literal(b,pos,ti['size']-pos);flush()
        recipe=validate_recipe({'schema':SCHEMA,'kind':KIND,'base_version':base['version'],'target_version':target['version'],
          'base_manifest_sha256':U.digest(base_raw),'target_manifest_sha256':U.digest(target_raw),'base':bi,'target':ti,
          'literal_bytes':literal_bytes,'literal_sha256':literal_hash.hexdigest(),'assets':assets,'blocks':blocks,'ops':ops})
        raw=U.json_bytes(recipe)
        if len(raw)>MAX_MANIFEST:fail('Resource recipe JSON cap exceeded')
        if sum(x['size'] for x in assets)+len(raw)+64>=ti['size']:
            fail('Resource recipe does not improve full PCK transfer')
        sig=sign(raw);verified=authenticate_recipe(raw,sig,pinned)
        bind_recipe(verified,base_raw,base_sig,target_raw,target_sig,pinned)
        # Verify exact deterministic reconstruction before making recipe available.
        def fetch(name,length,tag):
            p=out/name;U.require_plain(p)
            if not p.is_file() or p.stat().st_size!=length:fail('Generator literal asset size mismatch')
            return p.read_bytes()
        with tempfile.TemporaryDirectory(prefix='.pck-build-verify-',dir=out.parent) as directory:
            cache=Path(directory);cache_allowed=set()
            try:
                _reconstruct(base_path,recipe,fetch,cache,cache_allowed,writer=None)
            finally:clean_owned(cache,cache_allowed)
        for name,data in ((RECIPE_NAME,raw),(SIGNATURE_NAME,sig)):
            allowed.add(name)
            with (out/name).open('xb') as f:f.write(data);f.flush();os.fsync(f.fileno())
        return recipe
    except BaseException:
        clean_owned(out,allowed);raise


def check_cancel(cancelled):
    if cancelled is not None and cancelled():fail('Resource update cancelled; current installation unchanged')


class LiteralReader:
    def __init__(self,recipe,fetch,cache,allowed,progress,cancelled):
        self.recipe=recipe;self.fetch=fetch;self.cache=cache;self.allowed=allowed
        self.progress=progress;self.cancelled=cancelled;self.position=0;self.block=-1;self.raw=b'';self.downloaded=0
        self.uses=Counter(recipe['blocks']);self.downloaded_ids=set();self.literal_hash=hashlib.sha256()
    def _load(self,b):
        idx=self.recipe['blocks'][b];a=self.recipe['assets'][idx];name=asset_name(a);p=self.cache/name
        check_cancel(self.cancelled)
        if idx in self.downloaded_ids:
            U.require_plain(p)
            if not p.is_file() or p.stat().st_size!=a['size']:fail('Verified cached literal missing')
            data=p.read_bytes()
        else:
            data=self.fetch(name,a['size'],release_tag(self.recipe['base_version'],self.recipe['target_version']))
            # Download callback must enforce requested byte limit at network boundary;
            # here verify again before caching and decompressing.
            if not isinstance(data,bytes) or len(data)!=a['size'] or U.digest(data)!=a['sha256']:
                fail('Literal transport length/SHA-256 mismatch')
            check_cancel(self.cancelled)
            self.downloaded+=len(data);self.downloaded_ids.add(idx)
            if self.uses[idx]>1:
                self.allowed.add(name);U.require_plain(p)
                with p.open('xb') as f:f.write(data);f.flush();os.fsync(f.fileno())
            if self.progress:self.progress(self.downloaded)
        self.raw=decode_asset(data,a);self.block=b;self.uses[idx]-=1
        if self.uses[idx]==0 and p.exists():U.require_plain(p);p.unlink()
    def take(self,offset,size):
        if offset!=self.position:fail('Literal read out of order')
        while size:
            check_cancel(self.cancelled)
            b,at=divmod(self.position,CHUNK)
            if b!=self.block:self._load(b)
            n=min(size,len(self.raw)-at)
            if n<=0:fail('Literal reader range exhausted')
            data=self.raw[at:at+n];self.literal_hash.update(data);self.position+=n;size-=n
            yield data
    def finish(self):
        if (self.position!=self.recipe['literal_bytes'] or self.literal_hash.hexdigest()!=self.recipe['literal_sha256'] or
            self.downloaded!=sum(a['size'] for a in self.recipe['assets'])):
            fail('Complete literal stream identity mismatch')


def _reconstruct(base_path:Path,recipe:dict,fetch,cache:Path,allowed:set[str],writer=None,progress=None,cancelled=None):
    """Internal verified reconstruction with at most bounded 8MiB blocks.
    Requires recipe authenticated and bound by caller, writer is exclusive stage
    or None (CI proof computes exact SHA without creating a huge output).
    """
    validate_recipe(recipe);plain_chain(base_path);plain_chain(cache)
    if not base_path.is_file() or base_path.stat().st_size!=recipe['base']['size']:
        fail('Resource base length mismatch')
    # Hash the same open handle that will supply all reads; no TOCTOU reopen.
    h=hashlib.sha256();n=0;reader=LiteralReader(recipe,fetch,cache,allowed,progress,cancelled)
    with base_path.open('rb') as old:
        base_hash=hashlib.sha256()
        while chunk:=old.read(CHUNK):
            check_cancel(cancelled);base_hash.update(chunk)
        if base_hash.hexdigest()!=recipe['base']['sha256']:fail('Resource base SHA-256 mismatch')
        for op in recipe['ops']:
            check_cancel(cancelled)
            if 'copy_offset' in op:
                old.seek(op['copy_offset']);remain=op['size'];copy_hash=hashlib.sha256()
                while remain:
                    check_cancel(cancelled);data=read_exact(old,min(remain,CHUNK));remain-=len(data)
                    copy_hash.update(data);h.update(data);n+=len(data)
                    if writer is not None:writer.write(data)
                if copy_hash.hexdigest()!=op['sha256']:fail('Reused resource SHA-256 mismatch')
            else:
                for data in reader.take(op['data_offset'],op['size']):
                    h.update(data);n+=len(data)
                    if writer is not None:writer.write(data)
    reader.finish()
    if n!=recipe['target']['size'] or h.hexdigest()!=recipe['target']['sha256']:
        fail('Reconstructed PCK target length/SHA-256 mismatch')
    return reader.downloaded


def bounded_read(path:Path,maximum:int,exact:int|None=None)->bytes:
    plain_chain(path)
    if not path.is_file():fail('Signed metadata missing')
    size=path.stat().st_size
    if not 0<size<=maximum or (exact is not None and size!=exact):fail('Signed metadata length invalid')
    with path.open('rb') as f:
        data=f.read(maximum+1)
        if len(data)!=size:fail('Signed metadata changed or oversized')
        return data


def installed_metadata(root:Path,version:str)->tuple[bytes,bytes]:
    U.version(version);directory=root/'manifests';plain_chain(directory)
    return bounded_read(directory/(version+'.json'),MAX_MANIFEST),bounded_read(directory/(version+'.sig'),64,64)


def fixed_index(folder:Path,manifest:dict)->dict:
    result={}
    for f in manifest['files']:
        if f['name']==PCK:continue
        offset=0
        for c in f['chunks']:
            result[(c['sha256'],c['size'])]=(folder/f['name'],offset)
            offset+=c['size']
    return result


def verified_version(folder:Path,manifest:dict)->bool:
    plain_chain(folder)
    return U.verified_folder(folder,manifest)


def _plan(root:Path,recipe_raw:bytes,recipe_sig:bytes,target_raw:bytes,target_sig:bytes,pinned:bytes):
    recipe=authenticate_recipe(recipe_raw,recipe_sig,pinned)
    plain_chain(root);root=root.resolve(strict=True);pointer=U.read_pointer(root)
    old,new=pointer['active'],recipe['target_version']
    if old!=recipe['base_version'] or U.version(new)<=U.version(old):fail('Installed base version does not match resource recipe')
    base_raw,base_sig=installed_metadata(root,old)
    base,target=bind_recipe(recipe,base_raw,base_sig,target_raw,target_sig,pinned)
    versions=root/'versions';plain_chain(versions);current=versions/old;final=versions/new
    plain_chain(current);plain_chain(final)
    if not verified_version(current,base):fail('Installed base version failed publisher verification')
    index=fixed_index(current,base);missing_fixed=0;seen=set()
    for f in target['files']:
        if f['name']==PCK:continue
        for c in f['chunks']:
            k=(c['sha256'],c['size'])
            if k not in seen and k not in index:missing_fixed+=c['size']
            seen.add(k)
    missing_pck=sum(a['size'] for a in recipe['assets'])
    total=sum(f['size'] for f in target['files'])
    required=total+missing_pck+RESERVE
    # Existing final could be an earlier successfully verified stage whose
    # pointer activation failed. Never overwrite it; reauthenticate instead.
    already=final.exists()
    if already:
        if not verified_version(final,target):fail('Existing target version is not verified')
        missing_fixed=missing_pck=required=0
    plan={'version':new,'base_version':old,'missing_bytes':missing_pck+missing_fixed,
      'missing_pck_bytes':missing_pck,'missing_fixed_bytes':missing_fixed,'payload_bytes':total,
      'required_space':required,'free_space':shutil.disk_usage(versions).free,'already_staged':already,
      'recipe_sha256':U.digest(recipe_raw),'target_manifest_sha256':U.digest(target_raw)}
    # Space may legitimately change; leave current free-space value outside
    # the consent identity, but bind immutable exact transfer and target facts.
    plan['consent_id']=U.digest(U.json_bytes({k:v for k,v in plan.items() if k!='free_space'}))
    return plan,recipe,base,target,root,index


def plan_update(root:Path,recipe_raw:bytes,recipe_sig:bytes,target_raw:bytes,target_sig:bytes,pinned:bytes)->dict:
    """Publisher verification + exact missing compressed bytes + disk estimate.
    Read-only. Never downloads or silently chooses whole-file fallback.
    """
    return _plan(root,recipe_raw,recipe_sig,target_raw,target_sig,pinned)[0]


def apply_update(root:Path,recipe_raw:bytes,recipe_sig:bytes,target_raw:bytes,target_sig:bytes,pinned:bytes,
                 fetch_literal,fetch_fixed,*,approved_download_bytes:int,approved_consent_id:str,
                 launcher_lock_held:bool=False,progress=None,cancelled=None)->dict:
    """Full-version transaction for existing launcher owner integration.

    Caller owns existing msvcrt launcher lock throughout, checks directly
    launched game processes, authenticates public key fingerprint, and gets
    explicit user consent for exact missing bytes and disk plan. Both fetch
    callbacks enforce an HTTPS official-origin allowlist and byte limit at the
    network boundary. Literal fetch(name, bytes, exact_delta_tag); fixed fetch
    has existing schema-2 signature. No network fallback is performed here.
    """
    if launcher_lock_held is not True:fail('Existing launcher lock is required')
    check_cancel(cancelled)
    plan,recipe,base,target,root,index=_plan(root,recipe_raw,recipe_sig,target_raw,target_sig,pinned)
    if not integer(approved_download_bytes,0,MAX_TOTAL) or approved_download_bytes!=plan['missing_bytes'] or approved_consent_id!=plan['consent_id']:
        fail('Exact resource transfer consent is missing or stale')
    if plan['free_space']<plan['required_space']:fail('Insufficient space to keep current and previous installations')
    check_cancel(cancelled)
    old,new=plan['base_version'],plan['version'];versions=root/'versions';current=versions/old;final=versions/new
    def activate():
        check_cancel(cancelled)
        if U.read_pointer(root)['active']!=old:fail('Active install changed concurrently')
        if not verified_version(final,target):fail('Complete target version failed verification')
        U.save_authenticated_metadata(root,new,target_raw,target_sig)
        U.atomic_pointer(root,{'active':new,'previous':old})
    if plan['already_staged']:
        activate()
        return {'version':new,'downloaded':0,'changes':target['changes'],'previous':old}
    stage=Path(tempfile.mkdtemp(prefix='.resource-stage-',dir=versions));cache=None
    stage_allowed={f['name'] for f in target['files']};cache_allowed=set();fixed_downloaded=0;pck_downloaded=0
    def report(n):
        if progress:progress(n,approved_download_bytes)
    try:
        cache=Path(tempfile.mkdtemp(prefix='.resource-cache-',dir=versions))
        # PCK first. Internal reconstruct verifies exact installed base handle
        # and each copied resource digest, plus complete reconstructed PCK.
        with (stage/PCK).open('xb') as out:
            pck_downloaded=_reconstruct(current/PCK,recipe,fetch_literal,cache,cache_allowed,out,report,cancelled)
            out.flush();os.fsync(out.fileno())
        for item in target['files']:
            if item['name']==PCK:continue
            check_cancel(cancelled);path=stage/item['name'];h=hashlib.sha256()
            with path.open('xb') as out:
                for c in item['chunks']:
                    check_cancel(cancelled);k=(c['sha256'],c['size']);length=c['size']
                    if k in index:
                        previous,offset=index[k];plain_chain(previous)
                        with previous.open('rb') as inp:inp.seek(offset);data=read_exact(inp,length)
                        if U.digest(data)!=c['sha256']:fail('Verified base/non-PCK chunk changed')
                    else:
                        if pck_downloaded+fixed_downloaded+length>approved_download_bytes:
                            fail('Actual transfer exceeds consent; retry explicitly')
                        data=fetch_fixed(U.chunk_name(c['sha256']),length,U.chunk_origin(c,new))
                        if not isinstance(data,bytes) or len(data)!=length or U.digest(data)!=c['sha256']:
                            fail('Non-PCK chunk length or SHA-256 mismatch')
                        fixed_downloaded+=length;report(pck_downloaded+fixed_downloaded)
                    check_cancel(cancelled);h.update(data);offset=out.tell();out.write(data);out.flush();index[k]=(path,offset)
                out.flush();os.fsync(out.fileno())
            if path.stat().st_size!=item['size'] or h.hexdigest()!=item['sha256']:
                fail('Non-PCK final file identity mismatch')
        if pck_downloaded+fixed_downloaded!=approved_download_bytes:
            fail('Resource update transfer accounting mismatch')
        check_cancel(cancelled)
        if not verified_version(stage,target):fail('Whole staged version failed verification')
        if U.read_pointer(root)['active']!=old:fail('Active install changed concurrently')
        plain_chain(final)
        if final.exists():fail('Version target appeared concurrently')
        stage.rename(final)
        activate()
        # Keep current/previous and any older known version. No cleanup of
        # player data, unsigned games, or unrelated directories in this path.
        return {'version':new,'downloaded':pck_downloaded+fixed_downloaded,'changes':target['changes'],'previous':old}
    finally:
        if cache is not None:clean_owned(cache,cache_allowed)
        clean_owned(stage,stage_allowed)


def rollback(root:Path,pinned:bytes,*,launcher_lock_held:bool=False):
    if launcher_lock_held is not True:fail('Existing launcher lock required for rollback')
    plain_chain(root)
    U.rollback(root,pinned)
