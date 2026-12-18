module adder_subtractor #(
    parameter int WIDTH = 32,
    parameter int BLOCK_WIDTH = 16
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
