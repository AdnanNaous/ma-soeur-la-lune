import json
import pathlib
import sys
import tempfile
import unittest
from unittest.mock import patch

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat, PrivateFormat, NoEncryption

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"windows"))
import update_core as U
import launcher as L

class WindowsUpdate(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.root=pathlib.Path(self.temp.name)
        self.install=self.root/"install"
        self.install.mkdir()
        (self.install/"versions").mkdir()
        self.old=self.install/"versions"/"1.0.0"
        self.old.mkdir()
        self.new=self.root/"new"
        self.new.mkdir()
        for name in U.REQUIRED:
            data=(b"old"+name.encode())*(5 if name.endswith(".pck") else 1)
            if name.endswith(".pck"):
                data=b"A"*U.CHUNK+b"old tail"
            (self.old/name).write_bytes(data)
            (self.new/name).write_bytes(b"A"*U.CHUNK+b"new tail" if name.endswith(".pck") else data)
        self.private=Ed25519PrivateKey.generate()
        self.pem=self.private.private_bytes(Encoding.PEM,PrivateFormat.PKCS8,NoEncryption())
        self.pub=self.private.public_key().public_bytes(Encoding.PEM,PublicFormat.SubjectPublicKeyInfo)
        U.atomic_pointer(self.install,{"active":"1.0.0","previous":None})
        self.old_meta=self.root/"old_meta"
        U.build_manifest(self.old,self.old_meta,"1.0.0",["Initial"],self.pem)
        U.save_authenticated_metadata(self.install,"1.0.0",(self.old_meta/U.MANIFEST_NAME).read_bytes(),(self.old_meta/U.SIGNATURE_NAME).read_bytes())
        self.chunks=self.root/"chunks"
        self.manifest=U.build_manifest(self.new,self.chunks,"1.1.0",["New patch"],self.pem)
        self.raw=(self.chunks/U.MANIFEST_NAME).read_bytes()
        self.sig=(self.chunks/U.SIGNATURE_NAME).read_bytes()
        self.calls=[]
        self.save=self.root/"appdata"/"save.json"
        self.save.parent.mkdir()
        self.save.write_text("progress remains")
    def tearDown(self):
        self.temp.cleanup()
    def fetch(self,name,length):
        self.calls.append((name,length))
        return (self.chunks/name).read_bytes()
    def update(self):
        return U.apply_update(self.install,self.raw,self.sig,self.pub,self.fetch)
    def assert_old(self):
        self.assertEqual(U.read_pointer(self.install)["active"],"1.0.0")
        self.assertTrue(self.old.is_dir())
        self.assertEqual(self.save.read_text(),"progress remains")
    def test_only_changed_bytes_and_rollback(self):
        result=self.update()
        self.assertEqual(result["downloaded"],len(b"new tail"))
        self.assertGreaterEqual(result["reused"],U.CHUNK)
        self.assertEqual(len(self.calls),1)
        self.assertTrue(U.verified_folder(self.install/"versions"/"1.1.0",self.manifest))
        U.rollback(self.install,self.pub)
        self.assert_old()
    def test_missing_key(self):
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,self.raw,self.sig,b"",self.fetch)
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_wrong_key(self):
        foreign=Ed25519PrivateKey.generate().public_key().public_bytes(Encoding.PEM,PublicFormat.SubjectPublicKeyInfo)
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,self.raw,self.sig,foreign,self.fetch)
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_manifest_tampered(self):
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,self.raw+b" ",self.sig,self.pub,self.fetch)
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_signed_traversal_rejected(self):
        bad=json.loads(self.raw)
        bad["files"][0]["name"]="../save.json"
        raw=U.json_bytes(bad)
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,raw,self.private.sign(raw),self.pub,self.fetch)
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_wrong_chunk_keeps_old(self):
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,self.raw,self.sig,self.pub,lambda n,s:b"x"*s)
        self.assert_old()
        self.assertFalse(any(x.name.startswith(".staging") for x in (self.install/"versions").iterdir()))
    def test_interrupted_fetch_keeps_old(self):
        def fail(n,s):
            raise OSError("network disconnected")
        with self.assertRaises(OSError):
            U.apply_update(self.install,self.raw,self.sig,self.pub,fail)
        self.assert_old()
    def test_failed_pointer_then_retry_recovers(self):
        with patch.object(U,"atomic_pointer",side_effect=OSError("interrupted switch")):
            with self.assertRaises(OSError):
                self.update()
        self.assert_old()
        result=self.update()
        self.assertEqual(result["downloaded"],0)
        self.assertEqual(U.read_pointer(self.install)["active"],"1.1.0")
    def test_downgrade_denied(self):
        raw=(self.old_meta/U.MANIFEST_NAME).read_bytes()
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,raw,(self.old_meta/U.SIGNATURE_NAME).read_bytes(),self.pub,self.fetch)
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_rollback_tampered_previous_denied(self):
        self.update()
        (self.old/"MaSoeurLaLune.exe").write_bytes(b"tampered")
        with self.assertRaises(U.UpdateError):
            U.rollback(self.install,self.pub)
        self.assertEqual(U.read_pointer(self.install)["active"],"1.1.0")
    def test_duplicate_json_key_signed_rejected(self):
        raw=self.raw.replace(b'{"changes":',b'{"schema":1,"changes":',1)
        with self.assertRaises(U.UpdateError):
            U.authenticate_manifest(raw,self.private.sign(raw),self.pub)
    def test_running_game_detection(self):
        from types import SimpleNamespace
        with patch.object(L.subprocess,"run",return_value=SimpleNamespace(stdout='"MaSoeurLaLune.exe","12","Console"\n')):
            self.assertTrue(L.game_running())
        with patch.object(L.subprocess,"run",return_value=SimpleNamespace(stdout='INFO: No matching process\n')):
            self.assertFalse(L.game_running())
    def test_portable_preview_layout(self):
        import struct,zipfile
        from package_install import package
        launcher=self.root/"launcher.exe"
        pe=bytearray(1024)
        pe[:2]=b"MZ"
        struct.pack_into("<I",pe,60,64)
        pe[64:68]=b"PE\0\0"
        struct.pack_into("<H",pe,68,0x8664)
        launcher.write_bytes(pe)
        (self.new/"MaSoeurLaLune.exe").write_bytes(pe)
        target=self.root/"preview.zip"
        notes={"version":"1.1.0","changes":["Preview"]}
        package(self.new,launcher,target,"1.1.0",notes,True)
        with zipfile.ZipFile(target) as pack:
            names=set(pack.namelist())
            self.assertIn("MaSoeurLaLune/MaSoeurLaLuneLauncher.exe",names)
            self.assertIn("MaSoeurLaLune/versions/1.1.0/MaSoeurLaLune.pck",names)
            self.assertEqual(json.loads(pack.read("MaSoeurLaLune/current.json")),{"active":"1.1.0","previous":None})
            self.assertFalse(any("manifests/" in n for n in names))
        with self.assertRaises(ValueError):
            package(self.new,launcher,self.root/"stable.zip","1.1.0",notes,False)
    def test_unapproved_cdn(self):
        self.assertTrue(L.cdn_allowed("https://release-assets.githubusercontent.com/github-production-release-asset/a?x=y"))
        for url in ["http://release-assets.githubusercontent.com/github-production-release-asset/a","https://release-assets.githubusercontent.com.evil.test/a","https://release-assets.githubusercontent.com@evil.test/a","https://release-assets.githubusercontent.com/github-production-release-asset/a#x","https://example.com/assets","https://release-assets.githubusercontent.com/github-production-release-asset/a\\evil"]:
            self.assertFalse(L.cdn_allowed(url))
    def test_stable_release_requires_complete_assets(self):
        tag=L.TAG_PREFIX+"1.1.0"
        assets=[]
        for n,b in ((U.MANIFEST_NAME,self.raw),(U.SIGNATURE_NAME,self.sig)):
            assets.append({"name":n,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+n,"size":len(b),"digest":"sha256:"+U.digest(b)})
        payload={"draft":False,"prerelease":False,"tag_name":tag,"assets":assets}
        self.assertIsNotNone(L.stable_release(payload,"1.0.0"))
        self.assertIsNone(L.stable_release(dict(payload,prerelease=True),"1.0.0"))
        self.assertIsNone(L.stable_release(dict(payload,assets=assets[:1]),"1.0.0"))
        self.assertIsNone(L.stable_release(payload,"1.1.0"))
        assets[0]["browser_download_url"]="https://example.com/file"
        self.assertIsNone(L.stable_release(payload,"1.0.0"))

if __name__=="__main__":
    unittest.main()
