
// Experimental top, trap_o is a verification output. Confirm final pad list.
module championchip_system #(
 parameter integer IMEM_WORDS=512, DMEM_WORDS=2048,
 parameter IMEM_HEX="",
 parameter ENABLE_DIV=0,FORWARD=1,
 parameter [15:0] CRC_POLY=16'h1021,
 parameter CRC_LSB_FIRST=0,CRC_SWAP_OPERANDS=0,CRC_LOW_BYTE_FIRST=0,
 parameter [15:0] CRC_XOR_OUT=0
)(
 input wire clk_i,rst_i,output wire trap_o
);
 wire clk=clk_i,rst=rst_i;
 wire imem_req_valid,imem_req_ready,imem_resp_valid,imem_resp_ready,imem_resp_error;
 wire dmem_req_valid,dmem_req_ready,dmem_resp_valid,dmem_resp_ready,dmem_resp_error,dmem_req_write;
 wire [29:0] imem_req_addr,dmem_req_addr;
 wire [31:0] imem_resp_data,dmem_resp_data,dmem_req_wdata;
 wire [3:0] dmem_req_mask;
 rv32im_core #(.RESET_ADDRESS(32'h00400000),.ENABLE_DIV(ENABLE_DIV),.FORWARD(FORWARD),
 .CRC_POLY(CRC_POLY),.CRC_LSB_FIRST(CRC_LSB_FIRST),
 .CRC_SWAP_OPERANDS(CRC_SWAP_OPERANDS),.CRC_LOW_BYTE_FIRST(CRC_LOW_BYTE_FIRST),
 .CRC_XOR_OUT(CRC_XOR_OUT)) u_core(.trap(trap_o),.*);
 champion_memory_map #(.IMEM_WORDS(IMEM_WORDS),.DMEM_WORDS(DMEM_WORDS),.IMEM_HEX(IMEM_HEX)) u_memory(.*);
endmodule
