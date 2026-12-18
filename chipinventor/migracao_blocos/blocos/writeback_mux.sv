module writeback_mux(input [2:0] wb_select, input [31:0] alu_result, immediate, pc_plus_4, pc_plus_imm, load_data, output [31:0] rd_input_data);
assign rd_input_data=({32{wb_select==3'd0}} & load_data) | ({32{wb_select==3'd2}} & alu_result) | ({32{wb_select==3'd3}} & pc_plus_imm) | ({32{wb_select==3'd5}} & pc_plus_4) | ({32{wb_select==3'd7}} & immediate);
endmodule
