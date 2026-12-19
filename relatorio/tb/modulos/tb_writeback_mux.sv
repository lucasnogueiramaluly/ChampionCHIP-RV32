`timescale 1ns/1ps
// Testbench individual de writeback_mux.
// Selecao do valor escrito em rd: memoria, ULA, PC+imediato, PC+4 ou imediato.
// ONDA: wb_select rd_input_data esperado load_data alu_result pc_plus_imm pc_plus_4 immediate ; 0 ; 50
module tb_writeback_mux;
 integer testes=0, erros=0, i;
 reg [2:0] wb_select; reg [31:0] alu_result,immediate,pc_plus_4,pc_plus_imm,load_data,esperado; wire [31:0] rd_input_data;
 writeback_mux dut(.wb_select(wb_select),.alu_result(alu_result),.immediate(immediate),.pc_plus_4(pc_plus_4),
  .pc_plus_imm(pc_plus_imm),.load_data(load_data),.rd_input_data(rd_input_data));
 task testar;
  begin
   wb_select=0; esperado=load_data;   #10; conferir(rd_input_data===esperado);
   wb_select=2; esperado=alu_result;  #10; conferir(rd_input_data===esperado);
   wb_select=3; esperado=pc_plus_imm; #10; conferir(rd_input_data===esperado);
   wb_select=5; esperado=pc_plus_4;   #10; conferir(rd_input_data===esperado);
   wb_select=7; esperado=immediate;   #10; conferir(rd_input_data===esperado);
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
  $dumpfile("tb_writeback_mux.vcd"); $dumpvars(0, tb_writeback_mux);
  load_data=32'h11111111; alu_result=32'h22222222; pc_plus_imm=32'h33333333; pc_plus_4=32'h44444444; immediate=32'h55555555;
  testar;
  for(i=0;i<500;i=i+1) begin
   load_data=$random; alu_result=$random; pc_plus_imm=$random; pc_plus_4=$random; immediate=$random; testar;
  end
  if(erros==0) $display("PASS writeback_mux: %0d verificacoes", testes);
  else $display("FAIL writeback_mux: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
