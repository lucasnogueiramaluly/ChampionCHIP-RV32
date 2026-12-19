`timescale 1ns/1ps
// Testbench individual de branch_control.
// Todas as combinacoes de funct3 e do resultado da comparacao.
// ONDA: branch funct3 equal greater branch_taken ; 0 ; 180
module tb_branch_control;
 integer testes=0, erros=0, i;
 reg branch,greater,equal,esperado; reg [2:0] funct3; wire branch_taken; integer rel;
 branch_control dut(.branch(branch),.funct3(funct3),.greater(greater),.equal(equal),.branch_taken(branch_taken));
 task aplicar(input b, input [2:0] f, input integer r); // r: 0 = menor, 1 = igual, 2 = maior
  begin
   branch=b; funct3=f; equal=(r==1); greater=(r==2);
   case(f)
    0: esperado=(r==1); 1: esperado=(r!=1);
    4,6: esperado=(r==0); 5,7: esperado=(r!=0);
    default: esperado=0;
   endcase
   esperado=esperado & b; #10; conferir(branch_taken===esperado);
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
  $dumpfile("tb_branch_control.vcd"); $dumpvars(0, tb_branch_control);
  for(i=0;i<8;i=i+1) if(i!=2 && i!=3) for(rel=0;rel<3;rel=rel+1) aplicar(1,i[2:0],rel);
  for(i=0;i<8;i=i+1) for(rel=0;rel<3;rel=rel+1) aplicar(0,i[2:0],rel);
  for(rel=0;rel<3;rel=rel+1) begin aplicar(1,2,rel); aplicar(1,3,rel); end // funct3 sem uso
  if(erros==0) $display("PASS branch_control: %0d verificacoes", testes);
  else $display("FAIL branch_control: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
