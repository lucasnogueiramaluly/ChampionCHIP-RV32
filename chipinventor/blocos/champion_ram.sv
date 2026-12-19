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
