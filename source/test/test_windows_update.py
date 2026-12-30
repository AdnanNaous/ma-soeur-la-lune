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
    def fetch(self,name,length,origin):
        self.calls.append((name,length,origin))
        return (self.chunks/name).read_bytes()
    def update(self):
        return U.apply_update(self.install,self.raw,self.sig,self.pub,self.fetch)
    def assert_old(self):
        self.assertEqual(U.read_pointer(self.install)["active"],"1.0.0")
        self.assertTrue(self.old.is_dir())
        self.assertEqual(self.save.read_text(),"progress remains")
    def test_cross_release_content_addressed_dedup(self):
        old_manifest=U.authenticate_manifest((self.old_meta/U.MANIFEST_NAME).read_bytes(),(self.old_meta/U.SIGNATURE_NAME).read_bytes(),self.pub)
        compact=self.root/"compact"
        manifest=U.build_manifest(self.new,compact,"1.1.0",["Compact"],self.pem,[old_manifest])
        bins=list(compact.glob("winchunk-*.bin"))
        self.assertEqual(sum(f.stat().st_size for f in bins),len(b"new tail"))
        self.assertEqual(len(bins),1)
        pck=next(f for f in manifest["files"] if f["name"]=="MaSoeurLaLune.pck")
        self.assertEqual(pck["chunks"][0]["source_version"],"1.0.0")
        self.assertEqual(pck["chunks"][1]["source_version"],"1.1.0")
        # Demonstrate the signed origin is honored even if the local
        # old block is corrupt/missing (fresh download from old release).
        (self.old/"MaSoeurLaLune.pck").write_bytes(b"changed")
        raw=(compact/U.MANIFEST_NAME).read_bytes()
        sig=(compact/U.SIGNATURE_NAME).read_bytes()
        called=[]
        def fetch(name,length,origin):
            called.append(origin)
            return ((self.old_meta if origin=="1.0.0" else compact)/name).read_bytes()
        result=U.apply_update(self.install,raw,sig,self.pub,fetch)
        self.assertIn("1.0.0",called)
        self.assertIn("1.1.0",called)
        self.assertTrue(U.verified_folder(self.install/"versions"/"1.1.0",manifest))
    def test_future_chunk_origin_rejected(self):
        bad=json.loads(self.raw)
        bad["files"][0]["chunks"][0]["source_version"]="9.0.0"
        raw=U.json_bytes(bad)
        with self.assertRaises(U.UpdateError):
            U.authenticate_manifest(raw,self.private.sign(raw),self.pub)
    def test_plan_consent_progress_and_disk(self):
        plan=U.plan_update(self.install,self.raw,self.sig,self.pub)
        self.assertEqual(plan["missing_bytes"],len(b"new tail"))
        self.assertGreater(plan["required_space"],plan["payload_bytes"])
        self.assertTrue(L.needs_consent(plan,L.DEFAULT_SETTINGS))
        settings=dict(L.DEFAULT_SETTINGS,automatic_downloads=True)
        self.assertTrue(L.needs_consent(plan,settings))
        self.assertTrue(L.needs_consent(plan,settings,True))
        settings["allow_metered_or_unknown"]=True
        self.assertTrue(L.needs_consent(plan,settings))
        self.assertTrue(L.needs_consent(dict(plan,unique_payload_bytes=plan["missing_bytes"]),settings,True))
        self.assertTrue(L.needs_consent(dict(plan,missing_bytes=L.LARGE_UPDATE),settings,True))
        self.assertFalse(L.approve_download(dict(plan,free_space=0),settings,True))
        progress=[]
        result=U.apply_update(self.install,self.raw,self.sig,self.pub,self.fetch,approved_download_bytes=plan["missing_bytes"],local_index=plan["index"],progress=lambda done,total:progress.append((done,total)))
        self.assertEqual(progress,[(len(b"new tail"),len(b"new tail"))])
        self.assertEqual(result["downloaded"],plan["missing_bytes"])
    def test_plan_local_corruption_budget_refuses_before_fetch(self):
        plan=U.plan_update(self.install,self.raw,self.sig,self.pub)
        (self.old/"MaSoeurLaLune.pck").write_bytes(b"corrupt")
        with self.assertRaises(U.UpdateError):
            U.apply_update(self.install,self.raw,self.sig,self.pub,self.fetch,approved_download_bytes=plan["missing_bytes"],local_index=plan["index"])
        self.assertEqual(self.calls,[])
        self.assert_old()
    def test_persistent_retention_and_interruption(self):
        self.update()
        other=self.install/"versions"/"0.1.0"
        other.mkdir()
        (other/"unrelated.txt").write_text("keep")
        legacy=self.install/"legacy"
        legacy.mkdir()
        (legacy/"old.exe").write_text("keep")
        third=self.root/"third"
        (self.new/"MaSoeurLaLune.pck").write_bytes(b"A"*U.CHUNK+b"third")
        U.build_manifest(self.new,third,"1.2.0",["Third"],self.pem)
        raw=(third/U.MANIFEST_NAME).read_bytes()
        sig=(third/U.SIGNATURE_NAME).read_bytes()
        def fail(*args): raise OSError("network interruption")
        with self.assertRaises(OSError):
            U.apply_update(self.install,raw,sig,self.pub,fail)
        self.assertTrue(self.old.is_dir())
        self.assertEqual(U.read_pointer(self.install),{"active":"1.1.0","previous":"1.0.0"})
        result=U.apply_update(self.install,raw,sig,self.pub,lambda n,*args:(third/n).read_bytes())
        self.assertEqual(result["removed"],["1.0.0"])
        self.assertFalse(self.old.exists())
        self.assertTrue((self.install/"versions"/"1.1.0").is_dir())
        self.assertEqual((other/"unrelated.txt").read_text(),"keep")
        self.assertEqual((legacy/"old.exe").read_text(),"keep")
        self.assertEqual(self.save.read_text(),"progress remains")
        U.rollback(self.install,self.pub)
        self.assertEqual(U.read_pointer(self.install)["active"],"1.1.0")
    def test_separate_chunk_namespace_and_canonical_path(self):
        self.assertEqual(self.manifest["schema"],2)
        self.assertEqual(self.manifest["chunk_namespace"],U.CHUNK_NAMESPACE)
        name=U.chunk_name("f"*64)
        self.assertEqual(L.chunk_asset_url("1.0.0",name),L.BASE+U.CHUNK_NAMESPACE+"1.0.0/"+name)
        for origin,bad in [("../1.0.0",name),("1.0.0","../"+name),("1.0.0",name.replace("f","g",1)),("1.0.0","winchunk-"+"?"*64+".bin")]:
            with self.assertRaises(U.UpdateError):
                L.chunk_asset_url(origin,bad)
        bad=json.loads(self.raw)
        bad["chunk_namespace"]="ma-soeur-la-lune-"
        raw=U.json_bytes(bad)
        with self.assertRaises(U.UpdateError):
            U.authenticate_manifest(raw,self.private.sign(raw),self.pub)
    def test_publication_android_budget_and_conflict(self):
        import publish_verified_windows as P
        stable={"assets":[{"name":"app.apk"}]}
        assets={"app.apk":{"name":"app.apk","size":1}}
        P.android_metadata_gate(stable,assets,{P.ZIP_NAME:(None,1,"f"*64),U.MANIFEST_NAME:(None,1,"a"*64),U.SIGNATURE_NAME:(None,64,"b"*64)})
        with self.assertRaises(U.UpdateError):
            P.android_metadata_gate(stable,{"winchunk-"+("a"*64)+".bin":{}},{})
        with self.assertRaises(U.UpdateError):
            P.android_metadata_gate({"body":"x"*(250*1024)},assets,{})
        with patch.object(P,"get_release",return_value={"tag_name":U.CHUNK_NAMESPACE+"1.0.0","prerelease":False,"draft":False}):
            with self.assertRaises(U.UpdateError):
                P.chunk_release_assets(U.CHUNK_NAMESPACE+"1.0.0")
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
            U.apply_update(self.install,self.raw,self.sig,self.pub,lambda n,s,v:b"x"*s)
        self.assert_old()
        self.assertFalse(any(x.name.startswith(".staging") for x in (self.install/"versions").iterdir()))
    def test_interrupted_fetch_keeps_old(self):
        def fail(n,s,v):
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
    def test_android_only_latest_falls_back_to_windows_release(self):
        tag=L.TAG_PREFIX+"1.1.0"
        windows_assets=[]
        for n,b in ((U.MANIFEST_NAME,self.raw),(U.SIGNATURE_NAME,self.sig)):
            windows_assets.append({"name":n,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+n,"size":len(b),"digest":"sha256:"+U.digest(b)})
        android_only={"draft":False,"prerelease":False,"tag_name":L.TAG_PREFIX+"1.2.0","assets":[]}
        windows={"draft":False,"prerelease":False,"tag_name":tag,"assets":windows_assets}
        with patch.object(L,"bounded_get",side_effect=[L.ReleaseNotFound("index absent"),json.dumps(android_only).encode(),json.dumps([android_only,windows]).encode()]) as fetch:
            self.assertEqual(L.latest_windows_release("1.0.0")[0],"1.1.0")
            self.assertEqual(fetch.call_count,3)
    def test_signed_portable_preflight_and_traversal(self):
        import struct,zipfile
        from package_install import package
        from publish_verified_windows import validate_zip
        launcher=self.root/"launcher.exe"
        pe=bytearray(1024)
        pe[:2]=b"MZ"
        struct.pack_into("<I",pe,60,64)
        pe[64:68]=b"PE\0\0"
        struct.pack_into("<H",pe,68,0x8664)
        launcher.write_bytes(pe)
        (self.new/"MaSoeurLaLune.exe").write_bytes(pe)
        signed=self.root/"signed"
        manifest=U.build_manifest(self.new,signed,"1.1.0",["Preview"],self.pem)
        target=self.root/"signed.zip"
        package(self.new,launcher,target,"1.1.0",{"version":"1.1.0","changes":["Preview"]},True,signed,self.pub)
        raw=(signed/U.MANIFEST_NAME).read_bytes()
        sig=(signed/U.SIGNATURE_NAME).read_bytes()
        validate_zip(target,manifest,raw,sig)
        with zipfile.ZipFile(target,"a") as pack:
            pack.writestr("../escape.txt","do not extract")
        with self.assertRaises(U.UpdateError):
            validate_zip(target,manifest,raw,sig)
    def test_unapproved_cdn(self):
        self.assertTrue(L.cdn_allowed("https://release-assets.githubusercontent.com/github-production-release-asset/123/a0ef5922-c43b-429e-b116-e4a1ea2bfb1c?x=y"))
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

    def test_dedicated_windows_newer_than_android_latest(self):
        def release(tag,n=1):
            assets=[{"name":name,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+name,
                    "size":size,"digest":"sha256:"+hash_} for name,size,hash_ in
                    [(U.MANIFEST_NAME,len(self.raw),U.digest(self.raw)),(U.SIGNATURE_NAME,64,U.digest(self.sig))]]
            return {"draft":False,"prerelease":False,"tag_name":tag,"assets":assets}
        latest=release(L.TAG_PREFIX+"1.1.0")
        win=release(L.windows_stable_tag("1.2.0"))
        lite=release(L.TAG_PREFIX+"1.3.0-lite")
        preview=release(L.WINDOWS_TAG_PREFIX+"1.4.0-preview")
        with patch.object(L,"bounded_get",side_effect=[L.ReleaseNotFound("index absent"),json.dumps(latest).encode(),json.dumps([preview,lite,win,latest]).encode()]):
            self.assertEqual(L.latest_windows_release("1.0.0")[0],"1.2.0")
        self.assertTrue(L.approved_asset_url(win["assets"][0]["browser_download_url"]))
        self.assertIsNone(L.stable_release(preview,"1.0.0"))
        self.assertIsNone(L.stable_release(lite,"1.0.0"))
        self.assertFalse(L.approved_asset_url(L.BASE+L.WINDOWS_TAG_PREFIX+"1.2.0-lite/"+U.MANIFEST_NAME))

    def test_canonical_channel_index_is_small_and_bound_to_exact_stable_tag(self):
        tag=L.windows_stable_tag("1.1.0")
        idx={"schema":1,"version":"1.1.0","tag":tag,"manifest_sha256":U.digest(self.raw),
             "signature_sha256":U.digest(self.sig),"manifest_bytes":len(self.raw),"signature_bytes":64}
        raw=json.dumps(idx).encode()
        release={"draft":False,"prerelease":False,"tag_name":tag,"assets":[
            {"name":n,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+n,
             "size":len(b),"digest":"sha256:"+U.digest(b)}
            for n,b in ((U.MANIFEST_NAME,self.raw),(U.SIGNATURE_NAME,self.sig))]}
        with patch.object(L,"bounded_get",side_effect=[raw,json.dumps(release).encode()]) as fetch:
            self.assertEqual(L.latest_windows_release("1.0.0")[0],"1.1.0")
            self.assertEqual(fetch.call_args_list[0].args,(L.CHANNEL_INDEX_URL,L.MAX_CHANNEL_INDEX))
            self.assertEqual(fetch.call_args_list[1].args,(L.TAG_API+tag,L.MAX_STABLE_RELEASE_JSON))
        with patch.object(L,"bounded_get",return_value=raw) as fetch:
            self.assertIsNone(L.latest_windows_release("1.1.0"))
            self.assertEqual(fetch.call_count,1)
        for change in ({"tag":tag+"/x"},{"schema":True},{"manifest_bytes":0},{"signature_bytes":63},
                       {"manifest_sha256":"A"*64},{"tag":tag+"-preview"},{"extra":1}):
            with patch.object(L,"bounded_get",return_value=json.dumps(dict(idx,**change)).encode()) as fetch:
                with self.assertRaises(U.UpdateError):L.latest_windows_release("1.0.0")
                self.assertEqual(fetch.call_count,1)
        with self.assertRaises(U.UpdateError):L.channel_index(raw[:-1]+b', "schema":1}')
        with self.assertRaises(U.UpdateError):L.channel_index(b"x"*4097)
        with patch.object(L,"bounded_get",side_effect=[json.dumps(dict(idx,manifest_sha256="a"*64)).encode(),json.dumps(release).encode()]):
            with self.assertRaises(U.UpdateError):L.latest_windows_release("1.0.0")
        self.assertTrue(L.approved_stable_tag_api(L.TAG_API+tag))
        for suffix in ("?x=y","/x","-lite","%2f","-preview"):
            self.assertFalse(L.approved_stable_tag_api(L.TAG_API+tag+suffix))

    def test_same_numeric_tag_conflicting_metadata_denied(self):
        tag=L.TAG_PREFIX+"1.1.0"
        def make(tag,digest_):
            return L.stable_release({"draft":False,"prerelease":False,"tag_name":tag,"assets":[
                {"name":n,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+n,
                 "size":64 if n==U.SIGNATURE_NAME else 100,"digest":"sha256:"+digest_}
                for n in (U.MANIFEST_NAME,U.SIGNATURE_NAME)]},"1.0.0")
        old=make(tag,"a"*64); same=make(L.windows_stable_tag("1.1.0"),"a"*64)
        self.assertEqual(L.pick_windows_release(old,same),same)
        with self.assertRaises(U.UpdateError):
            L.pick_windows_release(old,make(L.windows_stable_tag("1.1.0"),"b"*64))

    def test_migrate_launcher_only_and_keep_save(self):
        setup=self.root/"MaSoeurLaLune-Launcher-Setup.exe"
        setup.write_bytes(b"new signed-channel launcher candidate")
        oldlauncher=self.install/L.LAUNCHER_NAME
        oldlauncher.write_bytes(b"old launcher")
        pointer=(self.install/"current.json").read_bytes()
        with self.assertRaises(U.UpdateError):
            L.migrate_launcher(setup,self.install,self.pub)
        self.assertEqual(oldlauncher.read_bytes(),b"old launcher")
        self.assertEqual(L.migrate_launcher(setup,self.install,self.pub,launcher_lock_held=True),"1.0.0")
        self.assertEqual(oldlauncher.read_bytes(),setup.read_bytes())
        self.assertEqual((self.install/"MaSoeurLaLuneLauncher.offline.exe").read_bytes(),b"old launcher")
        self.assertEqual((self.install/"current.json").read_bytes(),pointer)
        self.assertEqual(self.save.read_text(),"progress remains")
        self.assertEqual(L.migrate_launcher(setup,self.install,self.pub,launcher_lock_held=True),"1.0.0")
        self.assertEqual((self.install/"MaSoeurLaLuneLauncher.offline.exe").read_bytes(),b"old launcher")

    def test_migration_refuses_tampered_install_and_unrelated_backup(self):
        setup=self.root/"launcher.exe"; setup.write_bytes(b"new")
        old=self.install/L.LAUNCHER_NAME; old.write_bytes(b"old")
        backup=self.install/"MaSoeurLaLuneLauncher.offline.exe"; backup.write_bytes(b"unrelated")
        with self.assertRaises(U.UpdateError):
            L.migrate_launcher(setup,self.install,self.pub,launcher_lock_held=True)
        self.assertEqual(backup.read_bytes(),b"unrelated"); self.assertEqual(old.read_bytes(),b"old")
        backup.unlink()
        (self.old/"MaSoeurLaLune.pck").write_bytes(b"tampered")
        with self.assertRaises(U.UpdateError):
            L.migrate_launcher(setup,self.install,self.pub,launcher_lock_held=True)
        self.assertEqual(old.read_bytes(),b"old"); self.assertFalse(backup.exists())

    def test_no_forced_download_despite_legacy_settings(self):
        (self.install/"launcher-settings.json").write_text(json.dumps({"automatic_checks":True,"automatic_downloads":True,"allow_metered_or_unknown":True}))
        settings=L.load_launcher_settings(self.install)
        self.assertTrue(settings["automatic_checks"])
        self.assertFalse(settings["automatic_downloads"])
        self.assertFalse(settings["allow_metered_or_unknown"])
        plan=U.plan_update(self.install,self.raw,self.sig,self.pub)
        with patch.object(L.sys.stdin,"isatty",return_value=True), patch("builtins.input",return_value=""):
            self.assertFalse(L.approve_download(plan,settings,True))
        with patch.object(L.sys.stdin,"isatty",return_value=True), patch("builtins.input",return_value="y"):
            self.assertTrue(L.approve_download(plan,settings,True))

    def test_recover_signed_offline_package_and_bootstrap_exact(self):
        import struct, hashlib, zipfile
        from cryptography.hazmat.primitives.serialization import load_pem_public_key,Encoding,PublicFormat
        from package_install import package
        from recover_signed_offline import recover
        from publish_verified_windows import validate_bootstrap_launcher
        pe=bytearray(1024); pe[:2]=b"MZ"
        struct.pack_into("<I",pe,60,64);pe[64:68]=b"PE\0\0";struct.pack_into("<H",pe,68,0x8664)
        launcher=self.root/L.SETUP_NAME; launcher.write_bytes(pe)
        (self.new/"MaSoeurLaLune.exe").write_bytes(pe)
        signed=self.root/"recover-meta"
        manifest=U.build_manifest(self.new,signed,"1.1.0",["Update"],self.pem)
        target=self.root/"recover.zip"
        package(self.new,launcher,target,"1.1.0",{"version":"1.1.0","changes":["Update"]},True,signed,self.pub)
        fingerprint=hashlib.sha256(load_pem_public_key(self.pub).public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()
        recovered=self.root/"recovered-game"; chunks=self.root/"recovered-chunks"
        result=recover(target,recovered,chunks,self.pub,"1.1.0",target.stat().st_size,U.file_hash(target),expected_fingerprint=fingerprint)
        self.assertTrue(U.verified_folder(recovered,manifest))
        for p in signed.iterdir():
            self.assertEqual(p.read_bytes(),(chunks/p.name).read_bytes())
        self.assertGreater(result["unique_chunks"],0)
        validate_bootstrap_launcher(target,launcher)
        launcher.write_bytes(pe+b"altered")
        with self.assertRaises(U.UpdateError):
            validate_bootstrap_launcher(target,launcher)
        with self.assertRaises(U.UpdateError):
            recover(target,self.root/"badgame",self.root/"badchunks",self.pub,"1.1.0",target.stat().st_size,"a"*64,expected_fingerprint=fingerprint)
        with zipfile.ZipFile(target,"a") as pack:
            pack.writestr("../unowned.txt","reject")
        with self.assertRaises(U.UpdateError):
            recover(target,self.root/"badgame2",self.root/"badchunks2",self.pub,"1.1.0",target.stat().st_size,U.file_hash(target),expected_fingerprint=fingerprint)

if __name__=="__main__":
    unittest.main()
