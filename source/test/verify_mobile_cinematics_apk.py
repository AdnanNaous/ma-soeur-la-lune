#!/usr/bin/env python3
"""Verify the exact staged Ogg files in the complete signed Android APK."""
import argparse,hashlib,json,pathlib,zipfile
from stage_mobile_cinematics import CLIPS, accepted

def verify(apk,report):
    proof=json.loads(report.read_text())
    if proof['format']!=1 or set(r['clip'] for r in proof['files'])!=set(CLIPS) or len(proof['files'])!=len(CLIPS):
        raise ValueError('invalid or incomplete cinematic proof')
    total=before=saved=0
    with zipfile.ZipFile(apk) as z:
        entries=[i for i in z.infolist() if i.filename.startswith('assets/clip/') and i.filename.endswith('.ogv')]
        if len(entries)!=len(CLIPS) or {i.filename.removeprefix('assets/clip/') for i in entries}!=set(CLIPS):
            raise ValueError('unexpected cinematic APK entries')
        for row in proof['files']:
            name='assets/clip/'+row['clip']
            info=z.getinfo(name)
            if info.file_size!=row['after_bytes'] or row['after_bytes']>row['before_bytes']:
                raise ValueError('cinematic size mismatch: '+name)
            if row['changed']:
                a=row['attempts'][-1]
                if a.get('status')!='accepted' or a.get('bytes')!=row['after_bytes'] or a.get('frames')!=row['frames'] or not accepted(a,row['before_bytes'],row['after_bytes']):
                    raise ValueError('invalid accepted cinematic proof: '+name)
            elif row['before_bytes']!=row['after_bytes']:
                raise ValueError('unchanged cinematic size mismatch: '+name)
            h=hashlib.sha256()
            with z.open(info) as f:
                for chunk in iter(lambda:f.read(1<<20),b''): h.update(chunk)
            if h.hexdigest()!=row['sha256']:
                raise ValueError('cinematic data mismatch: '+name)
            total+=info.compress_size
            before+=row['before_bytes']
            saved+=row['before_bytes']-row['after_bytes']
    if saved!=proof['saved_bytes'] or before!=proof['before_bytes'] or before-saved!=proof['after_bytes']:
        raise ValueError('cinematic aggregate report mismatch')
    print(f'MOBILE_CINEMATIC_APK_CHECKS={len(CLIPS)} FAILURES=0 APK_ZIP_BYTES={total} RAW_SAVING_BYTES={saved}')
    return total

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('apk',type=pathlib.Path)
    p.add_argument('proof',type=pathlib.Path)
    a=p.parse_args()
    verify(a.apk,a.proof)
