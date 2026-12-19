# Histórico de consolidação

## 19/12/2026 — Reorganização das pastas

| Antes | Agora |
|---|---|
| `experiments/pipeline_cla16/rtl/` | `rtl/` |
| `relatorio/tb/` | `tb/` |
| `verification/rv32i_deep_verify.py`, `..._directed.py`, `..._extended.py` | `tb/campanhas/diferencial.py`, `dirigidos.py`, `estendida.py` |
| `chipinventor/migracao_blocos/` | `chipinventor/` |
| `resultados/cloud_80MHz_u30/`, `u35/` | `resultados/sintese/80MHz_u30/`, `80MHz_u35/` |
| `resultados/validacao_historica/` | `resultados/testes/` |
| `docs/historico/`, `tb/historico_monociclo/` | `arquivo/` |

Nenhum arquivo do RTL foi alterado. O teste `tb_piloto.sv` esperava a seleção invertida e foi corrigido.

## 19/12/2026 — Evidências da plataforma e relatório

- Relatório da Fase 2 em `relatorio/`, com testbenches, waveforms e diagramas dos 26 módulos.
- Montagem em blocos no ChipInventor: HDL exportado e comparação com o RTL.
- Firmware oficial repetido no ChipInventor: PASS, 379 ciclos.
- Netlist pós-layout comparada com o RTL em simulação funcional, sem atrasos.
- Nenhuma alteração no RTL.

## 18/12/2026 — Auditoria de acervo

Adiciona índices diretos de RTL, TBs, firmware e experimentos; recupera TBs históricos do monociclo a partir do commit original; distingue PASS histórico do firmware da validação final na plataforma e explicita arquivos experimentais ausentes. Nenhuma mudança no RTL congelado.

## 18/12/2026 — Organização da reta final

- Abertura técnica, navegação operacional e ROADMAP centralizado.
- Guia da equipe, checklist de submissão e critérios de conclusão.
- Revisão de linguagem, numeração e distinção entre resultados e planos.
- Nenhuma alteração no RTL ou nos resultados experimentais.

## 18/12/2026 — Base de colaboração

- README didático, guia do pipeline, guia de entrada da equipe, método de síntese e roteiro de vídeo.
- Integração do pacote de migração para blocos nativos, com fonte de referência intacta.
- Relatórios selecionados da primeira run cloud de 80 MHz/35%, complementando a run 80 MHz/30% já arquivada.
- Referência explícita ao projeto monociclo e às lacunas de histórico.
- Nenhuma mudança funcional no RTL congelado; nenhum novo resultado físico ou de equivalência alegado.

## 17/12/2026 — Snapshot recuperado (e409283)

Documentação técnica, 23 arquivos RTL, scripts de verificação, CSVs, top de referência e relatórios da segunda run cloud. Este é o primeiro commit do repositório de consolidação recuperado, não o início do desenvolvimento do processador.

## Desenvolvimento anterior

Consulte [origem](arquivo/origem.md), [evolução](docs/evolucao.md) e [dossiê](arquivo/dossie.md). As versões intermediárias são registros de experimentos, não commits reconstruídos artificialmente.
