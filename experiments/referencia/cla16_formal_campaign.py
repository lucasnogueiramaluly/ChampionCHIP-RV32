#!/usr/bin/env python3
import pathlib as P, subprocess as S, datetime, json, shutil, os, re
root=P.Path.home()/'Projects/Hardware/rv32i-single-cycle/rv32i-single-cycle'; rtl=root/'experiments/pipeline_cla16/rtl'; out=root/'build'/('formal_'+datetime.datetime.now().strftime('%Y%m%d_%H%M%S')); out.mkdir(parents=True)
files=sorted(rtl.glob('*.v'))+sorted(rtl.glob('*.sv')); assert files
read='read_verilog -sv -DADDER_BLOCK_WIDTH=16 '+' '.join('"'+str(p)+'"' for p in files)+'\n'
results=[]
def run(name,script,limit=180):
 p=out/(name+'.ys'); p.write_text(script); log=out/(name+'.log')
 try:
  with log.open('w') as f: rc=S.run(['yosys','-Q','-s',str(p)],stdout=f,stderr=S.STDOUT,timeout=limit).returncode
 except S.TimeoutExpired: rc=124
 t=log.read_text(errors='replace'); status='PASS' if rc==0 and ('SUCCESS!' in t or 'Equivalence successfully proven!' in t) else 'TIMEOUT' if rc==124 else 'UNPROVEN_OR_ERROR'
 results.append(dict(test=name,status=status,exit_code=rc)); print(name,status,flush=True); (out/'summary.json').write_text(json.dumps(results,indent=2))
checks={
'adder':'''module check(input [31:0] a,b,input sub,output ok); wire [31:0] r; wire c; wire [32:0] expected={1'b0,a}+{1'b0,(b^{32{sub}})}+sub; adder_subtractor #(.BLOCK_WIDTH(16)) d(sub,a,b,r,c); assign ok=({c,r}==expected); endmodule''',
'shifter':'''module check(input [31:0] a,input right,sig,input [4:0] n,output ok); wire [31:0] r; reg [31:0] expected; barrel_shifter d(a,right,sig,n,r); always @* if(!right) expected=a<<n; else if(sig) expected=$signed(a)>>>n; else expected=a>>n; assign ok=r==expected; endmodule''',
'comparator':'''module check(input [31:0] a,b,input sig,output ok); wire g,e; mag_comparator d(sig,a,b,g,e); wire expected=sig?($signed(a)>$signed(b)):(a>b); assign ok=(g==expected)&&(e==(a==b)); endmodule''',
'crc':'''module check(input [31:0] a,b,input [1:0] size,output ok); wire [31:0] r; reg [15:0] c; integer i; xicrc #(.SWAP_OPERANDS(1)) d(a,b,size,r); always @* begin c=b[15:0]; for(i=31;i>=0;i=i-1) if((size==2)||(size==1&&i<16)||(size==0&&i<8)) c={c[14:0],1'b0} ^ ((c[15]^a[i])?16'h1021:16'h0); end assign ok=r==((size==3)?32'b0:{16'b0,c}); endmodule'''}
for name,src in checks.items():
 p=out/(name+'.sv'); p.write_text(src+'\n'); run(name,read+f'read_verilog -sv "{p}"\nprep -top check -flatten\nsat -verify -prove ok 1 -show-inputs -show-outputs\n')
# Compare actual elaborated file, not a regenerated approximation.
elabs=sorted((P.Path.home()/'Tools/OpenLane/designs').glob('cla16_*/elaborated.v'))
if elabs:
 elab=elabs[-1]; print('Elaborated candidate:',elab,flush=True)
 base=read+'chparam -set ENABLE_DIV 0 -set CRC_SWAP_OPERANDS 1 -set FORWARD 1 rv32im_core\nprep -top rv32im_core -flatten\nrename rv32im_core gold\ndesign -stash gold\n'
 gate=f'read_verilog -sv "{elab}"\nprep -top rv32im_core -flatten\nrename rv32im_core gate\ndesign -stash gate\n'
 eq='design -copy-from gold -as gold gold\ndesign -copy-from gate -as gate gate\nequiv_make gold gate equiv\nhierarchy -top equiv\nequiv_simple -seq 2\nequiv_induct -seq 5\nequiv_status -assert\n'
 run('rtl_vs_elaborated',base+gate+eq,600)
else: print('No elaborated candidate found')
print('Results:',out)
