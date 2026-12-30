"""Native acceptance using real authorized signed v3 recipe and two exact ZIPs.

Scoped fixture transport returns exact bytes from independently pinned archives.
No production URL, signer, discovery policy or release is changed. This tests
the actual resource-level launcher path, transfer ceiling, and native save/rollback.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys
import zipfile
import zlib
from unittest.mock import patch

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"windows"))
import launcher as L
import update_core as U
import pck_delta as D
from publisher_trust import EXPECTED_SPKI_SHA256
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import load_pem_public_key,Encoding,PublicFormat

P=pathlib.Path
PRE="MaSoeurLaLune/"
BASE_SHA="5d91d99ae976b657252b2d784002d587a86baf55a83b8d6156ac0791727620a2"
TARGET_SHA="a21a2564fc00e9424cd2c7bc823ede912caa1bb85c1fb7d255e25150b49210cd"

class OfflinePackage:
    def __init__(self,path,release,key,size,sha):
        if path.stat().st_size!=size or U.file_hash(path)!=sha:
            raise U.UpdateError("Exact offline archive pin failed")
        self.zip=zipfile.ZipFile(path)
        self.release=release
        m=PRE+"manifests/"+release
        for name,limit,exact in ((m+".json",U.MAX_MANIFEST,None),(m+".sig",64,64),(PRE+"current.json",2048,None)):
            sz=self.zip.getinfo(name).file_size
            if not 0<sz<=limit or exact is not None and sz!=exact:
                raise U.UpdateError("Archive metadata bounds")
        self.raw=self.zip.read(m+".json"); self.sig=self.zip.read(m+".sig")
        self.manifest=U.authenticate_manifest(self.raw,self.sig,key)
        if self.manifest["version"]!=release or self.manifest["schema"]!=2 or self.manifest["chunk_namespace"]!=U.CHUNK_NAMESPACE:
            raise U.UpdateError("Expected signed v2 archive")
        self.prefix=PRE+"versions/"+release+"/"
        expected={PRE+L.LAUNCHER_NAME,PRE+"READ ME.txt",PRE+"current.json",m+".json",m+".sig"}
        expected.update(self.prefix+f["name"] for f in self.manifest["files"])
        names=self.zip.namelist()
        if len(names)!=len(set(names)) or set(names)!=expected or json.loads(self.zip.read(PRE+"current.json"))!={"active":release,"previous":None}:
            raise U.UpdateError("Unexpected archive members or pointer")
        self.index={}
        for f in self.manifest["files"]:
            member=self.prefix+f["name"]
            if self.zip.getinfo(member).file_size!=f["size"]:
                raise U.UpdateError("Signed member size mismatch")
            at=0
            for c in f["chunks"]:
                self.index.setdefault((U.chunk_name(c["sha256"]),c["size"],U.chunk_origin(c,release)),(member,at,c["sha256"]))
                at+=c["size"]
        self.reader=None;self.member=None
    def close(self):
        if self.reader:self.reader.close()
        self.zip.close()
    def install(self,root):
        game=root/"versions"/self.release
        game.mkdir(parents=True,exist_ok=False)
        for f in self.manifest["files"]:
            h=hashlib.sha256()
            with self.zip.open(self.prefix+f["name"]) as src,(game/f["name"]).open("xb") as dest:
                for c in f["chunks"]:
                    data=src.read(c["size"])
                    if len(data)!=c["size"] or U.digest(data)!=c["sha256"]:
                        raise U.UpdateError("Signed base chunk mismatch")
                    h.update(data);dest.write(data)
                if src.read(1) or h.hexdigest()!=f["sha256"]:
                    raise U.UpdateError("Signed base file mismatch")
        with self.zip.open(PRE+L.LAUNCHER_NAME) as src,(root/L.LAUNCHER_NAME).open("xb") as dest:
            shutil.copyfileobj(src,dest,U.CHUNK)
        U.save_authenticated_metadata(root,self.release,self.raw,self.sig)
        U.atomic_pointer(root,{"active":self.release,"previous":None})
    def fetch(self,name,length,origin):
        member,at,sha=self.index[(name,length,origin)]
        if self.member!=member:
            if self.reader:self.reader.close()
            self.reader=self.zip.open(member);self.member=member
        self.reader.seek(at)
        data=self.reader.read(length)
        if len(data)!=length or U.digest(data)!=sha:
            raise U.UpdateError("Target fixture chunk mismatch")
        return data

def resource_diagnostic(base,target,base_manifest,target_manifest):
    # This deliberately emits no recipe/signature/assets. It measures the
    # same resource equality and deterministic literal compression only and
    # verifies reconstructed target SHA from actual signed PCKs.
    old,new=D.pck_index(base),D.pck_index(target)
    h=hashlib.sha256();n=0;copied=0;literal=0;transport=0;seen=set();buf=bytearray();pos=0
    def flush():
        nonlocal transport
        if not buf:return
        data=bytes(buf);buf.clear();hash_=U.digest(data)
        if hash_ not in seen:
            seen.add(hash_);transport+=min(len(zlib.compress(data,6)),len(data))
    def scan(file,at,count,is_literal):
        nonlocal n,literal,copied
        file.seek(at)
        while count:
            data=file.read(min(U.CHUNK,count))
            if not data:raise U.UpdateError("Diagnostic file ended")
            n+=len(data);h.update(data);count-=len(data)
            if is_literal:
                literal+=len(data)
                offset=0
                while offset<len(data):
                    take=min(U.CHUNK-len(buf),len(data)-offset)
                    buf.extend(data[offset:offset+take]);offset+=take
                    if len(buf)==U.CHUNK:flush()
            else:copied+=len(data)
    with base.open("rb") as a,target.open("rb") as b:
        for name,(offset,size,md5) in sorted(new.items(),key=lambda pair:pair[1][0]):
            prior=old.get(name)
            if not size or prior is None or prior[1:]!=(size,md5) or D.compare_range(a,b,prior[0],offset,size) is None:
                continue
            scan(b,pos,offset-pos,True);scan(a,prior[0],size,False);pos=offset+size
        scan(b,pos,target.stat().st_size-pos,True);flush()
    expected=D.identity(target_manifest)
    if (n,h.hexdigest())!=(expected["size"],expected["sha256"]):
        raise U.UpdateError("Actual unsigned diagnostic reconstruction mismatch")
    return {"target_bytes":n,"target_sha256":h.hexdigest(),"reused_resource_bytes":copied,
        "literal_raw_bytes":literal,"unique_compressed_literal_bytes":transport,
        "unique_literals":len(seen),"signed_recipe":False,"production_accepted":False}

def run_game(root,release,appdata,evidence,name):
    exe=root/"versions"/release/"MaSoeurLaLune.console.exe"
    env=dict(os.environ,APPDATA=str(appdata))
    with (evidence/(name+".log")).open("wb") as log:
        result=subprocess.run([str(exe),"--headless","--fixed-fps","60","--quit-after","12000","--","--bot","--fast"],cwd=exe.parent,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=600)
    if result.returncode or any(token in (evidence/(name+".log")).read_text(encoding="utf-8",errors="replace") for token in ("SCRIPT ERROR","Parse Error","missing art")):
        raise U.UpdateError("Native gameplay smoke failed, see "+name)
    saves=list(appdata.rglob("save.json"))
    if len(saves)!=1:
        raise U.UpdateError("Expected a single disposable native save")
    return saves[0]

def verify_frozen(root,evidence,release,name,appdata):
    with (evidence/(name+".log")).open("wb") as log:
        result=subprocess.run([str(root/L.LAUNCHER_NAME),"--offline","--verify-only"],cwd=root,env=dict(os.environ,APPDATA=str(appdata)),stdout=log,stderr=subprocess.STDOUT,timeout=180)
    if result.returncode or "Authentic installed Windows version "+release not in (evidence/(name+".log")).read_text(errors="replace"):
        raise U.UpdateError("Native frozen offline launch verification failed")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--base",type=P,required=True);p.add_argument("--target",type=P,required=True)
    p.add_argument("--publisher-public-key",type=P,required=True)
    p.add_argument("--setup",type=P,required=True);p.add_argument("--work",type=P,required=True)
    p.add_argument("--recipe",type=P,required=True);p.add_argument("--portable",type=P,required=True)
    a=p.parse_args()
    if os.name!="nt":raise U.UpdateError("Native Windows runner required")
    key=a.publisher_public_key.read_bytes();pub=load_pem_public_key(key)
    if not isinstance(pub,Ed25519PublicKey) or hashlib.sha256(pub.public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo)).hexdigest()!=EXPECTED_SPKI_SHA256:
        raise U.UpdateError("Wrong publisher fingerprint")
    a.work.mkdir(parents=True,exist_ok=False)
    root=a.work/"install";appdata=a.work/"AppData";appdata.mkdir()
    evidence=a.work/"evidence";evidence.mkdir()
    b=OfflinePackage(a.base,"4.2.0",key,1044228557,BASE_SHA)
    t=OfflinePackage(a.target,"4.2.1",key,1044223442,TARGET_SHA)
    try:
        recipe_raw=D.bounded_read(a.recipe/D.RECIPE_NAME,D.MAX_MANIFEST)
        recipe_sig=D.bounded_read(a.recipe/D.SIGNATURE_NAME,64,64)
        recipe=D.authenticate_recipe(recipe_raw,recipe_sig,key)
        D.bind_recipe(recipe,b.raw,b.sig,t.raw,t.sig,key)
        b.install(root)
        save=run_game(root,"4.2.0",appdata,evidence,"base-game")
        save_hash=U.file_hash(save);pointer_hash=U.file_hash(root/"current.json");launcher_hash=U.file_hash(root/L.LAUNCHER_NAME)
        with L.acquire_launcher_lock(root):
            if L.game_running():raise U.UpdateError("Game remains open")
            L.migrate_launcher(a.setup,root,key,launcher_lock_held=True)
        assert U.file_hash(root/"MaSoeurLaLuneLauncher.offline.exe")==launcher_hash
        assert U.file_hash(root/"current.json")==pointer_hash and U.file_hash(save)==save_hash
        verify_frozen(root,evidence,"4.2.0","native-base-offline",appdata)
        tag=L.windows_stable_tag("4.2.1")
        blobs={L.BASE+tag+"/"+U.MANIFEST_NAME:t.raw,L.BASE+tag+"/"+U.SIGNATURE_NAME:t.sig}
        stable={"draft":False,"prerelease":False,"tag_name":tag,"assets":[{"name":url.rsplit("/",1)[1],"state":"uploaded","browser_download_url":url,"size":len(blob),"digest":"sha256:"+U.digest(blob)} for url,blob in blobs.items()]}
        stable["assets"].append({"name":L.FULL_ZIP_NAME,"state":"uploaded","browser_download_url":L.BASE+tag+"/"+L.FULL_ZIP_NAME,"size":a.portable.stat().st_size,"digest":"sha256:"+U.file_hash(a.portable)})
        patch_tag=D.release_tag("4.2.0","4.2.1")
        patch_routes={L.BASE+patch_tag+"/"+p.name:p for p in a.recipe.iterdir()}
        patch_release={"draft":False,"prerelease":True,"tag_name":patch_tag,"assets":[{"name":p.name,"state":"uploaded","browser_download_url":url,"size":p.stat().st_size,"digest":"sha256:"+U.file_hash(p)} for url,p in patch_routes.items()]}
        android={"draft":False,"prerelease":False,"tag_name":L.TAG_PREFIX+"4.2.1","assets":[]}
        index_raw=json.dumps({"schema":1,"version":"4.2.1","tag":tag,"manifest_sha256":U.digest(t.raw),"signature_sha256":U.digest(t.sig),"manifest_bytes":len(t.raw),"signature_bytes":64},sort_keys=True,separators=(",",":")).encode()
        payloads=[];decisions=[];interrupted=False;index_available=False
        def transport(url,max_size,*,asset=False,exact=None):
            nonlocal interrupted
            if url==L.CHANNEL_INDEX_URL:
                if index_available:return index_raw
                raise L.ReleaseNotFound("Index not published in fixture")
            if url==L.TAG_API+tag:return json.dumps(stable).encode()
            if url==L.API:return json.dumps(android).encode()
            if url==L.LIST_API+"1":return json.dumps([android,stable]).encode()
            if url==L.patch_release_api("4.2.0","4.2.1"):return json.dumps(patch_release).encode()
            assert asset and L.approved_asset_url(url)
            if url in blobs:
                blob=blobs[url];assert len(blob)==exact==max_size;return blob
            if url in patch_routes:
                p=patch_routes[url]
                assert p.stat().st_size==exact==max_size
                if p.name not in (D.RECIPE_NAME,D.SIGNATURE_NAME):
                    if interrupted:raise OSError("Fixture interruption before first payload")
                    payloads.append((p.name,exact,patch_tag))
                return p.read_bytes()
            origin,name=url[len(L.BASE+U.CHUNK_NAMESPACE):].split("/")
            assert exact==max_size and 0<exact<=U.CHUNK
            if interrupted:raise OSError("Fixture interruption before first payload")
            x=t.fetch(name,exact,origin);payloads.append((name,len(x),origin));return x
        plan=D.plan_update(root,recipe_raw,recipe_sig,t.raw,t.sig,key)
        fixed=U.plan_update(root,t.raw,t.sig,key)
        assert 0<plan["missing_bytes"]<a.portable.stat().st_size<fixed["missing_bytes"]
        def decide(approved):
            def callback(title,message,action):
                decisions.append({"title":title,"message":message,"action":action,"approved":approved})
                assert action=="Update" and "4.2.1" in message and f"{plan['missing_bytes']:,} bytes" in message
                return approved
            return callback
        settings=dict(L.DEFAULT_SETTINGS,automatic_downloads=True,allow_metered_or_unknown=True)
        with L.acquire_launcher_lock(root),patch.object(L,"bounded_get",side_effect=transport),patch.object(sys,"frozen",True,create=True),patch.object(L,"desktop_decision",side_effect=decide(False)):
            assert L.check_and_update(root,key,settings,resource_enabled=True,launcher_lock_held=True) is None
        assert not payloads and U.file_hash(root/"current.json")==pointer_hash and U.file_hash(save)==save_hash
        interrupted=True;index_available=True
        with L.acquire_launcher_lock(root),patch.object(L,"bounded_get",side_effect=transport),patch.object(sys,"frozen",True,create=True),patch.object(L,"desktop_decision",side_effect=decide(True)):
            try:L.check_and_update(root,key,settings,resource_enabled=True,launcher_lock_held=True)
            except OSError:pass
            else:raise U.UpdateError("Expected interrupted payload")
        assert not payloads and U.file_hash(root/"current.json")==pointer_hash and U.file_hash(save)==save_hash
        interrupted=False
        with L.acquire_launcher_lock(root),patch.object(L,"bounded_get",side_effect=transport),patch.object(sys,"frozen",True,create=True),patch.object(L,"desktop_decision",side_effect=decide(True)):
            result=L.check_and_update(root,key,settings,resource_enabled=True,launcher_lock_held=True)
        assert result["version"]=="4.2.1" and result["downloaded"]==plan["missing_bytes"]==sum(x[1] for x in payloads)
        assert len(set((x[0],x[1]) for x in payloads))==len(payloads)
        assert U.read_pointer(root)=={"active":"4.2.1","previous":"4.2.0"}
        assert U.file_hash(save)==save_hash and U.verified_folder(root/"versions"/"4.2.1",t.manifest)
        verify_frozen(root,evidence,"4.2.1","native-target-offline",appdata)
        assert U.file_hash(root/"versions"/"4.2.1"/D.PCK)==D.identity(t.manifest)["sha256"]
        target_save=run_game(root,"4.2.1",appdata,evidence,"target-game")
        target_save_hash=U.file_hash(target_save)
        with L.acquire_launcher_lock(root):
            assert not L.game_running()
            U.rollback(root,key)
        assert U.read_pointer(root)["active"]=="4.2.0" and U.file_hash(target_save)==target_save_hash
        verify_frozen(root,evidence,"4.2.0","native-rollback-offline",appdata)
        proof={"base":"4.2.0","target":"4.2.1","base_archive_sha256":BASE_SHA,"target_archive_sha256":TARGET_SHA,
            "native_headless_save_migration":True,"decline_zero_payload":True,"interruption_kept_base_save":True,
            "frozen_offline_verify_base_target_rollback":True,"setup_only_preserved_game_pointer_save":True,
            "resource_update_exact_signed_target":True,"scoped_fixture_transport_not_live":True,
            "canonical_index_and_legacy_discovery":True,
            "resource_download_bytes":result["downloaded"],"full_zip_bytes":a.portable.stat().st_size,
            "fixed_download_bytes":fixed["missing_bytes"],"resource_unique_requests":len(payloads),
            "signed_recipe_sha256":U.digest(recipe_raw),"signed_recipe_signature_sha256":U.digest(recipe_sig),
            "target_pck_sha256":D.identity(t.manifest)["sha256"],"decisions":decisions}
        (evidence/"acceptance.json").write_text(json.dumps(proof,indent=2),encoding="utf8")
        print(json.dumps(proof,indent=2))
    finally:
        b.close();t.close()

if __name__=="__main__":main()
