"""every shader parameter a script sets must exist in the shader, and the other way round"""
import re,glob,os,sys
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','')
U={}
for f in glob.glob(P+'shaders/*.gdshader*'):
    if f.endswith('.uid'): continue
    U[os.path.basename(f)]=set(re.findall(r'(?<!global )uniform\s+(?:\w+\s+)?\w+\s+(\w+)\s*(?:\[\d+\])?\s*[:=;]',open(f).read()))
inc=U.get('air.gdshaderinc',set()); ALL=set().union(*U.values()); G=set(re.findall(r'^(\w+)=\{',open(P+'project.godot').read().split('[shader_globals]')[-1].split('\n[')[0],re.M))
bad=0
for f in sorted(glob.glob(P+'scripts/*.gd')):
    for i,l in enumerate(open(f),1):
        for n in re.findall(r'set_shader_parameter\(\s*"(\w+)"',l):
            if n not in ALL: print('UNKNOWN',os.path.basename(f),i,n); bad+=1
        for n in re.findall(r'global_shader_parameter_set\(\s*"(\w+)"',l):
            if n not in G: print('NO GLOBAL',os.path.basename(f),i,n); bad+=1
        for sh,body in re.findall(r'FX\.mat\(\s*"(\w+)"\s*,\s*\{([^{}]*)\}',l):
            s=U.get(sh+'.gdshader')
            if s is None: print('NO SHADER',os.path.basename(f),i,sh); bad+=1; continue
            for n in re.findall(r'"(\w+)"\s*:',body):
                if n not in s|inc: print('NOT IN',sh,os.path.basename(f),i,n); bad+=1
print('problems',bad); sys.exit(1 if bad else 0)
