`timescale 1ns/1ps
// Testbench individual de pc_plus_imm.
// Alvo de desvios e JAL, com deslocamento positivo e negativo.
// ONDA: current_pc imm next_pc ; 0 ; 50
module tb_pc_plus_imm;
 integer testes=0, erros=0, i;
 reg [31:0] current_pc,imm; wire [31:0] next_pc;
 pc_plus_imm dut(.current_pc(current_pc),.imm(imm),.next_pc(next_pc));
 task aplicar(input [31:0] p, input [31:0] d); begin current_pc=p; imm=d; #10; conferir(next_pc===p+d); end endtask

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
  $dumpfile("tb_pc_plus_imm.vcd"); $dumpvars(0, tb_pc_plus_imm);
  aplicar(32'h00400000,32'd16); aplicar(32'h00400010,-32'd16); aplicar(32'h0040fffc,32'd8);
  aplicar(32'h00400000,-32'd4096); aplicar(32'h00400000,32'h12345000);
  for(i=0;i<2000;i=i+1) aplicar($random,$random);
  if(erros==0) $display("PASS pc_plus_imm: %0d verificacoes", testes);
  else $display("FAIL pc_plus_imm: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
