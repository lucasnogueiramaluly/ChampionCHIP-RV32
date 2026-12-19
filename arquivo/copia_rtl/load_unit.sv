// Misaligned halfword and word loads are not supported.
module load_unit (
    input logic [1:0] offset,
    input logic [31:0] memory_data,
    input logic [2:0] load_type,
    output logic [31:0] load_data,
    output logic access_is_invalid
);

  logic [ 7:0] byte_data;
  logic [15:0] half_data;

  always_comb begin
    byte_data = 'x;
    half_data = 'x;
    case (offset)
      2'b00: begin
        byte_data = memory_data[7:0];
        half_data = memory_data[15:0];
      end
      2'b01: begin
        byte_data = memory_data[15:8];
      end
      2'b10: begin
        byte_data = memory_data[23:16];
        half_data = memory_data[31:16];
      end
      2'b11: begin
        byte_data = memory_data[31:24];
      end
      default: begin
      end
    endcase
  end

  always_comb begin
    load_data = 'x;
    access_is_invalid = 1'b1;
    case (load_type)
      3'b000: begin
        load_data = {{24{byte_data[7]}}, byte_data};  // Load Byte
        access_is_invalid = 1'b0;
      end
      3'b001: begin
        if (offset != 2'b01 && offset != 2'b11)  begin
          load_data = {{16{half_data[15]}}, half_data};  // Load Half
          access_is_invalid = 1'b0;
        end
      end
      3'b010: begin
        if (offset == 2'b00)begin
            load_data = memory_data;  // Load Word
            access_is_invalid = 1'b0;
        end
      end
      3'b100: begin
        load_data = {24'b0, byte_data};  // Load Byte Unsigned
        access_is_invalid = 1'b0;
      end
      3'b101: begin
        if (offset != 2'b01 && offset != 2'b11) begin
          load_data = {{16'b0}, half_data};  // Load Half Unsigned
          access_is_invalid = 1'b0;
        end
      end
      default: begin
      end
    endcase
  end
endmodule
