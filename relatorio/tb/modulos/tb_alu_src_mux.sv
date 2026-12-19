`timescale 1ns/1ps
// Testbench individual de alu_src_mux.
// alu_src = 1 escolhe o registrador; alu_src = 0 escolhe o imediato.
// ONDA: alu_src register_data immediate alu_b_input ; 0 ; 60
module tb_alu_src_mux;
 integer testes=0, erros=0, i;
 reg alu_src; reg [31:0] register_data,immediate; wire [31:0] alu_b_input;
 alu_src_mux dut(.alu_src(alu_src),.register_data(register_data),.immediate(immediate),.alu_b_input(alu_b_input));
 task aplicar(input s, input [31:0] r, input [31:0] im);
  begin alu_src=s; register_data=r; immediate=im; #10; if(s) conferir(alu_b_input===r); else conferir(alu_b_input===im); end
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
  $dumpfile("tb_alu_src_mux.vcd"); $dumpvars(0, tb_alu_src_mux);
  aplicar(0,32'haaaa5555,32'h00000010); aplicar(1,32'haaaa5555,32'h00000010);
  aplicar(0,32'h00000000,32'hffffffff); aplicar(1,32'h00000000,32'hffffffff);
  for(i=0;i<1000;i=i+1) aplicar($random,$random,$random);
  if(erros==0) $display("PASS alu_src_mux: %0d verificacoes", testes);
  else $display("FAIL alu_src_mux: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
