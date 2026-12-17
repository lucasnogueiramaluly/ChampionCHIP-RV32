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