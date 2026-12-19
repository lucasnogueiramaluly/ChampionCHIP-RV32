# Inventário do acervo e recuperação

Auditoria da árvore Git em 18/12/2026. O repositório é uma consolidação, não um backup integral do computador de desenvolvimento.

| Material | Presente | A recuperar |
|---|---|---|
| RTL final | 23 fontes congeladas e manifesto | Nenhuma fonte final identificada como ausente |
| TBs do monociclo | Cópia histórica do Git original | Adaptar somente se necessário |
| TBs do pipeline | Geradores diferenciais, directed, extended; piloto/smoke | TBs individuais e de sistema históricos não incluídos |
| Firmware | Referência oficial e registro histórico de PASS | firmware.log, firmware.vcd, TB dedicado, imagem/commit efetivamente usado |
| Multiplicação | RTL selecionado, tabelas de 25/77/39 configurações | Geradores, RTL de variantes, TBs, CSV/logs completos |
| Somadores e Yosys/ABC | Estudos, RTL final, scripts STA/formal | Scripts completos de sweeps, netlists e logs |
| Físico | CSVs e relatórios selecionados | GDS/GL/config reais, imagens e demais logs |

## Recuperação no computador

No checkout original, inventariar arquivos em experiments/, tb/, scripts/, build/ e backups em Downloads. Procurar por mul, multiplier, booth, wallace, dadda, adder, abc, firmware, testbench e tb_. Preservar caminhos, hashes, comandos, versões e resultados. Não incluir chaves, tokens, caches, PDKs ou arquivos pessoais. Revisar licenças e tamanho antes de versionar. Arquivos grandes podem ser arquivados separadamente com manifesto.

Prioridade: evidência do firmware e TBs exigidos pela competição; depois campanhas aritméticas completas. Não recriar resultados antigos e apresentá-los como originais.
