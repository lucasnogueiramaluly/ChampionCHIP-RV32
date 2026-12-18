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
