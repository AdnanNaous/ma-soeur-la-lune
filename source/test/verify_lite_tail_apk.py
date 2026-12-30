#!/usr/bin/env python3
"""Verify actual signed Android Lite asset inventory and exact staged mip tails."""
import argparse,hashlib,json,pathlib,zipfile
from stage_lite_mip_tail import ALLOW,fields,sha,HERE
from audit_lite_unused_1k import exclusions

def check(apk,proof,unused=None):
    rows=proof['entries'];required=set(json.loads((HERE/'full-critical-inventory.json').read_text()))
    omitted=exclusions(unused) if unused is not None else set()
    if omitted:
        assert len(required & omitted)==25, 'only exact 25 audited cache paths may be absent'
        required-=omitted
    assert set(rows)==set(ALLOW) and len(rows)==117
    b=a=0
    with zipfile.ZipFile(apk) as z:
        names=z.namelist()
        assert len(names)==len(set(names)), 'duplicate archive path'
        assert not (omitted & set(names)), 'unused alternates still in signed archive'
        assert required<=set(names), 'missing original gameplay/render/audio assets: '+str(sorted(required-set(names))[:15])
        manifest=json.loads(z.read('assets/data/mobile_lite_tail.json'))
        assert manifest['format']==1 and set(manifest['entries'])==set(rows)
        for base,r in rows.items():
            path='assets/'+r['cache'].removeprefix('res://')
            assert path in names and z.getinfo(path).compress_type==zipfile.ZIP_STORED
            raw=z.read(path)
            assert sha(raw)==r['after_sha256'] and len(raw)==r['after_bytes']
            assert sha(raw[52:])==r['tail_sha256']
            logical,real,mips,fmt=fields(raw)
            assert list(logical)==r['logical'] and list(real)==r['real_after'] and mips==r['mips_after'] and fmt==r['format']
            assert r['cut'] in (0,ALLOW[base])
            e=manifest['entries'][base]
            assert e['cache']==r['cache'] and e['cut']==r['cut'] and e['logical']==r['logical'] and e['real']==r['real_after'] and e['mips']==mips and e['format']==fmt and e['bytes']==len(raw)
            if r['cut']:
                assert r['before_bytes']>r['after_bytes'] and r['mips_before']-r['mips_after']==r['cut']
            else: assert r['before_sha256']==r['after_sha256']
            b+=r['before_bytes'];a+=r['after_bytes']
        # No other Android CTEX can have changed after Lite staging. This
        # covers protected shadow masks, albedo, normals, lighting, water, UI,
        # glyphs and any unrelated resource that was exported.
        protected=proof['protected_ctex'];count=0
        for name in required:
            if name.endswith(('.astc.ctex','.etc2.ctex')) and name not in {'assets/'+r['cache'].removeprefix('res://') for r in rows.values()}:
                assert name in protected, 'untracked protected texture '+name
                assert sha(z.read(name))==protected[name], 'protected texture changed '+name
                count+=1
    assert b==proof['before_bytes'] and a==proof['after_bytes'] and b-a==proof['saving_bytes'] and b-a>=250_000_000
    return {'selected_files':len(rows),'protected_files':count,'exact_retained_mip_bytes':a,'saving_bytes':b-a,'original_critical_assets':len(required)+(25 if omitted else 0),'required_critical_assets_verified':len(required),'explicit_unused_cache_count':25 if omitted else 0}
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('apk',type=pathlib.Path);p.add_argument('proof',type=pathlib.Path);p.add_argument('--unused-proof',type=pathlib.Path)
    a=p.parse_args();unused=json.loads(a.unused_proof.read_text()) if a.unused_proof else None;print('LITE_SIGNED_APK_PROOF',json.dumps(check(a.apk,json.loads(a.proof.read_text()),unused)))
