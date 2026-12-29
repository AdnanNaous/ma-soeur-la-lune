import contextlib,io,pathlib,tempfile,unittest
from PIL import Image, ImageDraw
from compare_second_stage_scenes import compare,POINTS
class CompareSceneTest(unittest.TestCase):
    def test_pair_coverage_and_blank_guard(self):
        with tempfile.TemporaryDirectory() as d:
            root=pathlib.Path(d);a=root/'a';b=root/'b';out=root/'out';a.mkdir();b.mkdir()
            im=Image.new('RGB',(640,360),(12,15,23));ImageDraw.Draw(im).rectangle((80,80,480,280),fill=(80,65,48))
            for p in POINTS:
                name='at_'+p.replace(':','_')+'.png'
                im.save(a/name);im.save(b/name)
            with contextlib.redirect_stdout(io.StringIO()):
                compare(a,b,out)
            self.assertEqual(len(list((out/'baseline').glob('*.png'))),20)
            self.assertEqual(len(list((out/'compact').glob('*.png'))),20)
            self.assertEqual((out/'baseline'/('at_'+POINTS[0].replace(':','_')+'.png')).read_bytes(),(a/('at_'+POINTS[0].replace(':','_')+'.png')).read_bytes())
            name='at_'+POINTS[0].replace(':','_')+'.png'
            Image.new('RGB',(640,360)).save(b/name)
            with self.assertRaisesRegex(ValueError,'blank compact'):
                compare(a,b,out)
if __name__=='__main__':unittest.main()
