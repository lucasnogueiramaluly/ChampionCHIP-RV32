[Voltar ao índice](../README.md)

# Arquitetura do núcleo

Referência técnica do RTL congelado. Os diagramas Mermaid são conceituais; não são capturas do ChipInventor.

## 6. Especificação da candidata congelada

| Item | Implementação |
|---|---|
| XLEN | 32 bits; instruções 32 bits, sem C |
| Organização | Escalar in-order, 5 estágios, até uma aposentadoria por ciclo |
| RF | 32×32 arquitetural; x0 fixo zero, 31 graváveis |
| PC reset | 0x00400000 |
| Clock e reset | clk; rst ativo alto, síncrono na lógica sequencial e bloqueio de handshakes |
| Perfil de competição | RV32I + Zmmul + Xicrc; divisão desabilitada |
| Elaboração | ADDER_BLOCK_WIDTH=16, ENABLE_DIV=0, CRC_SWAP_OPERANDS=1, FORWARD=1 |
| CRC | POLY=0x1021; LSB_FIRST=0; LOW_BYTE_FIRST=0; XOR_OUT=0 |
| Top fonte | rv32im_core |
| Top ChipInventor | top, núcleo elaborado renomeado |
| Top sistema | championchip_system, core + memória comportamental |
| Trap | saída trap, internos trap_pc e trap_instruction |
| Observabilidade | retire, retire_pc, retire_instruction, WB e RF internos |
| Barramentos | endereços palavra de 30 bits, ready-valid request/response, mask 4 bits |

Importante: defaults de rv32im_core.sv são ENABLE_DIV=1 e CRC_SWAP_OPERANDS=0. championchip_system.sv usa ENABLE_DIV=0, mas CRC_SWAP_OPERANDS=0. **A candidata depende de overrides explícitos**. Nome histórico rv32im_core não equivale a suporte a DIV no produto da competição.

### 6.1 Datapath conceitual

```mermaid
flowchart LR
 ROM[ROM síncrona compartilhada] --> IF[IF: PC e fetch]
 IF --> FIFO[Fila circular 3 entradas]
 FIFO --> ID[ID: decode / RF / imm / PC+4 e PC+imm]
 ID --> EX[EX: forwarding / ALU CLA16 / MUL / CRC / branch]
 EX --> MEM[MEM: endereço / mask / handshake]
 MEM --> WB[WB: retire e RF]
 WB --> ID
 MEM -. bypass .-> EX
 WB -. bypass .-> EX
 EX -. redirect e flush .-> IF
 MEM <--> MAP[Arbitragem / mapa]
 MAP <--> RAM[SRAM comportamental byte-mask]
 MAP <--> ROM
```

Este é esquema funcional, não captura exigida do ChipInventor.

| Estágio | Funções e estado |
|---|---|
| IF | PC, requisição alinhada, fetch_pending/fetch_pc, oferta não aceita, descarte de respostas wrong path |
| IF/ID | FIFO circular de três entradas com 65 bits cada (erro + PC + instrução), head/tail/count |
| ID | Decode, legalidade, RF, imediato, PC+4 e PC+imm, seletores de dependência; registros ID/EX |
| EX | Forwarding, ALU, branch/jump, alinhamento, MUL/CRC; ex_valid, m_started; EX/MEM |
| MEM | transação única e espera ACK, byte masks, sign/zero extension, bus faults; mem_sent/mem_valid |
| WB | aposentadoria em ordem, write enable e trap preciso; wb_valid/exception |

**Hazards e controle:**
- RAW: dependências somente quando rs1/rs2 usados e rd≠x0; prioridade ao resultado recente. Seletores one-hot precomputados, caminhos MEM/WB → EX; não há bypass combinatório EX→ID de dados.
- Load-use: espera por dado real de memória, nunca encaminha o endereço como resultado. FORWARD=0 usa stalls conservadores.
- MUL: ocupa EX até done, não recomeça a mesma instrução; não inicia atrás de transação de memória mais antiga que ainda falhe/esteja pendente.
- Desvio em EX: taken/JAL/JALR redirecionam, invalidam jovens e descartam resposta de busca anterior; JALR zera bit0 e testa alinhamento do bit1.
- Payload estável com valid e sem ready; store aguarda ACK; backpressure; uma busca pendente, buffer de oferta ainda não aceita e FIFO para desacoplamento. ROM compartilhada arbitra load de dados e fetch.
- Falhas: fetch, opcode ilegal, sistema/trap, desalinhamento, bus error impedem escrita indevida e execução jovem. RF escreve somente no retire válido. Não é implementação completa de modo privilegiado, CSR ou mtvec.
- Reset: limpa pipeline, handshakes e controle. RF não possui reset explícito de x1–x31; não prometer zero em RF/SRAM após reset.

### 6.2 Unidades aritméticas

**CLA-16:** soma/subtração com generate/propagate, cálculo de carry por blocos parametrizados de 16; B invertido e carry-in para subtração. Dois blocos para 32 bits. Usar a mesma macro na síntese e TB.

**ALU:** ADD/SUB, comparações signed/unsigned, AND/OR/XOR, shifts, seleção agrupada. Comparador fornece equal e greater usados por branch control; SLT/SLTU retornam 0/1.

**Shifter:** 0–31 posições; inversão dos bits compartilha caminho para esquerda/direita; seleção one-hot em grupos 3 e 2 bits (0–7 e 0/8/16/24); extensão de sinal para SRA/SRAI. Combinatório, não iterativo.

**Multiplicador:** digit-serial de 8 bits por passo (radix-256 nesse sentido), árvore de produtos parciais e compressores carry-save; registradores s/c/carry e q; quatro iterações em MUL_RUN, q deslocado em 8. Não confundir com quatro multiplicadores independentes 8×8 ou quatro clocks totais por aposentadoria: captura, done/controle e correção signed adicionam ciclos. Produto unsigned em 64 bits; MUL parte baixa, MULHU alta; MULH/MULHSU corrigem alta. Identidade: high_signed = high_unsigned − (sA ? B : 0) − (sB ? A : 0) mod 2^32; MULHSU apenas A tem sinal. Reutiliza ALU para subtrações finas; dedicado mostrou baixo ganho. Não há throughput de 1 MUL/ciclo.

**Divisor opcional:** radix-2 restoring; magnitude, 32 iterações com estados cálculo/gravação, restauração de sinal, quotient/remainder; aproximadamente 71 clocks após captura no caminho comum histórico. B=0: quotient FFFFFFFF, remainder dividendo; overflow INT_MIN/−1: quotient INT_MIN, remainder 0. Testado ENABLE_DIV=1; no candidato ENABLE_DIV=0, DIV/REM ilegais e lógica constante eliminável. Verificar efetivamente na netlist.

**Xicrc:** CRC16 combinatório calculado sobre 8,16 ou 32 bits, saída 16 bits zero-estendida (não são três larguras de CRC). POLY 0x1021; MSB first, high byte first dentro da largura; seed rs2[15:0], dados rs1 quando SWAP_OPERANDS=1, sem XOR final implícito. Defaults da fonte diferem; firmware e Block Guide devem confirmar a convenção final. 

### 6.3 Interfaces e memória

| Sinal | Direção | Semântica |
|---|---|---|
| clk, rst | in | clock/reset |
| imem_req_valid, imem_req_addr[29:0] | out | pedido de fetch por palavra |
| imem_req_ready | in | aceitação |
| imem_resp_valid, imem_resp_data[31:0], imem_resp_error | in | resposta fetch |
| imem_resp_ready | out | aceita resposta |
| dmem_req_valid, dmem_req_addr[29:0] | out | pedido de dados |
| dmem_req_write, dmem_req_wdata[31:0], dmem_req_mask[3:0] | out | read/write, payload, máscara |
| dmem_req_ready | in | aceitação |
| dmem_resp_valid, dmem_resp_data[31:0], dmem_resp_error | in | ACK/resposta |
| dmem_resp_ready | out | aceita resposta |
| trap | out | falha terminal |

| Região | Base byte | Base palavra | Modelo atual |
|---|---|---|---|
| ROM instruções e constantes | 0x00400000 | 0x00100000 | 512×32 bits = 2 KiB, parametrizável |
| SRAM | 0x10010000 | 0x04004000 | 2.048×32 bits = 8 KiB, parametrizável |
| Demais endereços | — | — | erro |

Little-endian; byte qualquer offset, halfword em múltiplo de 2, word em múltiplo de 4. Loads signed/unsigned, stores com mask. ROM não gravável, leitura síncrona, arbitragem com load de dados; RAM síncrona. Guia define regiões/capacidades máximas; modelo reduzido não é macro completa de memória de fabricação. **O layout produzido é do core isolado, sem macros ROM/RAM, pads, PLL ou SoC completo.** A integração lógica foi testada separadamente.

## 8. Inventário de módulos e plano de diagramas/testbenches

Todos os arquivos abaixo estão na fonte congelada (23 arquivos). Alguns são legado ou auxiliares e não necessariamente instanciados na topologia atual. Para o relatório, separar módulos instanciados de alternativas históricas.

| Arquivo | Função | Testbench/diagrama a preservar ou construir |
|---|---|---|
| adder_subtractor.v | somador/subtrator parametrizado | carry, overflow modular, SUB; SAT |
| alu.v | seleção de operações | ALUOP × operandos extremos |
| barrel_shifter.v | shift one-hot 3+2 | todos offsets e signed; SAT |
| magnitude_comparator.v | comparação signed/unsigned, igual | extremos e igualdade; SAT |
| alu_src_mux.sv | escolha rs2/imm | duas seleções |
| branch_control.sv | seis branches | taken/not taken |
| champion_memory.sv | ROM, RAM e mapa/arbitragem | fetch/load simultâneo, máscaras, erro/ACK |
| championchip_system.sv | integração core+memória | firmware e integração |
| control_unit.sv | sinais de decode | tabela opcode/funct fields, inválidos |
| imm_gen.sv | formatos I/S/B/U/J | extensão e offsets negativos |
| load_unit.sv | extração/extension/alinhamento | LB/LBU/LH/LHU/LW e offsets |
| muldiv.sv | árvore CSA, FSM iterativa, DIV opcional | quatro MULs, ready/done, div corner cases |
| next_pc_logic.sv | seleção PC+4/target/JALR | alvo e bit0 |
| pc_plus_4.sv | PC sequencial | rollover |
| pc_plus_imm.sv | PC relativo | branch/JAL/AUIPC deslocamentos |
| program_counter.sv | PC legado | reset/enable se instanciado |
| register_file.sv | RF one-hot read, síncrona write | x0, 2 leituras, read/write |
| rv32im_core.sv | pipeline, hazards, trap, barramentos | diferencial, directed, firmware |
| rv32im_m_extension.sv | wrapper M, correções signed | MULH/HSU, MULHU/MUL, busy/done |
| rv32im_multicycle_control.sv | controlador multiciclo legado | documentar como baseline, não confundir pipeline atual |
| store_unit.sv | máscara de byte e posicionamento | SB/SH/SW por offset |
| writeback_mux.sv | seleção de resultado | ALU/data/PC/imm |
| xicrc.sv | CRC16 com 3 tamanhos | golden software e SAT com parâmetros finais |

Testes unitários existentes e testes formais são reaproveitáveis. Para cada módulo considerado no guia, guardar TB com PASS inequívoco, estímulos nominal/limite, waveform anotado e diagrama feito no ChipInventor. Não substituir evidência pedida por um diagrama Mermaid: ele é roteiro.
