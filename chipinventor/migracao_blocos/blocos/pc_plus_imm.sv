module pc_plus_imm(
    input logic [31:0] current_pc,
    input logic [31:0] imm,
    output logic [31:0] next_pc
);

logic [31:0] aux_next_pc;
adder_subtractor #(.WIDTH(32)) u_pc_imm_adder (
    .sub(1'b0),
    .A(current_pc),
    .B(imm),
    .result(aux_next_pc),
    .cout()
);

assign next_pc = aux_next_pc;

endmodule
