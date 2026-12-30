#!/usr/bin/env python3
"""One authorized official Android promotion. No build, signing, or APK download."""
import json,os,pathlib,re,subprocess,sys
REPO='AdnanNaous/ma-soeur-la-lune'
SOURCE='de54753583683f000e9fbc91ad51872d777cdad5'
API='repos/'+REPO
BASE='https://github.com/'+REPO+'/releases/download/'
PINS={
 'lite': {'id':503933389,'tag':'ma-soeur-la-lune-4.2.3-lite','asset':'MaSoeurLaLune-Lite.apk','bytes':619708580,'sha':'4db1a3f215daa609ab8e712edbca831c4373b69dc7cc74519d15a988eaeb5031','patch':'MaSoeurLaLune-Lite-from-4.2.2-vc139-base-a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115.msld','patch_bytes':51197672,'patch_sha':'6eb91f55db8d2e19662502d192a89876e75f9e0827fe04fc51e494d081059a93'},
 'full': {'id':503924523,'tag':'ma-soeur-la-lune-4.2.3','asset':'MaSoeurLaLune.apk','bytes':995162860,'sha':'dc2fec08bff42bf69c516b212239281d7e199db67f17dac3875a5f5d2f19c969','patch':'MaSoeurLaLune-from-4.2.2-vc139-base-abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21.msld','patch_bytes':51217974,'patch_sha':'b54ae1b2a7bbcdd634ed8d1fce733d995b18f48377a2061d44eb1086631706a0'}
}
OLD={
 'ma-soeur-la-lune-4.2.2':('MaSoeurLaLune.apk',995158607,'abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21'),
 'ma-soeur-la-lune-4.2.2-lite':('MaSoeurLaLune-Lite.apk',642796190,'a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115')
}
PC='ma-soeur-la-lune-windows-4.2.1'
def require(ok,what):
    if not ok:raise RuntimeError(what)
def gh(path,body=None,allow404=False):
    args=['gh','api','--method','GET' if body is None else 'PATCH','-H','Accept: application/vnd.github+json',path]
    if body is not None:args.extend(['--input','-'])
    p=subprocess.run(args,input=json.dumps(body) if body is not None else None,text=True,capture_output=True,timeout=60)
    if p.returncode:
        if allow404 and ('HTTP 404' in p.stderr or 'status code 404' in p.stderr):return None
        raise RuntimeError('GitHub API failed '+path+': '+p.stderr[-1000:])
    return json.loads(p.stdout)
def get_release(tag,allow404=False):
    return gh(API+'/releases/tags/'+tag,allow404=allow404)
def get_id(id):
    return gh(API+'/releases/'+str(id))
def patch_id(id,body):
    return gh(API+'/releases/'+str(id),body)
def snapshot(d):
    return {'id':d['id'],'tag':d['tag_name'],'target':d['target_commitish'],'draft':d['draft'],'prerelease':d['prerelease'],'assets':sorted((a['id'],a['name'],a['size'],a['digest'],a['state'],a['browser_download_url']) for a in d['assets'])}
def old_snapshot():
    d={}
    for tag,(name,size,digest) in OLD.items():
        r=get_release(tag)
        require(not r['draft'] and not r['prerelease'],'previous official Android release not stable')
        matches=[a for a in r['assets'] if a['name']==name]
        require(len(matches)==1 and matches[0]['size']==size and matches[0]['digest']=='sha256:'+digest,'previous official APK pin changed')
        d[tag]=snapshot(r)
    d[PC]=snapshot(get_release(PC))
    return d
def verify_tag(tag):
    r=gh(API+'/git/ref/tags/'+tag)
    obj=r['object']
    for _ in range(3):
        if obj['type']=='commit':break
        require(obj['type']=='tag','unexpected tag object')
        obj=gh(API+'/git/tags/'+obj['sha'])['object']
    require(obj['type']=='commit' and obj['sha']==SOURCE,'canonical tag target mismatch')
def verify(d,p,draft,canonical):
    require(d['id']==p['id'] and d['draft']==draft and not d['prerelease'],'release state mismatch')
    require(d['target_commitish']==SOURCE,'reviewed production source changed')
    require(d['tag_name']==(p['tag'] if canonical else p['tag']+'-native-'+SOURCE[:12]),'unexpected release tag')
    expected={p['asset']:(p['bytes'],'sha256:'+p['sha']),p['patch']:(p['patch_bytes'],'sha256:'+p['patch_sha'])}
    actual={a['name']:(a['size'],a['digest']) for a in d['assets'] if a['state']=='uploaded'}
    require(actual==expected and len(d['assets'])==2,'exact asset inventory/digest mismatch')
    if canonical and not draft:
        for a in d['assets']:
            require(a['browser_download_url']==BASE+p['tag']+'/'+a['name'],'noncanonical direct URL')
        verify_tag(p['tag'])
    return snapshot(d)
def head(a):
    # HEAD only; never downloads a complete APK or patch.
    p=subprocess.run(['curl','-sSIL','--proto','=https','--proto-redir','=https','--max-time','35','-w','\nFINAL_HTTP:%{http_code}\n',a['browser_download_url']],capture_output=True,text=True,timeout=45)
    code=re.search(r'FINAL_HTTP:(\d+)',p.stdout)
    blocks=re.split(r'\r?\n\r?\n',p.stdout)
    last=next((b for b in reversed(blocks) if b.startswith('HTTP/')), '')
    length=re.search(r'^content-length:\s*(\d+)\s*$',last,re.I|re.M)
    return {'name':a['name'],'http':int(code.group(1)) if code else 0,'content_length':int(length.group(1)) if length else None,'expected_bytes':a['size'],'curl_exit':p.returncode}
def notes(edition,p):
    detail='Lite contains the complete adventure and is 23.1 MB smaller than 4.2.2 Lite; only unused alternate texture files were omitted.\n' if edition=='lite' else ''
    return f"""Official Android 4.2.3 — {edition.title()}.

- Revised Arabic menus, dialogue, interaction prompts and creator credit.
- Mobile texture upload scheduling and ordinary memory cleanup changes.
- Original post-processing, authored art, water, lighting and shadow puzzles retained.
{detail}
**Download:** {p['bytes']/1e6:.1f} MB for a new installation. Existing 4.2.2 {edition.title()} installs can use the matching verified incremental update (~{p['patch_bytes']/1e6:.1f} MB) from the in-game Updates menu; no full redownload is needed when the installed package matches. Keep the existing app installed to retain saves; do not uninstall or clear data.

Android 10+ minimum, ARM64/ARMv7. Actual signed upgrade and save-file preservation checked on Android 15 emulator. Android 10 signing and updater mechanism checked; exact old ARM-device gameplay and physical-device frame rate have not been measured. 
"""
def main(out):
    require(os.environ.get('GITHUB_REPOSITORY')==REPO,'wrong repository')
    out.mkdir(parents=True,exist_ok=False)
    evidence={'source':SOURCE,'status':'preflight','editions':{}}
    def emit(): (out/'promotion.json').write_text(json.dumps(evidence,indent=2)+'\n')
    emit()
    try:
        previous=old_snapshot()
        latest=gh(API+'/releases/latest')
        require(latest['tag_name']=='ma-soeur-la-lune-4.2.2' and latest['id']==previous['ma-soeur-la-lune-4.2.2']['id'],'unexpected previous Latest')
        for p in PINS.values():
            verify(get_id(p['id']),p,True,False)
            require(get_release(p['tag'],allow404=True) is None,'canonical release already exists; refuse overwrite')
            require(gh(API+'/git/ref/tags/'+p['tag'],allow404=True) is None,'canonical Git tag already exists; refuse overwrite')
        evidence['before']=previous;emit()
        for edition in ('lite','full'):
            p=PINS[edition]
            body={'tag_name':p['tag'],'target_commitish':SOURCE,'draft':True,'prerelease':False,'name':'Ma Sœur, la Lune 4.2.3 ('+edition.title()+')','body':notes(edition,p)}
            verify(patch_id(p['id'],body),p,True,True)
            evidence['editions'][edition]={'state':'canonical_draft_verified'};emit()
            body.update({'draft':False,'make_latest':'true' if edition=='full' else 'false'})
            verify(patch_id(p['id'],body),p,False,True)
            public=get_release(p['tag'])
            entry=verify(public,p,False,True)
            evidence['editions'][edition]={'state':'published_verified','release':entry,'head':[]};emit()
            latest=gh(API+'/releases/latest')
            require(latest['tag_name']==('ma-soeur-la-lune-4.2.2' if edition=='lite' else p['tag']),'Latest order mismatch')
            if edition=='full':
                require(latest['id']==p['id'],'Full not canonical Latest')
                verify(latest,p,False,True)
                verify(get_release(PINS['lite']['tag']),PINS['lite'],False,True)
            evidence['editions'][edition]['head']=[head(a) for a in public['assets']];emit()
            print('OFFICIAL_ANDROID_RELEASE_VERIFIED',edition,p['id'],p['tag'],json.dumps(entry['assets']),flush=True)
        require(old_snapshot()==previous,'previous Android/Windows release metadata changed')
        evidence['status']='verified';emit()
        print('OFFICIAL_ANDROID_4_2_3_PAIR_VERIFIED Lite FIRST Full Latest, previous releases unchanged',flush=True)
    except Exception as e:
        evidence['status']='stopped';evidence['reason']=str(e);emit()
        raise
if __name__=='__main__':main(pathlib.Path(sys.argv[1]))
