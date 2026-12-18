[Voltar ao índice](../README.md)

# Síntese, timing e implementação física

O histórico abaixo termina no primeiro resultado cloud de 80 MHz. A atualização posterior encontra-se no início desta página, para não misturar as runs.

## Atualização — run cloud 20:36:56 (UTC), 17/12/2026

| Indicador | Cloud 80 MHz / 35% | Cloud 80 MHz / 30% |
|---|---:|---:|
| Período | 12,5 ns | 12,5 ns |
| Densidade alvo | 0,50 | 0,45 |
| Die | 0,387067 mm² | 0,449816 mm² |
| Core | 0,365541 mm² | 0,427010 mm² |
| Utilização final | 40,4029% | 35,0404% |
| WNS setup, RC max | −4,35 ns | −3,67 ns |
| WNS setup, RC nom | −3,90 ns | −3,33 ns |
| WNS setup, RC min | −3,48 ns | −3,00 ns |
| Magic/KLayout DRC | 0/0 | 0/0 |
| LVS | 0 | 0 |
| Antena, pinos/nets | 88/70 | 97/75 |
| Células sintetizadas | 12.550 | 12.550 |

A violação de setup no pior cenário diminuiu 0,68 ns (15,6% da magnitude inicial). O die aumentou aproximadamente 16,2%. A melhora de timing não é fechamento de signoff, e a antena piorou. O relatório novo confirma `AREA 0`, `CLOCK_PERIOD=12.5`, `FP_CORE_UTIL=30`, `PL_TARGET_DENSITY=0.45`; WNS de hold +0,11 ns nas três extrações. O log confirma setup e hold Typical sem violações, DRC e XOR limpos. Fanout e antena continuam pendentes. Os relatórios originais selecionados estão em [resultados/cloud_80MHz_u30](../resultados/cloud_80MHz_u30/).

**Último bloqueio registrado:** a plataforma informou que os limites de armazenamento e de tempo de síntese foram atingidos. Não há confirmação de renovação. Preservar builds e arquivos; não disparar novos runs até restaurar a franquia. O próximo teste, se autorizado, seria `DELAY 0` mantendo 80 MHz/30%/0,45; ainda não executado.

## Síntese lógica e auditoria temporal pré-layout

[Relatório] Arquivos congelados: synthesis/synth.ys, timing.tcl, abc.constr, mapped.v, results.json. Yosys lê SV com macro CLA16, configura ENABLE_DIV=0, CRC_SWAP_OPERANDS=1, FORWARD=1, sintetiza flatten sem ABC inicial, dffunmap/opt/dfflibmap, ABC na Liberty Sky130, clean/check/stat, escreve netlist mapeada. OpenSTA usa clock ideal 30 ns, input/output delay 0, transição de entrada 0,05 ns e saída 5 fF. Resultado: área 102.590,8928 µm², atraso 5,31712 ns, 188,071738 MHz estimados. Em período de 6 ns o setup slack observado é +0,68288 ns.

Estimativa de execução: multiciclo 835×6,457 ns = 5,3916 µs; pipeline 379×5,31712 ns = 2,0152 µs; speedup ~2,675×. Área lógica +23,36%; desempenho estimado por área ~2,17×. Mesmo clock: 835/379 = 2,20317× e CPI 379/249 = 1,52209. Não extrapolar para um workload genérico, nem tratar essas frequências como pós-layout.

### Varredura de timing de robustez

Script cla16_timing_sweep.py testa quatro bibliotecas (TT, SS, FF, original) × 7 frequências (80,100,125,150,175,188,200 MHz) × 3 perfis, mais baseline original a 30 ns: **85 casos** recuperados em ChampionCHIP_STA_pre_layout.csv.

| Perfil | Atraso input máximo ns | Atraso output máximo ns | Incerteza setup ns | Cap saída fF | Transição entrada ns |
|---|---:|---:|---:|---:|---:|
| baseline | 0 | 0 | 0 | 5 | 0,05 |
| moderate | 1 | 1 | 0,25 | 20 | 0,10 |
| stress | 2,5 | 1 | 0,5 | 50 | 0,20 |

Libs TT 025C 1v80, SS n40C 1v40 (arquivo selecionado no OpenSTA), FF n40C 1v95, original sky130_preview. SS audit é outra condição que corners do OpenLane; não comparar numericamente como mesma temperatura/tensão. Perfis são hipóteses de estresse pré-layout (sem RC extraído), não temporização real de SRAM. Exemplo: original/TT a 150 MHz baseline setup +1,34955 ns; TT 175 stress −0,34855 ns; SS 125 baseline −15,316 ns. Conclusão: a frequência típica ideal não é promessa de full-corner. Dados completos no CSV.

## Da síntese para implementação física

### Primeiro fluxo OpenROAD manual

[Relatório] Campanha 030957, 10 pontos: 50/40, 80/40, 100/30, 100/40, 100/50, 125/30, 125/40, 125/50, 150/40, 175/40 (MHz/percentual). Todos atingiram global route e falharam na etapa DRT com erro DRT-0305: net one_ de tipo POWER não roteável por TritonRoute, deveria estar em special nets. Portanto **nenhum GDS final válido nesse fluxo**, e hold após CTS/global route negativo (ex.: 100/40 global route setup +0,70 ns, hold −1,15 ns; 125/30 setup −2,39, hold −1,11). Não era necessariamente defeito RTL; problema do fluxo de alimentação/constantes. Migramos para OpenLane completo, que automatiza PDK/PDN e checagens.

### OpenLane local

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

### Referência 125 MHz / 30%, reparo e pontos incompletos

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

### Campanha local final (153021)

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

## ChipInventor — migração, falhas e sucesso

Ambiente cloud OpenLane v1.1.1, commit 3876562d27af3f6825a823941b1cab36f7eb6dc3; PDK sky130A versão bdc9412b3e468c102d01b7cf6337be06ec6e9c9a, standard cells sky130_fd_sc_hd. O projeto aparece como ChampionCHIP_RV32_Pipeline, local de run no servidor OpenLane/designs/spm. Os runs do servidor têm timestamp UTC nos logs, não confundir com horário local de São Paulo (UTC−3).

### Problemas encontrados e resolução

1. Projeto criado com top.v e hdl.v vazios, config de exemplo com clock nulo, die minúsculo (34,5×57,12), densidade 0,75, sem CTS — não adequada ao processador. Não reutilizar variáveis de teste da configuração padrão.
2. Upload de .v/.sv ou elaborado de 382 KiB mostrava Complete!, arquivo não aparecia na árvore. Rescan e reupload não resolveram. Save de config completo dava "File could not be saved" / "Path Does Not Exist"; novo config às vezes reabria vazio, download "File is empty". Não foi identificada a causa definitiva (sessão/validação da plataforma/armazenamento).
3. Solução que funcionou: aproveitar editor da pasta design/rtl/top.v, colar o elaborado via clipboard e salvar, não editar o hdl.v vazio (regenerado por BLOCKS). Substituir config por formato mínimo, referência dir::src/top.v ou dir::src/*.v conforme mapeamento do servidor. Evitar Save All após alterar árvore para Builds; verificar arquivo ao reabrir. Não apagar projeto que já contém resultado.
4. Construção do pacote local ChampionCHIP_CLA16_migracao.tar.gz: extração em Downloads/ChampionCHIP_Import, preparar_chipinventor.sh conferiu hashes das 23 fontes, elaborou com Yosys, smoke PASS e produziu design_chipinventor.tar.gz + design/rtl/top.v. O erro inicial de tar "Cannot open" era arquivo ainda ausente do Downloads, corrigido no segundo comando. Fonte do pacote e design nativo preservados.
5. Primeiros runs cloud 180420, 181330, 181711: linter 3 erros no servidor, relatório Python IndexError ao tentar achar power report inexistente após falha. O IndexError era efeito secundário, não diagnóstico primário. Local Verilator 5.020 -Wno-fatal --top-module top saiu 0, indicando diferença de fonte/config/flags. Ajuste de top e glob resolvido no run 181833 (0 erros, 472 warnings).
6. O fluxo 181833 (125/30) chegou ao roteamento e etapas avançadas; histórico indica setup TT falhando. Não há relatório completo preservado desse run: builds inteiros baixados com apenas 163–166 bytes eram tar de diretórios vazios, não provas. 
7. Novo run 184658 (80/35) completou fluxo, inclusive Magic/KLayout/LVS/DRC e métricas; relatórios de 6,5 MB recuperados em reports-2026.12.17.tar.gz. Não confundir reports com results/final. A imagem GDS e o GL de submissão ainda precisam ser baixados/confirmados.
8. Limites de licença observados: módulos ativos de curso, pacote de síntese 1h e disco 2 GB. Não foi provado que voucher causou a falha de upload; a síntese funciona. Não compartilhar códigos de voucher em documentação. Não fazer uma enxurrada de novas sínteses cloud sem verificar cota disponível e preservar o build bem-sucedido.
9. A interface apresenta OpenLane Standard e 3D. Foi usado Standard. Não há evidência de modo customizado na seleção observada.
10. Experimento cloud 55/35 tentado após analisar full-corner; as tentativas recuperadas falharam antes da implementação física. Não há resultado concluído.

### Configuração de entrada e resultados da nuvem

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

### Comparação física detalhada de candidatos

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

### Interpretação de frequência e escolha da próxima revisão

- DRC=0: geometria de acordo com aquele checker/PDK; LVS=0: correspondência de conectividade; XOR=0: GDS de dois stream-outs coincidem. Não garantem setup/hold, antenna ou qualidade elétrica.
- WNS de setup negativo indica timing não satisfeito. Slew excessivo, cap e fanout afetam margem elétrica e qualidade de sinal; antenna afeta confiabilidade física. Corrigir ou documentar precisamente, nunca marcar como inexistentes.
- Extrapolação **aproximada**, se caminho/atrasos de IO e parasitas ficassem fixos: cloud 80 MHz com SS RC max −4,35 ns sugere período mínimo ~16,85 ns (~59,35 MHz); TT worst RC +3,60 sugere ~8,90 ns (~112,36 MHz). O clock de 55 MHz (18,18 ns) deixa margem teórica, mas mudança de restrições altera implementação/IO delays. **Testar e ler relatórios novos**. 55 não é desistência do design de 125; é candidato robusto. O 65 local −1,47 exige ~16,85 ns por mesma conta.
- Throughput estimado usando CPI histórico (80 MHz): 52,56 MIPS, ~135,8 MIPS/mm² de die. Em 55 MHz: 36,14 MIPS, área ainda a medir. Não tratar como benchmark geral ou MIPS garantido full-corner. Não comparar MHz sem CPI, área e corner.
- A potência e clock/SDC precisam de constraints representativas e respeitar interface de memória. PNR_SDC_FILE e SIGNOFF_SDC_FILE ausentes; BASE_SDC_FILE aplicado. Criar SDC próprio após confirmar atrasos/loads de integração, nunca relaxar requisitos artificialmente para declarar fechamento. VSRC_LOC_FILES ausente: IR drop não confiável para fabricação top-level.
- Fanout: investigar lista de nets/pins, árvore de clock/reset e controle de alto fanout; corrigir targeted buffering e confirmar corners. Não aumentar o limite meramente para sumir com warning. Slew/cap: buffers/sizing/margins; antena: regras/diodos/metal repair e inspeção, sem atribuir tudo ao sintetizador. Alterações de RTL só se necessário e após repetir validação.
- Seleção recomendada provisória: manter referência local 125/30 e preservar cloud 80/35; testar 55/35 e obter pacote final. Se não fecha, escolher o resultado com melhor conformidade real e evidência que atende ao edital, explicando limitações. Não gastar a reta final em busca infinita de MHz.

## Evidência incorporada em 18/12

Os relatórios selecionados das duas execuções cloud estão em [80 MHz/35%](../resultados/cloud_80MHz_u35/) e [80 MHz/30%](../resultados/cloud_80MHz_u30/). O primeiro metrics.csv confirma `RUN_2026.12.17_18.46.58`, AREA 0, 12,5 ns, 35%, densidade 0,50, die 0,387067 mm², 12.550 células e 70 nets com antena. O segundo manufacturability.rpt identifica `RUN_2026.12.17_20.36.56` e 75 nets com antena. Ambos têm DRC/LVS limpos nos relatórios disponíveis. Não foi recuperada uma run concluída de 55 MHz; as tentativas de 19:49 e 20:18 não devem ser tratadas como resultados físicos válidos. O estado atual da franquia cloud ainda precisa ser confirmado.

Para as próximas investigações e critérios de conclusão, consulte o [ROADMAP](../ROADMAP.md#p1--engenharia-física-se-houver-tempo).
