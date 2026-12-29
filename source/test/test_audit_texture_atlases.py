import json
from pathlib import Path
import struct
import tempfile
import unittest
from audit_texture_atlases import audit

def png(w,h):
    return b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR"+struct.pack(">II",w,h)

class AtlasTest(unittest.TestCase):
    def test_pages_and_bounds(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            (p/"data").mkdir()
            (p/"tex").mkdir()
            for name,dims in [("ch_test",(128,256)),("ch_test_p1",(256,128))]:
                for suffix in ("","_n"):
                    (p/"tex"/(name+suffix+".png")).write_bytes(png(*dims))
            j={"pages":2,"anims":{"idle":{"f":[[0,0,128,256,0,0],[128,0,128,128,0,0,1]]}}}
            path=p/"data/ch_test.json"
            path.write_text(json.dumps(j))
            self.assertEqual(audit(p)[0]["frames"],2)
            j["anims"]["idle"]["f"][1][0]=129
            path.write_text(json.dumps(j))
            with self.assertRaisesRegex(ValueError,"outside"): audit(p)
            j["anims"]["idle"]["f"][1][0]=128
            j["anims"]["idle"]["f"][1][6]=2
            path.write_text(json.dumps(j))
            with self.assertRaisesRegex(ValueError,"invalid page"): audit(p)
            j["anims"]["idle"]["f"][1][6]=1
            path.write_text(json.dumps(j))
            (p/"tex/ch_test_p1_n.png").write_bytes(png(128,64))
            self.assertEqual(audit(p)[0]["normal_dimension_mismatches"][0]["normal"],(128,64))
            (p/"tex/ch_test_p1_n.png").write_bytes(png(128,65))
            with self.assertRaisesRegex(ValueError,"normal atlas must match"): audit(p)

if __name__ == "__main__":
    unittest.main()
