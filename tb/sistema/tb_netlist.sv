`timescale 1ns/1ps
// Executa o mesmo programa no RTL e na netlist pós-layout (results/final/verilog/gl)
// e compara as saídas do núcleo a cada ciclo. Simulação funcional, sem atrasos de SDF.
module memoria #(parameter HEX="")(input clk,rst,irv,output irr,input [29:0] ira,output ipv,input ipr,output [31:0] ipd,output ipe,
 input drv,output drr,input [29:0] dra,input drw,input [31:0] drd,input [3:0] drm,output dpv,input dpr,output [31:0] dpd,output dpe);
 champion_memory_map #(.IMEM_HEX(HEX)) m(.clk(clk),.rst(rst),.imem_req_valid(irv),.imem_req_ready(irr),.imem_req_addr(ira),
  .imem_resp_valid(ipv),.imem_resp_ready(ipr),.imem_resp_data(ipd),.imem_resp_error(ipe),
  .dmem_req_valid(drv),.dmem_req_ready(drr),.dmem_req_addr(dra),.dmem_req_write(drw),.dmem_req_wdata(drd),.dmem_req_mask(drm),
  .dmem_resp_valid(dpv),.dmem_resp_ready(dpr),.dmem_resp_data(dpd),.dmem_resp_error(dpe));
endmodule
module tb_netlist;
 reg clk=0,rst=1; always #10 clk=~clk;
 `define LADO(p) wire p``irv,p``irr,p``ipv,p``ipr,p``ipe,p``drv,p``drr,p``drw,p``dpv,p``dpr,p``dpe,p``trap; wire [29:0] p``ira,p``dra; wire [31:0] p``ipd,p``drd,p``dpd; wire [3:0] p``drm; \
  memoria #(.HEX("firmware.hex")) p``mem(clk,rst,p``irv,p``irr,p``ira,p``ipv,p``ipr,p``ipd,p``ipe,p``drv,p``drr,p``dra,p``drw,p``drd,p``drm,p``dpv,p``dpr,p``dpd,p``dpe);
 `define PORTAS(p) (.clk(clk),.rst(rst),.trap(p``trap),.imem_req_valid(p``irv),.imem_req_ready(p``irr),.imem_req_addr(p``ira), \
  .imem_resp_valid(p``ipv),.imem_resp_ready(p``ipr),.imem_resp_data(p``ipd),.imem_resp_error(p``ipe), \
  .dmem_req_valid(p``drv),.dmem_req_ready(p``drr),.dmem_req_addr(p``dra),.dmem_req_write(p``drw),.dmem_req_wdata(p``drd),.dmem_req_mask(p``drm), \
  .dmem_resp_valid(p``dpv),.dmem_resp_ready(p``dpr),.dmem_resp_data(p``dpd),.dmem_resp_error(p``dpe))
 `LADO(r_)
 `LADO(g_)
 rv32im_core rtl `PORTAS(r_);
 top netlist `PORTAS(g_);
 integer ciclos=0,dif=0,buscas=0,dados=0,n; reg ok; reg fim=0;
 initial begin repeat(5) @(negedge clk); rst=0; end
 always @(negedge clk) if(!rst && !fim) begin
  ciclos=ciclos+1;
  ok = {r_irv,r_drv,r_trap}==={g_irv,g_drv,g_trap};
  if(r_irv) begin ok=ok && r_ira===g_ira; if(r_irr) buscas=buscas+1; end
  if(r_ipv) ok=ok && r_ipr===g_ipr;
  if(r_dpv) ok=ok && r_dpr===g_dpr;
  if(r_drv) begin
   ok=ok && r_dra===g_dra && r_drw===g_drw; if(r_drr) dados=dados+1;
   if(r_drw) begin ok=ok && r_drm===g_drm; for(n=0;n<4;n=n+1) if(r_drm[n]) ok=ok && r_drd[8*n +: 8]===g_drd[8*n +: 8]; end
  end
  if(!ok) begin dif=dif+1; if(dif<=5) $display("DIFERENCA no ciclo %0d: busca %h/%h dados %h/%h", ciclos, r_ira, g_ira, r_dra, g_dra); end
  if(rtl.retire && rtl.retire_pc==32'h004003ec && rtl.u_rf.registers[4]===0) begin
   fim=1; $display("%0s netlist: firmware ate 0x004003ec, %0d ciclos, %0d buscas, %0d acessos a dados, %0d diferencas", dif==0?"PASS":"FAIL", ciclos, buscas, dados, dif); $finish;
  end
  if(r_trap && $test$plusargs("ate_trap")) begin // programas gerados terminam em EBREAK
   fim=1; $display("%0s netlist: programa ate o EBREAK, %0d ciclos, %0d buscas, %0d acessos a dados, %0d diferencas", dif==0?"PASS":"FAIL", ciclos, buscas, dados, dif); $finish;
  end
  if(r_trap || ciclos>5000) begin fim=1; $display("FAIL netlist: sem chegar ao fim"); $finish; end
 end
endmodule
