import pathlib,sys,unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from prepare_edition_delta import asset_name,version_tuple,CODE_LIMIT
class NameTests(unittest.TestCase):
    def test_names(self):
        h="a"*64
        self.assertEqual(asset_name("full","4.2.1",138,h),"MaSoeurLaLune-from-4.2.1-vc138-base-"+h+".msld")
        self.assertEqual(asset_name("lite","4.2.1",138,h),"MaSoeurLaLune-Lite-from-4.2.1-vc138-base-"+h+".msld")
        self.assertNotEqual(asset_name("lite","4.2.1",138,h),asset_name("lite","4.2.1",138,"b"*64))
    def test_reject_bad(self):
        for row in [("x","4.2.1",138,"a"*64),("full","4.02.1",138,"a"*64),("lite","4.2.1-rc1",138,"a"*64),("full","4.2.1",0,"a"*64),("full","4.2.1",CODE_LIMIT+1,"a"*64),("lite","4.2.1",True,"a"*64),("lite","4.2.1",138,"A"*64),("lite","4.2.1",138,"a"*63),("full","../4.2.1",138,"a"*64)]:
            with self.assertRaises(ValueError): asset_name(*row)
    def test_semver(self):
        self.assertGreater(version_tuple("4.10.0"),version_tuple("4.2.9"))
        for v in ("4.2","04.2.1","4.2.1\n","4.2.1-preview"):
            with self.assertRaises(ValueError): version_tuple(v)
if __name__=="__main__": unittest.main()
