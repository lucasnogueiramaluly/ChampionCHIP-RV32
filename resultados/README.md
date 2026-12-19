[README do projeto](../README.md) · [Resultados físicos](../docs/resultados_fisicos.md) · [Verificação](../docs/verificacao.md)

# Resultados

| Caminho | Conteúdo |
|---|---|
| `sintese/80MHz_u30/` | **Síntese entregue**: 80 MHz, utilização de 30% (execução 2026.12.17, 20:36:56) |
| `sintese/80MHz_u35/` | Síntese de comparação: 80 MHz, utilização de 35% (execução 2026.12.17, 18:46:58) |
| `sintese/execucoes_locais.csv` | Execuções locais do OpenLane |
| `sintese/sta_pre_layout.csv` | 85 casos de timing antes do layout |
| `sintese/auditoria/` | Resumos de sínteses locais anteriores |
| `testes/` | Resumos das campanhas: dirigidos, QEMU, reset e `riscv-tests` |
| `testes/cobertura.csv` | Instruções e eventos exercitados |

Os nomes dentro de `signoff/` são os criados pelo OpenLane. GDSII e netlist final são grandes demais para o Git. Caminhos absolutos nos relatórios são do ambiente em que rodaram.
