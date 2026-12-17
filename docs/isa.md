[Voltar ao índice](../README.md)

# Conjunto de instruções e codificações

Perfil da competição, com extensão opcional de divisão claramente separada.

## 7. ISA e codificações

Cobertura estrutural pretendida segundo o Guia. Não confundir com certificação ISA. ECALL/EBREAK são aceitos no sentido de levar a trap terminal; nesta fonte o opcode SYSTEM cai no caminho ilegal/trap, sem diferenciação arquitetural de causa. FENCE modelado como nop com aposentadoria in-order. Confirmar conformidade com a semântica exigida.

| Categoria | Esperadas | Datapath/controle previsto |
|---|---:|---|
| ALU registrador | 10 | 10 |
| ALU imediato | 9 | 9 |
| Load | 5 | 5 |
| Store | 3 | 3 |
| Branch | 6 | 6 |
| Jump | 2 | 2 |
| Upper Immediate | 2 | 2 |
| Sistema/sincronização | 3 | 3 (2 por trap simplificado) |
| Zmmul | 4 | 4 |
| Xicrc | 3 | 3 |
| Total | 47 | 47 previstas, com ressalva de sistema |

| Instrução | Opcode | funct3 | funct7 / observação |
|---|---|---|---|
| ADD | 0110011 | 000 | 0000000 |
| SUB | 0110011 | 000 | 0100000 |
| SLL | 0110011 | 001 | 0000000 |
| SLT | 0110011 | 010 | 0000000 |
| SLTU | 0110011 | 011 | 0000000 |
| XOR | 0110011 | 100 | 0000000 |
| SRL | 0110011 | 101 | 0000000 |
| SRA | 0110011 | 101 | 0100000 |
| OR | 0110011 | 110 | 0000000 |
| AND | 0110011 | 111 | 0000000 |
| ADDI | 0010011 | 000 | — |
| SLTI | 0010011 | 010 | — |
| SLTIU | 0010011 | 011 | — |
| XORI | 0010011 | 100 | — |
| ORI | 0010011 | 110 | — |
| ANDI | 0010011 | 111 | — |
| SLLI | 0010011 | 001 | 0000000 |
| SRLI | 0010011 | 101 | 0000000 |
| SRAI | 0010011 | 101 | 0100000 |
| LB | 0000011 | 000 | — |
| LH | 0000011 | 001 | — |
| LW | 0000011 | 010 | — |
| LBU | 0000011 | 100 | — |
| LHU | 0000011 | 101 | — |
| SB | 0100011 | 000 | — |
| SH | 0100011 | 001 | — |
| SW | 0100011 | 010 | — |
| BEQ | 1100011 | 000 | — |
| BNE | 1100011 | 001 | — |
| BLT | 1100011 | 100 | — |
| BGE | 1100011 | 101 | — |
| BLTU | 1100011 | 110 | — |
| BGEU | 1100011 | 111 | — |
| JAL | 1101111 | — | — |
| JALR | 1100111 | 000 | — |
| LUI | 0110111 | — | — |
| AUIPC | 0010111 | — | — |
| FENCE | 0001111 | 000 | — |
| ECALL | 1110011 | 000 | inst=0x00000073, trap simplificado |
| EBREAK | 1110011 | 000 | inst=0x00100073, trap simplificado |
| MUL | 0110011 | 000 | 0000001 |
| MULH | 0110011 | 001 | 0000001 |
| MULHSU | 0110011 | 010 | 0000001 |
| MULHU | 0110011 | 011 | 0000001 |
| CRCB | 0110011 | 000 | 1000000 |
| CRCH | 0110011 | 001 | 1000000 |
| CRCW | 0110011 | 010 | 1000000 |

No perfil experimental ENABLE_DIV=1, opcode 0110011, funct7 0000001, DIV=100, DIVU=101, REM=110, REMU=111; 51 operações se contadas com as 47 previstas. Não são requisito nem funcionalidade publicada do perfil final. Sem FENCE.I, CSR, atomics, compressed, FPU, virtualização, interrupções/mode machine completo. Não confundir Xicrc local com extensão oficial padronizada da ISA internacional.
