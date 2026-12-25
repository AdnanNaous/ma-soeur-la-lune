import sys,re
def scan(s):
    """yield (i,ch,depth) outside strings/comments"""
    d=0;q=None;i=0
    while i<len(s):
        c=s[i]
        if q:
            if c=='\\': i+=2; continue
            if c==q: q=None
        else:
            if c in '"\'': q=c
            elif c=='#': return
            elif c in '([{': d+=1
            elif c in ')]}': d-=1
            else: yield i,c,d
        i+=1
def depth(s):
    d=0;q=None;i=0
    while i<len(s):
        c=s[i]
        if q:
            if c=='\\': i+=2; continue
            if c==q: q=None
        else:
            if c in '"\'': q=c
            elif c=='#': break
            elif c in '([{': d+=1
            elif c in ')]}': d-=1
        i+=1
    return d
HD=re.compile(r'^(for|while|if|elif|else|match|func|static func|class)\b')
def expand(ind,s,inmatch=False):
    out=[]; s=s.strip()
    while s:
        if HD.match(s) or inmatch:
            col=None
            for i,c,d in scan(s):
                if c==':' and d==0 and s[i:i+2]!=':=':
                    # skip typed vars in 'for x: T in'
                    if s.startswith('for ') and ' in ' not in s[:i]: continue
                    col=i; break
            if col is not None:
                rest=s[col+1:].strip()
                if rest and not rest.startswith('#') and not (rest.startswith('=')):
                    out.append('\t'*ind+s[:col+1]); out+=expand(ind+1,rest); return out
                out.append('\t'*ind+s); return out
        semi=None
        for i,c,d in scan(s):
            if c==';' and d==0: semi=i; break
        if semi is None or depth(s)!=0 and semi is None: out.append('\t'*ind+s); return out
        out.append('\t'*ind+s[:semi].strip()); s=s[semi+1:].strip()
    return out
for f in sys.argv[1:]:
    L=open(f).read().split('\n'); out=[]; dep=0; match_ind=None; sh=[]; last=None
    for ln in L:
        if dep>0 or not ln.strip() or ln.strip().startswith('#'):
            k=sum(x[1] for x in sh); out.append(('\t'*k+ln) if dep>0 else ln); dep+=depth(ln); continue
        ind=len(ln)-len(ln.lstrip('\t')); body=ln.strip()
        while sh and ind<=sh[-1][0]: sh.pop()
        k=sum(x[1] for x in sh)
        if match_ind is not None and ind<=match_ind: match_ind=None
        im= match_ind is not None and ind==match_ind+1 and not HD.match(body)
        lev=ind+k
        if re.match(r'^(else|elif)\b',body) and last and ind==last[0]+1:
            ifs=[len(x)-len(x.lstrip('\t')) for x in last[1] if re.match(r'^(if|elif)\b',x.strip()) and len(x)-len(x.lstrip('\t'))>last[2]]
            at=[q for q in ifs if q==last[2]+1]   # an else one tab deeper belongs to the first nested if, not to the innermost one
            if ifs: lev=at[-1] if at else ifs[-1]
        ex=expand(lev,body,im); out+=ex
        e=ex[-1]; ei=len(e)-len(e.lstrip('\t'))
        if e.strip().endswith(':') and ei>lev and depth(ln)==0: sh.append((ind,ei-lev))
        if not re.match(r'^(else|elif)\b',body): last=(ind,ex,lev)
        else: last=(last[0],ex,lev) if last else (ind,ex,lev)
        if body.startswith('match ') and body.endswith(':'): match_ind=ind
        dep+=depth(ln)
    open(f,'w').write('\n'.join(out))
