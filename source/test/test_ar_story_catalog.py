from pathlib import Path
import re,json,collections
root=Path(__file__).resolve().parents[2]
sources=root/'project/scripts'
d=json.loads((root/'project/data/ar_story.json').read_text())
expected=json.loads((root/'source/test/ar_story_expected.json').read_text())
def add(x,n):expected[x]=n
def source(n):return (sources/(n+'.gd')).read_text()
def decode(x):return json.loads(x)
for n in ['Pz']:
 for m in re.finditer(r'\["[mvebcks?]",\s*("(?:\\.|[^"\\])*")',source(n)): add(decode(m[1]),n)
for n in ['Finale']:
 for m in re.finditer(r'(?:say|caption)\(("(?:\\.|[^"\\])*")',source(n)): add(decode(m[1]),n)
for m in re.finditer(r'const TXT := ("(?:\\.|[^"\\])*")',source('LetterPz')):add(decode(m[1]),'LetterPz')
for m in re.finditer(r'func\(\): speak\(("(?:\\.|[^"\\])*") if not whole else ("(?:\\.|[^"\\])*")',source('LetterPz')):
 for x in m.groups():add(decode(x),'LetterPz')
missing=[(k,n) for k,n in expected.items() if k not in d and k]
fmt=r'%(?:%|[-+0# ]?[0-9]*(?:\.[0-9]+)?[diouxXfFeEgGcs])|\{[A-Za-z_][A-Za-z_0-9]*\}'
invalid=[k for k,v in d.items() if not v or re.findall(fmt,k)!=re.findall(fmt,v)]
print('STORY_CATALOG_KEYS',len(d),'EXACT_EXPECTED',len(expected),'MISSING',len(missing),'INVALID_PLACEHOLDERS',len(invalid))
for x in missing:print('MISSING',x)
for x in invalid:print('INVALID',x)
assert not missing and not invalid
# The torn strip relies on exact line breaks and original row positions.
key=next(k for k in d if k.startswith('Margaux,\n\nI am going'))
assert key.count('\n') == d[key].count('\n')
for i,line in enumerate(['Come to the lake tonight.','I will bring the lantern.'],8):assert d[key].split('\n')[i]==d[line]
print('TORN_LETTER_EXPLICIT_LINE_BREAKS_OK')
