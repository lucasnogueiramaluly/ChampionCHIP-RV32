# RV32I comprehensive end-to-end test

This test targets the current scope of this project, not a fully privileged RISC-V implementation.

The initial end-to-end assembly test program was generated with AI assistance; it is included here as a validation tool for the independently implemented processor RTL.

## What is tested

The program is self-checking and covers 55 checks:

- x0 hardwired to zero
- ADDI positive, negative, +2047, -2048
- ADD, SUB and 32-bit wraparound
- AND, OR, XOR
- ANDI, ORI, XORI
- SLL, SRL, SRA
- SLLI, SRLI, SRAI
- SLT and SLTU in true/false signed/unsigned cases
- SLTI and SLTIU (including sign extension of the immediate before unsigned comparison)
- LUI
- AUIPC
- FENCE as a NOP, matching the current core behavior
- SB on all four byte lanes
- LB/LBU with positive and negative byte values
- SH/LH/LHU on both valid halfword lanes
- SW/LW
- current project behavior for unsupported misaligned LH and SW
- BEQ, BNE, BLT, BGE, BLTU and BGEU, each in taken and not-taken cases
- JAL target and link value (rd = PC + 4)
- JAL with rd=x0
- JALR target, link value and forced clearing of target bit 0
- ECALL terminates the test through the current `trap` output

## Pass/fail protocol

The assembly program reserves the final 16 bytes of the 1 KiB data memory:

- `0x3F0`: signature
- `0x3F4`: failure code

On success:

- `0x3F0 = 0xCAFEBABE`
- `0x3F4 = 0`
- then ECALL raises `trap`

On failure:

- `0x3F0 = 0xBAD00BAD`
- `0x3F4 = 1..55`
- then ECALL raises `trap`

`failure_codes.txt` maps each code to the exact failed check.

## Files

- `full_rv32i_test.S`: human-readable assembly
- `full_rv32i_test.hex`: machine code loaded directly into the word-addressed instruction ROM
- `full_rv32i_test.lst`: address + machine code + assembly listing
- `failure_codes.txt`: failure-code map
- `rv32i_system_tb.sv`: self-checking testbench

The generated test contains 292 instructions/words, so the system wrapper instantiates a 512-word instruction memory.

## Running with Icarus Verilog

From the project root:

```bash
make sim
```

Expected ending:

```text
Signature     : 0xcafebabe
Failure code  : 0 (0x00000000)
*** ALL RV32I END-TO-END TESTS PASSED ***
```

For a cycle-by-cycle PC/instruction trace:

```bash
make trace
```

A VCD is written to:

```text
build/rv32i_system_tb.vcd
```

## Synthesis

To map only `rv32i_core` (memories excluded) to generic 6-input LUTs:

```bash
make synth-lut6
```

The report is saved to:

```text
build/synth_lut6.log
```

For iCE40 technology mapping:

```bash
make synth-ice40
```

The memory blocks are intentionally excluded from these core-only area measurements.

## Important project assumptions

The test intentionally respects the current design limitations:

- no compressed (`C`) instructions
- all branch/jump targets are 4-byte aligned
- misaligned halfword/word accesses are not implemented as real RISC-V exceptions
- SYSTEM is simplified to `trap`
- FENCE is effectively a NOP

The program additionally checks that the current unsupported-misaligned-access logic does not modify architectural state for one LH and one SW case.
