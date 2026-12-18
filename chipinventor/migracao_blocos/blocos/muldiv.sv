module muldiv(input wire clk,rst,start,
 input wire divide,signed_mode,remainder_mode,
 input wire [31:0] operand_a,operand_b,
 output reg busy,done,output wire [63:0] product);
localparam IDLE=0, MUL_RUN=1, DA=2, DB=3, DRUN=4, DF=5, ZERO=6,
 DA_W=7, DB_W=8, DRUN_W=9, DF_W=10, DF_PREP=11;
reg [3:0] state;
reg [4:0] count;
reg [31:0] a,q,s,c;
reg carry;
reg mode_div,neg_a,neg_b,neg_out,want_rem;
wire [31:0] ns,nc;
wire ncarry;
wire [7:0] low;
csa_step step(.a(a),.s(s),.c(c),.carry(carry),.digit(q[7:0]),.ns(ns),.nc(nc),.ncarry(ncarry),.low(low));
wire [31:0] mag=want_rem?s:q;
wire [32:0] shifted={s,q[31]};
wire d_run=state==DRUN, d_a=state==DA, d_b=state==DB, d_fin=state==DF;
wire [32:0] dx={33{d_run}}&shifted;
wire [32:0] dy=({33{d_run|d_b}}&{1'b0,a})|({33{d_a}}&{1'b0,q})|({33{d_fin}}&{1'b0,q});
  wire [3:0] final_hi_pg, final_hi_gg;
  wire [31:0] final_hi;
  wire [8:0] final_hi_u0 = {1'b0,s[0 +: 8]} + {1'b0,c[0 +: 8]};
  assign final_hi_pg[0] = &(s[0 +: 8] ^ c[0 +: 8]);
  assign final_hi_gg[0] = final_hi_u0[8];
  wire [8:0] final_hi_u1 = {1'b0,s[8 +: 8]} + {1'b0,c[8 +: 8]};
  assign final_hi_pg[1] = &(s[8 +: 8] ^ c[8 +: 8]);
  assign final_hi_gg[1] = final_hi_u1[8];
  wire [8:0] final_hi_u2 = {1'b0,s[16 +: 8]} + {1'b0,c[16 +: 8]};
  assign final_hi_pg[2] = &(s[16 +: 8] ^ c[16 +: 8]);
  assign final_hi_gg[2] = final_hi_u2[8];
  wire [8:0] final_hi_u3 = {1'b0,s[24 +: 8]} + {1'b0,c[24 +: 8]};
  assign final_hi_pg[3] = &(s[24 +: 8] ^ c[24 +: 8]);
  assign final_hi_gg[3] = final_hi_u3[8];
  wire [3:0] final_higrp_p0, final_higrp_g0;
  assign final_higrp_p0[0] = final_hi_pg[0];
  assign final_higrp_g0[0] = final_hi_gg[0];
  assign final_higrp_p0[1] = final_hi_pg[1] & final_hi_pg[0];
  assign final_higrp_g0[1] = final_hi_gg[1] | (final_hi_pg[1] & final_hi_gg[0]);
  assign final_higrp_p0[2] = final_hi_pg[2] & final_hi_pg[1];
  assign final_higrp_g0[2] = final_hi_gg[2] | (final_hi_pg[2] & final_hi_gg[1]);
  assign final_higrp_p0[3] = final_hi_pg[3] & final_hi_pg[2];
  assign final_higrp_g0[3] = final_hi_gg[3] | (final_hi_pg[3] & final_hi_gg[2]);
  wire [3:0] final_higrp_p1, final_higrp_g1;
  assign final_higrp_p1[0] = final_higrp_p0[0];
  assign final_higrp_g1[0] = final_higrp_g0[0];
  assign final_higrp_p1[1] = final_higrp_p0[1];
  assign final_higrp_g1[1] = final_higrp_g0[1];
  assign final_higrp_p1[2] = final_higrp_p0[2] & final_higrp_p0[0];
  assign final_higrp_g1[2] = final_higrp_g0[2] | (final_higrp_p0[2] & final_higrp_g0[0]);
  assign final_higrp_p1[3] = final_higrp_p0[3] & final_higrp_p0[1];
  assign final_higrp_g1[3] = final_higrp_g0[3] | (final_higrp_p0[3] & final_higrp_g0[1]);
  assign final_hi[0 +: 8] = s[0 +: 8] + c[0 +: 8] + carry;
  assign final_hi[8 +: 8] = s[8 +: 8] + c[8 +: 8] + (final_higrp_g1[0] | (final_higrp_p1[0] & carry));
  assign final_hi[16 +: 8] = s[16 +: 8] + c[16 +: 8] + (final_higrp_g1[1] | (final_higrp_p1[1] & carry));
  assign final_hi[24 +: 8] = s[24 +: 8] + c[24 +: 8] + (final_higrp_g1[2] | (final_higrp_p1[2] & carry));
wire [31:0] hi=final_hi;
wire [32:0] inv_dy=~dy;
  wire [4:0] div_result_pg, div_result_gg;
  wire [32:0] div_result;
  wire [8:0] div_result_u0 = {1'b0,dx[0 +: 8]} + {1'b0,inv_dy[0 +: 8]};
  assign div_result_pg[0] = &(dx[0 +: 8] ^ inv_dy[0 +: 8]);
  assign div_result_gg[0] = div_result_u0[8];
  wire [8:0] div_result_u1 = {1'b0,dx[8 +: 8]} + {1'b0,inv_dy[8 +: 8]};
  assign div_result_pg[1] = &(dx[8 +: 8] ^ inv_dy[8 +: 8]);
  assign div_result_gg[1] = div_result_u1[8];
  wire [8:0] div_result_u2 = {1'b0,dx[16 +: 8]} + {1'b0,inv_dy[16 +: 8]};
  assign div_result_pg[2] = &(dx[16 +: 8] ^ inv_dy[16 +: 8]);
  assign div_result_gg[2] = div_result_u2[8];
  wire [8:0] div_result_u3 = {1'b0,dx[24 +: 8]} + {1'b0,inv_dy[24 +: 8]};
  assign div_result_pg[3] = &(dx[24 +: 8] ^ inv_dy[24 +: 8]);
  assign div_result_gg[3] = div_result_u3[8];
  wire [1:0] div_result_u4 = {1'b0,dx[32 +: 1]} + {1'b0,inv_dy[32 +: 1]};
  assign div_result_pg[4] = &(dx[32 +: 1] ^ inv_dy[32 +: 1]);
  assign div_result_gg[4] = div_result_u4[1];
  wire [4:0] div_resultgrp_p0, div_resultgrp_g0;
  assign div_resultgrp_p0[0] = div_result_pg[0];
  assign div_resultgrp_g0[0] = div_result_gg[0];
  assign div_resultgrp_p0[1] = div_result_pg[1] & div_result_pg[0];
  assign div_resultgrp_g0[1] = div_result_gg[1] | (div_result_pg[1] & div_result_gg[0]);
  assign div_resultgrp_p0[2] = div_result_pg[2] & div_result_pg[1];
  assign div_resultgrp_g0[2] = div_result_gg[2] | (div_result_pg[2] & div_result_gg[1]);
  assign div_resultgrp_p0[3] = div_result_pg[3] & div_result_pg[2];
  assign div_resultgrp_g0[3] = div_result_gg[3] | (div_result_pg[3] & div_result_gg[2]);
  assign div_resultgrp_p0[4] = div_result_pg[4] & div_result_pg[3];
  assign div_resultgrp_g0[4] = div_result_gg[4] | (div_result_pg[4] & div_result_gg[3]);
  wire [4:0] div_resultgrp_p1, div_resultgrp_g1;
  assign div_resultgrp_p1[0] = div_resultgrp_p0[0];
  assign div_resultgrp_g1[0] = div_resultgrp_g0[0];
  assign div_resultgrp_p1[1] = div_resultgrp_p0[1];
  assign div_resultgrp_g1[1] = div_resultgrp_g0[1];
  assign div_resultgrp_p1[2] = div_resultgrp_p0[2] & div_resultgrp_p0[0];
  assign div_resultgrp_g1[2] = div_resultgrp_g0[2] | (div_resultgrp_p0[2] & div_resultgrp_g0[0]);
  assign div_resultgrp_p1[3] = div_resultgrp_p0[3] & div_resultgrp_p0[1];
  assign div_resultgrp_g1[3] = div_resultgrp_g0[3] | (div_resultgrp_p0[3] & div_resultgrp_g0[1]);
  assign div_resultgrp_p1[4] = div_resultgrp_p0[4] & div_resultgrp_p0[2];
  assign div_resultgrp_g1[4] = div_resultgrp_g0[4] | (div_resultgrp_p0[4] & div_resultgrp_g0[2]);
  wire [4:0] div_resultgrp_p2, div_resultgrp_g2;
  assign div_resultgrp_p2[0] = div_resultgrp_p1[0];
  assign div_resultgrp_g2[0] = div_resultgrp_g1[0];
  assign div_resultgrp_p2[1] = div_resultgrp_p1[1];
  assign div_resultgrp_g2[1] = div_resultgrp_g1[1];
  assign div_resultgrp_p2[2] = div_resultgrp_p1[2];
  assign div_resultgrp_g2[2] = div_resultgrp_g1[2];
  assign div_resultgrp_p2[3] = div_resultgrp_p1[3];
  assign div_resultgrp_g2[3] = div_resultgrp_g1[3];
  assign div_resultgrp_p2[4] = div_resultgrp_p1[4] & div_resultgrp_p1[0];
  assign div_resultgrp_g2[4] = div_resultgrp_g1[4] | (div_resultgrp_p1[4] & div_resultgrp_g1[0]);
  assign div_result[0 +: 8] = dx[0 +: 8] + inv_dy[0 +: 8] + 1'b1;
  assign div_result[8 +: 8] = dx[8 +: 8] + inv_dy[8 +: 8] + (div_resultgrp_g2[0] | (div_resultgrp_p2[0] & 1'b1));
  assign div_result[16 +: 8] = dx[16 +: 8] + inv_dy[16 +: 8] + (div_resultgrp_g2[1] | (div_resultgrp_p2[1] & 1'b1));
  assign div_result[24 +: 8] = dx[24 +: 8] + inv_dy[24 +: 8] + (div_resultgrp_g2[2] | (div_resultgrp_p2[2] & 1'b1));
  assign div_result[32 +: 1] = dx[32 +: 1] + inv_dy[32 +: 1] + (div_resultgrp_g2[3] | (div_resultgrp_p2[3] & 1'b1));
wire [32:0] dz=div_result;
assign product=mode_div?{32'b0,q}:{hi,q};
always @(posedge clk) begin
 if(rst) begin state<=IDLE;count<=0;busy<=0;done<=0;mode_div<=0;end
 else begin done<=0;
 case(state)
 IDLE: if(start) begin
   busy<=1; count<=0; mode_div<=divide; s<=0; c<=0; carry<=0;
   if(!divide) begin a<=operand_a; q<=operand_b; state<=MUL_RUN; end
   else begin
     q<=operand_a; a<=operand_b;
     neg_a<=signed_mode&&operand_a[31]; neg_b<=signed_mode&&operand_b[31];
     neg_out<=signed_mode&&(remainder_mode?operand_a[31]:(operand_a[31]^operand_b[31]));
     want_rem<=remainder_mode;
     if(operand_b==0) begin q<=remainder_mode?operand_a:32'hffffffff;state<=ZERO;end
     else state<=DA;
   end
 end
 MUL_RUN: begin
   s<=ns; c<=nc; carry<=ncarry; q<={low,q[31:8]};
   if(count==3) begin state<=IDLE;busy<=0;done<=1;end
   else count<=count+1'b1;
 end
 ZERO: begin state<=IDLE;busy<=0;done<=1;end
DA: begin c<=dz[31:0];state<=DA_W;end
 DA_W: begin if(neg_a)q<=c;state<=DB;end
 DB: begin c<=dz[31:0];state<=DB_W;end
 DB_W: begin if(neg_b)a<=c;state<=DRUN;end
 DRUN: begin c<=dz[31:0];carry<=dz[32];state<=DRUN_W;end
 DRUN_W: begin
   s<=carry?shifted[31:0]:c; q<={q[30:0],~carry};
   if(count==31) state<=DF_PREP; else begin count<=count+1'b1;state<=DRUN;end
 end
 DF_PREP: begin q<=mag;state<=DF;end
 DF: begin c<=dz[31:0];state<=DF_W;end
 DF_W: begin q<=neg_out?c:q;state<=IDLE;busy<=0;done<=1;end
default: begin state<=IDLE;busy<=0;end
endcase end end endmodule
