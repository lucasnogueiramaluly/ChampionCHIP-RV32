module branch_control (
    input logic branch,
    input logic [2:0] funct3,

    input logic greater,
    input logic equal,

    output logic branch_taken
);
  // The greater and equal signals are computed by the ALU,
  // which already handles signed and unsigned comparisons.

  always_comb begin
    branch_taken = 1'b0;
    if (branch) begin
      case (funct3)
        3'b000:  branch_taken = equal;  // BEQ
        3'b001:  branch_taken = !equal;  // BNE
        3'b100:  branch_taken = !(equal || greater);  // BLT
        3'b101:  branch_taken = equal || greater;  // BGE
        3'b110:  branch_taken = !(equal || greater);  // BLTU
        3'b111:  branch_taken = equal || greater;  // BGEU
        default: branch_taken = 1'b0;
      endcase
    end
  end

endmodule
