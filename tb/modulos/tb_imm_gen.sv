`timescale 1ns/1ps
// Testbench individual de imm_gen.
// Monta instrucoes a partir de um imediato conhecido e confere a extracao nos formatos I, S, B, U e J.
// ONDA: instruction immediate esperado ; 0 ; 100
module tb_imm_gen;
 integer testes=0, erros=0, i;
 reg [31:0] instruction, esperado, r; wire [31:0] immediate;
 imm_gen dut(.instruction(instruction),.immediate(immediate));
 task aplicar(input [31:0] ins, input [31:0] e);
  begin instruction=ins; esperado=e; #10; conferir(immediate===esperado); end
 endtask
 // Codificadores do manual RISC-V; rs1, rs2, rd e funct3 recebem bits quaisquer.
 task tipo_i(input signed [11:0] v, input [6:0] op, input [31:0] x); aplicar({v,x[19:7],op},{{20{v[11]}},v}); endtask
 task tipo_s(input signed [11:0] v, input [31:0] x); aplicar({v[11:5],x[24:12],v[4:0],7'h23},{{20{v[11]}},v}); endtask
 task tipo_b(input signed [12:0] v, input [31:0] x);
  aplicar({v[12],v[10:5],x[24:12],v[4:1],v[11],7'h63},{{19{v[12]}},v[12:1],1'b0}); endtask
 task tipo_u(input [19:0] v, input [6:0] op, input [31:0] x); aplicar({v,x[11:7],op},{v,12'b0}); endtask
 task tipo_j(input signed [20:0] v, input [31:0] x);
  aplicar({v[20],v[10:1],v[11],v[19:12],x[11:7],7'h6f},{{11{v[20]}},v[20:1],1'b0}); endtask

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
  $dumpfile("tb_imm_gen.vcd"); $dumpvars(0, tb_imm_gen);
  tipo_i(12'h7ff,7'h13,0); tipo_i(-12'sd1,7'h13,0); tipo_i(-12'sd2048,7'h03,0);
  tipo_s(12'sd20,0);       tipo_s(-12'sd4,0);
  tipo_b(13'sd16,0);       tipo_b(-13'sd4096,0);
  tipo_u(20'hfffff,7'h37,0);
  tipo_j(21'sd2048,0);     tipo_j(-21'sd2,0);
  aplicar(32'h002081b3,0); // ADD nao tem imediato
  for(i=0;i<500;i=i+1) begin
   r=$random;
   tipo_i($random,7'h13,r); tipo_i($random,7'h03,r); tipo_i($random,7'h67,r);
   tipo_s($random,r); tipo_b($random,r); tipo_u($random,7'h37,r); tipo_u($random,7'h17,r); tipo_j($random,r);
  end
  if(erros==0) $display("PASS imm_gen: %0d verificacoes", testes);
  else $display("FAIL imm_gen: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
