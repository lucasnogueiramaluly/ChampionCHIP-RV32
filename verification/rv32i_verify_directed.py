#!/usr/bin/env python3
import argparse, collections, json, concurrent.futures, hashlib
from pathlib import Path
import rv32i_deep_verify as m
import rv32i_verify_extended as e

def programs(div):
    p=m.li(31,m.D)+m.li(29,m.I)+m.li(1,0x87654321)+m.li(2,1)
    poison=[m.S(2,31,1,0),m.STOP]
    out=dict(m.directed(div))
    def add(n,body): out[n]=p+body
    for f in (1,2,5):
        for off in range(1,16):
            if off%(1<<(f&3)):add(f'bad_load_{f}_{off}',[m.IT(f,3,31,off,3)]+poison)
    for f in (1,2):
        for off in range(1,16):
            if off%(1<<f):add(f'bad_store_{f}_{off}',[m.S(f,31,1,off)]+poison)
    for addr in (0,0x80000000,m.D-4,m.D+m.RAM,0xfffffffc):
        for f in (0,1,2,4,5):add(f'bus_load_{addr:x}_{f}',m.li(4,addr)+[m.IT(f,3,4,0,3)]+poison)
        for f in (0,1,2):add(f'bus_store_{addr:x}_{f}',m.li(4,addr)+[m.S(f,4,1,0)]+poison)
    for f,a,b in ((0,1,1),(1,1,2),(4,1,2),(5,2,1),(6,1,2),(7,2,1)):
        for off in (2,6,-2,-6):add(f'branch_bad_{f}_{off}',m.li(5,a)+m.li(6,b)+[m.B(f,5,6,off)]+poison)
    for rd in (0,3,30):
        for imm in (-17,-4,0,1,2,3,12,15):
            # target is the instruction after the poison store, or target+2 for a trap.
            pc=m.I+4*(len(p)+2); target=pc+8+(2 if imm in (2,3,15) else 0)
            base=target-imm+(1 if imm in (-17,1,3) else 0)
            add(f'jalr_{rd}_{imm}',m.li(30,base)+[m.IT(0,rd,30,imm,0x67),m.S(2,31,1,4),m.IT(0,7,rd,0),m.STOP])
    for off in (2,6,-2,-6):add(f'jal_bad_{off}',[m.J(3,off)]+poison)
    for pred in (0,1,2,4,8,15):
        for succ in (0,1,2,4,8,15):add(f'fence_{pred}_{succ}',[m.S(2,31,1,0),(pred<<24)|(succ<<20)|15,m.IT(2,3,31,0,3),m.S(2,31,3,4),m.STOP])
    for name,ins in [('ecall',0x73),('ebreak',m.STOP)]:
        add(name,[m.S(2,31,1,0),ins]+poison)
        add('wrong_path_'+name,[m.J(0,8),ins,m.S(2,31,1,0),m.STOP])
    return out

def main():
    a=argparse.ArgumentParser();a.add_argument('--out',type=Path,required=True);a.add_argument('--jobs',type=int,default=12);a.add_argument('--rtl',type=Path,default=Path('experiments/pipeline_cla16/rtl'));a.add_argument('--selftest',action='store_true');a=a.parse_args();m.ROOT=a.out.resolve();m.ROOT.mkdir(parents=True,exist_ok=True)
    tasks=[]
    for div in (0,1):
        pp=programs(div)
        for name,p in pp.items():
            t,b,tr,c=m.ref(p,div)
            assert tr is not None,name
        print('Reference generated',div,len(pp),flush=True)
        if a.selftest:continue
        exe=e.compile_rtl(m,a.rtl.resolve(),div,m.TB,m.ROOT/'compile')
        for delay in (0,7,31):
            for seed in (123,456):
                for n,p in pp.items():tasks.append((f'{n}_s{seed}',p,div,delay,seed,exe,False))
    if a.selftest:return
    results=[]
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for f in concurrent.futures.as_completed([pool.submit(m.case,t) for t in tasks]):
            r=f.result();results.append(r);print(r['status'],r['div'],r['latency'],r['case'],r['error'] or '',flush=True)
    summary={}
    for div in (0,1):
        rr=[r for r in results if r['div']==div];passed=[r for r in rr if r['status']=='PASS'];cov=collections.Counter()
        for r in passed:cov.update(r['coverage'])
        summary['RV32IM' if div else 'Zmmul']={'cases':len(rr),'pass':len(passed),'fail':len(rr)-len(passed),'compared_retired':sum(r['retired'] for r in passed),'coverage':dict(cov),'failures':[r for r in rr if r['status']!='PASS']}
    m.write(m.ROOT/'summary.json',json.dumps(summary,indent=2));m.write(m.ROOT/'results.json',json.dumps(results,indent=2));return int(any(x['fail'] for x in summary.values()))
if __name__=='__main__':raise SystemExit(main())
