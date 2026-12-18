[Voltar ao README](../README.md) · [Referência arquitetural](arquitetura.md)

# Entendendo nosso pipeline

## 1. Da instrução ao resultado

Uma instrução `ADD x5,x1,x2` pede a leitura de x1 e x2, soma e escrita em x5. O monociclo faz todas as etapas dentro de um clock longo. O multiciclo divide o trabalho em clocks menores, mas termina uma instrução antes de começar outra. O pipeline permite que etapas de instruções diferentes ocorram ao mesmo tempo. Ele melhora a vazão, não necessariamente a latência individual.

| Instrução | C1 | C2 | C3 | C4 | C5 | C6 | C7 |
|---|---|---|---|---|---|---|---|
| I1 | IF | ID | EX | MEM | WB | | |
| I2 | | IF | ID | EX | MEM | WB | |
| I3 | | | IF | ID | EX | MEM | WB |

Esse é o caso ideal de três instruções independentes. Nosso fetch possui handshake e fila, e MEM e EX podem esperar; portanto a tabela não é uma waveform medida. CPI ideal tende a 1, mas stalls, preenchimento e esvaziamento aumentam o CPI real.

## 2. Onde estão os estágios no código?

Abra [`rv32im_core.sv`](../experiments/pipeline_cla16/rtl/rv32im_core.sv). Os cinco estágios são funções e grupos de estado dentro do mesmo módulo, não cinco módulos independentes.

| Estágio | O que faz | Sinais para procurar |
|---|---|---|
| IF | Oferece pedido, aguarda resposta e guarda instrução/PC/erro na fila | `pc`, `fetch_pending`, `fetch_held`, `fifo_count`, `fetch_capture` |
| ID | Decodifica, lê RF, calcula imediato e alvos relativos, identifica dependências | `id_instr`, `id_imm`, `id_pc4`, `id_pcimm`, `id_stall`, `id_issue` |
| EX | Seleciona operandos, calcula ALU/CRC/MUL, resolve desvios e prepara memória | `forward_a/b`, `ex_valid`, `ex_fire`, `m_start`, `m_done`, `redirect` |
| MEM | Envia pedido uma vez e espera ACK/resposta; extrai dados de load | `mem_valid`, `mem_sent`, `mem_response`, `mem_pop`, `mem_wb_result` |
| WB | Aposenta instrução válida e atualiza RF | `wb_valid`, `wb_result`, `retire`, `wb_exception` |

```mermaid
flowchart LR
  PC --> F[Fetch / handshake]
  F --> Q[FIFO circular 3 entradas]
  Q --> D[Decode + RF + imediato]
  D --> R1[ID/EX]
  R1 --> E[ALU / M / CRC / branch]
  E --> R2[EX/MEM]
  R2 --> M[Load/store + resposta]
  M --> R3[MEM/WB]
  R3 --> W[Retire / RF]
  R2 -. resultado .-> E
  R3 -. resultado .-> E
  W -. bypass WB-ID .-> D
  E -. redirect .-> PC
```

Os registradores entre estágios guardam dados e sinais de controle. `valid` distingue conteúdo útil de uma bolha; não é necessário zerar todos os dados para invalidar uma instrução. `mem_slot` indica se MEM pode receber outra instrução; `ex_fire` indica avanço de EX; `id_issue` autoriza entrada de ID em EX. Essa coordenação evita sobrescrever uma instrução ainda pendente.

## 3. Dependências: por que forwarding?

```asm
ADD x5, x1, x2
SUB x6, x5, x3
AND x7, x6, x4
```

Se x1=10, x2=7, x3=2 e x4=15, os resultados são x5=17, x6=15 e x7=15. SUB precisa de x5 antes de ADD chegar a WB. Isso é RAW (read after write). Sem forwarding, ID deve esperar; com forwarding, EX usa o resultado mais recente diretamente dos registradores de pipeline.

No nosso código, `use_rs1/use_rs2` evitam dependências falsas, `ex_writes/mem_writes/wb_writes` verificam destino válido diferente de x0, e `dep_ex_a/b`, `dep_mem_a/b` detectam coincidências. Os seletores `sel_mem_a/b` e `sel_wb_a/b` são preparados no avanço ID→EX. O mux one-hot combina o resultado de MEM, WB ou operando capturado. Se EX ficar parado, captura o valor de WB antes que a fonte desapareça e atualiza seletores quando MEM avança. Isso é mais do que simplesmente adicionar um mux à ALU.

O bypass WB→ID resolve leitura e escrita do mesmo registrador na mesma borda; é diferente do forwarding para EX. A prioridade é sempre o produtor mais jovem entre os anteriores à instrução consumidora. A opção `FORWARD=0` usa interlocks mais conservadores e serve de comparação experimental.

## 4. Load-use e multiplicação

```asm
LW  x5, 0(x1)
ADD x6, x5, x2
```

O endereço do load existe em EX, mas o dado só chega com a resposta da memória. `id_stall` impede emissão imediata atrás de load em EX; `ex_load_wait` protege o consumo quando o produtor está em MEM. Não encaminhar o endereço como se fosse o dado. `mem_sent` impede reenviar o mesmo pedido; `mem_pop` espera resposta inclusive para stores.

O multiplicador usa quatro iterações aritméticas e mantém EX ocupado até `m_done`. `m_started` evita iniciar novamente a mesma operação. A unidade não começa atrás de memória mais antiga ainda pendente. O wrapper pode usar a ALU para corrigir a parte alta signed; por isso há ciclos além das quatro iterações. Veja [multiplicação](experimentos/multiplicador.md).

## 5. Desvios, fila e exceções

```asm
BEQ x1, x2, destino
ADD x7, x7, x8  # caminho errado se o branch for tomado
```

EX resolve o desvio. `redirect` altera PC e `kill_front` invalida instruções jovens; uma resposta de fetch já em trânsito é descartada por `fetch_discard`. Se um pedido ainda não foi aceito, o endereço ofertado permanece estável e o controle registra se sua resposta será descartada. Não basta mudar PC: é necessário impedir que instruções antigas da fila sejam aposentadas.

A fila de três entradas desacopla fetch de ID. Cada entrada guarda 65 bits (erro, PC e instrução). `fifo_head`, `fifo_tail` e `fifo_count` controlam consumo e produção; o limite de oferta reserva espaço para respostas pendentes. Erros de fetch, opcode, alinhamento e memória são tratados com bloqueio de instruções jovens e trap; não existe mecanismo completo de CSR ou modo privilegiado. O reset limpa controle e validade, não garante zerar x1–x31.

## 6. O que mudou no desempenho?

No programa histórico de 249 instruções, multiciclo: 835 ciclos (CPI 3,353); pipeline sem forwarding: 815; primeira versão com forwarding: 589; pipeline clássico com fetch melhorado: 379 (CPI 1,522). As mudanças posteriores reduziram atraso sem reduzir esses 379 ciclos. O ganho de 835/379 = 2,20× é no mesmo clock. Com atrasos pré-layout de 6,457 e 5,317 ns, a estimativa sobe a 2,68×. Não extrapolar para todos os programas.

A [evolução microarquitetural](evolucao_microarquitetural.md) contém as tentativas descartadas, números de área e decisões. A [verificação](verificacao.md) descreve como testar hazards e comparar estado arquitetural. Para uma apresentação, use exemplos simples acima e depois mostre uma waveform real, não uma tabela idealizada como se fosse medida.

## Questões para revisão técnica

- Por que reduzir CPI pode compensar um caminho crítico inicial maior?
- Por que o endereço calculado pela ALU não pode ser encaminhado como resultado de um load?
- Por que quatro passos aritméticos de multiplicação não equivalem necessariamente a quatro ciclos de latência total?
