# RTL de referência

A fonte canônica permanece em [experiments/pipeline_cla16/rtl](../experiments/pipeline_cla16/rtl/), com 23 arquivos. Não duplicamos o RTL para evitar divergências e quebrar scripts.

- [Núcleo pipeline](../experiments/pipeline_cla16/rtl/rv32im_core.sv)
- [Multiplicador](../experiments/pipeline_cla16/rtl/muldiv.sv) e [wrapper M](../experiments/pipeline_cla16/rtl/rv32im_m_extension.sv)
- [ALU](../experiments/pipeline_cla16/rtl/alu.v), [somador](../experiments/pipeline_cla16/rtl/adder_subtractor.v), [CRC](../experiments/pipeline_cla16/rtl/xicrc.sv)
- [Sistema](../experiments/pipeline_cla16/rtl/championchip_system.sv) e [memórias](../experiments/pipeline_cla16/rtl/champion_memory.sv)
- [Blocos derivados para ChipInventor](../chipinventor/migracao_blocos/blocos/)

Perfil: `ADDER_BLOCK_WIDTH=16`, `ENABLE_DIV=0`, `CRC_SWAP_OPERANDS=1`, `FORWARD=1`. Verifique na raiz com `sha256sum -c resultados/rtl.sha256`.
