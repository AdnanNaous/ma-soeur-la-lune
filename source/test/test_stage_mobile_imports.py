from pathlib import Path
import tempfile
import unittest
from stage_mobile_imports import stage, BACKGROUND
from test_audit_texture_atlases import png
class StageTest(unittest.TestCase):
    def test_allowlist_only(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d); (p/"tex").mkdir(); (p/"data").mkdir()
            original='[remap]\nimporter="texture"\n[params]\nprocess/size_limit=0\n'
            for name in (*BACKGROUND,"ch_keeper","gate_door","conif_a_n"):
                path=p/"tex"/(name+".png")
                path.write_bytes(png(2048,1024))
                path.with_suffix(".png.import").write_text(original)
            rows=stage(p)
            self.assertEqual(set(rows),BACKGROUND)
            for name in BACKGROUND:
                self.assertIn("process/size_limit=1024",(p/"tex"/(name+".png.import")).read_text())
            self.assertIn("process/size_limit=512",(p/"tex/conif_a_n.png.import").read_text())
            for name in ("ch_keeper","gate_door"):
                self.assertEqual((p/"tex"/(name+".png.import")).read_text(),original)
            self.assertEqual((p/"tex/mount.png").read_bytes(),png(2048,1024))
            self.assertEqual(rows,stage(p))
if __name__=="__main__": unittest.main()
