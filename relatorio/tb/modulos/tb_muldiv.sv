`timescale 1ns/1ps
// Testbench individual de muldiv.
// Multiplicacao sem sinal de 32x32 em quatro passos; a divisao, fora do perfil da competicao, tambem e exercitada.
// ONDA: clk start operand_a operand_b busy done product ; 10 ; 140
module tb_muldiv;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg rst=1,start=0,divide=0,signed_mode=0,remainder_mode=0; reg [31:0] operand_a=0,operand_b=0;
 wire busy,done; wire [63:0] product; integer ciclos;
 muldiv dut(.clk(clk),.rst(rst),.start(start),.divide(divide),.signed_mode(signed_mode),.remainder_mode(remainder_mode),
  .operand_a(operand_a),.operand_b(operand_b),.busy(busy),.done(done),.product(product));
 task operar(input [2:0] modo, input [31:0] x, input [31:0] y, input [63:0] e);
  begin
   @(negedge clk); {divide,signed_mode,remainder_mode}=modo; operand_a=x; operand_b=y; start=1;
   @(negedge clk); start=0; ciclos=0;
   while(!done && ciclos<200) begin conferir(busy===1'b1); @(negedge clk); ciclos=ciclos+1; end
   conferir(done===1'b1); conferir(product===e);
   if(!modo[2]) conferir(ciclos==4);
  end
 endtask
 task mul(input [31:0] x, input [31:0] y); operar(3'b000,x,y,{32'b0,x}*{32'b0,y}); endtask
 reg signed [31:0] xs,ys,quoc,resto;
 task div(input [31:0] x, input [31:0] y);
  begin
   xs=x; ys=y; if(y!=0) begin quoc=xs/ys; resto=xs%ys; end else begin quoc=-1; resto=xs; end
   operar(3'b100,x,y,{32'b0, y==0 ? 32'hffffffff : x/y});
   operar(3'b101,x,y,{32'b0, y==0 ? x : x%y});
   if(!(x==32'h80000000 && y==32'hffffffff)) begin
    operar(3'b110,x,y,{32'b0,quoc});
    operar(3'b111,x,y,{32'b0,resto});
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
  $dumpfile("tb_muldiv.vcd"); $dumpvars(0, tb_muldiv);
  repeat(2) @(negedge clk); rst=0;
  mul(32'd6,32'd7); mul(32'hffffffff,32'hffffffff); mul(32'h0,32'h12345678); mul(32'h80000000,32'h2);
  for(i=0;i<1000;i=i+1) mul($random,$random);
  div(32'd100,32'd7); div(-32'd100,32'd7); div(32'd5,32'd0);
  for(i=0;i<40;i=i+1) div($random,$random>>(i%28));
  if(erros==0) $display("PASS muldiv: %0d verificacoes", testes);
  else $display("FAIL muldiv: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
