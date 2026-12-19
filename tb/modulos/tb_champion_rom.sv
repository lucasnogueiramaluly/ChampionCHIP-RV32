`timescale 1ns/1ps
// Testbench individual de champion_rom.
// Leitura sincrona; com en = 0 a saida se mantem.
// ONDA: clk en word_address data ; 0 ; 80
module tb_champion_rom;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg en=0; reg [29:0] word_address=0; wire [31:0] data; reg [31:0] modelo[0:511]; reg [31:0] ultimo;
 champion_rom dut(.clk(clk),.en(en),.word_address(word_address),.data(data));
 task ler(input e, input [8:0] a);
  begin
   @(negedge clk); en=e; word_address=a; @(posedge clk); #1;
   if(e) ultimo=modelo[a];
   conferir(data===ultimo);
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
  $dumpfile("tb_champion_rom.vcd"); $dumpvars(0, tb_champion_rom);
  for(i=0;i<512;i=i+1) begin modelo[i]=$random; dut.memory[i]=modelo[i]; end
  ler(1,0); ler(1,1); ler(1,2); ler(0,3); ler(1,3); ler(1,511);
  for(i=0;i<512;i=i+1) ler(1,i[8:0]);
  for(i=0;i<1000;i=i+1) ler($random,$random);
  if(erros==0) $display("PASS champion_rom: %0d verificacoes", testes);
  else $display("FAIL champion_rom: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
