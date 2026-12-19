`timescale 1ns/1ps
// Testbench individual de championchip_system.
// Nucleo ligado a ROM e RAM: soma um vetor constante da ROM, grava e rele o resultado na RAM.
// ONDA: clk rst_i pc_busca retire retire_pc x5 x6 trap_o ; 0 ; 160
module tb_championchip_system;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 // Codificadores de instrucao
 function [31:0] R(input [6:0] f7, input [4:0] s2, input [4:0] s1, input [2:0] f3, input [4:0] d); R={f7,s2,s1,f3,d,7'h33}; endfunction
 function [31:0] I(input [11:0] im, input [4:0] s1, input [2:0] f3, input [4:0] d, input [6:0] op); I={im,s1,f3,d,op}; endfunction
 function [31:0] S(input [11:0] im, input [4:0] s2, input [4:0] s1, input [2:0] f3); S={im[11:5],s2,s1,f3,im[4:0],7'h23}; endfunction
 function [31:0] Bq(input [12:0] im, input [4:0] s2, input [4:0] s1, input [2:0] f3); Bq={im[12],im[10:5],s2,s1,f3,im[4:1],im[11],7'h63}; endfunction
 function [31:0] J(input [20:0] im, input [4:0] d); J={im[20],im[10:1],im[11],im[19:12],d,7'h6f}; endfunction

 reg rst_i=1; wire trap_o;
 championchip_system dut(.clk_i(clk),.rst_i(rst_i),.trap_o(trap_o));
 wire retire=dut.u_core.retire; wire [31:0] retire_pc=dut.u_core.retire_pc, pc_busca={dut.imem_req_addr,2'b00};
 wire [31:0] x5=dut.u_core.u_rf.registers[5], x6=dut.u_core.u_rf.registers[6];
 integer ciclos,k; reg [31:0] soma;
 `define ROM dut.u_memory.u_rom.memory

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
  $dumpfile("tb_championchip_system.vcd"); $dumpvars(0, tb_championchip_system);
  for(i=0;i<512;i=i+1) `ROM[i]=32'h00100073;
  `ROM[0]={20'h00400,5'd1,7'h37};      // lui  x1,0x400      endereco da ROM
  `ROM[1]=I(8,0,0,4,7'h13);            // addi x4,x0,8       contador
  `ROM[2]=I(0,0,0,6,7'h13);            // addi x6,x0,0       soma
  `ROM[3]=I(12'h100,1,2,5,7'h03);      // lw   x5,256(x1)
  `ROM[4]=R(0,5,6,0,6);                // add  x6,x6,x5
  `ROM[5]=I(4,1,0,1,7'h13);            // addi x1,x1,4
  `ROM[6]=I(-12'd1,4,0,4,7'h13);       // addi x4,x4,-1
  `ROM[7]=Bq(-13'd16,0,4,1);           // bne  x4,x0,-16
  `ROM[8]={20'h10010,5'd2,7'h37};      // lui  x2,0x10010    endereco da RAM
  `ROM[9]=S(0,6,2,2);                  // sw   x6,0(x2)
  `ROM[10]=I(0,2,2,7,7'h03);           // lw   x7,0(x2)
  for(k=0;k<20;k=k+1) begin
   soma=0; for(i=0;i<8;i=i+1) begin `ROM[64+i]=(k==0)?i+1:$random; soma=soma+`ROM[64+i]; end
   rst_i=1; repeat(3) @(negedge clk); rst_i=0; ciclos=0;
   while(!trap_o && ciclos<2000) begin @(negedge clk); ciclos=ciclos+1; end
   conferir(trap_o===1); conferir(x6===soma); conferir(dut.u_core.u_rf.registers[7]===soma);
   conferir(dut.u_memory.u_ram.memory[0]===soma);
  end
  if(erros==0) $display("PASS championchip_system: %0d verificacoes", testes);
  else $display("FAIL championchip_system: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
