
// Extension M wrapper; selected muldiv datapath is unmodified.
// The unpipelined core holds instruction and RF operands until done.
module rv32im_m_extension(
 input wire clk,rst,start,
 input wire [2:0] funct3,
 input wire [31:0] operand_a,operand_b,alu_result,
 output wire busy,done,
 output wire [31:0] result,
 output wire alu_override,
 output wire [31:0] correction_a,correction_b
);
 localparam IDLE=0,WAIT_M=1,CORR_A=2,CORR_B=3,FINISH=4;
 reg [2:0] state;
 reg [31:0] high_work;
 wire raw_busy,raw_done;
 wire [63:0] product;
 wire high_signed=funct3==1 || funct3==2;
 wire accept=start && state==IDLE && !raw_busy && !rst;
 muldiv u_muldiv(.clk(clk),.rst(rst),.start(accept),
    .divide(funct3[2]),.signed_mode(!funct3[0]),.remainder_mode(funct3[1]),
    .operand_a(operand_a),.operand_b(operand_b),.busy(raw_busy),.done(raw_done),.product(product));
 assign busy=state!=IDLE || raw_busy;
 assign done=!rst && ((state==WAIT_M && raw_done && !high_signed) || state==FINISH);
 assign result=high_signed?high_work:funct3==3?product[63:32]:product[31:0];
 assign alu_override=state==CORR_A || state==CORR_B;
 assign correction_a=high_work;
 assign correction_b=state==CORR_A?operand_b:operand_a;
 always @(posedge clk) begin
   if(rst)state<=IDLE;
   else case(state)
     IDLE: if(accept)state<=WAIT_M;
     WAIT_M: if(raw_done)begin
       if(high_signed)begin high_work<=product[63:32];state<=CORR_A;end
       else state<=IDLE;
     end
     CORR_A: begin if(operand_a[31])high_work<=alu_result;state<=CORR_B;end
     CORR_B: begin if(funct3==1 && operand_b[31])high_work<=alu_result;state<=FINISH;end
     FINISH: state<=IDLE;
     default: state<=IDLE;
   endcase
 end
endmodule
