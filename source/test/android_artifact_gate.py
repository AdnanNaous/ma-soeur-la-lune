#!/usr/bin/env python3
"""Exact signed APK install/upgrade smoke gate on a disposable emulator only.

No release mutation, no signing, no package uninstall, no ABI changes. A
physical-device acceptance run is separate. Tests create a real save through
the old game's UI and verify bytes before first launch of the upgraded app.
"""
import argparse, csv, hashlib, io, json, pathlib, re, subprocess, sys, time

PKG="com.vc351.masoeurlalune"
OLD_CERT="58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81"
OLD_SHA="80e9373610ac1731084be3d9117ff5dc2ade19f155886eafec64991330867e"
OLD_CODE=135
ARM={"arm64-v8a","armeabi-v7a"}
MAX_NEW=1_000_000_000

class Blocked(RuntimeError):pass

def run(args,timeout=30,binary=False,check=True):
    p=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=timeout,check=False)
    if check and p.returncode:raise Blocked(f"Command failed: {args[0]} {args[1:3]} ({p.returncode}): {p.stderr.decode(errors='replace')[-800:]}")
    return p.stdout if binary else p.stdout.decode(errors="replace")

def sha(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(1<<20),b""):h.update(b)
    return h.hexdigest()

def fingerprint(s):
    s=s.lower().replace(":","")
    if not re.fullmatch("[0-9a-f]{64}",s):raise Blocked("Malformed certificate or digest")
    return s

def parse_badging(text):
    pk=re.findall(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'",text,re.M)
    sdk=re.findall(r"^sdkVersion:'(\d+)'",text,re.M)
    activity=re.findall(r"^launchable-activity: name='([^']+)'",text,re.M)
    abi=re.findall(r"^native-code: (.+)$",text,re.M)
    if len(pk)!=1 or len(sdk)!=1 or len(activity)!=1 or len(abi)!=1:raise Blocked("Ambiguous APK badging")
    return {"package":pk[0][0],"code":int(pk[0][1]),"version":pk[0][2],"sdk":int(sdk[0]),"activity":activity[0],"abi":set(re.findall(r"'([^']+)'",abi[0]))}

def check_badging(meta,old,version,code):
    if meta["package"]!=PKG or meta["code"]!=code or meta["version"]!=version or meta["sdk"]!=(30 if old else 29):
        raise Blocked("Unexpected package/versionCode/minSDK")
    if not old and code<=OLD_CODE:raise Blocked("Candidate is not newer than previous release")
    if not meta["abi"] or not meta["abi"]<=ARM:raise Blocked("Shipping ABI must not be altered to pass test")

def verify_apk(path,expected_hash,expected_cert,version,code,api,aapt,signer,old=False):
    if not path.is_file() or sha(path)!=fingerprint(expected_hash):raise Blocked("APK SHA mismatch")
    if not old and path.stat().st_size>=MAX_NEW:raise Blocked("Candidate APK has not met the 1 GB target")
    badging=run([aapt,"dump","badging",str(path)],timeout=120)
    if "application-debuggable" in badging:raise Blocked("Debug APK is not acceptable")
    meta=parse_badging(badging);check_badging(meta,old,version,code)
    out=run([signer,"verify","--verbose","--print-certs","--min-sdk-version",str(api),"--max-sdk-version",str(api),str(path)],timeout=120)
    certs=re.findall(r"^Signer #\d+ certificate SHA-256 digest:\s*([a-fA-F0-9:]+)\s*$",out,re.M)
    if len(certs)!=1 or fingerprint(certs[0])!=fingerprint(expected_cert):raise Blocked("APK active signer differs from pinned certificate")
    if not old:
        if fingerprint(expected_cert)==OLD_CERT:raise Blocked("Candidate uses the publicly exposed old signing key")
        if not re.search(r"^Verified using v3 scheme .*: true$",out,re.M):raise Blocked("Candidate has no verified v3 signature")
        lin=run([signer,"lineage","--in",str(path),"--print-certs","-v"],timeout=120)
        rows=list(re.finditer(r"^Signer #(\d+) in lineage certificate SHA-256 digest:\s*([a-fA-F0-9:]+)\s*$",lin,re.M))
        if len(rows)!=2 or [fingerprint(m.group(2)) for m in rows]!=[OLD_CERT,fingerprint(expected_cert)]:raise Blocked("Wrong embedded signing lineage")
        old_caps=lin[rows[0].end():rows[1].start()]
        for key,value in {"installed data":"true","shared UID":"false","permission":"false","rollback":"false","auth":"false"}.items():
            if re.findall(r"^Has "+re.escape(key)+r" capability\s*:\s*(true|false)\s*$",old_caps,re.M)!=[value]:
                raise Blocked("Unsafe old signer capability: "+key)
    return meta

class Device:
    def __init__(self,serial):
        if not re.fullmatch("emulator-[0-9]+",serial):raise Blocked("Refusing non-emulator device")
        self.prefix=["adb","-s",serial]
    def adb(self,*args,timeout=30,binary=False,check=True):
        return run(self.prefix+list(args),timeout=timeout,binary=binary,check=check)
    def shell(self,*args,timeout=30):
        return self.adb("shell",*args,timeout=timeout).strip()
    def probe(self,api):
        if self.shell("getprop","ro.kernel.qemu")!="1":raise Blocked("Not a disposable Android emulator")
        actual=int(self.shell("getprop","ro.build.version.sdk"))
        if actual!=api:raise Blocked(f"Wrong device API: {actual}")
        abi=set(self.shell("getprop","ro.product.cpu.abilist").split(","))
        bridge=self.shell("getprop","ro.dalvik.vm.native.bridge")
        print("Emulator API",actual,"ABI",sorted(abi),"native bridge",bridge)
        if not abi&ARM:raise Blocked("UNSUPPORTED_TEST_ENVIRONMENT: emulator does not advertise ARM application ABI")
        if self.adb("shell","pm","path",PKG,check=False).strip().startswith("package:"):raise Blocked("Refusing emulator that already has the game; use a fresh AVD")
    def root_lab(self):
        self.adb("root",timeout=30)
        self.adb("wait-for-device",timeout=45)
        if self.shell("id","-u")!="0":raise Blocked("Lab emulator root unavailable; cannot independently inspect release app save")
    def install(self,path,replace=False):
        out=self.adb("install",*(["-r"] if replace else []),str(path),timeout=420)
        if "Success" not in out:raise Blocked("Android PackageInstaller rejected APK: "+out)
    def package_state(self):
        dump=self.shell("dumpsys","package",PKG,timeout=30)
        code=re.search(r"\bversionCode=(\d+)",dump)
        uid=re.search(r"(?m)^\s*userId=(\d+)",dump)
        if uid is None:uid=re.search(r"(?m)^\s*appId=(\d+)",dump)
        if not code or not uid:raise Blocked("Package identity unavailable after installation")
        return int(code.group(1)),int(uid.group(1))
    def launch(self,activity):
        out=self.shell("am","start","-W","-n",PKG+"/"+activity,timeout=90)
        if "Error" in out or "Exception" in out:raise Blocked("Launch failed: "+out)
    def screenshot(self,path):
        data=self.adb("exec-out","screencap","-p",binary=True,timeout=30)
        if not data.startswith(b"\x89PNG"):raise Blocked("No valid screenshot")
        path.write_bytes(data)
    def save_path(self):
        p=self.adb("shell","find",f"/data/user/0/{PKG}/files","-maxdepth","4","-name","save.json","-type","f",timeout=15,check=False).strip()
        rows=[x for x in p.splitlines() if x.startswith(f"/data/user/0/{PKG}/files/") and x.endswith("/save.json")]
        if len(rows)>1:raise Blocked("Ambiguous save paths")
        return rows[0] if rows else ""
    def read_save(self,path):
        raw=self.adb("exec-out","cat",path,binary=True)
        j=json.loads(raw)
        if not isinstance(j,dict) or not isinstance(j.get("cp"),str) or not isinstance(j.get("hp"),(int,float)) or not isinstance(j.get("flags"),dict):raise Blocked("Game save schema missing")
        return raw,j
    def title_process(self):
        if not self.shell("pidof",PKG):raise Blocked("Game process did not remain running")

def find_text_box(image, phrase):
    tsv=run(["tesseract",str(image),"stdout","--psm","11","tsv"],timeout=20)
    grouped={}
    for row in csv.DictReader(io.StringIO(tsv),delimiter="\t"):
        if row.get("level")!="5":continue
        try: conf=float(row["conf"])
        except ValueError:continue
        text=row.get("text","").strip()
        if conf<40 or not text:continue
        key=tuple(row[k] for k in ("page_num","block_num","par_num","line_num"))
        grouped.setdefault(key,[]).append((text.lower(),int(row["left"]),int(row["top"]),int(row["width"]),int(row["height"])))
    wanted=phrase.lower().split()
    for words in grouped.values():
        for i in range(len(words)-len(wanted)+1):
            part=words[i:i+len(wanted)]
            if [x[0] for x in part]!=wanted:continue
            l=min(x[1] for x in part);t=min(x[2] for x in part);r=max(x[1]+x[3] for x in part);b=max(x[2]+x[4] for x in part)
            return (l+r)//2,(t+b)//2
    return None

def wait_tap(dev,evidence,phrase,seconds):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        shot=evidence/"old-title.png"
        dev.screenshot(shot)
        box=find_text_box(shot,phrase)
        if box:
            dev.shell("input","tap",str(box[0]),str(box[1]))
            return
        time.sleep(5)
    raise Blocked(f"Could not identify the actual {phrase!r} button; no guessed taps performed")

def create_old_save(dev,evidence):
    wait_tap(dev,evidence,"New Game",120)
    end=time.monotonic()+300
    while time.monotonic()<end:
        path=dev.save_path()
        if path:
            raw,j=dev.read_save(path)
            (evidence/"old-save.json").write_bytes(raw)
            dev.screenshot(evidence/"old-play.png")
            return path
        # Only tap a confirmed visible skip button. Never invent save data.
        shot=evidence/"old-intro.png";dev.screenshot(shot)
        box=find_text_box(shot,"Skip")
        if box:dev.shell("input","tap",str(box[0]),str(box[1]))
        time.sleep(10)
    raise Blocked("Old game did not produce a save through its actual UI; cannot claim save preservation")

def execute(a):
    d=Device(a.serial);d.probe(a.api)
    if a.probe_only:return
    a.evidence.mkdir(parents=True,exist_ok=False)
    new=verify_apk(a.new,a.new_sha,a.new_cert,a.new_version,a.new_code,a.api,a.aapt,a.apksigner)
    report={"api":a.api,"candidate_sha256":a.new_sha,"versionCode":a.new_code,"emulator_only":True}
    if a.api>=30:
        if not a.old:raise Blocked("Need the exact old official APK for upgrade test")
        old=verify_apk(a.old,OLD_SHA,OLD_CERT,"4.1.2",OLD_CODE,a.api,a.aapt,a.apksigner,old=True)
        d.root_lab()
        d.install(a.old)
        old_state=d.package_state()
        if old_state[0]!=OLD_CODE:raise Blocked("Old version did not install")
        d.launch(old["activity"])
        save=create_old_save(d,a.evidence)
        d.shell("am","force-stop",PKG)
        before,_=d.read_save(save)
        # No uninstall, clear, or signature bypass. Real Android upgrade.
        d.install(a.new,replace=True)
        state=d.package_state()
        if state!=(a.new_code,old_state[1]):raise Blocked("VersionCode/UID not preserved by upgrade")
        after,_=d.read_save(save)
        if after!=before:raise Blocked("Game-generated save bytes changed before upgraded app launched")
        report.update({"old_versionCode":OLD_CODE,"same_uid":True,"save_before_upgrade_sha256":hashlib.sha256(before).hexdigest(),"save_retained_exact_prelaunch":True})
    else:
        if a.old:raise Blocked("API29 clean install must not receive the Android 11-only old APK")
        d.install(a.new)
        if d.package_state()[0]!=a.new_code:raise Blocked("Wrong clean install version")
        report["clean_install"]=True
    d.launch(new["activity"])
    time.sleep(20)
    d.title_process()
    d.screenshot(a.evidence/"new-launch.png")
    # Capture logs/screens for real review, rather than claiming visual success
    # merely because a process remained alive.
    (a.evidence/"logcat.txt").write_text(d.adb("logcat","-d","-t","1000",timeout=30))
    report["launch_process_alive"]=True
    report["visual_review_required"]=True
    report["gameplay_resume_verified"]=False
    (a.evidence/"result.json").write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps(report))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--serial",default="emulator-5554")
    p.add_argument("--api",type=int,required=True,choices=[29,30,31,32,33,34,35,36])
    p.add_argument("--probe-only",action="store_true")
    p.add_argument("--new",type=pathlib.Path)
    p.add_argument("--old",type=pathlib.Path)
    p.add_argument("--new-sha")
    p.add_argument("--new-cert")
    p.add_argument("--new-version")
    p.add_argument("--new-code",type=int)
    p.add_argument("--aapt",default="aapt")
    p.add_argument("--apksigner",default="apksigner")
    p.add_argument("--evidence",type=pathlib.Path)
    a=p.parse_args()
    if not a.probe_only and not all((a.new,a.new_sha,a.new_cert,a.new_version,a.new_code,a.evidence)):p.error("Exact candidate path, SHA, cert, version, code and evidence required")
    try:execute(a)
    except (Blocked,OSError,ValueError,subprocess.TimeoutExpired) as e:
        print("ANDROID_DEVICE_GATE_NOT_PASSED:",e,file=sys.stderr)
        sys.exit(1)
