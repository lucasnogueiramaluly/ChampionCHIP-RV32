`timescale 1ns/1ps
// Testbench individual de register_file.
// Escrita sincrona, duas leituras assincronas, x0 fixo em zero e write_enable.
// ONDA: clk write_enable rd write_data rs1 rs1_data rs2 rs2_data ; 0 ; 100
module tb_register_file;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg write_enable=0; reg [4:0] rs1=0,rs2=0,rd=0; reg [31:0] write_data=0; wire [31:0] rs1_data,rs2_data;
 reg [31:0] modelo[0:31];
 register_file dut(.clk(clk),.write_enable(write_enable),.rs1(rs1),.rs2(rs2),.rd(rd),
  .write_data(write_data),.rs1_data(rs1_data),.rs2_data(rs2_data));
 task escrever(input we, input [4:0] d, input [31:0] v);
  begin
   @(negedge clk); write_enable=we; rd=d; write_data=v;
   @(posedge clk); #1; if(we && d!=0) modelo[d]=v;
  end
 endtask
 task ler(input [4:0] a, input [4:0] b);
  begin rs1=a; rs2=b; #1; conferir(rs1_data===modelo[a]); conferir(rs2_data===modelo[b]); end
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
  $dumpfile("tb_register_file.vcd"); $dumpvars(0, tb_register_file);
  modelo[0]=0;
  escrever(1,1,32'h11111111); ler(1,0);
  escrever(1,2,32'hdeadbeef); ler(1,2);
  escrever(1,0,32'hffffffff); ler(0,2);  // escrita em x0 e ignorada
  escrever(0,1,32'h99999999); ler(1,2);  // sem write_enable nada muda
  escrever(1,1,32'h22222222); ler(1,1);
  for(i=1;i<32;i=i+1) escrever(1,i[4:0],$random);
  for(i=0;i<32;i=i+1) ler(i[4:0],5'd31-i[4:0]);
  for(i=0;i<2000;i=i+1) begin escrever($random,$random,$random); ler($random,$random); end
  if(erros==0) $display("PASS register_file: %0d verificacoes", testes);
  else $display("FAIL register_file: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
