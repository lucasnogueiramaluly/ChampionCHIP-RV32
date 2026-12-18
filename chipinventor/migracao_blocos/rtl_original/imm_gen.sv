
module imm_gen (
    input  logic [31:0] instruction,
    output logic [31:0] immediate
);

  logic inst_is_u, inst_is_i, inst_is_uj, inst_is_sb, inst_is_s;

  assign inst_is_i = (
        instruction[6:0] == 7'b0000011
    ||  instruction[6:0] == 7'b0001111
    ||  instruction[6:0] == 7'b0010011
    ||  instruction[6:0] == 7'b1100111
    ||  instruction[6:0] == 7'b1110011);

  assign inst_is_s = (instruction[6:0] == 7'b0100011);
  assign inst_is_sb = (instruction[6:0] == 7'b1100011);

  assign inst_is_u = (instruction[6:0] == 7'b0010111 || instruction[6:0] == 7'b0110111);

  assign inst_is_uj = (instruction[6:0] == 7'b1101111);


  always_comb begin
    if (inst_is_i) begin
      immediate = {{20{instruction[31]}}, instruction[31:20]};  // it Extends the immediate signal;
    end else if (inst_is_s) begin
      immediate = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
    end else if (inst_is_sb) begin
      immediate = {
        {19{instruction[31]}},
        instruction[31],
        instruction[7],
        instruction[30:25],
        instruction[11:8],
        1'b0
      };
    end else if (inst_is_u) begin
      immediate = {instruction[31:12], 12'b0};
    end else if (inst_is_uj) begin
      immediate = {
        {11{instruction[31]}},
        instruction[31],
        instruction[19:12],
        instruction[20],
        instruction[30:21],
        1'b0
      };
    end else begin
      immediate = 32'b0;
    end
  end

endmodule
