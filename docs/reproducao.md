[Voltar ao índice](../README.md)

# Reprodução e utilização do repositório

O RTL está em `experiments/pipeline_cla16/rtl` para manter compatibilidade com os scripts originais. Os 23 arquivos são idênticos byte a byte aos dois backups recuperados. Não foram reescritos nesta organização. Verifique a integridade na raiz com `sha256sum -c resultados/rtl.sha256`.

## Localização dos materiais

[RTL](../rtl/) · [TBs](../tb/) · [Firmware](../firmware/) · [Experimentos](../experiments/). Os TBs recuperados do monociclo são históricos e não foram adaptados nem reexecutados para o pipeline. Consulte [lacunas](acervo.md).

## Ferramentas
Python 3 (biblioteca padrão), Icarus Verilog e vvp para simulação; Yosys para elaboração/formal; Verilator para lint; QEMU RISC-V e toolchain/suite riscv-tests para verificação externa; OpenSTA e Liberty Sky130 para auditoria temporal. As dependências de PDK e bibliotecas não estão incluídas.

```bash
python3 verification/rv32i_deep_verify.py --selftest
# Campanha curta; só Zmmul, 2 sementes, 100 operações, 2 perfis de latência
python3 verification/rv32i_deep_verify.py --modes 0 --seeds 2 --count 100 --latencies 0 7 --jobs 2 --no-vcd
# Campanha completa histórica (exige QEMU, riscv-tests, demais ferramentas)
JOBS=4 ARCH="$HOME/Tools/riscv-tests" bash verification/run_all.sh
```

Os scripts de verificação foram preservados; `run_all.sh` inclui auditoria que depende de artefatos de síntese e caminhos do ambiente anterior. Leia `--help`, ajuste esses caminhos quando necessário e não considere um relatório ausente como PASS. A execução curta acima é proposta de smoke diferencial, não repetição da campanha histórica. O pacote contém scripts, não todos os logs brutos. `experiments/referencia/` preserva scripts de timing/formal históricos com caminhos originais; adapte cópias para seu ambiente antes de executar. Não os confunda com uma reprodução portátil já testada.

## Configuração da competição
Elaborar `rv32im_core` com `-DADDER_BLOCK_WIDTH=16`, `ENABLE_DIV=0`, `CRC_SWAP_OPERANDS=1`, `FORWARD=1`. O wrapper de sistema é `championchip_system`, com memória comportamental para simulação. O top físico `top` corresponde a um núcleo com barramentos externos, não a um SoC com SRAM/ROM físicas. Consulte [ChipInventor](chipinventor.md) para o fluxo de elaboração.

## Colaboração
Criar branches por tarefa, registrar as mudanças em commits pequenos, revisar via pull request. Não editar RTL congelado sem discutir com a equipe. Guardar logs grandes, VCD e GDS fora do Git quando adequado, com hashes e referência à run. Não fazer upload público antes de confirmar regras da competição, consentimento da equipe e licenças de código/firmware. Registrar autoria e assistência de ferramentas com transparência.
