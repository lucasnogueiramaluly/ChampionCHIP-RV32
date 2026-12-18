module alu_src_mux(
    input logic alu_src,

    input logic [31:0] register_data,
    input logic [31:0] immediate,

    output logic [31:0] alu_b_input
);

assign alu_b_input = (alu_src) ?  register_data : immediate ;

endmodule
