# ChampionCHIP eXperience — dossiê de engenharia do núcleo RISC-V

**CC-BR 1 · Fase 2 · 17/12/2026**  
**Projeto de base:** Lucas Nogueira-Maluly, Engenharia da Computação, Poli-USP  
**Estado:** documento interno para revisão pela equipe, não ainda o PDF de submissão.

Núcleo RV32I + Zmmul + Xicrc, pipeline escalar in-order de cinco estágios, CLA-16, multiplicação iterativa carry-save, tecnologia Sky130.

## 0. Escopo, evidência e versões

Este registro preserva a história recuperável do desenvolvimento, decisões arquiteturais, resultados positivos e negativos, especificações, reprodutibilidade e pendências. É deliberadamente mais extenso que o relatório da competição, limitado a 20 páginas. Convenções: **[RTL]** verificado no snapshot de código; **[Relatório]** extraído de log/JSON/CSV disponível; **[Histórico]** execução registrada em conversa anterior, sem necessariamente todos os artefatos originais; **[Estimativa]** cálculo que não equivale a medição física; **[Pendente]** evidência ainda incompleta.

O pacote cla16_complete_audit.tar.gz contém fonte congelada, scripts e relatórios. Os 23 arquivos source_rtl do pacote de migração conferem byte a byte com a fonte da auditoria. Git-base registrado: b21040846b542555501a7941a13a327d52b9812e, **com alterações locais**, logo o commit por si só não reproduz o pipeline. O repositório público [lucasnogueiramaluly/rv32i-single-cycle](https://github.com/lucasnogueiramaluly/rv32i-single-cycle) documenta o monociclo anterior. O rv32i_validation.zip recebido contém quatro arquivos de verificação, não todo o Git. Não foi possível recuperar cada revisão intermediária como commit independente, mas os logs permitem reconstruir as decisões principais.

O top.v baixado do ChipInventor tem SHA-256 636ac8b3a6d0f446e7fd8376dcbd564a3daf96461329cd27c3b94a9eb1016fd4; o design/rtl/top.v do pacote de migração tem hash e42c6155bffe589450c8f222152e830591e91c6ee863c7a69fb129e83d698183. A diferença pode decorrer da elaboração, nomes ou toolchain, mas não prova identidade funcional. Validar o arquivo exato usado no build final. Manter fonte, versão de ferramenta, parâmetros e hashes como referência de release.

## 1. Resumo executivo

| Métrica | Resultado recuperado | Interpretação |
|---|---:|---|
| ISA esperada na competição | 47: 40 RV32I + 4 Zmmul + 3 Xicrc | ECALL/EBREAK por trap simplificado; confirmar semântica exigida |
| Firmware multiciclo | 835 ciclos / 249 instruções | CPI 3,353 |
| Firmware pipeline final | 379 ciclos / 249 instruções | CPI 1,522 |
| Ganho no mesmo clock | 2,203× | −54,61% ciclos |
| Área lógica Sky130 pré-layout | 102.590,8928 µm² | 0,102591 mm², sem memórias físicas |
| Atraso pré-layout | 5,31712 ns | 188,0717 MHz estimados |
| Ganho pré-layout combinado | ~2,68× | Versus multiciclo, estimativa de tempo de programa |
| Diferencial inicial | 1.210/1.210; 4.146.905 instruções | Dois perfis de configuração |
| Dirigidos adicionais | 2.412/2.412; 24.516 instruções | Dois perfis |
| Comparação externa QEMU | 100/100; 414.688 instruções | 50 programas por perfil |
| riscv-tests | 88/88 | 42 sem divisão, 46 com divisão |
| Reset | 104/104 | 52 por perfil |
| Local 125 MHz / 30% | Flow completed, GDS | TT nominal met; SS/elétricas pendentes |
| Nuvem 80 MHz / 35% | Flow completed; die 0,387067 mm² | TT met; SS/elétricas/antena pendentes |
| Local 65 MHz / 35% | Flow completed; die 0,409328 mm² | SS não fechado, DRC/LVS/XOR limpos |
| Nuvem 55 MHz / 35% | Experimento em andamento | Sem resultado recebido |

**Conclusão:** há núcleo funcional, implementação física concluída em várias configurações e fluxo concluído no ChipInventor. Flow completed, timing TT, fechamento multicorner, regras elétricas/antena, e sistema pronto para fabricação são estados diferentes. Ainda não há fechamento de signoff completo demonstrado.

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

## 3. Ponto de partida: RV32I monociclo

Projeto original documentado no Git:
- rtl/core/ e rtl/core/alu/: datapath, controle e aritmética próprios.
- rv32i_system/: sistema e memórias de teste.
- tb/: verificação; scripts/: síntese/área/reprodução; docs/: análises.
- Makefile histórico: make sim, trace, synth, area, gates.

[Histórico] README original: 55/55 casos, assinatura 0xCAFEBABE, 1.649 LUT6 + 1.024 FF em mapeamento genérico, 8.699 portas + 1.024 FF em contagem estrutural, área Nangate45 14,895 kGE. Decomposição aproximada (kGE): RF 12,217; ALU 1,343; WB 0,338; PC+imm 0,237; PC 0,235; load 0,198. ALU: shifter 0,526; adder 0,303; comparador 0,185. CLA-4, FENCE nop, trap/desalinhamento simplificados. Não usar essas métricas como se fossem do pipeline Sky130.

O objetivo foi preservar o trabalho próprio e evoluir para memória síncrona, ISA de competição e um processador com menor CPI/maior frequência.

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

## 7. ISA e codificações

Cobertura estrutural pretendida segundo o Guia. Não confundir com certificação ISA. ECALL/EBREAK são aceitos no sentido de levar a trap terminal; nesta fonte o opcode SYSTEM cai no caminho ilegal/trap, sem diferenciação arquitetural de causa. FENCE modelado como nop com aposentadoria in-order. Confirmar conformidade com a semântica exigida.

| Categoria | Esperadas | Datapath/controle previsto |
|---|---:|---|
| ALU registrador | 10 | 10 |
| ALU imediato | 9 | 9 |
| Load | 5 | 5 |
| Store | 3 | 3 |
| Branch | 6 | 6 |
| Jump | 2 | 2 |
| Upper Immediate | 2 | 2 |
| Sistema/sincronização | 3 | 3 (2 por trap simplificado) |
| Zmmul | 4 | 4 |
| Xicrc | 3 | 3 |
| Total | 47 | 47 previstas, com ressalva de sistema |

| Instrução | Opcode | funct3 | funct7 / observação |
|---|---|---|---|
| ADD | 0110011 | 000 | 0000000 |
| SUB | 0110011 | 000 | 0100000 |
| SLL | 0110011 | 001 | 0000000 |
| SLT | 0110011 | 010 | 0000000 |
| SLTU | 0110011 | 011 | 0000000 |
| XOR | 0110011 | 100 | 0000000 |
| SRL | 0110011 | 101 | 0000000 |
| SRA | 0110011 | 101 | 0100000 |
| OR | 0110011 | 110 | 0000000 |
| AND | 0110011 | 111 | 0000000 |
| ADDI | 0010011 | 000 | — |
| SLTI | 0010011 | 010 | — |
| SLTIU | 0010011 | 011 | — |
| XORI | 0010011 | 100 | — |
| ORI | 0010011 | 110 | — |
| ANDI | 0010011 | 111 | — |
| SLLI | 0010011 | 001 | 0000000 |
| SRLI | 0010011 | 101 | 0000000 |
| SRAI | 0010011 | 101 | 0100000 |
| LB | 0000011 | 000 | — |
| LH | 0000011 | 001 | — |
| LW | 0000011 | 010 | — |
| LBU | 0000011 | 100 | — |
| LHU | 0000011 | 101 | — |
| SB | 0100011 | 000 | — |
| SH | 0100011 | 001 | — |
| SW | 0100011 | 010 | — |
| BEQ | 1100011 | 000 | — |
| BNE | 1100011 | 001 | — |
| BLT | 1100011 | 100 | — |
| BGE | 1100011 | 101 | — |
| BLTU | 1100011 | 110 | — |
| BGEU | 1100011 | 111 | — |
| JAL | 1101111 | — | — |
| JALR | 1100111 | 000 | — |
| LUI | 0110111 | — | — |
| AUIPC | 0010111 | — | — |
| FENCE | 0001111 | 000 | — |
| ECALL | 1110011 | 000 | inst=0x00000073, trap simplificado |
| EBREAK | 1110011 | 000 | inst=0x00100073, trap simplificado |
| MUL | 0110011 | 000 | 0000001 |
| MULH | 0110011 | 001 | 0000001 |
| MULHSU | 0110011 | 010 | 0000001 |
| MULHU | 0110011 | 011 | 0000001 |
| CRCB | 0110011 | 000 | 1000000 |
| CRCH | 0110011 | 001 | 1000000 |
| CRCW | 0110011 | 010 | 1000000 |

No perfil experimental ENABLE_DIV=1, opcode 0110011, funct7 0000001, DIV=100, DIVU=101, REM=110, REMU=111; 51 operações se contadas com as 47 previstas. Não são requisito nem funcionalidade publicada do perfil final. Sem FENCE.I, CSR, atomics, compressed, FPU, virtualização, interrupções/mode machine completo. Não confundir Xicrc local com extensão oficial padronizada da ISA internacional.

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

## 9. Verificação funcional — resultados e interpretação

### 9.1 Métodos e totais

| Campanha | Pass/total | Instruções aposentadas comparadas | Fonte |
|---|---:|---:|---|
| Diferencial Python × RTL profundo | 1.210/1.210 | 4.146.905 | log build/deep_verify/summary.json reproduzido na conversa |
| Directed Zmmul | 1.206/1.206 | 12.252 | directed/summary.json |
| Directed RV32IM | 1.206/1.206 | 12.264 | directed/summary.json |
| QEMU Zmmul | 50/50 | 200.134 | extended/qemu_results.json |
| QEMU RV32IM | 50/50 | 214.554 | idem |
| riscv-tests Zmmul | 42/42 | não disponível no agregado | extended/arch_results.json |
| riscv-tests RV32IM | 46/46 | não disponível | idem |
| Reset | 104/104 | não aplicável | extended/reset_results.json |

[Relatório] Somando explicitamente as campanhas diferencial, directed e QEMU: **4.586.109 comparações de instruções** (4.146.905 + 24.516 + 414.688), não número de instruções únicas. Dois perfis, testes repetidos sob latência/seed variáveis. Não somar com contagem de assinaturas/checks, nem anunciar 4,59 milhões só para Zmmul. Directed/extended têm resultados detalhados, incluindo seeds, status e erros. Programas QEMU de 3.000 operações geradas dão contagens de retire adicionais por setup/controle. O modelo independente QEMU valida instruções padrão, não a semântica da extensão Xicrc. riscv-tests é suite externa, não certificado formal de conformidade.

### 9.2 Cobertura da campanha profunda

[Histórico] 67 chaves de contagem (instruções e eventos) extraídas do log em ChampionCHIP_cobertura_diferencial.csv. Destaques: ADD 287.310, ADDI 279.500, SW 224.470, MUL 98.505, MULH 98.085, MULHSU 98.475, MULHU 98.200, CRCB/CRCH/CRCW (chaves crc8/16/32) 87.120/86.770/85.870 = 259.760; divisão por zero 49.540; overflow signed 1.010; rom_load 54.790. Branches: seis tipos com tomadas e não tomadas. Essas contagens incluem categorias de eventos sobrepostas; não somar para reproduzir o total de retire. Cobertura de eventos não substitui coverage de linha/toggle/FSM. 

Testaram-se: load/store de diferentes tamanhos e offsets, sign extension, endian, ROM load e tentativa de escrita, endereço não mapeado, desalinhamento de dados e jump/branch, opcode/CRC ilegais, WAR/WAW por ordem de aposentadoria, RAW/forwarding/stall, branches, bus error, reset durante transações e operação M, x0, respostas com latência variável, corner cases de multiplicação e (só perfil alternativo) divisão.

### 9.3 Lint e formal

[Relatório] Verilator direto no RTL: exit 0, 59 warnings classificados: EOFNEWLINE 2, DECLFILENAME 4, PINCONNECTEMPTY 3, TIMESCALEMOD 3, GENUNNAMED 2, WIDTHEXPAND 19, UNUSEDSIGNAL 26. No Verilog elaborado submetido ao OpenLane, 472 warnings e 0 erros. Essas contagens são de representações e toolchains diferentes; não inferir 472 bugs. Priorizar largura/truncamento, latch, loops e sinais funcionais; revisar mensagens reais e documentar justificativas. O comando local com -Wno-fatal permite avaliar warnings, não demonstra ausência de problemas.

[Histórico] A campanha formal Yosys executou provas combinatórias SAT do adder CLA16, shifter, comparator e CRC com SWAP_OPERANDS=1. Os quatro PASS foram registrados. O script cla16_formal_campaign.py formula a saída de referência para todos os inputs. Também tenta equiv_make/equiv_simple/equiv_induct entre RTL parametrizado e elaborado (sequential equivalence). A validação RTL vs elaborado foi relatada com 8.809/8.809 verificações; recuperar o log exato de equivalência e distinguir prova concluída de equivalência por simulação. Não apresentar prova formal do processador inteiro, nem da netlist mapeada pós-layout. O script usa o último elaborado encontrado: substituir seleção automática por caminho/hash fixo na release.

[Relatório] STA de auditoria pré-layout, período 6 ns: worst setup slack +0,68288 ns, hold +0,05572 ns, sem erros/avisos no resumo. Esta é uma checagem ideal pré-layout, não signoff.

### 9.4 Firmware oficial e integração

Repositório: [CCX_Brasil_Edition_Firmware_Stage_2](https://github.com/championchip-experience-community/CCX_Brasil_Edition_Firmware_Stage_2). O programa tem 259 palavras, entre 0x00400000 e 0x00400408, incluindo dados. O assembly define sucesso escrevendo zero em x4 no PC 0x004003e8, depois loop 0x004003ec; falha escreve FFFFFFFF no PC 0x004003f0 e entra no loop 0x004003f4. Usar PC/instrução de aposentadoria **em conjunto com** o valor x4: não é válido observar x4=0 antes do programa chegar à região final. Não confundir firmware de validação com mock firmware de síntese (ADDI x5,10; ADDI x6,5; ADD x7,x5,x6; esperado 15). Registrar commit/sha do firmware que efetivamente usar.

CPI histórico da execução oficial: 379 ciclos e 249 retires, 1,522. Multiciclo 835/249. Para fechar a evidência da competição, repetir em combinação final de RTL, mapa e firmware oficial, guardar log e waveform com reset, PC, instrução, retire, WB e x4. O TB oficial independente proposto na conversa ainda não tem saída confirmada nesta última etapa; não afirmar que a instância atual no ChipInventor já executou o firmware integral.

Migração local: smoke do pacote passou ADDI, ADD, forwarding, LUI, SW, trap (132 ns com clock de teste). Integração local com ROM/RAM e máscara passou (RAM[0] 0000a50c, RAM[1] 000000a5, RAM[2] 00000023), finish 264 ns, demonstrando também load e MUL. Isso é teste de integração específico, não substitui o programa oficial. O tempo em ns do TB depende do clock arbitrário da simulação; o que mede arquitetura são ciclos e retire.

## 10. Síntese lógica e auditoria temporal pré-layout

[Relatório] Arquivos congelados: synthesis/synth.ys, timing.tcl, abc.constr, mapped.v, results.json. Yosys lê SV com macro CLA16, configura ENABLE_DIV=0, CRC_SWAP_OPERANDS=1, FORWARD=1, sintetiza flatten sem ABC inicial, dffunmap/opt/dfflibmap, ABC na Liberty Sky130, clean/check/stat, escreve netlist mapeada. OpenSTA usa clock ideal 30 ns, input/output delay 0, transição de entrada 0,05 ns e saída 5 fF. Resultado: área 102.590,8928 µm², atraso 5,31712 ns, 188,071738 MHz estimados. Em período de 6 ns o setup slack observado é +0,68288 ns.

Estimativa de execução: multiciclo 835×6,457 ns = 5,3916 µs; pipeline 379×5,31712 ns = 2,0152 µs; speedup ~2,675×. Área lógica +23,36%; desempenho estimado por área ~2,17×. Mesmo clock: 835/379 = 2,20317× e CPI 379/249 = 1,52209. Não extrapolar para um workload genérico, nem tratar essas frequências como pós-layout.

### 10.1 Varredura de timing de robustez

Script cla16_timing_sweep.py testa quatro bibliotecas (TT, SS, FF, original) × 7 frequências (80,100,125,150,175,188,200 MHz) × 3 perfis, mais baseline original a 30 ns: **85 casos** recuperados em ChampionCHIP_STA_pre_layout.csv.

| Perfil | Atraso input máximo ns | Atraso output máximo ns | Incerteza setup ns | Cap saída fF | Transição entrada ns |
|---|---:|---:|---:|---:|---:|
| baseline | 0 | 0 | 0 | 5 | 0,05 |
| moderate | 1 | 1 | 0,25 | 20 | 0,10 |
| stress | 2,5 | 1 | 0,5 | 50 | 0,20 |

Libs TT 025C 1v80, SS n40C 1v40 (arquivo selecionado no OpenSTA), FF n40C 1v95, original sky130_preview. SS audit é outra condição que corners do OpenLane; não comparar numericamente como mesma temperatura/tensão. Perfis são hipóteses de estresse pré-layout (sem RC extraído), não temporização real de SRAM. Exemplo: original/TT a 150 MHz baseline setup +1,34955 ns; TT 175 stress −0,34855 ns; SS 125 baseline −15,316 ns. Conclusão: a frequência típica ideal não é promessa de full-corner. Dados completos no CSV.

## 11. Da síntese para implementação física

### 11.1 Primeiro fluxo OpenROAD manual

[Relatório] Campanha 030957, 10 pontos: 50/40, 80/40, 100/30, 100/40, 100/50, 125/30, 125/40, 125/50, 150/40, 175/40 (MHz/percentual). Todos atingiram global route e falharam na etapa DRT com erro DRT-0305: net one_ de tipo POWER não roteável por TritonRoute, deveria estar em special nets. Portanto **nenhum GDS final válido nesse fluxo**, e hold após CTS/global route negativo (ex.: 100/40 global route setup +0,70 ns, hold −1,15 ns; 125/30 setup −2,39, hold −1,11). Não era necessariamente defeito RTL; problema do fluxo de alimentação/constantes. Migramos para OpenLane completo, que automatiza PDK/PDN e checagens.

### 11.2 OpenLane local

Imagem efabless/openlane:456838bffcd80291282e4485d276ada28680447e, Sky130/HD (ver OPENLANE_COMMIT/PDK_SOURCES da referência para reprodução). Núcleo elaborado em Verilog com hierarquia checada e proc. Clock alvo = 1000/f_MHz em ns. FP_CORE_UTIL não é a densidade final; PL_TARGET_DENSITY restringe placement. Die inclui espaço e estruturas físicas; área lógica pré-layout não é área de die.

Etapas: lint → síntese → STA → floorplan/IO/tap/PDN → global/detailed placement e resizer → CTS → ajustes timing → global routing e antenna repair → fill/detailed routing → extração SPEF min/max/nom e STA multicorner → exportação Magic/KLayout, XOR → powered netlist → LVS, DRC, antenna rule checker → resultados e métricas. Nesta campanha houve configuração local com clock ideal ainda presente em reports de signoff: auditar por que e confirmar SDC/clock propagado antes de fechar projeto.

Tabela completa a seguir é gerada com base nos metrics.csv e arquivos multi_corner_sta.checks/summary.rpt. Utilização alvo e frequência são inputs; slack por corner e extração RC são outputs. Desconhecido não é zero. O arquivo complementar ChampionCHIP_campanhas_fisicas.csv conserva outros campos brutos (synth cells, diodes, wire length etc.) e inclui códigos -1 do OpenLane quando métrica indisponível.

| Campanha | MHz / util% | Estado | Die mm² | TT setup RC nom ns | SS setup RC nom/max ns | Hold pior RC nom ns | Antena nets |
|---|---|---|---:|---:|---:|---:|---:|
| local_033950 | 100/20 | flow completed | 0.707412 | 2.46 | -4.54 / -4.97 | 0.12 | 6 |
| local_033950 | 100/25 | flow completed | 0.568533 | 2.35 | -4.43 / -4.83 | 0.11 | 4 |
| local_033950 | 100/30 | flow completed | 0.475740 | 2.53 | -4.29 / -4.68 | 0.11 | 12 |
| local_033950 | 110/25 | flow completed | 0.568533 | 1.63 | -5.20 / -5.62 | 0.11 | 11 |
| local_033950 | 110/30 | flow completed | 0.475740 | 1.25 | -5.70 / -6.22 | 0.11 | 14 |
| local_033950 | 125/30 | flow completed | 0.475740 | 0.28 | -6.67 / -7.11 | 0.10 | 13 |
| local_033950 | 150/25 | flow failed | 0.568555 | -0.87 | -7.69 / -8.08 | 0.11 | 14 |
| local_033950 | 80/20 | flow completed | 0.707412 | 4.91 | -1.88 / -2.36 | 0.12 | 15 |
| local_130333 | 125/35 | flow failed | 0.409328 | -2.03 | -10.55 / -11.45 | 0.12 | 22 |
| local_130333 | 140/30 | flow failed | 0.475747 | -0.72 | -7.79 / -8.32 | 0.13 | 16 |
| local_143735 | 125/30 | flow completed | 0.475740 | 0.16 | -6.88 / -7.33 | 0.10 | 14 |
| local_153021 | 65/35 | flow completed | 0.409328 | 6.44 | -1.01 / -1.47 | 0.04 | 36 |
| cloud_184658 | 80/35 | flow completed | 0.387067 | 3.88 | -3.90 / -4.35 | 0.10 | 70 |

Outras execuções registradas em status.csv, mas sem GDS final confirmado: 125/25 na campanha 033950 e 133/32 na 130333 (exit code 0 sem artefato; não tratar como sucesso de layout). 150/25 e 125/35, 140/30 têm GDS mas flow failed.

### 11.3 Referência 125 MHz / 30%, reparo e pontos incompletos

Configuração inicial local: DESIGN_NAME=rv32im_core, VERILOG_FILES=dir::elaborated.v, CLOCK_PORT=clk, CLOCK_PERIOD=8, FP_CORE_UTIL=30, PL_TARGET_DENSITY=0.45, PL_TIME_DRIVEN=1, PL_ROUTABILITY_DRIVEN=1, RUN_HEURISTIC_DIODE_INSERTION=1, RUN_CTS=1, ROUTING_CORES=8, SYNTH_STRATEGY="DELAY 0".

| Indicador | 033950 / 125 MHz | 143735 / 125 MHz |
|---|---:|---:|
| Die mm² | 0,475740 | 0,475740 |
| Setup TT RC nominal ns | +0,28 | +0,16 |
| Setup TT RC max ns | +0,02 | −0,08 |
| Setup SS nom/max ns | −6,67 / −7,11 | −6,88 / −7,33 |
| Hold TT nominal ns | +0,29 | +0,29 |
| Slew TT nominal | 107 | 47 |
| Fanout TT nominal | 1.057 | 1.053 |
| Nets antena | 13 | 14 |
| DRC Magic / LVS / XOR | 0 / 0 / 0 | 0 / 0 / 0 |
| Flow | complete | complete |

O reparo alterou GLB_RESIZER_MAX_SLEW_MARGIN=25 e GLB_RESIZER_MAX_CAP_MARGIN=20. Reduziu violações de slew em ~56%, porém piorou discretamente setup e não resolveu fanout/antena. A saída terminal da 143735 informou nenhum setup/hold no TT de referência, mas esse resumo não abrange a pior extração/corner. Portanto **125 MHz / 30% é referência de desempenho TT, não configuração full signoff**. 13.046 células de síntese, 15.183 NonPhysCells, 13.451 diodos, wire length 877.292 µm, vias 152.557, runtime 20:08. Potência típica vectorless do report ~106 mW — não medida em chip nem comparável sem normalizar frequência/atividade.

Aumentar frequência e uso simultaneamente não foi automaticamente melhor: 125/35 falhou TT −2,03 ns, 140/30 −0,72 ns, 150/25 −0,87 ns. 125/25 e 133/32 sem GDS confirmado. Para a campanha final foi mantido o RTL, exploradas restrições físicas (frequência/uso/densidade e margins). 

### 11.4 Campanha local final (153021)

| Ordem planejada | MHz / utilização | Estado |
|---|---|---|
| 1 | 65 / 35% | concluído: GDS e relatórios |
| 2 | 75 / 35% | interrompido no roteamento detalhado; checkpoint salvo |
| 3 | 60 / 40% | resultado não recebido |
| 4 | 80 / 35% | resultado não recebido desta campanha local |
| 5 | 100 / 35% | resultado não recebido |
| 6 | 125 / 30% | repetir visando elétricas, resultado não recebido |

No 65 MHz: clock 15,384615 ns, density 0,5, delay 0, ROUTING_CORES=8. Margins: GLB slew/cap 40/30, PL slew/cap 35/25, resizer design e timing habilitados em PL/GLB, MAX_FANOUT_CONSTRAINT 10; GRT_REPAIR_ANTENNAS 1, GRT_ANT_ITERS 20, GRT_ANT_MARGIN 20, GRT_MAX_DIODE_INS_ITERS 5, HEURISTIC_ANTENNA_THRESHOLD 160, DIODE_ON_PORTS "in". Nem toda variável necessariamente tem efeito na versão: auditar config.tcl e logs.

65/35: die 0,409328 mm², core 0,388241 mm², OpenDP util 35,83% (Final_Util indisponível), synth 13.046, NonPhysCells 15.044, diodos 8.702, comprimento de fio 838.713 µm, vias 143.569, runtime 17:29, routing 12:02. Zero violações DRC Magic/roteamento, LVS limpo, XOR zero; 36 pins/nets antena. Potência típica vectorless ~53,3 mW. TT slew RC min/nom/max 13/30/35, fanout 706; SS slew 197/334/558, max cap 1 em RC max. SS setup ainda negativo; portanto reduzir clock a 65 não resolveu tudo. 

Após desligamento, a execução 75/35 estava no DRT (5ª iteração, último log com 473 violações ainda sendo reduzidas). Checkpoint CURRENT_ODB em tmp/routing/26-fill.odb, DEF 26-fill.def, guia 23-global.guide, netlist 26-fill.nl.v; 65/35 concluído preservado. O flow.tcl instalado informa "-from and -to are no longer supported"; não presumir que é possível retomar diretamente. Fazer backup, reusar checkpoint apenas com fluxo interativo documentado e versão confirmada; caso contrário, reiniciar só o ponto interrompido em run novo. O log do boot anterior mostra chamadas de shutdown e sincronização/T SIGTERM, não prova que foi superaquecimento. O notebook estava em carga, 80,2 °C no snapshot, 14 GiB RAM, 9,2 GiB disponíveis, swap 0; Docker rodando. Manter uma campanha local sequencial, alimentação e ventilação adequadas, sem desativar proteções térmicas. Não há necessidade de perder resultados concluídos.

## 12. ChipInventor — migração, falhas e sucesso

Ambiente cloud OpenLane v1.1.1, commit 3876562d27af3f6825a823941b1cab36f7eb6dc3; PDK sky130A versão bdc9412b3e468c102d01b7cf6337be06ec6e9c9a, standard cells sky130_fd_sc_hd. O projeto aparece como ChampionCHIP_RV32_Pipeline, local de run no servidor OpenLane/designs/spm. Os runs do servidor têm timestamp UTC nos logs, não confundir com horário local de São Paulo (UTC−3).

### 12.1 Problemas encontrados e resolução

1. Projeto criado com top.v e hdl.v vazios, config de exemplo com clock nulo, die minúsculo (34,5×57,12), densidade 0,75, sem CTS — não adequada ao processador. Não reutilizar variáveis de teste da configuração padrão.
2. Upload de .v/.sv ou elaborado de 382 KiB mostrava Complete!, arquivo não aparecia na árvore. Rescan e reupload não resolveram. Save de config completo dava "File could not be saved" / "Path Does Not Exist"; novo config às vezes reabria vazio, download "File is empty". Não foi identificada a causa definitiva (sessão/validação da plataforma/armazenamento).
3. Solução que funcionou: aproveitar editor da pasta design/rtl/top.v, colar o elaborado via clipboard e salvar, não editar o hdl.v vazio (regenerado por BLOCKS). Substituir config por formato mínimo, referência dir::src/top.v ou dir::src/*.v conforme mapeamento do servidor. Evitar Save All após alterar árvore para Builds; verificar arquivo ao reabrir. Não apagar projeto que já contém resultado.
4. Construção do pacote local ChampionCHIP_CLA16_migracao.tar.gz: extração em Downloads/ChampionCHIP_Import, preparar_chipinventor.sh conferiu hashes das 23 fontes, elaborou com Yosys, smoke PASS e produziu design_chipinventor.tar.gz + design/rtl/top.v. O erro inicial de tar "Cannot open" era arquivo ainda ausente do Downloads, corrigido no segundo comando. Fonte do pacote e design nativo preservados.
5. Primeiros runs cloud 180420, 181330, 181711: linter 3 erros no servidor, relatório Python IndexError ao tentar achar power report inexistente após falha. O IndexError era efeito secundário, não diagnóstico primário. Local Verilator 5.020 -Wno-fatal --top-module top saiu 0, indicando diferença de fonte/config/flags. Ajuste de top e glob resolvido no run 181833 (0 erros, 472 warnings).
6. O fluxo 181833 (125/30) chegou ao roteamento e etapas avançadas; histórico indica setup TT falhando. Não há relatório completo preservado desse run: builds inteiros baixados com apenas 163–166 bytes eram tar de diretórios vazios, não provas. 
7. Novo run 184658 (80/35) completou fluxo, inclusive Magic/KLayout/LVS/DRC e métricas; relatórios de 6,5 MB recuperados em reports-2026.12.17.tar.gz. Não confundir reports com results/final. A imagem GDS e o GL de submissão ainda precisam ser baixados/confirmados.
8. Limites de licença observados: módulos ativos de curso, pacote de síntese 1h e disco 2 GB. Não foi provado que voucher causou a falha de upload; a síntese funciona. Não compartilhar códigos de voucher em documentação. Não fazer uma enxurrada de novas sínteses cloud sem verificar cota disponível e preservar o build bem-sucedido.
9. A interface apresenta OpenLane Standard e 3D. Foi usado Standard. Não há evidência de modo customizado na seleção observada.
10. Experimento cloud 55/35 colocado a rodar após analisar full-corner; sem resultado final recebido para este dossiê.

### 12.2 Configuração de entrada e resultados da nuvem

Config mínimo que destravou a gravação:
```json
{
  "DESIGN_NAME": "top",
  "VERILOG_FILES": "dir::src/top.v",
  "CLOCK_PORT": "clk",
  "CLOCK_PERIOD": 8.0,
  "FP_CORE_UTIL": 30,
  "PL_TARGET_DENSITY": 0.45
}
```
Para 80/35, CLOCK_PERIOD=12.5, FP_CORE_UTIL=35, PL_TARGET_DENSITY=0.50; glob dir::src/*.v foi usado no fluxo funcional. Para 55/35, período 18,181818 ns. Preservar **config.json real do build vencedor**, não substituir por exemplo reescrito. O metrics.csv da nuvem confirma SYNTH_STRATEGY AREA 0 (diferente do DELAY 0 local), GRT_REPAIR_ANTENNAS=1, RUN_HEURISTIC_DIODE_INSERTION=0 (local 1), MAX_FANOUT_CONSTRAINT=10. A versão, PDK, estratégia e constraints diferem: não atribuir vantagem de área exclusivamente à nuvem ou à utilização.

### 12.3 Comparação física detalhada de candidatos

| Métrica | Local 125/30 reparado | Local 65/35 | Cloud 80/35 |
|---|---:|---:|---:|
| Período alvo ns | 8 | 15,384615 | 12,5 |
| Die mm² | 0,475740 | 0,409328 | 0,387067 |
| Core mm² | 0,452135 | 0,388241 | 0,365541 |
| Utilização OpenDP / final | 30,76% / N/D | 35,83% / N/D | N/D / 40,4029% |
| Células síntese | 13.046 | 13.046 | 12.550 |
| NonPhysCells | 15.183 | 15.044 | 14.251 |
| Diodos | 13.451 | 8.702 | 366 |
| Wire length µm | 877.292 | 838.713 | 685.468 |
| Vias | 152.557 | 143.569 | 111.343 |
| Runtime total | 20:08 | 17:29 | 23:44 |
| Runtime roteado | 13:59 | 12:02 | 17:19 |
| DRC roteamento / Magic | 0/0 | 0/0 | 0/0 |
| KLayout DRC report | N/D (-1) | N/D (-1) | 0 |
| LVS / XOR | 0/0 | 0/0 | 0/0 |
| Antena nets/pins | 14/14 | 36/36 | 70/88 |
| Fanout TT nominal | 1.053 | 706 | 196 |
| Slew TT nominal | 47 | 30 | 0 |
| Potência TT vectorless aproximada | 106 mW | 53,3 mW | 32,7 mW |

Cloud 80/35 reduz die ~18,6% vs referência 125/30 e ~5,4% vs 65/35. Também diminui células, fio/vias e diodos; fanout TT menor. Porém antena pior, SS setup pior que 65/35. Potência estimada em frequências e atividade distintas, não concluir ganho de energia real. CSV de power tem sufixos uW potencialmente inconsistentes; usam-se unidades **Watts** explicitadas no report_power (cloud TT Total=3,27e−2 W). Os números de utilização alvo não são a área lógica/área de die.

Setup multicorner por extração SPEF, ns (negativo = violação):

| Run | Corner | RC min | RC nom | RC max |
|---|---|---:|---:|---:|
| 125/30 reparado | Fastest | +3,03 | +2,95 | +2,84 |
| 125/30 reparado | Typical | +0,39 | +0,16 | −0,08 |
| 125/30 reparado | Slowest | −6,44 | −6,88 | −7,33 |
| 65/35 local | Fastest | +7,38 | +7,29 | +7,17 |
| 65/35 local | Typical | +6,56 | +6,44 | +6,28 |
| 65/35 local | Slowest | −0,51 | −1,01 | −1,47 |
| 80/35 cloud | Fastest | +5,71 | +5,64 | +5,56 |
| 80/35 cloud | Typical | +4,13 | +3,88 | +3,60 |
| 80/35 cloud | Slowest | −3,48 | −3,90 | −4,35 |

Pior hold observado: 125/30 +0,10 ns, 65/35 +0,04 ns, 80/35 +0,09 ns. Cloud 80/35 usa clock propagado no report; local exibe ideal em caminhos analisados. No cloud TT todas as extrações com slew/cap 0; fanout 196; SS slew 47/147/335. TNS SS nominal −1.335,25 ns, max −1.544,88 ns. Resultados de antena constam de manufacturability.rpt mesmo com DRC/LVS limpos.

### 12.4 Interpretação de frequência e escolha da próxima revisão

- DRC=0: geometria de acordo com aquele checker/PDK; LVS=0: correspondência de conectividade; XOR=0: GDS de dois stream-outs coincidem. Não garantem setup/hold, antenna ou qualidade elétrica.
- WNS de setup negativo indica timing não satisfeito. Slew excessivo, cap e fanout afetam margem elétrica e qualidade de sinal; antenna afeta confiabilidade física. Corrigir ou documentar precisamente, nunca marcar como inexistentes.
- Extrapolação **aproximada**, se caminho/atrasos de IO e parasitas ficassem fixos: cloud 80 MHz com SS RC max −4,35 ns sugere período mínimo ~16,85 ns (~59,35 MHz); TT worst RC +3,60 sugere ~8,90 ns (~112,36 MHz). O clock de 55 MHz (18,18 ns) deixa margem teórica, mas mudança de restrições altera implementação/IO delays. **Testar e ler relatórios novos**. 55 não é desistência do design de 125; é candidato robusto. O 65 local −1,47 exige ~16,85 ns por mesma conta.
- Throughput estimado usando CPI histórico (80 MHz): 52,56 MIPS, ~135,8 MIPS/mm² de die. Em 55 MHz: 36,14 MIPS, área ainda a medir. Não tratar como benchmark geral ou MIPS garantido full-corner. Não comparar MHz sem CPI, área e corner.
- A potência e clock/SDC precisam de constraints representativas e respeitar interface de memória. PNR_SDC_FILE e SIGNOFF_SDC_FILE ausentes; BASE_SDC_FILE aplicado. Criar SDC próprio após confirmar atrasos/loads de integração, nunca relaxar requisitos artificialmente para declarar fechamento. VSRC_LOC_FILES ausente: IR drop não confiável para fabricação top-level.
- Fanout: investigar lista de nets/pins, árvore de clock/reset e controle de alto fanout; corrigir targeted buffering e confirmar corners. Não aumentar o limite meramente para sumir com warning. Slew/cap: buffers/sizing/margins; antena: regras/diodos/metal repair e inspeção, sem atribuir tudo ao sintetizador. Alterações de RTL só se necessário e após repetir validação.
- Seleção recomendada provisória: manter referência local 125/30 e preservar cloud 80/35; testar 55/35 e obter pacote final. Se não fecha, escolher o resultado com melhor conformidade real e evidência que atende ao edital, explicando limitações. Não gastar a reta final em busca infinita de MHz.

## 13. Reprodução e arquivos de engenharia

Ambiente do Lucas: <raiz do repositório de desenvolvimento original>; OpenLane em ~/Tools/OpenLane; Icarus, Yosys, ABC, OpenSTA, Verilator 5.020, QEMU/RISC-V, toolchain cross e riscv-tests. Não registrar diretórios absolutos no README público como requisito; usar variáveis de ambiente. 

### 13.1 Congelamento

```bash
cd "$HOME/Projects/Hardware/rv32i-single-cycle/rv32i-single-cycle"
git status --short
git rev-parse HEAD
sha256sum experiments/pipeline_cla16/rtl/*.{v,sv} > /tmp/cla16_snapshot.sha256
```
Não executar reset --hard, checkout destrutivo, clean -fd ou apagar build (há alterações não commitadas e GDS). Validar hashes do snapshot. Manualmente comparar com rtl_current.sha256 da auditoria.

### 13.2 Validação reproduzível

No zip rv32i_validation existem run_all.sh, rv32i_deep_verify.py, rv32i_verify_directed.py, rv32i_verify_extended.py. Instalar no local adequado (proposta em seção 14). O run_all.sh exige raiz do Git e experiments/pipeline_cla16/rtl. Usa JOBS default 12, ARCH default ~/Tools/riscv-tests; ao executar, respeitar memória/temperatura e usar valor conservador se necessário.

```bash
# na raiz; ajuste o caminho ao local real do script
JOBS=4 ARCH="$HOME/Tools/riscv-tests" bash /caminho/rv32i_validation/run_all.sh
```
Executa autoteste do modelo, directed, QEMU, reset, arch e audit. Gera build/final_validation/<timestamp>_<pid>/status.tsv, logs, hashes antes/depois. O resultado da campanha deep de 1.210 testes tem script específico; salvar seus argumentos/seed e summary.json. Revisar códigos de saída e mensagens de PASS, não apenas exit de um tee. Manter VCD de casos escolhidos e logs tabulados; não publicar milhares de VCDs.

### 13.3 Migração cloud reproduzível

```bash
mkdir -p ~/Downloads/ChampionCHIP_Import
tar -xzf ~/Downloads/ChampionCHIP_CLA16_migracao.tar.gz -C ~/Downloads/ChampionCHIP_Import
cd ~/Downloads/ChampionCHIP_Import
bash preparar_chipinventor.sh
```
O script valida source_rtl.sha256, gera build/elaborate.ys com read_verilog -sv -DADDER_BLOCK_WIDTH=16, chparam, hierarchy -check, proc, rename rv32im_core top, write_verilog -noattr, smoke Icarus, copia top.v para design/rtl, hdl e simulate, empacota design_chipinventor.tar.gz. No servidor não confiar em upload silencioso. Editar design/rtl/top.v pelo método que funcionou, usar xclip -selection clipboard < arquivo se necessário, verificar save/reopen, usar JSON mínimo e validar top+linters. Fazer backup antes de clicar BLOCKS; hdl.v é gerado automaticamente. 

```bash
verilator --lint-only -Wno-fatal --top-module top \
  "$HOME/Downloads/ChampionCHIP_Import/design/rtl/top.v" \
  > "$HOME/Downloads/chipinventor_lint.log" 2>&1
echo "Exit code: $?"
```
No projeto final, não depender de hdl.v vazio nem do arquivo temporário da UI. Conferir top efetivamente sintetizado. Preservar a ROM de firmware só no sistema de simulação e mock de síntese se exigido; evitar constant folding retirando funcionalidade por amarrar entradas.

### 13.4 Artefatos físicos a baixar antes da próxima síntese

No último Builds/ChampionCHIP_RV32_Pipeline-20261217-184658-openlanesky130 (e análogo para 55 MHz quando terminar), guardar:
- results/final/gds/*.gds e results/final/verilog/gl/*.v;
- config.json de entrada e config_in.tcl/config.tcl efetivos;
- reports/metrics.csv e manufacturability.rpt;
- reports/signoff/*rcx*/multi_corner_sta.checks.rpt, summary.rpt, power.rpt;
- logs/linter.log (ou logs/synthesis/linter.log), openlane.log, runtime.yaml, warnings.log, LVS/DRC/antenna;
- OPENLANE_COMMIT, PDK_SOURCES, versão ferramenta e hash do RTL.
- imagem do GDS pelo visualizador VIEW/RESULT, evidência do run cloud. Se árvore/download trava, tentar arquivos individuais, confirmar tamanho e conteúdo com tar -tzf ou file/sha256sum; arquivo tar de 160 bytes não é projeto completo.
- Não misturar GDS/GL/config de runs diferentes. O relatório deve nomear exatamente a run de submissão.

## 14. Plano do Git e documentação

O README monociclo deve sobreviver como registro histórico. A evolução atualmente está em experiments/pipeline_cla16, ainda trabalhando com arquivos locais. Proponho manter seu Git original e usar branch de feature/documentação privada até o grupo autorizar publicação. Pode criar release de competição ou mover para repositório privado separado se regras de propriedade/competição assim exigirem. Não foi feito push.

Estrutura proposta:
```text
README.md                         # landing: projeto original + variante competição
docs/
  baseline_single_cycle.md       # README anterior intacto + métricas históricas
  championchip/
    README.md                     # quick start, estado, links
    architecture.md               # IF/ID/EX/MEM/WB, hazards, interfaces
    isa.md                        # tabela de cobertura e encodings
    design_decisions.md           # logs de escolhas (ADR)
    verification.md               # metodologia, testes e cobertura
    implementation.md             # síntese, PPA, STA/SPEF, limitações
    reproducibility.md            # toolchain e comandos
    submission_checklist.md
    results/                      # CSVs pequenos, resumo e figuras
experiments/pipeline_cla16/
  rtl/                            # snapshot congelado de 23 fontes
  tb/                             # TBs unitários, integração, official
  verification/                   # scripts existentes + manifests
  physical/                       # config versionado por run, SDC validado
  firmware/                       # referência/commit e instruções, não cópia sem licença
  README.md
```
Preservar experimentos intermediários existentes e scripts adder_sweep*, não remover sem inventário. Manter arquivos grandes (VCD, GDS, netlists, Docker, PDK, build) fora do Git comum, armazenar pacote de release privado com checksums; publicar só se permitido. Evitar adicionar third_party/ inteira ou binários; use submodule/manifest com versão/licença. O git_status da auditoria tem Makefile, rtl/core/alu/adder_subtractor.v, scripts/area_breakdown.py, scripts/gate_area_breakdown.py modificados e docs/adder_sweep_* e experiments/, third_party/ não rastreados. Inspecionar diffs antes de qualquer commit; **não usar git add . indiscriminadamente**.

Sequência de commits proposta (texto, não executada):
1. archive existing monocycle README and baseline results
2. record optimized arithmetic and multicycle architecture experiments
3. freeze CLA16 pipeline RTL and explicit Zmmul/Xicrc parameters
4. add reproducible functional verification and coverage report
5. document pre-layout sweeps and physical campaigns
6. add official firmware simulation evidence and final ChipInventor run manifest
7. add submission report figures and release checklist 

Cada commit deve refletir o conteúdo real; não fabricar histórico retroativo, usar apenas commits presentes e registrar o histórico retrospectivo em docs. Branch e review do grupo antes de push.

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

## 17. Registro de fontes e lacunas

| Artefato | Uso |
|---|---|
| Git público rv32i-single-cycle e README | baseline, organização, autoria |
| cla16_complete_audit.tar.gz | fonte atual, SHA, estado Git, síntese pré-layout, scripts, alguns runs |
| rv32i_validation.zip | scripts de verificação |
| rv32i_final_validation_reports.tar.gz | directed, QEMU, reset, arch e auditoria |
| Pasted markdown(20261217-055830).md e Pasted text(20261217-055545).txt | histórico de otimização, logs de CPI/área/cobertura |
| Pasted text(20261217-060346).txt + cla16_timing_sweep.py | 85 casos de STA pré-layout |
| cla16_formal_campaign.py | métodos de SAT e equivalência |
| cla16_physical_reports.tar.gz | campanha manual OpenROAD e falha DRT |
| cla16_openlane_reports_20261217_033950.tar.gz | primeiro sweep físico |
| cla16_openlane_reports_20261217_130333.tar.gz | pontos 140/30, 125/35, 133/32 |
| cla16_openlane_reports_20261217_143735.tar.gz | tentativa de reparo 125/30 |
| cla16_final_optimization_20261217_153021.tar.gz | 65/35 concluído, dados da campanha |
| reports-2026.12.17.tar.gz | cloud 80/35, signoff e metrics |
| ChampionCHIP_CLA16_migracao.tar.gz | pacote para elaboração/migração |
| top.v baixado do ChipInventor | snapshot elaborado, hash na seção 0 |
| Guia oficial Champion-chip-guia-5.pdf e edital-fase-2.pdf | itens, critério e restrições |
| GitHub CCX_Brasil_Edition_Firmware_Stage_2 | firmware.txt, assembly, orientação mock |

Dados tabulados anexos: ChampionCHIP_campanhas_fisicas.csv (13 métricas de runs com arquivo disponível), ChampionCHIP_STA_pre_layout.csv (85 casos), ChampionCHIP_cobertura_diferencial.csv (67 chaves de eventos). Os logs históricos não substituem arquivos brutos para auditoria; resultados finais do 55 MHz/cloud e pontos locais restantes não foram recebidos. Não foi recuperado todo o repositório local, todos os TBs das variantes antigas, todos os mapas de timing, imagens GDS, firmware final em simulação cloud, nem artefatos finais de submissão. A próxima revisão do dossiê deve preenchê-los, sem retroagir dados.

**Síntese final:** a contribuição de engenharia é a evolução de um core monociclo próprio para um pipeline escalar parametrizado, com estratégias de integração, redução medida de ciclos, otimização estrutural e rigor de verificação. O resultado de maior valor para a Fase 2 é demonstrar que a implementação completa funciona e apresentar documentação rastreável, não reivindicar frequência ideal como física fechada.
