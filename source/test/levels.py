"""the picture levels: every key that is asked for exists, every key is used, every shader that asks for the level gets it,
and nobody reads the level once and keeps it without saying so"""
import re,glob,os,sys
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','')
bad=0
def no(*a):
    global bad; bad+=1; print('LEVELS FAIL',*a)
src={os.path.basename(f)[:-3]:open(f).read() for f in glob.glob(P+'scripts/*.gd')}
sh={os.path.basename(f):open(f).read() for f in glob.glob(P+'shaders/*.gdshader*') if not f.endswith('.uid')}
DEV={'Probe','Shots','Pilot','Wrong','Play','Look','UiShots','Tricks'}|{k for k in src if k.startswith('Test')}
# the table
t=src['Q'][src['Q'].index('const T := {'):]; t=t[:t.index(']}')+2]
rows={k:[float(x) for x in v.split(',')] for k,v in re.findall(r'"(\w+)":\s*\[([^\]]*)\]',t)}
for k,v in rows.items():
    if len(v)!=6: no('row',k,'has',len(v),'values')
    if k!='far' and v!=sorted(v) and v!=sorted(v,reverse=True): no('row',k,'jumps up and down',v)
used=set()
# where the level may be read once: file.function -> why that is right
ONCE={'FX.parts':'each burst is new','World.grass':'blades are planted when the world is built','Land.grass':'the same','Land.blades':'the same','G.load_cfg':'the setting itself','Desk._ready':'the setting itself','UI.set_level':'the setting itself','UI.advise':'the setting itself','Menu.settings':'shows the setting','Loader.fit':'each loading scene is new','G.q':'asked every time','Drip.q':'asked every time','Wind.q':'asked every time','Main.set_quality':'the setting itself','Gauge.text':'writes it down','G.stamp':'the setting itself'}
# and where it is asked again whenever it changes
LIVE={'Main._process','Main.resize','Main.passes','World.quality','World._process','Stream.cut_of','Stream.limit','Stream.weigh','Stream.look','Wind.lens','Wind._process','Keep._process','Set3._process','Set3.level','Keep.level','Cool','Main.level','Cloth3.level'}
for f,s in src.items():
    if f in DEV or f=='Q': continue
    fn=''; cls=''
    for i,l in enumerate(s.split('\n'),1):
        m=re.match(r'(\t*)(?:static )?func (\w+)',l)
        if m: fn=m.group(2)
        c=l.split('#')[0] if '"#' not in l else l
        for k in re.findall(r'Q\.v\(\s*"(\w+)"',c)+re.findall(r'Q\.keep\([^,]*,\s*"(\w+)"',c):
            used.add(k)
            if k not in rows: no(f,i,'asks for',k,'which is not in the table')
        for a,b in re.findall(r'Q\.v\(\s*"(\w+)" if .*? else "(\w+)"',c): used|={a,b}
        if re.search(r'\bQ\.(v|keep|n)\(|\bG\.q\(|cfg\.quality|cfg\["quality"\]',c) and '%s.%s'%(f,fn) not in ONCE and '%s.%s'%(f,fn) not in LIVE and f not in LIVE:
            no('%s.%s'%(f,fn),i,'reads the level; add it to ONCE or LIVE in source/test/levels.py with a reason, and make sure a change of level reaches it')
for k in rows:
    if k not in used: no('nobody reads',k)
# the shaders
inc={n for n,s in sh.items() if n.endswith('inc') and 'LQ' in s}
for n,s in sh.items():
    asks='LQ' in s or any(i in s for i in inc)
    if not asks: continue
    if '#ifndef LQ' not in s and not any(i in s for i in inc): no(n,'uses LQ without #ifndef LQ')
    for op,v in re.findall(r'LQ\s*(>=|<=|>|<|==)\s*(\d+)',s):
        v=int(v)
        if (op,v) in ((('>=',0)),('<=',5),('>',5),('<',0)) or v>5: no(n,'LQ',op,v,'is always the same')
    if s.count('#if')!=s.count('#endif'): no(n,'#if and #endif do not match',s.count('#if'),s.count('#endif'))
    b=n.split('.')[0]
    for f,g in src.items():
        if f in DEV|{'FX','Q'}: continue
        for l in g.split('\n'):
            if 'shaders/%s.gdshader'%b in l and 'exists' not in l: no(f,'loads',n,'by itself, so the level never reaches it: use FX.shader("%s")'%b)
# global uniforms that carry the level
g=open(P+'project.godot').read()
for k in ('lq','airq'):
    if '\n%s={'%k not in g: no('no global',k)
    if not any('global_shader_parameter_set("%s"'%k in s for s in src.values()): no('nobody sets',k)
# every picture carries its settings into the build. Without the .import file Godot takes its own: not compressed, no small copies, four times the memory
import subprocess
R=os.path.join(P,'..')
T=set(subprocess.run(['git','ls-files','project/tex','project/set','project/tex3'],cwd=R,capture_output=True,text=True).stdout.split('\n'))
for f in sorted(T):
    if re.search(r'\.(png|webp|jpg)$',f):
        if f+'.import' not in T: no(f,'has no .import file in git: import, python3 source/art/texset.py, import, commit it'); continue
        if '/set/' in f or '/tex3/' in f:
            c=open(os.path.join(R,f+'.import')).read()
            if 'compress/mode=2' not in c or 'mipmaps/generate=true' not in c: no(f,'is not compressed for the graphics chip, or has no small copies')
            elif '"vram_texture": true' not in c: no(f,'was not imported again after texset.py: import once more, commit')
print('LEVELS problems',bad); sys.exit(1 if bad else 0)
