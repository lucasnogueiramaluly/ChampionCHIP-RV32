# Configuracoes de referencia ChipInventor

Configuracoes reconstruidas a partir dos arquivos originais
de duas execucoes que concluiram o fluxo fisico OpenLane.

## Configuracoes

| Run | Clock | Core utilization | Placement density |
|---|---|---|---|
| 184658 | 80 MHz | 35% | 0.50 |
| 203655 | 80 MHz | 30% | 0.45 |

Ambas utilizaram:
- PDK: sky130A
- Biblioteca: sky130_fd_sc_hd
- Estrategia efetiva de sintese: AREA 0
- CTS habilitado
- Top: top
- Clock: clk

## Utilizacao

Recomenda-se comecar pelo run_203655.json.

Os JSONs foram reconstruidos a partir do config_in.tcl.
Os arquivos TCL originais tambem estao preservados para auditoria.

Os caminhos absolutos presentes nos TCL pertencem ao servidor
original do ChipInventor e nao devem ser copiados diretamente
para uma nova configuracao.

Verifique o nome do top e o caminho do HDL gerado antes de sintetizar.

O fluxo fisico foi concluido, mas isso nao significa fechamento
de timing a 80 MHz nem signoff completo.

A nova montagem visual precisa ser validada separadamente.

## Resultados originais

Disponiveis em resultados/chipinventor/ e na Release
chipinventor-2026-12-17.

O template antigo permanece preservado para referencia historica.
