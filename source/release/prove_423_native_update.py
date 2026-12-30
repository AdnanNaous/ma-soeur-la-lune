#!/usr/bin/env python3
"""Actual signed Android 4.2.2 -> 4.2.3 package-manager/save fixture.
Only runs on the fresh hosted emulator. Reconstructs the exact signed target
from the public base and private draft MS.LD; never modifies/signs/publishes APKs.
The test save files are synthetic valid game-format files, not player data.
"""
import argparse
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import time
from apk_delta import apply, digest
from prepare_edition_delta import package_info

PACKAGE = 'com.vc351.masoeurlalune'
SOURCE = 'de54753583683f000e9fbc91ad51872d777cdad5'
PINS = {
 'full': {'release_id':503924523,'asset':'MaSoeurLaLune.apk','base_tag':'ma-soeur-la-lune-4.2.2','base_bytes':995158607,'base_sha':'abcad641a27db2ff63aade514c52960fe9361c7c6f0afb80dc35e3a1f98fef21','target_bytes':995162860,'target_sha':'dc2fec08bff42bf69c516b212239281d7e199db67f17dac3875a5f5d2f19c969','patch_bytes':51217974,'patch_sha':'b54ae1b2a7bbcdd634ed8d1fce733d995b18f48377a2061d44eb1086631706a0'},
 'lite': {'release_id':503933389,'asset':'MaSoeurLaLune-Lite.apk','base_tag':'ma-soeur-la-lune-4.2.2-lite','base_bytes':642796190,'base_sha':'a84fdd6072d1a778737f0bd0c4980d3dcf17fe894749737be5602311c282f115','target_bytes':619708580,'target_sha':'4db1a3f215daa609ab8e712edbca831c4373b69dc7cc74519d15a988eaeb5031','patch_bytes':51197672,'patch_sha':'6eb91f55db8d2e19662502d192a89876e75f9e0827fe04fc51e494d081059a93'}
}
def require(ok, what):
    if not ok: raise RuntimeError(what)
def run(*args, timeout=180, ok=True):
    p=subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    if ok and p.returncode:
        raise RuntimeError(str(args[:2])+' exit='+str(p.returncode)+' '+p.stdout[-3000:])
    return p.stdout.replace('\r','').strip()
def adb(*args, timeout=180, ok=True):
    return run('adb',*args,timeout=timeout,ok=ok)
def shell(cmd, timeout=180, ok=True):
    return adb('shell',cmd,timeout=timeout,ok=ok)
def pin(path,size,sha):
    require(path.is_file() and path.stat().st_size==size and digest(path).hex()==sha,'signed input hash/size mismatch '+path.name)
def patch_name(edition,p):
    return p['asset'].removesuffix('.apk')+'-from-4.2.2-vc139-base-'+p['base_sha']+'.msld'
def prepare(repo, edition, p, work, aapt, signer):
    path=f'repos/{repo}/releases/{p["release_id"]}'
    release=json.loads(run('gh','api','--method','GET',path,timeout=60))
    require(release['draft'] is True and release['id']==p['release_id'] and release['target_commitish']==SOURCE,'unexpected private release')
    n=patch_name(edition,p)
    expected={p['asset']:(p['target_bytes'],'sha256:'+p['target_sha']),n:(p['patch_bytes'],'sha256:'+p['patch_sha'])}
    actual={a['name']:(a['size'],a['digest']) for a in release['assets'] if a['state']=='uploaded'}
    require(actual==expected and len(release['assets'])==2,'draft asset inventory changed')
    patch_asset=next(a for a in release['assets'] if a['name']==n)
    base=work/'base.apk';patch=work/'patch.msld';target=work/'target.apk'
    url=f'https://github.com/{repo}/releases/download/{p["base_tag"]}/{p["asset"]}'
    run('curl','-fsSL','--proto','=https','--proto-redir','=https','--max-time','480','--max-filesize',str(p['base_bytes']),url,'-o',str(base),timeout=500)
    pin(base,p['base_bytes'],p['base_sha'])
    with patch.open('wb') as f:
        subprocess.run(['gh','api','--method','GET','-H','Accept: application/octet-stream',f'repos/{repo}/releases/assets/{patch_asset["id"]}'],stdout=f,check=True,timeout=240)
    pin(patch,p['patch_bytes'],p['patch_sha'])
    apply(base,patch,target,p['patch_sha'],p['target_sha'])
    pin(target,p['target_bytes'],p['target_sha'])
    require(package_info(aapt,signer,base,p['base_sha'])==(138,'4.2.2'),'base package identity mismatch')
    require(package_info(aapt,signer,target,p['target_sha'])==(139,'4.2.3'),'reconstructed target package identity mismatch')
    return base,target,patch_asset["id"]
def installed_state(expected_code,expected_version,expected_sha):
    data=shell('dumpsys package '+PACKAGE)
    def capture(pattern):
        v=re.search(pattern,data,re.M)
        require(v is not None,'missing package state '+pattern)
        return v.group(1)
    code=int(capture(r'^\s*versionCode=(\d+)\b'))
    version=capture(r'^\s*versionName=([^\n]+)').strip()
    first=capture(r'^\s*firstInstallTime=([^\n]+)').strip()
    uid=shell('stat -c %u /data/user/0/'+PACKAGE)
    require(uid.isdigit() and int(uid)>=10000,'unexpected application data UID')
    require(code==expected_code and version==expected_version,'installed package version mismatch')
    paths=[x.removeprefix('package:') for x in shell('pm path '+PACKAGE).splitlines() if x.startswith('package:')]
    require(len(paths)==1 and paths[0].endswith('/base.apk'),'monolithic installed APK path mismatch')
    actual=shell('sha256sum '+paths[0],timeout=120).split()[0]
    require(actual==expected_sha,'installed APK bytes differ from exact signed pin')
    return {'code':code,'version':version,'uid':int(uid),'first_install_time':first,'installed_sha256':actual}
def fixtures(edition):
    save={"v":3,"cp":"village","hp":4,"items":["lantern","ribbon","key"],"q":{"main":3},"skills":[],"pts":17 if edition=="full" else 23,"shards":[],"flags":{"woke":True,"attic":True},"lamps":[],"deaths":2,"crows":1,"time":103.25,"choice":""}
    backup=dict(save,cp="start",pts=5,time=13.0)
    settings={"cv":3,"language":"ar","quality":2,"fps":60,"auto":False,"cool":False,"music":0.42,"sfx":0.61,"updates_auto":False,"updates_seen":"4.2.2"}
    return {'save.json':save,'save.json.bak':backup,'settings.json':settings,'settings.json.bak':dict(settings,music=0.25)}
def seed_and_hash(edition,work,uid):
    data_dir='/data/user/0/'+PACKAGE+'/files'
    remote='/data/local/tmp/msll-423-native-fixture'
    shell('mkdir -p '+remote+' '+data_dir)
    shell(f'chown {uid}:{uid} {data_dir} && chmod 700 {data_dir}')
    expected={}
    for name,obj in fixtures(edition).items():
        file=work/name;file.write_text(json.dumps(obj,separators=(',',':'))+'\n',encoding='utf-8')
        adb('push',str(file),remote+'/'+name)
        shell(f'cp {remote}/{name} {data_dir}/{name} && chown {uid}:{uid} {data_dir}/{name} && chmod 600 {data_dir}/{name}')
        expected[name]=hashlib.sha256(file.read_bytes()).hexdigest()
    shell('restorecon -RF '+data_dir)
    verify_files(expected,uid)
    return expected
def verify_files(expected,uid):
    data_dir='/data/user/0/'+PACKAGE+'/files'
    require(shell('stat -c %u '+data_dir)==str(uid),'data directory owner changed')
    seen={}
    for name,sha in expected.items():
        path=data_dir+'/'+name
        require(shell('stat -c %u '+path)==str(uid),'save file owner changed '+name)
        got=shell('sha256sum '+path).split()[0]
        require(got==sha,'test game save/settings changed '+name)
        seen[name]=got
    return seen
def launch_smoke(out,edition):
    # Optional process startup diagnostic only; does not establish loaded save,
    # scene rendering or physical performance. Package-manager proof is prior.
    result={'status':'not_started'}
    try:
        resolve=shell('cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p '+PACKAGE)
        component=resolve.splitlines()[-1]
        require(re.fullmatch(re.escape(PACKAGE)+r'/[A-Za-z0-9_.$]+',component) is not None,'launcher activity unavailable')
        adb('logcat','-c',ok=False)
        launch=shell('am start -W -n '+component,timeout=90)
        time.sleep(15)
        pid=shell('pidof '+PACKAGE,ok=False)
        result={'status':'process_alive' if pid and re.fullmatch(r'\d+( \d+)*',pid) else 'process_not_alive','am_start':launch,'pid':pid}
        log=adb('logcat','-d','-t','400',timeout=30,ok=False)
        (out/(edition+'-launch.log')).write_text(log+'\n')
    except Exception as e:
        result={'status':'emulator_launch_not_proved','reason':str(e)}
    finally:
        shell('am force-stop '+PACKAGE,ok=False)
    return result
def proof(repo,api,out,work):
    require(repo=='AdnanNaous/ma-soeur-la-lune','unexpected repository')
    actual_api=int(shell('getprop ro.build.version.sdk'))
    require(actual_api==api,'wrong Android API')
    abis=shell('getprop ro.product.cpu.abilist')
    native_bridge=shell('getprop ro.dalvik.vm.native.bridge')
    evidence={'api':actual_api,'abi_list':abis,'native_bridge':native_bridge,'source':SOURCE,'editions':{},'status':'started','note':'Actual signed package-manager upgrade and synthetic valid game-format save/settings preservation, not in-app UI or physical FPS.'}
    def emit():
        (out/'native-proof.json').write_text(json.dumps(evidence,indent=2)+'\n')
    emit()
    try:
        require(set(abis.split(',')) & {'armeabi-v7a','arm64-v8a'},'BLOCKED_ABI: this emulator does not advertise either APK ARM ABI')
        # Only the fresh hosted emulator is touched; never an attached device.
        require(shell('getprop ro.kernel.qemu')=='1' or shell('getprop ro.boot.qemu')=='1','refuse non-emulator device')
        adb('root');adb('wait-for-device',timeout=60)
        require(shell('id -u')=='0','test emulator root unavailable for isolated save fixture')
        require('package:' not in shell('pm path '+PACKAGE,ok=False),'test emulator not clean')
        tools=pathlib.Path(os.environ['ANDROID_HOME'])/'build-tools/35.0.0'
        for edition,p in PINS.items():
            ew=work/edition;ew.mkdir()
            base,target,patch_asset_id=prepare(repo,edition,p,ew,str(tools/'aapt'),str(tools/'apksigner'))
            require('Success' in adb('install','--no-streaming',str(base),timeout=300),'base install failed')
            before=installed_state(138,'4.2.2',p['base_sha'])
            shell('am force-stop '+PACKAGE)
            test_hashes=seed_and_hash(edition,ew,before['uid'])
            require('Success' in adb('install','-r','--no-streaming',str(target),timeout=300),'exact signed in-place update failed')
            after=installed_state(139,'4.2.3',p['target_sha'])
            require(after['uid']==before['uid'] and after['first_install_time']==before['first_install_time'],'package identity or installation history changed')
            seen=verify_files(test_hashes,before['uid'])
            entry={'status':'verified','draft_id':p['release_id'],'patch_asset_id':patch_asset_id,'base':before,'target':after,'base_bytes':p['base_bytes'],'target_bytes':p['target_bytes'],'patch_bytes':p['patch_bytes'],'patch_sha256':p['patch_sha'],'synthetic_game_files_before':test_hashes,'synthetic_game_files_after':seen}
            evidence['editions'][edition]=entry;emit()
            print('EXACT_NATIVE_PACKAGE_UPDATE_SAVE_PASS',api,edition,'uid',after['uid'],'four files retained',flush=True)
            entry['launch_smoke']=launch_smoke(out,edition);emit()
            # App data removal is solely cleanup between independent fixtures
            # on this fresh disposable CI emulator, after verified preservation.
            require('Success' in adb('uninstall',PACKAGE,timeout=120),'fixture emulator cleanup failed')
            require('package:' not in shell('pm path '+PACKAGE,ok=False),'fixture cleanup incomplete')
            for filename in ('base.apk','target.apk','patch.msld'):(ew/filename).unlink()
        evidence['status']='verified';emit()
        print('EXACT_NATIVE_UPDATE_SAVE_API_PASS',api,'EDITIONS=2 FAILURES=0',flush=True)
    except Exception as e:
        evidence['status']='blocked_abi' if 'BLOCKED_ABI' in str(e) else 'failed';evidence['reason']=str(e);emit()
        raise
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--api',type=int,choices=(29,35),required=True)
    p.add_argument('--output',type=pathlib.Path,required=True)
    p.add_argument('--work',type=pathlib.Path,required=True)
    n=p.parse_args();n.output.mkdir(parents=True,exist_ok=False);n.work.mkdir(parents=True,exist_ok=False)
    proof(os.environ['GITHUB_REPOSITORY'],n.api,n.output,n.work)
