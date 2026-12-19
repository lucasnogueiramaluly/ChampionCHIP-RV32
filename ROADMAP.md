# Plano de trabalho — Fase 2

[README](README.md) · [Guia da equipe](docs/COMECE_AQUI.md) · [Requisitos da entrega](docs/entrega.md)

Atualizado em 19/12/2026. Este é o registro central de pendências, não uma afirmação de que as tarefas já foram executadas. Prazo recuperado: 20/12/2026, 23h59; confirmar no portal. Priorizar conformidade e evidências sobre novas otimizações. Responsáveis e horários serão definidos na reunião.

## P0 — Necessário para entregar

| ID | Estado | Atividade e procedimento | Critério de conclusão |
|---|---|---|---|
| P0.1 | Bloqueio a confirmar | Conferir franquia ChipInventor; solicitar suporte se necessário; baixar builds existentes antes de editar. [Guia](docs/chipinventor.md) | Acesso funcional ou alternativa aceita pela organização; backup verificado |
| P0.2 | Pendente | Confirmar fronteira core/sistema, ROM/SRAM, interfaces e requisitos de UART/GPIO com o guia/organização; fixar versão do firmware oficial. [ISA](docs/isa.md) · [Arquitetura](docs/arquitetura.md) | Top-level, mapa de memória e firmware identificados por versão/hash |
| P0.3 | Feito | Criar projeto separado; piloto de mux; importar módulos na ordem de dependência, conferir portas, parâmetros e conexões. [Manual](docs/migracao_blocos_nativos.md) | Blocos persistentes, diagrama nativo e HDL exportado |
| P0.4 | Feito por simulação; sem prova formal | Comparar montagem hierárquica/visual com RTL congelado; executar smoke e testes diferenciais pertinentes; equivalência quando possível. [Verificação](docs/verificacao.md) | Resultados comparáveis, divergências resolvidas e limitações registradas |
| P0.5 | Feito: TBs locais e diagramas da plataforma; TBs não executados no ChipInventor | Criar/executar TBs individuais no ChipInventor; cobrir casos normais e extremos, registrar estímulos e respostas. [Arquitetura](docs/arquitetura.md) | TB, PASS/FAIL, waveform e diagrama de cada módulo exigido |
| P0.6 | Feito: PASS local e na plataforma | Recuperar TB, firmware.log e firmware.vcd da execução anterior; repetir na montagem final da plataforma, verificar PC de sucesso, x4 e ausência de trap inesperado. [Verificação](docs/verificacao.md) | Log e waveform oficiais com versão do RTL e firmware |
| P0.7 | Feito; GDSII e GL fora do Git | Selecionar build correspondente à versão funcional; baixar GDSII, GL, config e relatórios da mesma execução; conferir área, densidade, DRC/LVS, timing e antena. [Resultados](docs/implementacao_fisica.md) | Arquivos não vazios, imagem do layout, identidade da versão e limitações explícitas |
| P0.8 | Rascunho pronto; falta revisão da equipe | Redigir PDF com ISA/codificações, datapath, módulos, testes, firmware e resultados físicos. [Entrega](docs/entrega.md) | PDF revisado, até 20 páginas e 10 MB, com evidências reais |
| P0.9 | Preparado | Adaptar roteiro e gravar demonstração após obter evidências. [Roteiro](docs/roteiro_video.md) | Vídeo 5–7 min, URL acessível aos avaliadores |
| P0.10 | Pendente | Conferir equipe, créditos, regras, arquivos e limites do portal; capitão submete. [Entrega](docs/entrega.md) | Checklist revisado e confirmação de submissão |

```mermaid
flowchart TD
 A[RTL congelado] --> B[Piloto e montagem nativa]
 C[Confirmar acesso e top-level] --> B
 B --> D[TBs e comparação funcional]
 D --> E[Firmware oficial]
 D --> F[Síntese da versão final]
 G[Documentação existente] --> H[Relatório e roteiro]
 E --> I[Evidências finais]
 F --> I
 H --> I
 I --> J[Revisão e submissão]
```

O backup dos builds e a preparação do relatório podem começar imediatamente. O fluxo físico final pode rodar em paralelo com o firmware após fixar a mesma versão. Não apresentar uma síntese antiga como prova de uma montagem nova sem rastreabilidade.

## Recuperação do acervo (em paralelo)

Recuperar do computador de desenvolvimento os TBs individuais e de sistema, firmware.log/firmware.vcd, variantes RTL e scripts/CSV completos das três campanhas de multiplicação e sweeps de somadores/ABC. Ver [inventário](docs/acervo.md). Não atrasar a entrega para recuperar experimentos opcionais; priorizar evidências oficiais.

## P1 — Engenharia física, se houver tempo

| Investigação | Procedimento e decisão |
|---|---|
| Configuração cloud | Preservar 80 MHz/35% e 30%; avaliar DELAY 0 ou frequência menor (55 MHz é hipótese, não resultado concluído), mudando uma variável por vez. |
| Timing multicorner | Comparar TT/SS/FF, RC min/nom/max, setup/hold, WNS/TNS e clock propagado. |
| Antena e limites elétricos | Conferir nets, fanout, slew e capacitância; avaliar reparos sem mascarar violações. |
| SDC | Revisar atrasos de IO, cargas, incerteza e caminhos não constrangidos. |
| Netlist | Simulação gate-level e equivalência se ferramentas permitirem; preservar resultados. |
| Campanhas locais | Recuperar resultados interrompidos no computador, sem repetir runs concluídos. |

Critério: melhoria mensurável com configuração, versão e relatórios registrados. Se ameaçar P0, adiar. Fechamento multicorner não foi demonstrado; não confundir com DRC/LVS limpos.

## P2 — Continuação após a entrega

Multiplicador parametrizável; redução de stalls e caminhos críticos; comparação com outros cores; energia por instrução com atividade real; macros de memória e integração de sistema; FPGA; expansão das provas formais. Cada proposta deve ter baseline, hipótese, teste e métrica.

## Acompanhamento da reunião

Registrar responsável, prazo interno, status, bloqueio e link da evidência por ID. Atualizar este arquivo ou issues vinculadas; não duplicar checklists de engenharia em outros documentos. Ver [equipe](docs/equipe.md).
