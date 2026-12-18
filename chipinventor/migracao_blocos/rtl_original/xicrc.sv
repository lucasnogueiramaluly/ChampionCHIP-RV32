
// Provisional convention: rs1[15:0] is seed, rs2 holds low 8/16/32 data bits.
// POLY is the normal (unreflected) representation. No implicit initial/final
// XOR, apart from explicitly configured XOR_OUT. Confirm official convention.
module xicrc #(
 parameter [15:0] POLY=16'h1021,
 parameter LSB_FIRST=0, SWAP_OPERANDS=0, LOW_BYTE_FIRST=0,
 parameter [15:0] XOR_OUT=16'h0000
)(
 input wire [31:0] operand_a,operand_b,
 input wire [1:0] size,
 output reg [31:0] result
);
 wire [15:0] seed=SWAP_OPERANDS?operand_b[15:0]:operand_a[15:0];
 wire [31:0] data=SWAP_OPERANDS?operand_a:operand_b;
 function automatic [15:0] reverse16(input [15:0] x);
 integer j;
 begin for(j=0;j<16;j=j+1)reverse16[j]=x[15-j];end
 endfunction
 localparam [15:0] REF_POLY=reverse16(POLY);
 function automatic [15:0] crc_byte(input [15:0] c,input [7:0] d);
 reg [15:0] r;
 integer i;
 begin
   r=c;
   for(i=0;i<8;i=i+1)begin
     if(LSB_FIRST)r=(r>>1)^((r[0]^d[i])?REF_POLY:16'b0);
     else r=(r<<1)^((r[15]^d[7-i])?POLY:16'b0);
   end
   crc_byte=r;
 end
 endfunction
 wire [15:0] b0=crc_byte(seed,data[7:0]);
 wire [15:0] low16=crc_byte(b0,data[15:8]);
 wire [15:0] low24=crc_byte(low16,data[23:16]);
 wire [15:0] low32=crc_byte(low24,data[31:24]);
 wire [15:0] high16=crc_byte(crc_byte(seed,data[15:8]),data[7:0]);
 wire [15:0] high32=crc_byte(crc_byte(crc_byte(crc_byte(seed,data[31:24]),data[23:16]),data[15:8]),data[7:0]);
 always @* case(size)
   0:result={16'b0,b0^XOR_OUT};
   1:result={16'b0,(LOW_BYTE_FIRST?low16:high16)^XOR_OUT};
   2:result={16'b0,(LOW_BYTE_FIRST?low32:high32)^XOR_OUT};
   default:result=0;
 endcase
endmodule
