
// Multicycle sequencing only. The original combinational control_unit stays unchanged.
module rv32im_multicycle_control #(parameter ENABLE_DIV=1)(
 input wire clk,rst,
 input wire [31:0] instruction,
 input wire pc_aligned,
 input wire mem_read,mem_write,cu_trap,load_invalid,store_invalid,target_invalid,
 input wire imem_req_ready,imem_resp_valid,imem_resp_error,
 input wire dmem_req_ready,dmem_resp_valid,dmem_resp_error,
 input wire m_busy,m_done,jump_target_invalid,
 output wire imem_req_valid,imem_resp_ready,dmem_req_valid,dmem_resp_ready,
 output wire instruction_capture,m_start,is_m,retire,rf_commit,trap
);
 localparam FETCH_REQ=0,FETCH_RESP=1,EXEC=2,DATA_REQ=3,DATA_RESP=4,M_WAIT=5,HALT=6;
 reg [2:0] state;
 wire [6:0] opcode=instruction[6:0],funct7=instruction[31:25];
 wire [2:0] funct3=instruction[14:12];
 assign is_m=opcode==7'h33 && funct7==1;
 reg legal;
 always @* begin
   legal=0;
   case(opcode)
     7'h33: legal=funct7==0 || (funct7==1 && (ENABLE_DIV || !funct3[2])) || (funct7==7'h40 && funct3<=2) || (funct7==7'h20 && (funct3==0 || funct3==5));
     7'h13: legal=(funct3==1)?funct7==0:(funct3==5)?(funct7==0 || funct7==7'h20):1'b1;
     7'h03: legal=funct3==0 || funct3==1 || funct3==2 || funct3==4 || funct3==5;
     7'h23: legal=funct3<=2;
     7'h63: legal=funct3==0 || funct3==1 || funct3>=4;
     7'h67: legal=funct3==0;
     7'h37,7'h17,7'h6f: legal=1;
     7'h0f: legal=funct3==0;
     default: legal=0;
   endcase
 end
 wire bad_exec=!legal || cu_trap || (mem_read && load_invalid) ||
               (mem_write && store_invalid) || target_invalid;
 assign imem_req_valid=!rst && state==FETCH_REQ && pc_aligned;
 assign imem_resp_ready=!rst && state==FETCH_RESP;
 assign instruction_capture=imem_resp_ready && imem_resp_valid && !imem_resp_error;
 assign dmem_req_valid=!rst && state==DATA_REQ;
 assign dmem_resp_ready=!rst && state==DATA_RESP;
 assign m_start=!rst && state==EXEC && is_m && !bad_exec && !m_busy;
 assign retire=!rst && ((state==EXEC && !bad_exec && !is_m && !mem_read && !mem_write)
     || (state==DATA_RESP && dmem_resp_valid && !dmem_resp_error)
     || (state==M_WAIT && m_done));
 assign rf_commit=!rst && (
         (state==EXEC && legal && !is_m &&
          !mem_read && !jump_target_invalid)
         || (state==DATA_RESP && dmem_resp_valid &&
             !dmem_resp_error && mem_read)
         || (state==M_WAIT && m_done));
 assign trap=state==HALT;
 always @(posedge clk) begin
   if(rst)state<=FETCH_REQ;
   else case(state)
     FETCH_REQ: if(!pc_aligned)state<=HALT;else if(imem_req_ready)state<=FETCH_RESP;
     FETCH_RESP: if(imem_resp_valid)state<=imem_resp_error?HALT:EXEC;
     EXEC: if(bad_exec)state<=HALT;
       else if(is_m)begin if(!m_busy)state<=M_WAIT;end
       else if(mem_read || mem_write)state<=DATA_REQ;
       else state<=FETCH_REQ;
     DATA_REQ: if(dmem_req_ready)state<=DATA_RESP;
     DATA_RESP: if(dmem_resp_valid)state<=dmem_resp_error?HALT:FETCH_REQ;
     M_WAIT: if(m_done)state<=FETCH_REQ;
     HALT: state<=HALT;
     default: state<=HALT;
   endcase
 end
endmodule
