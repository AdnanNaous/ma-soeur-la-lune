import hashlib,json,pathlib,tempfile,unittest,zipfile
from verify_webp_cache_apk import verify
class TestWebpCache(unittest.TestCase):
    def test_exact_cache(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)
            data=b"GST2sample"
            m={"engine":"4.6.3.stable","files_checked":1,"saving_bytes":123,"entries":[{"source":"res://tex/load_a.webp","cache":"res://.godot/imported/load_a.webp-hash.ctex","after_bytes":len(data),"cache_sha256":hashlib.sha256(data).hexdigest()}]}
            manifest=p/"manifest.json";manifest.write_text(json.dumps(m))
            apk=p/"test.apk"
            cache="assets/.godot/imported/load_a.webp-hash.ctex"
            with zipfile.ZipFile(apk,"w") as z:
                z.writestr(cache,data);z.writestr("assets/tex/load_a.webp.import",'path="res://.godot/imported/load_a.webp-hash.ctex"\n')
            self.assertEqual(verify(apk,manifest),{"files_verified":1,"saving_bytes":123})
            with zipfile.ZipFile(apk,"w") as z:
                z.writestr(cache,b"other data");z.writestr("assets/tex/load_a.webp.import",'path="res://.godot/imported/load_a.webp-hash.ctex"\n')
            with self.assertRaises(ValueError):verify(apk,manifest)
            with zipfile.ZipFile(apk,"w") as z:
                z.writestr(cache,data);z.writestr("assets/tex/load_a.webp.import",'path="res://.godot/imported/load_a.webp-hash.ctex"\n');z.writestr("assets/tex/load_a.webp",b"raw")
            with self.assertRaises(ValueError):verify(apk,manifest)
if __name__=="__main__":unittest.main()
