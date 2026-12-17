[Voltar ao índice](../README.md)

# Entrega, evidências e organização da equipe

Checklist interno. Confirmar requisitos no edital e portal vigentes. Nenhuma tarefa abaixo está atribuída automaticamente a uma pessoa.

## 2. Exigências e estratégia da Fase 2

Fontes: Champion-chip-guia-5.pdf (Guia de submissão e Block Guide) e edital-fase-2.pdf. Portal em 17/12 informa prazo **20/12/2026 às 23:59**; confirmar cronograma vigente do portal quando divergir de PDF antigo.

| Critério (edital §5.2) | Pontos | Implicação |
|---|---:|---|
| Funcionamento | 30 | Datapath, RV32I/Zmmul/Xicrc e GDSII |
| Firmware e validação | 50 | Simulação de módulos e firmware oficial, waveforms |
| Relatório e vídeo | 20 | Documentação clara e demonstração |
| Total | 100 | A tabela não atribui pontos explicitamente a MHz |

Entregáveis: PDF até 20 páginas e 10 MB (limite mencionado no edital), vídeo YouTube de 5–7 min, GDSII, GL (gate-level netlist) em results/final/verilog/gl, config.json da síntese e todo código RTL + TB. O guia exige tabela ISA e codificações, datapath, diagramas de cada módulo realizados no ChipInventor, TBs individuais, área/densidade/imagem GDS, waveform e log do firmware. Confirmar limites reais dos outros uploads no portal. Capitão submete; o guia menciona refinamento físico na Fase 4. Priorizar funcionalidade, evidência, entrega e só então MHz adicionais. A síntese local é apoio, não substituto presumido do uso da plataforma.

Autoria: o projeto deriva do RTL original de Lucas. README antigo credita antecedente de comparador de 1 bit em atividade com Bruno Henrique Ribeiro e assistência de IA à infraestrutura, Makefile, síntese e área. Nesta campanha houve assistência em código, scripts, discussão e análise. Registrar contribuições verificáveis, licenças e fontes de testes/firmware; revisar com integrantes. Não declarar autoria exclusiva ou atribuir trabalho a integrantes ainda não confirmados. Edital prevê auditoria, arguição e desclassificação por dados fabricados, plágio ou fraude de autoria. Confirmar política de assistência de IA e conservar histórico real. Todos devem revisar e conseguir explicar o que for submetido.

## 15. Pendências priorizadas

### Bloqueadores da entrega (P0)

- [ ] Confirmar guia e regra de síntese do core/memórias/mock com organização, caso permaneça dúvida; identificar firmware oficial por commit/hash.
- [ ] Executar firmware oficial sobre a candidata final e no ChipInventor, log e waveforms com PC final, x4 e retire, sem trap inesperado. Caso não rode, corrigir primeiro a funcionalidade.
- [ ] Baixar GDS, GL e config.json correspondentes ao mesmo build cloud concluído; verificar arquivos não vazios e identidade de versão.
- [ ] Reunir diagramas de módulos no ChipInventor, TBs individuais, datapath e figuras de waveform e GDS.
- [ ] Escrever PDF ≤20 páginas, ≤10 MB e vídeo 5–7 min; checar cada item obrigatório; capitão confirmar upload antes de 20/12, 23:59.
- [ ] Conferir autoria, equipe, licenças e aderência a regras (inclusive assistência de IA), revisão humana e rastreabilidade.

### Engenharia física (P1)

- [ ] Ler relatórios completos do cloud 55/35, medir TT/SS/FF em RC min/nom/max, hold, TNS,WNS, slew/cap/fanout/antenna, DRC/LVS/XOR; conferir config realmente usada.
- [ ] Completar 75/35 local e consultar status dos demais pontos sem repetir 65/35 concluído.
- [ ] Corrigir ou justificar warnings de largura e testbench, preservar logs.
- [ ] Rever constraints e relógio propagado pós-CTS, dados de memória/IO, cap, incerteza, caminhos não constrangidos. Validar sem false paths fictícios.
- [ ] Resolver antenna e fanout/slew/cap com reparo físico direcionado. Verificar IR drop conforme fronteira top-level.
- [ ] Validar netlist elaborada exata e gate-level funcional com o mesmo firmware/TB (pós-layout com SDF se disponível). Não confundir com equivalência formal total.

### Melhorias opcionais (P2)

- [ ] Reexecutar a campanha completa no snapshot de release, com manifesto de ferramentas.
- [ ] Análise de potência baseada em atividade real, energia por instrução e desempenho com workloads distintos.
- [ ] Estudo de macro SRAM/ROM e área do SoC, pads e integração de alimentação; não faz parte dos números do core.
- [ ] Explorar novos pontos de Pareto somente após P0. Congelar a versão participante; reservar mudanças arquiteturais para fase seguinte.

## 16. Roteiro de relatório e vídeo

PDF proposto (20 páginas no máximo, orçamento a ajustar): p1 capa/resumo e versão; p2 objetivos e histórico; p3–4 ISA e codificações; p5 datapath; p6–7 pipeline e hazards; p8 RF/controle/ALU/shifter; p9 multiplicação/CRC; p10 memória/integração; p11–13 diagramas/TBs de módulos; p14 validação/cobertura; p15 firmware waveform e log; p16 metodologia PPA/varredura CLA; p17–18 OpenLane/layout/multicorner; p19 limitações/rastreabilidade; p20 conclusão/referências. Se houver muitos diagramas, combinar painéis legíveis sem omitir itens exigidos. Não transformar o dossiê inteiro em PDF submetido.

Vídeo 6 min: 0:00–0:40 objetivo, 0:40–2:00 arquitetura/dataflow e escolhas, 2:00–2:50 blocos/testes, 2:50–4:10 execução oficial com x4/PC final, 4:10–5:20 resultados OpenLane e GDS, 5:20–6:00 tradeoffs/limitações e conclusão. Não alegar chip fabricado ou 188 MHz pós-layout. Guardar URL acessível aos avaliadores.
