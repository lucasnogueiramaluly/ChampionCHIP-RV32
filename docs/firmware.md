[Voltar ao índice](README.md)

# Firmware oficial da Fase 2

Fonte: [CCX_Brasil_Edition_Firmware_Stage_2](https://github.com/championchip-experience-community/CCX_Brasil_Edition_Firmware_Stage_2), commit `edc7d5990d2185942081ee8a6899aa603cc91569`. O script baixa o arquivo; não há cópia neste repositório.

| Item | Valor |
|---|---|
| Início | `0x00400000` |
| Sucesso | `x4 = 0`, laço em `0x004003ec` |
| Falha | `x4 = 0xffffffff`, laço em `0x004003f4` |
| Pipeline | PASS, 379 ciclos, 249 instruções |
| Versão multiciclo (histórico) | PASS, 835 ciclos, 249 instruções |

| Execução | Evidência |
|---|---|
| Local, com Icarus Verilog | [firmware](../relatorio/evidencias/firmware/) |
| ChipInventor | [firmware_chipinventor](../relatorio/evidencias/firmware_chipinventor/) |

Para repetir, na raiz: `bash relatorio/scripts/firmware.sh`.
