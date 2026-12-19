# ChampionCHIP-RV32

**Núcleo RISC-V de 32 bits, escalar e in-order, com pipeline de cinco estágios, destinado à implementação ASIC em SKY130.**

`RV32I_Zmmul_Xicrc` · `CLA16` · `SKY130` · `Verilog/SystemVerilog`

Projeto para a Fase 2 da ChampionCHIP eXperience: implementação e validação de um processador com multiplicação inteira e CRC, incluindo diagramas, testes e fluxo físico no ChipInventor. A arquitetura incorpora forwarding, detecção de hazards, prefetch e multiplicação iterativa carry-save. Deriva de uma [implementação RV32I monociclo](docs/historico/origem.md), ampliada e caracterizada por campanhas de exploração arquitetural, síntese e verificação.

## Comece aqui — reta final

**[Guia da equipe](docs/COMECE_AQUI.md) · [Plano de trabalho e pendências](ROADMAP.md) · [Checklist da entrega](docs/entrega.md)**

| Estado em 19/12/2026 | Situação |
|---|---|
| RTL de referência e validação local | Fonte congelada; acervo experimental parcial |
| Implementação física do núcleo | Dois fluxos cloud completos; signoff multicorner e antena pendentes |
| Montagem modular no ChipInventor | 16 instâncias e 112 ligações; HDL exportado simulado e igual ao RTL no firmware e em 50 programas, com os 7 módulos internos acrescentados. [Evidência](relatorio/evidencias/montagem_chipinventor/) |
| Firmware oficial | PASS local e no ChipInventor: 379 ciclos, 249 instruções. [Evidência](relatorio/evidencias/firmware_chipinventor/) |
| TBs individuais | 26 módulos com testbench, waveform local e diagrama da plataforma. [TBs](relatorio/tb/modulos/) · [Evidências](relatorio/evidencias/modulos/) |
| Relatório, vídeo e submissão | [Rascunho do relatório](relatorio/relatorio_rascunho.pdf) pronto para revisão; vídeo, resposta da organização e submissão pendentes |

**Prioridade imediata:** revisar o relatório, gravar o vídeo, confirmar com a organização o uso de pipeline e o top-level, e submeter. Não é necessário redesenhar o processador nem refazer a síntese.

## Acesso direto ao código e aos testes

| Material | Local |
|---|---|
| RTL final (23 fontes) | [rtl/](rtl/) · [fontes efetivas](experiments/pipeline_cla16/rtl/) |
| Testbenches e campanhas | [tb/](tb/) · [verification/](verification/) |
| Experimentos aritméticos | [experiments/](experiments/) |
| Firmware oficial | [firmware/](firmware/) |
| Resultados e relatórios | [resultados/](resultados/) |
| Relatório da Fase 2 e evidências | [relatorio/](relatorio/) |

**Firmware oficial:** PASS em 835 ciclos/249 instruções no multiciclo (histórico) e 379/249 no pipeline, repetido localmente e no ChipInventor em 19/12/2026. A execução na plataforma usou o RTL em texto, não o HDL exportado do diagrama.

**Acervo incompleto:** o RTL final está integralmente versionado, mas nem todos os TBs históricos, variantes de multiplicação, scripts e dados brutos dos sweeps foram recuperados. Consulte o [inventário de recuperação](docs/acervo.md).

## Arquitetura em uma imagem

```mermaid
flowchart LR
  ROM[Memória de instruções] --> IF[IF: busca e fila]
  IF --> ID[ID: decode e RF]
  ID --> EX[EX: ALU, MUL, CRC]
  EX --> MEM[MEM: acesso a dados]
  MEM --> WB[WB: escrita e retire]
  MEM <--> RAM[Memória de dados]
  WB --> ID
  MEM -. forwarding .-> EX
  WB -. forwarding .-> EX
  EX -. redirect / flush .-> IF
```

O datapath utiliza encaminhamento de resultados, controle de dependências e redirecionamento de fetch. Consulte o [inventário arquitetural](docs/arquitetura.md) e o [guia didático](docs/pipeline.md). Diagrama conceitual, não captura da plataforma.

| Característica | Candidata da competição |
|---|---|
| Organização | Escalar, in-order, cinco estágios, fila de fetch de três entradas |
| Aritmética | CLA de 16 bits, shifter combinatório, comparador, multiplicador iterativo carry-save |
| Multiplicação | Quatro passos aritméticos de 8 bits; ciclos adicionais de controle/correção |
| CRC | CRC16 para dados de 8, 16 ou 32 bits |
| Memória | Interfaces ready/valid, ROM e SRAM comportamentais na simulação |
| Configuração | `ADDER_BLOCK_WIDTH=16`, `ENABLE_DIV=0`, `CRC_SWAP_OPERANDS=1`, `FORWARD=1` |

## O que já conseguimos

| Indicador | Resultado histórico |
|---|---:|
| Testes do monociclo original | 55/55 |
| Ciclos do programa de referência | 835 → 379 (249 instruções) |
| CPI | 3,353 → 1,522 |
| Ganho de execução no mesmo clock | 2,20× |
| Ganho estimado incluindo atraso pré-layout | 2,68× |
| Configurações de multiplicador avaliadas | 25 + 77 + 39, incluindo referências repetidas |
| Comparações de instruções acumuladas | 4.586.109, dois perfis |
| Equivalência RTL × elaborado | 8.809/8.809, resultado histórico relatado |
| ChipInventor 80 MHz / 35% e 30% | Fluxos completos, DRC/LVS sem erros |

A área lógica pré-layout do CLA16 foi 102.591 µm², com atraso de 5,317 ns. A frequência derivada de ~188 MHz é uma estimativa pré-layout, **não** frequência garantida do chip roteado. Os layouts cloud têm violações de setup no corner lento e de antena/fanout. O core físico não inclui macros de memória. Veja [resultados físicos](docs/implementacao_fisica.md) e [verificação](docs/verificacao.md) para metodologia, evidências e limitações.

## Documentação técnica

| Quero... | Leia |
|---|---|
| Ajudar a equipe hoje | [COMECE AQUI](docs/COMECE_AQUI.md) · [ROADMAP](ROADMAP.md) |
| Entender pipeline e forwarding | [Pipeline passo a passo](docs/pipeline.md) |
| Entender os blocos e a ISA | [Arquitetura](docs/arquitetura.md) · [ISA](docs/isa.md) |
| Explicar por que escolhemos os circuitos | [Multiplicação](docs/experimentos/multiplicador.md) · [Somador](docs/experimentos/somador.md) · [Evolução](docs/evolucao_microarquitetural.md) |
| Entender Yosys, ABC e layout | [Método de síntese](docs/sintese_metodo.md) · [Resultados físicos](docs/implementacao_fisica.md) |
| Simular ou verificar | [Verificação](docs/verificacao.md) · [Reprodução](docs/reproducao.md) |
| Montar no ChipInventor | [Migração](docs/chipinventor.md) · [Blocos nativos](docs/migracao_blocos_nativos.md) |
| Fazer o relatório e vídeo | [Entrega](docs/entrega.md) · [Roteiro](docs/roteiro_video.md) |
| Investigar a história | [Rastreabilidade](docs/rastreabilidade.md) · [Dossiê](docs/historico/dossie_2026-12-17.md) · [Changelog](CHANGELOG.md) |

## Código e reprodução

```text
experiments/pipeline_cla16/rtl/   fonte de referência congelada (23 arquivos)
experiments/referencia/           scripts históricos de STA e formal
verification/                    campanhas funcionais
chipinventor/                    top elaborado de referência, templates e migração
resultados/                      CSVs, hashes e relatórios selecionados
docs/                            guias, experimentos e histórico
scripts/                         preparação e automação
```

Na raiz, `sha256sum -c resultados/rtl.sha256` verifica a integridade do RTL. `python3 verification/rv32i_deep_verify.py --selftest` testa o modelo Python; não simula o hardware. Para executar o RTL, veja as dependências e comandos em [reprodução](docs/reproducao.md). Não compile simultaneamente as variantes da migração.

## Créditos e compartilhamento

Base técnica: Lucas Nogueira-Maluly. O comparador de um bit tem antecedente em atividade de Sistemas Digitais com Bruno Henrique Ribeiro Reis. Ferramentas de IA auxiliaram código, infraestrutura, automação, documentação e análise; contribuições da equipe devem ser registradas conforme realizadas. Uso interno até revisão das regras e licenças; nenhuma licença nova é concedida por este pacote. O projeto original permanece separado e inalterado.
