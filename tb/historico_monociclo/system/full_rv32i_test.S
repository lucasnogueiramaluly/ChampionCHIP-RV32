# Comprehensive RV32I end-to-end test for this core.
# Initial test-program generation used AI assistance.
# Generated for RESET_ADDRESS = 0x00000000.
# Project limitations intentionally respected:
# - no C extension; all control-flow targets are 4-byte aligned
# - misaligned halfword/word accesses are unsupported
# - ECALL raises trap and is used to terminate the test
#
# PASS: data memory[0x3F0] = 0xCAFEBABE and [0x3F4] = 0
# FAIL: data memory[0x3F0] = 0xBAD00BAD and [0x3F4] = failure code

.section .text
.globl _start
_start:
    addi x26, x0, 256    # Data test base = 0x100
    addi x27, x0, 1008    # Signature base = 0x3F0
    addi x31, x0, 1    # x0 must ignore writes
    addi x0, x0, 123
    addi x5, x0, 0
    bne x5, x0, fail
    addi x31, x0, 2    # ADDI positive
    addi x5, x0, 123
    addi x6, x0, 123
    bne x5, x6, fail
    addi x31, x0, 3    # ADDI negative/sign extension
    addi x5, x0, -17
    addi x6, x0, -17
    bne x5, x6, fail
    addi x31, x0, 4    # ADDI max positive immediate
    addi x5, x0, 2047
    addi x6, x0, 2047
    bne x5, x6, fail
    addi x31, x0, 5    # ADDI min negative immediate
    addi x5, x0, -2048
    addi x6, x0, -2048
    bne x5, x6, fail
    addi x31, x0, 6    # ADD
    addi x5, x0, 1000
    addi x6, x0, -333
    add x7, x5, x6
    addi x8, x0, 667
    bne x7, x8, fail
    addi x31, x0, 7    # SUB
    sub x7, x5, x6
    addi x8, x0, 1333
    bne x7, x8, fail
    addi x31, x0, 8    # ADD wraparound
    lui x5, 0x80000
    addi x5, x5, -1
    addi x6, x0, 1
    add x7, x5, x6
    lui x8, 0x80000
    bne x7, x8, fail
    lui x5, 0x0f0ff    # logic operand A
    addi x5, x5, 240
    lui x6, 0x33cc5    # logic operand B
    addi x6, x6, 1450
    addi x31, x0, 9    # AND
    and x7, x5, x6
    lui x8, 0x030c5
    addi x8, x8, 160
    bne x7, x8, fail
    addi x31, x0, 10    # OR
    or x7, x5, x6
    lui x8, 0x3fcff
    addi x8, x8, 1530
    bne x7, x8, fail
    addi x31, x0, 11    # XOR
    xor x7, x5, x6
    lui x8, 0x3cc3a
    addi x8, x8, 1370
    bne x7, x8, fail
    addi x31, x0, 12    # ANDI
    lui x5, 0x12345
    addi x5, x5, 1656
    andi x7, x5, 127
    addi x8, x0, 120
    bne x7, x8, fail
    addi x31, x0, 13    # ORI
    addi x5, x0, 288
    ori x7, x5, 15
    addi x8, x0, 303
    bne x7, x8, fail
    addi x31, x0, 14    # XORI
    addi x5, x0, 341
    xori x7, x5, 255
    addi x8, x0, 426
    bne x7, x8, fail
    addi x31, x0, 15    # SLL
    addi x5, x0, 1
    addi x6, x0, 31
    sll x7, x5, x6
    lui x8, 0x80000
    bne x7, x8, fail
    addi x31, x0, 16    # SRL
    lui x5, 0x80000
    addi x6, x0, 31
    srl x7, x5, x6
    addi x8, x0, 1
    bne x7, x8, fail
    addi x31, x0, 17    # SRA
    lui x5, 0x80000
    addi x6, x0, 31
    sra x7, x5, x6
    addi x8, x0, -1
    bne x7, x8, fail
    addi x31, x0, 18    # SLLI
    addi x5, x0, 3
    slli x7, x5, 5
    addi x8, x0, 96
    bne x7, x8, fail
    addi x31, x0, 19    # SRLI
    lui x5, 0xf0000
    srli x7, x5, 28
    addi x8, x0, 15
    bne x7, x8, fail
    addi x31, x0, 20    # SRAI
    lui x5, 0xf0000
    srai x7, x5, 28
    addi x8, x0, -1
    bne x7, x8, fail
    addi x31, x0, 21    # SLT signed
    addi x5, x0, -1
    addi x6, x0, 1
    slt x7, x5, x6
    addi x8, x0, 1
    bne x7, x8, fail
    addi x31, x0, 22    # SLT signed false
    slt x7, x6, x5
    bne x7, x0, fail
    addi x31, x0, 23    # SLTU unsigned
    sltu x7, x5, x6
    bne x7, x0, fail
    addi x31, x0, 24    # SLTU unsigned reverse
    sltu x7, x6, x5
    addi x8, x0, 1
    bne x7, x8, fail
    addi x31, x0, 25    # SLTI
    addi x5, x0, -5
    slti x7, x5, -1
    addi x8, x0, 1
    bne x7, x8, fail
    addi x31, x0, 26    # SLTIU sign-extended immediate, unsigned compare
    addi x5, x0, 1
    sltiu x7, x5, -1
    addi x8, x0, 1
    bne x7, x8, fail
    addi x31, x0, 27    # LUI
    lui x5, 0x00001
    addi x6, x0, 1
    slli x6, x6, 12
    bne x5, x6, fail
    addi x31, x0, 28    # LUI upper ones
    lui x5, 0xfffff
    addi x6, x0, -1
    slli x6, x6, 12
    bne x5, x6, fail
    addi x31, x0, 29    # AUIPC
    auipc x5, 0x00001
    auipc x6, 0x00000
    addi x6, x6, -4
    lui x7, 0x00001
    add x6, x6, x7
    bne x5, x6, fail
    addi x31, x0, 30    # FENCE behaves as NOP in this core
    addi x5, x0, 77
    fence
    addi x6, x5, 0
    addi x7, x0, 77
    bne x6, x7, fail
    addi x31, x0, 31    # SB all four byte lanes + LW
    addi x5, x0, 17
    sb x5, 0(x26)
    addi x5, x0, -128
    sb x5, 1(x26)
    addi x5, x0, 127
    sb x5, 2(x26)
    addi x5, x0, 170
    sb x5, 3(x26)
    lw x6, 0(x26)
    lui x7, 0xaa7f8
    addi x7, x7, 17
    bne x6, x7, fail
    addi x31, x0, 32    # LB sign extension offset 1
    lb x6, 1(x26)
    addi x7, x0, -128
    bne x6, x7, fail
    addi x31, x0, 33    # LBU zero extension offset 1
    lbu x6, 1(x26)
    addi x7, x0, 128
    bne x6, x7, fail
    addi x31, x0, 34    # LB positive offset 2
    lb x6, 2(x26)
    addi x7, x0, 127
    bne x6, x7, fail
    addi x31, x0, 35    # LBU offset 3
    lbu x6, 3(x26)
    addi x7, x0, 170
    bne x6, x7, fail
    addi x31, x0, 36    # SH/LH/LHU lower half
    lui x5, 0x00008
    addi x5, x5, 1
    sh x5, 4(x26)
    lh x6, 4(x26)
    lui x7, 0xffff8
    addi x7, x7, 1
    bne x6, x7, fail
    lhu x6, 4(x26)
    lui x7, 0x00008
    addi x7, x7, 1
    bne x6, x7, fail
    addi x31, x0, 37    # SH upper half lane
    lui x5, 0x00008
    addi x5, x5, -254
    sh x5, 10(x26)
    lh x6, 10(x26)
    addi x7, x0, 0
    lui x7, 0x00008
    addi x7, x7, -254
    bne x6, x7, fail
    lhu x6, 10(x26)
    bne x6, x7, fail
    addi x31, x0, 38    # SW/LW
    lui x5, 0x89abd
    addi x5, x5, -529
    sw x5, 12(x26)
    lw x6, 12(x26)
    bne x5, x6, fail
    addi x31, x0, 39    # Misaligned LH must not write rd
    addi x6, x0, 85
    lh x6, 1(x26)
    addi x7, x0, 85
    bne x6, x7, fail
    addi x31, x0, 40    # Misaligned SW must not modify memory
    lui x5, 0x11223
    addi x5, x5, 836
    lw x6, 12(x26)
    sw x5, 13(x26)
    lw x7, 12(x26)
    bne x6, x7, fail
    addi x5, x0, 5
    addi x6, x0, 5
    addi x31, x0, 41    # BEQ taken
    beq x5, x6, beq_taken_ok
    jal x0, fail
beq_taken_ok:
    addi x31, x0, 42    # BEQ not taken
    addi x6, x0, 6
    beq x5, x6, fail
    addi x31, x0, 43    # BNE taken
    bne x5, x6, bne_taken_ok
    jal x0, fail
bne_taken_ok:
    addi x31, x0, 44    # BNE not taken
    addi x6, x0, 5
    bne x5, x6, fail
    addi x31, x0, 45    # BLT signed taken
    addi x5, x0, -1
    addi x6, x0, 1
    blt x5, x6, blt_taken_ok
    jal x0, fail
blt_taken_ok:
    addi x31, x0, 46    # BLT signed not taken
    blt x6, x5, fail
    addi x31, x0, 47    # BGE signed taken
    bge x6, x5, bge_taken_ok
    jal x0, fail
bge_taken_ok:
    addi x31, x0, 48    # BGE signed not taken
    bge x5, x6, fail
    addi x31, x0, 49    # BLTU taken
    addi x5, x0, 1
    addi x6, x0, -1
    bltu x5, x6, bltu_taken_ok
    jal x0, fail
bltu_taken_ok:
    addi x31, x0, 50    # BLTU not taken
    bltu x6, x5, fail
    addi x31, x0, 51    # BGEU taken
    bgeu x6, x5, bgeu_taken_ok
    jal x0, fail
bgeu_taken_ok:
    addi x31, x0, 52    # BGEU not taken
    bgeu x5, x6, fail
    addi x31, x0, 53    # JAL target and link
    auipc x28, 0x00000
    addi x28, x28, 12
    jal x29, jal_target
    jal x0, fail
jal_target:
    bne x29, x28, fail
    addi x31, x0, 54    # JAL x0 must jump without writing x0
    jal x0, jal_x0_target
    jal x0, fail
jal_x0_target:
    bne x0, x0, fail
    addi x31, x0, 55    # JALR target/link and bit0 clearing
    auipc x22, 0x00000
    addi x22, x22, 24
    auipc x23, 0x00000
    addi x23, x23, 12
    jalr x24, 1(x22)
    jal x0, fail
jalr_target:
    bne x24, x23, fail
pass:
    lui x29, 0xcafec    # PASS signature
    addi x29, x29, -1346
    sw x29, 0(x27)
    sw x0, 4(x27)    # failure code = 0
    ecall
fail:
    lui x29, 0xbad01    # FAIL signature
    addi x29, x29, -1107
    sw x29, 0(x27)
    sw x31, 4(x27)    # store failing test code
    ecall
