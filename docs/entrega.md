[Voltar ao índice](../README.md)

# Entrega, evidências e organização da equipe

Checklist interno. Confirmar requisitos no edital e portal vigentes. Nenhuma tarefa abaixo está atribuída automaticamente a uma pessoa.

## Exigências e estratégia da Fase 2

Fontes: Champion-chip-guia-5.pdf (Guia de submissão e Block Guide) e edital-fase-2.pdf. Portal em 17/12 informa prazo **20/12/2026 às 23:59**; confirmar cronograma vigente do portal quando divergir de PDF antigo.

| Critério (edital §5.2) | Pontos | Implicação |
|---|---:|---|
| Funcionamento | 30 | Datapath, RV32I/Zmmul/Xicrc e GDSII |
| Firmware e validação | 50 | Simulação de módulos e firmware oficial, waveforms |
| Relatório e vídeo | 20 | Documentação clara e demonstração |
| Total | 100 | A tabela não atribui pontos explicitamente a MHz |

Entregáveis: PDF até 20 páginas e 10 MB (limite mencionado no edital), vídeo YouTube de 5–7 min, GDSII, GL (gate-level netlist) em results/final/verilog/gl, config.json da síntese e todo código RTL + TB. O guia exige tabela ISA e codificações, datapath, diagramas de cada módulo realizados no ChipInventor, TBs individuais, área/densidade/imagem GDS, waveform e log do firmware. Confirmar limites reais dos outros uploads no portal. Capitão submete; o guia menciona refinamento físico na Fase 4. Priorizar funcionalidade, evidência, entrega e só então MHz adicionais. A síntese local é apoio, não substituto presumido do uso da plataforma.

Créditos e proveniência: consultar [README](../README.md#créditos-e-compartilhamento) e [rastreabilidade](rastreabilidade.md). Registrar contribuições verificáveis, licenças, fontes e assistência de ferramentas. O edital prevê auditoria e desclassificação por fraude de autoria, plágio ou dados fabricados. Todos devem revisar e conseguir explicar o material submetido.

## Checklist de submissão

O acompanhamento de engenharia está no [ROADMAP](../ROADMAP.md). Antes de enviar, conferir:

- [ ] PDF até 20 páginas e 10 MB, com ISA/codificações, datapath, módulos e explicações.
- [ ] Diagramas nativos, TBs individuais, logs e waveforms do firmware oficial.
- [ ] Área, densidade e imagem do GDS; GDSII, netlist GL e config da mesma execução.
- [ ] Código RTL e TBs completos; conferir limite de arquivo no portal.
- [ ] Vídeo YouTube de 5–7 min, acessível aos avaliadores.
- [ ] Equipe, créditos, licenças, regras e prazo confirmados; capitão realiza envio.

## Roteiro de relatório e vídeo

PDF proposto (20 páginas no máximo, orçamento a ajustar): p1 capa/resumo e versão; p2 objetivos e histórico; p3–4 ISA e codificações; p5 datapath; p6–7 pipeline e hazards; p8 RF/controle/ALU/shifter; p9 multiplicação/CRC; p10 memória/integração; p11–13 diagramas/TBs de módulos; p14 validação/cobertura; p15 firmware waveform e log; p16 metodologia PPA/varredura CLA; p17–18 OpenLane/layout/multicorner; p19 limitações/rastreabilidade; p20 conclusão/referências. Se houver muitos diagramas, combinar painéis legíveis sem omitir itens exigidos. Não transformar o dossiê inteiro em PDF submetido.

Vídeo 6 min: 0:00–0:40 objetivo, 0:40–2:00 arquitetura/dataflow e escolhas, 2:00–2:50 blocos/testes, 2:50–4:10 execução oficial com x4/PC final, 4:10–5:20 resultados OpenLane e GDS, 5:20–6:00 tradeoffs/limitações e conclusão. Não alegar chip fabricado ou 188 MHz pós-layout. Guardar URL acessível aos avaliadores.
