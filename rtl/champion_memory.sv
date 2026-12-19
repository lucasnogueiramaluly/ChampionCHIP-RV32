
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
