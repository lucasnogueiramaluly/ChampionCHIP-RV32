`timescale 1ns/1ps
module mag_comparator_tb;

localparam WIDTH = 7;

reg [WIDTH-1:0] A;
reg [WIDTH-1:0] B;
reg sig;
wire AGTBO;
wire AEQBO;

reg expected_gt;
reg expected_eq;

integer error;
integer i, j;

mag_comparator #(.WIDTH(WIDTH)) dut(
    .sig(sig),
    .A(A),
    .B(B),
    .AGTBO(AGTBO),
    .AEQBO(AEQBO)
);

initial begin
    error = 0;

//unsigned
    sig = 1'b0;
    $display("--- UNSIGNED COMPARATOR TEST ---");
    for (i = 0; i < (1<<WIDTH); i = i + 1) begin
        for (j = 0; j < (1<<WIDTH); j = j + 1) begin
            A = i[WIDTH-1:0];
            B = j[WIDTH-1:0];
            #1;
            expected_eq = (A == B);
            expected_gt = (A > B);
            #1;
            if (AGTBO !== expected_gt || AEQBO !== expected_eq) begin
                $display("Error U: A=%0d B=%0d | GT=%0d EQ=%0d | Expected GT=%0d EQ=%0d",
                    A, B, AGTBO, AEQBO, expected_gt, expected_eq);
                error = error + 1;
            end
        end
    end

//signed
    sig = 1'b1;
    $display("--- SIGNED COMPARATOR TEST ---");
    for (i = 0; i < (1<<WIDTH); i = i + 1) begin
        for (j = 0; j < (1<<WIDTH); j = j + 1) begin
            A = i[WIDTH-1:0];
            B = j[WIDTH-1:0];
            #1;
            expected_eq = (A == B);

            if (A[WIDTH-1] ^ B[WIDTH-1])
                expected_gt = ~A[WIDTH-1];
            else
                expected_gt = (A > B);

            #1;
            if (AGTBO !== expected_gt || AEQBO !== expected_eq) begin
                $display("Error S: A=%0d B=%0d | GT=%0d EQ=%0d | Expected GT=%0d EQ=%0d",
                    A, B, AGTBO, AEQBO, expected_gt, expected_eq);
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
