
module rv32im_core #(
 parameter [31:0] RESET_ADDRESS=32'h00400000,
 parameter ENABLE_DIV=1,
 parameter [15:0] CRC_POLY=16'h1021,
 parameter CRC_LSB_FIRST=0,CRC_SWAP_OPERANDS=0,CRC_LOW_BYTE_FIRST=0,
 parameter [15:0] CRC_XOR_OUT=0,
 parameter FORWARD=1
)(
 input wire clk,rst,
 output wire imem_req_valid,input wire imem_req_ready,
 output wire [29:0] imem_req_addr,
 input wire imem_resp_valid,output wire imem_resp_ready,
 input wire [31:0] imem_resp_data,input wire imem_resp_error,
 output wire dmem_req_valid,input wire dmem_req_ready,
 output wire [29:0] dmem_req_addr,output wire dmem_req_write,
 output wire [31:0] dmem_req_wdata,output wire [3:0] dmem_req_mask,
 input wire dmem_resp_valid,output wire dmem_resp_ready,
 input wire [31:0] dmem_resp_data,input wire dmem_resp_error,
 output reg trap
);
 // IF: one outstanding request, tag with fetch PC; discard wrong-path response.
 reg [31:0] pc;
 reg fetch_pending,fetch_discard;
 reg fetch_held,fetch_offer_discard;
 reg [31:0] fetch_held_pc;
 reg [31:0] fetch_pc;
 reg halt_pending;
 reg [31:0] trap_pc,trap_instruction;

 // IF/ID: three slots including a skid buffer for the shared ROM.
 // Request credit does not depend on EX resolve/ID issue in the same cycle.
 reg [1:0] fifo_count;
 reg [64:0] fifo0,fifo1,fifo2;
 reg [1:0] fifo_head,fifo_tail;
 wire [64:0] fifo_front=
   ({65{fifo_head==0}} & fifo0) |
   ({65{fifo_head==1}} & fifo1) |
   ({65{fifo_head==2}} & fifo2);
 wire id_valid=fifo_count!=0;
 wire id_error=fifo_front[64];
 wire [31:0] id_pc=fifo_front[63:32],id_instr=fifo_front[31:0];
 // ID/EX: all decoder outputs, immediate and PC-relative sums registered.
 reg ex_valid,ex_error,m_started;
 reg [31:0] ex_pc,ex_instr,ex_a,ex_b,immediate,pc_plus_4,pc_plus_imm;
 reg is_m,is_crc,branch,mem_read,cu_mem_write,alu_src,cu_reg_write,jump,jalr,cu_trap,legal;
 reg ex_use_rs1,ex_use_rs2;
 reg sel_mem_a,sel_mem_b,sel_wb_a,sel_wb_b;
 reg [2:0] wb_select,load_type;
 reg [1:0] store_type;
 reg [3:0] alu_op;
 // EX/MEM
 reg mem_valid,mem_exception,mem_load,mem_store,mem_regwrite,mem_sent;
 reg [31:0] mem_pc,mem_instr,mem_result,mem_address,mem_wdata;
 reg [3:0] mem_mask;
 // MEM/WB
 reg wb_valid,wb_exception,wb_regwrite;
 reg [31:0] wb_pc,wb_instr,wb_result;

 // ID: parallel decode, immediate, and PC-relative targets.
 wire [6:0] opcode=id_instr[6:0],funct7=id_instr[31:25];
 wire [2:0] funct3=id_instr[14:12],ex_funct3=ex_instr[14:12];
 wire id_is_m=opcode==7'h33&&funct7==1;
 wire id_is_crc=opcode==7'h33&&funct7==7'h40;
 wire id_branch,id_mem_read,id_mem_write,id_alu_src,id_reg_write,id_jump,id_jalr,id_cu_trap;
 wire [2:0] id_wb_select,id_load_type;
 wire [1:0] id_store_type;
 wire [3:0] id_alu_op;
 control_unit u_cu(.opcode(opcode),.funct3(funct3),.funct7(funct7),
 .branch(id_branch),.mem_read(id_mem_read),.wb_select(id_wb_select),.alu_op(id_alu_op),
 .mem_write(id_mem_write),.alu_src(id_alu_src),.reg_write(id_reg_write),
 .jump(id_jump),.jalr(id_jalr),.load_type(id_load_type),.store_type(id_store_type),.trap(id_cu_trap));
 wire [31:0] id_imm,id_pc4,id_pcimm;
 imm_gen u_imm_gen(.instruction(id_instr),.immediate(id_imm));
 pc_plus_4 u_pc_plus_four(.current_pc(id_pc),.next_pc(id_pc4));
 pc_plus_imm u_pc_plus_imm(.current_pc(id_pc),.imm(id_imm),.next_pc(id_pcimm));
 // EX: normal EX/MEM and MEM/WB forwarding, no EX -> ID data bypass.
 wire [31:0] alu_b_input,alu_result,next_pc,forward_a,forward_b;
 wire equal,greater,branch_taken;
 wire m_busy,m_done,alu_override;
 wire [31:0] m_result,correction_a,correction_b;
 alu_src_mux u_alu_src_mux(.alu_src(alu_src),.register_data(forward_b),
   .immediate(immediate),.alu_b_input(alu_b_input));
 alu u_alu(.ALUOP(alu_override?4'b1000:alu_op),
 .A(alu_override?correction_a:forward_a),.B(alu_override?correction_b:alu_b_input),
 .result(alu_result),.equal(equal),.greater(greater));
 branch_control u_branch_control(.branch(branch),.funct3(ex_funct3),.greater(greater),
 .equal(equal),.branch_taken(branch_taken));
 next_pc_logic u_next_pc_logic(.branch_taken(branch_taken),.jump(jump),.jalr(jalr),
 .pc_plus_4(pc_plus_4),.pc_plus_imm(pc_plus_imm),.alu_result(alu_result),.next_pc(next_pc));
 wire [1:0] address_low=forward_a[1:0]+immediate[1:0];
 wire [31:0] ex_store_data,unused_load;
 wire [3:0] ex_store_mask;
 wire load_invalid,store_invalid;
 store_unit u_store_unit(.offset(address_low),.store_type(store_type),
 .store_data(forward_b),.byte_mask(ex_store_mask),.write_data(ex_store_data),.access_is_invalid(store_invalid));
 load_unit u_load_check(.offset(address_low),.memory_data(32'b0),.load_type(load_type),
 .load_data(unused_load),.access_is_invalid(load_invalid));
 wire [31:0] normal_result,crc_result;
 writeback_mux u_writeback_mux(.wb_select(wb_select),.alu_result(alu_result),
 .immediate(immediate),.pc_plus_4(pc_plus_4),.pc_plus_imm(pc_plus_imm),
 .load_data(32'b0),.rd_input_data(normal_result));
 xicrc #(.POLY(CRC_POLY),.LSB_FIRST(CRC_LSB_FIRST),.SWAP_OPERANDS(CRC_SWAP_OPERANDS),
 .LOW_BYTE_FIRST(CRC_LOW_BYTE_FIRST),.XOR_OUT(CRC_XOR_OUT)) u_crc(
 .operand_a(forward_a),.operand_b(forward_b),.size(ex_instr[13:12]),.result(crc_result));
 wire [31:0] ex_result=is_m?m_result:is_crc?crc_result:normal_result;
 reg id_legal;
 always @* begin
   id_legal=0;
   case(opcode)
     7'h33:id_legal=funct7==0 || (funct7==1 && (ENABLE_DIV || !funct3[2]))
       || (funct7==7'h40 && funct3<=2) || (funct7==7'h20 && (funct3==0 || funct3==5));
     7'h13:id_legal=(funct3==1)?funct7==0:(funct3==5)?(funct7==0 || funct7==7'h20):1'b1;
     7'h03:id_legal=funct3==0 || funct3==1 || funct3==2 || funct3==4 || funct3==5;
     7'h23:id_legal=funct3<=2;
     7'h63:id_legal=funct3==0 || funct3==1 || funct3>=4;
     7'h67:id_legal=funct3==0;
     7'h37,7'h17,7'h6f:id_legal=1;
     7'h0f:id_legal=funct3==0;
     default:id_legal=0;
   endcase
 end
 wire ex_bad=ex_error || !legal || cu_trap || (mem_read&&load_invalid) ||
 (cu_mem_write&&store_invalid) || ((jump||branch_taken) && (jalr?address_low[1]:immediate[1]));

 // MEM stage: stable payload, request issued once, response/ACK required.
 wire mem_access=(mem_load||mem_store)&&!mem_exception;
 assign dmem_req_valid=!rst&&mem_valid&&mem_access&&!mem_sent;
 assign dmem_req_addr=mem_address[31:2];
 assign dmem_req_write=mem_store;
 assign dmem_req_wdata=mem_wdata;
 assign dmem_req_mask=mem_mask;
 assign dmem_resp_ready=!rst&&mem_valid&&mem_access&&mem_sent;
 wire mem_response=dmem_resp_ready&&dmem_resp_valid;
 wire mem_pop=mem_valid&&(!mem_access||mem_response);
 wire mem_fault_now=mem_response&&dmem_resp_error;
 wire [31:0] mem_load_data,mem_wb_result;
 wire unused_invalid;
 load_unit u_load_unit(.offset(mem_address[1:0]),.memory_data(dmem_resp_data),
 .load_type(mem_instr[14:12]),.load_data(mem_load_data),.access_is_invalid(unused_invalid));
 assign mem_wb_result=mem_load?mem_load_data:mem_result;
 wire mem_slot=!mem_valid||mem_pop;
 // M owns EX until done. Do not start behind an unfinished older memory op.
 wire m_start=!rst&&ex_valid&&is_m&&!ex_bad&&!m_started&&!m_busy&&mem_slot&&!ex_load_wait&&!mem_fault_now&&!halt_pending;
 rv32im_m_extension u_m_extension(.clk(clk),.rst(rst),.start(m_start),
 .funct3(ENABLE_DIV?ex_funct3:{1'b0,ex_funct3[1:0]}),.operand_a(forward_a),.operand_b(forward_b),
 .alu_result(alu_result),.busy(m_busy),.done(m_done),.result(m_result),
 .alu_override(alu_override),.correction_a(correction_a),.correction_b(correction_b));
 wire ex_fire=ex_valid&&mem_slot&&!ex_load_wait&&!mem_fault_now&&!halt_pending&&(!is_m||ex_bad||m_done);
 wire ex_halt=ex_fire&&ex_bad;
 wire redirect=ex_fire&&!ex_bad&&(jump||branch_taken);
 wire kill_front=redirect||ex_halt||mem_fault_now||halt_pending;

 // WB: architectural state changes only on retirement.
 wire retire=!rst&&wb_valid&&!wb_exception;
 wire [31:0] retire_pc=wb_pc;
 wire [31:0] retire_instruction=wb_instr;
 wire [4:0] id_rs1=id_instr[19:15],id_rs2=id_instr[24:20];
 wire [31:0] rs1_data,rs2_data;
 register_file u_rf(.clk(clk),.write_enable(retire&&wb_regwrite),
 .rs1(id_rs1),.rs2(id_rs2),.rd(wb_instr[11:7]),.write_data(wb_result),
 .rs1_data(rs1_data),.rs2_data(rs2_data));

 // Hazard unit: load-use interlock and normal bypass from MEM/WB.
 wire [6:0] id_opcode=id_instr[6:0];
 wire use_rs1=id_opcode==7'h33||id_opcode==7'h13||id_opcode==7'h03||
 id_opcode==7'h23||id_opcode==7'h63||id_opcode==7'h67;
 wire use_rs2=id_opcode==7'h33||id_opcode==7'h23||id_opcode==7'h63;
 wire [4:0] ex_rd=ex_instr[11:7],mem_rd=mem_instr[11:7],wb_rd=wb_instr[11:7];
 wire [4:0] ex_rs1=ex_instr[19:15],ex_rs2=ex_instr[24:20];
 wire ex_writes=ex_valid&&cu_reg_write&&ex_rd!=0;
 wire mem_writes=mem_valid&&mem_regwrite&&!mem_exception&&mem_rd!=0;
 wire wb_writes=wb_valid&&wb_regwrite&&!wb_exception&&wb_rd!=0;
 wire id_ex_dep=ex_writes&&((use_rs1&&id_rs1==ex_rd)||(use_rs2&&id_rs2==ex_rd));
 wire id_mem_dep=mem_writes&&((use_rs1&&id_rs1==mem_rd)||(use_rs2&&id_rs2==mem_rd));
 wire id_stall=(id_ex_dep&&(!FORWARD||mem_read))||(!FORWARD&&id_mem_dep);
 wire dep_ex_a=use_rs1&&ex_writes&&id_rs1==ex_rd;
 wire dep_ex_b=use_rs2&&ex_writes&&id_rs2==ex_rd;
 wire dep_mem_a=use_rs1&&mem_writes&&id_rs1==mem_rd;
 wire dep_mem_b=use_rs2&&mem_writes&&id_rs2==mem_rd;

 wire ex_load_wait=FORWARD&&mem_load&&(sel_mem_a||sel_mem_b);

 assign forward_a=
   ({32{sel_mem_a}} & mem_result) |
   ({32{sel_wb_a}} & wb_result) |
   ({32{!sel_mem_a&&!sel_wb_a}} & ex_a);

 assign forward_b=
   ({32{sel_mem_b}} & mem_result) |
   ({32{sel_wb_b}} & wb_result) |
   ({32{!sel_mem_b&&!sel_wb_b}} & ex_b);
 // WB -> ID is a same-edge register-file read/write bypass, not EX forwarding.
 wire [31:0] id_a=(!use_rs1||id_rs1==0)?32'b0:
   (wb_writes&&wb_rd==id_rs1)?wb_result:rs1_data;
 wire [31:0] id_b=(!use_rs2||id_rs2==0)?32'b0:
   (wb_writes&&wb_rd==id_rs2)?wb_result:rs2_data;
 wire id_issue=id_valid&&(!ex_valid||ex_fire)&&!kill_front&&!id_stall;

 // IF: reserve one more FIFO slot before offering a fetch. A simultaneous
 // response/next request is supported; a held request keeps its address.
 assign imem_resp_ready=!rst&&fetch_pending;
 wire fetch_response=imem_resp_ready&&imem_resp_valid;
 assign imem_req_valid=!rst&&(fetch_held||
   ((!fetch_pending||fetch_response)&&fifo_count<2&&!halt_pending&&!trap));
 assign imem_req_addr=fetch_held?fetch_held_pc[31:2]:pc[31:2];
 wire fetch_accept=imem_req_valid&&imem_req_ready;
 wire fetch_capture=fetch_response&&!fetch_discard&&!kill_front;
 wire [64:0] fetch_entry={imem_resp_error,fetch_pc,imem_resp_data};
 always @(posedge clk) begin
   if(rst)pc<=RESET_ADDRESS;
   else if(redirect)pc<=next_pc;
   else if(fetch_accept&&!fetch_offer_discard&&!kill_front)pc<=pc+32'd4;
 end

 always @(posedge clk) begin
   if(rst)begin
     fetch_pending<=0;fetch_discard<=0;fetch_held<=0;fetch_offer_discard<=0;fifo_count<=0;fifo_head<=0;fifo_tail<=0;ex_valid<=0;mem_valid<=0;
     wb_valid<=0;mem_sent<=0;m_started<=0;halt_pending<=0;trap<=0;
   end else begin
     if(!fetch_held)fetch_held_pc<=pc;
     if(imem_req_valid&&!imem_req_ready&&!fetch_held)begin
       fetch_held<=1;fetch_offer_discard<=kill_front;
     end
     if(kill_front&&fetch_held)fetch_offer_discard<=1;
     if(fetch_response)begin fetch_pending<=0;fetch_discard<=0;end
     else if(kill_front&&fetch_pending)fetch_discard<=1;
     // New request must override consumption of the previous response.
     if(fetch_accept)begin
       fetch_pending<=1;fetch_discard<=fetch_offer_discard||kill_front;
       fetch_pc<=fetch_held?fetch_held_pc:pc;
       fetch_held<=0;fetch_offer_discard<=0;
     end
     if(fetch_response&&!fetch_discard)begin
       case(fifo_tail)
         0:fifo0<=fetch_entry;
         1:fifo1<=fetch_entry;
         2:fifo2<=fetch_entry;
         default:;
       endcase
     end

     if(kill_front)begin
       fifo_count<=0;
       fifo_head<=0;
       fifo_tail<=0;
     end else begin
       case({fetch_capture,id_issue})
         2'b10:fifo_count<=fifo_count+1'b1;
         2'b01:fifo_count<=fifo_count-1'b1;
         default:;
       endcase
       if(id_issue)
         fifo_head<=fifo_head==2?0:fifo_head+1'b1;
       if(fetch_capture)
         fifo_tail<=fifo_tail==2?0:fifo_tail+1'b1;
     end

     if(mem_fault_now||halt_pending)
       ex_valid<=0;
     else if(!ex_valid||ex_fire)
       ex_valid<=id_issue;

     if(mem_fault_now||halt_pending)begin m_started<=0;end
     else if(id_valid&&(!ex_valid||ex_fire))begin
       ex_pc<=id_pc;ex_instr<=id_instr;ex_error<=id_error;
       ex_a<=id_a;ex_b<=id_b;m_started<=0;
       immediate<=id_imm;pc_plus_4<=id_pc4;pc_plus_imm<=id_pcimm;
       is_m<=id_is_m;is_crc<=id_is_crc;branch<=id_branch;
       mem_read<=id_mem_read;cu_mem_write<=id_mem_write;alu_src<=id_alu_src;
       cu_reg_write<=id_reg_write;jump<=id_jump;jalr<=id_jalr;
       cu_trap<=id_cu_trap;legal<=id_legal;wb_select<=id_wb_select;
       load_type<=id_load_type;store_type<=id_store_type;alu_op<=id_alu_op;
       ex_use_rs1<=use_rs1;ex_use_rs2<=use_rs2;
       sel_mem_a<=FORWARD&&(dep_ex_a||(dep_mem_a&&!mem_pop));
       sel_mem_b<=FORWARD&&(dep_ex_b||(dep_mem_b&&!mem_pop));
       sel_wb_a<=FORWARD&&!dep_ex_a&&dep_mem_a&&mem_pop;
       sel_wb_b<=FORWARD&&!dep_ex_b&&dep_mem_b&&mem_pop;
     end else if(ex_fire)begin m_started<=0;end
     else if(m_start)begin
       // The shared M unit uses these operands during high-half correction.
       m_started<=1;ex_a<=forward_a;ex_b<=forward_b;
       sel_mem_a<=0;sel_mem_b<=0;
       sel_wb_a<=0;sel_wb_b<=0;
     end else if(ex_valid&&!m_started&&FORWARD)begin
       // A stalled EX must remember a value retiring from WB; otherwise the
       // forwarding source vanishes before EX is allowed to fire.
       if(sel_wb_a)begin
         ex_a<=wb_result;sel_wb_a<=0;
       end
       if(sel_wb_b)begin
         ex_b<=wb_result;sel_wb_b<=0;
       end
       if(sel_mem_a&&mem_pop)begin
         sel_mem_a<=0;sel_wb_a<=1;
       end
       if(sel_mem_b&&mem_pop)begin
         sel_mem_b<=0;sel_wb_b<=1;
       end
     end

     if(ex_fire)begin
       mem_valid<=1;mem_pc<=ex_pc;mem_instr<=ex_instr;mem_exception<=ex_bad;
       mem_load<=mem_read;mem_store<=cu_mem_write;mem_regwrite<=cu_reg_write&&!ex_bad;
       mem_result<=ex_result;mem_address<=alu_result;mem_wdata<=ex_store_data;mem_mask<=ex_store_mask;
       mem_sent<=0;
     end else if(mem_pop)begin mem_valid<=0;mem_sent<=0;end
     else if(dmem_req_valid&&dmem_req_ready)mem_sent<=1;

     wb_valid<=mem_pop;
     if(mem_pop)begin
       wb_pc<=mem_pc;wb_instr<=mem_instr;wb_result<=mem_wb_result;
       wb_regwrite<=mem_regwrite;wb_exception<=mem_exception||mem_fault_now;
     end
     if(ex_halt||mem_fault_now)halt_pending<=1;
     if(wb_valid&&wb_exception)begin
       trap<=1;trap_pc<=wb_pc;trap_instruction<=wb_instr;
     end
   end
 end
endmodule
