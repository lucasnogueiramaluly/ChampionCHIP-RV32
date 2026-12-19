[README do projeto](../README.md) · [Arquitetura](../docs/arquitetura.md)

# RTL do processador

Esta é a versão final, com 23 arquivos. **Não altere sem combinar com a equipe:** o layout e os testes foram feitos com ela.

| Parte | Arquivos |
|---|---|
| Núcleo com pipeline | `rv32im_core.sv` |
| Decodificação e registradores | `control_unit.sv`, `imm_gen.sv`, `register_file.sv` |
| ULA | `alu.v`, `adder_subtractor.v`, `barrel_shifter.v`, `magnitude_comparator.v`, `alu_src_mux.sv` |
| Multiplicação e CRC | `rv32im_m_extension.sv`, `muldiv.sv`, `xicrc.sv` |
| Desvios e PC | `branch_control.sv`, `next_pc_logic.sv`, `pc_plus_4.sv`, `pc_plus_imm.sv` |
| Memória e escrita | `load_unit.sv`, `store_unit.sv`, `writeback_mux.sv` |
| Sistema para simulação | `championchip_system.sv`, `champion_memory.sv` |
| Legado, não usado no núcleo | `program_counter.sv`, `rv32im_multicycle_control.sv` |

Parâmetros da competição: `ADDER_BLOCK_WIDTH=16`, `ENABLE_DIV=0`, `CRC_SWAP_OPERANDS=1`, `FORWARD=1`.

Para conferir se nada mudou: `(cd rtl && sha256sum -c SHA256SUMS)`.
