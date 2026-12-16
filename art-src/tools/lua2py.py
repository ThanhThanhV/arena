import re, json, glob, os, sys
def parse_val(s, i):
    n=len(s)
    while i<n and s[i] in ' \t\r\n': i+=1
    c=s[i]
    if c=='{':
        i+=1; arr=[]; d=None
        while True:
            while i<n and s[i] in ' \t\r\n,': i+=1
            if s[i]=='}': i+=1; break
            # keyed entry [k]=v ?
            if s[i]=='[':
                j=s.index(']',i); k=int(s[i+1:j]); i=s.index('=',j)+1
                v,i=parse_val(s,i); d=d or {}; d[k]=v; continue
            v,i=parse_val(s,i); arr.append(v)
        return (d if d is not None else arr), i
    if c=='"':
        j=i+1; out=[]
        while s[j]!='"':
            if s[j]=='\\': out.append(s[j+1]); j+=2
            else: out.append(s[j]); j+=1
        return ''.join(out), j+1
    m=re.compile(r'-?[0-9.eE+\-]+|true|false|nil').match(s,i)
    t=m.group(0)
    v = True if t=='true' else False if t=='false' else None if t=='nil' else (float(t) if any(x in t for x in '.eE') else int(t))
    return v, m.end()
def load_tab(datadir, name):
    rows={}; header=None
    files=sorted(glob.glob(os.path.join(datadir, name+'_*.lua')), key=lambda p:int(re.search(r'_(\d+)\.lua$',p).group(1)))
    files=[f for f in files if re.fullmatch(name+r'_\d+\.lua', os.path.basename(f))]
    pat=re.compile(re.escape(name)+r'\[(-?\d+)\]\s*=\s*')
    for f in files:
        s=open(f,encoding='utf-8').read()
        for m in pat.finditer(s):
            v,_=parse_val(s,m.end()); k=int(m.group(1))
            if k==-1: header=v
            else: rows[k]=v
    return header, rows
def as_dicts(header, rows):
    return {k: dict(zip(header, v)) for k,v in rows.items()}
if __name__=='__main__':
    h,r=load_tab(sys.argv[1], sys.argv[2]); print(h, len(r)); 
    for k in list(r)[:3]: print(k, r[k])
