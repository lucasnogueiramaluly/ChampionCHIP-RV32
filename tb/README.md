[README do projeto](../README.md) · [Verificação](../docs/verificacao.md)

# Testes

| Pasta | O que testa | Como rodar, na raiz |
|---|---|---|
| `modulos/` | Cada um dos 26 módulos | `bash relatorio/scripts/modulos.sh` |
| `sistema/tb_firmware.sv` | Firmware oficial no processador completo | `bash relatorio/scripts/firmware.sh` |
| `sistema/tb_netlist.sv` | Netlist pós-layout comparada com o RTL | `bash relatorio/scripts/netlist.sh <top.nl.v>` |
| `campanhas/diferencial.py` | Programas aleatórios: RTL contra um modelo em Python | `python3 tb/campanhas/diferencial.py --help` |
| `campanhas/dirigidos.py` | Casos escolhidos: dependências, desvios e exceções | `python3 tb/campanhas/dirigidos.py --out build/dirigidos` |
| `campanhas/estendida.py` | QEMU, `riscv-tests` e reset | `python3 tb/campanhas/estendida.py --help` |

`campanhas/rodar_todas.sh` executa tudo, mas exige QEMU, `riscv-tests` e ferramentas de síntese.

Logs e waveforms estão em [relatorio/evidencias](../relatorio/evidencias/); resumos das campanhas, em [resultados/testes](../resultados/testes/).
