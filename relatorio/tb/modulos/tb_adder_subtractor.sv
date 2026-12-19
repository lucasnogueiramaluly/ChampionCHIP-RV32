`timescale 1ns/1ps
// Testbench individual de adder_subtractor.
// Soma e subtracao de 32 bits com vai-um; inclui a propagacao entre os blocos de 16 bits.
// ONDA: sub A B result cout esperado ; 0 ; 70
module tb_adder_subtractor;
 integer testes=0, erros=0, i;
 reg sub; reg [31:0] A,B; wire [31:0] result; wire cout; reg [32:0] esperado;
 adder_subtractor dut(.sub(sub),.A(A),.B(B),.result(result),.cout(cout));
 task aplicar(input s, input [31:0] x, input [31:0] y);
  begin
   sub=s; A=x; B=y;
   esperado = s ? {1'b1,x}-{1'b0,y} : {1'b0,x}+{1'b0,y}; // na subtracao, cout=1 indica ausencia de emprestimo
   #10; conferir({cout,result}===esperado);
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
  $dumpfile("tb_adder_subtractor.vcd"); $dumpvars(0, tb_adder_subtractor);
  aplicar(0,32'd5,32'd7); aplicar(1,32'd5,32'd7); aplicar(1,32'd7,32'd5);
  aplicar(0,32'h0000ffff,32'h1); aplicar(0,32'hffffffff,32'h1);
  aplicar(1,32'h00010000,32'h1); aplicar(1,32'h0,32'h0);
  for(i=0;i<5000;i=i+1) aplicar($random,$random,$random);
  if(erros==0) $display("PASS adder_subtractor: %0d verificacoes", testes);
  else $display("FAIL adder_subtractor: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
