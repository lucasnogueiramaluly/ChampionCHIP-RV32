[Voltar ao índice](../README.md)

# Verificação funcional

Resultados históricos recuperados; a execução de hoje não foi repetida neste ambiente. Os scripts preservados estão em [verification/](../verification/). Consulte também o [índice de TBs](../tb/) e o [inventário do acervo](acervo.md).

## Verificação funcional — resultados e interpretação

### Métodos e totais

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

### Cobertura da campanha profunda

[Histórico] 67 chaves de contagem (instruções e eventos) extraídas do log em ChampionCHIP_cobertura_diferencial.csv. Destaques: ADD 287.310, ADDI 279.500, SW 224.470, MUL 98.505, MULH 98.085, MULHSU 98.475, MULHU 98.200, CRCB/CRCH/CRCW (chaves crc8/16/32) 87.120/86.770/85.870 = 259.760; divisão por zero 49.540; overflow signed 1.010; rom_load 54.790. Branches: seis tipos com tomadas e não tomadas. Essas contagens incluem categorias de eventos sobrepostas; não somar para reproduzir o total de retire. Cobertura de eventos não substitui coverage de linha/toggle/FSM. 

Testaram-se: load/store de diferentes tamanhos e offsets, sign extension, endian, ROM load e tentativa de escrita, endereço não mapeado, desalinhamento de dados e jump/branch, opcode/CRC ilegais, WAR/WAW por ordem de aposentadoria, RAW/forwarding/stall, branches, bus error, reset durante transações e operação M, x0, respostas com latência variável, corner cases de multiplicação e (só perfil alternativo) divisão.

### Lint e formal

[Relatório] Verilator direto no RTL: exit 0, 59 warnings classificados: EOFNEWLINE 2, DECLFILENAME 4, PINCONNECTEMPTY 3, TIMESCALEMOD 3, GENUNNAMED 2, WIDTHEXPAND 19, UNUSEDSIGNAL 26. No Verilog elaborado submetido ao OpenLane, 472 warnings e 0 erros. Essas contagens são de representações e toolchains diferentes; não inferir 472 bugs. Priorizar largura/truncamento, latch, loops e sinais funcionais; revisar mensagens reais e documentar justificativas. O comando local com -Wno-fatal permite avaliar warnings, não demonstra ausência de problemas.

[Histórico] A campanha formal Yosys executou provas combinatórias SAT do adder CLA16, shifter, comparator e CRC com SWAP_OPERANDS=1. Os quatro PASS foram registrados. O script cla16_formal_campaign.py formula a saída de referência para todos os inputs. Também tenta equiv_make/equiv_simple/equiv_induct entre RTL parametrizado e elaborado (sequential equivalence). A validação RTL vs elaborado foi relatada com 8.809/8.809 verificações; recuperar o log exato de equivalência e distinguir prova concluída de equivalência por simulação. Não apresentar prova formal do processador inteiro, nem da netlist mapeada pós-layout. O script usa o último elaborado encontrado: substituir seleção automática por caminho/hash fixo na release.

[Relatório] STA de auditoria pré-layout, período 6 ns: worst setup slack +0,68288 ns, hold +0,05572 ns, sem erros/avisos no resumo. Esta é uma checagem ideal pré-layout, não signoff.

### Firmware oficial e integração

Repositório: [CCX_Brasil_Edition_Firmware_Stage_2](https://github.com/championchip-experience-community/CCX_Brasil_Edition_Firmware_Stage_2). O programa tem 259 palavras, entre 0x00400000 e 0x00400408, incluindo dados. O assembly define sucesso escrevendo zero em x4 no PC 0x004003e8, depois loop 0x004003ec; falha escreve FFFFFFFF no PC 0x004003f0 e entra no loop 0x004003f4. Usar PC/instrução de aposentadoria **em conjunto com** o valor x4: não é válido observar x4=0 antes do programa chegar à região final. Não confundir firmware de validação com mock firmware de síntese (ADDI x5,10; ADDI x6,5; ADD x7,x5,x6; esperado 15). Registrar commit/sha do firmware que efetivamente usar.

Há registro histórico explícito `OFFICIAL FIRMWARE PASS`, com `Cycles=835 Retired=249` e referências a `firmware.log` e `firmware.vcd`. Os artefatos originais ainda não estão versionados; o ambiente exato dessa execução não foi confirmado pelo trecho recuperado. CPI histórico da execução oficial: 379 ciclos e 249 retires, 1,522. Multiciclo 835/249. Para fechar a evidência da competição, repetir em combinação final de RTL, mapa e firmware oficial, guardar log e waveform com reset, PC, instrução, retire, WB e x4. O TB oficial independente proposto posteriormente ainda não tem saída confirmada nesta última etapa; isso não invalida o PASS histórico; não afirmar que a instância atual no ChipInventor já executou o firmware integral.

Migração local: smoke do pacote passou ADDI, ADD, forwarding, LUI, SW, trap (132 ns com clock de teste). Integração local com ROM/RAM e máscara passou (RAM[0] 0000a50c, RAM[1] 000000a5, RAM[2] 00000023), finish 264 ns, demonstrando também load e MUL. Isso é teste de integração específico, não substitui o programa oficial. O tempo em ns do TB depende do clock arbitrário da simulação; o que mede arquitetura são ciclos e retire.

## Evidências incorporadas em 18/12

A pasta [validacao_historica](../resultados/validacao_historica/) contém os JSONs de directed, QEMU, reset, riscv-tests e auditoria, além de status.tsv (seis etapas com exit 0) e o manifesto RTL anterior à campanha. A conferência `sha256sum -c resultados/validacao_historica/rtl_before.sha256` aprovou os 23 arquivos do snapshot atual. Os JSONs preservam caminhos históricos do ambiente original; não são caminhos portáveis. Os logs completos continuam no arquivo de origem. O self-test Python foi reexecutado na consolidação e aprovou 60 programas, sem simulação RTL.
