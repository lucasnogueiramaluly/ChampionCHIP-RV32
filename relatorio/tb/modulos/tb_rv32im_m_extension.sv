`timescale 1ns/1ps
// Testbench individual de rv32im_m_extension.
// MUL, MULH, MULHSU e MULHU; a ULA externa das correcoes de sinal e modelada por uma subtracao.
// ONDA: clk start funct3 operand_a operand_b busy alu_override done result ; 10 ; 190
module tb_rv32im_m_extension;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg rst=1,start=0; reg [2:0] funct3=0; reg [31:0] operand_a=0,operand_b=0;
 wire busy,done,alu_override; wire [31:0] result,correction_a,correction_b;
 wire [31:0] alu_result = alu_override ? correction_a-correction_b : 32'hx;
 integer ciclos; reg [63:0] p;
 rv32im_m_extension dut(.clk(clk),.rst(rst),.start(start),.funct3(funct3),.operand_a(operand_a),.operand_b(operand_b),
  .alu_result(alu_result),.busy(busy),.done(done),.result(result),.alu_override(alu_override),
  .correction_a(correction_a),.correction_b(correction_b));
 task operar(input [2:0] f, input [31:0] x, input [31:0] y);
  begin
   case(f) // extensao de sinal conforme o manual da extensao M
    1: p={{32{x[31]}},x}*{{32{y[31]}},y};
    2: p={{32{x[31]}},x}*{32'b0,y};
    default: p={32'b0,x}*{32'b0,y};
   endcase
   @(negedge clk); funct3=f; operand_a=x; operand_b=y; start=1;
   @(negedge clk); start=0; ciclos=0;
   while(!done && ciclos<50) begin @(negedge clk); ciclos=ciclos+1; end
   conferir(done===1'b1); conferir(result===(f==0 ? p[31:0] : p[63:32]));
   conferir(ciclos==((f==1||f==2) ? 7 : 4));
   @(negedge clk); conferir(busy===1'b0);
  end
 endtask
 reg [31:0] x,y;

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
  $dumpfile("tb_rv32im_m_extension.vcd"); $dumpvars(0, tb_rv32im_m_extension);
  repeat(2) @(negedge clk); rst=0;
  operar(0,32'd6,-32'd7); operar(1,-32'd3,32'd5);
  operar(2,32'hffffffff,32'hffffffff); operar(3,32'hffffffff,32'hffffffff);
  operar(1,32'h80000000,32'h80000000); operar(2,32'h80000000,32'h80000000);
  for(i=0;i<1000;i=i+1) begin x=$random; y=$random; operar(0,x,y); operar(1,x,y); operar(2,x,y); operar(3,x,y); end
  if(erros==0) $display("PASS rv32im_m_extension: %0d verificacoes", testes);
  else $display("FAIL rv32im_m_extension: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
