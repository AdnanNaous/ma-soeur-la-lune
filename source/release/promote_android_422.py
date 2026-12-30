#!/usr/bin/env python3
"""Metadata-only Android release promotion; default is read-only preflight.
Use only after the paired signed package matrix and native fixture are verified.
No asset uploads, rebuilds, tag deletion, or changes to prior published releases.
"""
from __future__ import annotations
import argparse, json, pathlib, subprocess, sys, time, urllib.request, urllib.error

if not __debug__:
    raise RuntimeError("Never run promotion with Python optimization: assertions are security gates")

REPO = "AdnanNaous/ma-soeur-la-lune"
FILE = pathlib.Path(__file__).with_name("android-422-promotion-pins.json")
CANONICAL = {"full": "ma-soeur-la-lune-4.2.2", "lite": "ma-soeur-la-lune-4.2.2-lite"}

def api(path, method="GET", data=None, *, optional=False):
    cmd = ["gh", "api", "--method", method, path]
    if data is not None:
        cmd += ["--input", "-"]
    p = subprocess.run(cmd, input=json.dumps(data) if data is not None else None,
                       text=True, capture_output=True)
    if p.returncode:
        if optional and method == "GET" and "(HTTP 404)" in p.stderr: return None
        raise RuntimeError(f"{method} {path}: {p.stderr.strip()}")
    return json.loads(p.stdout) if p.stdout.strip() else None

def release(rid):
    return api(f"repos/{REPO}/releases/{rid}")

def releases():
    rows = []
    for page in range(1, 21):
        batch = api(f"repos/{REPO}/releases?per_page=100&page={page}")
        rows += batch
        if len(batch) < 100: return rows
    raise ValueError("release list exceeds bounded audit")

def assets(r):
    a = r["assets"]
    assert all(x["state"] == "uploaded" and x["digest"].startswith("sha256:") for x in a)
    out = {x["name"]: [x["size"], x["digest"]] for x in a}
    assert len(out) == len(a), "duplicate asset names"
    return out

def asset_ids(r):
    return sorted((x["id"], x["name"], x["size"], x["digest"]) for x in r["assets"])

def snapshot(r):
    return {k:r[k] for k in ("id","tag_name","target_commitish","name","draft","prerelease","body")} | {"assets":asset_ids(r)}

def tag_target(tag):
    r = api(f"repos/{REPO}/git/ref/tags/{tag}", optional=True)
    if r is None: return None
    obj = r["object"]
    for _ in range(5):
        if obj["type"] == "commit": return obj["sha"]
        assert obj["type"] == "tag", f"unsupported tag object {obj}"
        obj = api(f"repos/{REPO}/git/tags/{obj['sha']}")["object"]
    raise ValueError("annotated tag chain exceeds bound")

def assert_success(run_id, sha, names, step):
    run = api(f"repos/{REPO}/actions/runs/{run_id}")
    assert run["head_sha"] == sha and run["status"] == "completed" and run["conclusion"] == "success", "workflow not verified"
    jobs = api(f"repos/{REPO}/actions/runs/{run_id}/jobs?per_page=100")["jobs"]
    assert {j["name"] for j in jobs} == set(names)
    for j in jobs:
        assert j["conclusion"] == "success"
        assert any(s["name"] == step and s["conclusion"] == "success" for s in j["steps"])

def validate_candidate(r, pin, edition, source):
    canonical = CANONICAL[edition]
    temporary = canonical + "-native-" + source[:12]
    assert r["id"] == pin["id"] and r["target_commitish"] == source
    assert r["prerelease"] is False and assets(r) == pin["assets"], "candidate assets do not match signed CI evidence"
    assert (r["draft"] is True and r["tag_name"] == temporary) or (r["draft"] is False and r["tag_name"] == canonical)
    if not r["draft"]:
        assert tag_target(canonical) == source

def assert_all(pins):
    assert pins["version"]=="4.2.2" and pins["version_code"]==138 and pins["active_signer_sha256"]=="ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204"
    src = pins["source_sha"]
    assert_success(pins["matrix_run"], src, ["candidate (full)","candidate (lite)"], "Retain verified candidate as private draft until owner device verification")
    assert_success(pins["native_run"], pins["native_sha"], ["native (29)","native (35)"], "Actual Godot Java reflection, base APK read, reconstruction, installer and preserved save")
    rows = releases()
    by_id = {r["id"]:r for r in rows}
    new_ids = {x["id"] for x in pins["new"].values()}
    old_ids = {x["id"] for x in pins["old"].values()}
    assert len(new_ids) == 2 and len(old_ids) == 2 and new_ids.isdisjoint(old_ids)
    for edition in ("lite","full"):
        pin = pins["new"][edition]
        r = by_id[pin["id"]]
        validate_candidate(r,pin,edition,src)
        old = by_id[pins["old"][edition]["id"]]
        retention = CANONICAL[edition] + "-retained-qa-" + str(old["id"])
        assert old["draft"] is True and old["tag_name"] in (CANONICAL[edition],retention)
        assert old["target_commitish"] == pins["old"][edition]["source_sha"] and assets(old) == pins["old"][edition]["assets"], "old private QA metadata changed"
        assert old["id"] != r["id"]
        # Never move or delete a Git ref. A mismatched canonical ref blocks before mutation.
        target = tag_target(CANONICAL[edition])
        assert target is None or target == src, f"canonical Git ref collision: {CANONICAL[edition]}"
        for other in rows:
            if other["id"] not in (old["id"],r["id"]):
                assert other["tag_name"] not in (CANONICAL[edition],retention), "unexpected canonical/retention collision"
    previous = {r["id"]:snapshot(r) for r in rows if not r["draft"] and r["id"] not in new_ids}
    # Preserve former channel and Windows independently, including all assets and notes.
    for tag, pin in pins["prior_public"].items():
        found = [r for r in rows if not r["draft"] and r["tag_name"]==tag]
        assert len(found)==1 and found[0]["id"]==pin["id"] and assets(found[0])==pin["assets"], f"prior public pin changed: {tag}"
    latest = api(f"repos/{REPO}/releases/latest")
    assert latest["tag_name"] in (pins["prior_full_tag"], CANONICAL["full"]), "unexpected Latest before promotion"
    return previous

def public_readback(edition,pin,source):
    tag=CANONICAL[edition]
    # This is deliberately anonymous; an authenticated draft is not public evidence.
    url=f"https://api.github.com/repos/{REPO}/releases/tags/{tag}"
    last=None
    for attempt in range(8):
        try:
            with urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":"msll-release-verifier"}),timeout=15) as f:
                r=json.load(f)
            validate_candidate(r,pin,edition,source)
            assert r["draft"] is False
            for a in r["assets"]:
                assert a["browser_download_url"] == f"https://github.com/{REPO}/releases/download/{tag}/{a['name']}"
            print("PUBLIC_ANONYMOUS_PIN_VERIFIED",edition,r["id"],r["tag_name"],json.dumps(assets(r),sort_keys=True))
            return
        except (urllib.error.URLError, AssertionError, KeyError, ValueError) as e:
            last=e
            if attempt<7: time.sleep(5)
    raise RuntimeError(f"public readback failed for {tag}: {last}")

def patch(rid, data):
    return api(f"repos/{REPO}/releases/{rid}", "PATCH", data)

def run(apply):
    pins = json.loads(FILE.read_text())
    previous = assert_all(pins)
    source = pins["source_sha"]
    print("PREFLIGHT_OK", source, pins["matrix_run"], pins["native_run"])
    if not apply:
        print("READ_ONLY: no releases changed")
        return
    for edition in ("lite","full"):
        old = release(pins["old"][edition]["id"])
        assert old["draft"] is True and old["target_commitish"] == pins["old"][edition]["source_sha"] and assets(old) == pins["old"][edition]["assets"]
        retention = CANONICAL[edition] + "-retained-qa-" + str(old["id"])
        if old["tag_name"] != retention:
            saved = patch(old["id"], {"tag_name":retention, "draft":True})
            assert saved["draft"] is True and saved["tag_name"] == retention
            assert asset_ids(saved) == asset_ids(old) and saved["target_commitish"] == old["target_commitish"]
            print("RETAINED_PRIVATE_QA", old["id"], retention)
    # Lite canonical stable first WITHOUT Latest, then Full canonical stable as Latest.
    for edition in ("lite","full"):
        pin = pins["new"][edition]
        before = release(pin["id"])
        validate_candidate(before,pin,edition,source)
        if before["draft"]:
            after = patch(before["id"], {"tag_name":CANONICAL[edition],"target_commitish":source,
                "name":pin["title"], "body":pin["notes"], "draft":False,"prerelease":False,
                "make_latest":"true" if edition=="full" else "false"})
            validate_candidate(after,pin,edition,source)
            assert asset_ids(after) == asset_ids(before), "assets changed during metadata-only promotion"
            print("PUBLISHED_VERIFIED",edition,after["id"],after["tag_name"])
        else:
            print("ALREADY_PUBLISHED_VERIFIED",edition,before["id"],before["tag_name"])
        public_readback(edition,pin,source)
        if edition == "lite":
            latest_now = api(f"repos/{REPO}/releases/latest")
            assert latest_now["id"] != pin["id"], "Lite must never become the Latest channel"
    latest = api(f"repos/{REPO}/releases/latest")
    assert latest["id"] == pins["new"]["full"]["id"] and latest["tag_name"] == CANONICAL["full"]
    after_rows = {r["id"]:r for r in releases()}
    assert all(rid in after_rows and snapshot(after_rows[rid])==original for rid,original in previous.items()), "prior published release metadata changed"
    for edition in ("lite","full"):
        validate_candidate(after_rows[pins["new"][edition]["id"]],pins["new"][edition],edition,source)
    print("ANDROID_422_METADATA_PROMOTION_PASS", source)

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--apply", action="store_true", help="publish the two already-verified draft IDs (explicit reviewer only)")
    args = p.parse_args()
    try: run(args.apply)
    except (AssertionError, KeyError, ValueError, RuntimeError) as e:
        print("PROMOTION_BLOCKED:", e, file=sys.stderr)
        sys.exit(1)
