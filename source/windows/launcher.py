"""Windows launcher source. A reviewed stable build embeds a publisher key.

No key means offline-only launch; a preview never accepts network updates.
Packaging and trust provisioning are deliberately separate from Android APK CI.
"""
from __future__ import annotations
import csv
import json
import os
import pathlib
import shutil
import tempfile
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
    digest, file_hash, read_pointer, require_plain, rollback, verified_folder, version, plan_update)

# Build-time provisioned immutable publisher public key. Never accept a
# public key from a server, downloaded file, command line or settings.
from publisher_trust import PINNED_PUBLISHER_PUBLIC_KEY_PEM, PREVIEW_BUILD, RESOURCE_DELTA_ENABLED

API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/latest"
TAG_API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases/tags/"
LIST_API = "https://api.github.com/repos/AdnanNaous/ma-soeur-la-lune/releases?per_page=5&page="
MAX_RELEASE_PAGES = 6
CHANNEL_INDEX_URL = "https://raw.githubusercontent.com/AdnanNaous/ma-soeur-la-lune/main/windows-releases.json"
MAX_CHANNEL_INDEX = 4096
MAX_STABLE_RELEASE_JSON = 65536
BASE = "https://github.com/AdnanNaous/ma-soeur-la-lune/releases/download/"
TAG_PREFIX = "ma-soeur-la-lune-"
WINDOWS_TAG_PREFIX = "ma-soeur-la-lune-windows-"
LAUNCHER_NAME = "MaSoeurLaLuneLauncher.exe"
SETUP_NAME = "MaSoeurLaLune-Launcher-Setup.exe"
FULL_ZIP_NAME = "MaSoeurLaLune-Windows.zip"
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
    """Exact canonical release or index HTTP 404 indicates absence."""

def patch_release_api(base_version:str,target_version:str) -> str:
    return TAG_API+D.release_tag(base_version,target_version)

def literal_asset_url(base_version:str,target_version:str,name:str) -> str:
    if not isinstance(name,str) or re.fullmatch(r"winpck-[0-9a-f]{64}\.bin",name) is None:
        raise UpdateError("Invalid signed PCK literal basename")
    return BASE+D.release_tag(base_version,target_version)+"/"+name

def windows_stable_tag(release: str) -> str:
    version(release)
    return WINDOWS_TAG_PREFIX+release

def stable_tag_version(tag: object) -> str | None:
    # Dedicated desktop releases must not take Android's global Latest.
    # Legacy shared numeric releases remain readable; every other suffix
    # (Lite, chunk, patch, or old offline/retention title) is ignored.
    if not isinstance(tag,str):
        return None
    for prefix in (WINDOWS_TAG_PREFIX,TAG_PREFIX):
        if tag.startswith(prefix):
            release=tag[len(prefix):]
            try:
                version(release)
                return release
            except (UpdateError,TypeError,ValueError):
                return None
    return None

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
        if stable_tag_version(tag) is not None:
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

def approved_stable_tag_api(url:str) -> bool:
    if not isinstance(url,str) or not url.startswith(TAG_API+WINDOWS_TAG_PREFIX):
        return False
    tag=url[len(TAG_API):]
    release=stable_tag_version(tag)
    return release is not None and tag==windows_stable_tag(release)

def channel_index(raw:bytes)->dict:
    if not 0<len(raw)<=MAX_CHANNEL_INDEX:
        raise UpdateError("Invalid Windows channel index length")
    def unique(pairs):
        out={}
        for k,v in pairs:
            if k in out:
                raise UpdateError("Duplicate Windows channel index key")
            out[k]=v
        return out
    try:
        p=json.loads(raw,object_pairs_hook=unique)
    except (ValueError,UnicodeError) as err:
        raise UpdateError("Invalid Windows channel index JSON") from err
    fields={"schema","version","tag","manifest_sha256","signature_sha256","manifest_bytes","signature_bytes"}
    if not isinstance(p,dict) or set(p)!=fields or type(p["schema"]) is not int or p["schema"]!=1:
        raise UpdateError("Invalid Windows channel index schema")
    if not isinstance(p["version"],str) or p["tag"]!=windows_stable_tag(p["version"]):
        raise UpdateError("Invalid Windows channel index tag")
    if type(p["manifest_bytes"]) is not int or not 0<p["manifest_bytes"]<=MAX_MANIFEST or type(p["signature_bytes"]) is not int or p["signature_bytes"]!=64:
        raise UpdateError("Invalid Windows channel index metadata lengths")
    for name in ("manifest_sha256","signature_sha256"):
        if not isinstance(p[name],str) or re.fullmatch(r"[0-9a-f]{64}",p[name]) is None:
            raise UpdateError("Invalid Windows channel index digest")
    return p

def bounded_get(url: str, max_size: int, *, asset: bool = False, exact: int | None = None) -> bytes:
    # Caller creates initial GitHub URL from validated version and filename;
    # this function also rejects any unapproved initial origin/path.
    if url != API and not any(url == LIST_API+str(page) for page in range(1,MAX_RELEASE_PAGES+1)) and not (asset and approved_asset_url(url)) and not (not asset and (approved_patch_api(url) or approved_stable_tag_api(url) or url==CHANNEL_INDEX_URL)):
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
        if err.code==404 and not asset and (approved_patch_api(url) or approved_stable_tag_api(url) or url==CHANNEL_INDEX_URL):
            err.close()
            raise ReleaseNotFound("Canonical release or index not found") from None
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
    latest=stable_tag_version(tag)
    if latest is None:
        return None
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
    # The complete compressed installer is an upper transfer ceiling.
    # Older shared releases might omit this asset. Its exact canonical
    # dedicated URL and GitHub size/digest are mandatory when it exists.
    zips=[a for a in assets if isinstance(a,dict) and a.get("name")==FULL_ZIP_NAME]
    if zips:
        if len(zips)!=1:
            raise UpdateError("Duplicate full Windows installer metadata")
        a=zips[0]; url=BASE+tag+"/"+FULL_ZIP_NAME
        if a.get("state")!="uploaded" or a.get("browser_download_url")!=url or type(a.get("size")) is not int or not 0<a["size"]<2147483648 or not isinstance(a.get("digest"),str) or re.fullmatch(r"sha256:[0-9a-f]{64}",a["digest"]) is None:
            raise UpdateError("Invalid full Windows installer metadata")
        result[FULL_ZIP_NAME]=(url,a["size"],a["digest"][7:])
    return latest,result

def pick_windows_release(best,found):
    if found is None:
        return best
    if best is None or version(found[0])>version(best[0]):
        return found
    if version(found[0])==version(best[0]):
        # Shared historical tags and new dedicated tags may contain the same
        # signed manifest. Do not silently choose conflicting equal versions.
        if any(found[1][k][1:]!=best[1][k][1:] for k in (MANIFEST_NAME,SIGNATURE_NAME)):
            raise UpdateError("Conflicting stable metadata for the same Windows version")
        if found[1][MANIFEST_NAME][0].startswith(BASE+windows_stable_tag(found[0])+"/"):
            return found
    return best

def legacy_windows_release(installed: str) -> tuple[str,dict] | None:
    # Android Latest remains independent. Always inspect bounded stable history,
    # even when Latest is an old shared Windows release.
    best=stable_release(json.loads(bounded_get(API,MAX_RELEASE_JSON)),installed)
    for page in range(1,MAX_RELEASE_PAGES+1):
        values=json.loads(bounded_get(LIST_API+str(page),MAX_RELEASE_JSON))
        if not isinstance(values,list):
            raise UpdateError("Invalid release history")
        for item in values:
            best=pick_windows_release(best,stable_release(item,installed))
        if len(values)<5:
            break
    return best

def latest_windows_release(installed: str) -> tuple[str,dict] | None:
    # Index is an efficient discovery hint, never a source of publisher trust.
    # Missing/unreachable index preserves legacy history discovery. A malformed
    # or disagreeing index is a server integrity error, not an alternate route.
    try:
        raw=bounded_get(CHANNEL_INDEX_URL,MAX_CHANNEL_INDEX)
    except (ReleaseNotFound,urllib.error.URLError,TimeoutError,OSError):
        return legacy_windows_release(installed)
    p=channel_index(raw)
    if version(p["version"])<=version(installed):
        return None
    payload=json.loads(bounded_get(TAG_API+p["tag"],MAX_STABLE_RELEASE_JSON))
    if not isinstance(payload,dict) or payload.get("tag_name")!=p["tag"]:
        raise UpdateError("Windows index disagrees with canonical release")
    found=stable_release(payload,installed)
    if found is None or found[0]!=p["version"]:
        raise UpdateError("Indexed Windows release is not eligible")
    for name,kind in ((MANIFEST_NAME,"manifest"),(SIGNATURE_NAME,"signature")):
        if found[1][name][1:]!=(p[kind+"_bytes"],p[kind+"_sha256"]):
            raise UpdateError("Windows index metadata disagrees with release")
    # check_and_update still authenticates the downloaded signed manifest.
    return found

def load_launcher_settings(root:pathlib.Path) -> dict:
    path=root/"launcher-settings.json"
    require_plain(path)
    if not path.is_file() or path.stat().st_size>2048:
        return dict(DEFAULT_SETTINGS)
    try:
        payload=json.loads(path.read_bytes())
        if isinstance(payload,dict):
            return dict(DEFAULT_SETTINGS,automatic_checks=payload["automatic_checks"] if type(payload.get("automatic_checks")) is bool else True)
    except (ValueError,OSError):
        pass
    return dict(DEFAULT_SETTINGS)

def configure_launcher(root:pathlib.Path) -> None:
    import tempfile
    values=load_launcher_settings(root)
    answer=input("Automatically check for new versions? [y/n, Enter keeps "+("yes" if values["automatic_checks"] else "no")+"] ").strip().lower()
    if answer in ("y","yes","n","no"):
        values["automatic_checks"]=answer.startswith("y")
    # Every game-data download requires an explicit decision. Old opt-ins
    # cannot force downloads after this launcher migration.
    values["automatic_downloads"]=values["allow_metered_or_unknown"]=False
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
    return plan["missing_bytes"]>0

def desktop_decision(title:str,message:str,action:str)->bool:
    # Local Tk window with explicit action and safe default Later.
    # Frozen Windows launchers include Tk; if UI fails, download nothing.
    import tkinter as tk
    from tkinter import ttk
    window=tk.Tk()
    answer=False
    try:
        window.title(title)
        window.resizable(False,False)
        panel=ttk.Frame(window,padding=18)
        panel.grid()
        ttk.Label(panel,text=message,justify="left",wraplength=460).grid(row=0,column=0,columnspan=2,sticky="w",pady=(0,16))
        def close(approved=False):
            nonlocal answer
            answer=approved
            window.destroy()
        ttk.Button(panel,text=action,command=lambda:close(True)).grid(row=1,column=0,padx=(0,8),sticky="e")
        later=ttk.Button(panel,text="Later",command=close)
        later.grid(row=1,column=1,sticky="w")
        later.focus_set()
        window.bind("<Escape>",lambda _:close())
        window.protocol("WM_DELETE_WINDOW",close)
        window.mainloop()
        return answer
    finally:
        try:
            if window.winfo_exists(): window.destroy()
        except tk.TclError:
            pass

def approve_download(plan:dict, settings:dict, unmetered:bool=False, *, force_fresh:bool=False, resource:bool=False) -> bool:
    missing=plan["missing_bytes"]
    total=plan["payload_bytes"]
    lines=["Resource-level compressed patch:" if resource else "Fixed-block update:",
        f"Actual download: {missing:,} bytes ({missing/1_000_000:.1f} MB).",
        f"Free storage: {plan['free_space']/1_000_000:.1f} MB; required: {plan['required_space']/1_000_000:.1f} MB."]
    if not resource and missing==plan["unique_payload_bytes"] and missing>0:
        lines.append("There are no reusable blocks. This downloads the full game data.")
    elif total>0:
        lines.append("Current game and your saved progress will be kept.")
    target=plan.get("target_version","")
    if target:
        version(target)
        lines.insert(0,"Version "+target+" is available.")
    message="\n".join(lines)
    print(message)
    if plan["free_space"]<plan["required_space"]:
        print("Not enough space. Current game kept.")
        return False
    if os.name=="nt" and getattr(sys,"frozen",False):
        try:
            return desktop_decision("Ma Sœur, la Lune - Update available",message,"Update")
        except Exception:
            print("Update window unavailable. No download started.")
            return False
    if not sys.stdin.isatty():
        return False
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

def efficient_transfer_allowed(plan,assets):
    # The installed game remains playable when a patch is larger than a
    # complete compressed download. Never silently download it anyway.
    full=assets.get(FULL_ZIP_NAME)
    if full is None:
        # Legacy numeric shared releases did not always carry Windows ZIP.
        # Fail closed for payloads without a verified full-download ceiling.
        if plan["missing_bytes"]>0:
            print("Cannot verify a complete-download size. Current version kept.")
            return False
        return True
    url,size,_=full
    missing=plan["missing_bytes"]
    if missing<size:
        return True
    message=(f"This update needs {missing:,} bytes ({missing/1_000_000:.1f} MB), "
             f"but the complete compressed game is smaller: {size:,} bytes "
             f"({size/1_000_000:.1f} MB). The current game and saved progress "
             "are unchanged. Downloading a complete game is optional; no update transfer has begun.")
    print(message)
    if os.name=="nt" and getattr(sys,"frozen",False):
        try:
            if desktop_decision("Ma Sœur, la Lune - Complete download is smaller",message,"Open full download"):
                # URL originates from the strict dedicated release metadata.
                import webbrowser
                webbrowser.open(url)
        except Exception:
            pass
    return False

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
            plan["target_version"]=latest
            if not efficient_transfer_allowed(plan,assets):
                return None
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
    plan["target_version"]=latest
    if not efficient_transfer_allowed(plan,assets):
        return None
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

def verify_migration_base(root:pathlib.Path,key:bytes)->str:
    if not key:
        raise UpdateError("Publisher trust not provisioned")
    D.plain_chain(root)
    if not root.is_dir():
        raise UpdateError("Select the extracted game folder")
    pointer=read_pointer(root)
    active=pointer["active"]
    require_plain(root/"versions")
    manifest=authenticated_installed_manifest(root,active,key)
    if manifest["schema"]!=2 or manifest["chunk_namespace"]!=CHUNK_NAMESPACE or not verified_folder(root/"versions"/active,manifest):
        raise UpdateError("Unsigned, altered, or unsupported installation; use official initial package")
    return active

def migrate_launcher(source:pathlib.Path,root:pathlib.Path,key:bytes,*,launcher_lock_held:bool=False)->str:
    # Caller holds the Windows launcher mutex and has checked game_running()
    # after explicit consent. Only the launcher executable may be changed.
    if not launcher_lock_held:
        raise UpdateError("Launcher migration lock required")
    active=verify_migration_base(root,key)
    D.plain_chain(source)
    target=root/LAUNCHER_NAME
    backup=root/"MaSoeurLaLuneLauncher.offline.exe"
    require_plain(target)
    require_plain(backup)
    if not source.is_file() or not 0<source.stat().st_size<128*1024*1024 or not target.is_file():
        raise UpdateError("Missing existing launcher or setup executable")
    source_digest=file_hash(source)
    original_digest=file_hash(target)
    if source_digest==original_digest:
        return active
    if backup.exists() and (not backup.is_file() or file_hash(backup)!=original_digest):
        raise UpdateError("An unrelated launcher backup exists; no file changed")
    # Copy both streams into same-directory exclusive temporary files. A
    # failed backup or replacement leaves current game, saves, and pointer.
    def staged_copy(origin:pathlib.Path,expected:str)->pathlib.Path:
        tmp=None
        try:
            with tempfile.NamedTemporaryFile(dir=root,prefix=".launcher-",delete=False) as out, origin.open("rb") as inp:
                tmp=pathlib.Path(out.name)
                shutil.copyfileobj(inp,out,1024*1024)
                out.flush()
                os.fsync(out.fileno())
            if file_hash(tmp)!=expected:
                raise UpdateError("Launcher copy verification failed")
            return tmp
        except BaseException:
            if tmp is not None: tmp.unlink(missing_ok=True)
            raise
    new=staged_copy(source,source_digest)
    old=None
    try:
        if not backup.exists():
            old=staged_copy(target,original_digest)
            # Same-folder exclusive hard link: fail rather than overwrite a
            # backup that appeared during the copy (Windows and test hosts).
            os.link(old,backup)
        require_plain(target)
        if file_hash(target)!=original_digest:
            raise UpdateError("Current launcher changed during setup")
        os.replace(new,target)
    finally:
        new.unlink(missing_ok=True)
        if old is not None: old.unlink(missing_ok=True)
    return active

def select_install_root()->pathlib.Path|None:
    import tkinter as tk
    from tkinter import filedialog
    window=tk.Tk()
    window.withdraw()
    try:
        picked=filedialog.askdirectory(parent=window,title="Choose the extracted Ma Sœur, la Lune game folder",mustexist=True)
        return pathlib.Path(picked) if picked else None
    finally:
        window.destroy()

def acquire_launcher_lock(root:pathlib.Path):
    import msvcrt
    path=root/".launcher.lock"
    require_plain(path)
    lock=path.open("a+b")
    try:
        lock.seek(0)
        if path.stat().st_size==0:
            lock.write(b"0")
            lock.flush()
        lock.seek(0)
        msvcrt.locking(lock.fileno(),msvcrt.LK_NBLCK,1)
        return lock
    except BaseException:
        lock.close()
        raise

def setup_online_launcher(source:pathlib.Path,key:bytes)->int:
    # Existing offline binaries cannot receive this feature through a server
    # flag. This one-time small standalone bootstrap is the only migration.
    try:
        root=source.parent if (source.parent/"current.json").is_file() else select_install_root()
        if root is None: return 0
        active=verify_migration_base(root,key)
        if not desktop_decision("Enable game updates","Verified installed version "+active+". Install the new update launcher only? No game files or saves will be changed.","Install launcher"):
            return 0
        with acquire_launcher_lock(root):
            if game_running():
                raise UpdateError("Close the game before installing the launcher")
            migrate_launcher(source,root,key,launcher_lock_held=True)
        return subprocess.run([str(root/LAUNCHER_NAME)],cwd=root,check=False).returncode
    except Exception as exc:
        print("Launcher setup unavailable:",str(exc))
        try:
            desktop_decision("Launcher setup unavailable",str(exc),"Close")
        except Exception:
            pass
        return 1

def main() -> int:
    if os.name != "nt":
        print("This launcher is for Windows.")
        return 1
    # The launcher is shipped in the user's extracted portable install root.
    # No path to the game's separate AppData saves is involved.
    source=pathlib.Path(sys.executable) if getattr(sys,"frozen",False) else pathlib.Path(__file__).resolve()
    root=source.parent
    require_plain(root)
    key=PINNED_PUBLISHER_PUBLIC_KEY_PEM
    if getattr(sys,"frozen",False) and key and not PREVIEW_BUILD and (
        source.name.casefold()==SETUP_NAME.casefold() or "--setup" in sys.argv or not (root/"current.json").is_file()):
        return setup_online_launcher(source,key)
    try:
        lock=acquire_launcher_lock(root)
    except OSError:
        print("Game launcher already running or inaccessible.")
        return 1
    with lock:
        try:
            if game_running():
                print("Game already running. Updates are postponed.")
                return 1
        except (OSError,subprocess.SubprocessError):
            print("Could not verify that the game is closed.")
            return 1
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
