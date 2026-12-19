module barrel_shifter(input [31:0] data, input right, input sig, input [4:0] offset, output [31:0] shifted);
wire ext=right & sig & data[31];
wire [31:0] s0=right ? data : {data[0],data[1],data[2],data[3],data[4],data[5],data[6],data[7],data[8],data[9],data[10],data[11],data[12],data[13],data[14],data[15],data[16],data[17],data[18],data[19],data[20],data[21],data[22],data[23],data[24],data[25],data[26],data[27],data[28],data[29],data[30],data[31]};
wire en_0_0=(offset[2:0] == 3'd0);
wire en_0_1=(offset[2:0] == 3'd1);
wire en_0_2=(offset[2:0] == 3'd2);
wire en_0_3=(offset[2:0] == 3'd3);
wire en_0_4=(offset[2:0] == 3'd4);
wire en_0_5=(offset[2:0] == 3'd5);
wire en_0_6=(offset[2:0] == 3'd6);
wire en_0_7=(offset[2:0] == 3'd7);
wire [31:0] s1=({32{en_0_0}} & s0) | ({32{en_0_1}} & {{1{ext}},s0[31:1]}) | ({32{en_0_2}} & {{2{ext}},s0[31:2]}) | ({32{en_0_3}} & {{3{ext}},s0[31:3]}) | ({32{en_0_4}} & {{4{ext}},s0[31:4]}) | ({32{en_0_5}} & {{5{ext}},s0[31:5]}) | ({32{en_0_6}} & {{6{ext}},s0[31:6]}) | ({32{en_0_7}} & {{7{ext}},s0[31:7]});
wire en_1_0=(offset[4:3] == 2'd0);
wire en_1_1=(offset[4:3] == 2'd1);
wire en_1_2=(offset[4:3] == 2'd2);
wire en_1_3=(offset[4:3] == 2'd3);
wire [31:0] s2=({32{en_1_0}} & s1) | ({32{en_1_1}} & {{8{ext}},s1[31:8]}) | ({32{en_1_2}} & {{16{ext}},s1[31:16]}) | ({32{en_1_3}} & {{24{ext}},s1[31:24]});
assign shifted=right ? s2 : {s2[0],s2[1],s2[2],s2[3],s2[4],s2[5],s2[6],s2[7],s2[8],s2[9],s2[10],s2[11],s2[12],s2[13],s2[14],s2[15],s2[16],s2[17],s2[18],s2[19],s2[20],s2[21],s2[22],s2[23],s2[24],s2[25],s2[26],s2[27],s2[28],s2[29],s2[30],s2[31]};
endmodule
