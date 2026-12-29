#!/usr/bin/env python3
"""Fail closed unless the signed APK contains each exact reviewed ASTC cache."""
import argparse, hashlib, json, pathlib, struct, zipfile
NAMES = {"tree_a","tree_b","tree_c","tree_d","tree_e","fir_a","fir_b","fir_c",
         "fg_canopy_a","fg_canopy_b","fg_branch_a","fg_branch_b","fg_trunk","rootsv",
         "rocks_b","tent","laundry_pole"}
def chain(w,h,m,block):
    total=0
    for _ in range(m+1):
        total+=((w+block-1)//block)*((h+block-1)//block)*16
        w,h=max(4,w//2),max(4,h//2)
    return total
def check(apk,report,names=NAMES,min_saving=20_000_000):
    rows=report["entries"]
    assert len(rows)==len(names) and {pathlib.PurePosixPath(r["source"]).stem for r in rows}==names, "unexpected source set"
    before=after=changed=0
    with zipfile.ZipFile(apk) as z:
        for r in rows:
            path=r["cache"]
            assert path.startswith("res://.godot/imported/") and path.endswith(".astc.ctex")
            entry="assets/"+path.removeprefix("res://")
            assert z.namelist().count(entry)==1
            raw=z.read(entry)
            digest=hashlib.sha256(raw).hexdigest()
            assert digest==r["cache_sha256"] and len(raw)==r["after_bytes"], "cache identity mismatch"
            assert raw[:4]==b"GST2" and struct.unpack_from("<I",raw,4)[0]==1
            w,h=struct.unpack_from("<II",raw,8)
            real_w,real_h=struct.unpack_from("<HH",raw,40)
            m,fmt=struct.unpack_from("<II",raw,44)
            mode=struct.unpack_from("<I",raw,36)[0]
            assert mode==0 and [w,h]==r["logical"] and m==r["mips"]
            if r["replaced"]:
                assert fmt==37 and [real_w,real_h]==r["physical_after"] and r["stream_cuts"]>=1
                assert real_w==(w+7)//8*8 and real_h==(h+7)//8*8
                assert r["after_bytes"]<r["before_bytes"] and digest!=r["before_sha256"]
                assert r["full"]["alpha_iou"]>=.965 and r["full"]["premult_mae_active"]<=.025 and r["full"]["alpha_mae"]<=.012
                assert r["half"]["alpha_iou"]>=.980 and r["half"]["premult_mae_active"]<=.015 and r["half"]["alpha_mae"]<=.008
                changed+=1
                block=8
            else:
                assert fmt==35 and [real_w,real_h]==r["physical_before"] and digest==r["before_sha256"]
                assert r["before_bytes"]==r["after_bytes"]
                block=4
            assert len(raw)==52+chain(real_w,real_h,m,block), "incorrect mip length"
            before+=r["before_bytes"];after+=r["after_bytes"]
    assert before==report["before_bytes"] and after==report["after_bytes"]
    assert before-after==report["saving_bytes"] and changed==report["files_replaced"]
    assert before-after>=min_saving and changed>0, "insufficient validated improvement"
    return {"files_checked":len(rows),"files_replaced":changed,"saving_bytes":before-after}
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("apk",type=pathlib.Path);p.add_argument("manifest",type=pathlib.Path)
    a=p.parse_args()
    print("ASTC8 signed APK proof",json.dumps(check(a.apk,json.loads(a.manifest.read_text()))))
