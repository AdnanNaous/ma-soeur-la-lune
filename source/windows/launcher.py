"""Windows launcher source. A reviewed stable build embeds a publisher key.

No key means offline-only launch; a preview never accepts network updates.
Packaging and trust provisioning are deliberately separate from Android APK CI.
"""
from __future__ import annotations
import csv
import json
import os
import pathlib
import re
import pck_delta as D
import subprocess
import time
import sys
import urllib.error
import urllib.parse
import urllib.request

from update_core import (MAX_MANIFEST, CHUNK, CHUNK_NAMESPACE, MANIFEST_NAME, SIGNATURE_NAME,
    UpdateError, apply_update, authenticate_manifest, authenticated_installed_manifest,
    digest, read_pointer, require_plain, rollback, verified_folder, version, plan_update)

# Build-time provisioned immutable publisher public key. Never accept a
# public key from a server, downloaded file, command line or settings.
from publisher_trust import PINNED_PUBLISHER_PUBLIC_KEY_PEM, PREVIEW_BUILD, RESOURCE_DELTA_ENABLED

API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/latest"
TAG_API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/tags/"
LIST_API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases?per_page=5&page="
MAX_RELEASE_PAGES = 6
BASE = "https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/"
TAG_PREFIX = "ma-soeur-la-lune-"
CDN = "release-assets.githubusercontent.com"
MAX_RELEASE_JSON = 4 * 1024**2
LARGE_UPDATE = 100_000_000 # fresh affirmative consent for 100 MB or more
DEFAULT_SETTINGS={"automatic_checks":True,"automatic_downloads":False,"allow_metered_or_unknown":False}

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

def cdn_allowed(url: str) -> bool:
    if not isinstance(url, str) or len(url) > 8192 or any(ord(c) <= 32 or ord(c) == 127 for c in url) or "\\" in url:
        return False
    try:
        p = urllib.parse.urlsplit(url)
    except ValueError:
        return False
    return p.scheme == "https" and p.netloc == CDN and re.fullmatch(r"/github-production-release-asset/[0-9]+/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}",p.path) is not None and not p.fragment

class ReleaseNotFound(UpdateError):
    """Only an exact canonical patch-tag API HTTP 404 indicates absence."""

def patch_release_api(base_version:str,target_version:str) -> str:
    return TAG_API+D.release_tag(base_version,target_version)

def literal_asset_url(base_version:str,target_version:str,name:str) -> str:
    if not isinstance(name,str) or re.fullmatch(r"winpck-[0-9a-f]{64}\.bin",name) is None:
        raise UpdateError("Invalid signed PCK literal basename")
    return BASE+D.release_tag(base_version,target_version)+"/"+name

def approved_asset_url(url:str) -> bool:
    if not isinstance(url,str) or not url.startswith(BASE):
        return False
    # Construct only literal ASCII canonical paths, never accept alternate
    # encodings, query strings, traversal, credentials, or arbitrary names.
    suffix=url[len(BASE):]
    parts=suffix.split("/")
    if len(parts)!=2:
        return False
    tag,name=parts
    try:
        if tag.startswith(CHUNK_NAMESPACE):
            return url==chunk_asset_url(tag[len(CHUNK_NAMESPACE):],name)
        prefix="ma-soeur-la-lune-windows-pck-delta-"
        if tag.startswith(prefix):
            pair=tag[len(prefix):].split("-to-")
            if len(pair)!=2 or tag!=D.release_tag(*pair):
                return False
            return name in (D.RECIPE_NAME,D.SIGNATURE_NAME) or url==literal_asset_url(*pair,name)
        if tag.startswith(TAG_PREFIX):
            version(tag[len(TAG_PREFIX):])
            return name in (MANIFEST_NAME,SIGNATURE_NAME)
    except (UpdateError,TypeError,ValueError):
        return False
    return False

def approved_patch_api(url:str) -> bool:
    if not isinstance(url,str) or not url.startswith(TAG_API+"ma-soeur-la-lune-windows-pck-delta-"):
        return False
    pair=url[len(TAG_API+"ma-soeur-la-lune-windows-pck-delta-"):].split("-to-")
    try:
        return len(pair)==2 and url==patch_release_api(*pair)
    except (UpdateError,TypeError,ValueError):
        return False

def bounded_get(url: str, max_size: int, *, asset: bool = False, exact: int | None = None) -> bytes:
    # Caller creates initial GitHub URL from validated version and filename;
    # this function also rejects any unapproved initial origin/path.
    if url != API and not any(url == LIST_API+str(page) for page in range(1,MAX_RELEASE_PAGES+1)) and not (asset and approved_asset_url(url)) and not (not asset and approved_patch_api(url)):
        raise UpdateError("Unapproved initial update URL")
    if type(max_size) is not int or not 0<max_size<=max(CHUNK,MAX_RELEASE_JSON) or exact is not None and (type(exact) is not int or not 0<exact<=max_size):
        raise UpdateError("Invalid download byte limit")
    deadline=time.monotonic()+180.0
    opener = urllib.request.build_opener(NoRedirect())
    def open_one(address):
        return opener.open(urllib.request.Request(address, headers={"User-Agent":"MaSoeurLaLune-WindowsUpdater","Accept-Encoding":"identity","Accept":"application/octet-stream" if asset else "application/vnd.github+json"}),timeout=30)
    try:
        response = open_one(url)
    except urllib.error.HTTPError as err:
        if err.code==404 and not asset and approved_patch_api(url):
            err.close()
            raise ReleaseNotFound("No dedicated compatible patch release") from None
        locations = err.headers.get_all("Location") or []
        if not asset or err.code not in (301,302,303,307,308) or len(locations) != 1 or not cdn_allowed(locations[0]):
            err.close()
            raise UpdateError("Update server response rejected") from err
        err.close()
        # Never allow a second redirect; opener rejects it.
        response = open_one(locations[0])
    with response:
        if response.status != 200 or response.headers.get("Content-Encoding","identity").lower() != "identity":
            raise UpdateError("Unexpected update body")
        lengths=response.headers.get_all("Content-Length") or []
        if len(lengths)>1:
            raise UpdateError("Ambiguous update Content-Length")
        length=lengths[0] if lengths else None
        if length is not None and (not length.isdecimal() or int(length) > max_size or exact is not None and int(length) != exact):
            raise UpdateError("Update length rejected")
        data = bytearray()
        while True:
            if time.monotonic()>deadline:
                raise UpdateError("Update download deadline exceeded")
            chunk = response.read(min(65536, max_size+1-len(data)))
            if not chunk:
                break
            data.extend(chunk)
            if len(data) > max_size:
                raise UpdateError("Update download limit exceeded")
        if exact is not None and len(data) != exact:
            raise UpdateError("Incomplete update body")
        return bytes(data)

def stable_release(payload: dict, installed: str) -> tuple[str, dict] | None:
    if not isinstance(payload, dict) or payload.get("draft") is not False or payload.get("prerelease") is not False:
        return None
    tag = payload.get("tag_name")
    if not isinstance(tag,str) or not tag.startswith(TAG_PREFIX):
        return None
    latest = tag[len(TAG_PREFIX):]
    if version(latest) <= version(installed):
        return None
    assets = payload.get("assets")
    if not isinstance(assets,list):
        return None
    result = {}
    for name, limit in ((MANIFEST_NAME,MAX_MANIFEST),(SIGNATURE_NAME,64)):
        found = [a for a in assets if isinstance(a,dict) and a.get("name")==name]
        if len(found)!=1:
            return None
        a=found[0]
        url=BASE+tag+"/"+name
        size=a.get("size")
        sha=a.get("digest")
        if a.get("state")!="uploaded" or a.get("browser_download_url")!=url or type(size) is not int or not 0<size<=limit or name==SIGNATURE_NAME and size!=64 or not isinstance(sha,str) or len(sha)!=71 or not sha.startswith("sha256:") or any(c not in "0123456789abcdef" for c in sha[7:].lower()):
            return None
        result[name]=(url,size,sha[7:].lower())
    return latest,result

def latest_windows_release(installed: str) -> tuple[str,dict] | None:
    # /latest can be Android-only. Check bounded stable release history
    # when necessary, choosing the newest complete Windows asset pair.
    first=stable_release(json.loads(bounded_get(API,MAX_RELEASE_JSON)),installed)
    if first:
        return first
    best=None
    for page in range(1,MAX_RELEASE_PAGES+1):
        values=json.loads(bounded_get(LIST_API+str(page),MAX_RELEASE_JSON))
        if not isinstance(values,list):
            raise UpdateError("Invalid release history")
        for item in values:
            try:
                found=stable_release(item,installed)
            except UpdateError:
                continue
            if found is not None and (best is None or version(found[0])>version(best[0])):
                best=found
        if len(values)<5:
            break
    return best

def load_launcher_settings(root:pathlib.Path) -> dict:
    path=root/"launcher-settings.json"
    require_plain(path)
    if not path.is_file() or path.stat().st_size>2048:
        return dict(DEFAULT_SETTINGS)
    try:
        payload=json.loads(path.read_bytes())
        if isinstance(payload,dict):
            return {k:payload.get(k,v) if type(payload.get(k,v)) is bool else v for k,v in DEFAULT_SETTINGS.items()}
    except (ValueError,OSError):
        pass
    return dict(DEFAULT_SETTINGS)

def configure_launcher(root:pathlib.Path) -> None:
    import tempfile
    values=load_launcher_settings(root)
    labels={"automatic_checks":"Automatically check for new versions","automatic_downloads":"Automatically download small incremental patches","allow_metered_or_unknown":"Permit automatic downloads on metered or unknown networks"}
    for k in values:
        answer=input(labels[k]+"? [y/n, Enter keeps "+("yes" if values[k] else "no")+"] ").strip().lower()
        if answer in ("y","yes","n","no"):
            values[k]=answer.startswith("y")
    target=root/"launcher-settings.json"
    require_plain(target)
    with tempfile.NamedTemporaryFile(dir=root,prefix=".settings-",delete=False) as f:
        tmp=pathlib.Path(f.name)
        f.write(json.dumps(values,sort_keys=True).encode("utf-8"))
        f.flush()
        os.fsync(f.fileno())
    try:
        os.replace(tmp,target)
    finally:
        tmp.unlink(missing_ok=True)

def needs_consent(plan:dict, settings:dict, unmetered:bool=False) -> bool:
    missing=plan["missing_bytes"]
    if missing==0:
        return False
    return (missing>=LARGE_UPDATE or missing==plan["unique_payload_bytes"] or not settings["automatic_downloads"] or not unmetered and not settings["allow_metered_or_unknown"])

def approve_download(plan:dict, settings:dict, unmetered:bool=False, *, force_fresh:bool=False, resource:bool=False) -> bool:
    missing=plan["missing_bytes"]
    total=plan["payload_bytes"]
    print("Resource-level compressed patch:" if resource else "Fixed-block update:")
    print(f"Update size: {missing:,} bytes ({missing/1_000_000:.1f} MB) to download; {total:,} bytes new installed files.")
    print(f"Free space: {plan['free_space']:,} bytes; required for rollback-safe staging: {plan['required_space']:,} bytes.")
    if plan["free_space"]<plan["required_space"]:
        print("Not enough space. Current game kept.")
        return False
    if not resource and missing==plan["unique_payload_bytes"] and missing>0:
        print("No reusable local blocks; this is a full game-data download.")
    if not force_fresh and not needs_consent(plan,settings,unmetered):
        return True
    if not sys.stdin.isatty():
        return False
    # Unknown network cost is metered by default; users must explicitly
    # permit it now or configure a standing small-update preference.
    return input("Download and install this update now? [y/N] ").strip().lower() in ("y","yes")

def chunk_asset_url(origin:str,name:str) -> str:
    version(origin)
    if len(name)!=77 or not name.startswith("winchunk-") or not name.endswith(".bin") or any(c not in "0123456789abcdef" for c in name[9:-4]):
        raise UpdateError("Invalid content-addressed chunk name")
    return BASE+CHUNK_NAMESPACE+origin+"/"+name

def patch_metadata(base_version:str,target_version:str,key:bytes,target_raw:bytes,target_sig:bytes,root:pathlib.Path):
    tag=D.release_tag(base_version,target_version)
    try:
        payload=json.loads(bounded_get(patch_release_api(base_version,target_version),MAX_RELEASE_JSON))
    except ReleaseNotFound:
        return None
    if not isinstance(payload,dict) or payload.get("tag_name")!=tag or payload.get("draft") is not False or payload.get("prerelease") is not True:
        raise UpdateError("Resource patch release must be exact immutable dedicated prerelease")
    assets=payload.get("assets")
    if not isinstance(assets,list) or not 2<=len(assets)<=D.MAX_ASSETS+2:
        raise UpdateError("Resource patch asset list invalid")
    index={}
    for a in assets:
        if not isinstance(a,dict):
            raise UpdateError("Malformed resource patch asset")
        name=a.get("name")
        if not isinstance(name,str) or name in index:
            raise UpdateError("Duplicate resource patch asset")
        url=BASE+tag+"/"+name
        size=a.get("size");sha=a.get("digest")
        limit=D.MAX_MANIFEST if name==D.RECIPE_NAME else 64 if name==D.SIGNATURE_NAME else CHUNK
        if not approved_asset_url(url) or a.get("state")!="uploaded" or a.get("browser_download_url")!=url or type(size) is not int or not 0<size<=limit or name==D.SIGNATURE_NAME and size!=64 or not isinstance(sha,str) or re.fullmatch(r"sha256:[0-9a-f]{64}",sha) is None:
            raise UpdateError("Resource patch metadata asset rejected")
        index[name]=(url,size,sha[7:])
    if D.RECIPE_NAME not in index or D.SIGNATURE_NAME not in index:
        raise UpdateError("Signed resource recipe missing")
    def get(name):
        url,size,sha=index[name]
        blob=bounded_get(url,size,asset=True,exact=size)
        if digest(blob)!=sha:
            raise UpdateError("Resource patch metadata checksum mismatch")
        return blob
    recipe_raw,recipe_sig=get(D.RECIPE_NAME),get(D.SIGNATURE_NAME)
    recipe=D.authenticate_recipe(recipe_raw,recipe_sig,key)
    base_raw,base_sig=D.installed_metadata(root,base_version)
    D.bind_recipe(recipe,base_raw,base_sig,target_raw,target_sig,key)
    expected={D.asset_name(a):(a["size"],a["sha256"]) for a in recipe["assets"]}
    if set(index)!=set(expected)|{D.RECIPE_NAME,D.SIGNATURE_NAME}:
        raise UpdateError("Resource patch asset set differs from authenticated recipe")
    for name,(size,sha) in expected.items():
        if index[name][1:]!=(size,sha):
            raise UpdateError("Resource literal remote size/digest differs from authenticated recipe")
    return recipe_raw,recipe_sig,expected

def check_and_update(root: pathlib.Path,key:bytes,settings:dict,*,resource_enabled:bool=False,launcher_lock_held:bool=False,force_fixed:bool=False) -> dict | None:
    if not key:
        return None
    if not launcher_lock_held:
        raise UpdateError("Launcher update lock required")
    pointer=read_pointer(root)
    active=pointer["active"]
    base=authenticated_installed_manifest(root,active,key)
    if base["schema"]!=2 or base.get("chunk_namespace")!=CHUNK_NAMESPACE or not verified_folder(root/"versions"/active,base):
        raise UpdateError("Installed base is not an authenticated compatible Windows release; initial installer required")
    found=latest_windows_release(active)
    if not found:
        return None
    latest, assets=found
    def metadata(name):
        url,size,sha=assets[name]
        blob=bounded_get(url,size,asset=True,exact=size)
        if digest(blob)!=sha:
            raise UpdateError("Release metadata asset checksum mismatch")
        return blob
    raw,sig=metadata(MANIFEST_NAME),metadata(SIGNATURE_NAME)
    manifest=authenticate_manifest(raw,sig,key)
    if manifest["version"]!=latest or manifest["schema"]!=2 or manifest["chunk_namespace"]!=CHUNK_NAMESPACE:
        raise UpdateError("Signed manifest version or chunk namespace invalid")
    def fetch(name,length,origin):
        if not 0<length<=CHUNK or version(origin)>version(latest):
            raise UpdateError("Unapproved download chunk")
        return bounded_get(chunk_asset_url(origin,name),length,asset=True,exact=length)
    if resource_enabled and not force_fixed:
        selected=patch_metadata(active,latest,key,raw,sig,root)
        if selected is not None:
            recipe_raw,recipe_sig,expected=selected
            plan=D.plan_update(root,recipe_raw,recipe_sig,raw,sig,key)
            if not approve_download(plan,settings,force_fresh=True,resource=True):
                return None
            tag=D.release_tag(active,latest)
            def literal(name,length,exact_tag):
                if exact_tag!=tag or name not in expected or expected[name][0]!=length or not 0<length<=CHUNK:
                    raise UpdateError("Unapproved resource literal download")
                return bounded_get(literal_asset_url(active,latest,name),length,asset=True,exact=length)
            result=D.apply_update(root,recipe_raw,recipe_sig,raw,sig,key,literal,fetch,
                approved_download_bytes=plan["missing_bytes"],approved_consent_id=plan["consent_id"],launcher_lock_held=True,
                progress=lambda done,total:print(f"Downloaded {done:,} / {total:,} bytes"))
            # Only after authenticated activation, preserve current+previous.
            from update_core import prune_verified_old_versions
            result["removed"]=prune_verified_old_versions(root,key)
            return result
        print("No compatible resource patch; fixed-block update requires fresh approval.")
    elif force_fixed:
        print("Explicit fixed-block update requested; fresh approval required.")
    plan=plan_update(root,raw,sig,key)
    if not approve_download(plan,settings,force_fresh=resource_enabled or force_fixed):
        return None
    return apply_update(root,raw,sig,key,fetch,approved_download_bytes=plan["missing_bytes"],local_index=plan["index"],progress=lambda done,total:print(f"Downloaded {done:,} / {total:,} bytes"))

def game_running() -> bool:
    # The lock catches other launcher instances. Check direct game launches
    # too; failure to inspect processes is fail-closed before updating.
    for executable in ("MaSoeurLaLune.exe","MaSoeurLaLune.console.exe"):
        result=subprocess.run(["tasklist","/FI","IMAGENAME eq "+executable,"/FO","CSV","/NH"],capture_output=True,text=True,timeout=8,check=True)
        if any(row and row[0].lower()==executable.lower() for row in csv.reader(result.stdout.splitlines())):
            return True
    return False

def verified_game_path(root:pathlib.Path,key:bytes) -> tuple[str,pathlib.Path]:
    current=read_pointer(root)["active"]
    directory=root/"versions"/current
    require_plain(root/"versions")
    require_plain(directory)
    exe=directory/"MaSoeurLaLune.exe"
    require_plain(exe)
    if key and not verified_folder(directory,authenticated_installed_manifest(root,current,key)):
        raise UpdateError("Installed version verification failed; no game executed")
    if not exe.is_file():
        raise UpdateError("Installed game executable missing")
    return current,exe

def main() -> int:
    if os.name != "nt":
        print("This launcher is for Windows.")
        return 1
    # The launcher is shipped in the user's extracted portable install root.
    # No path to the game's separate AppData saves is involved.
    import msvcrt
    root=pathlib.Path(sys.executable).parent if getattr(sys,"frozen",False) else pathlib.Path(__file__).resolve().parent
    require_plain(root)
    lock_path=root/".launcher.lock"
    require_plain(lock_path)
    with lock_path.open("a+b") as lock:
        lock.seek(0)
        if lock_path.stat().st_size==0:
            lock.write(b"0")
            lock.flush()
        lock.seek(0)
        try:
            msvcrt.locking(lock.fileno(),msvcrt.LK_NBLCK,1)
        except OSError:
            print("Game launcher already running.")
            return 1
        try:
            if game_running():
                print("Game already running. Updates are postponed.")
                return 1
        except (OSError,subprocess.SubprocessError):
            print("Could not verify that the game is closed.")
            return 1
        key=PINNED_PUBLISHER_PUBLIC_KEY_PEM
        if "--configure-updates" in sys.argv and not PREVIEW_BUILD:
            configure_launcher(root)
        settings=load_launcher_settings(root)
        # Preview and unprovisioned stable launchers are offline-only.
        if key and not PREVIEW_BUILD and settings["automatic_checks"] and "--offline" not in sys.argv and "--rollback" not in sys.argv and "--verify-only" not in sys.argv:
            try:
                result=check_and_update(root,key,settings,resource_enabled=RESOURCE_DELTA_ENABLED,launcher_lock_held=True,force_fixed="--fixed-update" in sys.argv)
                if result:
                    print("Updated to",result["version"],"Downloaded bytes:",result["downloaded"],"Reused bytes:",result.get("reused","resource-level"))
                    for note in result["changes"]:
                        print("•",note)
            except Exception as e:
                print("Update unavailable; current version kept:",str(e))
        else:
            print("Online updates disabled for preview/offline mode." if PREVIEW_BUILD or "--offline" in sys.argv else "Online updates disabled: publisher key not yet provisioned.")
        if "--rollback" in sys.argv:
            if not key:
                print("Authenticated rollback unavailable in preview.")
                return 1
            rollback(root,key)
        try:
            current,exe=verified_game_path(root,key)
        except (UpdateError,OSError) as exc:
            print(str(exc))
            return 1
        directory=exe.parent
        if "--verify-only" in sys.argv:
            if not key:
                raise UpdateError("Publisher trust not provisioned")
            print("Authentic installed Windows version",current)
            return 0
        # No shell and no elevation. Keep the launcher lock while game runs;
        # update only before a new game start, never over a running copy.
        args=[str(exe)]
        if PREVIEW_BUILD and "--preview-smoke" in sys.argv:
            console=directory/"MaSoeurLaLune.console.exe"
            require_plain(console)
            if not console.is_file():
                raise UpdateError("Preview smoke console missing")
            args=[str(console),"--headless","--fixed-fps","60","--quit-after","12000","--","--bot","--fast"]
        return subprocess.run(args,cwd=directory,check=False).returncode

if __name__=="__main__":
    raise SystemExit(main())
