module pc_plus_4(
    input logic [31:0] current_pc,
    output logic [31:0] next_pc
);

logic [31:0] aux_next_pc;
adder_subtractor #(.WIDTH(32)) u_pc4_adder (
    .sub(1'b0),
    .A(current_pc),
    .B(32'h0000_0004),
    .result(aux_next_pc),
    .cout()
);

assign next_pc = aux_next_pc;

endmodule
