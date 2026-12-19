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