`timescale 1ns/1ps
// Testbench individual de xicrc.
// CRC-16 (0x1021) bit a bit como referencia, mais o valor publicado para a mensagem 123456789.
// ONDA: size operand_a operand_b result esperado ; 0 ; 70
module tb_xicrc;
 integer testes=0, erros=0, i;
 reg [31:0] operand_a,operand_b,esperado; reg [1:0] size; wire [31:0] result;
 xicrc dut(.operand_a(operand_a),.operand_b(operand_b),.size(size),.result(result));
 function [15:0] referencia(input [31:0] d, input [15:0] semente, input integer n);
  integer k; reg fb;
  begin
   referencia=semente;
   for(k=n-1;k>=0;k=k-1) begin fb=referencia[15]^d[k]; referencia={referencia[14:0],1'b0}; if(fb) referencia=referencia^16'h1021; end
  end
 endfunction
 task aplicar(input [1:0] t, input [31:0] d, input [31:0] semente);
  begin
   size=t; operand_a=d; operand_b=semente; esperado={16'b0,referencia(d,semente[15:0],8<<t)};
   #10; conferir(result===esperado);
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
  $dumpfile("tb_xicrc.vcd"); $dumpvars(0, tb_xicrc);
  // "1234", "5678", "9" encadeados: semente 0 resulta em 0x31C3; semente 0xFFFF resulta em 0x29B1
  aplicar(2,32'h31323334,0); aplicar(2,32'h35363738,result); aplicar(0,32'h39,result); conferir(result===32'h31c3);
  aplicar(2,32'h31323334,32'hffff); aplicar(2,32'h35363738,result); aplicar(0,32'h39,result); conferir(result===32'h29b1);
  aplicar(1,32'hffff1234,0);
  for(i=0;i<2000;i=i+1) begin aplicar(0,$random,$random); aplicar(1,$random,$random); aplicar(2,$random,$random); end
  if(erros==0) $display("PASS xicrc: %0d verificacoes", testes);
  else $display("FAIL xicrc: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
