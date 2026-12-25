import subprocess,re
G='/home/claude/game/'
for it in range(60):
    bad=set(); other=[]
    import glob
    for f in sorted(glob.glob(G+'scripts/*.gd')):
        r=subprocess.run(['/home/claude/kit/tools/godot','--headless','--path',G,'--check-only','--script',f],capture_output=True,text=True,timeout=60); o=r.stdout+r.stderr
        for m in re.finditer(r'(Parse|Compile) Error: (.*)\n\s+at: GDScript::reload \((res://scripts/\w+\.gd):(\d+)\)',o):
            if 'Cannot infer the type' in m[2] : bad.add((m[3],int(m[4]),re.search(r'"(\w+)"',m[2])[1]))
            elif not re.search(r'Could not (parse|resolve)|Identifier not found: (G|FX|Snd)$|super class',m[2]): other.append((m[3],m[4],m[2]))
    if not bad: break
    for f,l,v in bad:
        p=G+f[6:]; L=open(p).read().split('\n'); L[l-1]=re.sub(r'\bvar '+v+r' :=','var '+v+' =',L[l-1]); open(p,'w').write('\n'.join(L))
    print(it,len(bad))
for o in sorted(set(other)): print(*o)
