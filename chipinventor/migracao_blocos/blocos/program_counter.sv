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
