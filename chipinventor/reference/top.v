// SOURCE PREVIEW: run preparar_chipinventor.sh before import.
`define ADDER_BLOCK_WIDTH 16

// ===== adder_subtractor.v =====
/*This is the implementation of a 32 bit adder and subtractor. It uses 4 bit carry look ahead adder modules in in series to form a 32 bit circuit
 */

 module four_bit_adder(
    input [3:0] A,
    input [3:0] B,
    input cin,
    output[3:0] Sum,
    output cout
 );

 wire [2:0] carry;
 wire [3:0] prop; // propagate
 wire [3:0] gen; // generate

 assign prop = A | B; // it was decided to use an or intead of a xor because it is faster
 assign gen = A & B;

 assign carry[0] = gen[0] | prop[0] & cin;
 assign carry[1] = gen[1] | prop[1] & (gen[0] | prop[0] & cin);
 assign carry[2] = gen[2] | prop[2] & (gen[1] | prop[1] & (gen[0] | prop[0] & cin));
 assign cout = gen[3] | prop[3] & (gen[2] | prop[2]
        & (gen[1] | prop[1] & (gen[0] | prop[0] & cin)));

 assign Sum[0] = cin ^ A[0] ^ B[0];
 assign Sum[1] = carry[0] ^ A[1] ^ B[1];
 assign Sum[2] = carry[1] ^ A[2] ^ B[2];
 assign Sum[3] = carry[2] ^ A[3] ^ B[3];

 endmodule

/*
 * It was decided to leave the subtraction control inside the adder, since the inversion of B only happens
 * during subtraction in RV32I. Because of that it also does not have a cin input
 */
`ifndef ADDER_BLOCK_WIDTH
    `define ADDER_BLOCK_WIDTH 8
`endif

module adder_subtractor #(
    parameter int WIDTH = 32,
    parameter int BLOCK_WIDTH = `ADDER_BLOCK_WIDTH
)(
    input sub,
    input [WIDTH-1:0] A,
    input [WIDTH-1:0] B,

    output [WIDTH-1:0] result,
    output cout
);

    localparam int SIZE = WIDTH / BLOCK_WIDTH;

    wire [SIZE:0] carry;
    wire [WIDTH-1:0] new_B;

    assign carry[0] = sub;
    assign new_B = sub ? (~B) : B;

    generate
        for (genvar i = 0; i < SIZE; i++) begin : g_BLOCK

            cla_block #(
                .N(BLOCK_WIDTH)
            ) ui (
                .A(A[i*BLOCK_WIDTH +: BLOCK_WIDTH]),
                .B(new_B[i*BLOCK_WIDTH +: BLOCK_WIDTH]),
                .cin(carry[i]),
                .Sum(result[i*BLOCK_WIDTH +: BLOCK_WIDTH]),
                .cout(carry[i+1])
            );

        end
    endgenerate

    assign cout = carry[SIZE];

endmodule

module cla_block #(
    parameter int N = 4
)(
    input  wire [N-1:0] A,
    input  wire [N-1:0] B,
    input  wire cin,
    output wire [N-1:0] Sum,
    output wire cout
);

    wire [N-1:0] prop, gen;
    wire [N:0] carry;

    assign prop = A | B;
    assign gen  = A & B;

    assign carry[0] = cin;

    generate
        for (genvar i = 0; i < N; i++) begin : g_carry

            wire [i+1:0] terms;

            assign terms[i+1] = (&prop[i:0]) & cin;

            for (genvar j = 0; j <= i; j++) begin : g_terms

                if (j == i)
                    assign terms[j] = gen[j];
                else
                    assign terms[j] = gen[j] & (&prop[i:j+1]);

            end

            assign carry[i+1] = |terms;

        end
    endgenerate

    assign Sum  = A ^ B ^ carry[N-1:0];
    assign cout = carry[N];

endmodule

// ===== alu.v =====
/*
 * This is the implementation of a 32-bit arithmetic logic unit for my RV32I processor.
 * It differs from the ALU used in the reference book because it does not have a zero flag;
 * instead, it exposes equal and greater flags.
 *
 * It also supports additional operations such as barrel shifting, magnitude comparison,
 * and XOR. These changes were made to support the required RV32I operations.
 */

/* Aluop operation
 * 0000 Add                     and Branch
 * 1000 Sub                     and Branch
 * X001 Left shift              and Branch
 * X010 SELT, SLTI              and Branch
 * X011 SLTU, SLTUI             and Branch Unsigned
 * X100 XOR                     and Branch
 * 0101 Logical Right shift     and Branch
 * 1101 Arthmetical Right shift and Branch
 * X110 OR                      and Branch Unsigned
 * X111 AND                     and Branch Unsigned
*/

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


// ===== barrel_shifter.v =====
module barrel_shifter(input [31:0] data, input right, input sig, input [4:0] offset, output [31:0] shifted);
wire ext=right & sig & data[31];
wire [31:0] s0=right ? data : {data[0],data[1],data[2],data[3],data[4],data[5],data[6],data[7],data[8],data[9],data[10],data[11],data[12],data[13],data[14],data[15],data[16],data[17],data[18],data[19],data[20],data[21],data[22],data[23],data[24],data[25],data[26],data[27],data[28],data[29],data[30],data[31]};
wire en_0_0=(offset[2:0] == 3'd0);
wire en_0_1=(offset[2:0] == 3'd1);
wire en_0_2=(offset[2:0] == 3'd2);
wire en_0_3=(offset[2:0] == 3'd3);
wire en_0_4=(offset[2:0] == 3'd4);
wire en_0_5=(offset[2:0] == 3'd5);
wire en_0_6=(offset[2:0] == 3'd6);
wire en_0_7=(offset[2:0] == 3'd7);
wire [31:0] s1=({32{en_0_0}} & s0) | ({32{en_0_1}} & {{1{ext}},s0[31:1]}) | ({32{en_0_2}} & {{2{ext}},s0[31:2]}) | ({32{en_0_3}} & {{3{ext}},s0[31:3]}) | ({32{en_0_4}} & {{4{ext}},s0[31:4]}) | ({32{en_0_5}} & {{5{ext}},s0[31:5]}) | ({32{en_0_6}} & {{6{ext}},s0[31:6]}) | ({32{en_0_7}} & {{7{ext}},s0[31:7]});
wire en_1_0=(offset[4:3] == 2'd0);
wire en_1_1=(offset[4:3] == 2'd1);
wire en_1_2=(offset[4:3] == 2'd2);
wire en_1_3=(offset[4:3] == 2'd3);
wire [31:0] s2=({32{en_1_0}} & s1) | ({32{en_1_1}} & {{8{ext}},s1[31:8]}) | ({32{en_1_2}} & {{16{ext}},s1[31:16]}) | ({32{en_1_3}} & {{24{ext}},s1[31:24]});
assign shifted=right ? s2 : {s2[0],s2[1],s2[2],s2[3],s2[4],s2[5],s2[6],s2[7],s2[8],s2[9],s2[10],s2[11],s2[12],s2[13],s2[14],s2[15],s2[16],s2[17],s2[18],s2[19],s2[20],s2[21],s2[22],s2[23],s2[24],s2[25],s2[26],s2[27],s2[28],s2[29],s2[30],s2[31]};
endmodule


// ===== magnitude_comparator.v =====
/*
 * This comparator implamentation was made previously by me and a classmate, Bruno Henrique Ribeiro,  during an activity. 
 * Since it was working perfectly, I decided to use it.  
 * Some changes were made so it could fit my ALU structure and also to support comparing signed numbers
 */

module agtb (
input wire AGTBI, 
input wire AEQBI, 
input wire A, 
input wire B, 
output wire AGTBO, 
output wire AEQBO 
);

wire C, D;
assign C = AEQBI;
assign D =  AGTBI;
assign  AEQBO = ~(A ^ B) & C;
assign  AGTBO = D| A&~B&C;

endmodule 

module mag_comparator #(parameter WIDTH = 32) (
    input wire sig, // when asserted it is signes (High-active)
    input wire [WIDTH-1:0] A, 
    input wire [WIDTH-1:0] B, 
    output wire AGTBO, 
    output wire AEQBO 
);

    wire [WIDTH:0] E; 
    wire [WIDTH:0] G;

    assign G[WIDTH] = 0;
    assign E[WIDTH] = 1;

    genvar i;
        generate
            for (i = WIDTH; i > 0; i = i - 1) begin : bit_loop
                agtb u(
                    .AGTBI(G[i]),
                    .AEQBI(E[i]),
                    .A(A[i-1]),
                    .B(B[i-1]),
                    .AGTBO(G[i-1]),
                    .AEQBO(E[i-1])
                );
            end
        endgenerate



    
    
    assign AEQBO = E[0];
    /*
     * A multiplexor decides what the output will be depending if it is signed. 
     * sig = 0, the outputs are what the comparator calculates 
     * sig = 1 and both most significant bits from A and B are equal, the outputs are what the comparator calculates 
     * sig = 1 and both most significant bits from A and B are different, the outputs are the value of negated most significant bit of A 
    */
    assign AGTBO = sig ? ((A[WIDTH-1] ^ B[WIDTH-1]) ? ~A[WIDTH-1] :  G[0]) : G[0];
    


endmodule 

// ===== alu_src_mux.sv =====
module alu_src_mux(
    input logic alu_src,

    input logic [31:0] register_data,
    input logic [31:0] immediate,

    output logic [31:0] alu_b_input
);

assign alu_b_input = (alu_src) ?  register_data : immediate ;

endmodule


// ===== branch_control.sv =====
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


// ===== champion_memory.sv =====

// Synchronous single-port ROM; flash/ROM macro can replace this module.
module champion_rom #(
 parameter integer WORDS=512, parameter INIT_HEX=""
)(
 input wire clk,en,input wire [29:0] word_address,
 output reg [31:0] data
);
 reg [31:0] memory[0:WORDS-1];
 initial if(INIT_HEX!="") $readmemh(INIT_HEX,memory);
 always @(posedge clk) if(en) data<=memory[word_address];
endmodule

// Synchronous single-port RAM with four independently writable byte lanes.
// Behavioral/inference model, not a placed SRAM macro.
module champion_ram #(parameter integer WORDS=2048)(
 input wire clk,en,we,input wire [29:0] word_address,
 input wire [31:0] write_data,input wire [3:0] byte_mask,
 output reg [31:0] read_data
);
 reg [31:0] memory[0:WORDS-1];
 integer i;
 always @(posedge clk) if(en) begin
   if(we)begin
     for(i=0;i<4;i=i+1)if(byte_mask[i])memory[word_address][i*8+:8]<=write_data[i*8+:8];
   end else read_data<=memory[word_address];
 end
endmodule

// Word-addressed bus adapter. ROM is shared by instruction fetch and loads.
// Ready/valid responses remain outstanding until consumed. ROM stores and
// unmapped/physically unbacked addresses return an error, with no write.
module champion_memory_map #(
 parameter integer IMEM_WORDS=512, DMEM_WORDS=2048,
 parameter IMEM_HEX=""
)(
 input wire clk,rst,
 input wire imem_req_valid,output wire imem_req_ready,input wire [29:0] imem_req_addr,
 output reg imem_resp_valid,input wire imem_resp_ready,
 output wire [31:0] imem_resp_data,output reg imem_resp_error,
 input wire dmem_req_valid,output wire dmem_req_ready,input wire [29:0] dmem_req_addr,
 input wire dmem_req_write,input wire [31:0] dmem_req_wdata,input wire [3:0] dmem_req_mask,
 output reg dmem_resp_valid,input wire dmem_resp_ready,
 output wire [31:0] dmem_resp_data,output reg dmem_resp_error
);
 localparam [29:0] IBASE=30'h00100000, DBASE=30'h04004000;
 wire [29:0] i_offset=imem_req_addr-IBASE;
 wire [29:0] d_rom_offset=dmem_req_addr-IBASE;
 wire [29:0] d_ram_offset=dmem_req_addr-DBASE;
 wire i_ok=imem_req_addr>=IBASE && i_offset<IMEM_WORDS;
 wire d_rom=dmem_req_addr>=IBASE && d_rom_offset<IMEM_WORDS;
 wire d_ram=dmem_req_addr>=DBASE && d_ram_offset<DMEM_WORDS;
 reg d_from_rom;
 // Keep one physical ROM port. Permit a new read at the edge
 // that consumes the old response. Give older data ROM requests priority.
 wire rom_busy=(imem_resp_valid && !imem_resp_ready) ||
               (dmem_resp_valid && d_from_rom && !dmem_resp_ready);
 wire d_rom_wanted=dmem_req_valid && d_rom && !dmem_req_write && !dmem_resp_valid;
 assign imem_req_ready=!rst && !rom_busy && !d_rom_wanted;
 assign dmem_req_ready=!rst && !dmem_resp_valid &&
    (!(d_rom && !dmem_req_write) || !rom_busy);
 wire i_accept=imem_req_valid && imem_req_ready;
 wire d_accept=dmem_req_valid && dmem_req_ready;
 wire i_read=i_accept && i_ok;
 wire d_rom_read=d_accept && d_rom && !dmem_req_write;
 wire d_ram_access=d_accept && d_ram;
 wire [31:0] rom_data,ram_data;
 champion_rom #(.WORDS(IMEM_WORDS),.INIT_HEX(IMEM_HEX)) u_rom(
    .clk(clk),.en(i_read||d_rom_read),.word_address(i_read?i_offset:d_rom_offset),.data(rom_data));
 champion_ram #(.WORDS(DMEM_WORDS)) u_ram(
    .clk(clk),.en(d_ram_access),.we(dmem_req_write),.word_address(d_ram_offset),
    .write_data(dmem_req_wdata),.byte_mask(dmem_req_mask),.read_data(ram_data));
 assign imem_resp_data=imem_resp_error?32'b0:rom_data;
 assign dmem_resp_data=dmem_resp_error?32'b0:d_from_rom?rom_data:ram_data;
 always @(posedge clk)begin
   if(rst)begin imem_resp_valid<=0;dmem_resp_valid<=0;imem_resp_error<=0;dmem_resp_error<=0;d_from_rom<=0;end
   else begin
     if(imem_resp_valid && imem_resp_ready)imem_resp_valid<=0;
     if(dmem_resp_valid && dmem_resp_ready)dmem_resp_valid<=0;
     if(i_accept)begin imem_resp_valid<=1;imem_resp_error<=!i_ok;end
     if(d_accept)begin
       dmem_resp_valid<=1;d_from_rom<=d_rom_read;
       dmem_resp_error<=!(d_ram || (d_rom&&!dmem_req_write));
     end
   end
 end
endmodule


// ===== championchip_system.sv =====

// Experimental top, trap_o is a verification output. Confirm final pad list.
module championchip_system #(
 parameter integer IMEM_WORDS=512, DMEM_WORDS=2048,
 parameter IMEM_HEX="",
 parameter ENABLE_DIV=0,FORWARD=1,
 parameter [15:0] CRC_POLY=16'h1021,
 parameter CRC_LSB_FIRST=0,CRC_SWAP_OPERANDS=0,CRC_LOW_BYTE_FIRST=0,
 parameter [15:0] CRC_XOR_OUT=0
)(
 input wire clk_i,rst_i,output wire trap_o
);
 wire clk=clk_i,rst=rst_i;
 wire imem_req_valid,imem_req_ready,imem_resp_valid,imem_resp_ready,imem_resp_error;
 wire dmem_req_valid,dmem_req_ready,dmem_resp_valid,dmem_resp_ready,dmem_resp_error,dmem_req_write;
 wire [29:0] imem_req_addr,dmem_req_addr;
 wire [31:0] imem_resp_data,dmem_resp_data,dmem_req_wdata;
 wire [3:0] dmem_req_mask;
 rv32im_core #(.RESET_ADDRESS(32'h00400000),.ENABLE_DIV(ENABLE_DIV),.FORWARD(FORWARD),
 .CRC_POLY(CRC_POLY),.CRC_LSB_FIRST(CRC_LSB_FIRST),
 .CRC_SWAP_OPERANDS(CRC_SWAP_OPERANDS),.CRC_LOW_BYTE_FIRST(CRC_LOW_BYTE_FIRST),
 .CRC_XOR_OUT(CRC_XOR_OUT)) u_core(.trap(trap_o),.*);
 champion_memory_map #(.IMEM_WORDS(IMEM_WORDS),.DMEM_WORDS(DMEM_WORDS),.IMEM_HEX(IMEM_HEX)) u_memory(.*);
endmodule


// ===== control_unit.sv =====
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


// ===== imm_gen.sv =====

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


// ===== load_unit.sv =====
// Misaligned halfword and word loads are not supported.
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


// ===== muldiv.sv =====
module csa_step(input wire [31:0] a,s,c,input wire carry,
      input wire [7:0] digit, output wire [31:0] ns,nc,
      output wire ncarry, output wire [7:0] low);
  wire s_1_0_0, c_1_0_0;
  assign s_1_0_0 = (s[0]) ^ (c[0]) ^ (carry);
  assign c_1_0_0 = ((s[0]) & (c[0])) | ((s[0]) & (carry)) | ((c[0]) & (carry));
  wire s_1_1_1, c_1_1_1;
  assign s_1_1_1 = (s[1]) ^ (c[1]) ^ ((a[1] & digit[0]));
  assign c_1_1_1 = ((s[1]) & (c[1])) | ((s[1]) & ((a[1] & digit[0]))) | ((c[1]) & ((a[1] & digit[0])));
  wire s_1_2_2, c_1_2_2;
  assign s_1_2_2 = (s[2]) ^ (c[2]) ^ ((a[2] & digit[0]));
  assign c_1_2_2 = ((s[2]) & (c[2])) | ((s[2]) & ((a[2] & digit[0]))) | ((c[2]) & ((a[2] & digit[0])));
  wire s_1_2_3, c_1_2_3;
  assign s_1_2_3 = ((a[1] & digit[1])) ^ ((a[0] & digit[2]));
  assign c_1_2_3 = ((a[1] & digit[1])) & ((a[0] & digit[2]));
  wire s_1_3_4, c_1_3_4;
  assign s_1_3_4 = (s[3]) ^ (c[3]) ^ ((a[3] & digit[0]));
  assign c_1_3_4 = ((s[3]) & (c[3])) | ((s[3]) & ((a[3] & digit[0]))) | ((c[3]) & ((a[3] & digit[0])));
  wire s_1_3_5, c_1_3_5;
  assign s_1_3_5 = ((a[2] & digit[1])) ^ ((a[1] & digit[2])) ^ ((a[0] & digit[3]));
  assign c_1_3_5 = (((a[2] & digit[1])) & ((a[1] & digit[2]))) | (((a[2] & digit[1])) & ((a[0] & digit[3]))) | (((a[1] & digit[2])) & ((a[0] & digit[3])));
  wire s_1_4_6, c_1_4_6;
  assign s_1_4_6 = (s[4]) ^ (c[4]) ^ ((a[4] & digit[0]));
  assign c_1_4_6 = ((s[4]) & (c[4])) | ((s[4]) & ((a[4] & digit[0]))) | ((c[4]) & ((a[4] & digit[0])));
  wire s_1_4_7, c_1_4_7;
  assign s_1_4_7 = ((a[3] & digit[1])) ^ ((a[2] & digit[2])) ^ ((a[1] & digit[3]));
  assign c_1_4_7 = (((a[3] & digit[1])) & ((a[2] & digit[2]))) | (((a[3] & digit[1])) & ((a[1] & digit[3]))) | (((a[2] & digit[2])) & ((a[1] & digit[3])));
  wire s_1_5_8, c_1_5_8;
  assign s_1_5_8 = (s[5]) ^ (c[5]) ^ ((a[5] & digit[0]));
  assign c_1_5_8 = ((s[5]) & (c[5])) | ((s[5]) & ((a[5] & digit[0]))) | ((c[5]) & ((a[5] & digit[0])));
  wire s_1_5_9, c_1_5_9;
  assign s_1_5_9 = ((a[4] & digit[1])) ^ ((a[3] & digit[2])) ^ ((a[2] & digit[3]));
  assign c_1_5_9 = (((a[4] & digit[1])) & ((a[3] & digit[2]))) | (((a[4] & digit[1])) & ((a[2] & digit[3]))) | (((a[3] & digit[2])) & ((a[2] & digit[3])));
  wire s_1_5_10, c_1_5_10;
  assign s_1_5_10 = ((a[1] & digit[4])) ^ ((a[0] & digit[5]));
  assign c_1_5_10 = ((a[1] & digit[4])) & ((a[0] & digit[5]));
  wire s_1_6_11, c_1_6_11;
  assign s_1_6_11 = (s[6]) ^ (c[6]) ^ ((a[6] & digit[0]));
  assign c_1_6_11 = ((s[6]) & (c[6])) | ((s[6]) & ((a[6] & digit[0]))) | ((c[6]) & ((a[6] & digit[0])));
  wire s_1_6_12, c_1_6_12;
  assign s_1_6_12 = ((a[5] & digit[1])) ^ ((a[4] & digit[2])) ^ ((a[3] & digit[3]));
  assign c_1_6_12 = (((a[5] & digit[1])) & ((a[4] & digit[2]))) | (((a[5] & digit[1])) & ((a[3] & digit[3]))) | (((a[4] & digit[2])) & ((a[3] & digit[3])));
  wire s_1_6_13, c_1_6_13;
  assign s_1_6_13 = ((a[2] & digit[4])) ^ ((a[1] & digit[5])) ^ ((a[0] & digit[6]));
  assign c_1_6_13 = (((a[2] & digit[4])) & ((a[1] & digit[5]))) | (((a[2] & digit[4])) & ((a[0] & digit[6]))) | (((a[1] & digit[5])) & ((a[0] & digit[6])));
  wire s_1_7_14, c_1_7_14;
  assign s_1_7_14 = (s[7]) ^ (c[7]) ^ ((a[7] & digit[0]));
  assign c_1_7_14 = ((s[7]) & (c[7])) | ((s[7]) & ((a[7] & digit[0]))) | ((c[7]) & ((a[7] & digit[0])));
  wire s_1_7_15, c_1_7_15;
  assign s_1_7_15 = ((a[6] & digit[1])) ^ ((a[5] & digit[2])) ^ ((a[4] & digit[3]));
  assign c_1_7_15 = (((a[6] & digit[1])) & ((a[5] & digit[2]))) | (((a[6] & digit[1])) & ((a[4] & digit[3]))) | (((a[5] & digit[2])) & ((a[4] & digit[3])));
  wire s_1_7_16, c_1_7_16;
  assign s_1_7_16 = ((a[3] & digit[4])) ^ ((a[2] & digit[5])) ^ ((a[1] & digit[6]));
  assign c_1_7_16 = (((a[3] & digit[4])) & ((a[2] & digit[5]))) | (((a[3] & digit[4])) & ((a[1] & digit[6]))) | (((a[2] & digit[5])) & ((a[1] & digit[6])));
  wire s_1_8_17, c_1_8_17;
  assign s_1_8_17 = (s[8]) ^ (c[8]) ^ ((a[8] & digit[0]));
  assign c_1_8_17 = ((s[8]) & (c[8])) | ((s[8]) & ((a[8] & digit[0]))) | ((c[8]) & ((a[8] & digit[0])));
  wire s_1_8_18, c_1_8_18;
  assign s_1_8_18 = ((a[7] & digit[1])) ^ ((a[6] & digit[2])) ^ ((a[5] & digit[3]));
  assign c_1_8_18 = (((a[7] & digit[1])) & ((a[6] & digit[2]))) | (((a[7] & digit[1])) & ((a[5] & digit[3]))) | (((a[6] & digit[2])) & ((a[5] & digit[3])));
  wire s_1_8_19, c_1_8_19;
  assign s_1_8_19 = ((a[4] & digit[4])) ^ ((a[3] & digit[5])) ^ ((a[2] & digit[6]));
  assign c_1_8_19 = (((a[4] & digit[4])) & ((a[3] & digit[5]))) | (((a[4] & digit[4])) & ((a[2] & digit[6]))) | (((a[3] & digit[5])) & ((a[2] & digit[6])));
  wire s_1_9_20, c_1_9_20;
  assign s_1_9_20 = (s[9]) ^ (c[9]) ^ ((a[9] & digit[0]));
  assign c_1_9_20 = ((s[9]) & (c[9])) | ((s[9]) & ((a[9] & digit[0]))) | ((c[9]) & ((a[9] & digit[0])));
  wire s_1_9_21, c_1_9_21;
  assign s_1_9_21 = ((a[8] & digit[1])) ^ ((a[7] & digit[2])) ^ ((a[6] & digit[3]));
  assign c_1_9_21 = (((a[8] & digit[1])) & ((a[7] & digit[2]))) | (((a[8] & digit[1])) & ((a[6] & digit[3]))) | (((a[7] & digit[2])) & ((a[6] & digit[3])));
  wire s_1_9_22, c_1_9_22;
  assign s_1_9_22 = ((a[5] & digit[4])) ^ ((a[4] & digit[5])) ^ ((a[3] & digit[6]));
  assign c_1_9_22 = (((a[5] & digit[4])) & ((a[4] & digit[5]))) | (((a[5] & digit[4])) & ((a[3] & digit[6]))) | (((a[4] & digit[5])) & ((a[3] & digit[6])));
  wire s_1_10_23, c_1_10_23;
  assign s_1_10_23 = (s[10]) ^ (c[10]) ^ ((a[10] & digit[0]));
  assign c_1_10_23 = ((s[10]) & (c[10])) | ((s[10]) & ((a[10] & digit[0]))) | ((c[10]) & ((a[10] & digit[0])));
  wire s_1_10_24, c_1_10_24;
  assign s_1_10_24 = ((a[9] & digit[1])) ^ ((a[8] & digit[2])) ^ ((a[7] & digit[3]));
  assign c_1_10_24 = (((a[9] & digit[1])) & ((a[8] & digit[2]))) | (((a[9] & digit[1])) & ((a[7] & digit[3]))) | (((a[8] & digit[2])) & ((a[7] & digit[3])));
  wire s_1_10_25, c_1_10_25;
  assign s_1_10_25 = ((a[6] & digit[4])) ^ ((a[5] & digit[5])) ^ ((a[4] & digit[6]));
  assign c_1_10_25 = (((a[6] & digit[4])) & ((a[5] & digit[5]))) | (((a[6] & digit[4])) & ((a[4] & digit[6]))) | (((a[5] & digit[5])) & ((a[4] & digit[6])));
  wire s_1_11_26, c_1_11_26;
  assign s_1_11_26 = (s[11]) ^ (c[11]) ^ ((a[11] & digit[0]));
  assign c_1_11_26 = ((s[11]) & (c[11])) | ((s[11]) & ((a[11] & digit[0]))) | ((c[11]) & ((a[11] & digit[0])));
  wire s_1_11_27, c_1_11_27;
  assign s_1_11_27 = ((a[10] & digit[1])) ^ ((a[9] & digit[2])) ^ ((a[8] & digit[3]));
  assign c_1_11_27 = (((a[10] & digit[1])) & ((a[9] & digit[2]))) | (((a[10] & digit[1])) & ((a[8] & digit[3]))) | (((a[9] & digit[2])) & ((a[8] & digit[3])));
  wire s_1_11_28, c_1_11_28;
  assign s_1_11_28 = ((a[7] & digit[4])) ^ ((a[6] & digit[5])) ^ ((a[5] & digit[6]));
  assign c_1_11_28 = (((a[7] & digit[4])) & ((a[6] & digit[5]))) | (((a[7] & digit[4])) & ((a[5] & digit[6]))) | (((a[6] & digit[5])) & ((a[5] & digit[6])));
  wire s_1_12_29, c_1_12_29;
  assign s_1_12_29 = (s[12]) ^ (c[12]) ^ ((a[12] & digit[0]));
  assign c_1_12_29 = ((s[12]) & (c[12])) | ((s[12]) & ((a[12] & digit[0]))) | ((c[12]) & ((a[12] & digit[0])));
  wire s_1_12_30, c_1_12_30;
  assign s_1_12_30 = ((a[11] & digit[1])) ^ ((a[10] & digit[2])) ^ ((a[9] & digit[3]));
  assign c_1_12_30 = (((a[11] & digit[1])) & ((a[10] & digit[2]))) | (((a[11] & digit[1])) & ((a[9] & digit[3]))) | (((a[10] & digit[2])) & ((a[9] & digit[3])));
  wire s_1_12_31, c_1_12_31;
  assign s_1_12_31 = ((a[8] & digit[4])) ^ ((a[7] & digit[5])) ^ ((a[6] & digit[6]));
  assign c_1_12_31 = (((a[8] & digit[4])) & ((a[7] & digit[5]))) | (((a[8] & digit[4])) & ((a[6] & digit[6]))) | (((a[7] & digit[5])) & ((a[6] & digit[6])));
  wire s_1_13_32, c_1_13_32;
  assign s_1_13_32 = (s[13]) ^ (c[13]) ^ ((a[13] & digit[0]));
  assign c_1_13_32 = ((s[13]) & (c[13])) | ((s[13]) & ((a[13] & digit[0]))) | ((c[13]) & ((a[13] & digit[0])));
  wire s_1_13_33, c_1_13_33;
  assign s_1_13_33 = ((a[12] & digit[1])) ^ ((a[11] & digit[2])) ^ ((a[10] & digit[3]));
  assign c_1_13_33 = (((a[12] & digit[1])) & ((a[11] & digit[2]))) | (((a[12] & digit[1])) & ((a[10] & digit[3]))) | (((a[11] & digit[2])) & ((a[10] & digit[3])));
  wire s_1_13_34, c_1_13_34;
  assign s_1_13_34 = ((a[9] & digit[4])) ^ ((a[8] & digit[5])) ^ ((a[7] & digit[6]));
  assign c_1_13_34 = (((a[9] & digit[4])) & ((a[8] & digit[5]))) | (((a[9] & digit[4])) & ((a[7] & digit[6]))) | (((a[8] & digit[5])) & ((a[7] & digit[6])));
  wire s_1_14_35, c_1_14_35;
  assign s_1_14_35 = (s[14]) ^ (c[14]) ^ ((a[14] & digit[0]));
  assign c_1_14_35 = ((s[14]) & (c[14])) | ((s[14]) & ((a[14] & digit[0]))) | ((c[14]) & ((a[14] & digit[0])));
  wire s_1_14_36, c_1_14_36;
  assign s_1_14_36 = ((a[13] & digit[1])) ^ ((a[12] & digit[2])) ^ ((a[11] & digit[3]));
  assign c_1_14_36 = (((a[13] & digit[1])) & ((a[12] & digit[2]))) | (((a[13] & digit[1])) & ((a[11] & digit[3]))) | (((a[12] & digit[2])) & ((a[11] & digit[3])));
  wire s_1_14_37, c_1_14_37;
  assign s_1_14_37 = ((a[10] & digit[4])) ^ ((a[9] & digit[5])) ^ ((a[8] & digit[6]));
  assign c_1_14_37 = (((a[10] & digit[4])) & ((a[9] & digit[5]))) | (((a[10] & digit[4])) & ((a[8] & digit[6]))) | (((a[9] & digit[5])) & ((a[8] & digit[6])));
  wire s_1_15_38, c_1_15_38;
  assign s_1_15_38 = (s[15]) ^ (c[15]) ^ ((a[15] & digit[0]));
  assign c_1_15_38 = ((s[15]) & (c[15])) | ((s[15]) & ((a[15] & digit[0]))) | ((c[15]) & ((a[15] & digit[0])));
  wire s_1_15_39, c_1_15_39;
  assign s_1_15_39 = ((a[14] & digit[1])) ^ ((a[13] & digit[2])) ^ ((a[12] & digit[3]));
  assign c_1_15_39 = (((a[14] & digit[1])) & ((a[13] & digit[2]))) | (((a[14] & digit[1])) & ((a[12] & digit[3]))) | (((a[13] & digit[2])) & ((a[12] & digit[3])));
  wire s_1_15_40, c_1_15_40;
  assign s_1_15_40 = ((a[11] & digit[4])) ^ ((a[10] & digit[5])) ^ ((a[9] & digit[6]));
  assign c_1_15_40 = (((a[11] & digit[4])) & ((a[10] & digit[5]))) | (((a[11] & digit[4])) & ((a[9] & digit[6]))) | (((a[10] & digit[5])) & ((a[9] & digit[6])));
  wire s_1_16_41, c_1_16_41;
  assign s_1_16_41 = (s[16]) ^ (c[16]) ^ ((a[16] & digit[0]));
  assign c_1_16_41 = ((s[16]) & (c[16])) | ((s[16]) & ((a[16] & digit[0]))) | ((c[16]) & ((a[16] & digit[0])));
  wire s_1_16_42, c_1_16_42;
  assign s_1_16_42 = ((a[15] & digit[1])) ^ ((a[14] & digit[2])) ^ ((a[13] & digit[3]));
  assign c_1_16_42 = (((a[15] & digit[1])) & ((a[14] & digit[2]))) | (((a[15] & digit[1])) & ((a[13] & digit[3]))) | (((a[14] & digit[2])) & ((a[13] & digit[3])));
  wire s_1_16_43, c_1_16_43;
  assign s_1_16_43 = ((a[12] & digit[4])) ^ ((a[11] & digit[5])) ^ ((a[10] & digit[6]));
  assign c_1_16_43 = (((a[12] & digit[4])) & ((a[11] & digit[5]))) | (((a[12] & digit[4])) & ((a[10] & digit[6]))) | (((a[11] & digit[5])) & ((a[10] & digit[6])));
  wire s_1_17_44, c_1_17_44;
  assign s_1_17_44 = (s[17]) ^ (c[17]) ^ ((a[17] & digit[0]));
  assign c_1_17_44 = ((s[17]) & (c[17])) | ((s[17]) & ((a[17] & digit[0]))) | ((c[17]) & ((a[17] & digit[0])));
  wire s_1_17_45, c_1_17_45;
  assign s_1_17_45 = ((a[16] & digit[1])) ^ ((a[15] & digit[2])) ^ ((a[14] & digit[3]));
  assign c_1_17_45 = (((a[16] & digit[1])) & ((a[15] & digit[2]))) | (((a[16] & digit[1])) & ((a[14] & digit[3]))) | (((a[15] & digit[2])) & ((a[14] & digit[3])));
  wire s_1_17_46, c_1_17_46;
  assign s_1_17_46 = ((a[13] & digit[4])) ^ ((a[12] & digit[5])) ^ ((a[11] & digit[6]));
  assign c_1_17_46 = (((a[13] & digit[4])) & ((a[12] & digit[5]))) | (((a[13] & digit[4])) & ((a[11] & digit[6]))) | (((a[12] & digit[5])) & ((a[11] & digit[6])));
  wire s_1_18_47, c_1_18_47;
  assign s_1_18_47 = (s[18]) ^ (c[18]) ^ ((a[18] & digit[0]));
  assign c_1_18_47 = ((s[18]) & (c[18])) | ((s[18]) & ((a[18] & digit[0]))) | ((c[18]) & ((a[18] & digit[0])));
  wire s_1_18_48, c_1_18_48;
  assign s_1_18_48 = ((a[17] & digit[1])) ^ ((a[16] & digit[2])) ^ ((a[15] & digit[3]));
  assign c_1_18_48 = (((a[17] & digit[1])) & ((a[16] & digit[2]))) | (((a[17] & digit[1])) & ((a[15] & digit[3]))) | (((a[16] & digit[2])) & ((a[15] & digit[3])));
  wire s_1_18_49, c_1_18_49;
  assign s_1_18_49 = ((a[14] & digit[4])) ^ ((a[13] & digit[5])) ^ ((a[12] & digit[6]));
  assign c_1_18_49 = (((a[14] & digit[4])) & ((a[13] & digit[5]))) | (((a[14] & digit[4])) & ((a[12] & digit[6]))) | (((a[13] & digit[5])) & ((a[12] & digit[6])));
  wire s_1_19_50, c_1_19_50;
  assign s_1_19_50 = (s[19]) ^ (c[19]) ^ ((a[19] & digit[0]));
  assign c_1_19_50 = ((s[19]) & (c[19])) | ((s[19]) & ((a[19] & digit[0]))) | ((c[19]) & ((a[19] & digit[0])));
  wire s_1_19_51, c_1_19_51;
  assign s_1_19_51 = ((a[18] & digit[1])) ^ ((a[17] & digit[2])) ^ ((a[16] & digit[3]));
  assign c_1_19_51 = (((a[18] & digit[1])) & ((a[17] & digit[2]))) | (((a[18] & digit[1])) & ((a[16] & digit[3]))) | (((a[17] & digit[2])) & ((a[16] & digit[3])));
  wire s_1_19_52, c_1_19_52;
  assign s_1_19_52 = ((a[15] & digit[4])) ^ ((a[14] & digit[5])) ^ ((a[13] & digit[6]));
  assign c_1_19_52 = (((a[15] & digit[4])) & ((a[14] & digit[5]))) | (((a[15] & digit[4])) & ((a[13] & digit[6]))) | (((a[14] & digit[5])) & ((a[13] & digit[6])));
  wire s_1_20_53, c_1_20_53;
  assign s_1_20_53 = (s[20]) ^ (c[20]) ^ ((a[20] & digit[0]));
  assign c_1_20_53 = ((s[20]) & (c[20])) | ((s[20]) & ((a[20] & digit[0]))) | ((c[20]) & ((a[20] & digit[0])));
  wire s_1_20_54, c_1_20_54;
  assign s_1_20_54 = ((a[19] & digit[1])) ^ ((a[18] & digit[2])) ^ ((a[17] & digit[3]));
  assign c_1_20_54 = (((a[19] & digit[1])) & ((a[18] & digit[2]))) | (((a[19] & digit[1])) & ((a[17] & digit[3]))) | (((a[18] & digit[2])) & ((a[17] & digit[3])));
  wire s_1_20_55, c_1_20_55;
  assign s_1_20_55 = ((a[16] & digit[4])) ^ ((a[15] & digit[5])) ^ ((a[14] & digit[6]));
  assign c_1_20_55 = (((a[16] & digit[4])) & ((a[15] & digit[5]))) | (((a[16] & digit[4])) & ((a[14] & digit[6]))) | (((a[15] & digit[5])) & ((a[14] & digit[6])));
  wire s_1_21_56, c_1_21_56;
  assign s_1_21_56 = (s[21]) ^ (c[21]) ^ ((a[21] & digit[0]));
  assign c_1_21_56 = ((s[21]) & (c[21])) | ((s[21]) & ((a[21] & digit[0]))) | ((c[21]) & ((a[21] & digit[0])));
  wire s_1_21_57, c_1_21_57;
  assign s_1_21_57 = ((a[20] & digit[1])) ^ ((a[19] & digit[2])) ^ ((a[18] & digit[3]));
  assign c_1_21_57 = (((a[20] & digit[1])) & ((a[19] & digit[2]))) | (((a[20] & digit[1])) & ((a[18] & digit[3]))) | (((a[19] & digit[2])) & ((a[18] & digit[3])));
  wire s_1_21_58, c_1_21_58;
  assign s_1_21_58 = ((a[17] & digit[4])) ^ ((a[16] & digit[5])) ^ ((a[15] & digit[6]));
  assign c_1_21_58 = (((a[17] & digit[4])) & ((a[16] & digit[5]))) | (((a[17] & digit[4])) & ((a[15] & digit[6]))) | (((a[16] & digit[5])) & ((a[15] & digit[6])));
  wire s_1_22_59, c_1_22_59;
  assign s_1_22_59 = (s[22]) ^ (c[22]) ^ ((a[22] & digit[0]));
  assign c_1_22_59 = ((s[22]) & (c[22])) | ((s[22]) & ((a[22] & digit[0]))) | ((c[22]) & ((a[22] & digit[0])));
  wire s_1_22_60, c_1_22_60;
  assign s_1_22_60 = ((a[21] & digit[1])) ^ ((a[20] & digit[2])) ^ ((a[19] & digit[3]));
  assign c_1_22_60 = (((a[21] & digit[1])) & ((a[20] & digit[2]))) | (((a[21] & digit[1])) & ((a[19] & digit[3]))) | (((a[20] & digit[2])) & ((a[19] & digit[3])));
  wire s_1_22_61, c_1_22_61;
  assign s_1_22_61 = ((a[18] & digit[4])) ^ ((a[17] & digit[5])) ^ ((a[16] & digit[6]));
  assign c_1_22_61 = (((a[18] & digit[4])) & ((a[17] & digit[5]))) | (((a[18] & digit[4])) & ((a[16] & digit[6]))) | (((a[17] & digit[5])) & ((a[16] & digit[6])));
  wire s_1_23_62, c_1_23_62;
  assign s_1_23_62 = (s[23]) ^ (c[23]) ^ ((a[23] & digit[0]));
  assign c_1_23_62 = ((s[23]) & (c[23])) | ((s[23]) & ((a[23] & digit[0]))) | ((c[23]) & ((a[23] & digit[0])));
  wire s_1_23_63, c_1_23_63;
  assign s_1_23_63 = ((a[22] & digit[1])) ^ ((a[21] & digit[2])) ^ ((a[20] & digit[3]));
  assign c_1_23_63 = (((a[22] & digit[1])) & ((a[21] & digit[2]))) | (((a[22] & digit[1])) & ((a[20] & digit[3]))) | (((a[21] & digit[2])) & ((a[20] & digit[3])));
  wire s_1_23_64, c_1_23_64;
  assign s_1_23_64 = ((a[19] & digit[4])) ^ ((a[18] & digit[5])) ^ ((a[17] & digit[6]));
  assign c_1_23_64 = (((a[19] & digit[4])) & ((a[18] & digit[5]))) | (((a[19] & digit[4])) & ((a[17] & digit[6]))) | (((a[18] & digit[5])) & ((a[17] & digit[6])));
  wire s_1_24_65, c_1_24_65;
  assign s_1_24_65 = (s[24]) ^ (c[24]) ^ ((a[24] & digit[0]));
  assign c_1_24_65 = ((s[24]) & (c[24])) | ((s[24]) & ((a[24] & digit[0]))) | ((c[24]) & ((a[24] & digit[0])));
  wire s_1_24_66, c_1_24_66;
  assign s_1_24_66 = ((a[23] & digit[1])) ^ ((a[22] & digit[2])) ^ ((a[21] & digit[3]));
  assign c_1_24_66 = (((a[23] & digit[1])) & ((a[22] & digit[2]))) | (((a[23] & digit[1])) & ((a[21] & digit[3]))) | (((a[22] & digit[2])) & ((a[21] & digit[3])));
  wire s_1_24_67, c_1_24_67;
  assign s_1_24_67 = ((a[20] & digit[4])) ^ ((a[19] & digit[5])) ^ ((a[18] & digit[6]));
  assign c_1_24_67 = (((a[20] & digit[4])) & ((a[19] & digit[5]))) | (((a[20] & digit[4])) & ((a[18] & digit[6]))) | (((a[19] & digit[5])) & ((a[18] & digit[6])));
  wire s_1_25_68, c_1_25_68;
  assign s_1_25_68 = (s[25]) ^ (c[25]) ^ ((a[25] & digit[0]));
  assign c_1_25_68 = ((s[25]) & (c[25])) | ((s[25]) & ((a[25] & digit[0]))) | ((c[25]) & ((a[25] & digit[0])));
  wire s_1_25_69, c_1_25_69;
  assign s_1_25_69 = ((a[24] & digit[1])) ^ ((a[23] & digit[2])) ^ ((a[22] & digit[3]));
  assign c_1_25_69 = (((a[24] & digit[1])) & ((a[23] & digit[2]))) | (((a[24] & digit[1])) & ((a[22] & digit[3]))) | (((a[23] & digit[2])) & ((a[22] & digit[3])));
  wire s_1_25_70, c_1_25_70;
  assign s_1_25_70 = ((a[21] & digit[4])) ^ ((a[20] & digit[5])) ^ ((a[19] & digit[6]));
  assign c_1_25_70 = (((a[21] & digit[4])) & ((a[20] & digit[5]))) | (((a[21] & digit[4])) & ((a[19] & digit[6]))) | (((a[20] & digit[5])) & ((a[19] & digit[6])));
  wire s_1_26_71, c_1_26_71;
  assign s_1_26_71 = (s[26]) ^ (c[26]) ^ ((a[26] & digit[0]));
  assign c_1_26_71 = ((s[26]) & (c[26])) | ((s[26]) & ((a[26] & digit[0]))) | ((c[26]) & ((a[26] & digit[0])));
  wire s_1_26_72, c_1_26_72;
  assign s_1_26_72 = ((a[25] & digit[1])) ^ ((a[24] & digit[2])) ^ ((a[23] & digit[3]));
  assign c_1_26_72 = (((a[25] & digit[1])) & ((a[24] & digit[2]))) | (((a[25] & digit[1])) & ((a[23] & digit[3]))) | (((a[24] & digit[2])) & ((a[23] & digit[3])));
  wire s_1_26_73, c_1_26_73;
  assign s_1_26_73 = ((a[22] & digit[4])) ^ ((a[21] & digit[5])) ^ ((a[20] & digit[6]));
  assign c_1_26_73 = (((a[22] & digit[4])) & ((a[21] & digit[5]))) | (((a[22] & digit[4])) & ((a[20] & digit[6]))) | (((a[21] & digit[5])) & ((a[20] & digit[6])));
  wire s_1_27_74, c_1_27_74;
  assign s_1_27_74 = (s[27]) ^ (c[27]) ^ ((a[27] & digit[0]));
  assign c_1_27_74 = ((s[27]) & (c[27])) | ((s[27]) & ((a[27] & digit[0]))) | ((c[27]) & ((a[27] & digit[0])));
  wire s_1_27_75, c_1_27_75;
  assign s_1_27_75 = ((a[26] & digit[1])) ^ ((a[25] & digit[2])) ^ ((a[24] & digit[3]));
  assign c_1_27_75 = (((a[26] & digit[1])) & ((a[25] & digit[2]))) | (((a[26] & digit[1])) & ((a[24] & digit[3]))) | (((a[25] & digit[2])) & ((a[24] & digit[3])));
  wire s_1_27_76, c_1_27_76;
  assign s_1_27_76 = ((a[23] & digit[4])) ^ ((a[22] & digit[5])) ^ ((a[21] & digit[6]));
  assign c_1_27_76 = (((a[23] & digit[4])) & ((a[22] & digit[5]))) | (((a[23] & digit[4])) & ((a[21] & digit[6]))) | (((a[22] & digit[5])) & ((a[21] & digit[6])));
  wire s_1_28_77, c_1_28_77;
  assign s_1_28_77 = (s[28]) ^ (c[28]) ^ ((a[28] & digit[0]));
  assign c_1_28_77 = ((s[28]) & (c[28])) | ((s[28]) & ((a[28] & digit[0]))) | ((c[28]) & ((a[28] & digit[0])));
  wire s_1_28_78, c_1_28_78;
  assign s_1_28_78 = ((a[27] & digit[1])) ^ ((a[26] & digit[2])) ^ ((a[25] & digit[3]));
  assign c_1_28_78 = (((a[27] & digit[1])) & ((a[26] & digit[2]))) | (((a[27] & digit[1])) & ((a[25] & digit[3]))) | (((a[26] & digit[2])) & ((a[25] & digit[3])));
  wire s_1_28_79, c_1_28_79;
  assign s_1_28_79 = ((a[24] & digit[4])) ^ ((a[23] & digit[5])) ^ ((a[22] & digit[6]));
  assign c_1_28_79 = (((a[24] & digit[4])) & ((a[23] & digit[5]))) | (((a[24] & digit[4])) & ((a[22] & digit[6]))) | (((a[23] & digit[5])) & ((a[22] & digit[6])));
  wire s_1_29_80, c_1_29_80;
  assign s_1_29_80 = (s[29]) ^ (c[29]) ^ ((a[29] & digit[0]));
  assign c_1_29_80 = ((s[29]) & (c[29])) | ((s[29]) & ((a[29] & digit[0]))) | ((c[29]) & ((a[29] & digit[0])));
  wire s_1_29_81, c_1_29_81;
  assign s_1_29_81 = ((a[28] & digit[1])) ^ ((a[27] & digit[2])) ^ ((a[26] & digit[3]));
  assign c_1_29_81 = (((a[28] & digit[1])) & ((a[27] & digit[2]))) | (((a[28] & digit[1])) & ((a[26] & digit[3]))) | (((a[27] & digit[2])) & ((a[26] & digit[3])));
  wire s_1_29_82, c_1_29_82;
  assign s_1_29_82 = ((a[25] & digit[4])) ^ ((a[24] & digit[5])) ^ ((a[23] & digit[6]));
  assign c_1_29_82 = (((a[25] & digit[4])) & ((a[24] & digit[5]))) | (((a[25] & digit[4])) & ((a[23] & digit[6]))) | (((a[24] & digit[5])) & ((a[23] & digit[6])));
  wire s_1_30_83, c_1_30_83;
  assign s_1_30_83 = (s[30]) ^ (c[30]) ^ ((a[30] & digit[0]));
  assign c_1_30_83 = ((s[30]) & (c[30])) | ((s[30]) & ((a[30] & digit[0]))) | ((c[30]) & ((a[30] & digit[0])));
  wire s_1_30_84, c_1_30_84;
  assign s_1_30_84 = ((a[29] & digit[1])) ^ ((a[28] & digit[2])) ^ ((a[27] & digit[3]));
  assign c_1_30_84 = (((a[29] & digit[1])) & ((a[28] & digit[2]))) | (((a[29] & digit[1])) & ((a[27] & digit[3]))) | (((a[28] & digit[2])) & ((a[27] & digit[3])));
  wire s_1_30_85, c_1_30_85;
  assign s_1_30_85 = ((a[26] & digit[4])) ^ ((a[25] & digit[5])) ^ ((a[24] & digit[6]));
  assign c_1_30_85 = (((a[26] & digit[4])) & ((a[25] & digit[5]))) | (((a[26] & digit[4])) & ((a[24] & digit[6]))) | (((a[25] & digit[5])) & ((a[24] & digit[6])));
  wire s_1_31_86, c_1_31_86;
  assign s_1_31_86 = (s[31]) ^ (c[31]) ^ ((a[31] & digit[0]));
  assign c_1_31_86 = ((s[31]) & (c[31])) | ((s[31]) & ((a[31] & digit[0]))) | ((c[31]) & ((a[31] & digit[0])));
  wire s_1_31_87, c_1_31_87;
  assign s_1_31_87 = ((a[30] & digit[1])) ^ ((a[29] & digit[2])) ^ ((a[28] & digit[3]));
  assign c_1_31_87 = (((a[30] & digit[1])) & ((a[29] & digit[2]))) | (((a[30] & digit[1])) & ((a[28] & digit[3]))) | (((a[29] & digit[2])) & ((a[28] & digit[3])));
  wire s_1_31_88, c_1_31_88;
  assign s_1_31_88 = ((a[27] & digit[4])) ^ ((a[26] & digit[5])) ^ ((a[25] & digit[6]));
  assign c_1_31_88 = (((a[27] & digit[4])) & ((a[26] & digit[5]))) | (((a[27] & digit[4])) & ((a[25] & digit[6]))) | (((a[26] & digit[5])) & ((a[25] & digit[6])));
  wire s_1_32_89, c_1_32_89;
  assign s_1_32_89 = ((a[31] & digit[1])) ^ ((a[30] & digit[2])) ^ ((a[29] & digit[3]));
  assign c_1_32_89 = (((a[31] & digit[1])) & ((a[30] & digit[2]))) | (((a[31] & digit[1])) & ((a[29] & digit[3]))) | (((a[30] & digit[2])) & ((a[29] & digit[3])));
  wire s_1_32_90, c_1_32_90;
  assign s_1_32_90 = ((a[28] & digit[4])) ^ ((a[27] & digit[5])) ^ ((a[26] & digit[6]));
  assign c_1_32_90 = (((a[28] & digit[4])) & ((a[27] & digit[5]))) | (((a[28] & digit[4])) & ((a[26] & digit[6]))) | (((a[27] & digit[5])) & ((a[26] & digit[6])));
  wire s_1_33_91, c_1_33_91;
  assign s_1_33_91 = ((a[31] & digit[2])) ^ ((a[30] & digit[3])) ^ ((a[29] & digit[4]));
  assign c_1_33_91 = (((a[31] & digit[2])) & ((a[30] & digit[3]))) | (((a[31] & digit[2])) & ((a[29] & digit[4]))) | (((a[30] & digit[3])) & ((a[29] & digit[4])));
  wire s_1_33_92, c_1_33_92;
  assign s_1_33_92 = ((a[28] & digit[5])) ^ ((a[27] & digit[6])) ^ ((a[26] & digit[7]));
  assign c_1_33_92 = (((a[28] & digit[5])) & ((a[27] & digit[6]))) | (((a[28] & digit[5])) & ((a[26] & digit[7]))) | (((a[27] & digit[6])) & ((a[26] & digit[7])));
  wire s_1_34_93, c_1_34_93;
  assign s_1_34_93 = ((a[31] & digit[3])) ^ ((a[30] & digit[4])) ^ ((a[29] & digit[5]));
  assign c_1_34_93 = (((a[31] & digit[3])) & ((a[30] & digit[4]))) | (((a[31] & digit[3])) & ((a[29] & digit[5]))) | (((a[30] & digit[4])) & ((a[29] & digit[5])));
  wire s_1_34_94, c_1_34_94;
  assign s_1_34_94 = ((a[28] & digit[6])) ^ ((a[27] & digit[7]));
  assign c_1_34_94 = ((a[28] & digit[6])) & ((a[27] & digit[7]));
  wire s_1_35_95, c_1_35_95;
  assign s_1_35_95 = ((a[31] & digit[4])) ^ ((a[30] & digit[5])) ^ ((a[29] & digit[6]));
  assign c_1_35_95 = (((a[31] & digit[4])) & ((a[30] & digit[5]))) | (((a[31] & digit[4])) & ((a[29] & digit[6]))) | (((a[30] & digit[5])) & ((a[29] & digit[6])));
  wire s_1_36_96, c_1_36_96;
  assign s_1_36_96 = ((a[31] & digit[5])) ^ ((a[30] & digit[6])) ^ ((a[29] & digit[7]));
  assign c_1_36_96 = (((a[31] & digit[5])) & ((a[30] & digit[6]))) | (((a[31] & digit[5])) & ((a[29] & digit[7]))) | (((a[30] & digit[6])) & ((a[29] & digit[7])));
  wire s_1_37_97, c_1_37_97;
  assign s_1_37_97 = ((a[31] & digit[6])) ^ ((a[30] & digit[7]));
  assign c_1_37_97 = ((a[31] & digit[6])) & ((a[30] & digit[7]));
  wire s_2_1_98, c_2_1_98;
  assign s_2_1_98 = (c_1_0_0) ^ (s_1_1_1) ^ ((a[0] & digit[1]));
  assign c_2_1_98 = ((c_1_0_0) & (s_1_1_1)) | ((c_1_0_0) & ((a[0] & digit[1]))) | ((s_1_1_1) & ((a[0] & digit[1])));
  wire s_2_2_99, c_2_2_99;
  assign s_2_2_99 = (c_1_1_1) ^ (s_1_2_2) ^ (s_1_2_3);
  assign c_2_2_99 = ((c_1_1_1) & (s_1_2_2)) | ((c_1_1_1) & (s_1_2_3)) | ((s_1_2_2) & (s_1_2_3));
  wire s_2_3_100, c_2_3_100;
  assign s_2_3_100 = (c_1_2_2) ^ (c_1_2_3) ^ (s_1_3_4);
  assign c_2_3_100 = ((c_1_2_2) & (c_1_2_3)) | ((c_1_2_2) & (s_1_3_4)) | ((c_1_2_3) & (s_1_3_4));
  wire s_2_4_101, c_2_4_101;
  assign s_2_4_101 = (c_1_3_4) ^ (c_1_3_5) ^ (s_1_4_6);
  assign c_2_4_101 = ((c_1_3_4) & (c_1_3_5)) | ((c_1_3_4) & (s_1_4_6)) | ((c_1_3_5) & (s_1_4_6));
  wire s_2_4_102, c_2_4_102;
  assign s_2_4_102 = (s_1_4_7) ^ ((a[0] & digit[4]));
  assign c_2_4_102 = (s_1_4_7) & ((a[0] & digit[4]));
  wire s_2_5_103, c_2_5_103;
  assign s_2_5_103 = (c_1_4_6) ^ (c_1_4_7) ^ (s_1_5_8);
  assign c_2_5_103 = ((c_1_4_6) & (c_1_4_7)) | ((c_1_4_6) & (s_1_5_8)) | ((c_1_4_7) & (s_1_5_8));
  wire s_2_5_104, c_2_5_104;
  assign s_2_5_104 = (s_1_5_9) ^ (s_1_5_10);
  assign c_2_5_104 = (s_1_5_9) & (s_1_5_10);
  wire s_2_6_105, c_2_6_105;
  assign s_2_6_105 = (c_1_5_8) ^ (c_1_5_9) ^ (c_1_5_10);
  assign c_2_6_105 = ((c_1_5_8) & (c_1_5_9)) | ((c_1_5_8) & (c_1_5_10)) | ((c_1_5_9) & (c_1_5_10));
  wire s_2_6_106, c_2_6_106;
  assign s_2_6_106 = (s_1_6_11) ^ (s_1_6_12) ^ (s_1_6_13);
  assign c_2_6_106 = ((s_1_6_11) & (s_1_6_12)) | ((s_1_6_11) & (s_1_6_13)) | ((s_1_6_12) & (s_1_6_13));
  wire s_2_7_107, c_2_7_107;
  assign s_2_7_107 = (c_1_6_11) ^ (c_1_6_12) ^ (c_1_6_13);
  assign c_2_7_107 = ((c_1_6_11) & (c_1_6_12)) | ((c_1_6_11) & (c_1_6_13)) | ((c_1_6_12) & (c_1_6_13));
  wire s_2_7_108, c_2_7_108;
  assign s_2_7_108 = (s_1_7_14) ^ (s_1_7_15) ^ (s_1_7_16);
  assign c_2_7_108 = ((s_1_7_14) & (s_1_7_15)) | ((s_1_7_14) & (s_1_7_16)) | ((s_1_7_15) & (s_1_7_16));
  wire s_2_8_109, c_2_8_109;
  assign s_2_8_109 = (c_1_7_14) ^ (c_1_7_15) ^ (c_1_7_16);
  assign c_2_8_109 = ((c_1_7_14) & (c_1_7_15)) | ((c_1_7_14) & (c_1_7_16)) | ((c_1_7_15) & (c_1_7_16));
  wire s_2_8_110, c_2_8_110;
  assign s_2_8_110 = (s_1_8_17) ^ (s_1_8_18) ^ (s_1_8_19);
  assign c_2_8_110 = ((s_1_8_17) & (s_1_8_18)) | ((s_1_8_17) & (s_1_8_19)) | ((s_1_8_18) & (s_1_8_19));
  wire s_2_9_111, c_2_9_111;
  assign s_2_9_111 = (c_1_8_17) ^ (c_1_8_18) ^ (c_1_8_19);
  assign c_2_9_111 = ((c_1_8_17) & (c_1_8_18)) | ((c_1_8_17) & (c_1_8_19)) | ((c_1_8_18) & (c_1_8_19));
  wire s_2_9_112, c_2_9_112;
  assign s_2_9_112 = (s_1_9_20) ^ (s_1_9_21) ^ (s_1_9_22);
  assign c_2_9_112 = ((s_1_9_20) & (s_1_9_21)) | ((s_1_9_20) & (s_1_9_22)) | ((s_1_9_21) & (s_1_9_22));
  wire s_2_10_113, c_2_10_113;
  assign s_2_10_113 = (c_1_9_20) ^ (c_1_9_21) ^ (c_1_9_22);
  assign c_2_10_113 = ((c_1_9_20) & (c_1_9_21)) | ((c_1_9_20) & (c_1_9_22)) | ((c_1_9_21) & (c_1_9_22));
  wire s_2_10_114, c_2_10_114;
  assign s_2_10_114 = (s_1_10_23) ^ (s_1_10_24) ^ (s_1_10_25);
  assign c_2_10_114 = ((s_1_10_23) & (s_1_10_24)) | ((s_1_10_23) & (s_1_10_25)) | ((s_1_10_24) & (s_1_10_25));
  wire s_2_11_115, c_2_11_115;
  assign s_2_11_115 = (c_1_10_23) ^ (c_1_10_24) ^ (c_1_10_25);
  assign c_2_11_115 = ((c_1_10_23) & (c_1_10_24)) | ((c_1_10_23) & (c_1_10_25)) | ((c_1_10_24) & (c_1_10_25));
  wire s_2_11_116, c_2_11_116;
  assign s_2_11_116 = (s_1_11_26) ^ (s_1_11_27) ^ (s_1_11_28);
  assign c_2_11_116 = ((s_1_11_26) & (s_1_11_27)) | ((s_1_11_26) & (s_1_11_28)) | ((s_1_11_27) & (s_1_11_28));
  wire s_2_12_117, c_2_12_117;
  assign s_2_12_117 = (c_1_11_26) ^ (c_1_11_27) ^ (c_1_11_28);
  assign c_2_12_117 = ((c_1_11_26) & (c_1_11_27)) | ((c_1_11_26) & (c_1_11_28)) | ((c_1_11_27) & (c_1_11_28));
  wire s_2_12_118, c_2_12_118;
  assign s_2_12_118 = (s_1_12_29) ^ (s_1_12_30) ^ (s_1_12_31);
  assign c_2_12_118 = ((s_1_12_29) & (s_1_12_30)) | ((s_1_12_29) & (s_1_12_31)) | ((s_1_12_30) & (s_1_12_31));
  wire s_2_13_119, c_2_13_119;
  assign s_2_13_119 = (c_1_12_29) ^ (c_1_12_30) ^ (c_1_12_31);
  assign c_2_13_119 = ((c_1_12_29) & (c_1_12_30)) | ((c_1_12_29) & (c_1_12_31)) | ((c_1_12_30) & (c_1_12_31));
  wire s_2_13_120, c_2_13_120;
  assign s_2_13_120 = (s_1_13_32) ^ (s_1_13_33) ^ (s_1_13_34);
  assign c_2_13_120 = ((s_1_13_32) & (s_1_13_33)) | ((s_1_13_32) & (s_1_13_34)) | ((s_1_13_33) & (s_1_13_34));
  wire s_2_14_121, c_2_14_121;
  assign s_2_14_121 = (c_1_13_32) ^ (c_1_13_33) ^ (c_1_13_34);
  assign c_2_14_121 = ((c_1_13_32) & (c_1_13_33)) | ((c_1_13_32) & (c_1_13_34)) | ((c_1_13_33) & (c_1_13_34));
  wire s_2_14_122, c_2_14_122;
  assign s_2_14_122 = (s_1_14_35) ^ (s_1_14_36) ^ (s_1_14_37);
  assign c_2_14_122 = ((s_1_14_35) & (s_1_14_36)) | ((s_1_14_35) & (s_1_14_37)) | ((s_1_14_36) & (s_1_14_37));
  wire s_2_15_123, c_2_15_123;
  assign s_2_15_123 = (c_1_14_35) ^ (c_1_14_36) ^ (c_1_14_37);
  assign c_2_15_123 = ((c_1_14_35) & (c_1_14_36)) | ((c_1_14_35) & (c_1_14_37)) | ((c_1_14_36) & (c_1_14_37));
  wire s_2_15_124, c_2_15_124;
  assign s_2_15_124 = (s_1_15_38) ^ (s_1_15_39) ^ (s_1_15_40);
  assign c_2_15_124 = ((s_1_15_38) & (s_1_15_39)) | ((s_1_15_38) & (s_1_15_40)) | ((s_1_15_39) & (s_1_15_40));
  wire s_2_16_125, c_2_16_125;
  assign s_2_16_125 = (c_1_15_38) ^ (c_1_15_39) ^ (c_1_15_40);
  assign c_2_16_125 = ((c_1_15_38) & (c_1_15_39)) | ((c_1_15_38) & (c_1_15_40)) | ((c_1_15_39) & (c_1_15_40));
  wire s_2_16_126, c_2_16_126;
  assign s_2_16_126 = (s_1_16_41) ^ (s_1_16_42) ^ (s_1_16_43);
  assign c_2_16_126 = ((s_1_16_41) & (s_1_16_42)) | ((s_1_16_41) & (s_1_16_43)) | ((s_1_16_42) & (s_1_16_43));
  wire s_2_17_127, c_2_17_127;
  assign s_2_17_127 = (c_1_16_41) ^ (c_1_16_42) ^ (c_1_16_43);
  assign c_2_17_127 = ((c_1_16_41) & (c_1_16_42)) | ((c_1_16_41) & (c_1_16_43)) | ((c_1_16_42) & (c_1_16_43));
  wire s_2_17_128, c_2_17_128;
  assign s_2_17_128 = (s_1_17_44) ^ (s_1_17_45) ^ (s_1_17_46);
  assign c_2_17_128 = ((s_1_17_44) & (s_1_17_45)) | ((s_1_17_44) & (s_1_17_46)) | ((s_1_17_45) & (s_1_17_46));
  wire s_2_18_129, c_2_18_129;
  assign s_2_18_129 = (c_1_17_44) ^ (c_1_17_45) ^ (c_1_17_46);
  assign c_2_18_129 = ((c_1_17_44) & (c_1_17_45)) | ((c_1_17_44) & (c_1_17_46)) | ((c_1_17_45) & (c_1_17_46));
  wire s_2_18_130, c_2_18_130;
  assign s_2_18_130 = (s_1_18_47) ^ (s_1_18_48) ^ (s_1_18_49);
  assign c_2_18_130 = ((s_1_18_47) & (s_1_18_48)) | ((s_1_18_47) & (s_1_18_49)) | ((s_1_18_48) & (s_1_18_49));
  wire s_2_19_131, c_2_19_131;
  assign s_2_19_131 = (c_1_18_47) ^ (c_1_18_48) ^ (c_1_18_49);
  assign c_2_19_131 = ((c_1_18_47) & (c_1_18_48)) | ((c_1_18_47) & (c_1_18_49)) | ((c_1_18_48) & (c_1_18_49));
  wire s_2_19_132, c_2_19_132;
  assign s_2_19_132 = (s_1_19_50) ^ (s_1_19_51) ^ (s_1_19_52);
  assign c_2_19_132 = ((s_1_19_50) & (s_1_19_51)) | ((s_1_19_50) & (s_1_19_52)) | ((s_1_19_51) & (s_1_19_52));
  wire s_2_20_133, c_2_20_133;
  assign s_2_20_133 = (c_1_19_50) ^ (c_1_19_51) ^ (c_1_19_52);
  assign c_2_20_133 = ((c_1_19_50) & (c_1_19_51)) | ((c_1_19_50) & (c_1_19_52)) | ((c_1_19_51) & (c_1_19_52));
  wire s_2_20_134, c_2_20_134;
  assign s_2_20_134 = (s_1_20_53) ^ (s_1_20_54) ^ (s_1_20_55);
  assign c_2_20_134 = ((s_1_20_53) & (s_1_20_54)) | ((s_1_20_53) & (s_1_20_55)) | ((s_1_20_54) & (s_1_20_55));
  wire s_2_21_135, c_2_21_135;
  assign s_2_21_135 = (c_1_20_53) ^ (c_1_20_54) ^ (c_1_20_55);
  assign c_2_21_135 = ((c_1_20_53) & (c_1_20_54)) | ((c_1_20_53) & (c_1_20_55)) | ((c_1_20_54) & (c_1_20_55));
  wire s_2_21_136, c_2_21_136;
  assign s_2_21_136 = (s_1_21_56) ^ (s_1_21_57) ^ (s_1_21_58);
  assign c_2_21_136 = ((s_1_21_56) & (s_1_21_57)) | ((s_1_21_56) & (s_1_21_58)) | ((s_1_21_57) & (s_1_21_58));
  wire s_2_22_137, c_2_22_137;
  assign s_2_22_137 = (c_1_21_56) ^ (c_1_21_57) ^ (c_1_21_58);
  assign c_2_22_137 = ((c_1_21_56) & (c_1_21_57)) | ((c_1_21_56) & (c_1_21_58)) | ((c_1_21_57) & (c_1_21_58));
  wire s_2_22_138, c_2_22_138;
  assign s_2_22_138 = (s_1_22_59) ^ (s_1_22_60) ^ (s_1_22_61);
  assign c_2_22_138 = ((s_1_22_59) & (s_1_22_60)) | ((s_1_22_59) & (s_1_22_61)) | ((s_1_22_60) & (s_1_22_61));
  wire s_2_23_139, c_2_23_139;
  assign s_2_23_139 = (c_1_22_59) ^ (c_1_22_60) ^ (c_1_22_61);
  assign c_2_23_139 = ((c_1_22_59) & (c_1_22_60)) | ((c_1_22_59) & (c_1_22_61)) | ((c_1_22_60) & (c_1_22_61));
  wire s_2_23_140, c_2_23_140;
  assign s_2_23_140 = (s_1_23_62) ^ (s_1_23_63) ^ (s_1_23_64);
  assign c_2_23_140 = ((s_1_23_62) & (s_1_23_63)) | ((s_1_23_62) & (s_1_23_64)) | ((s_1_23_63) & (s_1_23_64));
  wire s_2_24_141, c_2_24_141;
  assign s_2_24_141 = (c_1_23_62) ^ (c_1_23_63) ^ (c_1_23_64);
  assign c_2_24_141 = ((c_1_23_62) & (c_1_23_63)) | ((c_1_23_62) & (c_1_23_64)) | ((c_1_23_63) & (c_1_23_64));
  wire s_2_24_142, c_2_24_142;
  assign s_2_24_142 = (s_1_24_65) ^ (s_1_24_66) ^ (s_1_24_67);
  assign c_2_24_142 = ((s_1_24_65) & (s_1_24_66)) | ((s_1_24_65) & (s_1_24_67)) | ((s_1_24_66) & (s_1_24_67));
  wire s_2_25_143, c_2_25_143;
  assign s_2_25_143 = (c_1_24_65) ^ (c_1_24_66) ^ (c_1_24_67);
  assign c_2_25_143 = ((c_1_24_65) & (c_1_24_66)) | ((c_1_24_65) & (c_1_24_67)) | ((c_1_24_66) & (c_1_24_67));
  wire s_2_25_144, c_2_25_144;
  assign s_2_25_144 = (s_1_25_68) ^ (s_1_25_69) ^ (s_1_25_70);
  assign c_2_25_144 = ((s_1_25_68) & (s_1_25_69)) | ((s_1_25_68) & (s_1_25_70)) | ((s_1_25_69) & (s_1_25_70));
  wire s_2_26_145, c_2_26_145;
  assign s_2_26_145 = (c_1_25_68) ^ (c_1_25_69) ^ (c_1_25_70);
  assign c_2_26_145 = ((c_1_25_68) & (c_1_25_69)) | ((c_1_25_68) & (c_1_25_70)) | ((c_1_25_69) & (c_1_25_70));
  wire s_2_26_146, c_2_26_146;
  assign s_2_26_146 = (s_1_26_71) ^ (s_1_26_72) ^ (s_1_26_73);
  assign c_2_26_146 = ((s_1_26_71) & (s_1_26_72)) | ((s_1_26_71) & (s_1_26_73)) | ((s_1_26_72) & (s_1_26_73));
  wire s_2_27_147, c_2_27_147;
  assign s_2_27_147 = (c_1_26_71) ^ (c_1_26_72) ^ (c_1_26_73);
  assign c_2_27_147 = ((c_1_26_71) & (c_1_26_72)) | ((c_1_26_71) & (c_1_26_73)) | ((c_1_26_72) & (c_1_26_73));
  wire s_2_27_148, c_2_27_148;
  assign s_2_27_148 = (s_1_27_74) ^ (s_1_27_75) ^ (s_1_27_76);
  assign c_2_27_148 = ((s_1_27_74) & (s_1_27_75)) | ((s_1_27_74) & (s_1_27_76)) | ((s_1_27_75) & (s_1_27_76));
  wire s_2_28_149, c_2_28_149;
  assign s_2_28_149 = (c_1_27_74) ^ (c_1_27_75) ^ (c_1_27_76);
  assign c_2_28_149 = ((c_1_27_74) & (c_1_27_75)) | ((c_1_27_74) & (c_1_27_76)) | ((c_1_27_75) & (c_1_27_76));
  wire s_2_28_150, c_2_28_150;
  assign s_2_28_150 = (s_1_28_77) ^ (s_1_28_78) ^ (s_1_28_79);
  assign c_2_28_150 = ((s_1_28_77) & (s_1_28_78)) | ((s_1_28_77) & (s_1_28_79)) | ((s_1_28_78) & (s_1_28_79));
  wire s_2_29_151, c_2_29_151;
  assign s_2_29_151 = (c_1_28_77) ^ (c_1_28_78) ^ (c_1_28_79);
  assign c_2_29_151 = ((c_1_28_77) & (c_1_28_78)) | ((c_1_28_77) & (c_1_28_79)) | ((c_1_28_78) & (c_1_28_79));
  wire s_2_29_152, c_2_29_152;
  assign s_2_29_152 = (s_1_29_80) ^ (s_1_29_81) ^ (s_1_29_82);
  assign c_2_29_152 = ((s_1_29_80) & (s_1_29_81)) | ((s_1_29_80) & (s_1_29_82)) | ((s_1_29_81) & (s_1_29_82));
  wire s_2_30_153, c_2_30_153;
  assign s_2_30_153 = (c_1_29_80) ^ (c_1_29_81) ^ (c_1_29_82);
  assign c_2_30_153 = ((c_1_29_80) & (c_1_29_81)) | ((c_1_29_80) & (c_1_29_82)) | ((c_1_29_81) & (c_1_29_82));
  wire s_2_30_154, c_2_30_154;
  assign s_2_30_154 = (s_1_30_83) ^ (s_1_30_84) ^ (s_1_30_85);
  assign c_2_30_154 = ((s_1_30_83) & (s_1_30_84)) | ((s_1_30_83) & (s_1_30_85)) | ((s_1_30_84) & (s_1_30_85));
  wire s_2_31_155, c_2_31_155;
  assign s_2_31_155 = (c_1_30_83) ^ (c_1_30_84) ^ (c_1_30_85);
  assign c_2_31_155 = ((c_1_30_83) & (c_1_30_84)) | ((c_1_30_83) & (c_1_30_85)) | ((c_1_30_84) & (c_1_30_85));
  wire s_2_31_156, c_2_31_156;
  assign s_2_31_156 = (s_1_31_86) ^ (s_1_31_87) ^ (s_1_31_88);
  assign c_2_31_156 = ((s_1_31_86) & (s_1_31_87)) | ((s_1_31_86) & (s_1_31_88)) | ((s_1_31_87) & (s_1_31_88));
  wire s_2_32_157, c_2_32_157;
  assign s_2_32_157 = (c_1_31_86) ^ (c_1_31_87) ^ (c_1_31_88);
  assign c_2_32_157 = ((c_1_31_86) & (c_1_31_87)) | ((c_1_31_86) & (c_1_31_88)) | ((c_1_31_87) & (c_1_31_88));
  wire s_2_32_158, c_2_32_158;
  assign s_2_32_158 = (s_1_32_89) ^ (s_1_32_90) ^ ((a[25] & digit[7]));
  assign c_2_32_158 = ((s_1_32_89) & (s_1_32_90)) | ((s_1_32_89) & ((a[25] & digit[7]))) | ((s_1_32_90) & ((a[25] & digit[7])));
  wire s_2_33_159, c_2_33_159;
  assign s_2_33_159 = (c_1_32_89) ^ (c_1_32_90) ^ (s_1_33_91);
  assign c_2_33_159 = ((c_1_32_89) & (c_1_32_90)) | ((c_1_32_89) & (s_1_33_91)) | ((c_1_32_90) & (s_1_33_91));
  wire s_2_34_160, c_2_34_160;
  assign s_2_34_160 = (c_1_33_91) ^ (c_1_33_92) ^ (s_1_34_93);
  assign c_2_34_160 = ((c_1_33_91) & (c_1_33_92)) | ((c_1_33_91) & (s_1_34_93)) | ((c_1_33_92) & (s_1_34_93));
  wire s_2_35_161, c_2_35_161;
  assign s_2_35_161 = (c_1_34_93) ^ (c_1_34_94) ^ (s_1_35_95);
  assign c_2_35_161 = ((c_1_34_93) & (c_1_34_94)) | ((c_1_34_93) & (s_1_35_95)) | ((c_1_34_94) & (s_1_35_95));
  wire s_2_36_162, c_2_36_162;
  assign s_2_36_162 = (c_1_35_95) ^ (s_1_36_96);
  assign c_2_36_162 = (c_1_35_95) & (s_1_36_96);
  wire s_2_37_163, c_2_37_163;
  assign s_2_37_163 = (c_1_36_96) ^ (s_1_37_97);
  assign c_2_37_163 = (c_1_36_96) & (s_1_37_97);
  wire s_2_38_164, c_2_38_164;
  assign s_2_38_164 = (c_1_37_97) ^ ((a[31] & digit[7]));
  assign c_2_38_164 = (c_1_37_97) & ((a[31] & digit[7]));
  wire s_3_3_165, c_3_3_165;
  assign s_3_3_165 = (c_2_2_99) ^ (s_2_3_100) ^ (s_1_3_5);
  assign c_3_3_165 = ((c_2_2_99) & (s_2_3_100)) | ((c_2_2_99) & (s_1_3_5)) | ((s_2_3_100) & (s_1_3_5));
  wire s_3_4_166, c_3_4_166;
  assign s_3_4_166 = (c_2_3_100) ^ (s_2_4_101) ^ (s_2_4_102);
  assign c_3_4_166 = ((c_2_3_100) & (s_2_4_101)) | ((c_2_3_100) & (s_2_4_102)) | ((s_2_4_101) & (s_2_4_102));
  wire s_3_5_167, c_3_5_167;
  assign s_3_5_167 = (c_2_4_101) ^ (c_2_4_102) ^ (s_2_5_103);
  assign c_3_5_167 = ((c_2_4_101) & (c_2_4_102)) | ((c_2_4_101) & (s_2_5_103)) | ((c_2_4_102) & (s_2_5_103));
  wire s_3_6_168, c_3_6_168;
  assign s_3_6_168 = (c_2_5_103) ^ (c_2_5_104) ^ (s_2_6_105);
  assign c_3_6_168 = ((c_2_5_103) & (c_2_5_104)) | ((c_2_5_103) & (s_2_6_105)) | ((c_2_5_104) & (s_2_6_105));
  wire s_3_7_169, c_3_7_169;
  assign s_3_7_169 = (c_2_6_105) ^ (c_2_6_106) ^ (s_2_7_107);
  assign c_3_7_169 = ((c_2_6_105) & (c_2_6_106)) | ((c_2_6_105) & (s_2_7_107)) | ((c_2_6_106) & (s_2_7_107));
  wire s_3_7_170, c_3_7_170;
  assign s_3_7_170 = (s_2_7_108) ^ ((a[0] & digit[7]));
  assign c_3_7_170 = (s_2_7_108) & ((a[0] & digit[7]));
  wire s_3_8_171, c_3_8_171;
  assign s_3_8_171 = (c_2_7_107) ^ (c_2_7_108) ^ (s_2_8_109);
  assign c_3_8_171 = ((c_2_7_107) & (c_2_7_108)) | ((c_2_7_107) & (s_2_8_109)) | ((c_2_7_108) & (s_2_8_109));
  wire s_3_8_172, c_3_8_172;
  assign s_3_8_172 = (s_2_8_110) ^ ((a[1] & digit[7]));
  assign c_3_8_172 = (s_2_8_110) & ((a[1] & digit[7]));
  wire s_3_9_173, c_3_9_173;
  assign s_3_9_173 = (c_2_8_109) ^ (c_2_8_110) ^ (s_2_9_111);
  assign c_3_9_173 = ((c_2_8_109) & (c_2_8_110)) | ((c_2_8_109) & (s_2_9_111)) | ((c_2_8_110) & (s_2_9_111));
  wire s_3_9_174, c_3_9_174;
  assign s_3_9_174 = (s_2_9_112) ^ ((a[2] & digit[7]));
  assign c_3_9_174 = (s_2_9_112) & ((a[2] & digit[7]));
  wire s_3_10_175, c_3_10_175;
  assign s_3_10_175 = (c_2_9_111) ^ (c_2_9_112) ^ (s_2_10_113);
  assign c_3_10_175 = ((c_2_9_111) & (c_2_9_112)) | ((c_2_9_111) & (s_2_10_113)) | ((c_2_9_112) & (s_2_10_113));
  wire s_3_10_176, c_3_10_176;
  assign s_3_10_176 = (s_2_10_114) ^ ((a[3] & digit[7]));
  assign c_3_10_176 = (s_2_10_114) & ((a[3] & digit[7]));
  wire s_3_11_177, c_3_11_177;
  assign s_3_11_177 = (c_2_10_113) ^ (c_2_10_114) ^ (s_2_11_115);
  assign c_3_11_177 = ((c_2_10_113) & (c_2_10_114)) | ((c_2_10_113) & (s_2_11_115)) | ((c_2_10_114) & (s_2_11_115));
  wire s_3_11_178, c_3_11_178;
  assign s_3_11_178 = (s_2_11_116) ^ ((a[4] & digit[7]));
  assign c_3_11_178 = (s_2_11_116) & ((a[4] & digit[7]));
  wire s_3_12_179, c_3_12_179;
  assign s_3_12_179 = (c_2_11_115) ^ (c_2_11_116) ^ (s_2_12_117);
  assign c_3_12_179 = ((c_2_11_115) & (c_2_11_116)) | ((c_2_11_115) & (s_2_12_117)) | ((c_2_11_116) & (s_2_12_117));
  wire s_3_12_180, c_3_12_180;
  assign s_3_12_180 = (s_2_12_118) ^ ((a[5] & digit[7]));
  assign c_3_12_180 = (s_2_12_118) & ((a[5] & digit[7]));
  wire s_3_13_181, c_3_13_181;
  assign s_3_13_181 = (c_2_12_117) ^ (c_2_12_118) ^ (s_2_13_119);
  assign c_3_13_181 = ((c_2_12_117) & (c_2_12_118)) | ((c_2_12_117) & (s_2_13_119)) | ((c_2_12_118) & (s_2_13_119));
  wire s_3_13_182, c_3_13_182;
  assign s_3_13_182 = (s_2_13_120) ^ ((a[6] & digit[7]));
  assign c_3_13_182 = (s_2_13_120) & ((a[6] & digit[7]));
  wire s_3_14_183, c_3_14_183;
  assign s_3_14_183 = (c_2_13_119) ^ (c_2_13_120) ^ (s_2_14_121);
  assign c_3_14_183 = ((c_2_13_119) & (c_2_13_120)) | ((c_2_13_119) & (s_2_14_121)) | ((c_2_13_120) & (s_2_14_121));
  wire s_3_14_184, c_3_14_184;
  assign s_3_14_184 = (s_2_14_122) ^ ((a[7] & digit[7]));
  assign c_3_14_184 = (s_2_14_122) & ((a[7] & digit[7]));
  wire s_3_15_185, c_3_15_185;
  assign s_3_15_185 = (c_2_14_121) ^ (c_2_14_122) ^ (s_2_15_123);
  assign c_3_15_185 = ((c_2_14_121) & (c_2_14_122)) | ((c_2_14_121) & (s_2_15_123)) | ((c_2_14_122) & (s_2_15_123));
  wire s_3_15_186, c_3_15_186;
  assign s_3_15_186 = (s_2_15_124) ^ ((a[8] & digit[7]));
  assign c_3_15_186 = (s_2_15_124) & ((a[8] & digit[7]));
  wire s_3_16_187, c_3_16_187;
  assign s_3_16_187 = (c_2_15_123) ^ (c_2_15_124) ^ (s_2_16_125);
  assign c_3_16_187 = ((c_2_15_123) & (c_2_15_124)) | ((c_2_15_123) & (s_2_16_125)) | ((c_2_15_124) & (s_2_16_125));
  wire s_3_16_188, c_3_16_188;
  assign s_3_16_188 = (s_2_16_126) ^ ((a[9] & digit[7]));
  assign c_3_16_188 = (s_2_16_126) & ((a[9] & digit[7]));
  wire s_3_17_189, c_3_17_189;
  assign s_3_17_189 = (c_2_16_125) ^ (c_2_16_126) ^ (s_2_17_127);
  assign c_3_17_189 = ((c_2_16_125) & (c_2_16_126)) | ((c_2_16_125) & (s_2_17_127)) | ((c_2_16_126) & (s_2_17_127));
  wire s_3_17_190, c_3_17_190;
  assign s_3_17_190 = (s_2_17_128) ^ ((a[10] & digit[7]));
  assign c_3_17_190 = (s_2_17_128) & ((a[10] & digit[7]));
  wire s_3_18_191, c_3_18_191;
  assign s_3_18_191 = (c_2_17_127) ^ (c_2_17_128) ^ (s_2_18_129);
  assign c_3_18_191 = ((c_2_17_127) & (c_2_17_128)) | ((c_2_17_127) & (s_2_18_129)) | ((c_2_17_128) & (s_2_18_129));
  wire s_3_18_192, c_3_18_192;
  assign s_3_18_192 = (s_2_18_130) ^ ((a[11] & digit[7]));
  assign c_3_18_192 = (s_2_18_130) & ((a[11] & digit[7]));
  wire s_3_19_193, c_3_19_193;
  assign s_3_19_193 = (c_2_18_129) ^ (c_2_18_130) ^ (s_2_19_131);
  assign c_3_19_193 = ((c_2_18_129) & (c_2_18_130)) | ((c_2_18_129) & (s_2_19_131)) | ((c_2_18_130) & (s_2_19_131));
  wire s_3_19_194, c_3_19_194;
  assign s_3_19_194 = (s_2_19_132) ^ ((a[12] & digit[7]));
  assign c_3_19_194 = (s_2_19_132) & ((a[12] & digit[7]));
  wire s_3_20_195, c_3_20_195;
  assign s_3_20_195 = (c_2_19_131) ^ (c_2_19_132) ^ (s_2_20_133);
  assign c_3_20_195 = ((c_2_19_131) & (c_2_19_132)) | ((c_2_19_131) & (s_2_20_133)) | ((c_2_19_132) & (s_2_20_133));
  wire s_3_20_196, c_3_20_196;
  assign s_3_20_196 = (s_2_20_134) ^ ((a[13] & digit[7]));
  assign c_3_20_196 = (s_2_20_134) & ((a[13] & digit[7]));
  wire s_3_21_197, c_3_21_197;
  assign s_3_21_197 = (c_2_20_133) ^ (c_2_20_134) ^ (s_2_21_135);
  assign c_3_21_197 = ((c_2_20_133) & (c_2_20_134)) | ((c_2_20_133) & (s_2_21_135)) | ((c_2_20_134) & (s_2_21_135));
  wire s_3_21_198, c_3_21_198;
  assign s_3_21_198 = (s_2_21_136) ^ ((a[14] & digit[7]));
  assign c_3_21_198 = (s_2_21_136) & ((a[14] & digit[7]));
  wire s_3_22_199, c_3_22_199;
  assign s_3_22_199 = (c_2_21_135) ^ (c_2_21_136) ^ (s_2_22_137);
  assign c_3_22_199 = ((c_2_21_135) & (c_2_21_136)) | ((c_2_21_135) & (s_2_22_137)) | ((c_2_21_136) & (s_2_22_137));
  wire s_3_22_200, c_3_22_200;
  assign s_3_22_200 = (s_2_22_138) ^ ((a[15] & digit[7]));
  assign c_3_22_200 = (s_2_22_138) & ((a[15] & digit[7]));
  wire s_3_23_201, c_3_23_201;
  assign s_3_23_201 = (c_2_22_137) ^ (c_2_22_138) ^ (s_2_23_139);
  assign c_3_23_201 = ((c_2_22_137) & (c_2_22_138)) | ((c_2_22_137) & (s_2_23_139)) | ((c_2_22_138) & (s_2_23_139));
  wire s_3_23_202, c_3_23_202;
  assign s_3_23_202 = (s_2_23_140) ^ ((a[16] & digit[7]));
  assign c_3_23_202 = (s_2_23_140) & ((a[16] & digit[7]));
  wire s_3_24_203, c_3_24_203;
  assign s_3_24_203 = (c_2_23_139) ^ (c_2_23_140) ^ (s_2_24_141);
  assign c_3_24_203 = ((c_2_23_139) & (c_2_23_140)) | ((c_2_23_139) & (s_2_24_141)) | ((c_2_23_140) & (s_2_24_141));
  wire s_3_24_204, c_3_24_204;
  assign s_3_24_204 = (s_2_24_142) ^ ((a[17] & digit[7]));
  assign c_3_24_204 = (s_2_24_142) & ((a[17] & digit[7]));
  wire s_3_25_205, c_3_25_205;
  assign s_3_25_205 = (c_2_24_141) ^ (c_2_24_142) ^ (s_2_25_143);
  assign c_3_25_205 = ((c_2_24_141) & (c_2_24_142)) | ((c_2_24_141) & (s_2_25_143)) | ((c_2_24_142) & (s_2_25_143));
  wire s_3_25_206, c_3_25_206;
  assign s_3_25_206 = (s_2_25_144) ^ ((a[18] & digit[7]));
  assign c_3_25_206 = (s_2_25_144) & ((a[18] & digit[7]));
  wire s_3_26_207, c_3_26_207;
  assign s_3_26_207 = (c_2_25_143) ^ (c_2_25_144) ^ (s_2_26_145);
  assign c_3_26_207 = ((c_2_25_143) & (c_2_25_144)) | ((c_2_25_143) & (s_2_26_145)) | ((c_2_25_144) & (s_2_26_145));
  wire s_3_26_208, c_3_26_208;
  assign s_3_26_208 = (s_2_26_146) ^ ((a[19] & digit[7]));
  assign c_3_26_208 = (s_2_26_146) & ((a[19] & digit[7]));
  wire s_3_27_209, c_3_27_209;
  assign s_3_27_209 = (c_2_26_145) ^ (c_2_26_146) ^ (s_2_27_147);
  assign c_3_27_209 = ((c_2_26_145) & (c_2_26_146)) | ((c_2_26_145) & (s_2_27_147)) | ((c_2_26_146) & (s_2_27_147));
  wire s_3_27_210, c_3_27_210;
  assign s_3_27_210 = (s_2_27_148) ^ ((a[20] & digit[7]));
  assign c_3_27_210 = (s_2_27_148) & ((a[20] & digit[7]));
  wire s_3_28_211, c_3_28_211;
  assign s_3_28_211 = (c_2_27_147) ^ (c_2_27_148) ^ (s_2_28_149);
  assign c_3_28_211 = ((c_2_27_147) & (c_2_27_148)) | ((c_2_27_147) & (s_2_28_149)) | ((c_2_27_148) & (s_2_28_149));
  wire s_3_28_212, c_3_28_212;
  assign s_3_28_212 = (s_2_28_150) ^ ((a[21] & digit[7]));
  assign c_3_28_212 = (s_2_28_150) & ((a[21] & digit[7]));
  wire s_3_29_213, c_3_29_213;
  assign s_3_29_213 = (c_2_28_149) ^ (c_2_28_150) ^ (s_2_29_151);
  assign c_3_29_213 = ((c_2_28_149) & (c_2_28_150)) | ((c_2_28_149) & (s_2_29_151)) | ((c_2_28_150) & (s_2_29_151));
  wire s_3_29_214, c_3_29_214;
  assign s_3_29_214 = (s_2_29_152) ^ ((a[22] & digit[7]));
  assign c_3_29_214 = (s_2_29_152) & ((a[22] & digit[7]));
  wire s_3_30_215, c_3_30_215;
  assign s_3_30_215 = (c_2_29_151) ^ (c_2_29_152) ^ (s_2_30_153);
  assign c_3_30_215 = ((c_2_29_151) & (c_2_29_152)) | ((c_2_29_151) & (s_2_30_153)) | ((c_2_29_152) & (s_2_30_153));
  wire s_3_30_216, c_3_30_216;
  assign s_3_30_216 = (s_2_30_154) ^ ((a[23] & digit[7]));
  assign c_3_30_216 = (s_2_30_154) & ((a[23] & digit[7]));
  wire s_3_31_217, c_3_31_217;
  assign s_3_31_217 = (c_2_30_153) ^ (c_2_30_154) ^ (s_2_31_155);
  assign c_3_31_217 = ((c_2_30_153) & (c_2_30_154)) | ((c_2_30_153) & (s_2_31_155)) | ((c_2_30_154) & (s_2_31_155));
  wire s_3_31_218, c_3_31_218;
  assign s_3_31_218 = (s_2_31_156) ^ ((a[24] & digit[7]));
  assign c_3_31_218 = (s_2_31_156) & ((a[24] & digit[7]));
  wire s_3_32_219, c_3_32_219;
  assign s_3_32_219 = (c_2_31_155) ^ (c_2_31_156) ^ (s_2_32_157);
  assign c_3_32_219 = ((c_2_31_155) & (c_2_31_156)) | ((c_2_31_155) & (s_2_32_157)) | ((c_2_31_156) & (s_2_32_157));
  wire s_3_33_220, c_3_33_220;
  assign s_3_33_220 = (c_2_32_157) ^ (c_2_32_158) ^ (s_2_33_159);
  assign c_3_33_220 = ((c_2_32_157) & (c_2_32_158)) | ((c_2_32_157) & (s_2_33_159)) | ((c_2_32_158) & (s_2_33_159));
  wire s_3_34_221, c_3_34_221;
  assign s_3_34_221 = (c_2_33_159) ^ (s_2_34_160) ^ (s_1_34_94);
  assign c_3_34_221 = ((c_2_33_159) & (s_2_34_160)) | ((c_2_33_159) & (s_1_34_94)) | ((s_2_34_160) & (s_1_34_94));
  wire s_3_35_222, c_3_35_222;
  assign s_3_35_222 = (c_2_34_160) ^ (s_2_35_161) ^ ((a[28] & digit[7]));
  assign c_3_35_222 = ((c_2_34_160) & (s_2_35_161)) | ((c_2_34_160) & ((a[28] & digit[7]))) | ((s_2_35_161) & ((a[28] & digit[7])));
  wire s_3_36_223, c_3_36_223;
  assign s_3_36_223 = (c_2_35_161) ^ (s_2_36_162);
  assign c_3_36_223 = (c_2_35_161) & (s_2_36_162);
  wire s_3_37_224, c_3_37_224;
  assign s_3_37_224 = (c_2_36_162) ^ (s_2_37_163);
  assign c_3_37_224 = (c_2_36_162) & (s_2_37_163);
  wire s_3_38_225, c_3_38_225;
  assign s_3_38_225 = (c_2_37_163) ^ (s_2_38_164);
  assign c_3_38_225 = (c_2_37_163) & (s_2_38_164);
  wire s_4_5_226, c_4_5_226;
  assign s_4_5_226 = (c_3_4_166) ^ (s_3_5_167) ^ (s_2_5_104);
  assign c_4_5_226 = ((c_3_4_166) & (s_3_5_167)) | ((c_3_4_166) & (s_2_5_104)) | ((s_3_5_167) & (s_2_5_104));
  wire s_4_6_227, c_4_6_227;
  assign s_4_6_227 = (c_3_5_167) ^ (s_3_6_168) ^ (s_2_6_106);
  assign c_4_6_227 = ((c_3_5_167) & (s_3_6_168)) | ((c_3_5_167) & (s_2_6_106)) | ((s_3_6_168) & (s_2_6_106));
  wire s_4_7_228, c_4_7_228;
  assign s_4_7_228 = (c_3_6_168) ^ (s_3_7_169) ^ (s_3_7_170);
  assign c_4_7_228 = ((c_3_6_168) & (s_3_7_169)) | ((c_3_6_168) & (s_3_7_170)) | ((s_3_7_169) & (s_3_7_170));
  wire s_4_8_229, c_4_8_229;
  assign s_4_8_229 = (c_3_7_169) ^ (c_3_7_170) ^ (s_3_8_171);
  assign c_4_8_229 = ((c_3_7_169) & (c_3_7_170)) | ((c_3_7_169) & (s_3_8_171)) | ((c_3_7_170) & (s_3_8_171));
  wire s_4_9_230, c_4_9_230;
  assign s_4_9_230 = (c_3_8_171) ^ (c_3_8_172) ^ (s_3_9_173);
  assign c_4_9_230 = ((c_3_8_171) & (c_3_8_172)) | ((c_3_8_171) & (s_3_9_173)) | ((c_3_8_172) & (s_3_9_173));
  wire s_4_10_231, c_4_10_231;
  assign s_4_10_231 = (c_3_9_173) ^ (c_3_9_174) ^ (s_3_10_175);
  assign c_4_10_231 = ((c_3_9_173) & (c_3_9_174)) | ((c_3_9_173) & (s_3_10_175)) | ((c_3_9_174) & (s_3_10_175));
  wire s_4_11_232, c_4_11_232;
  assign s_4_11_232 = (c_3_10_175) ^ (c_3_10_176) ^ (s_3_11_177);
  assign c_4_11_232 = ((c_3_10_175) & (c_3_10_176)) | ((c_3_10_175) & (s_3_11_177)) | ((c_3_10_176) & (s_3_11_177));
  wire s_4_12_233, c_4_12_233;
  assign s_4_12_233 = (c_3_11_177) ^ (c_3_11_178) ^ (s_3_12_179);
  assign c_4_12_233 = ((c_3_11_177) & (c_3_11_178)) | ((c_3_11_177) & (s_3_12_179)) | ((c_3_11_178) & (s_3_12_179));
  wire s_4_13_234, c_4_13_234;
  assign s_4_13_234 = (c_3_12_179) ^ (c_3_12_180) ^ (s_3_13_181);
  assign c_4_13_234 = ((c_3_12_179) & (c_3_12_180)) | ((c_3_12_179) & (s_3_13_181)) | ((c_3_12_180) & (s_3_13_181));
  wire s_4_14_235, c_4_14_235;
  assign s_4_14_235 = (c_3_13_181) ^ (c_3_13_182) ^ (s_3_14_183);
  assign c_4_14_235 = ((c_3_13_181) & (c_3_13_182)) | ((c_3_13_181) & (s_3_14_183)) | ((c_3_13_182) & (s_3_14_183));
  wire s_4_15_236, c_4_15_236;
  assign s_4_15_236 = (c_3_14_183) ^ (c_3_14_184) ^ (s_3_15_185);
  assign c_4_15_236 = ((c_3_14_183) & (c_3_14_184)) | ((c_3_14_183) & (s_3_15_185)) | ((c_3_14_184) & (s_3_15_185));
  wire s_4_16_237, c_4_16_237;
  assign s_4_16_237 = (c_3_15_185) ^ (c_3_15_186) ^ (s_3_16_187);
  assign c_4_16_237 = ((c_3_15_185) & (c_3_15_186)) | ((c_3_15_185) & (s_3_16_187)) | ((c_3_15_186) & (s_3_16_187));
  wire s_4_17_238, c_4_17_238;
  assign s_4_17_238 = (c_3_16_187) ^ (c_3_16_188) ^ (s_3_17_189);
  assign c_4_17_238 = ((c_3_16_187) & (c_3_16_188)) | ((c_3_16_187) & (s_3_17_189)) | ((c_3_16_188) & (s_3_17_189));
  wire s_4_18_239, c_4_18_239;
  assign s_4_18_239 = (c_3_17_189) ^ (c_3_17_190) ^ (s_3_18_191);
  assign c_4_18_239 = ((c_3_17_189) & (c_3_17_190)) | ((c_3_17_189) & (s_3_18_191)) | ((c_3_17_190) & (s_3_18_191));
  wire s_4_19_240, c_4_19_240;
  assign s_4_19_240 = (c_3_18_191) ^ (c_3_18_192) ^ (s_3_19_193);
  assign c_4_19_240 = ((c_3_18_191) & (c_3_18_192)) | ((c_3_18_191) & (s_3_19_193)) | ((c_3_18_192) & (s_3_19_193));
  wire s_4_20_241, c_4_20_241;
  assign s_4_20_241 = (c_3_19_193) ^ (c_3_19_194) ^ (s_3_20_195);
  assign c_4_20_241 = ((c_3_19_193) & (c_3_19_194)) | ((c_3_19_193) & (s_3_20_195)) | ((c_3_19_194) & (s_3_20_195));
  wire s_4_21_242, c_4_21_242;
  assign s_4_21_242 = (c_3_20_195) ^ (c_3_20_196) ^ (s_3_21_197);
  assign c_4_21_242 = ((c_3_20_195) & (c_3_20_196)) | ((c_3_20_195) & (s_3_21_197)) | ((c_3_20_196) & (s_3_21_197));
  wire s_4_22_243, c_4_22_243;
  assign s_4_22_243 = (c_3_21_197) ^ (c_3_21_198) ^ (s_3_22_199);
  assign c_4_22_243 = ((c_3_21_197) & (c_3_21_198)) | ((c_3_21_197) & (s_3_22_199)) | ((c_3_21_198) & (s_3_22_199));
  wire s_4_23_244, c_4_23_244;
  assign s_4_23_244 = (c_3_22_199) ^ (c_3_22_200) ^ (s_3_23_201);
  assign c_4_23_244 = ((c_3_22_199) & (c_3_22_200)) | ((c_3_22_199) & (s_3_23_201)) | ((c_3_22_200) & (s_3_23_201));
  wire s_4_24_245, c_4_24_245;
  assign s_4_24_245 = (c_3_23_201) ^ (c_3_23_202) ^ (s_3_24_203);
  assign c_4_24_245 = ((c_3_23_201) & (c_3_23_202)) | ((c_3_23_201) & (s_3_24_203)) | ((c_3_23_202) & (s_3_24_203));
  wire s_4_25_246, c_4_25_246;
  assign s_4_25_246 = (c_3_24_203) ^ (c_3_24_204) ^ (s_3_25_205);
  assign c_4_25_246 = ((c_3_24_203) & (c_3_24_204)) | ((c_3_24_203) & (s_3_25_205)) | ((c_3_24_204) & (s_3_25_205));
  wire s_4_26_247, c_4_26_247;
  assign s_4_26_247 = (c_3_25_205) ^ (c_3_25_206) ^ (s_3_26_207);
  assign c_4_26_247 = ((c_3_25_205) & (c_3_25_206)) | ((c_3_25_205) & (s_3_26_207)) | ((c_3_25_206) & (s_3_26_207));
  wire s_4_27_248, c_4_27_248;
  assign s_4_27_248 = (c_3_26_207) ^ (c_3_26_208) ^ (s_3_27_209);
  assign c_4_27_248 = ((c_3_26_207) & (c_3_26_208)) | ((c_3_26_207) & (s_3_27_209)) | ((c_3_26_208) & (s_3_27_209));
  wire s_4_28_249, c_4_28_249;
  assign s_4_28_249 = (c_3_27_209) ^ (c_3_27_210) ^ (s_3_28_211);
  assign c_4_28_249 = ((c_3_27_209) & (c_3_27_210)) | ((c_3_27_209) & (s_3_28_211)) | ((c_3_27_210) & (s_3_28_211));
  wire s_4_29_250, c_4_29_250;
  assign s_4_29_250 = (c_3_28_211) ^ (c_3_28_212) ^ (s_3_29_213);
  assign c_4_29_250 = ((c_3_28_211) & (c_3_28_212)) | ((c_3_28_211) & (s_3_29_213)) | ((c_3_28_212) & (s_3_29_213));
  wire s_4_30_251, c_4_30_251;
  assign s_4_30_251 = (c_3_29_213) ^ (c_3_29_214) ^ (s_3_30_215);
  assign c_4_30_251 = ((c_3_29_213) & (c_3_29_214)) | ((c_3_29_213) & (s_3_30_215)) | ((c_3_29_214) & (s_3_30_215));
  wire s_4_31_252, c_4_31_252;
  assign s_4_31_252 = (c_3_30_215) ^ (c_3_30_216) ^ (s_3_31_217);
  assign c_4_31_252 = ((c_3_30_215) & (c_3_30_216)) | ((c_3_30_215) & (s_3_31_217)) | ((c_3_30_216) & (s_3_31_217));
  wire s_4_32_253, c_4_32_253;
  assign s_4_32_253 = (c_3_31_217) ^ (c_3_31_218) ^ (s_3_32_219);
  assign c_4_32_253 = ((c_3_31_217) & (c_3_31_218)) | ((c_3_31_217) & (s_3_32_219)) | ((c_3_31_218) & (s_3_32_219));
  wire s_4_33_254, c_4_33_254;
  assign s_4_33_254 = (c_3_32_219) ^ (s_3_33_220) ^ (s_1_33_92);
  assign c_4_33_254 = ((c_3_32_219) & (s_3_33_220)) | ((c_3_32_219) & (s_1_33_92)) | ((s_3_33_220) & (s_1_33_92));
  wire s_4_34_255, c_4_34_255;
  assign s_4_34_255 = (c_3_33_220) ^ (s_3_34_221);
  assign c_4_34_255 = (c_3_33_220) & (s_3_34_221);
  wire s_4_35_256, c_4_35_256;
  assign s_4_35_256 = (c_3_34_221) ^ (s_3_35_222);
  assign c_4_35_256 = (c_3_34_221) & (s_3_35_222);
  wire s_4_36_257, c_4_36_257;
  assign s_4_36_257 = (c_3_35_222) ^ (s_3_36_223);
  assign c_4_36_257 = (c_3_35_222) & (s_3_36_223);
  wire s_4_37_258, c_4_37_258;
  assign s_4_37_258 = (c_3_36_223) ^ (s_3_37_224);
  assign c_4_37_258 = (c_3_36_223) & (s_3_37_224);
  wire s_4_38_259, c_4_38_259;
  assign s_4_38_259 = (c_3_37_224) ^ (s_3_38_225);
  assign c_4_38_259 = (c_3_37_224) & (s_3_38_225);
  wire s_4_39_260, c_4_39_260;
  assign s_4_39_260 = (c_3_38_225) ^ (c_2_38_164);
  assign c_4_39_260 = (c_3_38_225) & (c_2_38_164);
  wire s_5_8_261, c_5_8_261;
  assign s_5_8_261 = (c_4_7_228) ^ (s_4_8_229) ^ (s_3_8_172);
  assign c_5_8_261 = ((c_4_7_228) & (s_4_8_229)) | ((c_4_7_228) & (s_3_8_172)) | ((s_4_8_229) & (s_3_8_172));
  wire s_5_9_262, c_5_9_262;
  assign s_5_9_262 = (c_4_8_229) ^ (s_4_9_230) ^ (s_3_9_174);
  assign c_5_9_262 = ((c_4_8_229) & (s_4_9_230)) | ((c_4_8_229) & (s_3_9_174)) | ((s_4_9_230) & (s_3_9_174));
  wire s_5_10_263, c_5_10_263;
  assign s_5_10_263 = (c_4_9_230) ^ (s_4_10_231) ^ (s_3_10_176);
  assign c_5_10_263 = ((c_4_9_230) & (s_4_10_231)) | ((c_4_9_230) & (s_3_10_176)) | ((s_4_10_231) & (s_3_10_176));
  wire s_5_11_264, c_5_11_264;
  assign s_5_11_264 = (c_4_10_231) ^ (s_4_11_232) ^ (s_3_11_178);
  assign c_5_11_264 = ((c_4_10_231) & (s_4_11_232)) | ((c_4_10_231) & (s_3_11_178)) | ((s_4_11_232) & (s_3_11_178));
  wire s_5_12_265, c_5_12_265;
  assign s_5_12_265 = (c_4_11_232) ^ (s_4_12_233) ^ (s_3_12_180);
  assign c_5_12_265 = ((c_4_11_232) & (s_4_12_233)) | ((c_4_11_232) & (s_3_12_180)) | ((s_4_12_233) & (s_3_12_180));
  wire s_5_13_266, c_5_13_266;
  assign s_5_13_266 = (c_4_12_233) ^ (s_4_13_234) ^ (s_3_13_182);
  assign c_5_13_266 = ((c_4_12_233) & (s_4_13_234)) | ((c_4_12_233) & (s_3_13_182)) | ((s_4_13_234) & (s_3_13_182));
  wire s_5_14_267, c_5_14_267;
  assign s_5_14_267 = (c_4_13_234) ^ (s_4_14_235) ^ (s_3_14_184);
  assign c_5_14_267 = ((c_4_13_234) & (s_4_14_235)) | ((c_4_13_234) & (s_3_14_184)) | ((s_4_14_235) & (s_3_14_184));
  wire s_5_15_268, c_5_15_268;
  assign s_5_15_268 = (c_4_14_235) ^ (s_4_15_236) ^ (s_3_15_186);
  assign c_5_15_268 = ((c_4_14_235) & (s_4_15_236)) | ((c_4_14_235) & (s_3_15_186)) | ((s_4_15_236) & (s_3_15_186));
  wire s_5_16_269, c_5_16_269;
  assign s_5_16_269 = (c_4_15_236) ^ (s_4_16_237) ^ (s_3_16_188);
  assign c_5_16_269 = ((c_4_15_236) & (s_4_16_237)) | ((c_4_15_236) & (s_3_16_188)) | ((s_4_16_237) & (s_3_16_188));
  wire s_5_17_270, c_5_17_270;
  assign s_5_17_270 = (c_4_16_237) ^ (s_4_17_238) ^ (s_3_17_190);
  assign c_5_17_270 = ((c_4_16_237) & (s_4_17_238)) | ((c_4_16_237) & (s_3_17_190)) | ((s_4_17_238) & (s_3_17_190));
  wire s_5_18_271, c_5_18_271;
  assign s_5_18_271 = (c_4_17_238) ^ (s_4_18_239) ^ (s_3_18_192);
  assign c_5_18_271 = ((c_4_17_238) & (s_4_18_239)) | ((c_4_17_238) & (s_3_18_192)) | ((s_4_18_239) & (s_3_18_192));
  wire s_5_19_272, c_5_19_272;
  assign s_5_19_272 = (c_4_18_239) ^ (s_4_19_240) ^ (s_3_19_194);
  assign c_5_19_272 = ((c_4_18_239) & (s_4_19_240)) | ((c_4_18_239) & (s_3_19_194)) | ((s_4_19_240) & (s_3_19_194));
  wire s_5_20_273, c_5_20_273;
  assign s_5_20_273 = (c_4_19_240) ^ (s_4_20_241) ^ (s_3_20_196);
  assign c_5_20_273 = ((c_4_19_240) & (s_4_20_241)) | ((c_4_19_240) & (s_3_20_196)) | ((s_4_20_241) & (s_3_20_196));
  wire s_5_21_274, c_5_21_274;
  assign s_5_21_274 = (c_4_20_241) ^ (s_4_21_242) ^ (s_3_21_198);
  assign c_5_21_274 = ((c_4_20_241) & (s_4_21_242)) | ((c_4_20_241) & (s_3_21_198)) | ((s_4_21_242) & (s_3_21_198));
  wire s_5_22_275, c_5_22_275;
  assign s_5_22_275 = (c_4_21_242) ^ (s_4_22_243) ^ (s_3_22_200);
  assign c_5_22_275 = ((c_4_21_242) & (s_4_22_243)) | ((c_4_21_242) & (s_3_22_200)) | ((s_4_22_243) & (s_3_22_200));
  wire s_5_23_276, c_5_23_276;
  assign s_5_23_276 = (c_4_22_243) ^ (s_4_23_244) ^ (s_3_23_202);
  assign c_5_23_276 = ((c_4_22_243) & (s_4_23_244)) | ((c_4_22_243) & (s_3_23_202)) | ((s_4_23_244) & (s_3_23_202));
  wire s_5_24_277, c_5_24_277;
  assign s_5_24_277 = (c_4_23_244) ^ (s_4_24_245) ^ (s_3_24_204);
  assign c_5_24_277 = ((c_4_23_244) & (s_4_24_245)) | ((c_4_23_244) & (s_3_24_204)) | ((s_4_24_245) & (s_3_24_204));
  wire s_5_25_278, c_5_25_278;
  assign s_5_25_278 = (c_4_24_245) ^ (s_4_25_246) ^ (s_3_25_206);
  assign c_5_25_278 = ((c_4_24_245) & (s_4_25_246)) | ((c_4_24_245) & (s_3_25_206)) | ((s_4_25_246) & (s_3_25_206));
  wire s_5_26_279, c_5_26_279;
  assign s_5_26_279 = (c_4_25_246) ^ (s_4_26_247) ^ (s_3_26_208);
  assign c_5_26_279 = ((c_4_25_246) & (s_4_26_247)) | ((c_4_25_246) & (s_3_26_208)) | ((s_4_26_247) & (s_3_26_208));
  wire s_5_27_280, c_5_27_280;
  assign s_5_27_280 = (c_4_26_247) ^ (s_4_27_248) ^ (s_3_27_210);
  assign c_5_27_280 = ((c_4_26_247) & (s_4_27_248)) | ((c_4_26_247) & (s_3_27_210)) | ((s_4_27_248) & (s_3_27_210));
  wire s_5_28_281, c_5_28_281;
  assign s_5_28_281 = (c_4_27_248) ^ (s_4_28_249) ^ (s_3_28_212);
  assign c_5_28_281 = ((c_4_27_248) & (s_4_28_249)) | ((c_4_27_248) & (s_3_28_212)) | ((s_4_28_249) & (s_3_28_212));
  wire s_5_29_282, c_5_29_282;
  assign s_5_29_282 = (c_4_28_249) ^ (s_4_29_250) ^ (s_3_29_214);
  assign c_5_29_282 = ((c_4_28_249) & (s_4_29_250)) | ((c_4_28_249) & (s_3_29_214)) | ((s_4_29_250) & (s_3_29_214));
  wire s_5_30_283, c_5_30_283;
  assign s_5_30_283 = (c_4_29_250) ^ (s_4_30_251) ^ (s_3_30_216);
  assign c_5_30_283 = ((c_4_29_250) & (s_4_30_251)) | ((c_4_29_250) & (s_3_30_216)) | ((s_4_30_251) & (s_3_30_216));
  wire s_5_31_284, c_5_31_284;
  assign s_5_31_284 = (c_4_30_251) ^ (s_4_31_252) ^ (s_3_31_218);
  assign c_5_31_284 = ((c_4_30_251) & (s_4_31_252)) | ((c_4_30_251) & (s_3_31_218)) | ((s_4_31_252) & (s_3_31_218));
  wire s_5_32_285, c_5_32_285;
  assign s_5_32_285 = (c_4_31_252) ^ (s_4_32_253) ^ (s_2_32_158);
  assign c_5_32_285 = ((c_4_31_252) & (s_4_32_253)) | ((c_4_31_252) & (s_2_32_158)) | ((s_4_32_253) & (s_2_32_158));
  wire s_5_33_286, c_5_33_286;
  assign s_5_33_286 = (c_4_32_253) ^ (s_4_33_254);
  assign c_5_33_286 = (c_4_32_253) & (s_4_33_254);
  wire s_5_34_287, c_5_34_287;
  assign s_5_34_287 = (c_4_33_254) ^ (s_4_34_255);
  assign c_5_34_287 = (c_4_33_254) & (s_4_34_255);
  wire s_5_35_288, c_5_35_288;
  assign s_5_35_288 = (c_4_34_255) ^ (s_4_35_256);
  assign c_5_35_288 = (c_4_34_255) & (s_4_35_256);
  wire s_5_36_289, c_5_36_289;
  assign s_5_36_289 = (c_4_35_256) ^ (s_4_36_257);
  assign c_5_36_289 = (c_4_35_256) & (s_4_36_257);
  wire s_5_37_290, c_5_37_290;
  assign s_5_37_290 = (c_4_36_257) ^ (s_4_37_258);
  assign c_5_37_290 = (c_4_36_257) & (s_4_37_258);
  wire s_5_38_291, c_5_38_291;
  assign s_5_38_291 = (c_4_37_258) ^ (s_4_38_259);
  assign c_5_38_291 = (c_4_37_258) & (s_4_38_259);
  wire s_5_39_292, c_5_39_292;
  assign s_5_39_292 = (c_4_38_259) ^ (s_4_39_260);
  assign c_5_39_292 = (c_4_38_259) & (s_4_39_260);
  // wallace: 5 compression levels, 293 compressors.
  wire [39:0] row_0 = {c_5_38_291, c_5_37_290, c_5_36_289, c_5_35_288, c_5_34_287, c_5_33_286, c_5_32_285, c_5_31_284, c_5_30_283, c_5_29_282, c_5_28_281, c_5_27_280, c_5_26_279, c_5_25_278, c_5_24_277, c_5_23_276, c_5_22_275, c_5_21_274, c_5_20_273, c_5_19_272, c_5_18_271, c_5_17_270, c_5_16_269, c_5_15_268, c_5_14_267, c_5_13_266, c_5_12_265, c_5_11_264, c_5_10_263, c_5_9_262, c_5_8_261, s_5_8_261, c_4_6_227, c_4_5_226, s_4_5_226, c_3_3_165, s_3_3_165, c_2_1_98, s_2_1_98, s_1_0_0};
  wire [39:0] row_1 = {s_5_39_292, s_5_38_291, s_5_37_290, s_5_36_289, s_5_35_288, s_5_34_287, s_5_33_286, s_5_32_285, s_5_31_284, s_5_30_283, s_5_29_282, s_5_28_281, s_5_27_280, s_5_26_279, s_5_25_278, s_5_24_277, s_5_23_276, s_5_22_275, s_5_21_274, s_5_20_273, s_5_19_272, s_5_18_271, s_5_17_270, s_5_16_269, s_5_15_268, s_5_14_267, s_5_13_266, s_5_12_265, s_5_11_264, s_5_10_263, s_5_9_262, 1'b0, s_4_7_228, s_4_6_227, 1'b0, s_3_4_166, 1'b0, s_2_2_99, 1'b0, (a[0] & digit[0])};
  wire [8:0] low_sum = {1'b0,row_0[7:0]} + {1'b0,row_1[7:0]};
  assign low = low_sum[7:0];
  assign ncarry = low_sum[8];
  assign ns = row_0[39:8];
  assign nc = row_1[39:8];
endmodule

module muldiv(input wire clk,rst,start,
 input wire divide,signed_mode,remainder_mode,
 input wire [31:0] operand_a,operand_b,
 output reg busy,done,output wire [63:0] product);
localparam IDLE=0, MUL_RUN=1, DA=2, DB=3, DRUN=4, DF=5, ZERO=6,
 DA_W=7, DB_W=8, DRUN_W=9, DF_W=10, DF_PREP=11;
reg [3:0] state;
reg [4:0] count;
reg [31:0] a,q,s,c;
reg carry;
reg mode_div,neg_a,neg_b,neg_out,want_rem;
wire [31:0] ns,nc;
wire ncarry;
wire [7:0] low;
csa_step step(.a(a),.s(s),.c(c),.carry(carry),.digit(q[7:0]),.ns(ns),.nc(nc),.ncarry(ncarry),.low(low));
wire [31:0] mag=want_rem?s:q;
wire [32:0] shifted={s,q[31]};
wire d_run=state==DRUN, d_a=state==DA, d_b=state==DB, d_fin=state==DF;
wire [32:0] dx={33{d_run}}&shifted;
wire [32:0] dy=({33{d_run|d_b}}&{1'b0,a})|({33{d_a}}&{1'b0,q})|({33{d_fin}}&{1'b0,q});
  wire [3:0] final_hi_pg, final_hi_gg;
  wire [31:0] final_hi;
  wire [8:0] final_hi_u0 = {1'b0,s[0 +: 8]} + {1'b0,c[0 +: 8]};
  assign final_hi_pg[0] = &(s[0 +: 8] ^ c[0 +: 8]);
  assign final_hi_gg[0] = final_hi_u0[8];
  wire [8:0] final_hi_u1 = {1'b0,s[8 +: 8]} + {1'b0,c[8 +: 8]};
  assign final_hi_pg[1] = &(s[8 +: 8] ^ c[8 +: 8]);
  assign final_hi_gg[1] = final_hi_u1[8];
  wire [8:0] final_hi_u2 = {1'b0,s[16 +: 8]} + {1'b0,c[16 +: 8]};
  assign final_hi_pg[2] = &(s[16 +: 8] ^ c[16 +: 8]);
  assign final_hi_gg[2] = final_hi_u2[8];
  wire [8:0] final_hi_u3 = {1'b0,s[24 +: 8]} + {1'b0,c[24 +: 8]};
  assign final_hi_pg[3] = &(s[24 +: 8] ^ c[24 +: 8]);
  assign final_hi_gg[3] = final_hi_u3[8];
  wire [3:0] final_higrp_p0, final_higrp_g0;
  assign final_higrp_p0[0] = final_hi_pg[0];
  assign final_higrp_g0[0] = final_hi_gg[0];
  assign final_higrp_p0[1] = final_hi_pg[1] & final_hi_pg[0];
  assign final_higrp_g0[1] = final_hi_gg[1] | (final_hi_pg[1] & final_hi_gg[0]);
  assign final_higrp_p0[2] = final_hi_pg[2] & final_hi_pg[1];
  assign final_higrp_g0[2] = final_hi_gg[2] | (final_hi_pg[2] & final_hi_gg[1]);
  assign final_higrp_p0[3] = final_hi_pg[3] & final_hi_pg[2];
  assign final_higrp_g0[3] = final_hi_gg[3] | (final_hi_pg[3] & final_hi_gg[2]);
  wire [3:0] final_higrp_p1, final_higrp_g1;
  assign final_higrp_p1[0] = final_higrp_p0[0];
  assign final_higrp_g1[0] = final_higrp_g0[0];
  assign final_higrp_p1[1] = final_higrp_p0[1];
  assign final_higrp_g1[1] = final_higrp_g0[1];
  assign final_higrp_p1[2] = final_higrp_p0[2] & final_higrp_p0[0];
  assign final_higrp_g1[2] = final_higrp_g0[2] | (final_higrp_p0[2] & final_higrp_g0[0]);
  assign final_higrp_p1[3] = final_higrp_p0[3] & final_higrp_p0[1];
  assign final_higrp_g1[3] = final_higrp_g0[3] | (final_higrp_p0[3] & final_higrp_g0[1]);
  assign final_hi[0 +: 8] = s[0 +: 8] + c[0 +: 8] + carry;
  assign final_hi[8 +: 8] = s[8 +: 8] + c[8 +: 8] + (final_higrp_g1[0] | (final_higrp_p1[0] & carry));
  assign final_hi[16 +: 8] = s[16 +: 8] + c[16 +: 8] + (final_higrp_g1[1] | (final_higrp_p1[1] & carry));
  assign final_hi[24 +: 8] = s[24 +: 8] + c[24 +: 8] + (final_higrp_g1[2] | (final_higrp_p1[2] & carry));
wire [31:0] hi=final_hi;
wire [32:0] inv_dy=~dy;
  wire [4:0] div_result_pg, div_result_gg;
  wire [32:0] div_result;
  wire [8:0] div_result_u0 = {1'b0,dx[0 +: 8]} + {1'b0,inv_dy[0 +: 8]};
  assign div_result_pg[0] = &(dx[0 +: 8] ^ inv_dy[0 +: 8]);
  assign div_result_gg[0] = div_result_u0[8];
  wire [8:0] div_result_u1 = {1'b0,dx[8 +: 8]} + {1'b0,inv_dy[8 +: 8]};
  assign div_result_pg[1] = &(dx[8 +: 8] ^ inv_dy[8 +: 8]);
  assign div_result_gg[1] = div_result_u1[8];
  wire [8:0] div_result_u2 = {1'b0,dx[16 +: 8]} + {1'b0,inv_dy[16 +: 8]};
  assign div_result_pg[2] = &(dx[16 +: 8] ^ inv_dy[16 +: 8]);
  assign div_result_gg[2] = div_result_u2[8];
  wire [8:0] div_result_u3 = {1'b0,dx[24 +: 8]} + {1'b0,inv_dy[24 +: 8]};
  assign div_result_pg[3] = &(dx[24 +: 8] ^ inv_dy[24 +: 8]);
  assign div_result_gg[3] = div_result_u3[8];
  wire [1:0] div_result_u4 = {1'b0,dx[32 +: 1]} + {1'b0,inv_dy[32 +: 1]};
  assign div_result_pg[4] = &(dx[32 +: 1] ^ inv_dy[32 +: 1]);
  assign div_result_gg[4] = div_result_u4[1];
  wire [4:0] div_resultgrp_p0, div_resultgrp_g0;
  assign div_resultgrp_p0[0] = div_result_pg[0];
  assign div_resultgrp_g0[0] = div_result_gg[0];
  assign div_resultgrp_p0[1] = div_result_pg[1] & div_result_pg[0];
  assign div_resultgrp_g0[1] = div_result_gg[1] | (div_result_pg[1] & div_result_gg[0]);
  assign div_resultgrp_p0[2] = div_result_pg[2] & div_result_pg[1];
  assign div_resultgrp_g0[2] = div_result_gg[2] | (div_result_pg[2] & div_result_gg[1]);
  assign div_resultgrp_p0[3] = div_result_pg[3] & div_result_pg[2];
  assign div_resultgrp_g0[3] = div_result_gg[3] | (div_result_pg[3] & div_result_gg[2]);
  assign div_resultgrp_p0[4] = div_result_pg[4] & div_result_pg[3];
  assign div_resultgrp_g0[4] = div_result_gg[4] | (div_result_pg[4] & div_result_gg[3]);
  wire [4:0] div_resultgrp_p1, div_resultgrp_g1;
  assign div_resultgrp_p1[0] = div_resultgrp_p0[0];
  assign div_resultgrp_g1[0] = div_resultgrp_g0[0];
  assign div_resultgrp_p1[1] = div_resultgrp_p0[1];
  assign div_resultgrp_g1[1] = div_resultgrp_g0[1];
  assign div_resultgrp_p1[2] = div_resultgrp_p0[2] & div_resultgrp_p0[0];
  assign div_resultgrp_g1[2] = div_resultgrp_g0[2] | (div_resultgrp_p0[2] & div_resultgrp_g0[0]);
  assign div_resultgrp_p1[3] = div_resultgrp_p0[3] & div_resultgrp_p0[1];
  assign div_resultgrp_g1[3] = div_resultgrp_g0[3] | (div_resultgrp_p0[3] & div_resultgrp_g0[1]);
  assign div_resultgrp_p1[4] = div_resultgrp_p0[4] & div_resultgrp_p0[2];
  assign div_resultgrp_g1[4] = div_resultgrp_g0[4] | (div_resultgrp_p0[4] & div_resultgrp_g0[2]);
  wire [4:0] div_resultgrp_p2, div_resultgrp_g2;
  assign div_resultgrp_p2[0] = div_resultgrp_p1[0];
  assign div_resultgrp_g2[0] = div_resultgrp_g1[0];
  assign div_resultgrp_p2[1] = div_resultgrp_p1[1];
  assign div_resultgrp_g2[1] = div_resultgrp_g1[1];
  assign div_resultgrp_p2[2] = div_resultgrp_p1[2];
  assign div_resultgrp_g2[2] = div_resultgrp_g1[2];
  assign div_resultgrp_p2[3] = div_resultgrp_p1[3];
  assign div_resultgrp_g2[3] = div_resultgrp_g1[3];
  assign div_resultgrp_p2[4] = div_resultgrp_p1[4] & div_resultgrp_p1[0];
  assign div_resultgrp_g2[4] = div_resultgrp_g1[4] | (div_resultgrp_p1[4] & div_resultgrp_g1[0]);
  assign div_result[0 +: 8] = dx[0 +: 8] + inv_dy[0 +: 8] + 1'b1;
  assign div_result[8 +: 8] = dx[8 +: 8] + inv_dy[8 +: 8] + (div_resultgrp_g2[0] | (div_resultgrp_p2[0] & 1'b1));
  assign div_result[16 +: 8] = dx[16 +: 8] + inv_dy[16 +: 8] + (div_resultgrp_g2[1] | (div_resultgrp_p2[1] & 1'b1));
  assign div_result[24 +: 8] = dx[24 +: 8] + inv_dy[24 +: 8] + (div_resultgrp_g2[2] | (div_resultgrp_p2[2] & 1'b1));
  assign div_result[32 +: 1] = dx[32 +: 1] + inv_dy[32 +: 1] + (div_resultgrp_g2[3] | (div_resultgrp_p2[3] & 1'b1));
wire [32:0] dz=div_result;
assign product=mode_div?{32'b0,q}:{hi,q};
always @(posedge clk) begin
 if(rst) begin state<=IDLE;count<=0;busy<=0;done<=0;mode_div<=0;end
 else begin done<=0;
 case(state)
 IDLE: if(start) begin
   busy<=1; count<=0; mode_div<=divide; s<=0; c<=0; carry<=0;
   if(!divide) begin a<=operand_a; q<=operand_b; state<=MUL_RUN; end
   else begin
     q<=operand_a; a<=operand_b;
     neg_a<=signed_mode&&operand_a[31]; neg_b<=signed_mode&&operand_b[31];
     neg_out<=signed_mode&&(remainder_mode?operand_a[31]:(operand_a[31]^operand_b[31]));
     want_rem<=remainder_mode;
     if(operand_b==0) begin q<=remainder_mode?operand_a:32'hffffffff;state<=ZERO;end
     else state<=DA;
   end
 end
 MUL_RUN: begin
   s<=ns; c<=nc; carry<=ncarry; q<={low,q[31:8]};
   if(count==3) begin state<=IDLE;busy<=0;done<=1;end
   else count<=count+1'b1;
 end
 ZERO: begin state<=IDLE;busy<=0;done<=1;end
DA: begin c<=dz[31:0];state<=DA_W;end
 DA_W: begin if(neg_a)q<=c;state<=DB;end
 DB: begin c<=dz[31:0];state<=DB_W;end
 DB_W: begin if(neg_b)a<=c;state<=DRUN;end
 DRUN: begin c<=dz[31:0];carry<=dz[32];state<=DRUN_W;end
 DRUN_W: begin
   s<=carry?shifted[31:0]:c; q<={q[30:0],~carry};
   if(count==31) state<=DF_PREP; else begin count<=count+1'b1;state<=DRUN;end
 end
 DF_PREP: begin q<=mag;state<=DF;end
 DF: begin c<=dz[31:0];state<=DF_W;end
 DF_W: begin q<=neg_out?c:q;state<=IDLE;busy<=0;done<=1;end
default: begin state<=IDLE;busy<=0;end
endcase end end endmodule


// ===== next_pc_logic.sv =====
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


// ===== pc_plus_4.sv =====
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


// ===== pc_plus_imm.sv =====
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


// ===== program_counter.sv =====
// RV32I without the C extension requires the PC to remain 4-byte aligned.
// Misaligned branch/jump targets are currently unsupported and are not trapped.
module program_counter #(parameter logic [31:0] RESET_ADDRESS = 32'h0000_0000)(
    input logic clk,
    input logic rst,
    input logic [31:0] next_pc,
    output logic [31:0] pc
);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      pc <= RESET_ADDRESS;
    end else begin
      pc <= next_pc;
    end
  end

endmodule


// ===== register_file.sv =====
module register_file(input logic clk, write_enable,
 input logic [4:0] rs1,rs2,rd, input logic [31:0] write_data,
 output wire [31:0] rs1_data,rs2_data);
logic [31:0] registers[1:31];

always_ff @(posedge clk) if(write_enable && rd!=0) registers[rd]<=write_data;
assign rs1_data=({32{rs1==5'd1}} & registers[1]) | ({32{rs1==5'd2}} & registers[2]) | ({32{rs1==5'd3}} & registers[3]) | ({32{rs1==5'd4}} & registers[4]) | ({32{rs1==5'd5}} & registers[5]) | ({32{rs1==5'd6}} & registers[6]) | ({32{rs1==5'd7}} & registers[7]) | ({32{rs1==5'd8}} & registers[8]) | ({32{rs1==5'd9}} & registers[9]) | ({32{rs1==5'd10}} & registers[10]) | ({32{rs1==5'd11}} & registers[11]) | ({32{rs1==5'd12}} & registers[12]) | ({32{rs1==5'd13}} & registers[13]) | ({32{rs1==5'd14}} & registers[14]) | ({32{rs1==5'd15}} & registers[15]) | ({32{rs1==5'd16}} & registers[16]) | ({32{rs1==5'd17}} & registers[17]) | ({32{rs1==5'd18}} & registers[18]) | ({32{rs1==5'd19}} & registers[19]) | ({32{rs1==5'd20}} & registers[20]) | ({32{rs1==5'd21}} & registers[21]) | ({32{rs1==5'd22}} & registers[22]) | ({32{rs1==5'd23}} & registers[23]) | ({32{rs1==5'd24}} & registers[24]) | ({32{rs1==5'd25}} & registers[25]) | ({32{rs1==5'd26}} & registers[26]) | ({32{rs1==5'd27}} & registers[27]) | ({32{rs1==5'd28}} & registers[28]) | ({32{rs1==5'd29}} & registers[29]) | ({32{rs1==5'd30}} & registers[30]) | ({32{rs1==5'd31}} & registers[31]);
assign rs2_data=({32{rs2==5'd1}} & registers[1]) | ({32{rs2==5'd2}} & registers[2]) | ({32{rs2==5'd3}} & registers[3]) | ({32{rs2==5'd4}} & registers[4]) | ({32{rs2==5'd5}} & registers[5]) | ({32{rs2==5'd6}} & registers[6]) | ({32{rs2==5'd7}} & registers[7]) | ({32{rs2==5'd8}} & registers[8]) | ({32{rs2==5'd9}} & registers[9]) | ({32{rs2==5'd10}} & registers[10]) | ({32{rs2==5'd11}} & registers[11]) | ({32{rs2==5'd12}} & registers[12]) | ({32{rs2==5'd13}} & registers[13]) | ({32{rs2==5'd14}} & registers[14]) | ({32{rs2==5'd15}} & registers[15]) | ({32{rs2==5'd16}} & registers[16]) | ({32{rs2==5'd17}} & registers[17]) | ({32{rs2==5'd18}} & registers[18]) | ({32{rs2==5'd19}} & registers[19]) | ({32{rs2==5'd20}} & registers[20]) | ({32{rs2==5'd21}} & registers[21]) | ({32{rs2==5'd22}} & registers[22]) | ({32{rs2==5'd23}} & registers[23]) | ({32{rs2==5'd24}} & registers[24]) | ({32{rs2==5'd25}} & registers[25]) | ({32{rs2==5'd26}} & registers[26]) | ({32{rs2==5'd27}} & registers[27]) | ({32{rs2==5'd28}} & registers[28]) | ({32{rs2==5'd29}} & registers[29]) | ({32{rs2==5'd30}} & registers[30]) | ({32{rs2==5'd31}} & registers[31]);
endmodule


// ===== rv32im_core.sv =====

module rv32im_core #(
 parameter [31:0] RESET_ADDRESS=32'h00400000,
 parameter ENABLE_DIV=1,
 parameter [15:0] CRC_POLY=16'h1021,
 parameter CRC_LSB_FIRST=0,CRC_SWAP_OPERANDS=0,CRC_LOW_BYTE_FIRST=0,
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
 control_unit u_cu(.opcode(opcode),.funct3(funct3),.funct7(funct7),
 .branch(id_branch),.mem_read(id_mem_read),.wb_select(id_wb_select),.alu_op(id_alu_op),
 .mem_write(id_mem_write),.alu_src(id_alu_src),.reg_write(id_reg_write),
 .jump(id_jump),.jalr(id_jalr),.load_type(id_load_type),.store_type(id_store_type),.trap(id_cu_trap));
 wire [31:0] id_imm,id_pc4,id_pcimm;
 imm_gen u_imm_gen(.instruction(id_instr),.immediate(id_imm));
 pc_plus_4 u_pc_plus_four(.current_pc(id_pc),.next_pc(id_pc4));
 pc_plus_imm u_pc_plus_imm(.current_pc(id_pc),.imm(id_imm),.next_pc(id_pcimm));
 // EX: normal EX/MEM and MEM/WB forwarding, no EX -> ID data bypass.
 wire [31:0] alu_b_input,alu_result,next_pc,forward_a,forward_b;
 wire equal,greater,branch_taken;
 wire m_busy,m_done,alu_override;
 wire [31:0] m_result,correction_a,correction_b;
 alu_src_mux u_alu_src_mux(.alu_src(alu_src),.register_data(forward_b),
   .immediate(immediate),.alu_b_input(alu_b_input));
 alu u_alu(.ALUOP(alu_override?4'b1000:alu_op),
 .A(alu_override?correction_a:forward_a),.B(alu_override?correction_b:alu_b_input),
 .result(alu_result),.equal(equal),.greater(greater));
 branch_control u_branch_control(.branch(branch),.funct3(ex_funct3),.greater(greater),
 .equal(equal),.branch_taken(branch_taken));
 next_pc_logic u_next_pc_logic(.branch_taken(branch_taken),.jump(jump),.jalr(jalr),
 .pc_plus_4(pc_plus_4),.pc_plus_imm(pc_plus_imm),.alu_result(alu_result),.next_pc(next_pc));
 wire [1:0] address_low=forward_a[1:0]+immediate[1:0];
 wire [31:0] ex_store_data,unused_load;
 wire [3:0] ex_store_mask;
 wire load_invalid,store_invalid;
 store_unit u_store_unit(.offset(address_low),.store_type(store_type),
 .store_data(forward_b),.byte_mask(ex_store_mask),.write_data(ex_store_data),.access_is_invalid(store_invalid));
 load_unit u_load_check(.offset(address_low),.memory_data(32'b0),.load_type(load_type),
 .load_data(unused_load),.access_is_invalid(load_invalid));
 wire [31:0] normal_result,crc_result;
 writeback_mux u_writeback_mux(.wb_select(wb_select),.alu_result(alu_result),
 .immediate(immediate),.pc_plus_4(pc_plus_4),.pc_plus_imm(pc_plus_imm),
 .load_data(32'b0),.rd_input_data(normal_result));
 xicrc #(.POLY(CRC_POLY),.LSB_FIRST(CRC_LSB_FIRST),.SWAP_OPERANDS(CRC_SWAP_OPERANDS),
 .LOW_BYTE_FIRST(CRC_LOW_BYTE_FIRST),.XOR_OUT(CRC_XOR_OUT)) u_crc(
 .operand_a(forward_a),.operand_b(forward_b),.size(ex_instr[13:12]),.result(crc_result));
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
 load_unit u_load_unit(.offset(mem_address[1:0]),.memory_data(dmem_resp_data),
 .load_type(mem_instr[14:12]),.load_data(mem_load_data),.access_is_invalid(unused_invalid));
 assign mem_wb_result=mem_load?mem_load_data:mem_result;
 wire mem_slot=!mem_valid||mem_pop;
 // M owns EX until done. Do not start behind an unfinished older memory op.
 wire m_start=!rst&&ex_valid&&is_m&&!ex_bad&&!m_started&&!m_busy&&mem_slot&&!ex_load_wait&&!mem_fault_now&&!halt_pending;
 rv32im_m_extension u_m_extension(.clk(clk),.rst(rst),.start(m_start),
 .funct3(ENABLE_DIV?ex_funct3:{1'b0,ex_funct3[1:0]}),.operand_a(forward_a),.operand_b(forward_b),
 .alu_result(alu_result),.busy(m_busy),.done(m_done),.result(m_result),
 .alu_override(alu_override),.correction_a(correction_a),.correction_b(correction_b));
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
 register_file u_rf(.clk(clk),.write_enable(retire&&wb_regwrite),
 .rs1(id_rs1),.rs2(id_rs2),.rd(wb_instr[11:7]),.write_data(wb_result),
 .rs1_data(rs1_data),.rs2_data(rs2_data));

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


// ===== rv32im_m_extension.sv =====

// Extension M wrapper; selected muldiv datapath is unmodified.
// The unpipelined core holds instruction and RF operands until done.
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


// ===== rv32im_multicycle_control.sv =====

// Multicycle sequencing only. The original combinational control_unit stays unchanged.
module rv32im_multicycle_control #(parameter ENABLE_DIV=1)(
 input wire clk,rst,
 input wire [31:0] instruction,
 input wire pc_aligned,
 input wire mem_read,mem_write,cu_trap,load_invalid,store_invalid,target_invalid,
 input wire imem_req_ready,imem_resp_valid,imem_resp_error,
 input wire dmem_req_ready,dmem_resp_valid,dmem_resp_error,
 input wire m_busy,m_done,jump_target_invalid,
 output wire imem_req_valid,imem_resp_ready,dmem_req_valid,dmem_resp_ready,
 output wire instruction_capture,m_start,is_m,retire,rf_commit,trap
);
 localparam FETCH_REQ=0,FETCH_RESP=1,EXEC=2,DATA_REQ=3,DATA_RESP=4,M_WAIT=5,HALT=6;
 reg [2:0] state;
 wire [6:0] opcode=instruction[6:0],funct7=instruction[31:25];
 wire [2:0] funct3=instruction[14:12];
 assign is_m=opcode==7'h33 && funct7==1;
 reg legal;
 always @* begin
   legal=0;
   case(opcode)
     7'h33: legal=funct7==0 || (funct7==1 && (ENABLE_DIV || !funct3[2])) || (funct7==7'h40 && funct3<=2) || (funct7==7'h20 && (funct3==0 || funct3==5));
     7'h13: legal=(funct3==1)?funct7==0:(funct3==5)?(funct7==0 || funct7==7'h20):1'b1;
     7'h03: legal=funct3==0 || funct3==1 || funct3==2 || funct3==4 || funct3==5;
     7'h23: legal=funct3<=2;
     7'h63: legal=funct3==0 || funct3==1 || funct3>=4;
     7'h67: legal=funct3==0;
     7'h37,7'h17,7'h6f: legal=1;
     7'h0f: legal=funct3==0;
     default: legal=0;
   endcase
 end
 wire bad_exec=!legal || cu_trap || (mem_read && load_invalid) ||
               (mem_write && store_invalid) || target_invalid;
 assign imem_req_valid=!rst && state==FETCH_REQ && pc_aligned;
 assign imem_resp_ready=!rst && state==FETCH_RESP;
 assign instruction_capture=imem_resp_ready && imem_resp_valid && !imem_resp_error;
 assign dmem_req_valid=!rst && state==DATA_REQ;
 assign dmem_resp_ready=!rst && state==DATA_RESP;
 assign m_start=!rst && state==EXEC && is_m && !bad_exec && !m_busy;
 assign retire=!rst && ((state==EXEC && !bad_exec && !is_m && !mem_read && !mem_write)
     || (state==DATA_RESP && dmem_resp_valid && !dmem_resp_error)
     || (state==M_WAIT && m_done));
 assign rf_commit=!rst && (
         (state==EXEC && legal && !is_m &&
          !mem_read && !jump_target_invalid)
         || (state==DATA_RESP && dmem_resp_valid &&
             !dmem_resp_error && mem_read)
         || (state==M_WAIT && m_done));
 assign trap=state==HALT;
 always @(posedge clk) begin
   if(rst)state<=FETCH_REQ;
   else case(state)
     FETCH_REQ: if(!pc_aligned)state<=HALT;else if(imem_req_ready)state<=FETCH_RESP;
     FETCH_RESP: if(imem_resp_valid)state<=imem_resp_error?HALT:EXEC;
     EXEC: if(bad_exec)state<=HALT;
       else if(is_m)begin if(!m_busy)state<=M_WAIT;end
       else if(mem_read || mem_write)state<=DATA_REQ;
       else state<=FETCH_REQ;
     DATA_REQ: if(dmem_req_ready)state<=DATA_RESP;
     DATA_RESP: if(dmem_resp_valid)state<=dmem_resp_error?HALT:FETCH_REQ;
     M_WAIT: if(m_done)state<=FETCH_REQ;
     HALT: state<=HALT;
     default: state<=HALT;
   endcase
 end
endmodule


// ===== store_unit.sv =====
// Misaligned halfword and word stores are not supported.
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


// ===== writeback_mux.sv =====
module writeback_mux(input [2:0] wb_select, input [31:0] alu_result, immediate, pc_plus_4, pc_plus_imm, load_data, output [31:0] rd_input_data);
assign rd_input_data=({32{wb_select==3'd0}} & load_data) | ({32{wb_select==3'd2}} & alu_result) | ({32{wb_select==3'd3}} & pc_plus_imm) | ({32{wb_select==3'd5}} & pc_plus_4) | ({32{wb_select==3'd7}} & immediate);
endmodule


// ===== xicrc.sv =====

// Provisional convention: rs1[15:0] is seed, rs2 holds low 8/16/32 data bits.
// POLY is the normal (unreflected) representation. No implicit initial/final
// XOR, apart from explicitly configured XOR_OUT. Confirm official convention.
module xicrc #(
 parameter [15:0] POLY=16'h1021,
 parameter LSB_FIRST=0, SWAP_OPERANDS=0, LOW_BYTE_FIRST=0,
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

module top(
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
 output wire trap
);
 rv32im_core #(.ENABLE_DIV(0),.CRC_SWAP_OPERANDS(1),.FORWARD(1)) u_core(
  .clk(clk),
  .rst(rst),
  .imem_req_valid(imem_req_valid),
  .imem_req_ready(imem_req_ready),
  .imem_req_addr(imem_req_addr),
  .imem_resp_valid(imem_resp_valid),
  .imem_resp_ready(imem_resp_ready),
  .imem_resp_data(imem_resp_data),
  .imem_resp_error(imem_resp_error),
  .dmem_req_valid(dmem_req_valid),
  .dmem_req_ready(dmem_req_ready),
  .dmem_req_addr(dmem_req_addr),
  .dmem_req_write(dmem_req_write),
  .dmem_req_wdata(dmem_req_wdata),
  .dmem_req_mask(dmem_req_mask),
  .dmem_resp_valid(dmem_resp_valid),
  .dmem_resp_ready(dmem_resp_ready),
  .dmem_resp_data(dmem_resp_data),
  .dmem_resp_error(dmem_resp_error),
  .trap(trap)
 );
endmodule
