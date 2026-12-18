`timescale 1ns/1ps
module tb_piloto;
  reg alu_src;
  reg [31:0] register_data, immediate;
  wire [31:0] alu_b_input;
  alu_src_mux dut(.alu_src(alu_src), .register_data(register_data),
    .immediate(immediate), .alu_b_input(alu_b_input));
  initial begin
    $dumpfile("piloto.vcd"); $dumpvars(0,tb_piloto);
    register_data=32'h01234567; immediate=32'hfedcba98;
    alu_src=0; #10; if (alu_b_input !== register_data) $fatal(1,"seleção RF");
    alu_src=1; #10; if (alu_b_input !== immediate) $fatal(1,"seleção imediato");
    register_data=32'h80000000; immediate=32'hffffffff;
    alu_src=0; #10; if (alu_b_input !== register_data) $fatal(1,"caso limite RF");
    alu_src=1; #10; if (alu_b_input !== immediate) $fatal(1,"caso limite imm");
    $display("PASS piloto: seleção de operando da ALU");
    $finish;
  end
endmodule
