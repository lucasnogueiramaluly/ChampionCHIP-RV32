module cla_block #(
    parameter int N = 16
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
