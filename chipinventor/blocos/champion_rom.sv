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
