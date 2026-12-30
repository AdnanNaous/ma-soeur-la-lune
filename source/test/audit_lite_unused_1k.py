#!/usr/bin/env python3
"""Strict exact alternate-resolution audit. No broad filters or source deletion."""
import argparse,hashlib,json,pathlib,re
HERE=pathlib.Path(__file__).resolve().parent
ROWS=json.loads((HERE/'lite-unused-1k.json').read_text())
TEXT={'.gd','.gdshader','.gdshaderinc','.tscn','.tres','.json','.gltf','.cfg','.godot'}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def audit(project,out):
    expected={r['source'] for r in ROWS}
    found={p.relative_to(project).as_posix() for p in (project/'m3').rglob('*_1k.jpg')}
    if found!=expected or len(found)!=25:raise ValueError('exact alternate source inventory changed')
    names={pathlib.Path(r['source']).name for r in ROWS};u={}
    rows=[]
    for r in ROWS:
        src=project/r['source'];side=src.with_suffix('.jpg.import')
        t=side.read_text()
        remap=re.findall(r'(?m)^path\.etc2="res://([^"]+)"$',t)
        uid=re.findall(r'(?m)^uid="(uid://[^"]+)"$',t)
        if len(remap)!=1 or 'assets/'+remap[0]!=r['cache'] or len(uid)!=1:raise ValueError('unexpected remap/UID '+r['source'])
        cache=project/remap[0]
        if not cache.is_file():raise ValueError('missing actual imported alternate')
        if uid[0] in u:raise ValueError('duplicate candidate UID')
        u[uid[0]]=r['source']
        rows.append(dict(r,uid=uid[0],source_sha256=sha(src),sidecar_sha256=sha(side),cache_sha256=sha(cache),cache_bytes=cache.stat().st_size))
    gltf=[]
    for p in sorted((project/'m3').rglob('*.gltf')):
        d=json.loads(p.read_text());uris=[x.get('uri','') for x in d.get('images',[])]
        if not uris or any('_1k' in x.lower() or not x.endswith('_2k.jpg') for x in uris):raise ValueError('unexpected glTF image URI '+str(p))
        gltf.append({'path':p.relative_to(project).as_posix(),'uris':uris})
    if len(gltf)!=7:raise ValueError('expected seven authored glTF models')
    count=0
    for p in project.rglob('*'):
        if not p.is_file() or '.godot' in p.relative_to(project).parts or p.suffix.lower() not in TEXT or p.name=='export_presets.cfg':continue
        s=p.read_text(errors='strict')
        if '_1k' in s.lower() or any(uid in s for uid in u) or any(name in s for name in names):
            raise ValueError('direct alternate reference '+str(p))
        # No runtime path to the m3 texture folders or generic resolution choice.
        # Keep.gd's model-directory enumeration is separately checked below.
        if p.suffix=='.gd' and 'm3' in s and ('/textures/' in s or 'get_files_at("res://m3' in s or 'get_files_at("res://m3/' in s):
            raise ValueError('possible dynamic texture directory access '+str(p))
        count+=1
    keep=(project/'scripts/Keep.gd').read_text()
    for expected_text in ('DirAccess.get_files_at("res://tex3")','DirAccess.get_directories_at("res://m3")','"res://m3/%s/%s.gltf"'):
        if expected_text not in keep:raise ValueError('dynamic keep loader changed')
    if count<50:raise ValueError('source scan incomplete')
    result={'format':1,'entries':rows,'text_files':count,'gltf_models':gltf,'static_references':0}
    out.write_text(json.dumps(result,indent=2)+'\n')
    print('LITE_UNUSED_STATIC_CHECKS=25 TEXT_FILES='+str(count)+' GLTF_MODELS=7 FAILURES=0')
def stage(project,static,native,quarantine,proof):
    a=json.loads(static.read_text());b=json.loads(native.read_text());rows=a['entries']
    if len(rows)!=25 or {r['source'] for r in rows}!={r['source'] for r in ROWS} or a['static_references']!=0 or len(a['gltf_models'])!=7:
        raise ValueError('invalid static proof')
    if b.get('candidate_count')!=25 or b.get('native_references')!=0 or b.get('root_count',0)<20 or b.get('dependency_count',0)<20 or b.get('loaded_models')!=7:
        raise ValueError('invalid native closure proof')
    if b.get('static_sha256')!=sha(static):raise ValueError('native proof not tied to static manifest')
    if b.get('candidate_uids')!=sorted(r['uid'] for r in rows):raise ValueError('native UID proof mismatch')
    # Validate every original and the preset before moving any build copy.
    cfg=project/'export_presets.cfg';s=cfg.read_text();android,sep,desktop=s.partition('[preset.1]')
    if not sep:raise ValueError('unexpected export presets')
    old=re.search(r'(?m)^exclude_filter="([^"]*)"$',android)
    if not old:raise ValueError('expected Android exclude filter')
    planned=[]
    for row in rows:
        src=project/row['source'];side=src.with_suffix('.jpg.import');cache=project/row['cache'].removeprefix('assets/')
        if sha(src)!=row['source_sha256'] or sha(side)!=row['sidecar_sha256'] or sha(cache)!=row['cache_sha256']:raise ValueError('asset changed after audit')
        planned.extend((src,side,cache))
    quarantine.mkdir(parents=True,exist_ok=False)
    for path in planned:
        rel=path.relative_to(project);target=quarantine/rel
        target.parent.mkdir(parents=True,exist_ok=True)
        # Move only this exact disposable build checkout copy; source Git remains intact.
        path.replace(target)
    omitted=sorted([r[k] for r in rows for k in ('cache','remap')])
    total=sum(r['baseline_bytes'] for r in rows)
    extra=', '.join(r['source'] for r in rows)
    updated=old[1]+(', ' if old[1] else '')+extra
    android=android[:old.start()]+f'exclude_filter="{updated}"'+android[old.end():]
    cfg.write_text(android+sep+desktop)
    report={'format':1,'source_commit':'9c55cf88ddf8ee31b7430954cc223ad51b8cde7a','omitted':omitted,'baseline_payload_bytes':total,'static_sha256':sha(static),'native_sha256':sha(native),'native_references':0,'entries':rows}
    proof.write_text(json.dumps(report,indent=2)+'\n')
    print('LITE_UNUSED_QUARANTINE=25 PAYLOAD_BYTES='+str(total))
def exclusions(report):
    exact=sorted([x[k] for x in ROWS for k in ('cache','remap')])
    if report.get('format')!=1 or report.get('native_references')!=0 or report.get('omitted')!=exact or report.get('baseline_payload_bytes')!=sum(x['baseline_bytes'] for x in ROWS):raise ValueError('invalid explicit exclusion proof')
    return set(exact)
if __name__=='__main__':
    parser=argparse.ArgumentParser();p=parser.add_subparsers(dest='mode',required=True)
    a=p.add_parser('audit');a.add_argument('--project',type=pathlib.Path,required=True);a.add_argument('--output',type=pathlib.Path,required=True)
    b=p.add_parser('stage');b.add_argument('--project',type=pathlib.Path,required=True);b.add_argument('--static',type=pathlib.Path,required=True);b.add_argument('--native',type=pathlib.Path,required=True);b.add_argument('--quarantine',type=pathlib.Path,required=True);b.add_argument('--proof',type=pathlib.Path,required=True)
    n=parser.parse_args()
    if n.mode=='audit':audit(n.project,n.output)
    else:stage(n.project,n.static,n.native,n.quarantine,n.proof)
