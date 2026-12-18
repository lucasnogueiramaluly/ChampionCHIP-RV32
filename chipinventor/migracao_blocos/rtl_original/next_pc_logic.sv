module next_pc_logic(
    input logic branch_taken,
    input logic jump,
    input logic jalr,

    input logic [31:0] pc_plus_4,
    input logic [31:0] pc_plus_imm,

    input logic [31:0] alu_result,

    output logic [31:0] next_pc
);
    logic [31:0] jalr_target;
    assign jalr_target = {alu_result[31:1], 1'b0};

    always_comb begin
        next_pc = pc_plus_4;
        if(branch_taken)begin
            next_pc = pc_plus_imm;
        end
        if(jump && !jalr) begin
            next_pc = pc_plus_imm;
        end
        if(jalr)begin
            next_pc = jalr_target;
        end
    end

endmodule
