import sys,re,urllib.request as U,concurrent.futures as C
lst,out=sys.argv[1:]; B='https://raw.githubusercontent.com/google/skywater-pdk-libs-sky130_fd_sc_hd/main/'
def get(p):
    try: return U.urlopen(B+p,timeout=40).read().decode()
    except Exception as e: return None
cells=[l.split()[1] for l in open(lst)]; bases=sorted({re.sub(r'_\d+$','',c.split('__')[1]) for c in cells})
with C.ThreadPoolExecutor(12) as ex:
    fn=dict(zip(bases,ex.map(lambda b:get(f'cells/{b}/sky130_fd_sc_hd__{b}.functional.v'),bases)))
print('sem modelo:',[b for b in bases if not fn[b]])
t=[];udps=set();port={}
for b in bases:
    s=fn[b]
    if not s: continue
    udps|=set(re.findall(r'sky130_fd_sc_hd__(udp_\w+)',s)); s=re.sub(r'`include.*','',s); t.append(s)
    port[b]=[x.strip() for x in re.search(r'module\s+\S+\s*\((.*?)\);',s,re.S)[1].split(',') if x.strip()]
us=set()
for u in udps:
    r=re.sub(r'udp_','udp_',u); base=u
    for d in {re.sub(r'\$.*','',u)}:
        s=get(f'models/{d}/sky130_fd_sc_hd__{d}.v')
        print('udp',d,bool(s)); s and us.add(re.sub(r'`include.*','',s))
for c in cells:
    b=re.sub(r'_\d+$','',c.split('__')[1])
    if b in port and c!=f'sky130_fd_sc_hd__{b}':
        p=port[b]; dirs=re.findall(r'^\s*(input|output)\s+(.*?);',fn[b],re.M); d={}
        for k,v in dirs:
            for x in v.split(','): d[x.strip()]=k
        t.append(f"module {c}({', '.join(d[x]+' '+x for x in p)}); sky130_fd_sc_hd__{b} c({', '.join(f'.{x}({x})' for x in p)}); endmodule")
open(out,'w').write('`timescale 1ns/1ps\n'+'\n'.join(us)+'\n'+'\n'.join(t)+'\n')
