`timescale 1ns/1ps
// Executa o firmware oficial no sistema (núcleo + memórias comportamentais).
// Aprovação: instrução em 0x004003ec APOSENTADA com x4 = 0.
module tb_firmware;
 reg clk=0, rst=1;
 always #5 clk=~clk;
 wire trap;
 championchip_system #(.IMEM_HEX("firmware.hex"), .CRC_SWAP_OPERANDS(1)) dut(
   .clk_i(clk), .rst_i(rst), .trap_o(trap));

 // Sinais de observação, reunidos aqui para facilitar a leitura do waveform.
 wire        retire     = dut.u_core.retire;
 wire [31:0] retire_pc  = dut.u_core.retire_pc;
 wire [31:0] retire_ins = dut.u_core.retire_instruction;
 wire [31:0] x4         = dut.u_core.u_rf.registers[4];
 localparam [31:0] PC_OK=32'h004003ec, PC_ERRO=32'h004003f4;
 integer ciclos=0, retiradas=0;

 initial begin
   $dumpfile("firmware.vcd"); $dumpvars(0, tb_firmware);
   repeat(4) @(negedge clk);
   rst=0;
 end
 task encerrar(input [8*8-1:0] estado);
   begin
     $display("RESULTADO %0s pc=%h x4=%h ciclos=%0d instrucoes=%0d", estado, retire_pc, x4, ciclos, retiradas);
     #20 $finish;
   end
 endtask
 reg fim=0;
 always @(posedge clk) if(!rst && !fim) begin
   ciclos<=ciclos+1;
   if(retire) begin
     retiradas<=retiradas+1;
     $display("ciclo=%0d pc=%h instr=%h", ciclos, retire_pc, retire_ins);
   end
   if(trap)                                   begin fim<=1; encerrar("TRAP"); end
   else if(retire && retire_pc==PC_OK)        begin fim<=1; if(x4===32'b0) encerrar("PASS"); else encerrar("FAIL"); end
   else if(retire && retire_pc==PC_ERRO)      begin fim<=1; encerrar("FAIL"); end
   else if(ciclos>20000)                      begin fim<=1; encerrar("TIMEOUT"); end
 end
endmodule
