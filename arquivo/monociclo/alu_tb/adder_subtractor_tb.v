`timescale 1ns/1ps
module adder_tb;
reg [7:0] A;
reg [7:0] B;
wire [7:0] result;
wire cout; 
reg [8:0] expected;

adder_subtractor  #(.WIDTH(8)) dut(
    .sub(1'b0),
    .A(A),
    .B(B),
    .result(result),
    .cout(cout)
);
integer error;
integer i, j;

initial begin
    error = 0;

    for (i = 0; i < 256; i = i + 1) begin
        for (j = 0; j < 256; j = j + 1) begin
            A = i[7:0];
            B = j[7:0];
            #1;
            expected = A + B;
            #1;
            if (result !== expected[7:0] || cout != expected[8]) begin
                $display("Error: %0d + %0d = %0d cout=%0d | Expected %0d cout=%0d", A, B, result, cout, expected[7:0], expected[8]);
                error = error + 1;
            end
        end
    end

    if (error == 0)
        $display("--- ALL TESTS PASSED!!! ---");
    else
        $display("--- %0d TESTS FAILED!!! ---", error);
    $finish;
end

endmodule 