"""Signed transaction fixtures. Fixed public RFC8032 test seed only; never production keys."""
import copy
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch
import zlib
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat,PrivateFormat,NoEncryption

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'windows'))
import update_core as U
import pck_delta as D

# RFC8032 section 7.1 TEST 1, public test vector. No generated or production key.
TEST_SEED=bytes.fromhex('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60')


def pck(path,resources):
    header=bytearray(112);data=bytearray();items=[]
    for name,body in resources:
        off=len(data);data.extend(body);data.extend(b'\0'*((-len(data))%16))
        items.append((name,off,len(body),hashlib.md5(body).digest()))
    di=112+len(data)
    struct.pack_into('<4s5I2Q',header,0,b'GDPC',3,4,6,3,2,112,di)
    directory=bytearray(struct.pack('<I',len(items)))
    for name,off,size,md5 in items:
        b=name.encode();b+=b'\0'*((-len(b))%4)
        directory.extend(struct.pack('<I',len(b))+b+struct.pack('<QQ16sI',off,size,md5,0))
    path.write_bytes(header+data+directory)


class PckDelta(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.root=Path(self.temp.name);self.install=self.root/'install';self.install.mkdir()
        (self.install/'versions').mkdir();self.base=self.install/'versions'/'1.0.0';self.base.mkdir();self.target=self.root/'target';self.target.mkdir()
        self.key=Ed25519PrivateKey.from_private_bytes(TEST_SEED)
        self.pem=self.key.private_bytes(Encoding.PEM,PrivateFormat.PKCS8,NoEncryption());self.pub=self.key.public_key().public_bytes(Encoding.PEM,PublicFormat.SubjectPublicKeyInfo)
        pck(self.base/D.PCK,[('tex/b',b'B'*100000),('scripts/a.gdc',b'old code!'),('tex/c',b'C'*200000)])
        pck(self.target/D.PCK,[('tex/c',b'C'*200000),('scripts/a.gdc',b'new code with changed length!'),('tex/b',b'B'*100000)])
        (self.base/'MaSoeurLaLune.exe').write_bytes(b'executable fixture')
        (self.target/'MaSoeurLaLune.exe').write_bytes(b'executable fixture')
        (self.target/'MaSoeurLaLune.console.exe').write_bytes(b'new console fixture')
        self.bm=self.root/'bm';self.tm=self.root/'tm';self.rm=self.root/'rm'
        U.build_manifest(self.base,self.bm,'1.0.0',['base'],self.pem)
        U.build_manifest(self.target,self.tm,'1.1.0',['patch'],self.pem)
        self.br=(self.bm/U.MANIFEST_NAME).read_bytes();self.bs=(self.bm/U.SIGNATURE_NAME).read_bytes()
        self.tr=(self.tm/U.MANIFEST_NAME).read_bytes();self.ts=(self.tm/U.SIGNATURE_NAME).read_bytes()
        U.atomic_pointer(self.install,{'active':'1.0.0','previous':None});U.save_authenticated_metadata(self.install,'1.0.0',self.br,self.bs)
        self.recipe=D.build_recipe(self.base/D.PCK,self.target/D.PCK,self.br,self.bs,self.tr,self.ts,self.pub,self.key.sign,self.rm)
        self.raw=(self.rm/D.RECIPE_NAME).read_bytes();self.sig=(self.rm/D.SIGNATURE_NAME).read_bytes()
        self.save=self.root/'appdata-save';self.save.write_text('progress remains');self.calls=[]
    def tearDown(self):self.temp.cleanup()
    def literal(self,name,n,tag):
        self.assertEqual(tag,D.release_tag('1.0.0','1.1.0'));self.calls.append(('literal',name,n))
        self.assertRegex(name,r'^winpck-[a-f0-9]{64}\.bin$');return (self.rm/name).read_bytes()
    def fixed(self,name,n,origin):
        self.assertEqual(origin,'1.1.0');self.calls.append(('fixed',name,n));return (self.tm/name).read_bytes()
    def plan(self,raw=None,sig=None):return D.plan_update(self.install,self.raw if raw is None else raw,self.sig if sig is None else sig,self.tr,self.ts,self.pub)
    def apply(self,raw=None,sig=None,**kw):
        raw=self.raw if raw is None else raw;sig=self.sig if sig is None else sig
        plan=self.plan(raw,sig);kw.setdefault('approved_download_bytes',plan['missing_bytes']);kw.setdefault('approved_consent_id',plan['consent_id']);kw.setdefault('launcher_lock_held',True)
        return D.apply_update(self.install,raw,sig,self.tr,self.ts,self.pub,kw.pop('fetch_literal',self.literal),kw.pop('fetch_fixed',self.fixed),**kw)
    def signed(self,mutator):
        v=copy.deepcopy(self.recipe);mutator(v);raw=U.json_bytes(v);return raw,self.key.sign(raw)
    def assert_old(self):
        self.assertEqual(U.read_pointer(self.install)['active'],'1.0.0');self.assertTrue(self.base.is_dir());self.assertEqual(self.save.read_text(),'progress remains')
        self.assertFalse(any(p.name.startswith(('.resource-stage-','.resource-cache-')) for p in (self.install/'versions').iterdir()))
    def test_exact_reordered_update_and_rollback(self):
        plan=self.plan();self.assertLess(plan['missing_bytes'],2000);self.assertEqual(self.calls,[])
        result=self.apply();new=self.install/'versions'/'1.1.0';self.assertEqual(result['downloaded'],plan['missing_bytes'])
        self.assertEqual(sum(n for _,_,n in self.calls),plan['missing_bytes']);self.assertTrue(U.verified_folder(new,U.authenticate_manifest(self.tr,self.ts,self.pub)))
        self.assertEqual((new/D.PCK).read_bytes(),(self.target/D.PCK).read_bytes());self.assertEqual(self.save.read_text(),'progress remains');self.assertTrue(self.base.exists())
        self.assertEqual(U.read_pointer(self.install),{'active':'1.1.0','previous':'1.0.0'})
        D.rollback(self.install,self.pub,launcher_lock_held=True);self.assert_old()
    def test_deterministic_recipe_and_assets(self):
        out=self.root/'another';new=D.build_recipe(self.base/D.PCK,self.target/D.PCK,self.br,self.bs,self.tr,self.ts,self.pub,self.key.sign,out)
        self.assertEqual(new,self.recipe);self.assertEqual({p.name:p.read_bytes() for p in out.iterdir()},{p.name:p.read_bytes() for p in self.rm.iterdir()})
    def test_wrong_signature(self):
        with self.assertRaises(U.UpdateError):self.plan(self.raw,b'0'*64)
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_noncanonical_json_and_duplicate_key(self):
        for raw in [json.dumps(self.recipe,indent=2).encode(),self.raw[:-1]+b',"schema":3}']:
            with self.subTest(raw=raw[:10]),self.assertRaises(U.UpdateError):self.plan(raw,self.key.sign(raw))
    def test_wrong_signed_manifest_binding(self):
        for field in ('base_manifest_sha256','target_manifest_sha256'):
            raw,sig=self.signed(lambda v:v.__setitem__(field,'0'*64))
            with self.subTest(field=field),self.assertRaises(U.UpdateError):self.plan(raw,sig)
        self.assertEqual(self.calls,[])
    def test_unsigned_legacy_base_denied(self):
        (self.install/'manifests'/'1.0.0.sig').unlink()
        with self.assertRaises(U.UpdateError):self.plan()
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_changed_base_denied_before_fetch(self):
        with (self.base/D.PCK).open('r+b') as f:f.seek(120);f.write(b'X')
        with self.assertRaises(U.UpdateError):self.plan()
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_consent_lock_and_size_gate(self):
        for kw in ({'approved_download_bytes':0},{'approved_consent_id':'bad'},{'launcher_lock_held':False}):
            with self.subTest(kw=kw),self.assertRaises(U.UpdateError):self.apply(**kw)
        with patch.object(D.shutil,'disk_usage',return_value=shutil._ntuple_diskusage(1,1,0)):
            with self.assertRaises(U.UpdateError):self.apply()
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_invalid_operation_ranges(self):
        def badcopy(v,key,value):next(op for op in v['ops'] if 'copy_offset'in op)[key]=value
        mutations=[lambda v:badcopy(v,'copy_offset',-1),lambda v:badcopy(v,'copy_offset',v['base']['size']),
          lambda v:badcopy(v,'size',True),lambda v:badcopy(v,'size',v['target']['size']+1),
          lambda v:badcopy(v,'sha256','../file'),lambda v:next(op for op in v['ops'] if 'data_offset'in op).__setitem__('data_offset',1),
          lambda v:v['ops'].pop(),lambda v:v['ops'][0].__setitem__('path','../evil')]
        for mutate in mutations:
            raw,sig=self.signed(mutate)
            with self.assertRaises(U.UpdateError):self.plan(raw,sig)
        self.assertEqual(self.calls,[])
    def test_overlapping_copy_sources(self):
        def mutate(v):
            a,b=[op for op in v['ops'] if 'copy_offset'in op];b['copy_offset']=a['copy_offset']
        raw,sig=self.signed(mutate)
        with self.assertRaises(U.UpdateError):self.plan(raw,sig)
    def test_duplicate_asset_and_block_references(self):
        for mut in (lambda v:v['assets'].append(copy.deepcopy(v['assets'][0])),lambda v:v['blocks'].__setitem__(0,99),lambda v:v['blocks'].append(0),lambda v:v['assets'][0].__setitem__('raw_size',D.CHUNK+1)):
            raw,sig=self.signed(mut)
            with self.assertRaises(U.UpdateError):self.plan(raw,sig)
    def test_literal_decompression_strict(self):
        raw=b'A'*500;compressed=zlib.compress(raw)
        good={'codec':'zlib','size':len(compressed),'sha256':U.digest(compressed),'raw_size':len(raw),'raw_sha256':U.digest(raw)}
        self.assertEqual(D.decode_asset(compressed,good),raw)
        for blob,expected in [(compressed+b'junk',raw),(compressed[:-1],raw),(zlib.compress(raw*10),raw),(zlib.compress(b'B'*500),raw)]:
            desc=dict(good,size=len(blob),sha256=U.digest(blob),raw_sha256=U.digest(expected))
            with self.assertRaises(U.UpdateError):D.decode_asset(blob,desc)
    def test_bad_transport_aborts_without_pointer(self):
        def bad(name,n,tag):return b'\0'*n
        with self.assertRaises(U.UpdateError):self.apply(fetch_literal=bad)
        self.assert_old()
    def test_wrong_copy_digest_aborts(self):
        raw,sig=self.signed(lambda v:next(op for op in v['ops'] if 'copy_offset'in op).__setitem__('sha256','0'*64))
        with self.assertRaises(U.UpdateError):self.apply(raw,sig)
        self.assert_old()
    def test_wrong_whole_target_reconstruction_aborts(self):
        # Changes a copy source to another valid nonoverlapping range and signs
        # per-copy hash, so final target digest is the last line of defense.
        def mutate(v):
            op=next(op for op in v['ops'] if 'copy_offset'in op and op['size']==100000)
            op['copy_offset']=0
            with (self.base/D.PCK).open('rb') as f:op['sha256']=U.digest(f.read(op['size']))
        raw,sig=self.signed(mutate)
        with self.assertRaisesRegex(U.UpdateError,'target length/SHA-256'):self.apply(raw,sig)
        self.assert_old()
    def test_interrupt_download_and_cancel(self):
        def interrupt(*_):raise ConnectionError('lost connection')
        with self.assertRaises(ConnectionError):self.apply(fetch_literal=interrupt)
        self.assert_old()
        with self.assertRaises(U.UpdateError):self.apply(cancelled=lambda:True)
        self.assert_old()
        def after_fetch(name,n,tag):
            data=self.literal(name,n,tag);self.stop=True;return data
        self.stop=False
        with self.assertRaises(U.UpdateError):self.apply(fetch_literal=after_fetch,cancelled=lambda:self.stop)
        self.assert_old()
    def test_bad_fixed_chunk_aborts_after_pck(self):
        with self.assertRaises(U.UpdateError):self.apply(fetch_fixed=lambda name,n,origin:b'\0'*n)
        self.assert_old()
    def test_atomic_pointer_failure_and_retry(self):
        with patch.object(U,'atomic_pointer',side_effect=OSError('simulated pointer error')):
            with self.assertRaises(OSError):self.apply()
        self.assert_old();self.assertTrue((self.install/'versions'/'1.1.0').exists());self.calls.clear()
        plan=self.plan();self.assertTrue(plan['already_staged']);self.assertEqual(plan['missing_bytes'],0);self.assertEqual(self.apply()['downloaded'],0);self.assertEqual(self.calls,[])
        self.assertEqual(U.read_pointer(self.install)['active'],'1.1.0')
    def test_reparse_or_symlink_base_denied(self):
        original=self.base/D.PCK;moved=self.root/'moved';original.rename(moved);original.symlink_to(moved)
        try:
            with self.assertRaises(U.UpdateError):self.plan()
        finally:original.unlink();moved.rename(original)
        self.assert_old()
    def test_invalid_pck_indexes(self):
        fixture=self.root/'bad.pck';pck(fixture,[('../evil',b'bad')])
        with self.assertRaises(U.UpdateError):D.pck_index(fixture)
        good=(self.base/D.PCK).read_bytes()
        for offset,value in [(4,99),(20,3),(32,999999999)]:
            blob=bytearray(good);struct.pack_into('<I',blob,offset,value);fixture.write_bytes(blob)
            with self.assertRaises(U.UpdateError):D.pck_index(fixture)
        fixture.write_bytes(good+b'extra')
        with self.assertRaises(U.UpdateError):D.pck_index(fixture)
    def test_duplicate_literal_assets_downloaded_once(self):
        # Direct small block fixture checks same raw asset referenced twice,
        # with strict overall identity and exact one-download accounting.
        raw=b'Z'*64;data=zlib.compress(raw);asset={'codec':'zlib','size':len(data),'sha256':U.digest(data),'raw_size':64,'raw_sha256':U.digest(raw)}
        base=self.root/'small';base.write_bytes(b'base');c=self.root/'cache';c.mkdir();allowed=set();calls=[]
        recipe={'schema':3,'kind':D.KIND,'base_version':'1.0.0','target_version':'1.1.0','base_manifest_sha256':'0'*64,'target_manifest_sha256':'1'*64,
          'base':{'size':4,'sha256':U.digest(b'base')},'target':{'size':128,'sha256':U.digest(raw*2)},'literal_bytes':128,'literal_sha256':U.digest(raw*2),
          'assets':[asset],'blocks':[0,0],'ops':[{'data_offset':0,'size':128}]}
        with patch.object(D,'CHUNK',64):
            got=D._reconstruct(base,recipe,lambda *args:(calls.append(args) or data),c,allowed)
        self.assertEqual(got,len(data));self.assertEqual(len(calls),1);self.assertEqual(list(c.iterdir()),[])
    def test_oversized_recipe_and_unknown_schema(self):
        raw=b' '* (D.MAX_MANIFEST+1)
        with self.assertRaises(U.UpdateError):self.plan(raw,self.key.sign(raw))
        for mutate in (lambda v:v.__setitem__('schema',True),lambda v:v.__setitem__('schema',99),lambda v:v.__setitem__('base_version','2.0.0'),lambda v:v.__setitem__('base_version','../bad'),lambda v:v.__setitem__('target_version','1.0.0')):
            raw,sig=self.signed(mutate)
            with self.assertRaises(U.UpdateError):self.plan(raw,sig)
        self.assertEqual(self.calls,[])
    def test_direct_decoder_bounds_and_raw_identity(self):
        data=b'hello';asset={'codec':'raw','size':5,'sha256':U.digest(data),'raw_size':5,'raw_sha256':U.digest(data)}
        self.assertEqual(D.decode_asset(data,asset),data)
        for desc in (dict(asset,raw_size=D.CHUNK+1),dict(asset,raw_size=True),dict(asset,raw_sha256='0'*64),dict(asset,codec='unknown')):
            with self.assertRaises(U.UpdateError):D.decode_asset(data,desc)
    def test_wrong_base_version_pointer(self):
        U.atomic_pointer(self.install,{'active':'2.0.0','previous':'1.0.0'})
        with self.assertRaises(U.UpdateError):self.plan()
        self.assertEqual(self.calls,[])
    def test_stale_plan_when_target_appears(self):
        prior=self.plan();shutil.copytree(self.target,self.install/'versions'/'1.1.0')
        with self.assertRaises(U.UpdateError):self.apply(approved_download_bytes=prior['missing_bytes'],approved_consent_id=prior['consent_id'])
        self.assert_old();self.assertEqual(self.calls,[])
        fresh=self.plan();self.assertEqual(fresh['missing_bytes'],0);self.assertNotEqual(prior['consent_id'],fresh['consent_id'])
        self.assertEqual(self.apply()['downloaded'],0)
    @unittest.skipUnless(os.environ.get('MSLL_REAL_PCK'),'optional authorized real PCK input')
    def test_actual_script_payload_shift_fixture(self):
        # Extract only a small real resource to an in-memory fixture; never
        # modify or publish the actual game. The appended bytes are deliberately
        # nonplayable, testing exact packaging shifts rather than gameplay.
        source=Path(os.environ['MSLL_REAL_PCK']);index=D.pck_index(source)
        offset,length,_=index['scripts/GoalGuide.gdc'];self.assertEqual(length,1719)
        with source.open('rb') as f:f.seek(offset);payload=f.read(length)
        self.assertEqual(len(payload),length)
        old=self.root/'real-fixture-base';new=self.root/'real-fixture-target';old.mkdir();new.mkdir()
        stable=b'unchanged texture fixture-'*20000
        pck(old/D.PCK,[('tex/b',stable),('scripts/GoalGuide.gdc',payload),('tex/c',stable[::-1])])
        pck(new/D.PCK,[('tex/b',stable),('scripts/GoalGuide.gdc',payload+b'\x91SYNTHETIC-PATCH'),('tex/c',stable[::-1])])
        for folder in (old,new):(folder/'MaSoeurLaLune.exe').write_bytes(b'test')
        oldmeta=self.root/'rbm';newmeta=self.root/'rtm';delta=self.root/'rrm'
        U.build_manifest(old,oldmeta,'2.0.0',['fixture'],self.pem);U.build_manifest(new,newmeta,'2.0.1',['fixture'],self.pem)
        br=(oldmeta/U.MANIFEST_NAME).read_bytes();bs=(oldmeta/U.SIGNATURE_NAME).read_bytes();tr=(newmeta/U.MANIFEST_NAME).read_bytes();ts=(newmeta/U.SIGNATURE_NAME).read_bytes()
        recipe=D.build_recipe(old/D.PCK,new/D.PCK,br,bs,tr,ts,self.pub,self.key.sign,delta)
        self.assertEqual(recipe['target']['sha256'],U.file_hash(new/D.PCK));self.assertEqual(recipe['target']['size'],recipe['base']['size']+16)
        self.assertGreater(sum(op['size'] for op in recipe['ops'] if 'copy_offset'in op),len(stable))
        cache=self.root/'real-cache';cache.mkdir();output=self.root/'real-reconstructed.pck'
        with output.open('xb') as f:D._reconstruct(old/D.PCK,recipe,lambda name,n,tag:(delta/name).read_bytes(),cache,set(),f)
        self.assertEqual(output.read_bytes(),(new/D.PCK).read_bytes())
        print('REAL_RESOURCE_SHIFT_FIXTURE',length,'new_size',length+16,'literal_bytes',recipe['literal_bytes'],'transport_bytes',sum(a['size'] for a in recipe['assets']))
    def test_owner_prune_only_after_verified_success(self):
        old=self.install/'versions'/'0.9.0';old.mkdir();shutil.copyfile(self.base/D.PCK,old/D.PCK);shutil.copyfile(self.base/'MaSoeurLaLune.exe',old/'MaSoeurLaLune.exe')
        meta=self.root/'older-meta';U.build_manifest(old,meta,'0.9.0',['older'],self.pem)
        U.save_authenticated_metadata(self.install,'0.9.0',(meta/U.MANIFEST_NAME).read_bytes(),(meta/U.SIGNATURE_NAME).read_bytes())
        unrelated=self.install/'versions'/'0.8.0';unrelated.mkdir();(unrelated/'unknown').write_text('keep')
        self.apply();self.assertTrue(old.exists())  # standalone module never prunes
        self.assertEqual(U.prune_verified_old_versions(self.install,self.pub),['0.9.0'])
        self.assertFalse(old.exists());self.assertTrue(unrelated.exists());self.assertTrue(self.base.exists());self.assertTrue((self.install/'versions'/'1.1.0').exists());self.assertEqual(self.save.read_text(),'progress remains')
    def test_invalid_generator_signature_or_legacy(self):
        out=self.root/'badgen'
        with self.assertRaises(U.UpdateError):D.build_recipe(self.base/D.PCK,self.target/D.PCK,self.br,b'bad',self.tr,self.ts,self.pub,self.key.sign,out)
        self.assertFalse(out.exists())
        with self.assertRaises(U.UpdateError):D.build_recipe(self.base/D.PCK,self.target/D.PCK,self.br,self.bs,self.tr,self.ts,self.pub,lambda _:b'0'*64,out)
        self.assertFalse(out.exists())

if __name__=='__main__':unittest.main(verbosity=2)
