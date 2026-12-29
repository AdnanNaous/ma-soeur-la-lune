import json
from pathlib import Path
import struct
import tempfile
import unittest
from check_compact_imports import check_header, verify, chain_bytes, verify_second_normals
from test_audit_texture_atlases import png

def header(logical, real, fmt, mode=0, mips=0):
    h=bytearray(52);h[:4]=b"GST2"
    struct.pack_into("<II",h,8,*logical)
    struct.pack_into("<I",h,36,mode)
    struct.pack_into("<HH",h,40,*real)
    struct.pack_into("<II",h,44,mips,fmt)
    return bytes(h)

def entry(physical):
    return {"physical":list(physical),"logical":[n*2 for n in physical]}

class CompactImportsTest(unittest.TestCase):
    def test_exact_failed_ci_header(self):
        p=(4096,1942)
        self.assertEqual(check_header("ch_keeper_p1",header(p,(4096,1944),35),entry(p),"astc"),(p,(4096,1944),35))
    def test_other_authored_odd_normal_maps(self):
        for name,p,real in [("ch_keeper_p1_n",(2048,971),(2048,972)),("ch_watchman_n",(1280,1259),(1280,1260)),("ch_weeper_n",(1088,999),(1088,1000))]:
            with self.subTest(name=name):
                check_header(name,header(p,real,35),entry(p),"astc")
                check_header(name,header(p,real,31),entry(p),"etc2")
    def test_unpadded_and_astc8(self):
        p=(123,257)
        check_header("test",header(p,p,35),entry(p),"astc")
        check_header("test",header(p,(128,264),37),entry(p),"astc")
    def test_mismatches_still_rejected(self):
        p=(4096,1942)
        for h,codec,meta in [
            (header(p,(4096,1945),35),"astc",entry(p)),
            (header(p,(4096,1948),35),"astc",entry(p)),
            (header(p,(4096,1941),35),"astc",entry(p)),
            (header((4096,1944),(4096,1944),35),"astc",entry(p)),
            (header(p,(4096,1944),4),"astc",entry(p)),
            (header(p,(4096,1944),31),"astc",entry(p)),
            (header(p,(4096,1944),35,2),"astc",entry(p)),
            (header(p,(4096,1944),35),"astc",{"physical":list(p),"logical":[8192,3885]}),
        ]:
            with self.assertRaises(ValueError):
                check_header("ch_keeper_p1",h,meta,codec)
    def test_actual_small_godot_astc_import_mip_length(self):
        # Observed from a real Godot 4.8 import: 128x66 logical, padded
        # 128x68, seven mipmaps, ASTC 4x4, GST2 file 11,908 bytes.
        p=(128,66);real=(128,68)
        h=header(p,real,35,mips=7)
        self.assertEqual(chain_bytes(real,7,35),11856)
        check_header("sample",h,entry(p),"astc",11856)
        for length in (11855,11857):
            with self.assertRaisesRegex(ValueError,"mip chain mismatch"):
                check_header("sample",h,entry(p),"astc",length)
        with self.assertRaisesRegex(ValueError,"invalid mip count"):
            check_header("sample",header(p,real,35,mips=8),entry(p),"astc",11856)
    def test_real_validator_import_paths(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/"data").mkdir();(p/"tex").mkdir();(p/"set").mkdir();(p/".godot/imported").mkdir(parents=True)
            npc="ch_keeper_p1"
            room="attic_c_c866716d.webp"
            rows={npc:entry((4096,1942)),"res://set/"+room:entry((2048,2048))}
            (p/"data/mobile_compact_atlases.json").write_text(json.dumps(rows))
            for where,name,codec,file_,data in [
                ("tex",npc+".png.import","astc","keeper.ctex",header((4096,1942),(4096,1944),35)),
                ("set",room+".import","etc2","room.ctex",header((2048,2048),(2048,2048),31))]:
                (p/where/name).write_text(f'path.{codec}="res://.godot/imported/{file_}"\n')
                path=p/".godot/imported"/file_
                with path.open("wb") as f:
                    f.write(data)
                    real=struct.unpack_from("<HH",data,40)
                    mips,fmt=struct.unpack_from("<II",data,44)
                    # Sparse fixture: exact byte count without generating GPU payload.
                    f.truncate(52+chain_bytes(real,mips,fmt))
            self.assertEqual(verify(p),2)

    def test_second_normal_header_and_allowlist(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/"data").mkdir();(p/"tex").mkdir();(p/".godot/imported").mkdir(parents=True)
            source=p/"tex/wallcrypt_n.png";source.write_bytes(png(2457,1228))
            source.with_suffix(".png.import").write_text('path.astc="res://.godot/imported/normal.ctex"\n')
            manifest=p/"data/mobile_second_normals.json"
            manifest.write_text(json.dumps({"tex/wallcrypt_n.png":1024}))
            expected=(1024,1228*1024//2457);real=(1024,(expected[1]+3)//4*4)
            dst=p/".godot/imported/normal.ctex"
            with dst.open("wb") as f:
                f.write(header(expected,real,35));f.truncate(52+chain_bytes(real,0,35))
            self.assertEqual(verify_second_normals(p),1)
            manifest.write_text(json.dumps({"tex/gate_n.png":1024}))
            with self.assertRaisesRegex(ValueError,"Unexpected second-stage normal"):
                verify_second_normals(p)
if __name__=="__main__":unittest.main()
