[Voltar ao README](../README.md)

# Da descrição RTL ao layout ASIC

## Ferramentas e perguntas

| Ferramenta/etapa | O que faz | O que podemos aprender |
|---|---|---|
| Icarus Verilog | Simula RTL e testbench | Correção funcional e ciclos |
| Yosys | Elabora parâmetros, transforma RTL e otimiza lógica | Estrutura, células e área lógica |
| ABC (integrado ao Yosys) | Mapeia lógica para biblioteca de células | Compromisso área/atraso e restrições de mapeamento |
| OpenSTA | Analisa caminhos temporais | Atraso, setup, hold, WNS/TNS |
| OpenLane/OpenROAD | Orquestra síntese, floorplan, PDN, placement, CTS e routing | Área física, congestionamento e parasitas |
| Magic/KLayout/Netgen | Geometria, stream-out e comparação de conectividade | DRC, XOR e LVS |

A campanha original também usou LUT6 (referência FPGA genérica) e Nangate45 para exploração lógica. Não comparar diretamente área em kGE com área Sky130 em µm². O kGE normaliza área por uma porta de referência; não é contagem exata de portas. A área de células exclui espaço de roteamento, margens e outros elementos do die.

```mermaid
flowchart TD
 RTL[RTL + parâmetros] --> Y[Yosys / ABC + Liberty]
 Y --> N[Netlist mapeada]
 N --> F[Floorplan + PDN]
 F --> P[Placement + CTS]
 P --> R[Global e detailed routing]
 R --> S[Extração SPEF + STA]
 R --> G[GDSII]
 G --> C[DRC / LVS / XOR / antena]
```

## Como interpretar os experimentos

- **CPI** = ciclos / instruções aposentadas; **IPC** é o inverso. Tempo = ciclos × período. Comparar o mesmo programa, perfil e condições de memória.
- **Atraso pré-layout** usa células e modelo de carga, sem os parasitas reais do roteamento. A estimativa 1/atraso não é frequência de signoff.
- **Setup slack** é a margem antes da borda de captura; negativo indica atraso excessivo. **Hold slack** verifica estabilidade depois da borda. WNS é a pior margem negativa (ou a pior margem reportada, conforme ferramenta); TNS agrega violações negativas.
- **PVT** representa processo, tensão e temperatura. RC min/nom/max representam modelos de parasitas; analisar combinações, não apenas Typical.
- **Utilização alvo** orienta floorplan; densidade de placement e utilização efetiva são métricas diferentes. Aumentar densidade pode diminuir die, mas piorar congestionamento e timing.
- **DRC/LVS/XOR** verificam geometria, conectividade e consistência de layouts. Antena, slew, cap, fanout e timing são verificações distintas. Fluxo concluído não implica fechamento integral.
- Potência vectorless depende de hipóteses de atividade, frequência e biblioteca. Não é medição de consumo em silício nem energia por instrução.

## Experimentos e escolhas

A exploração ABC em Nangate45 variou restrições de atraso (700–1400 ps e default). O sweep de CLA em Sky130 variou blocos 1–32; CLA16 foi escolhido por produto área-atraso, não por menor atraso absoluto. A campanha física variou frequência/utilização, com falhas de congestionamento e problemas de roteamento documentados. As duas runs cloud de 80 MHz usam AREA 0; a de 30% reduz a violação lenta ao custo de die maior e mais antena. Consulte [evolução](evolucao_microarquitetural.md), [resultados](implementacao_fisica.md) e os [CSVs](../resultados/).

Para reproduzir, fixe hash RTL, parâmetros, versões de ferramentas/PDK, Liberty, SDC, estratégia, frequência e densidade. Altere uma variável de cada vez quando possível. Registre inclusive falhas e nunca trate relatório ausente como zero. O fluxo local serve à investigação; a entrega precisa das evidências exigidas no ChipInventor.

## Questões para revisão técnica

- O que diferencia área lógica, área do core e área do die?
- Por que DRC/LVS limpos não significam fechamento temporal em todos os corners?
