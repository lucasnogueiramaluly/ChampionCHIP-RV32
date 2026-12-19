`timescale 1ns/1ps
// Testbench individual de agtb.
// Celula de um bit do comparador; as 16 combinacoes de entrada.
// ONDA: AGTBI AEQBI A B AGTBO AEQBO ; 0 ; 160
module tb_agtb;
 integer testes=0, erros=0, i;
 reg AGTBI,AEQBI,A,B; wire AGTBO,AEQBO;
 agtb dut(.AGTBI(AGTBI),.AEQBI(AEQBI),.A(A),.B(B),.AGTBO(AGTBO),.AEQBO(AEQBO));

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
  $dumpfile("tb_agtb.vcd"); $dumpvars(0, tb_agtb);
  for(i=0;i<16;i=i+1) begin
   {AGTBI,AEQBI,A,B}=i[3:0]; #10;
   conferir(AGTBO===(AGTBI || (AEQBI && A>B))); // ja era maior, ou empatava e A vence neste bit
   conferir(AEQBO===(AEQBI && A==B));
  end
  if(erros==0) $display("PASS agtb: %0d verificacoes", testes);
  else $display("FAIL agtb: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
