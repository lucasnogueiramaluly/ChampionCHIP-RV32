

//  ---------- INLCUDED BLOCK: alu_src_mux  ---------- 
module alu_src_mux(
    input logic alu_src,

    input logic [31:0] register_data,
    input logic [31:0] immediate,

    output logic [31:0] alu_b_input
);

assign alu_b_input = (alu_src) ?  register_data : immediate ;

endmodule



//  ---------- INLCUDED BLOCK: alu  ---------- 
`timescale 1ns/1ps
module alu (
    input [3:0] ALUOP,
    input [31:0] A,
    input [31:0] B,
    output [31:0] result,
    output equal,
    output greater
 );

wire sig, sub, mag_sig;

assign sub = ALUOP[3];

// ALUOP[3] selects subtraction and arithmetic right shift where applicable
assign sig = ALUOP[3];

// Comparator signedness is derived separately from the low ALUOP bits (SLT/branches)
assign mag_sig = ~((ALUOP[1] & ALUOP[0]) | (ALUOP[2] & ALUOP[1]));

wire aux_eq, aux_gt, less_than;
assign less_than = ~(aux_eq | aux_gt);


wire [31:0] results [6]; // 0 adder,1 shifter, 2 comparator, 3 xor, 4 or, 5 and;

adder_subtractor #(.WIDTH(32)) u0 (
    .sub(sub),
    .A(A),
    .B(B),
    .result(results[0]),
    .cout()
);


barrel_shifter u1 (
    .right(ALUOP[2]), // ALUOP[2] is 1 on the right shift funct3 and 0 on the left shift
    .sig(sig),
    .data(A),
    .offset(B[4:0]),
    .shifted(results[1])
);


mag_comparator #(.WIDTH(32)) u2 (
    .sig(mag_sig),
    .A(A),
    .B(B),
    .AGTBO(aux_gt),
    .AEQBO(aux_eq)
);

assign equal = aux_eq;
assign greater = aux_gt;
assign results[2] = {31'b0, less_than};

assign results[3] = A ^ B;
assign results[4] = A | B;
assign results[5] = A & B;


assign result = ({32{ALUOP[2:0]==3'd0}} & results[0]) | ({32{ALUOP[2:0]==3'd1 || ALUOP[2:0]==3'd5}} & results[1]) | ({32{ALUOP[2:0]==3'd2 || ALUOP[2:0]==3'd3}} & results[2]) | ({32{ALUOP[2:0]==3'd4}} & results[3]) | ({32{ALUOP[2:0]==3'd6}} & results[4]) | ({32{ALUOP[2:0]==3'd7}} & results[5]);  // sel == 3'b111


endmodule



//  ---------- INLCUDED BLOCK: control_unit  ---------- 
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



//  ---------- INLCUDED BLOCK: imm_gen  ---------- 
module imm_gen (
    input  logic [31:0] instruction,
    output logic [31:0] immediate
);

  logic inst_is_u, inst_is_i, inst_is_uj, inst_is_sb, inst_is_s;

  assign inst_is_i = (
        instruction[6:0] == 7'b0000011
    ||  instruction[6:0] == 7'b0001111
    ||  instruction[6:0] == 7'b0010011
    ||  instruction[6:0] == 7'b1100111
    ||  instruction[6:0] == 7'b1110011);

  assign inst_is_s = (instruction[6:0] == 7'b0100011);
  assign inst_is_sb = (instruction[6:0] == 7'b1100011);

  assign inst_is_u = (instruction[6:0] == 7'b0010111 || instruction[6:0] == 7'b0110111);

  assign inst_is_uj = (instruction[6:0] == 7'b1101111);


  always_comb begin
    if (inst_is_i) begin
      immediate = {{20{instruction[31]}}, instruction[31:20]};  // it Extends the immediate signal;
    end else if (inst_is_s) begin
      immediate = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
    end else if (inst_is_sb) begin
      immediate = {
        {19{instruction[31]}},
        instruction[31],
        instruction[7],
        instruction[30:25],
        instruction[11:8],
        1'b0
      };
    end else if (inst_is_u) begin
      immediate = {instruction[31:12], 12'b0};
    end else if (inst_is_uj) begin
      immediate = {
        {11{instruction[31]}},
        instruction[31],
        instruction[19:12],
        instruction[20],
        instruction[30:21],
        1'b0
      };
    end else begin
      immediate = 32'b0;
    end
  end

endmodule



//  ---------- INLCUDED BLOCK: pc_plus_4  ---------- 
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



//  ---------- INLCUDED BLOCK: pc_plus_imm  ---------- 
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



//  ---------- INLCUDED BLOCK: branch_control  ---------- 
module branch_control (
    input logic branch,
    input logic [2:0] funct3,

    input logic greater,
    input logic equal,

    output logic branch_taken
);
  // The greater and equal signals are computed by the ALU,
  // which already handles signed and unsigned comparisons.

  always_comb begin
    branch_taken = 1'b0;
    if (branch) begin
      case (funct3)
        3'b000:  branch_taken = equal;  // BEQ
        3'b001:  branch_taken = !equal;  // BNE
        3'b100:  branch_taken = !(equal || greater);  // BLT
        3'b101:  branch_taken = equal || greater;  // BGE
        3'b110:  branch_taken = !(equal || greater);  // BLTU
        3'b111:  branch_taken = equal || greater;  // BGEU
        default: branch_taken = 1'b0;
      endcase
    end
  end

endmodule



//  ---------- INLCUDED BLOCK: next_pc_logic  ---------- 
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



//  ---------- INLCUDED BLOCK: store_unit  ---------- 
module store_unit(
    input logic [1:0] offset,
    input logic [1:0] store_type,
    input logic [31:0] store_data,

    output logic [3:0] byte_mask,
    output logic [31:0] write_data,
    output logic access_is_invalid
);

logic [7:0] byte_data;
logic [15:0] half_data;
assign byte_data = store_data[7:0];
assign half_data = store_data[15:0];


always_comb begin
    byte_mask = 4'b0000;
    write_data = 'x;
    access_is_invalid = 1;
    case(store_type)
    2'b00: begin // byte
        case(offset)
            2'b00: begin
                write_data = {24'b0, byte_data};
                byte_mask = 4'b0001;
                access_is_invalid = 0;
            end
            2'b01: begin
                write_data = {16'b0, byte_data, 8'b0};
                byte_mask = 4'b0010;
                access_is_invalid = 0;
            end
            2'b10: begin
                write_data = {8'b0, byte_data, 16'b0};
                byte_mask = 4'b0100;
                access_is_invalid = 0;
            end
            2'b11: begin
                write_data = {byte_data, 24'b0};
                byte_mask = 4'b1000;
                access_is_invalid = 0;
            end
            default: begin
            end
        endcase
    end
    2'b01: begin // half
    case(offset)
            2'b00: begin
                write_data = {16'b0, half_data};
                byte_mask = 4'b0011;
                access_is_invalid = 0;
            end
            2'b10: begin
                write_data = {half_data, 16'b0};
                byte_mask = 4'b1100;
                access_is_invalid = 0;
            end
            default: begin
            end
        endcase
    end
    2'b10: begin // word
        if(offset == 2'b00) begin
            write_data = store_data;
            byte_mask = 4'b1111;
            access_is_invalid = 0;
        end
    end
    default: begin
    end
    endcase
end


endmodule



//  ---------- INLCUDED BLOCK: load_unit  ---------- 
module load_unit (
    input logic [1:0] offset,
    input logic [31:0] memory_data,
    input logic [2:0] load_type,
    output logic [31:0] load_data,
    output logic access_is_invalid
);

  logic [ 7:0] byte_data;
  logic [15:0] half_data;

  always_comb begin
    byte_data = 'x;
    half_data = 'x;
    case (offset)
      2'b00: begin
        byte_data = memory_data[7:0];
        half_data = memory_data[15:0];
      end
      2'b01: begin
        byte_data = memory_data[15:8];
      end
      2'b10: begin
        byte_data = memory_data[23:16];
        half_data = memory_data[31:16];
      end
      2'b11: begin
        byte_data = memory_data[31:24];
      end
      default: begin
      end
    endcase
  end

  always_comb begin
    load_data = 'x;
    access_is_invalid = 1'b1;
    case (load_type)
      3'b000: begin
        load_data = {{24{byte_data[7]}}, byte_data};  // Load Byte
        access_is_invalid = 1'b0;
      end
      3'b001: begin
        if (offset != 2'b01 && offset != 2'b11)  begin
          load_data = {{16{half_data[15]}}, half_data};  // Load Half
          access_is_invalid = 1'b0;
        end
      end
      3'b010: begin
        if (offset == 2'b00)begin
            load_data = memory_data;  // Load Word
            access_is_invalid = 1'b0;
        end
      end
      3'b100: begin
        load_data = {24'b0, byte_data};  // Load Byte Unsigned
        access_is_invalid = 1'b0;
      end
      3'b101: begin
        if (offset != 2'b01 && offset != 2'b11) begin
          load_data = {{16'b0}, half_data};  // Load Half Unsigned
          access_is_invalid = 1'b0;
        end
      end
      default: begin
      end
    endcase
  end
endmodule



//  ---------- INLCUDED BLOCK: writeback_mux  ---------- 
module writeback_mux(input [2:0] wb_select, input [31:0] alu_result, immediate, pc_plus_4, pc_plus_imm, load_data, output [31:0] rd_input_data);
assign rd_input_data=({32{wb_select==3'd0}} & load_data) | ({32{wb_select==3'd2}} & alu_result) | ({32{wb_select==3'd3}} & pc_plus_imm) | ({32{wb_select==3'd5}} & pc_plus_4) | ({32{wb_select==3'd7}} & immediate);
endmodule



//  ---------- INLCUDED BLOCK: xicrc  ---------- 
module xicrc #(
 parameter [15:0] POLY=16'h1021,
 parameter LSB_FIRST=0, SWAP_OPERANDS=1, LOW_BYTE_FIRST=0,
 parameter [15:0] XOR_OUT=16'h0000
)(
 input wire [31:0] operand_a,operand_b,
 input wire [1:0] size,
 output reg [31:0] result
);
 wire [15:0] seed=SWAP_OPERANDS?operand_b[15:0]:operand_a[15:0];
 wire [31:0] data=SWAP_OPERANDS?operand_a:operand_b;
 function automatic [15:0] reverse16(input [15:0] x);
 integer j;
 begin for(j=0;j<16;j=j+1)reverse16[j]=x[15-j];end
 endfunction
 localparam [15:0] REF_POLY=reverse16(POLY);
 function automatic [15:0] crc_byte(input [15:0] c,input [7:0] d);
 reg [15:0] r;
 integer i;
 begin
   r=c;
   for(i=0;i<8;i=i+1)begin
     if(LSB_FIRST)r=(r>>1)^((r[0]^d[i])?REF_POLY:16'b0);
     else r=(r<<1)^((r[15]^d[7-i])?POLY:16'b0);
   end
   crc_byte=r;
 end
 endfunction
 wire [15:0] b0=crc_byte(seed,data[7:0]);
 wire [15:0] low16=crc_byte(b0,data[15:8]);
 wire [15:0] low24=crc_byte(low16,data[23:16]);
 wire [15:0] low32=crc_byte(low24,data[31:24]);
 wire [15:0] high16=crc_byte(crc_byte(seed,data[15:8]),data[7:0]);
 wire [15:0] high32=crc_byte(crc_byte(crc_byte(crc_byte(seed,data[31:24]),data[23:16]),data[15:8]),data[7:0]);
 always @* case(size)
   0:result={16'b0,b0^XOR_OUT};
   1:result={16'b0,(LOW_BYTE_FIRST?low16:high16)^XOR_OUT};
   2:result={16'b0,(LOW_BYTE_FIRST?low32:high32)^XOR_OUT};
   default:result=0;
 endcase
endmodule



//  ---------- INLCUDED BLOCK: rv32im_m_extension  ---------- 
module rv32im_m_extension(
 input wire clk,rst,start,
 input wire [2:0] funct3,
 input wire [31:0] operand_a,operand_b,alu_result,
 output wire busy,done,
 output wire [31:0] result,
 output wire alu_override,
 output wire [31:0] correction_a,correction_b
);
 localparam IDLE=0,WAIT_M=1,CORR_A=2,CORR_B=3,FINISH=4;
 reg [2:0] state;
 reg [31:0] high_work;
 wire raw_busy,raw_done;
 wire [63:0] product;
 wire high_signed=funct3==1 || funct3==2;
 wire accept=start && state==IDLE && !raw_busy && !rst;
 muldiv u_muldiv(.clk(clk),.rst(rst),.start(accept),
    .divide(funct3[2]),.signed_mode(!funct3[0]),.remainder_mode(funct3[1]),
    .operand_a(operand_a),.operand_b(operand_b),.busy(raw_busy),.done(raw_done),.product(product));
 assign busy=state!=IDLE || raw_busy;
 assign done=!rst && ((state==WAIT_M && raw_done && !high_signed) || state==FINISH);
 assign result=high_signed?high_work:funct3==3?product[63:32]:product[31:0];
 assign alu_override=state==CORR_A || state==CORR_B;
 assign correction_a=high_work;
 assign correction_b=state==CORR_A?operand_b:operand_a;
 always @(posedge clk) begin
   if(rst)state<=IDLE;
   else case(state)
     IDLE: if(accept)state<=WAIT_M;
     WAIT_M: if(raw_done)begin
       if(high_signed)begin high_work<=product[63:32];state<=CORR_A;end
       else state<=IDLE;
     end
     CORR_A: begin if(operand_a[31])high_work<=alu_result;state<=CORR_B;end
     CORR_B: begin if(funct3==1 && operand_b[31])high_work<=alu_result;state<=FINISH;end
     FINISH: state<=IDLE;
     default: state<=IDLE;
   endcase
 end
endmodule



//  ---------- INLCUDED BLOCK: register_file  ---------- 
module register_file(input logic clk, write_enable,
 input logic [4:0] rs1,rs2,rd, input logic [31:0] write_data,
 output wire [31:0] rs1_data,rs2_data);
logic [31:0] registers[1:31];

always_ff @(posedge clk) if(write_enable && rd!=0) registers[rd]<=write_data;
assign rs1_data=({32{rs1==5'd1}} & registers[1])
  | ({32{rs1==5'd2}} & registers[2])
  | ({32{rs1==5'd3}} & registers[3])
  | ({32{rs1==5'd4}} & registers[4])
  | ({32{rs1==5'd5}} & registers[5])
  | ({32{rs1==5'd6}} & registers[6])
  | ({32{rs1==5'd7}} & registers[7])
  | ({32{rs1==5'd8}} & registers[8])
  | ({32{rs1==5'd9}} & registers[9])
  | ({32{rs1==5'd10}} & registers[10])
  | ({32{rs1==5'd11}} & registers[11])
  | ({32{rs1==5'd12}} & registers[12])
  | ({32{rs1==5'd13}} & registers[13])
  | ({32{rs1==5'd14}} & registers[14])
  | ({32{rs1==5'd15}} & registers[15])
  | ({32{rs1==5'd16}} & registers[16])
  | ({32{rs1==5'd17}} & registers[17])
  | ({32{rs1==5'd18}} & registers[18])
  | ({32{rs1==5'd19}} & registers[19])
  | ({32{rs1==5'd20}} & registers[20])
  | ({32{rs1==5'd21}} & registers[21])
  | ({32{rs1==5'd22}} & registers[22])
  | ({32{rs1==5'd23}} & registers[23])
  | ({32{rs1==5'd24}} & registers[24])
  | ({32{rs1==5'd25}} & registers[25])
  | ({32{rs1==5'd26}} & registers[26])
  | ({32{rs1==5'd27}} & registers[27])
  | ({32{rs1==5'd28}} & registers[28])
  | ({32{rs1==5'd29}} & registers[29])
  | ({32{rs1==5'd30}} & registers[30])
  | ({32{rs1==5'd31}} & registers[31]);
assign rs2_data=({32{rs2==5'd1}} & registers[1])
  | ({32{rs2==5'd2}} & registers[2])
  | ({32{rs2==5'd3}} & registers[3])
  | ({32{rs2==5'd4}} & registers[4])
  | ({32{rs2==5'd5}} & registers[5])
  | ({32{rs2==5'd6}} & registers[6])
  | ({32{rs2==5'd7}} & registers[7])
  | ({32{rs2==5'd8}} & registers[8])
  | ({32{rs2==5'd9}} & registers[9])
  | ({32{rs2==5'd10}} & registers[10])
  | ({32{rs2==5'd11}} & registers[11])
  | ({32{rs2==5'd12}} & registers[12])
  | ({32{rs2==5'd13}} & registers[13])
  | ({32{rs2==5'd14}} & registers[14])
  | ({32{rs2==5'd15}} & registers[15])
  | ({32{rs2==5'd16}} & registers[16])
  | ({32{rs2==5'd17}} & registers[17])
  | ({32{rs2==5'd18}} & registers[18])
  | ({32{rs2==5'd19}} & registers[19])
  | ({32{rs2==5'd20}} & registers[20])
  | ({32{rs2==5'd21}} & registers[21])
  | ({32{rs2==5'd22}} & registers[22])
  | ({32{rs2==5'd23}} & registers[23])
  | ({32{rs2==5'd24}} & registers[24])
  | ({32{rs2==5'd25}} & registers[25])
  | ({32{rs2==5'd26}} & registers[26])
  | ({32{rs2==5'd27}} & registers[27])
  | ({32{rs2==5'd28}} & registers[28])
  | ({32{rs2==5'd29}} & registers[29])
  | ({32{rs2==5'd30}} & registers[30])
  | ({32{rs2==5'd31}} & registers[31]);
endmodule



//  ---------- INLCUDED BLOCK: pipeline_control  ---------- 
// Derived mechanically from frozen rv32im_core; state/control unchanged.
module pipeline_control #(
 parameter [31:0] RESET_ADDRESS=32'h00400000,
 parameter ENABLE_DIV=0,
 parameter [15:0] CRC_POLY=16'h1021,
 parameter CRC_LSB_FIRST=0,CRC_SWAP_OPERANDS=1,CRC_LOW_BYTE_FIRST=0,
 parameter [15:0] CRC_XOR_OUT=0,
 parameter FORWARD=1
)(
 input wire clk,rst,
 output wire imem_req_valid,input wire imem_req_ready,
 output wire [29:0] imem_req_addr,
 input wire imem_resp_valid,output wire imem_resp_ready,
 input wire [31:0] imem_resp_data,input wire imem_resp_error,
 output wire dmem_req_valid,input wire dmem_req_ready,
 output wire [29:0] dmem_req_addr,output wire dmem_req_write,
 output wire [31:0] dmem_req_wdata,output wire [3:0] dmem_req_mask,
 input wire dmem_resp_valid,output wire dmem_resp_ready,
 input wire [31:0] dmem_resp_data,input wire dmem_resp_error,
 output reg trap
,
 output wire [6:0] u_cu__opcode,
 output wire [2:0] u_cu__funct3,
 output wire [6:0] u_cu__funct7,
 input wire u_cu__branch,
 input wire u_cu__mem_read,
 input wire [2:0] u_cu__wb_select,
 input wire [3:0] u_cu__alu_op,
 input wire u_cu__mem_write,
 input wire u_cu__alu_src,
 input wire u_cu__reg_write,
 input wire u_cu__jump,
 input wire u_cu__jalr,
 input wire [2:0] u_cu__load_type,
 input wire [1:0] u_cu__store_type,
 input wire u_cu__trap,
 output wire [31:0] u_imm_gen__instruction,
 input wire [31:0] u_imm_gen__immediate,
 output wire [31:0] u_pc_plus_four__current_pc,
 input wire [31:0] u_pc_plus_four__next_pc,
 output wire [31:0] u_pc_plus_imm__current_pc,
 output wire [31:0] u_pc_plus_imm__imm,
 input wire [31:0] u_pc_plus_imm__next_pc,
 output wire u_alu_src_mux__alu_src,
 output wire [31:0] u_alu_src_mux__register_data,
 output wire [31:0] u_alu_src_mux__immediate,
 input wire [31:0] u_alu_src_mux__alu_b_input,
 output wire [3:0] u_alu__ALUOP,
 output wire [31:0] u_alu__A,
 output wire [31:0] u_alu__B,
 input wire [31:0] u_alu__result,
 input wire u_alu__equal,
 input wire u_alu__greater,
 output wire u_branch_control__branch,
 output wire [2:0] u_branch_control__funct3,
 output wire u_branch_control__greater,
 output wire u_branch_control__equal,
 input wire u_branch_control__branch_taken,
 output wire u_next_pc_logic__branch_taken,
 output wire u_next_pc_logic__jump,
 output wire u_next_pc_logic__jalr,
 output wire [31:0] u_next_pc_logic__pc_plus_4,
 output wire [31:0] u_next_pc_logic__pc_plus_imm,
 output wire [31:0] u_next_pc_logic__alu_result,
 input wire [31:0] u_next_pc_logic__next_pc,
 output wire [1:0] u_store_unit__offset,
 output wire [1:0] u_store_unit__store_type,
 output wire [31:0] u_store_unit__store_data,
 input wire [3:0] u_store_unit__byte_mask,
 input wire [31:0] u_store_unit__write_data,
 input wire u_store_unit__access_is_invalid,
 output wire [1:0] u_load_check__offset,
 output wire [31:0] u_load_check__memory_data,
 output wire [2:0] u_load_check__load_type,
 input wire [31:0] u_load_check__load_data,
 input wire u_load_check__access_is_invalid,
 output wire [2:0] u_writeback_mux__wb_select,
 output wire [31:0] u_writeback_mux__alu_result,
 output wire [31:0] u_writeback_mux__immediate,
 output wire [31:0] u_writeback_mux__pc_plus_4,
 output wire [31:0] u_writeback_mux__pc_plus_imm,
 output wire [31:0] u_writeback_mux__load_data,
 input wire [31:0] u_writeback_mux__rd_input_data,
 output wire [31:0] u_crc__operand_a,
 output wire [31:0] u_crc__operand_b,
 output wire [1:0] u_crc__size,
 input wire [31:0] u_crc__result,
 output wire [1:0] u_load_unit__offset,
 output wire [31:0] u_load_unit__memory_data,
 output wire [2:0] u_load_unit__load_type,
 input wire [31:0] u_load_unit__load_data,
 input wire u_load_unit__access_is_invalid,
 output wire u_m_extension__clk,
 output wire u_m_extension__rst,
 output wire u_m_extension__start,
 output wire [2:0] u_m_extension__funct3,
 output wire [31:0] u_m_extension__operand_a,
 output wire [31:0] u_m_extension__operand_b,
 output wire [31:0] u_m_extension__alu_result,
 input wire u_m_extension__busy,
 input wire u_m_extension__done,
 input wire [31:0] u_m_extension__result,
 input wire u_m_extension__alu_override,
 input wire [31:0] u_m_extension__correction_a,
 input wire [31:0] u_m_extension__correction_b,
 output wire u_rf__clk,
 output wire u_rf__write_enable,
 output wire [4:0] u_rf__rs1,
 output wire [4:0] u_rf__rs2,
 output wire [4:0] u_rf__rd,
 output wire [31:0] u_rf__write_data,
 input wire [31:0] u_rf__rs1_data,
 input wire [31:0] u_rf__rs2_data
);
 // IF: one outstanding request, tag with fetch PC; discard wrong-path response.
 reg [31:0] pc;
 reg fetch_pending,fetch_discard;
 reg fetch_held,fetch_offer_discard;
 reg [31:0] fetch_held_pc;
 reg [31:0] fetch_pc;
 reg halt_pending;
 reg [31:0] trap_pc,trap_instruction;

 // IF/ID: three slots including a skid buffer for the shared ROM.
 // Request credit does not depend on EX resolve/ID issue in the same cycle.
 reg [1:0] fifo_count;
 reg [64:0] fifo0,fifo1,fifo2;
 reg [1:0] fifo_head,fifo_tail;
 wire [64:0] fifo_front=
   ({65{fifo_head==0}} & fifo0) |
   ({65{fifo_head==1}} & fifo1) |
   ({65{fifo_head==2}} & fifo2);
 wire id_valid=fifo_count!=0;
 wire id_error=fifo_front[64];
 wire [31:0] id_pc=fifo_front[63:32],id_instr=fifo_front[31:0];
 // ID/EX: all decoder outputs, immediate and PC-relative sums registered.
 reg ex_valid,ex_error,m_started;
 reg [31:0] ex_pc,ex_instr,ex_a,ex_b,immediate,pc_plus_4,pc_plus_imm;
 reg is_m,is_crc,branch,mem_read,cu_mem_write,alu_src,cu_reg_write,jump,jalr,cu_trap,legal;
 reg ex_use_rs1,ex_use_rs2;
 reg sel_mem_a,sel_mem_b,sel_wb_a,sel_wb_b;
 reg [2:0] wb_select,load_type;
 reg [1:0] store_type;
 reg [3:0] alu_op;
 // EX/MEM
 reg mem_valid,mem_exception,mem_load,mem_store,mem_regwrite,mem_sent;
 reg [31:0] mem_pc,mem_instr,mem_result,mem_address,mem_wdata;
 reg [3:0] mem_mask;
 // MEM/WB
 reg wb_valid,wb_exception,wb_regwrite;
 reg [31:0] wb_pc,wb_instr,wb_result;

 // ID: parallel decode, immediate, and PC-relative targets.
 wire [6:0] opcode=id_instr[6:0],funct7=id_instr[31:25];
 wire [2:0] funct3=id_instr[14:12],ex_funct3=ex_instr[14:12];
 wire id_is_m=opcode==7'h33&&funct7==1;
 wire id_is_crc=opcode==7'h33&&funct7==7'h40;
 wire id_branch,id_mem_read,id_mem_write,id_alu_src,id_reg_write,id_jump,id_jalr,id_cu_trap;
 wire [2:0] id_wb_select,id_load_type;
 wire [1:0] id_store_type;
 wire [3:0] id_alu_op;

 // Moved instance u_cu to the graphical top. Original expressions preserved.
 assign u_cu__opcode = opcode;
 assign u_cu__funct3 = funct3;
 assign u_cu__funct7 = funct7;
 assign id_branch = u_cu__branch;
 assign id_mem_read = u_cu__mem_read;
 assign id_wb_select = u_cu__wb_select;
 assign id_alu_op = u_cu__alu_op;
 assign id_mem_write = u_cu__mem_write;
 assign id_alu_src = u_cu__alu_src;
 assign id_reg_write = u_cu__reg_write;
 assign id_jump = u_cu__jump;
 assign id_jalr = u_cu__jalr;
 assign id_load_type = u_cu__load_type;
 assign id_store_type = u_cu__store_type;
 assign id_cu_trap = u_cu__trap;
 wire [31:0] id_imm,id_pc4,id_pcimm;

 // Moved instance u_imm_gen to the graphical top. Original expressions preserved.
 assign u_imm_gen__instruction = id_instr;
 assign id_imm = u_imm_gen__immediate;

 // Moved instance u_pc_plus_four to the graphical top. Original expressions preserved.
 assign u_pc_plus_four__current_pc = id_pc;
 assign id_pc4 = u_pc_plus_four__next_pc;

 // Moved instance u_pc_plus_imm to the graphical top. Original expressions preserved.
 assign u_pc_plus_imm__current_pc = id_pc;
 assign u_pc_plus_imm__imm = id_imm;
 assign id_pcimm = u_pc_plus_imm__next_pc;
 // EX: normal EX/MEM and MEM/WB forwarding, no EX -> ID data bypass.
 wire [31:0] alu_b_input,alu_result,next_pc,forward_a,forward_b;
 wire equal,greater,branch_taken;
 wire m_busy,m_done,alu_override;
 wire [31:0] m_result,correction_a,correction_b;

 // Moved instance u_alu_src_mux to the graphical top. Original expressions preserved.
 assign u_alu_src_mux__alu_src = alu_src;
 assign u_alu_src_mux__register_data = forward_b;
 assign u_alu_src_mux__immediate = immediate;
 assign alu_b_input = u_alu_src_mux__alu_b_input;

 // Moved instance u_alu to the graphical top. Original expressions preserved.
 assign u_alu__ALUOP = alu_override?4'b1000:alu_op;
 assign u_alu__A = alu_override?correction_a:forward_a;
 assign u_alu__B = alu_override?correction_b:alu_b_input;
 assign alu_result = u_alu__result;
 assign equal = u_alu__equal;
 assign greater = u_alu__greater;

 // Moved instance u_branch_control to the graphical top. Original expressions preserved.
 assign u_branch_control__branch = branch;
 assign u_branch_control__funct3 = ex_funct3;
 assign u_branch_control__greater = greater;
 assign u_branch_control__equal = equal;
 assign branch_taken = u_branch_control__branch_taken;

 // Moved instance u_next_pc_logic to the graphical top. Original expressions preserved.
 assign u_next_pc_logic__branch_taken = branch_taken;
 assign u_next_pc_logic__jump = jump;
 assign u_next_pc_logic__jalr = jalr;
 assign u_next_pc_logic__pc_plus_4 = pc_plus_4;
 assign u_next_pc_logic__pc_plus_imm = pc_plus_imm;
 assign u_next_pc_logic__alu_result = alu_result;
 assign next_pc = u_next_pc_logic__next_pc;
 wire [1:0] address_low=forward_a[1:0]+immediate[1:0];
 wire [31:0] ex_store_data,unused_load;
 wire [3:0] ex_store_mask;
 wire load_invalid,store_invalid;

 // Moved instance u_store_unit to the graphical top. Original expressions preserved.
 assign u_store_unit__offset = address_low;
 assign u_store_unit__store_type = store_type;
 assign u_store_unit__store_data = forward_b;
 assign ex_store_mask = u_store_unit__byte_mask;
 assign ex_store_data = u_store_unit__write_data;
 assign store_invalid = u_store_unit__access_is_invalid;

 // Moved instance u_load_check to the graphical top. Original expressions preserved.
 assign u_load_check__offset = address_low;
 assign u_load_check__memory_data = 32'b0;
 assign u_load_check__load_type = load_type;
 assign unused_load = u_load_check__load_data;
 assign load_invalid = u_load_check__access_is_invalid;
 wire [31:0] normal_result,crc_result;

 // Moved instance u_writeback_mux to the graphical top. Original expressions preserved.
 assign u_writeback_mux__wb_select = wb_select;
 assign u_writeback_mux__alu_result = alu_result;
 assign u_writeback_mux__immediate = immediate;
 assign u_writeback_mux__pc_plus_4 = pc_plus_4;
 assign u_writeback_mux__pc_plus_imm = pc_plus_imm;
 assign u_writeback_mux__load_data = 32'b0;
 assign normal_result = u_writeback_mux__rd_input_data;

 // Moved instance u_crc to the graphical top. Original expressions preserved.
 assign u_crc__operand_a = forward_a;
 assign u_crc__operand_b = forward_b;
 assign u_crc__size = ex_instr[13:12];
 assign crc_result = u_crc__result;
 wire [31:0] ex_result=is_m?m_result:is_crc?crc_result:normal_result;
 reg id_legal;
 always @* begin
   id_legal=0;
   case(opcode)
     7'h33:id_legal=funct7==0 || (funct7==1 && (ENABLE_DIV || !funct3[2]))
       || (funct7==7'h40 && funct3<=2) || (funct7==7'h20 && (funct3==0 || funct3==5));
     7'h13:id_legal=(funct3==1)?funct7==0:(funct3==5)?(funct7==0 || funct7==7'h20):1'b1;
     7'h03:id_legal=funct3==0 || funct3==1 || funct3==2 || funct3==4 || funct3==5;
     7'h23:id_legal=funct3<=2;
     7'h63:id_legal=funct3==0 || funct3==1 || funct3>=4;
     7'h67:id_legal=funct3==0;
     7'h37,7'h17,7'h6f:id_legal=1;
     7'h0f:id_legal=funct3==0;
     default:id_legal=0;
   endcase
 end
 wire ex_bad=ex_error || !legal || cu_trap || (mem_read&&load_invalid) ||
 (cu_mem_write&&store_invalid) || ((jump||branch_taken) && (jalr?address_low[1]:immediate[1]));

 // MEM stage: stable payload, request issued once, response/ACK required.
 wire mem_access=(mem_load||mem_store)&&!mem_exception;
 assign dmem_req_valid=!rst&&mem_valid&&mem_access&&!mem_sent;
 assign dmem_req_addr=mem_address[31:2];
 assign dmem_req_write=mem_store;
 assign dmem_req_wdata=mem_wdata;
 assign dmem_req_mask=mem_mask;
 assign dmem_resp_ready=!rst&&mem_valid&&mem_access&&mem_sent;
 wire mem_response=dmem_resp_ready&&dmem_resp_valid;
 wire mem_pop=mem_valid&&(!mem_access||mem_response);
 wire mem_fault_now=mem_response&&dmem_resp_error;
 wire [31:0] mem_load_data,mem_wb_result;
 wire unused_invalid;

 // Moved instance u_load_unit to the graphical top. Original expressions preserved.
 assign u_load_unit__offset = mem_address[1:0];
 assign u_load_unit__memory_data = dmem_resp_data;
 assign u_load_unit__load_type = mem_instr[14:12];
 assign mem_load_data = u_load_unit__load_data;
 assign unused_invalid = u_load_unit__access_is_invalid;
 assign mem_wb_result=mem_load?mem_load_data:mem_result;
 wire mem_slot=!mem_valid||mem_pop;
 // M owns EX until done. Do not start behind an unfinished older memory op.
 wire m_start=!rst&&ex_valid&&is_m&&!ex_bad&&!m_started&&!m_busy&&mem_slot&&!ex_load_wait&&!mem_fault_now&&!halt_pending;

 // Moved instance u_m_extension to the graphical top. Original expressions preserved.
 assign u_m_extension__clk = clk;
 assign u_m_extension__rst = rst;
 assign u_m_extension__start = m_start;
 assign u_m_extension__funct3 = ENABLE_DIV?ex_funct3:{1'b0,ex_funct3[1:0]};
 assign u_m_extension__operand_a = forward_a;
 assign u_m_extension__operand_b = forward_b;
 assign u_m_extension__alu_result = alu_result;
 assign m_busy = u_m_extension__busy;
 assign m_done = u_m_extension__done;
 assign m_result = u_m_extension__result;
 assign alu_override = u_m_extension__alu_override;
 assign correction_a = u_m_extension__correction_a;
 assign correction_b = u_m_extension__correction_b;
 wire ex_fire=ex_valid&&mem_slot&&!ex_load_wait&&!mem_fault_now&&!halt_pending&&(!is_m||ex_bad||m_done);
 wire ex_halt=ex_fire&&ex_bad;
 wire redirect=ex_fire&&!ex_bad&&(jump||branch_taken);
 wire kill_front=redirect||ex_halt||mem_fault_now||halt_pending;

 // WB: architectural state changes only on retirement.
 wire retire=!rst&&wb_valid&&!wb_exception;
 wire [31:0] retire_pc=wb_pc;
 wire [31:0] retire_instruction=wb_instr;
 wire [4:0] id_rs1=id_instr[19:15],id_rs2=id_instr[24:20];
 wire [31:0] rs1_data,rs2_data;

 // Moved instance u_rf to the graphical top. Original expressions preserved.
 assign u_rf__clk = clk;
 assign u_rf__write_enable = retire&&wb_regwrite;
 assign u_rf__rs1 = id_rs1;
 assign u_rf__rs2 = id_rs2;
 assign u_rf__rd = wb_instr[11:7];
 assign u_rf__write_data = wb_result;
 assign rs1_data = u_rf__rs1_data;
 assign rs2_data = u_rf__rs2_data;

 // Hazard unit: load-use interlock and normal bypass from MEM/WB.
 wire [6:0] id_opcode=id_instr[6:0];
 wire use_rs1=id_opcode==7'h33||id_opcode==7'h13||id_opcode==7'h03||
 id_opcode==7'h23||id_opcode==7'h63||id_opcode==7'h67;
 wire use_rs2=id_opcode==7'h33||id_opcode==7'h23||id_opcode==7'h63;
 wire [4:0] ex_rd=ex_instr[11:7],mem_rd=mem_instr[11:7],wb_rd=wb_instr[11:7];
 wire [4:0] ex_rs1=ex_instr[19:15],ex_rs2=ex_instr[24:20];
 wire ex_writes=ex_valid&&cu_reg_write&&ex_rd!=0;
 wire mem_writes=mem_valid&&mem_regwrite&&!mem_exception&&mem_rd!=0;
 wire wb_writes=wb_valid&&wb_regwrite&&!wb_exception&&wb_rd!=0;
 wire id_ex_dep=ex_writes&&((use_rs1&&id_rs1==ex_rd)||(use_rs2&&id_rs2==ex_rd));
 wire id_mem_dep=mem_writes&&((use_rs1&&id_rs1==mem_rd)||(use_rs2&&id_rs2==mem_rd));
 wire id_stall=(id_ex_dep&&(!FORWARD||mem_read))||(!FORWARD&&id_mem_dep);
 wire dep_ex_a=use_rs1&&ex_writes&&id_rs1==ex_rd;
 wire dep_ex_b=use_rs2&&ex_writes&&id_rs2==ex_rd;
 wire dep_mem_a=use_rs1&&mem_writes&&id_rs1==mem_rd;
 wire dep_mem_b=use_rs2&&mem_writes&&id_rs2==mem_rd;

 wire ex_load_wait=FORWARD&&mem_load&&(sel_mem_a||sel_mem_b);

 assign forward_a=
   ({32{sel_mem_a}} & mem_result) |
   ({32{sel_wb_a}} & wb_result) |
   ({32{!sel_mem_a&&!sel_wb_a}} & ex_a);

 assign forward_b=
   ({32{sel_mem_b}} & mem_result) |
   ({32{sel_wb_b}} & wb_result) |
   ({32{!sel_mem_b&&!sel_wb_b}} & ex_b);
 // WB -> ID is a same-edge register-file read/write bypass, not EX forwarding.
 wire [31:0] id_a=(!use_rs1||id_rs1==0)?32'b0:
   (wb_writes&&wb_rd==id_rs1)?wb_result:rs1_data;
 wire [31:0] id_b=(!use_rs2||id_rs2==0)?32'b0:
   (wb_writes&&wb_rd==id_rs2)?wb_result:rs2_data;
 wire id_issue=id_valid&&(!ex_valid||ex_fire)&&!kill_front&&!id_stall;

 // IF: reserve one more FIFO slot before offering a fetch. A simultaneous
 // response/next request is supported; a held request keeps its address.
 assign imem_resp_ready=!rst&&fetch_pending;
 wire fetch_response=imem_resp_ready&&imem_resp_valid;
 assign imem_req_valid=!rst&&(fetch_held||
   ((!fetch_pending||fetch_response)&&fifo_count<2&&!halt_pending&&!trap));
 assign imem_req_addr=fetch_held?fetch_held_pc[31:2]:pc[31:2];
 wire fetch_accept=imem_req_valid&&imem_req_ready;
 wire fetch_capture=fetch_response&&!fetch_discard&&!kill_front;
 wire [64:0] fetch_entry={imem_resp_error,fetch_pc,imem_resp_data};
 always @(posedge clk) begin
   if(rst)pc<=RESET_ADDRESS;
   else if(redirect)pc<=next_pc;
   else if(fetch_accept&&!fetch_offer_discard&&!kill_front)pc<=pc+32'd4;
 end

 always @(posedge clk) begin
   if(rst)begin
     fetch_pending<=0;fetch_discard<=0;fetch_held<=0;fetch_offer_discard<=0;fifo_count<=0;fifo_head<=0;fifo_tail<=0;ex_valid<=0;mem_valid<=0;
     wb_valid<=0;mem_sent<=0;m_started<=0;halt_pending<=0;trap<=0;
   end else begin
     if(!fetch_held)fetch_held_pc<=pc;
     if(imem_req_valid&&!imem_req_ready&&!fetch_held)begin
       fetch_held<=1;fetch_offer_discard<=kill_front;
     end
     if(kill_front&&fetch_held)fetch_offer_discard<=1;
     if(fetch_response)begin fetch_pending<=0;fetch_discard<=0;end
     else if(kill_front&&fetch_pending)fetch_discard<=1;
     // New request must override consumption of the previous response.
     if(fetch_accept)begin
       fetch_pending<=1;fetch_discard<=fetch_offer_discard||kill_front;
       fetch_pc<=fetch_held?fetch_held_pc:pc;
       fetch_held<=0;fetch_offer_discard<=0;
     end
     if(fetch_response&&!fetch_discard)begin
       case(fifo_tail)
         0:fifo0<=fetch_entry;
         1:fifo1<=fetch_entry;
         2:fifo2<=fetch_entry;
         default:;
       endcase
     end

     if(kill_front)begin
       fifo_count<=0;
       fifo_head<=0;
       fifo_tail<=0;
     end else begin
       case({fetch_capture,id_issue})
         2'b10:fifo_count<=fifo_count+1'b1;
         2'b01:fifo_count<=fifo_count-1'b1;
         default:;
       endcase
       if(id_issue)
         fifo_head<=fifo_head==2?0:fifo_head+1'b1;
       if(fetch_capture)
         fifo_tail<=fifo_tail==2?0:fifo_tail+1'b1;
     end

     if(mem_fault_now||halt_pending)
       ex_valid<=0;
     else if(!ex_valid||ex_fire)
       ex_valid<=id_issue;

     if(mem_fault_now||halt_pending)begin m_started<=0;end
     else if(id_valid&&(!ex_valid||ex_fire))begin
       ex_pc<=id_pc;ex_instr<=id_instr;ex_error<=id_error;
       ex_a<=id_a;ex_b<=id_b;m_started<=0;
       immediate<=id_imm;pc_plus_4<=id_pc4;pc_plus_imm<=id_pcimm;
       is_m<=id_is_m;is_crc<=id_is_crc;branch<=id_branch;
       mem_read<=id_mem_read;cu_mem_write<=id_mem_write;alu_src<=id_alu_src;
       cu_reg_write<=id_reg_write;jump<=id_jump;jalr<=id_jalr;
       cu_trap<=id_cu_trap;legal<=id_legal;wb_select<=id_wb_select;
       load_type<=id_load_type;store_type<=id_store_type;alu_op<=id_alu_op;
       ex_use_rs1<=use_rs1;ex_use_rs2<=use_rs2;
       sel_mem_a<=FORWARD&&(dep_ex_a||(dep_mem_a&&!mem_pop));
       sel_mem_b<=FORWARD&&(dep_ex_b||(dep_mem_b&&!mem_pop));
       sel_wb_a<=FORWARD&&!dep_ex_a&&dep_mem_a&&mem_pop;
       sel_wb_b<=FORWARD&&!dep_ex_b&&dep_mem_b&&mem_pop;
     end else if(ex_fire)begin m_started<=0;end
     else if(m_start)begin
       // The shared M unit uses these operands during high-half correction.
       m_started<=1;ex_a<=forward_a;ex_b<=forward_b;
       sel_mem_a<=0;sel_mem_b<=0;
       sel_wb_a<=0;sel_wb_b<=0;
     end else if(ex_valid&&!m_started&&FORWARD)begin
       // A stalled EX must remember a value retiring from WB; otherwise the
       // forwarding source vanishes before EX is allowed to fire.
       if(sel_wb_a)begin
         ex_a<=wb_result;sel_wb_a<=0;
       end
       if(sel_wb_b)begin
         ex_b<=wb_result;sel_wb_b<=0;
       end
       if(sel_mem_a&&mem_pop)begin
         sel_mem_a<=0;sel_wb_a<=1;
       end
       if(sel_mem_b&&mem_pop)begin
         sel_mem_b<=0;sel_wb_b<=1;
       end
     end

     if(ex_fire)begin
       mem_valid<=1;mem_pc<=ex_pc;mem_instr<=ex_instr;mem_exception<=ex_bad;
       mem_load<=mem_read;mem_store<=cu_mem_write;mem_regwrite<=cu_reg_write&&!ex_bad;
       mem_result<=ex_result;mem_address<=alu_result;mem_wdata<=ex_store_data;mem_mask<=ex_store_mask;
       mem_sent<=0;
     end else if(mem_pop)begin mem_valid<=0;mem_sent<=0;end
     else if(dmem_req_valid&&dmem_req_ready)mem_sent<=1;

     wb_valid<=mem_pop;
     if(mem_pop)begin
       wb_pc<=mem_pc;wb_instr<=mem_instr;wb_result<=mem_wb_result;
       wb_regwrite<=mem_regwrite;wb_exception<=mem_exception||mem_fault_now;
     end
     if(ex_halt||mem_fault_now)halt_pending<=1;
     if(wb_valid&&wb_exception)begin
       trap<=1;trap_pc<=wb_pc;trap_instruction<=wb_instr;
     end
   end
 end
endmodule


// Automatically generated by ChipInventor Cloud EDA Tool - 3.15
// Careful: this file (hdl.v) will be automatically replaced
// when you ask tool to generate top Verilog code by clicking
// at BLOCKS button.

module top (

  input wire clk,
  input wire [31:0] imem_resp_data,
  input wire rst,
  input wire imem_req_ready,
  input wire imem_resp_valid,
  input wire imem_resp_error,
  input wire dmem_req_ready,
  input wire dmem_resp_valid,
  input wire [31:0] dmem_resp_data,
  input wire dmem_resp_error,
  output wire imem_req_valid,
  output wire [29:0] imem_req_addr,
  output wire imem_resp_ready,
  output wire dmem_req_valid,
  output wire [29:0] dmem_req_addr,
  output wire dmem_req_write,
  output wire [31:0] dmem_req_wdata,
  output wire [3:0] dmem_req_mask,
  output wire dmem_resp_ready,
  output wire trap

);

//Internal Wires
 wire w_1;
 wire [31:0] w_2;
 wire [31:0] w_3;
 wire [31:0] w_4;
 wire w_5;
 wire w_6;
 wire [2:0] w_7;
 wire [3:0] w_8;
 wire w_9;
 wire w_10;
 wire w_11;
 wire w_12;
 wire w_13;
 wire [2:0] w_14;
 wire [1:0] w_15;
 wire w_16;
 wire [31:0] w_17;
 wire [31:0] w_18;
 wire [31:0] w_19;
 wire [31:0] w_20;
 wire w_21;
 wire w_22;
 wire w_23;
 wire [31:0] w_24;
 wire [3:0] w_25;
 wire [31:0] w_26;
 wire w_27;
 wire [31:0] w_28;
 wire w_29;
 wire [31:0] w_30;
 wire [31:0] w_31;
 wire [31:0] w_32;
 wire w_33;
 wire w_34;
 wire w_35;
 wire [31:0] w_36;
 wire w_37;
 wire [31:0] w_38;
 wire [31:0] w_39;
 wire [31:0] w_40;
 wire [31:0] w_41;
 wire [6:0] w_42;
 wire [2:0] w_43;
 wire [6:0] w_44;
 wire [31:0] w_45;
 wire [31:0] w_46;
 wire [31:0] w_47;
 wire [31:0] w_48;
 wire [3:0] w_49;
 wire [31:0] w_50;
 wire [31:0] w_51;
 wire w_52;
 wire [2:0] w_53;
 wire w_54;
 wire w_55;
 wire w_56;
 wire w_57;
 wire w_58;
 wire [31:0] w_59;
 wire [31:0] w_60;
 wire [31:0] w_61;
 wire [1:0] w_62;
 wire [1:0] w_63;
 wire [31:0] w_64;
 wire [1:0] w_65;
 wire [31:0] w_66;
 wire [2:0] w_67;
 wire [2:0] w_68;
 wire [31:0] w_69;
 wire [31:0] w_70;
 wire [31:0] w_71;
 wire [31:0] w_72;
 wire [31:0] w_73;
 wire [31:0] w_74;
 wire [31:0] w_75;
 wire [1:0] w_76;
 wire [1:0] w_77;
 wire [31:0] w_78;
 wire [2:0] w_79;
 wire w_80;
 wire w_81;
 wire w_82;
 wire [2:0] w_83;
 wire [31:0] w_84;
 wire [31:0] w_85;
 wire [31:0] w_86;
 wire w_87;
 wire w_88;
 wire [4:0] w_89;
 wire [4:0] w_90;
 wire [4:0] w_91;
 wire [31:0] w_92;

//Instances of Modules
alu_src_mux blk5360_3 (
         .alu_src (w_1),
         .register_data (w_2),
         .immediate (w_3),
         .alu_b_input (w_4)
     );

pipeline_control #(.ENABLE_DIV(0), .CRC_LSB_FIRST(0), .CRC_SWAP_OPERANDS(1), .CRC_LOW_BYTE_FIRST(0), .FORWARD(1)) blk5381_4 (
         .clk (clk),
         .imem_resp_data (imem_resp_data[31:0]),
         .rst (rst),
         .imem_req_ready (imem_req_ready),
         .imem_resp_valid (imem_resp_valid),
         .imem_resp_error (imem_resp_error),
         .dmem_req_ready (dmem_req_ready),
         .dmem_resp_valid (dmem_resp_valid),
         .dmem_resp_data (dmem_resp_data[31:0]),
         .dmem_resp_error (dmem_resp_error),
         .imem_req_valid (imem_req_valid),
         .imem_req_addr (imem_req_addr[29:0]),
         .imem_resp_ready (imem_resp_ready),
         .dmem_req_valid (dmem_req_valid),
         .dmem_req_addr (dmem_req_addr[29:0]),
         .dmem_req_write (dmem_req_write),
         .dmem_req_wdata (dmem_req_wdata[31:0]),
         .dmem_req_mask (dmem_req_mask[3:0]),
         .dmem_resp_ready (dmem_resp_ready),
         .trap (trap),
         .u_alu_src_mux__alu_src (w_1),
         .u_alu_src_mux__register_data (w_2),
         .u_alu_src_mux__immediate (w_3),
         .u_alu_src_mux__alu_b_input (w_4),
         .u_cu__branch (w_5),
         .u_cu__mem_read (w_6),
         .u_cu__wb_select (w_7),
         .u_cu__alu_op (w_8),
         .u_cu__mem_write (w_9),
         .u_cu__alu_src (w_10),
         .u_cu__reg_write (w_11),
         .u_cu__jump (w_12),
         .u_cu__jalr (w_13),
         .u_cu__load_type (w_14),
         .u_cu__store_type (w_15),
         .u_cu__trap (w_16),
         .u_imm_gen__immediate (w_17),
         .u_pc_plus_four__next_pc (w_18),
         .u_pc_plus_imm__next_pc (w_19),
         .u_alu__result (w_20),
         .u_alu__equal (w_21),
         .u_alu__greater (w_22),
         .u_branch_control__branch_taken (w_23),
         .u_next_pc_logic__next_pc (w_24),
         .u_store_unit__byte_mask (w_25),
         .u_store_unit__write_data (w_26),
         .u_store_unit__access_is_invalid (w_27),
         .u_load_check__load_data (w_28),
         .u_load_check__access_is_invalid (w_29),
         .u_writeback_mux__rd_input_data (w_30),
         .u_crc__result (w_31),
         .u_load_unit__load_data (w_32),
         .u_load_unit__access_is_invalid (w_33),
         .u_m_extension__busy (w_34),
         .u_m_extension__done (w_35),
         .u_m_extension__result (w_36),
         .u_m_extension__alu_override (w_37),
         .u_m_extension__correction_a (w_38),
         .u_m_extension__correction_b (w_39),
         .u_rf__rs1_data (w_40),
         .u_rf__rs2_data (w_41),
         .u_cu__opcode (w_42),
         .u_cu__funct3 (w_43),
         .u_cu__funct7 (w_44),
         .u_imm_gen__instruction (w_45),
         .u_pc_plus_four__current_pc (w_46),
         .u_pc_plus_imm__current_pc (w_47),
         .u_pc_plus_imm__imm (w_48),
         .u_alu__ALUOP (w_49),
         .u_alu__A (w_50),
         .u_alu__B (w_51),
         .u_branch_control__branch (w_52),
         .u_branch_control__funct3 (w_53),
         .u_branch_control__greater (w_54),
         .u_branch_control__equal (w_55),
         .u_next_pc_logic__branch_taken (w_56),
         .u_next_pc_logic__jump (w_57),
         .u_next_pc_logic__jalr (w_58),
         .u_next_pc_logic__pc_plus_4 (w_59),
         .u_next_pc_logic__pc_plus_imm (w_60),
         .u_next_pc_logic__alu_result (w_61),
         .u_store_unit__offset (w_62),
         .u_store_unit__store_type (w_63),
         .u_store_unit__store_data (w_64),
         .u_load_check__offset (w_65),
         .u_load_check__memory_data (w_66),
         .u_load_check__load_type (w_67),
         .u_writeback_mux__wb_select (w_68),
         .u_writeback_mux__alu_result (w_69),
         .u_writeback_mux__immediate (w_70),
         .u_writeback_mux__pc_plus_4 (w_71),
         .u_writeback_mux__pc_plus_imm (w_72),
         .u_writeback_mux__load_data (w_73),
         .u_crc__operand_a (w_74),
         .u_crc__operand_b (w_75),
         .u_crc__size (w_76),
         .u_load_unit__offset (w_77),
         .u_load_unit__memory_data (w_78),
         .u_load_unit__load_type (w_79),
         .u_m_extension__clk (w_80),
         .u_m_extension__rst (w_81),
         .u_m_extension__start (w_82),
         .u_m_extension__funct3 (w_83),
         .u_m_extension__operand_a (w_84),
         .u_m_extension__operand_b (w_85),
         .u_m_extension__alu_result (w_86),
         .u_rf__clk (w_87),
         .u_rf__write_enable (w_88),
         .u_rf__rs1 (w_89),
         .u_rf__rs2 (w_90),
         .u_rf__rd (w_91),
         .u_rf__write_data (w_92)
     );

control_unit blk5367_5 (
         .branch (w_5),
         .mem_read (w_6),
         .wb_select (w_7),
         .alu_op (w_8),
         .mem_write (w_9),
         .alu_src (w_10),
         .reg_write (w_11),
         .jump (w_12),
         .jalr (w_13),
         .load_type (w_14),
         .store_type (w_15),
         .trap (w_16),
         .opcode (w_42),
         .funct3 (w_43),
         .funct7 (w_44)
     );

imm_gen blk5368_6 (
         .immediate (w_17),
         .instruction (w_45)
     );

pc_plus_4 blk5369_7 (
         .next_pc (w_18),
         .current_pc (w_46)
     );

pc_plus_imm blk5370_8 (
         .next_pc (w_19),
         .current_pc (w_47),
         .imm (w_48)
     );

register_file blk5380_9 (
         .rs1_data (w_40),
         .rs2_data (w_41),
         .clk (w_87),
         .write_enable (w_88),
         .rs1 (w_89),
         .rs2 (w_90),
         .rd (w_91),
         .write_data (w_92)
     );

alu blk5366_10 (
         .result (w_20),
         .equal (w_21),
         .greater (w_22),
         .ALUOP (w_49),
         .A (w_50),
         .B (w_51)
     );

branch_control blk5371_11 (
         .branch_taken (w_23),
         .branch (w_52),
         .funct3 (w_53),
         .greater (w_54),
         .equal (w_55)
     );

next_pc_logic blk5372_12 (
         .next_pc (w_24),
         .branch_taken (w_56),
         .jump (w_57),
         .jalr (w_58),
         .pc_plus_4 (w_59),
         .pc_plus_imm (w_60),
         .alu_result (w_61)
     );

xicrc #(.LSB_FIRST(0), .SWAP_OPERANDS(1), .LOW_BYTE_FIRST(0)) blk5376_13 (
         .result (w_31),
         .operand_a (w_74),
         .operand_b (w_75),
         .size (w_76)
     );

rv32im_m_extension blk5379_14 (
         .busy (w_34),
         .done (w_35),
         .result (w_36),
         .alu_override (w_37),
         .correction_a (w_38),
         .correction_b (w_39),
         .clk (w_80),
         .rst (w_81),
         .start (w_82),
         .funct3 (w_83),
         .operand_a (w_84),
         .operand_b (w_85),
         .alu_result (w_86)
     );

store_unit blk5373_15 (
         .byte_mask (w_25),
         .write_data (w_26),
         .access_is_invalid (w_27),
         .offset (w_62),
         .store_type (w_63),
         .store_data (w_64)
     );

load_unit blk5374_16 (
         .load_data (w_28),
         .access_is_invalid (w_29),
         .offset (w_65),
         .memory_data (w_66),
         .load_type (w_67)
     );

writeback_mux blk5375_17 (
         .rd_input_data (w_30),
         .wb_select (w_68),
         .alu_result (w_69),
         .immediate (w_70),
         .pc_plus_4 (w_71),
         .pc_plus_imm (w_72),
         .load_data (w_73)
     );

load_unit blk5374_18 (
         .load_data (w_32),
         .access_is_invalid (w_33),
         .offset (w_77),
         .memory_data (w_78),
         .load_type (w_79)
     );


endmodule
