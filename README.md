# ChampionCHIP-RV32

**Um processador RISC-V de 32 bits, da arquitetura monociclo à implementação ASIC de um pipeline de cinco estágios.**

`RV32I + Zmmul + Xicrc` · `CLA16` · `SKY130` · `Verilog/SystemVerilog`

Projeto de desenvolvimento para a Fase 2 da ChampionCHIP eXperience. Esta é a base de trabalho da equipe, atualizada em 18/12/2026, e não uma submissão final ou um chip já fabricado.

## O que estamos construindo?

O processador busca instruções na memória, interpreta o que cada uma pede, realiza cálculos e acessos a dados e atualiza seus registradores. A proposta é executar o conjunto de instruções da competição com uma arquitetura modular, eficiente em área e capaz de sobrepor a execução de várias instruções. Em vez de escolher circuitos apenas pela teoria, comparamos alternativas de multiplicação, somadores, controle e organização do pipeline por simulação e síntese.

O ponto de partida é o [RV32I monociclo de Lucas Nogueira-Maluly](https://github.com/lucasnogueiramaluly/rv32i-single-cycle/tree/b21040846b542555501a7941a13a327d52b9812e), desenvolvido anteriormente como projeto pessoal. A versão atual acrescenta multiplicação, CRC, interfaces de memória com handshake, pipeline, forwarding e tratamento de hazards. A divisão inteira existe como perfil experimental, mas está desabilitada no perfil da competição. Veja a [origem e evolução](docs/historico/origem.md).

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

O pipeline é como uma linha de produção: enquanto uma instrução calcula um resultado, outra pode ser decodificada e uma terceira buscada. Dependências, desvios e esperas de memória exigem controle para preservar a ordem e a correção. O [guia didático do pipeline](docs/pipeline.md) explica isso com exemplos e sinais do nosso RTL; o [inventário arquitetural](docs/arquitetura.md) detalha interfaces e módulos. O diagrama acima é conceitual, não uma captura da plataforma.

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

## Comece aqui

| Quero... | Leia |
|---|---|
| Ajudar a equipe hoje | [COMECE AQUI](docs/COMECE_AQUI.md) |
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

## Situação e próximos passos

O RTL de referência está congelado; a montagem visual foi preparada, mas não validada. Prioridade: recuperar acesso ao ChipInventor, testar os blocos, integrar o firmware oficial na plataforma, preservar GDS/netlist/config da mesma run e concluir a documentação exigida. Não é necessário iniciar outra otimização arquitetural agora. A [lista de entrega](docs/entrega.md) e o [guia de contribuição](CONTRIBUTING.md) orientam a divisão do trabalho.

## Créditos e compartilhamento

Base técnica: Lucas Nogueira-Maluly. O comparador de um bit tem antecedente em atividade de Sistemas Digitais com Bruno Henrique Ribeiro. Ferramentas de IA auxiliaram código, infraestrutura, automação, documentação e análise; contribuições da equipe devem ser registradas conforme realizadas. Uso interno até revisão das regras e licenças; nenhuma licença nova é concedida por este pacote. O projeto original permanece separado e inalterado.
