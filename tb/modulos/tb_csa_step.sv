`timescale 1ns/1ps
// Testbench individual de csa_step.
// Um passo carry-save: s + c + carry + a*digit deve ser igual a 256*(ns + nc + ncarry) + low.
// ONDA: passo a digit s c carry low ns nc ncarry ; 0 ; 80
module tb_csa_step;
 integer testes=0, erros=0, i;
 reg [31:0] a=0,b=0,s=0,c=0; reg carry=0; reg [7:0] digit=0; wire [31:0] ns,nc; wire ncarry; wire [7:0] low;
 integer passo=0; reg [63:0] acumulado; reg [31:0] soma;
 csa_step dut(.a(a),.s(s),.c(c),.carry(carry),.digit(digit),.ns(ns),.nc(nc),.ncarry(ncarry),.low(low));
 // Encadeia quatro passos, como faz muldiv, e confere cada um com aritmetica comum.
 task produto(input [31:0] x, input [31:0] y);
  begin
   a=x; b=y; s=0; c=0; carry=0; acumulado=0;
   for(passo=0;passo<4;passo=passo+1) begin
    digit=b[8*passo +: 8]; #10;
    acumulado=acumulado+a*{56'b0,digit}; soma=ns+nc+ncarry;
    conferir(low===acumulado[7:0]); conferir(soma===acumulado[39:8]);
    acumulado=acumulado>>8; s=ns; c=nc; carry=ncarry;
   end
  end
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
  $dumpfile("tb_csa_step.vcd"); $dumpvars(0, tb_csa_step);
  produto(32'h01020304,32'h11223344); produto(32'hffffffff,32'hffffffff);
  produto(32'h0,32'hffffffff); produto(32'h80000001,32'h80000001);
  for(i=0;i<3000;i=i+1) produto($random,$random);
  if(erros==0) $display("PASS csa_step: %0d verificacoes", testes);
  else $display("FAIL csa_step: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
