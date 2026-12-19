`timescale 1ns/1ps
// Testbench individual de barrel_shifter.
// SLL, SRL e SRA em todos os 32 deslocamentos.
// ONDA: right sig offset data shifted esperado ; 0 ; 70
module tb_barrel_shifter;
 integer testes=0, erros=0, i;
 reg right,sig; reg [4:0] offset; reg [31:0] data,esperado; wire [31:0] shifted;
 barrel_shifter dut(.data(data),.right(right),.sig(sig),.offset(offset),.shifted(shifted));
 task aplicar(input r, input s, input [4:0] n, input [31:0] d);
  begin
   right=r; sig=s; offset=n; data=d;
   if(!r) esperado=d<<n; else if(s) esperado=$signed(d)>>>n; else esperado=d>>n;
   #10; conferir(shifted===esperado);
  end
 endtask
 integer k; reg [31:0] d;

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
  $dumpfile("tb_barrel_shifter.vcd"); $dumpvars(0, tb_barrel_shifter);
  aplicar(0,0,4,32'h0000000f); aplicar(1,0,4,32'hf0000000); aplicar(1,1,4,32'hf0000000);
  aplicar(1,1,4,32'h70000000); aplicar(0,0,31,32'h1); aplicar(1,1,31,32'h80000000); aplicar(1,0,0,32'hdeadbeef);
  for(i=0;i<32;i=i+1) for(k=0;k<40;k=k+1) begin
   d=$random; aplicar(0,0,i[4:0],d); aplicar(1,0,i[4:0],d); aplicar(1,1,i[4:0],d);
  end
  if(erros==0) $display("PASS barrel_shifter: %0d verificacoes", testes);
  else $display("FAIL barrel_shifter: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
