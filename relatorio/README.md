[README do projeto](../README.md) · [Entrega](../docs/entrega.md) · [ROADMAP](../ROADMAP.md)

# Relatório da Fase 2

Organizado conforme os tópicos 1 a 6 do guia de submissão, com conclusão e autoria no fim. **Precisa de revisão da equipe antes da entrega.** O que falta aparece em vermelho no PDF e em `build/pendencias.txt`.

```bash
bash compilar.sh           # relatorio_rascunho.pdf
bash compilar.sh --final   # relatorio_final.pdf; recusa pendências, mais de 20 páginas ou mais de 10 MB
bash scripts/firmware.sh   # repete a simulação do firmware (Icarus) e atualiza log e waveform
```

Requer `latexmk`, `pdflatex`, `pdfinfo` e Python 3 com `matplotlib` e `Pillow`; a simulação usa `iverilog`.

## Trocar a síntese

1. Copie os relatórios da nova execução para `resultados/sintese/<id>/`: `metrics.csv` e as pastas `*sta-rcx_min`, `*sta-rcx_nom` e `*sta-rcx_max`. Também funciona apontar para a pasta inteira de uma execução do OpenLane.
2. Coloque em `evidencias/sintese/<id>/`, **da mesma execução**: `layout.png`, o `.gds`, a netlist `.v` de `results/final/verilog/gl` e o `config.json`.
3. Em `config.json`, adicione a execução em `execucoes` e mude `execucao_principal`. Use `execucoes_comparadas` para escolher as colunas da tabela.
4. Marque `rtl_confirmado: true` só depois de conferir que o `top.v` sintetizado corresponde ao RTL do repositório.
5. Rode `bash compilar.sh`.

Tabelas, resumo, texto sobre timing e antena e lista de limitações são refeitos a partir dos relatórios. Não digite resultados de síntese nas seções. O Git ignora `*.gds`; guarde uma cópia separada.

**Se o RTL também mudar:** rode `scripts/firmware.sh` (o relatório acusa evidência desatualizada), repita as campanhas de verificação e a síntese pré-layout e revise as Tabelas de evolução e do CLA, que são fixas em `secoes/`.

## Onde editar

| Conteúdo | Arquivo |
|---|---|
| Equipe, links, execução de síntese | `config.json` |
| Conclusão, autoria e referências | `secoes/07_encerramento.tex` |
| Texto de cada tópico | `secoes/01_*.tex` a `06_*.tex` |
| Descrição dos módulos | `secoes/modulos/*.tex` |
| Diagrama e waveform de um módulo | `evidencias/modulos/<módulo>/diagrama.png` e `waveform.png` |
| Testbenches dos módulos | `../tb/modulos/`; rode `bash scripts/modulos.sh` para refazer logs e waveforms |
| Comparação netlist × RTL | `bash scripts/netlist.sh <top.nl.v>`; copie `build/netlist/netlist.log` para `evidencias/sintese/<id>/` |
| Datapath do ChipInventor | `evidencias/datapath.png` |
| Montagem em blocos: HDL exportado e comparação | `evidencias/montagem/` |
| Firmware no ChipInventor: log, waveform e arquivos usados | `evidencias/firmware_chipinventor/` |
| Codificação das instruções | `docs/isa.md` (lido na compilação) |
| Campanhas de verificação | `resultados/testes/` e `dados/verificacao.json` |
| Roteiros do vídeo (completo e por pessoa) | falas em `video/gerar_roteiros.py`; depois, `python3 video/gerar_roteiros.py` |
| Regras de geração | `scripts/gerar.py` |

Pendências escritas à mão usam `\pendente{...}`; apague o comando quando resolver.
