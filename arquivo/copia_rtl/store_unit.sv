// Misaligned halfword and word stores are not supported.
module store_unit(
    input logic [1:0] offset,
    input logic [1:0] store_type,
    input logic [31:0] store_data,

    output logic [3:0] byte_mask,
    output logic [31:0] write_data,
    output logic access_is_invalid
);

logic [7:0] byte_data;
logic [15:0] half_data;
assign byte_data = store_data[7:0];
assign half_data = store_data[15:0];


always_comb begin
    byte_mask = 4'b0000;
    write_data = 'x;
    access_is_invalid = 1;
    case(store_type)
    2'b00: begin // byte
        case(offset)
            2'b00: begin
                write_data = {24'b0, byte_data};
                byte_mask = 4'b0001;
                access_is_invalid = 0;
            end
            2'b01: begin
                write_data = {16'b0, byte_data, 8'b0};
                byte_mask = 4'b0010;
                access_is_invalid = 0;
            end
            2'b10: begin
                write_data = {8'b0, byte_data, 16'b0};
                byte_mask = 4'b0100;
                access_is_invalid = 0;
            end
            2'b11: begin
                write_data = {byte_data, 24'b0};
                byte_mask = 4'b1000;
                access_is_invalid = 0;
            end
            default: begin
            end
        endcase
    end
    2'b01: begin // half
    case(offset)
            2'b00: begin
                write_data = {16'b0, half_data};
                byte_mask = 4'b0011;
                access_is_invalid = 0;
            end
            2'b10: begin
                write_data = {half_data, 16'b0};
                byte_mask = 4'b1100;
                access_is_invalid = 0;
            end
            default: begin
            end
        endcase
    end
    2'b10: begin // word
        if(offset == 2'b00) begin
            write_data = store_data;
            byte_mask = 4'b1111;
            access_is_invalid = 0;
        end
    end
    default: begin
    end
    endcase
end


endmodule
