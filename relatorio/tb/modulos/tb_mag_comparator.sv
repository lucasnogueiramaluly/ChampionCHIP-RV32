`timescale 1ns/1ps
// Testbench individual de mag_comparator.
// Maior e igual, com e sem sinal, incluindo valores vizinhos e extremos.
// ONDA: sig A B AGTBO AEQBO ; 0 ; 70
module tb_mag_comparator;
 integer testes=0, erros=0, i;
 reg sig; reg [31:0] A,B; wire AGTBO,AEQBO;
 mag_comparator dut(.sig(sig),.A(A),.B(B),.AGTBO(AGTBO),.AEQBO(AEQBO));
 task aplicar(input s, input [31:0] x, input [31:0] y);
  begin
   sig=s; A=x; B=y; #10; conferir(AEQBO===(x==y));
   if(s) conferir(AGTBO===($signed(x)>$signed(y))); else conferir(AGTBO===(x>y));
  end
 endtask
 reg [31:0] x;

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
  $dumpfile("tb_mag_comparator.vcd"); $dumpvars(0, tb_mag_comparator);
  aplicar(0,5,3); aplicar(0,3,5); aplicar(0,7,7);
  aplicar(0,32'hffffffff,1); aplicar(1,32'hffffffff,1);
  aplicar(1,32'h7fffffff,32'h80000000); aplicar(1,32'h80000000,32'h80000000);
  for(i=0;i<2000;i=i+1) begin
   x=$random; aplicar(0,x,$random); aplicar(1,x,$random); aplicar(i[0],x,x);
   aplicar(i[0],x,x+1); aplicar(i[0],x,x^(32'h1<<(i%32)));
  end
  if(erros==0) $display("PASS mag_comparator: %0d verificacoes", testes);
  else $display("FAIL mag_comparator: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
