`timescale 1ns/1ps
// Testbench individual de champion_ram.
// Escrita por bytes e leitura sincrona, comparadas com um modelo.
// ONDA: clk en we word_address byte_mask write_data read_data ; 0 ; 90
module tb_champion_ram;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg en=0,we=0; reg [29:0] word_address=0; reg [31:0] write_data=0; reg [3:0] byte_mask=0; wire [31:0] read_data;
 reg [31:0] modelo[0:2047]; reg [31:0] ultimo; reg lido=0; integer n;
 champion_ram dut(.clk(clk),.en(en),.we(we),.word_address(word_address),.write_data(write_data),.byte_mask(byte_mask),.read_data(read_data));
 task acesso(input e, input w, input [10:0] a, input [3:0] m, input [31:0] d);
  begin
   @(negedge clk); en=e; we=w; word_address=a; byte_mask=m; write_data=d; @(posedge clk); #1;
   if(e && w) begin for(n=0;n<4;n=n+1) if(m[n]) modelo[a][8*n +: 8]=d[8*n +: 8]; end
   else if(e) begin ultimo=modelo[a]; lido=1; end
   if(lido) conferir(read_data===ultimo);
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
  $dumpfile("tb_champion_ram.vcd"); $dumpvars(0, tb_champion_ram);
  acesso(1,1,5,4'hf,32'h11223344); acesso(1,0,5,0,0);
  acesso(1,1,5,4'b0100,32'haabbccdd); acesso(1,0,5,0,0);   // troca so o byte 2
  acesso(0,1,5,4'hf,32'hffffffff); acesso(1,0,5,0,0);      // en = 0 nao escreve
  for(i=0;i<2048;i=i+1) acesso(1,1,i[10:0],4'hf,$random);
  for(i=0;i<2048;i=i+1) acesso(1,0,i[10:0],0,0);
  for(i=0;i<4000;i=i+1) acesso($random,$random,{5'b0,6'h3f & $random},$random,$random);
  if(erros==0) $display("PASS champion_ram: %0d verificacoes", testes);
  else $display("FAIL champion_ram: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
