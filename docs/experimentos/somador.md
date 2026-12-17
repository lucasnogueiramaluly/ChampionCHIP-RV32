[Voltar ao índice](../../README.md)

# Estudo do somador carry-lookahead

## Objetivo e hipótese
O atraso da ALU e dos caminhos que reutilizam aritmética inteira depende da propagação de carry. Um ripple-carry propaga o carry bit a bit; carry-lookahead antecipa os termos de carry. Blocos maiores podem reduzir atraso, mas aumentam fan-in e área. O objetivo foi medir o efeito do tamanho do bloco no **core completo em Sky130**, com os demais parâmetros congelados.

## Implementação efetiva
O arquivo [adder_subtractor.v](../../experiments/pipeline_cla16/rtl/adder_subtractor.v) implementa `adder_subtractor` e `cla_block`. O controle `sub` seleciona B ou seu complemento e injeta `carry[0]=sub`, realizando A+B ou A+~B+1, módulo 2³². A fonte usa **p = A OR B** e g = A AND B para carry; a soma usa XOR. Em cada bit, C(i+1) = g(i) OR (p(i) AND C(i)). Expandindo a recorrência, C(i+1) é a OR dos produtos g(j) AND p(j+1)...p(i), mais o termo C(0) AND p(0)...p(i). Dois blocos de 16 bits compõem a candidata de 32 bits.

```mermaid
flowchart LR
 A[Operando A] --> L[CLA bits 15:0]
 B[Operando B] --> X[Inversão condicional]
 X --> L
 SUB[sub / carry-in] --> L
 A --> H[CLA bits 31:16]
 X --> H
 L -->|carry 16| H
 L --> R[Resultado 32 bits]
 H --> R
 H --> C[carry-out]
```

A expansão não é um Kogge–Stone. A granularidade é parametrizada; o default da macro é 8, portanto compilar explicitamente com `-DADDER_BLOCK_WIDTH=16`. A campanha SAT histórica conferiu soma/subtração e carry em todos os padrões de entrada, sob a configuração indicada.

## Resultados

| Bloco | Área lógica (µm²) | Atraso (ns) | Frequência estimada (MHz) | ADP relativo a CLA-8 |
|---:|---:|---:|---:|---:|
| 1 | 100.361 | 11,131 | 89,84 | 1,950 |
| 2 | 100.262 | 11,151 | 89,68 | 1,951 |
| 4 | 100.380 | 11,010 | 90,82 | 1,929 |
| 8 | 101.763 | 5,631 | 177,60 | 1,000 |
| **16** | **102.591** | **5,317** | **188,07** | **0,952** |
| 32 | 105.774 | 5,282 | 189,31 | 0,975 |

De 4 para 16 bits: atraso −51,7%, área +2,2%. De 8 para 16: atraso −5,6%, área +0,8%. O CLA-32 melhora o atraso em apenas ~0,7% sobre o CLA-16, com área ~3,1% maior. O CLA-16 é a escolha pelo menor produto área-atraso deste conjunto, não pelo menor atraso absoluto. Todas as linhas são resultados históricos de síntese/STA pré-layout do core, não valores pós-roteamento. O dado final está no JSON de síntese recuperado; os dados intermediários estão consolidados no dossiê. A biblioteca e o mapeamento mudam o ponto ótimo.
