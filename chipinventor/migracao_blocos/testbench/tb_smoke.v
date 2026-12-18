`timescale 1ns/1ps
// New smoke test: not a substitute for the official firmware or full verification.
module tb_smoke;
 reg clk=0, rst=1;
 always #4 clk=~clk;
 wire trap, imem_req_valid, imem_resp_ready, dmem_req_valid, dmem_req_write, dmem_resp_ready;
 wire [29:0] imem_req_addr,dmem_req_addr;
 wire [31:0] dmem_req_wdata;
 wire [3:0] dmem_req_mask;
 reg imem_resp_valid=0, imem_resp_error=0;
 reg [31:0] imem_resp_data=0;
 reg dmem_resp_valid=0, dmem_resp_error=0;
 reg [31:0] dmem_resp_data=0;
 wire imem_req_ready=!rst && (!imem_resp_valid || imem_resp_ready);
 wire dmem_req_ready=!rst && (!dmem_resp_valid || dmem_resp_ready);
 integer stores=0;
 top dut(.clk(clk),.rst(rst),.trap(trap),
  .imem_req_valid(imem_req_valid),.imem_req_ready(imem_req_ready),.imem_req_addr(imem_req_addr),
  .imem_resp_valid(imem_resp_valid),.imem_resp_ready(imem_resp_ready),
  .imem_resp_data(imem_resp_data),.imem_resp_error(imem_resp_error),
  .dmem_req_valid(dmem_req_valid),.dmem_req_ready(dmem_req_ready),.dmem_req_addr(dmem_req_addr),
  .dmem_req_write(dmem_req_write),.dmem_req_wdata(dmem_req_wdata),.dmem_req_mask(dmem_req_mask),
  .dmem_resp_valid(dmem_resp_valid),.dmem_resp_ready(dmem_resp_ready),
  .dmem_resp_data(dmem_resp_data),.dmem_resp_error(dmem_resp_error));
 initial begin
   $dumpfile("smoke.vcd"); $dumpvars(0,tb_smoke);
   repeat(4) @(negedge clk); rst=0;
   repeat(300) @(negedge clk);
   $fatal(1,"timeout");
 end
 always @(posedge clk) if(rst) begin
   imem_resp_valid<=0; dmem_resp_valid<=0; stores<=0;
 end else begin
   if(imem_resp_valid && imem_resp_ready) imem_resp_valid<=0;
   if(dmem_resp_valid && dmem_resp_ready) dmem_resp_valid<=0;
   if(imem_req_valid && imem_req_ready) begin
     imem_resp_valid<=1; imem_resp_error<=0;
     case(imem_req_addr)
       30'h00100000: imem_resp_data<=32'h00500093; // addi x1,x0,5
       30'h00100001: imem_resp_data<=32'h00700113; // addi x2,x0,7
       30'h00100002: imem_resp_data<=32'h002081b3; // add x3,x1,x2
       30'h00100003: imem_resp_data<=32'h10010237; // lui x4,0x10010
       30'h00100004: imem_resp_data<=32'h00322023; // sw x3,0(x4)
       30'h00100005: imem_resp_data<=32'h00100073; // ebreak
       default: begin imem_resp_data<=32'h00000013; imem_resp_error<=1; end
     endcase
   end
   if(dmem_req_valid && dmem_req_ready) begin
     if(!dmem_req_write || dmem_req_addr!==30'h04004000 || dmem_req_mask!==4'hf || dmem_req_wdata!==32'd12)
       $fatal(1,"unexpected memory transaction");
     stores<=stores+1; dmem_resp_valid<=1; dmem_resp_error<=0; dmem_resp_data<=0;
   end
   if(trap) begin
     if(stores!=1) $fatal(1,"expected exactly one store");
     $display("PASS smoke: ADDI, ADD, forwarding, LUI, SW, trap observed");
     $finish;
   end
 end
endmodule
