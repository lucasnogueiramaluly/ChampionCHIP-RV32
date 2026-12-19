[README do relatório](README.md) · [ROADMAP](../ROADMAP.md)

# Ficha de entrega — relatório inicial e evidência do firmware

```text
Frente e ID ROADMAP: Relatório (P0.8); Firmware (P0.6, parte local)
Responsável humano: a definir pela equipe
Objetivo: modelo modular do PDF, com síntese substituível, e nova evidência local do firmware oficial
Commit de base: 5c6250f76840021360d9521b932ebb4172b8f226; RTL sem alterações (23/23 em resultados/rtl.sha256)
Arquivos novos: relatorio/ ; nenhum arquivo existente alterado
Parâmetros: ADDER_BLOCK_WIDTH=16, ENABLE_DIV=0, FORWARD=1, CRC_SWAP_OPERANDS=1
Ferramentas: Icarus Verilog 11.0, Python 3, pdfLaTeX
Comandos, em relatorio/: bash scripts/firmware.sh ; bash compilar.sh
Firmware oficial: commit edc7d5990d2185942081ee8a6899aa603cc91569, 259 palavras
Resultado: PASS. x4 = 0 e retirada em 0x004003ec, 379 ciclos, 249 instruções, sem trap
Diferencial curto, em cópia temporária: 46/46 casos, 4.508 instruções
  python3 verification/rv32i_deep_verify.py --modes 0 --seeds 2 --count 100 --latencies 0 7 --jobs 4 --no-vcd
Evidência: evidencias/firmware/{firmware.log,waveform.png,resultado.json}; VCD em build/ (fora do Git)
Atualização de 19/12/2026: firmware repetido no ChipInventor (PASS, 379 ciclos), montagem em blocos
  comparada com o RTL e netlist pós-layout comparada com o RTL, tudo por simulação
Não provado: as campanhas completas não foram refeitas (números históricos); as provas formais com SAT saíram do relatório por falta de log
Achado: chipinventor/migracao_blocos/testbench/tb_piloto.sv falha por esperar a seleção invertida.
  No RTL, alu_src=1 escolhe registrador (control_unit.sv). Corrigir o TB, não o RTL.
Próxima ação: revisão da equipe, vídeo e resposta da organização sobre pipeline e IMEM mock
```
