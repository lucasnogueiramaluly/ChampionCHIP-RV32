[Voltar ao índice](../README.md)

# Rastreabilidade e fontes

Referência dos resultados e lacunas. Os nomes de artefatos históricos não significam que todos estejam neste pacote.

## 0. Escopo, evidência e versões

Este registro preserva a história recuperável do desenvolvimento, decisões arquiteturais, resultados positivos e negativos, especificações, reprodutibilidade e pendências. É deliberadamente mais extenso que o relatório da competição, limitado a 20 páginas. Convenções: **[RTL]** verificado no snapshot de código; **[Relatório]** extraído de log/JSON/CSV disponível; **[Histórico]** execução registrada em conversa anterior, sem necessariamente todos os artefatos originais; **[Estimativa]** cálculo que não equivale a medição física; **[Pendente]** evidência ainda incompleta.

O pacote cla16_complete_audit.tar.gz contém fonte congelada, scripts e relatórios. Os 23 arquivos source_rtl do pacote de migração conferem byte a byte com a fonte da auditoria. Git-base registrado: b21040846b542555501a7941a13a327d52b9812e, **com alterações locais**, logo o commit por si só não reproduz o pipeline. O repositório público [lucasnogueiramaluly/rv32i-single-cycle](https://github.com/lucasnogueiramaluly/rv32i-single-cycle) documenta o monociclo anterior. O rv32i_validation.zip recebido contém quatro arquivos de verificação, não todo o Git. Não foi possível recuperar cada revisão intermediária como commit independente, mas os logs permitem reconstruir as decisões principais.

O top.v baixado do ChipInventor tem SHA-256 636ac8b3a6d0f446e7fd8376dcbd564a3daf96461329cd27c3b94a9eb1016fd4; o design/rtl/top.v do pacote de migração tem hash e42c6155bffe589450c8f222152e830591e91c6ee863c7a69fb129e83d698183. A diferença pode decorrer da elaboração, nomes ou toolchain, mas não prova identidade funcional. Validar o arquivo exato usado no build final. Manter fonte, versão de ferramenta, parâmetros e hashes como referência de release.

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

## Consolidação de 18/12

O snapshot Git e409283 foi preservado como ancestral. O pacote ChampionCHIP_Migracao_Blocos_Nativos.zip foi incorporado sem alterar a fonte congelada. O manifesto do RTL da campanha funcional foi conferido com sucesso (23/23), assim como o manifesto do pacote de migração. Os relatórios cloud 80/35 foram extraídos do arquivo reports-2026.12.17.tar.gz; os de 80/30 já estavam no snapshot. Os resumos funcionais selecionados vieram de rv32i_final_validation_reports.tar.gz. Não houve nova síntese ou simulação RTL. O README original foi consultado no GitHub no commit b21040846b542555501a7941a13a327d52b9812e; o clone completo não estava acessível neste ambiente. O Git original não foi alterado. O novo repositório remoto não estava disponível na consulta e a interface conectada não oferece criação de repositório.
