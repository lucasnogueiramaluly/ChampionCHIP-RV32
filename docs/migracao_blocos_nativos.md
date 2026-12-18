# ChampionCHIP — migração para blocos nativos do ChipInventor

**Data de preparação:** 17/12/2026. **Base:** arquivo ChampionCHIP-RV32.zip da documentação mais recente; RTL conferido contra `resultados/rtl.sha256` (23/23). A documentação original e resultados históricos continuam válidos com suas qualificações. Este complemento não substitui o guia oficial nem altera o repositório remoto.

## 1. Decisão de engenharia

O objetivo é transpor o processador existente para o ChipInventor, não desenvolver outro core. A lógica do pipeline, o ISA, as FSMs, as dependências de dados, a temporização em ciclos e os protocolos são preservados como requisito. O layout físico pode mudar ao sintetizar outra hierarquia, mesmo que o comportamento RTL seja equivalente.

A candidata fica fixada em:

| Parâmetro | Valor |
|---|---|
| ISA | RV32I + Zmmul + Xicrc |
| XLEN / RF | 32 bits / 32 registradores; x0 fixo |
| RESET_ADDRESS | 0x00400000 |
| ADDER_BLOCK_WIDTH | 16 (dois blocos CLA de 16 bits) |
| ENABLE_DIV | 0 |
| FORWARD | 1 |
| CRC_POLY | 0x1021 |
| CRC_LSB_FIRST | 0 |
| CRC_SWAP_OPERANDS | 1 |
| CRC_LOW_BYTE_FIRST | 0 |
| CRC_XOR_OUT | 0 |
| Interface | clk, rst, trap e handshakes imem/dmem de 30 bits de endereço-palavra |
| Núcleo físico | top, sem ROM/SRAM comportamental |
| Sistema de simulação | championchip_system com memoria e os mesmos parâmetros de execução |

O histórico da arquitetura, cobertura e implementação física já está em `docs/arquitetura.md`, `docs/evolucao_microarquitetural.md`, `docs/verificacao.md`, `docs/implementacao_fisica.md` e `docs/historico/dossie_2026-12-17.md`. O build cloud documentado em 80 MHz/30% completou o fluxo, mas não demonstrou timing fechado em todos os corners (WNS registrado de −3,67 ns). O build local 125 MHz/30% completou o fluxo, sem setup/hold no corner típico e com advertências elétricas; 65/35 também consta como concluído. Não chamar esses resultados de signoff total ou equivalência já demonstrada na interface nativa.

## 2. O que foi preparado

Em `chipinventor/migracao_blocos/`:

- `rtl_original/`: os 23 arquivos byte a byte, verificados; não editar.
- `blocos/`: 29 módulos individuais em SystemVerilog, divididos por definição de módulo com dependências registradas. As diferenças deliberadas de defaults estão em `alteracoes_defaults.json`; são especializações do perfil congelado, não novas funções. O macro global do somador passa a ter default literal 16 nesse conjunto; o CLA tem default N=16 e o CRC tem SWAP_OPERANDS=1. O core usa ENABLE_DIV=0 e CRC_SWAP_OPERANDS=1. O default CRC do sistema também foi sincronizado. Os módulos de legado ficam separados pelo inventário e não entram na montagem atual.
- `inventario_blocos.csv`: ordem de criação, dependências, escopo e tamanho.
- `portas_blocos.csv`: interfaces de todos os módulos; larguras simbólicas dos parametrizados devem ser instanciadas nos valores efetivos.
- `montagem_hierarquica/top.sv`: 20 sinais externos e uma instância de rv32im_core com parâmetros fixados.
- `montagem_visual/pipeline_control.sv`: versão de montagem gráfica derivada mecanicamente do core. Preserva todo estado e todas expressões originais, substituindo somente as 15 instâncias diretas por portas e assigns.
- `montagem_visual/top_esperado.sv`: modelo de top conectado; não é um artefato gerado pelo ChipInventor. Na montagem visual, o diagrama deve produzir uma topologia equivalente, e não colar simultaneamente este top e um top gerado pelo editor.
- `montagem_visual/ligacoes.csv`: 92 conexões completas das 15 instâncias, com nome, direção, largura, expressão original e ligação visual. `portas_externas.csv` contém 20 conexões externas. No CSV, `pipeline_control` é o tipo do bloco e `u_pipeline` é a instância; usar esta última no desenho.
- `core_sources.f`, `visual_sources.f`, `sistema_sources.f`: conjuntos mutuamente exclusivos de compilação.
- `testbench/`, `verificar_local.sh`, `equivalencia_yosys.sh`: piloto, smoke reaproveitado e checagem opcional de equivalência do HDL exportado.
- `gerar_blocos.py`: gerador reproduzível para executar no repositório base (não necessário para uso do pacote).
- `auditoria_preparacao.txt`: fatos efetivamente verificados; não confundir verificações estruturais com simulação.

Há 22 tipos de módulos alcançáveis no core (incluindo o próprio core), quatro tipos do sistema de memória, três legados. O core tem 15 instâncias diretas de 14 tipos (load_unit aparece duas vezes). Não criar 29 instâncias no topo: vários módulos são filhos de ALU ou MUL, não componentes independentes de primeiro nível. Os filhos continuam ligados exatamente conforme as instanciações de seu código.

## 3. Construção visual: duas opções

**A — Hierarquia preservada.** Criar os blocos de dependência na ordem indicada, depois o bloco rv32im_core, e montar o top com esse bloco e suas 20 portas. Esta é a opção mais simples em termos de ligação. Para mostrar a arquitetura interna, criar projetos de demonstração/diagramas de módulos conforme as exigências, e conferir se a plataforma consegue mostrar hierarquia aninhada.

**B — Datapath nativo explicitamente interligado.** Criar os blocos filhos, depois pipeline_control, e conectar suas 15 instâncias reais conforme `ligacoes.csv`. Este é o modo preferido se o guia exige datapath composto de blocos nativos. Não colocar também rv32im_core dentro desse top: duplicaria o processador. A separação coloca as unidades do datapath fora do bloco de controle, mas mantém IF, FIFO, registros ID/EX/EX-MEM/MEM-WB, hazards, forwarding, fluxo e trap no mesmo RTL. São 92 ligações internas + 20 vínculos externos; nenhuma ligação deve ser adivinhada. Expressões de seleção/máscara saem prontas do bloco pipeline_control, e cada conexão do editor é um fio simples. O arquivo top_esperado é a referência de comparação. Esta separação ainda precisa ser validada.

Organizar as instâncias no desenho em quatro grupos: ID (decode, imediato, PC+4 e PC+imm, banco de registradores), EX (ALU, mux fonte, branch, next PC, CRC e extensão M), MEM (store, load_check e load_unit) e seleção WB; posicionar pipeline_control centralmente. Não declarar os grupos como cinco módulos de estágio independentes: essa seria outra alteração. Um sistema de simulação separado pode encapsular o núcleo e champion_memory_map, com ROM/RAM e firmware; não misturar as memórias comportamentais no top físico.

## 4. Sessão assistida no ChipInventor

1. Preservar o projeto existente e todos os builds/gds/reports existentes. Criar projeto novo para a migração, não usar BLOCKS na cópia física antiga. Conservar screenshot/config/logs originais.
2. Confirmar licença/limites e regras sobre assistência automatizada com a organização. O acesso/armazenamento já apresentou falhas; não gastar síntese ASIC para teste de clique.
3. Começar por `alu_src_mux` (4 portas, 12 linhas). No editor de criação de bloco disponível na conta, inserir o código, configurar portas de 1/32/32/32 bits, salvar, sair e reabrir. Conferir que o conteúdo persiste e que o bloco pode ser colocado no diagrama. Simular `tb_piloto.sv` e conservar waveform.
4. Confirmar nessa primeira rodada se o editor aceita SystemVerilog e dependências (por exemplo, `logic` ou parâmetros). Se só aceitar Verilog-2005, usar elaboração/conversão local com Yosys e tratar cada módulo/variante, com validação. Não trocar CLA16 por somador genérico, nem substituir o multiplicador pelo operador *, nem apagar handshakes.
5. Criar CLA e ALU em dependência bottom-up; repetir salvar/reabrir e teste. Se o editor exigir um bloco autocontido, agrupar somente suas dependências reais em um arquivo ou bloco hierárquico, sem duplicar definições globais. Não usar os defaults antigos: adder BLOCK_WIDTH=16, cla N=16, mag WIDTH=32, CRC SWAP=1. Não sintetizar 29 vezes.
6. Fazer restante da lista, fazer teste de cada grupo, depois montagem B se a GUI suportar 112 portas no bloco de controle. Se o editor não suportar tal quantidade, escolher A e a hierarquia nativa suportada, ou decidir segmentação controlada (e testar), nunca redesenhar o pipeline de improviso.
7. Salvar e reabrir o diagrama e o projeto. Exportar o HDL gerado pelo próprio editor e verificar que **não** voltou para um top vazio. Comparar o exportado com o top esperado, testar o perfil e o firmware. Não colar uma netlist diferente e apresentá-la como gerada do diagrama. Repetir o build físico somente após a validação.
8. Integrar o firmware oficial em ambiente compatível com o mapa de memória. Confirmar no guia e repo oficial a condição de sucesso, PC e x4, imagem, formato, versão/commit. Capturar waveforms com o estado exigido; smoke não é firmware oficial.
9. Entrega: diagrama nativo de cada módulo exigido, TBs/waveforms, arquitetura, firmware, GDS/GL/config da mesma execução, relatório e vídeo. As capturas devem representar a execução real.

A documentação pública localizada confirma suporte a um fluxo gráfico por blocos, testbenches e síntese, mas não especifica os detalhes da criação manual de blocos com HDL multimódulo para esta versão beta. A sessão piloto serve para verificar isso antes de comprometer o projeto. Fonte de contexto: [Webinar Design de Chips — Embarcados](https://embarcados.com.br/webinar-design-de-chips-da-ideia-a-fabricacao/).

## 5. Validação e controle de versão

No Ubuntu, a partir de `chipinventor/migracao_blocos/`:

```bash
sha256sum -c RTL_ORIGINAL.sha256
bash verificar_local.sh
# Opcional depois de baixar todos os arquivos de HDL do projeto visual:
bash verificar_local.sh /caminho/para/top_exportado.v /caminho/para/dependencias.sv
# Opcional, mais pesado: tentativa de prova de equivalência sequencial.
bash equivalencia_yosys.sh
# Ou comparar diretamente um conjunto completo de HDL exportado:
bash equivalencia_yosys.sh /caminho/para/top_exportado.v /caminho/para/dependencias.sv
```

A primeira rotina executa o mesmo smoke original, nos módulos hierárquicos, na montagem visual derivada e (se informado) no HDL exportado. Adiciona piloto do mux. O script de equivalência é uma tentativa e pode deixar células não provadas; timeout, falha ou células não provadas não são certificados de equivalência. Conferir hipóteses de reset/estado em equivalência sequencial. A equivalência funcional não assegura mesma área/clock/roteamento. Usar a suíte diferencial/directed já existente e o firmware oficial no HDL final; testes com nomes hierárquicos internos precisam ser adaptados para u_pipeline e u_rf, não mudar a lógica para satisfazer os nomes. Guardar todos os logs e hashes.

**Status atual:** hashes originais, interfaces dos 29 módulos, instâncias e mapa de fios conferidos estruturalmente. Icarus/Yosys/GUI não foram executados nesta preparação, pois não estavam disponíveis no ambiente. O código de montagem visual não é release até a validação. Nenhum módulo foi criado na conta, nenhum projeto foi apagado, nenhuma síntese/hora de voucher foi consumida. A migração mantém a arquitetura como objetivo verificável, não como uma garantia já demonstrada.
