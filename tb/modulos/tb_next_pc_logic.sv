`timescale 1ns/1ps
// Testbench individual de next_pc_logic.
// Escolha entre PC+4, PC+imediato e alvo de JALR com bit 0 zerado.
// ONDA: branch_taken jump jalr pc_plus_4 pc_plus_imm alu_result next_pc ; 0 ; 50
module tb_next_pc_logic;
 integer testes=0, erros=0, i;
 reg branch_taken,jump,jalr; reg [31:0] pc_plus_4,pc_plus_imm,alu_result,esperado; wire [31:0] next_pc;
 next_pc_logic dut(.branch_taken(branch_taken),.jump(jump),.jalr(jalr),.pc_plus_4(pc_plus_4),
  .pc_plus_imm(pc_plus_imm),.alu_result(alu_result),.next_pc(next_pc));
 task aplicar(input [2:0] sel); // {branch_taken,jump,jalr}
  begin
   {branch_taken,jump,jalr}=sel;
   case(sel) 3'b000: esperado=pc_plus_4; 3'b011: esperado=alu_result & ~32'h1; default: esperado=pc_plus_imm; endcase
   #10; conferir(next_pc===esperado);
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
  $dumpfile("tb_next_pc_logic.vcd"); $dumpvars(0, tb_next_pc_logic);
  pc_plus_4=32'h00400004; pc_plus_imm=32'h00400100; alu_result=32'h00400203;
  aplicar(3'b000); aplicar(3'b100); aplicar(3'b010); aplicar(3'b011); aplicar(3'b000);
  for(i=0;i<1000;i=i+1) begin
   pc_plus_4=$random; pc_plus_imm=$random; alu_result=$random;
   aplicar(3'b000); aplicar(3'b100); aplicar(3'b010); aplicar(3'b011);
  end
  if(erros==0) $display("PASS next_pc_logic: %0d verificacoes", testes);
  else $display("FAIL next_pc_logic: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
