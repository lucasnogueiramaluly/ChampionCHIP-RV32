[Voltar ao índice](../README.md)

# Exploração microarquitetural e aritmética

Campanhas de desenvolvimento: métricas pré-layout, não frequência validada em silício.

## 4. Primeira campanha: multiciclo e otimizações em Nangate45

[Histórico] Yosys, ABC, OpenSTA, Icarus; clock ideal, sem parasitas P&R nem memórias externas.

| Versão | Área kGE | Atraso ns | MHz estimados |
|---|---:|---:|---:|
| RV32I original (experimento) | 14,906 | 2,99084 | 334,4 |
| RV32I otimizado | 14,407 | 1,23579 | 809,2 |
| RV32IM integração inicial | 21,367 | 1,64353 | 608,4 |
| Alterações mínimas | 21,396 | 1,54415 | 647,6 |
| Alinhamento otimizado | 21,370 | 1,47801 | 676,6 |
| Multiciclo otimizado | 21,327 | 1,46715 | 681,6 |

Diferença 14,895 vs 14,906 kGE: versões/campanhas diferentes, não um único valor exato. RV32I otimizado vs original: −3,35% área e −58,7% atraso; RV32IM multiciclo otimizado vs original: +43,1% área e −50,9% atraso.

Escolhas: leitura RF one-hot; barrel shifter combinatório onehot_3_2; seleção agrupada na ALU; CLA-8 escolhido nessa fase; árvore carry-save e multiplicação iterativa em vez de multiplicador totalmente combinatório; divisor radix-2 restoring experimental de aproximadamente 71 ciclos após captura; compartilhamento de registradores e correções com ALU; otimização de alinhamento e máscaras. Memória passa a suportar requisição/resposta de latência variável.

Unidade MUL/DIV isolada: 5,024 kGE; 0,81630 ns; potência vectorless estimada 4,697 mW; 2.424/2.424 testes. Árvore Wallace isolada chegou a 0,722 ns; não equivale ao caminho crítico integrado. Primeira integração e mudanças mínimas: 3.364/3.364 verificações cada; alinhamento e commit otimizado: 882/882 cada. Não somar esses números como instruções aposentadas.

Sweep de restrição ABC: default, 700/800/900/1000/1200 ps retornaram 21,370 kGE / 1,47801 ns; 1400 ps, 21,182 kGE / 1,50895 ns. Indício de saturação naquele conjunto; não prova ótimo global.

## 5. Evolução do pipeline em Sky130

A base multiciclo executa o programa em 835 ciclos. Mudar para pipeline permite sobrepor busca, decode, execução, memória e writeback; ainda precisa lidar com latência de memória, hazards e unidades iterativas.

| Versão histórica | Área lógica µm² | Atraso ns | Ciclos | CPI | Ganho estimado vs multiciclo |
|---|---:|---:|---:|---:|---:|
| Multiciclo | 83.164 | 6,457 | 835 | 3,353 | 1,00× |
| Pipeline sem forwarding | — | — | 815 | 3,273 | 1,025× mesmo clock |
| Pipeline inicial + forwarding | 93.296 | 7,138 | 589 | 2,365 | 1,28× |
| Tentativa de fetch otimizado | 93.112 | 7,329 | 589 | 2,365 | 1,25× |
| Pipeline clássico e fetch melhorado | 102.759 | 7,086 | 379 | 1,522 | 2,01× |
| Pre-forwarding | 102.030 | 5,752 | 379 | 1,522 | 2,47× |
| Fila circular | 101.414 | 5,787 | 379 | 1,522 | 2,46× |
| Captura antecipada | 101.763 | 5,631 | 379 | 1,522 | 2,53× |
| Experimento de lógica descartado | 102.745 | 5,686 | 379 | 1,522 | Pior que referência |
| Subtrator dedicado de correção | 102.835 | 5,592 | 379 | 1,522 | 2,54× |
| **CLA-16 congelado** | **102.591** | **5,317** | **379** | **1,522** | **2,68×** |

[Histórico] campanhas build/pipeline*/sky130_fwd1; linha final corroborada pelo JSON de síntese congelado. Os ganhos de CPI incluem mudanças no fetch/interface de memória, não só pipeline. Meta exploratória de 3× exigiria ~4,742 ns para 379 ciclos; não foi atingida. O atraso/frequência são pré-layout.

Decisões e razões:
1. Primeiro pipeline com stalls conservadores pouco alterou CPI. Forwarding reduziu 815 → 589 ciclos, mas caminho ALU/ID ficou longo.
2. Primeira tentativa de mudar fetch não alterou CPI e piorou atraso; descartada.
3. Reorganização clássica IF/ID/EX/MEM/WB, buffer e sincronização de ROM reduziram 589 → 379 ciclos.
4. Preparação antecipada de seletores de dependência (pre-forwarding) reduziu ~18,8% do atraso vs clássico sem mudar CPI.
5. Fila circular de três entradas reduziu área; desempenho praticamente empatado. Captura antecipada de operandos durante espera reduziu o atraso novamente.
6. Mudanças adicionais de lógica que aumentaram área e atraso foram revertidas.
7. Subtrator dedicado na correção da multiplicação reduziu 5,631 → 5,592 ns (~0,7%) por +1,1% de área; preferiu-se compartilhar ALU.
8. Reavaliou-se CLA após mudar biblioteca e organização do processador; o CLA-8 antes adotado não foi mantido automaticamente.

### 5.1 Sweep do carry-lookahead em Sky130

| Bloco | Área µm² | Atraso ns | MHz estimados | Speedup | ADP/CLA-8 |
|---|---:|---:|---:|---:|---:|
| CLA-1 | 100.361 | 11,131 | 89,84 | 1,28× | 1,950 |
| CLA-2 | 100.262 | 11,151 | 89,68 | 1,28× | 1,951 |
| CLA-4 | 100.380 | 11,010 | 90,82 | 1,29× | 1,929 |
| CLA-8 | 101.763 | 5,631 | 177,60 | 2,53× | 1,000 |
| **CLA-16** | **102.591** | **5,317** | **188,07** | **2,68×** | **0,952** |
| CLA-32 | 105.774 | 5,282 | 189,31 | 2,69× | 0,975 |

CLA-16 vs 8: +0,81% área, −5,57% atraso, +5,9% frequência; ADP −4,8%. CLA-32 acrescenta ~3,1% área por +0,66% frequência. CLA-16 foi a melhor relação área-atraso entre as medidas desse sweep. Não é garantia sob qualquer tecnologia ou floorplan.
