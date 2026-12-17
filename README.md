# ChampionCHIP — Processador RISC-V de 32 bits

**RV32I + Zmmul + Xicrc · pipeline escalar · arquitetura aritmética otimizada · Sky130**

Repositório técnico de trabalho da equipe da Fase 2. Consolida o RTL congelado, a documentação em português, os experimentos, scripts de verificação e evidências de implementação física disponíveis em 17/12/2026. É uma base de colaboração e revisão, não a submissão definitiva nem uma declaração de chip pronto para fabricação.

## O projeto

O núcleo implementa uma arquitetura in-order de cinco estágios, com forwarding, detecção de hazards, fila de busca de instruções, interface de memória ready/valid, multiplicação inteira iterativa e CRC16. O objetivo é equilibrar funcionalidade, área e desempenho, selecionando arquiteturas por meio de experimentos quantitativos e preservando a correção funcional. A configuração da competição desabilita divisão; o perfil RV32IM adicional é experimental.

```mermaid
flowchart LR
 IF[Busca / PC] --> ID[Decode / registradores]
 ID --> EX[ALU / MUL / CRC]
 EX --> MEM[Memória / LSU]
 MEM --> WB[Writeback / retire]
 WB --> ID
 MEM -. forwarding .-> EX
 WB -. forwarding .-> EX
 EX -. redirect .-> IF
```

## Resultados principais

| Métrica | Resultado recuperado |
|---|---:|
| Ciclos do firmware histórico | 835 → 379 |
| CPI (249 instruções) | 3,353 → 1,522 |
| Ganho no mesmo clock | 2,203× |
| Exploração de multiplicadores | 25 + 77 + 39 configurações aprovadas, com referências repetidas |
| Referência Wallace CSA (Nangate45, isolada) | 3,810 kGE / 0,722 ns |
| CLA-16 integrado (Sky130, pré-layout) | 102.590,8928 µm² / 5,31712 ns |
| Diferencial profundo | 1.210/1.210 |
| Comparações de instruções, campanhas somadas | 4.586.109, dois perfis |
| riscv-tests | 88/88, dois perfis |
| QEMU | 100/100, dois perfis |
| Cloud 80 MHz / 30% | fluxo completo, DRC e LVS sem erros |
| Pior WNS setup cloud | −3,67 ns (não fechado) |

**Atenção:** os ~188 MHz estimados a partir da STA pré-layout não são uma frequência validada pós-layout. O resultado de 80 MHz atende setup/hold Typical, mas há violações em Slowest e de fanout/antena. Os números de validação são históricos, não novos testes realizados neste pacote.

## Documentação em português

| Capítulo | Conteúdo |
|---|---|
| [Arquitetura e módulos](docs/arquitetura.md) | Datapath, pipeline, interfaces, memória, inventário RTL |
| [ISA e codificações](docs/isa.md) | Instruções, formatos, particularidades do perfil |
| [Estudo do multiplicador](docs/experimentos/multiplicador.md) | Radix-256, Wallace/Dadda, CSA, Booth, seleção e resultados |
| [Estudo do somador](docs/experimentos/somador.md) | CLA parametrizado, equações e sweep 1–32 bits |
| [Evolução microarquitetural](docs/evolucao_microarquitetural.md) | Experimentos e ganhos de CPI/área/atraso |
| [Verificação](docs/verificacao.md) | Modelo independente, directed, QEMU, SAT e firmware |
| [Implementação física](docs/implementacao_fisica.md) | OpenLane/Sky130, runs, STA e última atualização |
| [ChipInventor](docs/chipinventor.md) | Importação modular e fluxo físico separado |
| [Reprodução](docs/reproducao.md) | Ferramentas, comandos e limites |
| [Equipe](docs/equipe.md) | Frentes para colaborar e próximos passos |
| [Entrega](docs/entrega.md) | Requisitos e roteiro de relatório/vídeo |
| [Rastreabilidade](docs/rastreabilidade.md) | Fontes, versões e limitações |
| [Dossiê histórico integral](docs/historico/dossie_2026-12-17.md) | Registro detalhado anterior à última run |

## Estrutura

```text
experiments/pipeline_cla16/rtl/  RTL original (23 arquivos)
experiments/referencia/          Scripts de experimentos históricos
verification/                   Scripts de validação preservados
chipinventor/                   Top de referência, template e config de exemplo
scripts/                        Preparação local da migração
resultados/                     CSVs, hashes e evidências selecionadas
docs/                          Documentação técnica e organização da equipe
```

## Primeiro teste

```bash
sha256sum -c resultados/rtl.sha256
python3 verification/rv32i_deep_verify.py --selftest
```

Consulte [reprodução](docs/reproducao.md) para simular o RTL e gerar o pacote ChipInventor. Não há GDS final nem gate-level netlist da run cloud neste snapshot: precisam ser preservados separadamente. A plataforma está bloqueada por limite de síntese/armazenamento; o trabalho em documentação e revisão pode continuar.

## Créditos e uso

Base técnica de Lucas Nogueira-Maluly, com contribuições a revisar e registrar junto à equipe. O comparador possui antecedente de atividade com Bruno Henrique Ribeiro; houve assistência de IA em desenvolvimento, scripts e análise. Referências de firmware e testes externos constam na documentação. Não se atribui autoria exclusiva ou licença nova ao material. Uso interno da equipe até revisão das regras da competição e autorização de publicação.
