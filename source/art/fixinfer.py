"""Repairs `var x :=` where Godot cannot infer the type, then prints every remaining parse error.
usage: python3 source/art/fixinfer.py [path to godot]   (run from anywhere)"""
import subprocess,re,sys,os,glob
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project'); GD=sys.argv[1] if len(sys.argv)>1 else 'godot'
from concurrent.futures import ThreadPoolExecutor as T
def chk(f):
    r=subprocess.run([GD,'--headless','--path',P,'--check-only','--script','res://scripts/'+os.path.basename(f)],capture_output=True,text=True,timeout=90); return r.stdout+r.stderr
for it in range(60):
    bad=set(); other=set()
    with T(4) as ex: outs=list(ex.map(chk,sorted(glob.glob(P+'/scripts/*.gd'))))
    for o in outs:
        for m in re.finditer(r'(Parse|Compile) Error: (.*)\n\s+at: GDScript::reload \((res://scripts/\w+\.gd):(\d+)\)',o):
            if 'Cannot infer the type' in m[2]: bad.add((m[3],int(m[4]),re.search(r'"(\w+)"',m[2])[1]))
            elif not re.search(r'Could not (parse|resolve)|Identifier not found: (G|FX|Snd|Desk)$|super class',m[2]): other.add((m[3],m[4],m[2]))
    if not bad: break
    for f,l,v in bad:
        p=P+f[5:]; L=open(p).read().split('\n'); L[l-1]=re.sub(r'\bvar '+v+r' :=','var '+v+' =',L[l-1]); open(p,'w').write('\n'.join(L))
    print(it,len(bad))
for o in sorted(other): print(*o)
sys.exit(1 if other else 0)
