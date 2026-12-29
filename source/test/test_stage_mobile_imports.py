from pathlib import Path
import tempfile
import unittest
from stage_mobile_imports import stage, BACKGROUND, stage_webp, stage_set3, SET_NAMES, stage_environment_maps, stage_npcs, SMALL_NPC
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
    def test_webp_only(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d); (p/"tex").mkdir()
            art=p/"tex/load_test_0.webp"; art.write_bytes(b"authored artwork")
            cfg=art.with_suffix(".webp.import")
            cfg.write_text('[remap]\nimporter="texture"\n[params]\ncompress/mode=2\nmipmaps/generate=true\ndetect_3d/compress_to=1\nprocess/size_limit=0\n')
            self.assertEqual(stage_webp(p),1)
            for expected in ("compress/mode=0","mipmaps/generate=false","detect_3d/compress_to=0","process/size_limit=0"):
                self.assertIn(expected,cfg.read_text())
            self.assertEqual(art.read_bytes(),b"authored artwork")
    def test_exact_baked_set_allowlist(self):
        import struct
        from stage_mobile_imports import webp_size
        with tempfile.TemporaryDirectory() as d:
            p=Path(d); (p/"set").mkdir()
            cfg='[remap]\nimporter="texture"\n[params]\nprocess/size_limit=0\n'
            def webp(w,h):
                x=(w-1).to_bytes(3,"little")+(h-1).to_bytes(3,"little")
                return b"RIFF"+struct.pack("<I",22)+b"WEBPVP8X"+struct.pack("<I",10)+b"\0"*4+x
            for name,size in SET_NAMES.items():
                path=p/"set"/name;path.write_bytes(webp(size,size))
                path.with_suffix(".webp.import").write_text(cfg)
            unknown=p/"set/unknown_c_12345678.webp"
            unknown.write_bytes(webp(4096,4096))
            unknown.with_suffix(".webp.import").write_text(cfg)
            rows=stage_set3(p)
            self.assertEqual(len(rows),21)
            for name,size in SET_NAMES.items():
                path=p/"set"/name
                self.assertEqual(webp_size(path),(size,size))
                self.assertIn(f"process/size_limit={size//2}",path.with_suffix(".webp.import").read_text())
                self.assertEqual(rows["res://set/"+name]["logical"],[size,size])
            self.assertEqual(unknown.with_suffix(".webp.import").read_text(),cfg)
            self.assertEqual(rows,stage_set3(p))
    def test_environment_allowlist(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d); (p/"tex").mkdir(); (p/"tex3").mkdir()
            cfg='[remap]\nimporter="texture"\n[params]\nprocess/size_limit=0\n'
            for name in ("fir_a_n","tree_a_n","ch_keeper_n","puzzle_n"):
                q=p/"tex"/(name+".png");q.write_bytes(png(2048,2048));q.with_suffix(".png.import").write_text(cfg)
            for name in ("castle_wall_slates_n","castle_wall_slates_r","castle_wall_slates_d","puzzle_n"):
                q=p/"tex3"/(name+".jpg");q.write_bytes(b"authored");q.with_suffix(".jpg.import").write_text(cfg)
            rows=stage_environment_maps(p)
            self.assertEqual(set(rows),{"tex/fir_a_n.png","tex/tree_a_n.png","tex3/castle_wall_slates_n.jpg","tex3/castle_wall_slates_r.jpg","tex3/castle_wall_slates_d.jpg"})
            self.assertEqual((p/"tex/ch_keeper_n.png.import").read_text(),cfg)
            self.assertEqual((p/"tex3/puzzle_n.jpg.import").read_text(),cfg)
    def test_second_stage_small_actor_only(self):
        import json
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/"tex").mkdir();(p/"data").mkdir()
            original='[remap]\nimporter="texture"\n[params]\nprocess/size_limit=0\n'
            for name in (*sorted(SMALL_NPC),"ch_margaux","ch_keeper"):
                wh=(8192,4096) if name=="ch_keeper" else (2560,2048)
                (p/"data"/(name+".json")).write_text(json.dumps({"anims":{"idle":{"f":[[0,0,128,128,0,0]]}}}))
                for suffix,dim in (("",wh),("_n",tuple(n//2 for n in wh))):
                    q=p/"tex"/(name+suffix+".png");q.write_bytes(png(*dim));q.with_suffix(".png.import").write_text(original)
            first=stage_npcs(p)
            self.assertEqual(set(first),{"ch_keeper","ch_keeper_n"})
            second=stage_npcs(p,True)
            self.assertEqual(set(second),{"ch_keeper","ch_keeper_n"} | {n+s for n in SMALL_NPC for s in ("","_n")})
            for suffix in ("","_n"):
                q=p/"tex"/("ch_margaux"+suffix+".png.import");self.assertEqual(q.read_text(),original)
            self.assertEqual(second,stage_npcs(p,True))
    def test_second_stage_normal_only(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/"tex").mkdir()
            cfg='[remap]\nimporter="texture"\n[params]\nprocess/size_limit=0\n'
            for n in ("wallcrypt_n","wallcrypt","gate_n","ch_margaux_n"):
                q=p/"tex"/(n+".png");q.write_bytes(png(2048,2048));q.with_suffix(".png.import").write_text(cfg)
            self.assertEqual(stage_environment_maps(p),{})
            got=stage_environment_maps(p,True)
            self.assertEqual(set(got),{"tex/wallcrypt_n.png"})
            for n in ("wallcrypt","gate_n","ch_margaux_n"):
                self.assertEqual((p/"tex"/(n+".png.import")).read_text(),cfg)
if __name__=="__main__": unittest.main()
