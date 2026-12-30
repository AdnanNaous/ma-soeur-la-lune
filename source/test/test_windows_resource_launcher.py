"""End-to-end launcher selection using public RFC8032 test-vector only."""
from pathlib import Path
import copy,json,sys,unittest
from unittest.mock import patch
import test_windows_pck_delta as fixture
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"windows"))
import launcher as L
import update_core as U
import pck_delta as D

class ResourceLauncher(unittest.TestCase):
    def setUp(self):
        self.f=fixture.PckDelta(methodName="test_exact_reordered_update_and_rollback")
        self.f.setUp()
        self.target="1.1.0"; self.active="1.0.0"
        self.tag=L.TAG_PREFIX+self.target; self.patch_tag=D.release_tag(self.active,self.target)
        self.routes={};self.calls=[]
        def asset(tag,name,path):
            raw=path.read_bytes()
            url=L.BASE+tag+"/"+name
            self.routes[url]=raw
            return {"name":name,"state":"uploaded","browser_download_url":url,"size":len(raw),"digest":"sha256:"+U.digest(raw)}
        self.stable={"tag_name":self.tag,"draft":False,"prerelease":False,"assets":[asset(self.tag,n,self.f.tm/n) for n in (U.MANIFEST_NAME,U.SIGNATURE_NAME)]}
        self.stable["assets"].append({"name":L.FULL_ZIP_NAME,"state":"uploaded","browser_download_url":L.BASE+self.tag+"/"+L.FULL_ZIP_NAME,"size":2000000,"digest":"sha256:"+"a"*64})
        self.patch={"tag_name":self.patch_tag,"draft":False,"prerelease":True,"assets":[asset(self.patch_tag,p.name,p) for p in sorted(self.f.rm.iterdir())]}
        for p in self.f.tm.glob("winchunk-*.bin"):asset(U.CHUNK_NAMESPACE+self.target,p.name,p)
        self.patch_api=L.patch_release_api(self.active,self.target)
        self.set_metadata()
    def set_metadata(self):
        self.routes[L.API]=json.dumps(self.stable).encode()
        self.routes[L.LIST_API+"1"]=json.dumps([self.stable]).encode()
        self.routes[self.patch_api]=json.dumps(self.patch).encode()
    def tearDown(self):self.f.tearDown()
    def transport(self,url,max_size,*,asset=False,exact=None):
        self.calls.append(url)
        if url==L.CHANNEL_INDEX_URL:
            raise L.ReleaseNotFound("fixture index absent")
        if url==self.patch_api and url not in self.routes:
            raise L.ReleaseNotFound("fixture absent")
        self.assertTrue(L.approved_asset_url(url) if asset else url==L.API or url==L.LIST_API+"1" or L.approved_patch_api(url))
        raw=self.routes[url]
        self.assertLessEqual(len(raw),max_size)
        if exact is not None:self.assertEqual(len(raw),exact)
        return raw
    def update(self,approve=True,**kw):
        with patch.object(L,"bounded_get",side_effect=self.transport), patch.object(L,"approve_download",return_value=approve) as consent:
            result=L.check_and_update(self.f.install,self.f.pub,L.DEFAULT_SETTINGS,resource_enabled=kw.pop("resource_enabled",True),launcher_lock_held=kw.pop("launcher_lock_held",True),**kw)
            return result,consent
    def payload_calls(self):return [x for x in self.calls if "/winpck-" in x or "/winchunk-" in x]
    def assert_old(self):self.f.assert_old()
    def test_resource_selection_exact_bytes_restart_and_rollback(self):
        result,consent=self.update()
        self.assertLess(result["downloaded"],2000)
        plan=consent.call_args.args[0]
        self.assertEqual(result["downloaded"],plan["missing_bytes"])
        self.assertTrue(consent.call_args.kwargs["force_fresh"])
        self.assertTrue(consent.call_args.kwargs["resource"])
        self.assertEqual(sum(len(self.routes[x]) for x in self.payload_calls()),result["downloaded"])
        self.assertTrue(any("/winpck-" in x for x in self.calls))
        self.assertEqual(L.verified_game_path(self.f.install,self.f.pub)[0],"1.1.0")
        self.assertEqual((self.f.install/"versions"/"1.1.0"/D.PCK).read_bytes(),(self.f.target/D.PCK).read_bytes())
        # A launch/restart resolves only the fully authenticated active file.
        self.assertEqual(L.verified_game_path(self.f.install,self.f.pub)[1].parent.name,"1.1.0")
        U.rollback(self.f.install,self.f.pub)
        self.assertEqual(L.verified_game_path(self.f.install,self.f.pub)[0],"1.0.0")
        self.assert_old()
    def test_resource_decline_never_falls_back(self):
        result,consent=self.update(False)
        self.assertIsNone(result);self.assertTrue(consent.call_args.kwargs["resource"]);self.assertEqual(self.payload_calls(),[]);self.assert_old()
    def test_absent_recipe_fixed_fallback_requires_fresh_consent(self):
        del self.routes[self.patch_api]
        result,consent=self.update(False)
        self.assertIsNone(result);self.assertTrue(consent.call_args.kwargs["force_fresh"]);self.assertNotIn("resource",consent.call_args.kwargs);self.assertEqual(self.payload_calls(),[]);self.assert_old()
        result,_=self.update(True)
        self.assertTrue(any("/winchunk-" in x for x in self.payload_calls()))
        self.assertGreater(result["downloaded"],100000)
        self.assertEqual(L.verified_game_path(self.f.install,self.f.pub)[0],"1.1.0")
    def test_fixed_payload_larger_than_full_zip_never_downloads(self):
        self.stable["assets"][-1]["size"]=100
        self.set_metadata()
        del self.routes[self.patch_api]
        result,consent=self.update(True)
        self.assertIsNone(result)
        consent.assert_not_called()
        self.assertEqual(self.payload_calls(),[])
        self.assert_old()
    def test_resource_payload_larger_than_full_zip_never_downloads(self):
        self.stable["assets"][-1]["size"]=1
        self.set_metadata()
        result,consent=self.update(True)
        self.assertIsNone(result)
        consent.assert_not_called()
        self.assertEqual(self.payload_calls(),[])
        self.assert_old()
    def test_resource_gate_inactive_does_not_discover(self):
        result,consent=self.update(False,resource_enabled=False)
        self.assertIsNone(result);self.assertNotIn(self.patch_api,self.calls);self.assertEqual(self.payload_calls(),[])
    def test_explicit_fixed_override_requires_fresh_consent(self):
        result,consent=self.update(False,force_fixed=True)
        self.assertIsNone(result);self.assertNotIn(self.patch_api,self.calls);self.assertTrue(consent.call_args.kwargs["force_fresh"])
    def test_tampered_signature_never_payload_or_fallback(self):
        asset=next(a for a in self.patch["assets"] if a["name"]==D.SIGNATURE_NAME)
        self.routes[asset["browser_download_url"]]=b"x"*64
        asset["digest"]="sha256:"+U.digest(b"x"*64);self.set_metadata()
        with self.assertRaises(U.UpdateError):self.update()
        self.assertEqual(self.payload_calls(),[]);self.assert_old()
    def test_wrong_release_prerelease_and_extra_asset_denied(self):
        for mutator in (lambda v:v.__setitem__("prerelease",False),lambda v:v["assets"].append(copy.deepcopy(v["assets"][0]))):
            base=copy.deepcopy(self.patch);mutator(self.patch);self.set_metadata()
            with self.assertRaises(U.UpdateError):self.update()
            self.patch=base;self.set_metadata()
        self.assertEqual(self.payload_calls(),[]);self.assert_old()
    def test_wrong_remote_literal_declared_length_denied(self):
        literal=next(a for a in self.patch["assets"] if a["name"].startswith("winpck-"))
        literal["size"]+=1;self.set_metadata()
        with self.assertRaises(U.UpdateError):self.update()
        self.assertEqual(self.payload_calls(),[]);self.assert_old()
    def test_unsigned_or_changed_installed_base_no_network(self):
        meta=self.f.install/"manifests"/"1.0.0.sig"
        meta.unlink()
        with self.assertRaises(U.UpdateError):self.update()
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_lock_required_no_network(self):
        with self.assertRaises(U.UpdateError):self.update(launcher_lock_held=False)
        self.assertEqual(self.calls,[]);self.assert_old()
    def test_signed_canonical_names_strict_url(self):
        valid=L.literal_asset_url(self.active,self.target,"winpck-"+"a"*64+".bin")
        self.assertTrue(L.approved_asset_url(valid))
        self.assertTrue(L.approved_patch_api(self.patch_api))
        for url in (valid+"?x=1",valid.replace("github.com","github.com.evil.test"),valid.replace("winpck-","../"),valid.replace("winpck-","%77inpck-"),valid.replace("1.1.0","1.0.0"),valid.replace("a"*64,"g"*64)):
            self.assertFalse(L.approved_asset_url(url))
        self.assertFalse(L.approved_patch_api(self.patch_api+"?x=1"))
        self.assertFalse(L.approved_patch_api(self.patch_api.replace("1.1.0","1.0.0")))
    def test_network_boundary_one_redirect_and_exact_bytes(self):
        from email.message import Message
        from urllib.error import HTTPError
        from io import BytesIO
        from unittest.mock import MagicMock
        url=L.literal_asset_url(self.active,self.target,"winpck-"+"a"*64+".bin")
        cdn="https://"+L.CDN+"/github-production-release-asset/123/a0ef5922-c43b-429e-b116-e4a1ea2bfb1c?token=test"
        def redirect(target):
            header=Message();header.add_header("Location",target)
            return HTTPError(url,302,"redirect",header,None)
        class Response(BytesIO):
            status=200
            def __init__(self,data,length):
                super().__init__(data);self.headers=Message();self.headers.add_header("Content-Length",str(length))
        opener=MagicMock();opener.open.side_effect=[redirect(cdn),Response(b"abc",3)]
        with patch.object(L.urllib.request,"build_opener",return_value=opener):
            self.assertEqual(L.bounded_get(url,3,asset=True,exact=3),b"abc")
        self.assertEqual(opener.open.call_count,2)
        for bad in ("https://evil.example/a",cdn.replace("/123/","/../"),cdn.replace(L.CDN,L.CDN+".evil.test")):
            opener=MagicMock();opener.open.side_effect=redirect(bad)
            with patch.object(L.urllib.request,"build_opener",return_value=opener),self.assertRaises(U.UpdateError):
                L.bounded_get(url,3,asset=True,exact=3)
            self.assertEqual(opener.open.call_count,1)
        opener=MagicMock();opener.open.side_effect=[redirect(cdn),redirect(cdn)]
        with patch.object(L.urllib.request,"build_opener",return_value=opener),self.assertRaises(HTTPError):
            L.bounded_get(url,3,asset=True,exact=3)
        self.assertEqual(opener.open.call_count,2)
        opener=MagicMock();opener.open.return_value=Response(b"abcd",3)
        with patch.object(L.urllib.request,"build_opener",return_value=opener),self.assertRaises(U.UpdateError):
            L.bounded_get(url,3,asset=True,exact=3)
    def test_network_boundary_only_canonical_404_means_patch_absent(self):
        from email.message import Message
        from urllib.error import HTTPError
        from unittest.mock import MagicMock
        opener=MagicMock();opener.open.side_effect=HTTPError(self.patch_api,404,"missing",Message(),None)
        with patch.object(L.urllib.request,"build_opener",return_value=opener),self.assertRaises(L.ReleaseNotFound):
            L.bounded_get(self.patch_api,L.MAX_RELEASE_JSON)
        opener=MagicMock();opener.open.side_effect=HTTPError(self.patch_api,500,"server error",Message(),None)
        with patch.object(L.urllib.request,"build_opener",return_value=opener),self.assertRaises(U.UpdateError) as ctx:
            L.bounded_get(self.patch_api,L.MAX_RELEASE_JSON)
        self.assertNotIsInstance(ctx.exception,L.ReleaseNotFound)
    def test_archive_staging_requires_exact_signed_pck(self):
        import zipfile
        from prepare_pck_recipe_inputs import stage
        prefix="MaSoeurLaLune/"
        path=self.f.root/"base.zip"
        with zipfile.ZipFile(path,"x") as z:
            z.writestr(prefix+"MaSoeurLaLuneLauncher.exe",b"never execute")
            z.writestr(prefix+"READ ME.txt",b"fixture")
            z.writestr(prefix+"current.json",U.json_bytes({"active":self.active,"previous":None}))
            z.writestr(prefix+"manifests/"+self.active+".json",self.f.br)
            z.writestr(prefix+"manifests/"+self.active+".sig",self.f.bs)
            for p in self.f.base.iterdir():z.write(p,prefix+"versions/"+self.active+"/"+p.name)
        output=self.f.root/"verified"
        stage(path,self.active,output,self.f.pub)
        self.assertEqual((output/D.PCK).read_bytes(),(self.f.base/D.PCK).read_bytes())
        self.assertEqual(set(x.name for x in output.iterdir()),{D.PCK,U.MANIFEST_NAME,U.SIGNATURE_NAME})
        with zipfile.ZipFile(path,"a") as z:z.writestr("../escape",b"unsafe")
        with self.assertRaises(U.UpdateError):stage(path,self.active,self.f.root/"rejected",self.f.pub)
        self.assertFalse((self.f.root/"rejected").exists())
    def test_unsigned_archive_cannot_generate_recipe(self):
        import zipfile
        from prepare_pck_recipe_inputs import stage
        path=self.f.root/"legacy.zip"
        with zipfile.ZipFile(path,"x") as z:z.write(self.f.base/D.PCK,D.PCK)
        with self.assertRaises(U.UpdateError):stage(path,self.active,self.f.root/"legacy-rejected",self.f.pub)
        self.assertFalse((self.f.root/"legacy-rejected").exists())
    def test_interruption_no_silent_fallback(self):
        initial=self.transport
        def fail(url,*args,**kw):
            if "/winpck-" in url:raise OSError("connection interrupted")
            return initial(url,*args,**kw)
        self.transport=fail
        with self.assertRaises(OSError):self.update()
        self.assertFalse(any("/winchunk-" in x for x in self.calls));self.assert_old()

    def test_resource_publication_preflight_exact_signed_asset_set(self):
        import hashlib
        from cryptography.hazmat.primitives.serialization import load_pem_public_key,Encoding,PublicFormat
        from publish_verified_windows_resource import preflight_resource
        fp=hashlib.sha256(load_pem_public_key(self.f.pub).public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()
        result=preflight_resource(self.f.rm,self.f.bm,self.f.tm,self.f.pub,expected_fingerprint=fp)
        self.assertEqual(result[1]["version"],"1.0.0")
        self.assertEqual(result[2]["version"],"1.1.0")
        self.assertEqual(set(result[3]),{p.name for p in self.f.rm.iterdir()})
        extra=self.f.rm/"unrelated.bin"; extra.write_bytes(b"x")
        with self.assertRaises(U.UpdateError):
            preflight_resource(self.f.rm,self.f.bm,self.f.tm,self.f.pub,expected_fingerprint=fp)

if __name__=="__main__":unittest.main()
