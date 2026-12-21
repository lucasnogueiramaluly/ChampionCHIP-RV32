# ChampionCHIP-RV32

Processador RISC-V de 32 bits com pipeline de cinco estágios, levado do código ao layout em SKY130. Projeto da equipe **RISCos** para a Fase 2 da ChampionCHIP eXperience.

**[Relatório (PDF)](relatorio/relatorio_rascunho.pdf)** · [Documentação](docs/README.md) · [Pendências](ROADMAP.md) · [Checklist da entrega](docs/entrega.md)

## Onde está cada coisa

| Pasta | Conteúdo |
|---|---|
| [`rtl/`](rtl/) | Código do processador: **comece por aqui** |
| [`tb/`](tb/) | Testes dos módulos, do firmware e do núcleo completo |
| [`chipinventor/`](chipinventor/) | Blocos e montagem usados na plataforma |
| [`resultados/`](resultados/) | Relatórios de síntese e resumos dos testes |
| [`relatorio/`](relatorio/) | Relatório, evidências e roteiros do vídeo |
| [`docs/`](docs/) | Explicações técnicas |
| [`arquivo/`](arquivo/) | Material histórico, só para consulta |

## Principais resultados

| Indicador | Resultado |
|---|---|
| Instruções | 47 de 47: RV32I, multiplicação (Zmmul) e CRC (Xicrc) |
| Firmware oficial | **PASS** local e no ChipInventor: 379 ciclos, 249 instruções, CPI 1,522 |
| Ganho sobre a versão multiciclo | 2,20× no mesmo clock (antes: 835 ciclos) |
| Testes de módulos | 26 de 26 aprovados |
| Netlist pós-layout × RTL | Sem diferenças no firmware e em 100 programas aleatórios |
| Layout, alvo de 80 MHz | 0,4498 mm², densidade de 35,04%, sem erros de DRC e LVS |

**Limitações:** os 80 MHz são atendidos no corner típico, mas não no lento (setup de −3,67 ns), e há violações de antena, fanout e slew. O layout contém só o núcleo, sem memórias. Detalhes em [resultados físicos](docs/resultados_fisicos.md).

## Arquitetura

```mermaid
flowchart LR
  ROM[Memória de instruções] --> IF[IF: busca e fila]
  IF --> ID[ID: decodificação e registradores]
  ID --> EX[EX: ULA, multiplicação, CRC]
  EX --> MEM[MEM: acesso a dados]
  MEM --> WB[WB: escrita]
  MEM <--> RAM[Memória de dados]
  WB --> ID
  MEM -. encaminhamento .-> EX
  WB -. encaminhamento .-> EX
  EX -. desvio .-> IF
```

| Parte | Escolha |
|---|---|
| Busca | Fila de três entradas, interface ready/valid |
| Soma | Carry-lookahead com blocos de 16 bits |
| Multiplicação | Iterativa, quatro passos de 8 bits |
| CRC | CRC-16 de 8, 16 ou 32 bits em um ciclo |

Mais em [arquitetura](docs/arquitetura.md) e [pipeline passo a passo](docs/pipeline.md).

## Como testar

Requer Icarus Verilog e Python 3 (`matplotlib` e `Pillow` para as figuras).

```bash
(cd rtl && sha256sum -c SHA256SUMS)     # confere se o RTL é o original
bash relatorio/scripts/firmware.sh      # firmware oficial
bash relatorio/scripts/modulos.sh       # 26 testbenches
bash chipinventor/verificar.sh          # montagem em blocos
```

Outras campanhas e ferramentas em [como reproduzir](docs/reproducao.md).

## Créditos e compartilhamento

O ChampionCHIP-RV32 é de autoria de toda a equipe RISCos: Bruno Henrique Ribeiro Reis, Diego Fontes de Avila, Kevelyn Luanna Luiz Porto, Lucas Nogueira Maluly de Carvalho e Sophia Soares Mariano.

O projeto deriva de um [processador monociclo](arquivo/origem.md) de Lucas Nogueira Maluly de Carvalho. O comparador de um bit vem de uma atividade de Sistemas Digitais de Lucas com Bruno Henrique Ribeiro Reis. Ferramentas de IA auxiliaram em código, scripts, documentação e análise. Uso interno até a revisão das regras e licenças; este repositório não concede nenhuma licença nova.


## Entrega definitiva da Fase 2

- [Relatório técnico definitivo](relatorio/ChampionCHIP-RISCos-Relatorio.pdf)
- [Vídeo de apresentação](https://youtu.be/uptesdhYadU)
- [Rastreabilidade da entrega](relatorio/ENTREGA-FASE2.md)

A consolidação do repositório preserva a implementação
da competição e o histórico de contribuições da equipe RISCos.

A regressão funcional após a integração confirmou o resultado
do firmware oficial: PASS, 379 ciclos, 249 instruções e x4 igual a zero.

A implementação física tem clock alvo de 80 MHz, com timing
atendido no corner típico, mas fechamento incompleto no corner lento.
