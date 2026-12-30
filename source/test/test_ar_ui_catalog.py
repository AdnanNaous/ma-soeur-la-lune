"""Static localization catalog validation. Does not claim visual/runtime coverage."""
import json, pathlib, re, sys
from collections import Counter
ROOT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parents[2])
CAT = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else ROOT/'project/data/ar_ui.json')
catalog = json.loads(CAT.read_text(encoding='utf-8'))
checks = 0
def check(condition, label):
    global checks
    if not condition:
        raise AssertionError(label)
    checks += 1

FMT = re.compile(r'%(?:[-+#0 ]*\d*(?:\.\d+)?[dfsiouxXeEgG])|\{[A-Za-z_][A-Za-z0-9_]*\}')
check(isinstance(catalog, dict), 'dictionary catalog')
for key, value in catalog.items():
    check(isinstance(key, str) and isinstance(value,str) and bool(key.strip()) and bool(value.strip()), f'nonempty: {key}')
    check(FMT.findall(key)==FMT.findall(value), f'placeholder sequence: {key}')
    check('\ufffd' not in value, f'UTF-8 integrity: {key}')
    check(value.count('\u2066')+value.count('\u2068')==value.count('\u2069'),f'balanced bidi isolates: {key}')
# Carefully scoped strings starting with capitals or prose punctuation in these
# scripts; ignore only non-display IDs/diagnostics. Lower-case dynamic templates
# and composed objective variants are separately required below.
IGNORE = {
 'Loader': {'REPAIR loading scene'},
 'Menu': {'SFX','Pan%d'},
 'UI': {'SAY'},
 'Q': {'LQ','AndroidRuntime'},
 'UpdateCheck': {'.msld','MaSoeurLaLune-Lite-from-','MaSoeurLaLune-Lite.apk','MaSoeurLaLune.apk','MaSoeurLaLune-from-','Accept: application/vnd.github+json','User-Agent: MaSoeurLaLune-UpdateCheck'},
 'Main': {'TestWatch','Test','.remap','.uid','.gdshader','STREAM ','TRANSITION begin ',' gpu=',' quality=',' free=',' resident=',' pending=','REPAIR a place that never came: %s at %s, room %s, pictures %.4f, missing %s','TRANSITION end ',' ms=',' ready=','.bak'},
 'AndroidDeltaDownload': {'User-Agent: MaSoeurLaLune-Delta','.msld','.partial','.tmp','AndroidRuntime','JavaClassWrapper'},
 'Goals': set(), 'SwipePrompt': set(),
}
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')
coverage={}
for name, ignored in IGNORE.items():
    file=ROOT/'project/scripts'/(name+'.gd')
    keys=set()
    for line in file.read_text(encoding='utf8').splitlines():
        if line.strip().startswith('#'): continue
        for raw in STRING.findall(line):
            try:s=json.loads('"'+raw+'"')
            except json.JSONDecodeError:continue
            if len(s)<=1 or not re.search(r'[A-Za-z]{2}',s): continue
            if not (s[0].isupper() or s[0] in ". ,!?·…“'["):continue
            if s.startswith(('res:','user:','HTTP','SHA','GPL','ASTC','ETC','DXT','BPTC')) or s in ignored:continue
            keys.add(s)
    absent=keys-catalog.keys()
    check(not absent, name+': missing '+str(sorted(absent)))
    coverage[name]=len(keys)
for direction in ('Go right','Go left'):
    for suffix in ('. Speak to the man in the tall hat.','. Bring Monsieur Vautrin the oil.',', past the well. Ask Bastien for oil.','. Unlock the tall house. It is yours.','. Kneel at the fire.',', past the well, into the inn.'):
        check(direction+suffix in catalog,'composed goal: '+direction+suffix)
for tail in ('kneel at the fire.',"read the page on Élodie's desk.","look at Élodie's paintings.",'turn the moons on the cellar door.'):
    check('Go home, and '+tail in catalog,'composed home goal')
for n in range(4):
    for key in ('Find her voice in the dark: %d of 3.','Lay salt on the open graves: %d of 3.',"Élodie's paintings: %d of 3",'%d of 3'):
        check(key%n in catalog,'resolved dynamic count: '+key%n)
for direction in ('left','right','up','down'):
    for prefix in ('Swipe ','Final swipe: '):
        check(prefix+direction in catalog,'resolved swipe prompt: '+prefix+direction)
for key in ('%s · v%s is available (%s).','%s · Checking…','%s · You\'re up to date.','%s · Could not connect. Play offline.','%s · No verified update available.','%s · Check for a published update.','%.2f GB','%.0f MB',"What's new · %s",'Download the official Android update (%s)? Android will ask before installation. Use Wi-Fi if your data is limited. Keep your existing app to preserve saves.','Downloading: %.1f / %.1f MB'):
    check(key in catalog,'dynamic update prompt '+key)
print(f'AR_UI_CATALOG_CHECKS={checks} FAILURES=0 ENTRIES={len(catalog)} DIRECT_KEYS={sum(coverage.values())} COVERAGE={coverage}')
