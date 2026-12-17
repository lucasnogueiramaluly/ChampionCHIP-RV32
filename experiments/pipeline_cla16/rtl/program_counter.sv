// RV32I without the C extension requires the PC to remain 4-byte aligned.
// Misaligned branch/jump targets are currently unsupported and are not trapped.
module program_counter #(parameter logic [31:0] RESET_ADDRESS = 32'h0000_0000)(
    input logic clk,
    input logic rst,
    input logic [31:0] next_pc,
    output logic [31:0] pc
);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      pc <= RESET_ADDRESS;
    end else begin
      pc <= next_pc;
    end
  end

endmodule
