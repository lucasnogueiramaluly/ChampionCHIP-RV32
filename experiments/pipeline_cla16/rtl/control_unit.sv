module control_unit(
    input logic [6:0] opcode,
    input logic [2:0] funct3,
    input logic [6:0] funct7,

    output logic branch,
    output logic mem_read,
    output logic [2:0] wb_select,
    output logic [3:0] alu_op,
    output logic mem_write,
    output logic alu_src,
    output logic reg_write,
    output logic jump,
    output logic jalr,
    output logic [2:0] load_type,
    output logic [1:0] store_type,
    output logic trap
);

logic is_op, is_op_im, is_load, is_store, is_branch;
logic is_jal, is_jalr, is_lui, is_auipc, is_fence, is_system;

assign is_op = (opcode == 7'b0110011);
assign is_op_im = (opcode == 7'b0010011);
assign is_load = (opcode == 7'b0000011);
assign is_store = (opcode == 7'b0100011);
assign is_branch = (opcode == 7'b1100011);
assign is_jal = (opcode == 7'b1101111);
assign is_jalr = (opcode == 7'b1100111);
assign is_lui = (opcode == 7'b0110111);
assign is_auipc = (opcode == 7'b0010111);
assign is_fence = (opcode == 7'b0001111);
assign is_system = (opcode == 7'b1110011);

assign trap = is_system;
assign mem_read = is_load;
assign mem_write = is_store;
assign branch = is_branch;

//wb_select
// 010 = ALU, 000 = MEM, 101 = PC + 4, 111 = IMM, 011 = PC + IMM;
assign wb_select[2] = (opcode[4] & ~opcode[2]) ? opcode[6] : opcode[5];
assign wb_select[1:0] = {opcode[4], opcode[2]};

//alu_src
// 1 = REG, 0 = IMM
assign alu_src = (((opcode[6] & opcode[5]) | (opcode[5] & opcode[4])) & ~opcode[2]);

//alu_op:
always_comb begin
    if(is_op_im || is_op) begin
        alu_op[2:0] = funct3[2:0];
        if(is_op_im && (funct3 != 3'b001 && funct3 != 3'b101))begin
            alu_op[3] = 1'b0;
        end
        else begin
            alu_op[3] = funct7[5];
        end
    end
    else if (is_branch) begin
        alu_op[3] = 1'b0;
        alu_op[2:0] = funct3[2:0];
    end
    else begin
    alu_op = 4'b0000;
    end
end

//load_type
assign load_type[2:0] = funct3[2:0];

//store_type
assign store_type[1:0] = funct3[1:0];

//jump
assign jump = (is_jal || is_jalr);

//jarl
assign jalr = is_jalr;

//reg_write
assign reg_write =
    is_op     ||
    is_op_im  ||
    is_load   ||
    is_jal    ||
    is_jalr   ||
    is_lui    ||
    is_auipc;

endmodule
