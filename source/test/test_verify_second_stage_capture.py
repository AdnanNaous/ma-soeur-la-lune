import pathlib,tempfile,unittest
from PIL import Image
from compare_second_stage_scenes import POINTS
from verify_second_stage_capture import validate
class CaptureTest(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.root=pathlib.Path(self.temp.name)
        self.log=self.root/'areas.log';self.lines=[]
        for i,p in enumerate(POINTS):
            name='at_'+p.replace(':','_');d=self.root/f'chunk-{i//5}';d.mkdir(exist_ok=True)
            Image.new('RGB',(640,360),(10,20,30)).save(d/(name+'.png'))
            self.lines.extend([f'SHOT {name} draws=25 vram=1',f'SCENE_PROOF {name} zone=wood quality=4 room=ready stream=ready width=640 height=360 draws=25'])
        self.write()
    def tearDown(self):self.temp.cleanup()
    def write(self):self.log.write_text('\n'.join(self.lines)+'\n')
    def test_exact_20(self):validate(self.root)
    def test_missing_readiness(self):
        self.lines.pop();self.write()
        with self.assertRaisesRegex(ValueError,'readiness'):validate(self.root)
    def test_duplicate_report(self):
        self.lines.append(self.lines[0]);self.write()
        with self.assertRaisesRegex(ValueError,'draw reports'):validate(self.root)
    def test_missing_png(self):
        next(self.root.rglob('at_*.png')).unlink()
        with self.assertRaisesRegex(ValueError,'screenshot'):validate(self.root)
    def test_wrong_dimensions(self):
        Image.new('RGB',(641,360)).save(next(self.root.rglob('at_*.png')))
        with self.assertRaisesRegex(ValueError,'dimensions'):validate(self.root)
if __name__=='__main__':unittest.main()
