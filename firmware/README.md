# Firmware oficial — Fase 2

Fonte oficial: https://github.com/championchip-experience-community/CCX_Brasil_Edition_Firmware_Stage_2 (firmware.txt e firmware.s). Não redistribuímos uma cópia sem verificar versão e condições de uso.

## Estado

- Registro histórico explícito: `OFFICIAL FIRMWARE PASS`, `Cycles=835 Retired=249` (multiciclo); referências a firmware.log e firmware.vcd. Ambiente exato não confirmado no trecho recuperado.
- Pipeline: resultado histórico de 379 ciclos/249 retires, CPI 1,522, no programa de referência oficial.
- Pendência: recuperar arquivos originais, TB dedicado, versão/hash do firmware e evidência da execução final no ChipInventor. Não tratar como primeiro teste funcional do processador.

PC inicial 0x00400000; sucesso x4=0 na região final (loop 0x004003ec), falha x4=0xffffffff (loop 0x004003f4). Ver [verificação](../docs/verificacao.md). O mock de síntese não é o firmware integral.
