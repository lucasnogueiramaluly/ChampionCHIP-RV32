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
