[Voltar ao índice](../../README.md)

# Exploração de arquiteturas de multiplicação inteira

## Problema
O perfil Zmmul exige MUL, MULH, MULHSU e MULHU. Um multiplicador integral de 32×32 em uma etapa pode dominar área e caminho crítico. O objetivo foi encontrar uma arquitetura compacta com quatro iterações aritméticas e boa margem de clock. As campanhas isoladas usaram Nangate45; o core final foi posteriormente avaliado em Sky130. Não comparar diretamente kGE com µm² de tecnologias diferentes.

## Ideia radix-256 e recorrência
Escrever B = b0 + 256 b1 + 256² b2 + 256³ b3. Com C0=0, a cada passo calcular T=A·bi+Ci, emitir Pi=T mod 256 e armazenar Ci+1=floor(T/256). Ao final, os quatro bytes emitidos compõem a parte baixa; C4 é a parte alta. Como A≤2³²−1 e bi≤255, um valor parcial de 40 bits é suficiente. A proposta inicial de quatro blocos 8×8 está descrita em [ideia_radix256.md](ideia_radix256.md); a implementação final **não** consiste literalmente nesses quatro blocos.

## Campanhas isoladas

### 1. Exploração de granularidade e árvores (25/25 aprovações funcionais)

| Arquitetura | Iterações | Área (kGE) | Atraso (ns) |
|---|---:|---:|---:|
| Shift-and-add | 32 | 1,299 | 1,173 |
| Inferido radix-4 | 16 | 1,570 | 1,222 |
| Dadda-4 | 8 | 2,121 | 1,379 |
| Wallace-4 | 8 | 2,258 | 1,397 |
| Dadda-8 | 4 | 3,203 | 1,598 |
| Wallace-8 | 4 | 3,284 | 1,590 |
| Inferido radix-256 | 4 | 3,266 | 1,636 |
| Inferido radix-65536 | 2 | 5,616 | 1,920 |
| Combinacional completo | 1 | 10,430 | 2,452 |

A seleção inicial de quatro iterações reduz a área frente ao combinacional. O produto atraso×iterações é apenas uma estimativa aritmética, não a latência de aposentadoria. O orçamento inicial era 1,36895 ns.

### 2. Refinamento (77/77 aprovações; 48/77 no orçamento histórico)

| Arquitetura | Área (kGE) | Atraso (ns) |
|---|---:|---:|
| Wallace CSA CLA-8 | 3,810 | 0,722 |
| Wallace CSA Kogge–Stone | 3,722 | 0,791 |
| Dadda CSA CLA-8 | 3,609 | 0,877 |
| Wallace carry-select 8 | 3,438 | 1,140 |
| Booth Dadda carry-select 8 | 3,146 | 1,142 |
| Booth Dadda carry-select 8 (-D 1100) | 3,012 | 1,221 |
| Booth Dadda CLA-4 | 2,918 | 1,249 |
| Dadda referência | 3,203 | 1,598 |

Todos os candidatos listados acima têm quatro iterações. A redução carry-save evita propagar completamente o carry entre passos. Compressores 3:2 usam XOR para soma e função majoritária para carry; as árvores Wallace/Dadda organizam a redução, Booth altera a geração de produtos parciais, e os somadores finais variam a resolução do carry.

### 3. Refinamento de área (39/39 aprovações)

| Arquitetura | Área (kGE) | Atraso (ns) |
|---|---:|---:|
| Wallace CSA CLA-8 original | 3,810 | 0,722 |
| Wallace CSA CLA-8 mapeamento alternativo | 3,646 | 0,802 |
| Dadda CSA CLA-8 | 3,609 | 0,877 |
| Wallace segmentado 3 bits | 3,607 | 0,846 |
| Dadda segmentado 2 bits | 3,508 | 0,880 |
| Dadda segmentado 2 bits (-D 850) | 3,491 | 0,916 |
| Booth Dadda select-8 | 3,146 | 1,142 |

Total histórico: 141 configurações funcionais avaliadas contando referências repetidas. Não são 141 arquiteturas únicas. Tabelas são recortes dos resultados registrados, não CSV integral dos três laboratórios. Os scripts, TBs, RTL das variantes e resultados brutos de todas as variantes ainda precisam ser recuperados do computador de desenvolvimento. O [inventário](../acervo.md) registra essa lacuna; o código do multiplicador selecionado está presente, mas não equivale ao laboratório completo.

## Decisão e integração
A referência Wallace CSA CLA-8 de 0,722 ns foi selecionada pela margem temporal. Frente ao Dadda-8 de 1,598 ns, seu atraso diminuiu 54,8%, a área aumentou 18,9% e o produto área-atraso caiu 46,2%. A alternativa Booth CLA-4 prioriza área; Dadda segmentado oferece ponto intermediário. Não se trata de afirmar uma técnica aritmética inédita.

No [muldiv.sv](../../experiments/pipeline_cla16/rtl/muldiv.sv), o módulo `csa_step` forma produtos parciais a×digit, comprime-os junto ao estado carry-save e resolve o byte inferior. O estado persistente `s`, `c`, `carry`, `q` é atualizado em `MUL_RUN`; `q` desloca 8 bits a cada etapa. O contador encerra em 3, completando quatro passos. O somador de palavra alta é organizado em blocos de 8 bits. O wrapper [rv32im_m_extension.sv](../../experiments/pipeline_cla16/rtl/rv32im_m_extension.sv) seleciona o resultado e aplica correções da palavra alta assinada usando a ALU compartilhada.

```mermaid
flowchart LR
 A[A 32 bits] --> PP[Produtos parciais 32 x 8]
 Q[Q / byte inferior] --> PP
 PP --> CSA[Árvore CSA]
 ST[s, c, carry] --> CSA
 CSA --> L[Resolve byte inferior]
 L --> Q
 CSA --> ST
 ST --> HI[Somador final / parte alta]
 HI --> C[Correção signed via ALU]
 Q --> R[Parte baixa]
 C --> O[Resultado Zmmul]
 R --> O
```

Para MULH e MULHSU, a palavra alta do produto unsigned é corrigida por H = Hu − (A negativo? B : 0) − (B negativo? A : 0), módulo 2³², com a segunda correção apenas em MULH. A palavra baixa é igual para signed/unsigned. Captura, handshake e correções acrescentam ciclos; quatro iterações não equivalem a quatro ciclos de aposentadoria. O pipeline aguarda a conclusão da unidade; ela não aceita uma multiplicação por ciclo. O valor 0,722 ns descreve o candidato isolado histórico, não a latência medida do RTL integrado ou do chip roteado.
