import hashlib,json,pathlib,random,struct,sys,tempfile,unittest,zipfile
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"release"))
from apk_delta import build,apply,digest,HEADER,DATA,COPY,MAGIC
def fixture(root):
    payload=random.Random(42).randbytes(1<<20)
    for name,new in (("old.apk",False),("new.apk",True)):
        with zipfile.ZipFile(root/name,"w",zipfile.ZIP_DEFLATED) as z:
            if new:z.writestr("manifest.txt",b"new content")
            z.writestr("assets/base.dat",payload)
            if not new:z.writestr("manifest.txt",b"old content")
            z.writestr("signature-fixture.txt",b"new signature" if new else b"old signature")
    meta=build(root/"old.apk",root/"new.apk",root/"delta.msld")
    (root/"delta.json").write_text(json.dumps(meta))
    return meta
class DeltaTest(unittest.TestCase):
    def test_reconstruct(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d);m=fixture(p)
            self.assertLess(m["patch_bytes"],m["target_bytes"]//100)
            apply(p/"old.apk",p/"delta.msld",p/"rebuilt.apk",m["patch_sha256"],m["target_sha256"])
            self.assertEqual(digest(p/"rebuilt.apk"),digest(p/"new.apk"))
            self.assertEqual((p/"rebuilt.apk").read_bytes(),(p/"new.apk").read_bytes())
            with self.assertRaises(FileExistsError):apply(p/"old.apk",p/"delta.msld",p/"rebuilt.apk",m["patch_sha256"],m["target_sha256"])
    def test_corrupt_and_wrong_base(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d);m=fixture(p)
            with self.assertRaises(ValueError):apply(p/"new.apk",p/"delta.msld",p/"bad.apk",m["patch_sha256"],m["target_sha256"])
            original=(p/"delta.msld").read_bytes()
            for b in (original+b"junk",original[:-1],original[:HEADER.size]+b"\xff"+original[HEADER.size+1:]):
                (p/"bad.delta").write_bytes(b)
                with self.assertRaises(ValueError):apply(p/"old.apk",p/"bad.delta",p/"bad.apk",digest(p/"bad.delta").hex(),m["target_sha256"])
                self.assertFalse((p/"bad.apk").exists())
                self.assertFalse((p/"bad.apk.partial").exists())
    def test_unhelpful_patch(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)
            for n,seed in (("old.apk",1),("new.apk",2)):
                with zipfile.ZipFile(p/n,"w") as z:z.writestr("data",random.Random(seed).randbytes(100000))
            with self.assertRaises(ValueError):build(p/"old.apk",p/"new.apk",p/"delta.msld")
            self.assertFalse((p/"delta.msld").exists())
            self.assertFalse((p/"delta.msld.partial").exists())
if __name__=="__main__":
    if len(sys.argv)==3 and sys.argv[1]=="--fixture":
        root=pathlib.Path(sys.argv[2]);root.mkdir(parents=True,exist_ok=True);print(json.dumps(fixture(root)))
    else:unittest.main()
