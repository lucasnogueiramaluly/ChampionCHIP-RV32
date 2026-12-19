`timescale 1ns/1ps
// Testbench individual de control_unit.
// Confere os sinais de controle de cada classe de instrucao do RV32I.
// ONDA: opcode funct3 funct7 wb_select alu_op alu_src reg_write mem_read mem_write branch jump trap ; 0 ; 120
module tb_control_unit;
 integer testes=0, erros=0, i;
 reg [6:0] opcode, funct7; reg [2:0] funct3;
 wire branch,mem_read,mem_write,alu_src,reg_write,jump,jalr,trap;
 wire [2:0] wb_select,load_type; wire [3:0] alu_op; wire [1:0] store_type;
 control_unit dut(.opcode(opcode),.funct3(funct3),.funct7(funct7),.branch(branch),.mem_read(mem_read),
  .wb_select(wb_select),.alu_op(alu_op),.mem_write(mem_write),.alu_src(alu_src),.reg_write(reg_write),
  .jump(jump),.jalr(jalr),.load_type(load_type),.store_type(store_type),.trap(trap));

 // flags = {branch,mem_read,mem_write,reg_write,jump,jalr,trap}
 // src: 1 = registrador, 0 = imediato. O bit correspondente em "usa" diz se o campo importa.
 task instr(input [6:0] op, input [2:0] f3, input [6:0] f7, input [6:0] flags,
            input [2:0] usa, input [2:0] wb, input src, input [3:0] aop);
  begin
   opcode=op; funct3=f3; funct7=f7; #10;
   conferir({branch,mem_read,mem_write,reg_write,jump,jalr,trap}===flags);
   if(usa[2]) conferir(wb_select===wb);
   if(usa[1]) conferir(alu_src===src);
   if(usa[0]) conferir(alu_op===aop);
   if(mem_read)  conferir(load_type===f3);
   if(mem_write) conferir(store_type===f3[1:0]);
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
  $dumpfile("tb_control_unit.vcd"); $dumpvars(0, tb_control_unit);
  // um exemplo de cada classe (trecho mostrado no waveform)
  instr(7'h33,0,7'h00,7'b0001000,3'b111,2,1,4'h0); // ADD
  instr(7'h33,0,7'h20,7'b0001000,3'b111,2,1,4'h8); // SUB
  instr(7'h13,0,7'h20,7'b0001000,3'b111,2,0,4'h0); // ADDI: funct7 faz parte do imediato
  instr(7'h13,5,7'h20,7'b0001000,3'b111,2,0,4'hd); // SRAI
  instr(7'h03,2,7'h00,7'b0101000,3'b111,0,0,4'h0); // LW
  instr(7'h23,2,7'h00,7'b0010000,3'b011,0,0,4'h0); // SW
  instr(7'h63,4,7'h00,7'b1000000,3'b011,0,1,4'h4); // BLT
  instr(7'h6f,0,7'h00,7'b0001100,3'b100,5,0,4'h0); // JAL
  instr(7'h67,0,7'h00,7'b0001110,3'b111,5,0,4'h0); // JALR
  instr(7'h37,0,7'h00,7'b0001000,3'b100,7,0,4'h0); // LUI
  instr(7'h17,0,7'h00,7'b0001000,3'b100,3,0,4'h0); // AUIPC
  instr(7'h73,0,7'h00,7'b0000001,3'b000,0,0,4'h0); // ECALL/EBREAK
  instr(7'h0f,0,7'h00,7'b0000000,3'b000,0,0,4'h0); // FENCE
  // todos os funct3 de cada classe
  for(i=0;i<8;i=i+1) begin
   instr(7'h33,i[2:0],7'h00,7'b0001000,3'b111,2,1,{1'b0,i[2:0]});
   instr(7'h13,i[2:0],7'h00,7'b0001000,3'b111,2,0,{1'b0,i[2:0]});
   if(i!=1 && i!=5) instr(7'h13,i[2:0],7'h7f,7'b0001000,3'b111,2,0,{1'b0,i[2:0]});
   if(i!=3 && i<6)  instr(7'h03,i[2:0],7'h00,7'b0101000,3'b111,0,0,4'h0);
   if(i<3)          instr(7'h23,i[2:0],7'h00,7'b0010000,3'b011,0,0,4'h0);
   if(i!=2 && i!=3) instr(7'h63,i[2:0],7'h00,7'b1000000,3'b011,0,1,{1'b0,i[2:0]});
  end
  instr(7'h33,5,7'h20,7'b0001000,3'b111,2,1,4'hd); // SRA
  if(erros==0) $display("PASS control_unit: %0d verificacoes", testes);
  else $display("FAIL control_unit: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
