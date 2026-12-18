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
