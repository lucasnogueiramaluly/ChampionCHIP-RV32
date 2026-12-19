`timescale 1ns/1ps

module rv32i_system_tb;

  localparam int unsigned ImemWords = 512;
  localparam int unsigned DmemBytes = 1024;
  localparam int unsigned MaxCycles = 1000;

  localparam int unsigned SignatureAddress = 32'h0000_03F0;
  localparam int unsigned FailureCodeAddress = 32'h0000_03F4;
  localparam logic [31:0] PassSignature = 32'hCAFE_BABE;
  localparam logic [31:0] FailSignature = 32'hBAD0_0BAD;

  logic clk;
  logic rst;
  logic trap;

  integer i;
  integer cycle_count;
  logic [31:0] signature;
  logic [31:0] failure_code;
  string hex_file;
  logic trace_enabled;

  rv32i_system #(
      .RESET_ADDRESS(32'h0000_0000),
      .IMEM_SIZE_IN_WORDS(ImemWords),
      .DMEM_SIZE_IN_BYTES(DmemBytes)
  ) dut (
      .clk(clk),
      .rst(rst),
      .trap(trap)
  );

  always #5 clk = ~clk;

  function automatic logic [31:0] read_dmem_word(input int unsigned byte_address);
    read_dmem_word = {
      dut.u_data_memory.memory[byte_address+3],
      dut.u_data_memory.memory[byte_address+2],
      dut.u_data_memory.memory[byte_address+1],
      dut.u_data_memory.memory[byte_address]
    };
  endfunction

  task automatic print_failure_name(input logic [31:0] code);
    begin
      case (code)
        32'd1:  $display("Failure 1: x0 must ignore writes");
        32'd2:  $display("Failure 2: ADDI positive");
        32'd3:  $display("Failure 3: ADDI negative/sign extension");
        32'd4:  $display("Failure 4: ADDI max positive immediate");
        32'd5:  $display("Failure 5: ADDI min negative immediate");
        32'd6:  $display("Failure 6: ADD");
        32'd7:  $display("Failure 7: SUB");
        32'd8:  $display("Failure 8: ADD wraparound");
        32'd9:  $display("Failure 9: AND");
        32'd10: $display("Failure 10: OR");
        32'd11: $display("Failure 11: XOR");
        32'd12: $display("Failure 12: ANDI");
        32'd13: $display("Failure 13: ORI");
        32'd14: $display("Failure 14: XORI");
        32'd15: $display("Failure 15: SLL");
        32'd16: $display("Failure 16: SRL");
        32'd17: $display("Failure 17: SRA");
        32'd18: $display("Failure 18: SLLI");
        32'd19: $display("Failure 19: SRLI");
        32'd20: $display("Failure 20: SRAI");
        32'd21: $display("Failure 21: SLT signed");
        32'd22: $display("Failure 22: SLT signed false");
        32'd23: $display("Failure 23: SLTU unsigned");
        32'd24: $display("Failure 24: SLTU unsigned reverse");
        32'd25: $display("Failure 25: SLTI");
        32'd26: $display("Failure 26: SLTIU sign-extended immediate, unsigned compare");
        32'd27: $display("Failure 27: LUI");
        32'd28: $display("Failure 28: LUI upper ones");
        32'd29: $display("Failure 29: AUIPC");
        32'd30: $display("Failure 30: FENCE as NOP");
        32'd31: $display("Failure 31: SB all byte lanes + LW");
        32'd32: $display("Failure 32: LB sign extension at offset 1");
        32'd33: $display("Failure 33: LBU zero extension at offset 1");
        32'd34: $display("Failure 34: LB positive at offset 2");
        32'd35: $display("Failure 35: LBU at offset 3");
        32'd36: $display("Failure 36: SH/LH/LHU lower half");
        32'd37: $display("Failure 37: SH/LH/LHU upper half lane");
        32'd38: $display("Failure 38: SW/LW");
        32'd39: $display("Failure 39: misaligned LH must not write rd");
        32'd40: $display("Failure 40: misaligned SW must not modify memory");
        32'd41: $display("Failure 41: BEQ taken");
        32'd42: $display("Failure 42: BEQ not taken");
        32'd43: $display("Failure 43: BNE taken");
        32'd44: $display("Failure 44: BNE not taken");
        32'd45: $display("Failure 45: BLT signed taken");
        32'd46: $display("Failure 46: BLT signed not taken");
        32'd47: $display("Failure 47: BGE signed taken");
        32'd48: $display("Failure 48: BGE signed not taken");
        32'd49: $display("Failure 49: BLTU taken");
        32'd50: $display("Failure 50: BLTU not taken");
        32'd51: $display("Failure 51: BGEU taken");
        32'd52: $display("Failure 52: BGEU not taken");
        32'd53: $display("Failure 53: JAL target and link");
        32'd54: $display("Failure 54: JAL x0 jump/no-write");
        32'd55: $display("Failure 55: JALR target/link/bit-0 clearing");
        default: $display("Unknown failure code: %0d (0x%08h)", code, code);
      endcase
    end
  endtask

  initial begin
    clk = 1'b0;
    rst = 1'b1;
    cycle_count = 0;
    trace_enabled = $test$plusargs("TRACE");

    if (!$value$plusargs("HEX=%s", hex_file)) begin
      hex_file = "tb/system/full_rv32i_test.hex";
    end

    // Deterministic memories for simulation.
    for (i = 0; i < ImemWords; i = i + 1) begin
      dut.u_instruction_memory.memory[i] = 32'h0000_0013; // NOP = ADDI x0,x0,0
    end
    for (i = 0; i < DmemBytes; i = i + 1) begin
      dut.u_data_memory.memory[i] = 8'h00;
    end

    $display("Loading program: %s", hex_file);
    $readmemh(hex_file, dut.u_instruction_memory.memory);

    $dumpfile("build/rv32i_system_tb.vcd");
    $dumpvars(0, rv32i_system_tb);

    // Keep reset asserted across at least one rising edge, then release away from an edge.
    #12;
    rst = 1'b0;

    while ((trap !== 1'b1) && (cycle_count < MaxCycles)) begin
      @(posedge clk);
      #1;
      cycle_count = cycle_count + 1;

      if (trace_enabled) begin
        $display("cycle=%0d pc=%08h instr=%08h trap=%b",
                 cycle_count,
                 dut.u_core.pc,
                 dut.u_instruction_memory.instruction,
                 trap);
      end

      // Catch catastrophic X propagation early.
      if ((^dut.u_core.pc) === 1'bx) begin
        $fatal(1, "PC became X at cycle %0d", cycle_count);
      end
    end

    if (trap !== 1'b1) begin
      $fatal(1, "TIMEOUT after %0d cycles. PC=0x%08h", MaxCycles, dut.u_core.pc);
    end

    signature = read_dmem_word(SignatureAddress);
    failure_code = read_dmem_word(FailureCodeAddress);

    $display("------------------------------------------------------------");
    $display("Simulation stopped on trap after %0d cycles", cycle_count);
    $display("Final PC      : 0x%08h", dut.u_core.pc);
    $display("Signature     : 0x%08h", signature);
    $display("Failure code  : %0d (0x%08h)", failure_code, failure_code);

    if ((signature === PassSignature) && (failure_code === 32'b0)) begin
      $display("*** ALL RV32I END-TO-END TESTS PASSED ***");
      $display("------------------------------------------------------------");
      $finish;
    end

    if (signature === FailSignature) begin
      print_failure_name(failure_code);
    end else begin
      $display("Unexpected signature. Expected PASS=0x%08h or FAIL=0x%08h",
               PassSignature, FailSignature);
    end

    $display("------------------------------------------------------------");
    $fatal(1, "RV32I comprehensive test FAILED");
  end

endmodule
