`timescale 1ns/1ps
// Testbench individual de alu.
// Compara as dez operacoes e as saidas equal/greater com os operadores da linguagem.
// ONDA: ALUOP A B result esperado equal greater ; 0 ; 130
module tb_alu;
 integer testes=0, erros=0, i;
 reg [3:0] ALUOP; reg [31:0] A,B,esperado; wire [31:0] result; wire equal,greater;
 alu dut(.ALUOP(ALUOP),.A(A),.B(B),.result(result),.equal(equal),.greater(greater));
 task aplicar(input [3:0] op, input [31:0] x, input [31:0] y);
  begin
   ALUOP=op; A=x; B=y;
   case(op)
    4'h0: esperado=x+y;                       4'h8: esperado=x-y;
    4'h1: esperado=x<<y[4:0];                 4'h5: esperado=x>>y[4:0];
    4'hd: esperado=$signed(x)>>>y[4:0];       4'h4: esperado=x^y;
    4'h2: esperado=($signed(x)<$signed(y));   4'h3: esperado=(x<y);
    4'h6: esperado=x|y;                       default: esperado=x&y;
   endcase
   #10; conferir(result===esperado); conferir(equal===(x==y));
   if(op==2 || op==4) conferir(greater===($signed(x)>$signed(y))); // SLT, BLT, BGE
   if(op==3 || op==6) conferir(greater===(x>y));                   // SLTU, BLTU, BGEU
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
  $dumpfile("tb_alu.vcd"); $dumpvars(0, tb_alu);
  aplicar(4'h0,32'h7fffffff,32'h1);        // ADD com troca de sinal
  aplicar(4'h8,32'h0,32'h1);               // SUB
  aplicar(4'h1,32'h1,32'd31);              // SLL
  aplicar(4'h5,32'h80000000,32'd31);       // SRL
  aplicar(4'hd,32'h80000000,32'd31);       // SRA
  aplicar(4'h2,32'hffffffff,32'h1);        // SLT: -1 < 1
  aplicar(4'h3,32'hffffffff,32'h1);        // SLTU
  aplicar(4'h4,32'hff00ff00,32'h0ff00ff0); // XOR
  aplicar(4'h6,32'hff00ff00,32'h0ff00ff0); // OR
  aplicar(4'h7,32'hff00ff00,32'h0ff00ff0); // AND
  aplicar(4'h4,32'h80000000,32'h7fffffff); // comparacao com sinal (BLT)
  aplicar(4'h6,32'h80000000,32'h7fffffff); // comparacao sem sinal (BLTU)
  aplicar(4'h0,32'h5,32'h5);               // igualdade
  for(i=0;i<2000;i=i+1) begin
   x=$random; y=(i%8==0)?x:$random;
   aplicar(0,x,y); aplicar(8,x,y); aplicar(1,x,y); aplicar(5,x,y); aplicar(13,x,y);
   aplicar(2,x,y); aplicar(3,x,y); aplicar(4,x,y); aplicar(6,x,y); aplicar(7,x,y);
  end
  if(erros==0) $display("PASS alu: %0d verificacoes", testes);
  else $display("FAIL alu: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
