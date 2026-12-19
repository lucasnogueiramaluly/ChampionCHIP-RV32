`timescale 1ns/1ps
// Testbench individual de rv32im_core.
// Programa curto com encaminhamento, load-use, desvio, JAL, Zmmul e Xicrc; repetido com memoria lenta.
// ONDA: clk imem_req_valid imem_req_addr imem_resp_data dmem_req_valid dmem_req_write dmem_req_addr dmem_req_wdata retire retire_pc ; 340 ; 500
module tb_rv32im_core;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 // Codificadores de instrucao
 function [31:0] R(input [6:0] f7, input [4:0] s2, input [4:0] s1, input [2:0] f3, input [4:0] d); R={f7,s2,s1,f3,d,7'h33}; endfunction
 function [31:0] I(input [11:0] im, input [4:0] s1, input [2:0] f3, input [4:0] d, input [6:0] op); I={im,s1,f3,d,op}; endfunction
 function [31:0] S(input [11:0] im, input [4:0] s2, input [4:0] s1, input [2:0] f3); S={im[11:5],s2,s1,f3,im[4:0],7'h23}; endfunction
 function [31:0] Bq(input [12:0] im, input [4:0] s2, input [4:0] s1, input [2:0] f3); Bq={im[12],im[10:5],s2,s1,f3,im[4:1],im[11],7'h63}; endfunction
 function [31:0] J(input [20:0] im, input [4:0] d); J={im[20],im[10:1],im[11],im[19:12],d,7'h6f}; endfunction

 reg rst=1; wire trap;
 wire imem_req_valid,imem_resp_ready,dmem_req_valid,dmem_req_write,dmem_resp_ready;
 wire [29:0] imem_req_addr,dmem_req_addr; wire [31:0] dmem_req_wdata; wire [3:0] dmem_req_mask;
 reg imem_resp_valid=0,dmem_resp_valid=0; reg [31:0] imem_resp_data=0,dmem_resp_data=0;
 reg lenta=0, livre=1; // com memoria lenta, os pedidos so sao aceitos em alguns ciclos
 wire imem_req_ready=!rst && livre && (!imem_resp_valid || imem_resp_ready);
 wire dmem_req_ready=!rst && livre && (!dmem_resp_valid || dmem_resp_ready);
 rv32im_core dut(.clk(clk),.rst(rst),.trap(trap),
  .imem_req_valid(imem_req_valid),.imem_req_ready(imem_req_ready),.imem_req_addr(imem_req_addr),
  .imem_resp_valid(imem_resp_valid),.imem_resp_ready(imem_resp_ready),.imem_resp_data(imem_resp_data),.imem_resp_error(1'b0),
  .dmem_req_valid(dmem_req_valid),.dmem_req_ready(dmem_req_ready),.dmem_req_addr(dmem_req_addr),.dmem_req_write(dmem_req_write),
  .dmem_req_wdata(dmem_req_wdata),.dmem_req_mask(dmem_req_mask),
  .dmem_resp_valid(dmem_resp_valid),.dmem_resp_ready(dmem_resp_ready),.dmem_resp_data(dmem_resp_data),.dmem_resp_error(1'b0));
 wire retire=dut.retire; wire [31:0] retire_pc=dut.retire_pc;
 reg [31:0] prog[0:63], mem[0:15]; integer n, ciclos, k;
 always @(negedge clk) livre <= lenta ? ($random%3==0) : 1'b1;
 always @(posedge clk) if(rst) begin imem_resp_valid<=0; dmem_resp_valid<=0; end else begin
  if(imem_resp_valid && imem_resp_ready) imem_resp_valid<=0;
  if(dmem_resp_valid && dmem_resp_ready) dmem_resp_valid<=0;
  if(imem_req_valid && imem_req_ready) begin imem_resp_valid<=1; imem_resp_data<=prog[imem_req_addr[5:0]]; end
  if(dmem_req_valid && dmem_req_ready) begin
   dmem_resp_valid<=1; dmem_resp_data<=mem[dmem_req_addr[3:0]];
   if(dmem_req_write) for(n=0;n<4;n=n+1) if(dmem_req_mask[n]) mem[dmem_req_addr[3:0]][8*n +: 8]<=dmem_req_wdata[8*n +: 8];
  end
 end
 task reg_igual(input [4:0] r, input [31:0] v);
  begin conferir(dut.u_rf.registers[r]===v); if(dut.u_rf.registers[r]!==v) $display("  x%0d=%h, esperado %h", r, dut.u_rf.registers[r], v); end
 endtask

 task conferir(input ok);
  begin
   testes=testes+1;
   if(ok!==1'b1) begin
    erros=erros+1;
    if(erros<=10) $display("ERRO em t=%0t ns, verificacao %0d", $time, testes);
   end
  end
 endtask

 initial begin
  $dumpfile("tb_rv32im_core.vcd"); $dumpvars(0, tb_rv32im_core);
  for(i=0;i<64;i=i+1) prog[i]=32'h00100073;
  prog[0]=I(5,0,0,1,7'h13);            // addi x1,x0,5
  prog[1]=I(-12'd3,0,0,2,7'h13);       // addi x2,x0,-3
  prog[2]=R(0,2,1,0,3);                // add  x3,x1,x2      = 2 (encaminhamento)
  prog[3]=R(7'h20,2,1,0,4);            // sub  x4,x1,x2      = 8
  prog[4]=R(1,2,1,0,5);                // mul  x5,x1,x2      = -15
  prog[5]=R(1,2,1,1,6);                // mulh x6,x1,x2      = -1
  prog[6]=R(1,2,1,3,7);                // mulhu x7,x1,x2     = 4
  prog[7]=R(7'h40,0,1,0,8);            // crcb x8,x1,x0      = 0x50a5
  prog[8]={20'h10010,5'd10,7'h37};     // lui  x10,0x10010
  prog[9]=S(0,5,10,2);                 // sw   x5,0(x10)
  prog[10]=I(0,10,2,11,7'h03);         // lw   x11,0(x10)
  prog[11]=I(1,11,0,12,7'h13);         // addi x12,x11,1     = -14 (load-use)
  prog[12]=S(5,1,10,0);                // sb   x1,5(x10)
  prog[13]=I(5,10,4,13,7'h03);         // lbu  x13,5(x10)    = 5
  prog[14]=I(3,0,0,14,7'h13);          // addi x14,x0,3
  prog[15]=I(0,0,0,15,7'h13);          // addi x15,x0,0
  prog[16]=R(0,14,15,0,15);            // add  x15,x15,x14   = 6 ao fim do laco
  prog[17]=I(-12'd1,14,0,14,7'h13);    // addi x14,x14,-1
  prog[18]=Bq(-13'd8,0,14,1);          // bne  x14,x0,-8
  prog[19]=I(1,0,0,17,7'h13);          // addi x17,x0,1
  prog[20]=J(21'd8,16);                // jal  x16,+8        = 0x00400054
  prog[21]=I(99,0,0,17,7'h13);         // pulada
  prog[22]=S(8,15,10,2);               // sw   x15,8(x10)
  for(k=0;k<6;k=k+1) begin
   lenta=(k!=0); rst=1; for(i=0;i<16;i=i+1) mem[i]=0;
   repeat(3) @(negedge clk); rst=0; ciclos=0;
   while(!trap && ciclos<3000) begin @(negedge clk); ciclos=ciclos+1; end
   conferir(trap===1);
   reg_igual(3,2); reg_igual(4,8); reg_igual(5,-32'd15); reg_igual(6,32'hffffffff); reg_igual(7,4); reg_igual(8,32'h50a5);
   reg_igual(11,-32'd15); reg_igual(12,-32'd14); reg_igual(13,5); reg_igual(14,0); reg_igual(15,6); reg_igual(16,32'h00400054); reg_igual(17,1);
   conferir(mem[0]===-32'd15); conferir(mem[1]===32'h00000500); conferir(mem[2]===32'd6);
  end
  if(erros==0) $display("PASS rv32im_core: %0d verificacoes", testes);
  else $display("FAIL rv32im_core: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
