`timescale 1ns/1ps
// Testbench individual de cla_block.
// Somador carry-lookahead de 16 bits: soma, vem-um e vai-um.
// ONDA: A B cin Sum cout ; 0 ; 60
module tb_cla_block;
 integer testes=0, erros=0, i;
 reg [15:0] A,B; reg cin; wire [15:0] Sum; wire cout; reg [16:0] esperado;
 cla_block dut(.A(A),.B(B),.cin(cin),.Sum(Sum),.cout(cout));
 task aplicar(input [15:0] x, input [15:0] y, input c);
  begin A=x; B=y; cin=c; esperado={1'b0,x}+{1'b0,y}+{16'b0,c}; #10; conferir({cout,Sum}===esperado); end
 endtask
 integer k;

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
  $dumpfile("tb_cla_block.vcd"); $dumpvars(0, tb_cla_block);
  aplicar(16'h1234,16'h4321,0); aplicar(16'hffff,16'h0000,1); aplicar(16'hffff,16'hffff,1);
  aplicar(16'h00ff,16'h0001,0); aplicar(16'h8000,16'h8000,0); aplicar(16'h0000,16'h0000,1);
  for(i=0;i<16;i=i+1) for(k=0;k<16;k=k+1) begin // vai-um nascendo em i, com propagacao ate k
   aplicar(16'h1<<i,16'hffff>>k,0); aplicar(16'hffff>>i,16'h1<<k,1);
  end
  for(i=0;i<5000;i=i+1) aplicar($random,$random,$random);
  if(erros==0) $display("PASS cla_block: %0d verificacoes", testes);
  else $display("FAIL cla_block: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
