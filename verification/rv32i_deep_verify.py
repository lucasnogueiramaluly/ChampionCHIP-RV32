#!/usr/bin/env python3
"""Independent ISA differential and adversarial bus verification for pipeline_cla16.
Run from repo root. No production RTL or lab.py modifications.
Only Python stdlib, Icarus and vvp required.
"""
import argparse, binascii, collections, concurrent.futures, hashlib, json, random, re, shutil, subprocess, sys, traceback
from pathlib import Path
MASK=0xffffffff
I=0x00400000; D=0x10010000; RAM=8192
STOP=0x00100073
ROOT=Path("build/deep_verify")
def u(x): return x&MASK
def sx(x,n=32): x&=(1<<n)-1; return x-(1<<n) if x>>(n-1) else x
def R(f,rd,a,b,f7=0): return f7<<25|b<<20|a<<15|f<<12|rd<<7|0x33
def IT(f,rd,a,imm,op=0x13): return (imm&4095)<<20|a<<15|f<<12|rd<<7|op
def S(f,a,b,imm):
    imm&=4095; return (imm>>5)<<25|b<<20|a<<15|f<<12|(imm&31)<<7|0x23
def B(f,a,b,imm):
    imm&=8191;return ((imm>>12)&1)<<31|((imm>>5)&63)<<25|b<<20|a<<15|f<<12|((imm>>1)&15)<<8|((imm>>11)&1)<<7|0x63
def J(rd,imm):
    imm&=(1<<21)-1;return ((imm>>20)&1)<<31|((imm>>1)&1023)<<21|((imm>>11)&1)<<20|((imm>>12)&255)<<12|rd<<7|0x6f
def li(rd,x):
    x=u(x);return [(((x+0x800)>>12)&0xfffff)<<12|rd<<7|0x37, IT(0,rd,rd,x&4095)]
def ref(program,div):
    """Decode retired instructions, independent from DUT or generator metadata."""
    regs=[0]*32; ram=bytearray(RAM); rom=b"".join(u(x).to_bytes(4,"little") for x in program)
    pc=I; trace=[]; bus=[]; cov=collections.Counter()
    for step in range(1000000):
        ins=0
        if pc%4 or not (I<=pc<=I+len(rom)-4): return trace,bus,(pc,0),cov
        ins=int.from_bytes(rom[pc-I:pc-I+4],"little")
        op=ins&127; rd=(ins>>7)&31; f=(ins>>12)&7; a=(ins>>15)&31; b=(ins>>20)&31; f7=ins>>25
        A=regs[a]; V=regs[b]; imm=sx(ins>>20,12); nxt=u(pc+4); out=None; name=""
        if op==0x37: out=ins&0xfffff000;name="lui"
        elif op==0x17: out=pc+(ins&0xfffff000);name="auipc"
        elif op==0x13:
            if f==0:out=A+imm;name="addi"
            elif f==2:out=int(sx(A)<imm);name="slti"
            elif f==3:out=int(A<u(imm));name="sltiu"
            elif f==4:out=A^u(imm);name="xori"
            elif f==6:out=A|u(imm);name="ori"
            elif f==7:out=A&u(imm);name="andi"
            elif f==1 and f7==0:out=A<<b;name="slli"
            elif f==5 and f7 in (0,32):out=(sx(A) if f7 else A)>>b;name="srai" if f7 else "srli"
            else:return trace,bus,(pc,ins),cov
        elif op==0x33:
            if f7==0:
                out=[A+V,A<<(V&31),int(sx(A)<sx(V)),int(A<V),A^V,A>>(V&31),A|V,A&V][f]
                name=["add","sll","slt","sltu","xor","srl","or","and"][f]
            elif f7==32 and f in (0,5):
                out=A-V if f==0 else sx(A)>>(V&31);name="sub" if f==0 else "sra"
            elif f7==1 and (div or f<4):
                name=["mul","mulh","mulhsu","mulhu","div","divu","rem","remu"][f]
                if f==0:out=A*V
                elif f==1:out=(sx(A)*sx(V))>>32
                elif f==2:out=(sx(A)*V)>>32
                elif f==3:out=(A*V)>>32
                else:
                    n,d=(sx(A),sx(V)) if f in (4,6) else (A,V)
                    if d==0:q=-1; rem=n;cov["division_by_zero"]+=1
                    else:q=(abs(n)//abs(d))*(-1 if (n<0)^(d<0) else 1);rem=n-d*q
                    if n==-(1<<31) and d==-1:cov["signed_div_overflow"]+=1
                    out=q if f in (4,5) else rem
            elif f7==0x40 and f<=2:
                size=1<<f;out=binascii.crc_hqx((A&((1<<(8*size))-1)).to_bytes(size,"big"),V&65535);name=["crc8","crc16","crc32"][f]
            else:return trace,bus,(pc,ins),cov
        elif op in (0x03,0x23):
            load=op==3
            if f not in ((0,1,2,4,5) if load else (0,1,2)):return trace,bus,(pc,ins),cov
            size=1<<(f&3); offset=imm if load else sx(((ins>>25)<<5)|rd,12)
            addr=u(A+offset);name=(["lb","lh","lw","?","lbu","lhu"][f] if load else ["sb","sh","sw"][f])
            if addr%size:cov["misaligned_data_trap"]+=1;return trace,bus,(pc,ins),cov
            lane=addr&3;mask=((1<<size)-1)<<lane
            wd=u(V<<(8*lane)) if not load else 0
            # Only bytes selected by the bus mask are architecturally meaningful.
            bus.append((addr>>2,int(not load),mask if not load else 0,wd&sum(255<<(8*k) for k in range(4) if mask>>k&1) if not load else 0))
            if D<=addr and addr+size<=D+RAM:
                if load:out=int.from_bytes(ram[addr-D:addr-D+size],"little")
                else:ram[addr-D:addr-D+size]=(V&((1<<(size*8))-1)).to_bytes(size,"little")
            elif load and I<=addr and addr+size<=I+len(rom):
                out=int.from_bytes(rom[addr-I:addr-I+size],"little");cov["rom_load"]+=1
            else:cov["bus_error_trap"]+=1;return trace,bus,(pc,ins),cov
            if load and f<2:out=sx(out,size*8)
        elif op==0x63 and f in (0,1,4,5,6,7):
            off=sx(((ins>>31)<<12)|(((ins>>7)&1)<<11)|(((ins>>25)&63)<<5)|(((ins>>8)&15)<<1),13)
            take={0:A==V,1:A!=V,4:sx(A)<sx(V),5:sx(A)>=sx(V),6:A<V,7:A>=V}[f]
            name={0:"beq",1:"bne",4:"blt",5:"bge",6:"bltu",7:"bgeu"}[f]
            cov[name+("_taken" if take else "_not_taken")]+=1
            if take:nxt=u(pc+off)
        elif op==0x6f:
            off=sx(((ins>>31)<<20)|(((ins>>12)&255)<<12)|(((ins>>20)&1)<<11)|(((ins>>21)&1023)<<1),21)
            out=pc+4;nxt=u(pc+off);name="jal"
        elif op==0x67 and f==0:
            out=pc+4;nxt=u(A+imm)&~1;name="jalr"
        elif op==0x0f and f==0:name="fence"
        else:return trace,bus,(pc,ins),cov
        if nxt%4:cov["misaligned_target_trap"]+=1;return trace,bus,(pc,ins),cov
        if out is not None and rd:regs[rd]=u(out);dest=rd;val=regs[rd]
        else:dest=0;val=0
        trace.append((pc,ins,dest,val));cov[name]+=1;pc=nxt
    raise RuntimeError("Reference exceeded instruction budget")

def generate(seed,count,div):
    r=random.Random(seed);p=[]
    def emit(*x):p.extend(x)
    # x31 RAM base, x29 ROM base, x30 scratch; initialize rest (RF need not reset).
    for rd in range(1,29):emit(*li(rd,r.choice([0,1,-1,0x80000000,0x7fffffff,r.getrandbits(32)])))
    emit(*li(29,I),*li(30,0),*li(31,D))
    # Exhaustive shift amounts and high half sign combinations, including x0.
    for sh in range(32):
        emit(IT(1,3,1,sh),IT(5,4,1,sh),IT(5,5,1,0x400|sh),IT(0,0,1,1))
    for a in (0,1,-1,0x80000000,0x7fffffff,0x55555555):
        for b in (0,1,-1,0x80000000,0x7fffffff,0xaaaaaaaa):
            emit(*li(1,a),*li(2,b))
            for f in range(8 if div else 4):emit(R(f,3,1,2,1),R(0,4,3,2))
            for f in range(3):emit(R(f,5,1,2,0x40))
    # Directed branches both ways; poison stores are forbidden on wrong paths.
    for f in (0,1,4,5,6,7):
        for a,b in ((1,1),(1,2),(-1,1),(2,1)):
            emit(*li(1,a),*li(2,b),B(f,1,2,8),S(2,31,1,0),IT(0,3,3,1))
    emit(J(7,8),S(2,31,7,4),IT(0,8,7,0))
    emit(0x00000f17,IT(0,9,30,13,0x67),S(2,31,9,8),IT(0,10,9,0))
    emit(IT(0,30,0,5),IT(0,30,30,-1),B(1,30,0,-4))
    # Partial word lanes and signed byte/halfword reads, same address hazards.
    emit(*li(1,0x80ff7f01),S(2,31,1,0))
    for off in range(4):
        emit(IT(0,2,31,off,3),IT(4,3,31,off,3),S(0,31,3,off),IT(0,4,31,off,3))
    for off in (0,2):emit(IT(1,2,31,off,3),IT(5,3,31,off,3),S(1,31,3,off))
    last=3
    for k in range(count):
        rd=r.choice([0,last,*range(1,29)]); a=r.choice([0,last,last,*range(1,29)]); b=r.choice([0,last,last,*range(1,29)])
        t=r.randrange(100)
        if t<28:
            f=r.randrange(8);f7=32 if f in (0,5) and r.randrange(3)==0 else 0;emit(R(f,rd,a,b,f7))
        elif t<45:
            f=r.randrange(8);imm=r.randrange(-2048,2048)
            if f in (1,5):imm=r.randrange(32)|(0x400 if f==5 and r.randrange(2) else 0)
            emit(IT(f,rd,a,imm))
        elif t<60:
            f=r.choice([0,1,2,4,5]);size=1<<(f&3);off=r.randrange(256)//size*size
            emit(IT(f,rd,29 if r.randrange(8)==0 else 31,off,3))
        elif t<74:
            f=r.randrange(3);size=1<<f;off=r.randrange(256)//size*size;emit(S(f,31,b,off))
        elif t<85:emit(R(r.randrange(8 if div else 4),rd,a,b,1))
        elif t<90:emit(R(r.randrange(3),rd,a,b,0x40))
        elif t<95:emit(B(r.choice([0,1,4,5,6,7]),a,b,8),S(2,31,b,12))
        elif t<98:emit(J(rd,8),S(2,31,b,16))
        else:emit((r.getrandbits(20)<<12)|rd<<7|r.choice([0x17,0x37]))
        if rd:last=rd
    emit(STOP);return p

def directed(div):
    prefix=li(31,D)+li(29,I)+li(1,0x12345678)+li(2,1)
    return {
      "misaligned_lw":prefix+[IT(2,3,31,1,3),S(2,31,1,0),STOP],
      "misaligned_sh":prefix+[S(1,31,1,1),S(2,31,1,0),STOP],
      "unmapped_load":prefix+[IT(2,3,0,0,3),S(2,31,1,0),STOP],
      "unmapped_store":prefix+[S(2,0,1,0),S(2,31,1,0),STOP],
      "rom_write":prefix+[S(2,29,1,0),S(2,31,1,0),STOP],
      "taken_bad_branch":prefix+[B(0,1,1,2),S(2,31,1,0),STOP],
      "untaken_bad_branch":prefix+[B(1,1,1,2),S(2,31,1,0),STOP],
      "bad_jal":prefix+[J(3,2),S(2,31,1,0),STOP],
      "bad_jalr":prefix+[IT(0,3,29,3,0x67),S(2,31,1,0),STOP],
      "illegal_opcode":prefix+[0xffffffff,S(2,31,1,0),STOP],
      "illegal_shift":prefix+[IT(1,3,1,0x20),S(2,31,1,0),STOP],
      "illegal_crc":prefix+[R(3,3,1,2,0x40),S(2,31,1,0),STOP],
      "wrong_path_illegal":prefix+[J(3,8),0xffffffff,S(2,31,1,0),STOP],
      "fence":prefix+[0x0ff0000f,IT(0,3,1,2),STOP],
      "forward_priority":prefix+[IT(0,1,0,7),IT(0,1,1,1),R(0,3,1,1),S(2,31,3,0),STOP],
      "load_forward_priority":prefix+[S(2,31,1,0),IT(0,2,0,3),IT(2,2,31,0,3),R(0,3,2,2),S(2,31,3,4),STOP],
      "m_stall_forward":prefix+[IT(0,1,0,-17),IT(0,2,0,3),R(1,3,1,2,1),R(2,4,3,1,1),R(0,5,3,4),S(2,31,5,0),STOP],
      "jalr_rd_eq_rs1":prefix+[0x00000f17,IT(0,30,30,13,0x67),S(2,31,1,0),IT(0,3,30,0),STOP],
      "x0_dest":prefix+[IT(0,0,1,7),R(0,0,1,2),R(0,0,1,2,1),IT(0,3,0,4),S(2,31,3,0),STOP],
      "div_mode":prefix+[R(4,3,1,2,1),S(2,31,3,0),STOP],
      "fetch_fault":prefix+[J(0,0x40000),STOP],
    }

TB=r"""
`timescale 1ns/1ps
module tb;
 parameter DIV_ON=0;
 reg clk=0;always #5 clk=~clk;
 reg rst=1;wire trap;
 wire imem_req_valid,imem_req_ready,imem_resp_ready;
 wire [29:0] imem_req_addr;
 reg imem_resp_valid=0,imem_resp_error=0;
 reg [31:0] imem_resp_data=0;
 wire dmem_req_valid,dmem_req_ready,dmem_req_write,dmem_resp_ready;
 wire [29:0] dmem_req_addr;wire [31:0] dmem_req_wdata;wire [3:0] dmem_req_mask;
 reg dmem_resp_valid=0,dmem_resp_error=0;
 reg [31:0] dmem_resp_data=0;
 rv32im_core #(.ENABLE_DIV(DIV_ON),.CRC_SWAP_OPERANDS(1),.FORWARD(1)) dut(.*);
 reg [31:0] rom[0:65535],ram[0:2047];
 integer words,delay_max,limit,cycle=0,after_trap=0;
 integer idelay=0,ddelay=0,ii,k;
 reg ipending=0,dpending=0;
 reg [31:0] rng=1;
 reg ihold=0,dhold=0;
 reg [29:0] ia;
 reg [66:0] dpayload;
 reg irhold=0,drhold=0;
 reg [32:0] irpayload,drpayload;
 reg [8191:0] file;
 integer rv_rd;reg [31:0] rv_value;
 wire i_ok=imem_req_addr>=30'h00100000 && (imem_req_addr-30'h00100000)<words;
 wire d_rom=dmem_req_addr>=30'h00100000 && (dmem_req_addr-30'h00100000)<words;
 wire d_ram=dmem_req_addr>=30'h04004000 && (dmem_req_addr-30'h04004000)<2048;
 assign imem_req_ready=!rst&&!ipending&&(!imem_resp_valid||imem_resp_ready)&&(delay_max==0||rng[2:0]!=0);
 assign dmem_req_ready=!rst&&!dpending&&(!dmem_resp_valid||dmem_resp_ready)&&(delay_max==0||rng[5:3]!=0);
 initial begin
   if(!$value$plusargs("ROM=%s",file))$fatal(1,"missing ROM");
   if(!$value$plusargs("WORDS=%d",words))$fatal(1,"missing WORDS");
   if(!$value$plusargs("LATENCY=%d",delay_max))delay_max=7;
   if(!$value$plusargs("LIMIT=%d",limit))limit=500000;
   if(!$value$plusargs("SEED=%d",rng))rng=1;
   if(rng==0)rng=1;
   if(words<1||words>65536)$fatal(1,"bad ROM size");
   for(ii=0;ii<2048;ii=ii+1)ram[ii]=0;
   $readmemh(file,rom,0,words-1);
   if($test$plusargs("VCD"))begin $dumpfile("debug.vcd");$dumpvars(0,tb);end
   repeat(4)@(negedge clk);rst=0;
 end
 always @(posedge clk)if(!rst)begin
   cycle=cycle+1;if(cycle>limit)$fatal(1,"timeout at cycle %0d",cycle);
   rng<={rng[30:0],rng[31]^rng[21]^rng[1]^rng[0]};
   // Check payloads and valid stay stable during backpressure.
   if(ihold&&(!imem_req_valid||imem_req_addr!==ia))$fatal(1,"IF request stability");
   if(dhold&&(!dmem_req_valid||{dmem_req_addr,dmem_req_write,dmem_req_wdata,dmem_req_mask}!==dpayload))$fatal(1,"DMEM request stability");
   ihold<=imem_req_valid&&!imem_req_ready;ia<=imem_req_addr;
   dhold<=dmem_req_valid&&!dmem_req_ready;dpayload<={dmem_req_addr,dmem_req_write,dmem_req_wdata,dmem_req_mask};
   if(irhold&&(!imem_resp_valid||{imem_resp_error,imem_resp_data}!==irpayload))$fatal(1,"IF response model stability");
   if(drhold&&(!dmem_resp_valid||{dmem_resp_error,dmem_resp_data}!==drpayload))$fatal(1,"DMEM response model stability");
   irhold<=imem_resp_valid&&!imem_resp_ready;irpayload<={imem_resp_error,imem_resp_data};
   drhold<=dmem_resp_valid&&!dmem_resp_ready;drpayload<={dmem_resp_error,dmem_resp_data};
   if(imem_resp_valid&&imem_resp_ready)imem_resp_valid<=0;
   if(dmem_resp_valid&&dmem_resp_ready)dmem_resp_valid<=0;
   if(ipending)begin
     if(idelay==0)begin ipending<=0;imem_resp_valid<=1;end
     else idelay<=idelay-1;
   end
   if(dpending)begin
     if(ddelay==0)begin dpending<=0;dmem_resp_valid<=1;end
     else ddelay<=ddelay-1;
   end
   if(imem_req_valid&&imem_req_ready)begin
     imem_resp_error<=!i_ok;imem_resp_data<=i_ok?rom[imem_req_addr-30'h00100000]:0;
     if(delay_max==0||rng[15:8]%(delay_max+1)==0)imem_resp_valid<=1;
     else begin ipending<=1;idelay<=rng[15:8]%(delay_max+1)-1;end
   end
   if(dmem_req_valid&&dmem_req_ready)begin
     if(trap)$fatal(1,"DMEM after trap");
     $display("BUS %h %b %h %h",dmem_req_addr,dmem_req_write,dmem_req_mask,dmem_req_wdata);
     dmem_resp_error<=!(d_ram||(d_rom&&!dmem_req_write));
     dmem_resp_data<=d_ram?ram[dmem_req_addr-30'h04004000]:d_rom?rom[dmem_req_addr-30'h00100000]:0;
     if(d_ram&&dmem_req_write)for(k=0;k<4;k=k+1)if(dmem_req_mask[k])
       ram[dmem_req_addr-30'h04004000][8*k+:8]<=dmem_req_wdata[8*k+:8];
     if(delay_max==0||rng[23:16]%(delay_max+1)==0)dmem_resp_valid<=1;
     else begin dpending<=1;ddelay<=rng[23:16]%(delay_max+1)-1;end
   end
   if(dut.retire)begin
     if(trap)$fatal(1,"retire after trap");
     rv_rd=(dut.u_rf.write_enable&&dut.u_rf.rd!=0)?dut.u_rf.rd:0;
     rv_value=rv_rd!=0?dut.u_rf.write_data:0;
     $display("RET %h %h %h %h",dut.retire_pc,dut.retire_instruction,rv_rd,rv_value);
     #1;
     if(rv_rd!=0&&dut.u_rf.registers[rv_rd]!==rv_value)$fatal(1,"RF write mismatch");
   end
   if(trap)begin
     if(after_trap==0)$display("TRAP %h %h",dut.trap_pc,dut.trap_instruction);
     after_trap=after_trap+1;
     if(after_trap==8)begin $display("DONE %d",cycle);$finish;end
   end
 end
endmodule
"""
def write(p,s):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(s)
def run(cmd,log,cwd=None):
    with log.open("w") as f:r=subprocess.run(list(map(str,cmd)),cwd=cwd,stdout=f,stderr=subprocess.STDOUT)
    return r.returncode
def parse(s):
    ret=[];bus=[];trap=None;cycles=None
    for l in s.splitlines():
        t=l.strip().split()
        if not t:continue
        if t[0]=="RET":ret.append(tuple(int(x,16) for x in t[1:]))
        elif t[0]=="BUS":
            addr,wr=int(t[1],16),int(t[2],2)
            if wr:
                mask,data=int(t[3],16),int(t[4],16);data&=sum(255<<(8*k) for k in range(4) if mask>>k&1)
            else:mask=data=0
            bus.append((addr,wr,mask,data))
        elif t[0]=="TRAP":trap=tuple(int(x,16) for x in t[1:])
        elif t[0]=="DONE":cycles=int(t[1])
    return ret,bus,trap,cycles
def first_diff(a,b):
    for i,(x,y) in enumerate(zip(a,b)):
        if x!=y:return f"index {i}: expected {x}, actual {y}"
    if len(a)!=len(b):return f"length expected {len(a)}, actual {len(b)}; first extra/missing expected {a[len(b):len(b)+1]} actual {b[len(a):len(a)+1]}"
    return None
def case(task):
    name,program,div,delay,seed,exe,vcd=task
    folder=(ROOT/f"div{div}_lat{delay}"/name).resolve();folder.mkdir(parents=True,exist_ok=True)
    write(folder/"program.hex","".join(f"{u(x):08x}\n" for x in program))
    trace,bus,trap,cov=ref(program,div)
    write(folder/"expected.json",json.dumps({"retire":trace,"bus":bus,"trap":trap,"coverage":cov},indent=1))
    args=["vvp",exe,f"+ROM={folder/'program.hex'}",f"+WORDS={len(program)}",f"+LATENCY={delay}",f"+SEED={seed or 1}",f"+LIMIT={max(1000,len(trace)*120+1000)}"]
    rc=run(args,folder/"sim.log",folder)
    try:
        actual,ab,at,cycles=parse((folder/"sim.log").read_text())
        error=next((f"{label}: {diff}" for label,diff in [("retire",first_diff(trace,actual)),("bus",first_diff(bus,ab)),("trap",None if trap==at else f"expected {trap}, actual {at}")] if diff),None)
        if rc or not cycles:error=error or f"simulator exit={rc}, DONE={cycles}"
    except Exception as e: error=f"Trace parse: {e}";cycles=None
    if error and vcd:run(args+["+VCD"],folder/"debug.log",folder)
    result={"case":name,"div":div,"latency":delay,"seed":seed,"retired":len(trace),"cycles":cycles,"status":"FAIL" if error else "PASS","error":error,"folder":str(folder),"coverage":dict(cov) if not error else {}}
    write(folder/"result.json",json.dumps(result,indent=2))
    return result
def selftest():
    # Independent known reference cases (incl signed arithmetic and architectural zero).
    p=li(1,0x80000000)+li(2,-1)+[R(4,3,1,2,1),R(6,4,1,2,1),R(0,0,1,2),STOP]
    t,b,tr,c=ref(p,1);assert t[-3][2:]==(3,0x80000000) and t[-2][2:]==(4,0) and t[-1][2:]==(0,0)
    assert binascii.crc_hqx(b"123456789",0xffff)==0x29b1
    for d in (0,1):
        for seed in range(30):
            p=generate(seed,100,d);t,b,tr,c=ref(p,d);assert tr==(I+4*(len(p)-1),STOP),(seed,tr)
        for n,p in directed(d).items():ref(p,d)
    print("Python model/generator self-test PASS (60 programs; no RTL run)")
def main():
    ap=argparse.ArgumentParser();ap.add_argument("--rtl",default="experiments/pipeline_cla16/rtl");ap.add_argument("--seed",type=int,default=42);ap.add_argument("--seeds",type=int,default=8);ap.add_argument("--count",type=int,default=1200);ap.add_argument("--jobs",type=int,default=4);ap.add_argument("--latencies",type=int,nargs="+",default=[0,7,31]);ap.add_argument("--modes",type=int,nargs="+",choices=[0,1],default=[0,1]);ap.add_argument("--no-vcd",action="store_true");ap.add_argument("--selftest",action="store_true");a=ap.parse_args()
    selftest()
    if a.selftest:return
    if min(a.seeds,a.count,a.jobs)<1 or min(a.latencies)<0 or a.count>20000:ap.error("invalid sizes")
    for tool in ("iverilog","vvp"):
        if not shutil.which(tool):ap.error(f"missing {tool}")
    rtl=Path(a.rtl).resolve();files=sorted(rtl.glob("*.v"))+sorted(rtl.glob("*.sv"))
    if not (rtl/"rv32im_core.sv").exists():ap.error("selected RTL missing")
    ROOT.mkdir(parents=True,exist_ok=True);write(ROOT/"tb.sv",TB)
    write(ROOT/"manifest.json",json.dumps({"rtl":str(rtl),"adder_block_width":16,"crc_swap_operands":1,"files":{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in files},"args":vars(a)},indent=2))
    tasks=[]
    for div in a.modes:
        exe=(ROOT/f"sim_div{div}.vvp").resolve()
        cmd=["iverilog","-g2012","-DADDER_BLOCK_WIDTH=16","-s","tb",f"-Ptb.DIV_ON={div}","-o",exe,*files,ROOT/"tb.sv"]
        if run(cmd,ROOT/f"compile_div{div}.log"):raise RuntimeError((ROOT/f"compile_div{div}.log").read_text()[-4000:])
        for delay in a.latencies:
            for name,p in directed(div).items():tasks.append((name,p,div,delay,a.seed,exe,not a.no_vcd))
            for seed in range(a.seed,a.seed+a.seeds):tasks.append((f"random_{seed}",generate(seed,a.count,div),div,delay,seed,exe,not a.no_vcd))
    results=[];cov=collections.Counter()
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for f in concurrent.futures.as_completed([pool.submit(case,t) for t in tasks]):
            r=f.result();results.append(r);cov.update(r["coverage"])
            print(r["status"],r["case"],"div",r["div"],"lat",r["latency"],"ret",r["retired"],r["error"] or "",flush=True)
            write(ROOT/"results.json",json.dumps(results,indent=2))
    passed=[r for r in results if r["status"]=="PASS"]
    summary={"cases":len(results),"pass":len(passed),"fail":len(results)-len(passed),"compared_retired":sum(r["retired"] for r in passed),"coverage_passed":dict(sorted(cov.items())),"failed":[r for r in results if r["status"]=="FAIL"]}
    write(ROOT/"summary.json",json.dumps(summary,indent=2))
    print(json.dumps({k:v for k,v in summary.items() if k not in ("coverage_passed","failed")},indent=2));print("Results:",ROOT/"summary.json")
    sys.exit(int(bool(summary["fail"])))
if __name__=="__main__":main()
