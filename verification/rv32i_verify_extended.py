#!/usr/bin/env python3
"""Additional verification: independent QEMU final-state differential,
reset injection, RTL lint and Sky130 prelayout setup/hold/constraint audit.
Keep next to rv32i_deep_verify.py; run from repository root.
No edits to production or experimental RTL.
"""
import argparse, collections, concurrent.futures, importlib.util, json, os, re, shutil, struct, subprocess, sys
from pathlib import Path
OUT=Path("build/verify_extended")
def write(p,data):
    p.parent.mkdir(parents=True,exist_ok=True)
    if isinstance(data,bytes):p.write_bytes(data)
    else:p.write_text(data)
def load_deep(path):
    spec=importlib.util.spec_from_file_location("deep",path)
    m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
def run(cmd,log,timeout=120,cwd=None):
    log.parent.mkdir(parents=True,exist_ok=True)
    with log.open("w") as f:
        try:return subprocess.run(list(map(str,cmd)),stdout=f,stderr=subprocess.STDOUT,timeout=timeout,cwd=cwd).returncode
        except subprocess.TimeoutExpired:f.write("\nTIMEOUT\n");return 124
def align(x,n=4096):return (x+n-1)&~(n-1)
def elf32(code,I,D,RAM):
    """Static ELF32/RISC-V, RX code + RW data, no libc or toolchain required.
    The first PT_LOAD also maps the headers. Linux user-mode only.
    """
    text=b"".join((x&0xffffffff).to_bytes(4,"little") for x in code)
    textoff=4096;dataoff=align(textoff+len(text))
    ident=b'\x7fELF'+bytes([1,1,1,0])+bytes(8)
    hdr=struct.pack("<16sHHIIIIIHHHHHH",ident,2,243,1,I,52,0,0,52,32,2,0,0,0)
    ph1=struct.pack("<IIIIIIII",1,0,I-textoff,I-textoff,textoff+len(text),textoff+len(text),5,4096)
    ph2=struct.pack("<IIIIIIII",1,dataoff,D,D,RAM,RAM,6,4096)
    return (hdr+ph1+ph2).ljust(textoff,b'\0')+text+b'\0'*(dataoff-textoff-len(text))+bytes(RAM)
def standard_program(m,seed,count,div):
    # Replace custom CRC by XOR, preserving all addresses and branch targets.
    # QEMU does not implement the competition-specific extension.
    return [m.R(4,(x>>7)&31,(x>>15)&31,(x>>20)&31) if x&127==0x33 and x>>25==0x40 else x for x in m.generate(seed,count,div)]
def snapshot(m,trace,bus):
    regs=[0]*32;ram=bytearray(m.RAM)
    for _,_,rd,val in trace:
        if rd:regs[rd]=val
    for addr,wr,mask,data in bus:
        if not wr:continue
        off=addr*4-m.D
        if off<0 or off+4>m.RAM:raise RuntimeError(f"invalid store 0x{addr*4:08x}")
        for lane in range(4):
            if mask>>lane&1:ram[off+lane]=(data>>(8*lane))&255
    # Inputs of the snapshot harness itself are the original 32 registers.
    # Generator writes only RAM offsets below 256, so 1024..1151 is reserved.
    for i,val in enumerate(regs):ram[1024+i*4:1028+i*4]=val.to_bytes(4,"little")
    return bytes(ram)
def build_qemu(m,program):
    assert program[-1]==m.STOP
    # Snapshot everything into RAM before touching syscall argument registers.
    p=program[:-1]+[m.S(2,31,i,1024+4*i) for i in range(32)]
    p+=m.li(10,1)+[m.IT(0,11,31,0)]+m.li(12,m.RAM)+m.li(17,64)+[0x00000073]
    p+=m.li(10,0)+m.li(17,93)+[0x00000073]
    return elf32(p,m.I,m.D,m.RAM)
def compile_rtl(m,rtl,div,tb,directory):
    directory.mkdir(parents=True,exist_ok=True)
    write(directory/"tb.sv",tb)
    exe=(directory/f"sim_div{div}.vvp").resolve()
    files=sorted(rtl.glob("*.v"))+sorted(rtl.glob("*.sv"))
    cmd=["iverilog","-g2012","-DADDER_BLOCK_WIDTH=16","-s","tb",f"-Ptb.DIV_ON={div}","-o",exe,*files,directory/"tb.sv"]
    if run(cmd,directory/f"compile_div{div}.log"):raise RuntimeError((directory/f"compile_div{div}.log").read_text()[-5000:])
    return exe
def qemu_case(m,args,task):
    div,seed,exe=task;folder=(OUT/"qemu"/f"div{div}_seed{seed}").resolve();folder.mkdir(parents=True,exist_ok=True)
    p=standard_program(m,seed,args.count,div)
    t,b,tr,c=m.ref(p,div)
    if tr!=(m.I+4*(len(p)-1),m.STOP):raise RuntimeError("Unexpected generator trap")
    expected=snapshot(m,t,b)
    path=folder/"program.elf";write(path,build_qemu(m,p));path.chmod(0o755)
    try:
        with (folder/"qemu.bin").open("wb") as f,(folder/"qemu.log").open("w") as err:
            rc=subprocess.run(["qemu-riscv32",str(path)],stdout=f,stderr=err,timeout=30).returncode
    except subprocess.TimeoutExpired:rc=124
    actual=(folder/"qemu.bin").read_bytes()
    errors=[]
    if rc or len(actual)!=m.RAM:errors.append(f"QEMU exit={rc}, bytes={len(actual)}")
    elif actual!=expected:
        i=next(i for i,(x,y) in enumerate(zip(actual,expected)) if x!=y)
        errors.append(f"Python vs QEMU at RAM+0x{i:x}: expected={expected[i]:02x} actual={actual[i]:02x}")
    write(folder/"reference.bin",expected)
    rr=None
    if exe:
        rr=m.case((f"qemu_seed{seed}",p,div,args.latency,seed,exe,not args.no_vcd))
        if rr["status"]!="PASS":errors.append("RTL trace: "+str(rr["error"]))
        elif not errors:
            at,ab,_,_=m.parse((Path(rr["folder"])/"sim.log").read_text())
            rsnap=snapshot(m,at,ab)
            write(folder/"rtl_snapshot.bin",rsnap)
            if rsnap!=actual:errors.append("RTL final architectural snapshot differs from QEMU")
    result={"div":div,"seed":seed,"retired":len(t),"status":"FAIL" if errors else "PASS","errors":errors,"rtl":rr}
    write(folder/"result.json",json.dumps(result,indent=2));return result
def reset_tb(m):
    s=m.TB
    anchor=" always @(posedge clk)if(!rst)begin"
    assert s.count(anchor)==1
    injection="""
 integer reset_kind,reset_wait=0;
 reg reset_done=0;
 function automatic target_event(input integer knd);
 begin
   case(knd)
     0:target_event=dut.fetch_pending;
     1:target_event=dut.mem_valid&&dut.mem_sent&&dut.mem_load;
     2:target_event=dut.mem_valid&&dut.mem_sent&&dut.mem_store;
     3:target_event=dut.m_busy&&dut.is_m&&!dut.ex_instr[14];
     4:target_event=dut.m_busy&&dut.is_m&&dut.ex_instr[14];
     5:target_event=dut.redirect;
     6:target_event=dut.ex_valid&&(dut.sel_mem_a||dut.sel_mem_b||dut.sel_wb_a||dut.sel_wb_b);
     default:target_event=0;
   endcase
 end
 endfunction
 initial begin
   if(!$value$plusargs("RESET_KIND=%d",reset_kind))$fatal(1,"missing reset kind");
   wait(!rst);
   @(negedge clk);
   while(target_event(reset_kind)!==1'b1)begin
     if(trap||reset_wait>10000)$fatal(1,"reset target not found kind=%d",reset_kind);
     reset_wait=reset_wait+1;@(negedge clk);
   end
   $display("RESET_INJECT %d cycle=%d",reset_kind,cycle);
   rst=1;
   repeat(3)@(negedge clk);
   reset_done=1;
   $display("RESET_DONE");
   rst=0;
 end
"""
    s=s.replace(anchor,injection+anchor)
    s=s.replace('if(after_trap==8)begin $display("DONE %d",cycle);$finish;end','if(after_trap==8)begin if(!reset_done)$fatal(1,"reset never injected"); $display("DONE %d",cycle);$finish;end')
    anchor=" end\nendmodule"
    assert s.count(anchor)==1
    s=s.replace(anchor,""" end else begin
   // Both core and bus reset together. RAM is reinitialized for a reproducible
   // second execution. RF is initialized by the program, not assumed reset.
   if(imem_req_valid===1'b1||dmem_req_valid===1'b1||dut.retire===1'b1)
     $fatal(1,"request or retirement during reset");
   ipending<=0;dpending<=0;imem_resp_valid<=0;dmem_resp_valid<=0;
   imem_resp_data<=0;dmem_resp_data<=0;imem_resp_error<=0;dmem_resp_error<=0;
   ihold<=0;dhold<=0;irhold<=0;drhold<=0;
   idelay<=0;ddelay<=0;cycle=0;after_trap=0;
   for(k=0;k<2048;k=k+1)ram[k]<=0;
 end
endmodule""")
    return s
def reset_program(m,div):
    # All registers used initialized by software, even when core RF has no reset.
    p=m.li(31,m.D)+m.li(29,m.I)+m.li(1,-17)+m.li(2,3)+m.li(3,0)
    p+=[m.IT(0,3,3,1),m.R(0,4,3,2),m.S(2,31,4,0),m.IT(2,5,31,0,3),m.R(0,6,5,1),m.R(1,7,6,2,1)]
    if div:p += [m.R(4,8,1,2,1),m.R(6,9,1,2,1),m.S(2,31,8,4)]
    p += [m.B(0,1,1,8),m.S(2,31,1,12),m.S(2,31,7,8),m.STOP]
    return p
def reset_case(m,args,task):
    div,kind,seed,exe=task;folder=(OUT/"reset"/f"div{div}_kind{kind}_seed{seed}").resolve()
    p=reset_program(m,div);t,b,tr,c=m.ref(p,div)
    write(folder/"program.hex","".join(f"{x:08x}\n" for x in p))
    cmd=["vvp",exe,f"+ROM={folder/'program.hex'}",f"+WORDS={len(p)}",f"+LATENCY={max(1,args.latency)}",f"+SEED={seed or 1}",f"+RESET_KIND={kind}","+LIMIT=50000"]
    rc=run(cmd,folder/"sim.log",cwd=folder);s=(folder/"sim.log").read_text()
    error=None
    try:
        if s.count("RESET_DONE")!=1:raise RuntimeError("Reset not observed exactly once")
        at,ab,atr,cycles=m.parse(s.split("RESET_DONE",1)[1])
        error=m.first_diff(t,at) or m.first_diff(b,ab) or (f"trap expected {tr}, actual {atr}" if tr!=atr else None)
        if rc or cycles is None:error=error or f"sim rc={rc}, done={cycles}"
    except Exception as e:error=str(e)
    if error and not args.no_vcd:run(cmd+["+VCD"],folder/"debug.log",cwd=folder)
    result={"div":div,"kind":kind,"seed":seed,"status":"FAIL" if error else "PASS","error":error,"folder":str(folder)}
    write(folder/"result.json",json.dumps(result,indent=2));return result
def audit(args,rtl):
    d=OUT/"audit";d.mkdir(parents=True,exist_ok=True);results={}
    files=sorted(rtl.glob("*.v"))+sorted(rtl.glob("*.sv"))
    if shutil.which("verilator"):
        rc=run(["verilator","--lint-only","-Wall","-Wno-fatal","--top-module","rv32im_core","-DADDER_BLOCK_WIDTH=16",*files],d/"verilator.log")
        s=(d/"verilator.log").read_text();counts=collections.Counter(re.findall(r"%Warning-([A-Z0-9_]+)",s))
        results["verilator"]={"rc":rc,"warning_types":dict(counts),"log":str(d/"verilator.log")}
    else:results["verilator"]={"status":"not installed"}
    sd=Path(args.synth_dir);sta=shutil.which("sta")
    if sta and (sd/"timing.tcl").exists():
        s=(sd/"timing.tcl").read_text()
        s,n=re.subn(r"(-period\s+)30(?:\.0+)?\b",rf"\g<1>{args.period}",s,count=1)
        if n!=1:raise RuntimeError("Cannot find nominal 30ns clock in original timing.tcl")
        s+="""
puts "=== SETUP MAX ==="
report_checks -path_delay max -group_path_count 10 -digits 5
report_worst_slack -max -digits 5
puts "=== HOLD MIN ==="
report_checks -path_delay min -group_path_count 10 -digits 5
report_worst_slack -min -digits 5
puts "=== ELECTRICAL LIMITS ==="
report_check_types -max_slew -max_capacitance -max_fanout -violators
puts "=== RECOVERY / REMOVAL ==="
if {[catch {report_check_types -recovery -removal -violators} msg]} {puts "OPTIONAL CHECK UNAVAILABLE: $msg"}
puts "=== CONSTRAINT AUDIT ==="
if {[catch {check_setup -verbose} msg]} {puts "OPTIONAL CHECK UNAVAILABLE: $msg"}
if {[catch {report_checks -unconstrained -group_path_count 5} msg]} {puts "OPTIONAL CHECK UNAVAILABLE: $msg"}
"""
        write(d/"audit.tcl",s);rc=run(["sta","-exit",d/"audit.tcl"],d/"sta.log")
        st=(d/"sta.log").read_text()
        results["sta"]={"rc":rc,"period_ns":args.period,"errors":re.findall(r"^Error:.*",st,re.M),"warnings":re.findall(r"^Warning:.*",st,re.M),"slack":re.findall(r"worst slack (?:max|min)\s+[-+.\deE]+",st),"log":str(d/"sta.log"),"status":"inspect full report; prelayout only"}
    else:results["sta"]={"status":"sta or synthesis timing.tcl missing"}
    write(d/"summary.json",json.dumps(results,indent=2));print(json.dumps(results,indent=2));return results
def parallel(tasks,func,jobs,path):
    results=[]
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        for f in concurrent.futures.as_completed([pool.submit(func,t) for t in tasks]):
            try:r=f.result()
            except Exception as e:r={"status":"FAIL","error":str(e)}
            results.append(r);print(r["status"],{k:v for k,v in r.items() if k not in ("rtl","status")},flush=True)
            write(path,json.dumps(results,indent=2))
    p=sum(r["status"]=="PASS" for r in results);print(f"{path}: {p}/{len(results)} PASS");return p==len(results)
ARCH_HEADER="""#ifndef CCX_TEST_ENV
#define CCX_TEST_ENV
#define TESTNUM gp
#define RVTEST_RV32U
#define RVTEST_RV64U
#define RVTEST_CODE_BEGIN .section .text.init,"ax",@progbits; .globl _start; _start:; .option norvc; .option norelax; INIT_REGS
#define RVTEST_PASS j __cc_pass
#define RVTEST_FAIL j __cc_fail
#define RVTEST_CODE_END .globl __cc_pass; __cc_pass: ebreak; .globl __cc_fail; __cc_fail: ebreak
#define RVTEST_DATA_BEGIN .section .data; .align 4; .globl begin_signature; begin_signature:
#define RVTEST_DATA_END .align 4; .globl end_signature; end_signature:
#endif
""".replace("INIT_REGS","; ".join(f"addi x{i},x0,0" for i in range(1,32))+";")
ARCH_LINK="""OUTPUT_ARCH(riscv)
ENTRY(_start)
SECTIONS {
 . = 0x00400000;
 .text : { *(.text.init) *(.text .text.*) *(.rodata .rodata.*) }
 . = 0x10010000;
 .data : { *(.data .data.*) *(.sdata .sdata.*) *(.tohost) BYTE(0); }
 .bss (NOLOAD) : { *(.bss .bss.*) *(.sbss .sbss.*) *(COMMON) }
}
"""
UI="simple add addi and andi auipc beq bge bgeu blt bltu bne jal jalr lb lbu lh lhu lw lui or ori sb sh sw sll slli slt slti sltiu sltu sra srai srl srli sub xor xori".split()
UM="mul mulh mulhsu mulhu div divu rem remu".split()
def arch_tb(m):
    s=m.TB;old="   $readmemh(file,rom,0,words-1);"
    assert s.count(old)==1
    s=s.replace(old,old+'\n   if($value$plusargs("RAMHEX=%s",file))$readmemh(file,ram);')
    old='if(after_trap==0)$display("TRAP %h %h",dut.trap_pc,dut.trap_instruction);'
    assert s.count(old)==1
    return s.replace(old,old+'\n     if(after_trap==0)$display("ARCH_RESULT %h %h",dut.trap_pc,dut.u_rf.registers[3]);')
def binhex(raw):
    raw=raw.ljust(align(len(raw),4),b'\0')
    return "".join(f"{int.from_bytes(raw[i:i+4],'little'):08x}\n" for i in range(0,len(raw),4))
def arch_case(m,args,task):
    suite,name,div,exe,env,upstream=task
    src=upstream/"isa"/suite/(name+".S")
    folder=(OUT/"arch"/f"div{div}"/suite/name).resolve();folder.mkdir(parents=True,exist_ok=True)
    result={"suite":suite,"test":name,"div":div,"folder":str(folder)}
    if not src.exists():return dict(result,status="FAIL",error="upstream source missing")
    gcc=args.cross+"gcc";objcopy=args.cross+"objcopy";nm=args.cross+"nm"
    elf=folder/"test.elf"
    cmd=[gcc,"-march=rv32im","-mabi=ilp32","-nostdlib","-nostartfiles","-static","-Wl,--no-relax","-I",env,"-I",upstream/"isa/macros/scalar","-I",upstream/"env","-T",env/"link.ld","-o",elf,src]
    if run(cmd,folder/"compile.log"):return dict(result,status="FAIL",error="assembly/link failure (inspect log)")
    ret=run([nm,"-n",elf],folder/"symbols.log")
    syms={x[2]:int(x[0],16) for l in (folder/"symbols.log").read_text().splitlines() if len(x:=l.split())==3 and re.fullmatch(r"[0-9a-fA-F]+",x[0])}
    if ret or syms.get("_start")!=m.I or "__cc_pass" not in syms or "__cc_fail" not in syms:return dict(result,status="FAIL",error="invalid symbols or link address")
    if run([objcopy,"-O","binary","-j",".text",elf,folder/"text.bin"],folder/"objcopy_text.log"):return dict(result,status="FAIL",error="text extraction")
    if run([objcopy,"-O","binary","-j",".data",elf,folder/"data.bin"],folder/"objcopy_data.log"):return dict(result,status="FAIL",error="data extraction")
    text=(folder/"text.bin").read_bytes();data=(folder/"data.bin").read_bytes()
    if len(data)>m.RAM or len(text)>65536*4 or len(text)%4:return dict(result,status="FAIL",error="image too large or unaligned")
    write(folder/"program.hex",binhex(text));write(folder/"ram.hex",binhex(data.ljust(m.RAM,b'\0')))
    cmd=["vvp",exe,f"+ROM={folder/'program.hex'}",f"+RAMHEX={folder/'ram.hex'}",f"+WORDS={len(text)//4}",f"+LATENCY={args.latency}",f"+SEED={args.seed or 1}","+LIMIT=500000"]
    rc=run(cmd,folder/"sim.log",cwd=folder);log=(folder/"sim.log").read_text()
    found=re.search(r"^ARCH_RESULT ([0-9a-fA-F]+) ([0-9a-fA-FxX]+)",log,re.M)
    done=re.search(r"^DONE\s+(\d+)",log,re.M)
    ok=rc==0 and found is not None and int(found[1],16)==syms["__cc_pass"] and done is not None
    if not ok and not args.no_vcd:run(cmd+["+VCD"],folder/"debug.log",cwd=folder)
    return dict(result,status="PASS" if ok else "FAIL",error=None if ok else f"rc={rc}, trap={found[1] if found else 'none'}, testnum(gp)={found[2] if found else '?'} expected pass pc=0x{syms['__cc_pass']:08x}")
def arch_campaign(m,args,rtl):
    upstream=Path(args.arch).resolve()
    if not (upstream/"isa/rv32ui").is_dir():raise RuntimeError("Provide a checkout of riscv-tests")
    for t in ("gcc","objcopy","nm"):
        if not shutil.which(args.cross+t):raise RuntimeError("missing "+args.cross+t)
    env=(OUT/"arch_env").resolve();write(env/"riscv_test.h",ARCH_HEADER);write(env/"link.ld",ARCH_LINK)
    run(["git","-C",upstream,"rev-parse","HEAD"],env/"upstream_commit.txt")
    e0=compile_rtl(m,rtl,0,arch_tb(m),OUT/"compile_arch")
    e1=compile_rtl(m,rtl,1,arch_tb(m),OUT/"compile_arch")
    tasks=[("rv32ui",n,0,e0,env,upstream) for n in UI]
    tasks += [("rv32ui",n,1,e1,env,upstream) for n in UI]
    tasks += [("rv32um",n,0,e0,env,upstream) for n in UM[:4]]
    tasks += [("rv32um",n,1,e1,env,upstream) for n in UM]
    return parallel(tasks,lambda t:arch_case(m,args,t),args.jobs,OUT/"arch_results.json")

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--deep",type=Path,default=Path(__file__).with_name("rv32i_deep_verify.py"))
    ap.add_argument("--rtl",type=Path,default=Path("experiments/pipeline_cla16/rtl"))
    ap.add_argument("--synth-dir",default="build/pipeline_cla16/sky130_fwd1")
    ap.add_argument("--qemu",action="store_true");ap.add_argument("--qemu-only",action="store_true")
    ap.add_argument("--arch",type=Path,help="checkout of riscv-tests");ap.add_argument("--cross",default="riscv64-unknown-elf-");ap.add_argument("--reset",action="store_true");ap.add_argument("--audit",action="store_true");ap.add_argument("--all",action="store_true")
    ap.add_argument("--seed",type=int,default=123);ap.add_argument("--seeds",type=int,default=12)
    ap.add_argument("--count",type=int,default=1500);ap.add_argument("--jobs",type=int,default=4)
    ap.add_argument("--latency",type=int,default=11);ap.add_argument("--period",type=float,default=6)
    ap.add_argument("--no-vcd",action="store_true");ap.add_argument("--selftest",action="store_true")
    a=ap.parse_args();m=load_deep(a.deep);rtl=a.rtl.resolve()
    if a.selftest:
        for div in (0,1):
            for seed in range(10):
                p=standard_program(m,seed,100,div);t,b,tr,c=m.ref(p,div);assert tr==(m.I+(len(p)-1)*4,m.STOP)
                assert len(snapshot(m,t,b))==m.RAM
                e=build_qemu(m,p);assert e[:4]==b'\x7fELF' and int.from_bytes(e[24:28],"little")==m.I
        reset_tb(m);print("Extended Python/ELF self-test PASS; no QEMU or RTL simulation")
        return
    if not(a.qemu or a.qemu_only or a.reset or a.audit or a.all or a.arch):ap.print_help();return
    ok=True
    if a.qemu or a.qemu_only or a.all:
        if not shutil.which("qemu-riscv32"):ap.error("qemu-riscv32 missing (Ubuntu: qemu-user)")
        m.ROOT=OUT/"qemu_rtl"
        tasks=[]
        for div in (0,1):
            exe=None if a.qemu_only else compile_rtl(m,rtl,div,m.TB,OUT/"compile_qemu")
            tasks += [(div,seed,exe) for seed in range(a.seed,a.seed+a.seeds)]
        ok=parallel(tasks,lambda task:qemu_case(m,a,task),a.jobs,OUT/"qemu_results.json") and ok
    if a.reset or a.all:
        tasks=[]
        for div in (0,1):
            exe=compile_rtl(m,rtl,div,reset_tb(m),OUT/"compile_reset")
            tasks += [(div,kind,seed,exe) for kind in range(7) if div or kind!=4 for seed in range(a.seed,a.seed+min(a.seeds,8))]
        ok=parallel(tasks,lambda task:reset_case(m,a,task),a.jobs,OUT/"reset_results.json") and ok
    if a.arch:ok=arch_campaign(m,a,rtl) and ok
    if a.audit or a.all:
        ar=audit(a,rtl)
        ok=all(v.get("rc",1)==0 and not v.get("errors") for v in ar.values()) and ok
    sys.exit(0 if ok else 1)
if __name__=="__main__":main()
