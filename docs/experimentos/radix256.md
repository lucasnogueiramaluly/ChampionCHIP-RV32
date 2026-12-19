# ChampionCHIP — Multiplicador iterativo radix-256

Proposta arquitetural discutida em 16/12/2026; ver créditos no [README](../../README.md).

## Conceito
Multiplicador 32 × 32 bits com quatro multiplicadores combinacionais 8 × 8, reutilizados ao longo de quatro iterações. Cada iteração consome um byte do multiplicador B, por deslocamento fixo de 8 bits, e resolve definitivamente um byte menos significativo do produto. Trata-se de shift-and-add em base 256, sem tabela de 256 múltiplos nem deslocador variável.

## Recorrência (versão unsigned)
Dividir A em quatro bytes A_j. Em cada iteração i, usar b = B[7:0] e calcular Q = soma, para j=0..3, de (A_j × b) << (8j). Q equivale a A × b.

Inicializar carry C = 0. Em cada uma das quatro iterações:

1. T = Q + C (40 bits).
2. Emitir T[7:0] como byte i do produto.
3. Atualizar C = T >> 8 (32 bits).
4. Deslocar B para a direita em 8 bits.

Após quatro iterações, concatenar C com os quatro bytes emitidos, em ordem adequada, obtendo o produto de 64 bits. O somador/resultado parcial precisa de 40 bits, enquanto o carry persistente precisa de apenas 32 bits. Não é necessário acumular em um somador de 64 bits a cada iteração. A largura de 40 bits é suficiente: para unsigned, Q + C <= (2^32-1)*255 + (2^32-1) < 2^40.

## Integração e validação
- Suportar MUL, MULH, MULHSU e MULHU (Zmmul). Uma opção é calcular o produto unsigned U e corrigir a palavra alta módulo 2^32: H = U[63:32] - (A_signed_negative ? B : 0) - (B_signed_negative ? A : 0). A palavra baixa é igual para signed e unsigned. Avaliar custo das correções e ciclos adicionais.
- Integrar à FSM multiciclo com start/busy/done ou contador de iterações. Quatro ciclos de cálculo unsigned; inicialização, correções de sinal e writeback podem acrescentar ciclos.
- Comparar em Sky130, sob as mesmas restrições: 32×32 combinacional, 32×8 reutilizado, quatro 8×8 reutilizados e shift-and-add binário. Medir área, timing, latência total e, se possível, energia por operação.
- Hipótese: 256 produtos elementares de um bit gerados simultaneamente contra 1024 em 32×32 convencional, sem implicar redução proporcional de área. Verificar se Yosys otimiza melhor um operador 32×8 ou quatro 8×8 explícitos.
- Confirmar se as regras da competição permitem latência adicional para multiplicação e reaproveitamento de RTL anterior.

Objetivo: reduzir área física sem sacrificar excessivamente a latência. Arquitetura proposta, ainda não validada por síntese ou simulação.
