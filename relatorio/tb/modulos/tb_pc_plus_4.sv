`timescale 1ns/1ps
// Testbench individual de pc_plus_4.
// Endereco da proxima instrucao sequencial.
// ONDA: current_pc next_pc ; 0 ; 50
module tb_pc_plus_4;
 integer testes=0, erros=0, i;
 reg [31:0] current_pc; wire [31:0] next_pc;
 pc_plus_4 dut(.current_pc(current_pc),.next_pc(next_pc));
 task aplicar(input [31:0] p); begin current_pc=p; #10; conferir(next_pc===p+32'd4); end endtask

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
  $dumpfile("tb_pc_plus_4.vcd"); $dumpvars(0, tb_pc_plus_4);
  aplicar(32'h00400000); aplicar(32'h00400004); aplicar(32'h0000fffc); aplicar(32'h0040fffc); aplicar(32'hfffffffc);
  for(i=0;i<2000;i=i+1) aplicar($random);
  if(erros==0) $display("PASS pc_plus_4: %0d verificacoes", testes);
  else $display("FAIL pc_plus_4: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
