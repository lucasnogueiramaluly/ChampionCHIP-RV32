#!/usr/bin/env python3
import concurrent.futures as cf, pathlib as P, subprocess as S, re, csv, os, datetime, itertools
root=P.Path.cwd(); net=root/'build/pipeline_cla16/sky130_fwd1/mapped.v'; libs=P.Path.home()/'Tools/OpenSTA/test/sky130hd'; out=root/'build'/('cla16_timing_audit_'+datetime.datetime.now().strftime('%Y%m%d_%H%M%S')); out.mkdir(parents=True)
assert net.is_file(), net
corners={'TT':libs/'sky130_fd_sc_hd__tt_025C_1v80.lib','SS':libs/'sky130_fd_sc_hd__ss_n40C_1v40.lib','FF':libs/'sky130_fd_sc_hd__ff_n40C_1v95.lib','original':root/'build/sky130_preview/sky130.lib'}
for p in corners.values(): assert p.is_file(),p
profiles={'baseline':(0,0,0,5,.05),'moderate':(1,1,.25,20,.1),'stress':(2.5,1,.5,50,.2)}
def run(job):
 c,f,p=job; i,o,u,l,tr=profiles[p]; period=1000/f; name=f'{c}_{f}_{p}'; t=out/(name+'.tcl'); log=out/(name+'.log')
 t.write_text(f'''read_liberty {{{corners[c]}}}
read_verilog {{{net}}}
link_design rv32im_core
set_cmd_units -time ns -capacitance fF
create_clock -name clk -period {period} [get_ports clk]
set inputs [get_ports {{rst imem_req_ready imem_resp_valid imem_resp_data* imem_resp_error dmem_req_ready dmem_resp_valid dmem_resp_data* dmem_resp_error}}]
set_input_delay -clock clk -max {i} $inputs
set_input_delay -clock clk -min 0 $inputs
set_input_transition {tr} $inputs
set_output_delay -clock clk -max {o} [all_outputs]
set_output_delay -clock clk -min 0 [all_outputs]
set_load {l} [all_outputs]
set_clock_uncertainty -setup {u} [get_clocks clk]
check_setup -verbose
report_checks -path_delay max -digits 5
report_checks -path_delay min -digits 5
report_worst_slack -max -digits 5
report_worst_slack -min -digits 5
report_tns -max -digits 5
report_tns -min -digits 5
exit
''')
 r=S.run(['sta','-exit',str(t)],stdout=S.PIPE,stderr=S.STDOUT,text=True); log.write_text(r.stdout)
 def val(pattern):
  m=re.search(pattern+r'\s+([-+]?\d+(?:\.\d+)?)',r.stdout); return float(m.group(1)) if m else None
 setup=val('worst slack max'); hold=val('worst slack min'); error=r.returncode!=0 or bool(re.search(r'(?im)^\s*Error:',r.stdout)) or setup is None or hold is None
 row=dict(corner=c,mhz=f,profile=p,setup_slack_ns=setup,hold_slack_ns=hold,setup_tns_ns=val('tns max'),hold_tns_ns=val('tns min'),status='ERROR' if error else 'MET' if min(setup,hold)>=0 else 'VIOLATION',log=log.name)
 print(row,flush=True); return row
jobs=list(itertools.product(corners,[80,100,125,150,175,188,200],profiles)); jobs.append(('original',1000/30,'baseline'))
with cf.ThreadPoolExecutor(max_workers=min(6,os.cpu_count() or 1)) as pool: rows=list(pool.map(run,jobs))
with (out/'summary.csv').open('w') as f: w=csv.DictWriter(f,fieldnames=rows[0]); w.writeheader(); w.writerows(rows)
print('RESULTS:',out/'summary.csv')
