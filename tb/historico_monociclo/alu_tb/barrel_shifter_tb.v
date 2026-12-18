module bs_tb;
reg [31:0] data;
reg right, sig;
reg [4:0] offset;
wire [31:0] shifted;

barrel_shifter dut (
    .right(right),
    .sig(sig),
    .data(data),
    .offset(offset),
    .shifted(shifted)
);

initial begin
    $dumpfile("bs_tb.vcd");
    $dumpvars(0, bs_tb);
end 


task check_result;

    integer i;
    integer j;
    reg [31:0] expected;
    begin

        if(right && !sig)begin
            for(i = 0; i < 8; i = i + 1) begin
                data = test_values[i];
                
                for(j = 0; j < 32; j = j + 1)begin
                    offset = j;
                    expected = test_values[i] >> j;
                    #1;
                    if(shifted !== expected) begin
                        error_count = error_count + 1;
                        $display("ERROR: Logical right shift DATA = %h | OFFSET = %0d, RESULT = %h | EXPECTED = %h",
                            data,
                            offset,
                            shifted,
                            expected);

                    end
                end
            end
        end

        else if(right && sig)begin
            for(i = 0; i < 8; i = i + 1) begin
                data = test_values[i];
               
                for(j = 0; j < 32; j = j + 1)begin
                    offset = j;
                    expected = $signed(test_values[i]) >>> j;
                    #1;
                    if(shifted !== expected) begin
                        error_count = error_count + 1;
                        $display("ERROR: Arithmetical right shift DATA = %h | OFFSET = %0d, RESULT = %h | EXPECTED = %h",
                            data,
                            offset,
                            shifted,
                            expected);

                    end
                end
            end
        end

         else begin
            for(i = 0; i < 8; i = i + 1) begin
                data = test_values[i];
                
                for(j = 0; j < 32; j = j + 1)begin
                    offset = j;
                    expected = test_values[i] << j;
                    #1;
                    if(shifted !== expected) begin
                        error_count = error_count + 1;
                        $display("ERROR: Left shift DATA = %h | OFFSET = %0d, RESULT = %h | EXPECTED = %h",
                            data,
                            offset,
                            shifted,
                            expected);

                    end
                end
            end
        end


    end

endtask


reg [31:0] test_values [0:7];
integer error_count;

initial begin
    error_count = 0;
    test_values[0] = 32'hFFFFFFFF;
    test_values[1] = 32'h7FFFFFFF;
    test_values[2] = 32'hFFFFFFFE;
    test_values[3] = 32'h00000000;
    test_values[4] = 32'h80000000;
    test_values[5] = 32'hAAAAAAAA;
    test_values[6] = 32'h00000001;
    test_values[7] = 32'h55555555;

//shift right
// arithmetic 
    sig = 1'b1;
    right = 1'b1;

    $display("---ARITHMETICAL RIGHT SHIFT TEST---");
    check_result();

//shift right
// logical
    sig = 1'b0;
    right = 1'b1;

    $display("---LOGICAL RIGHT SHIFT TEST---");
    check_result();

//shift left
    sig = 1'b0;
    right = 1'b0;

    $display("---LEFT SHIFT TEST---");
    check_result();

    if (error_count == 0) begin
        $display("All 768 tests passed!!!");
    end
    else begin
        $display("%0d/768 tests passed!!!",  768 - error_count );
    end 
    #10 $finish;
end

endmodule