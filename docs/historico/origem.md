[Voltar ao README](../../README.md)

# Origem do projeto e continuidade

A fonte histórica verificável é o [README do RV32I monociclo no commit b210408](https://github.com/lucasnogueiramaluly/rv32i-single-cycle/blob/b21040846b542555501a7941a13a327d52b9812e/README.md). O projeto foi desenvolvido por Lucas como exercício pessoal de arquitetura e sistemas digitais, antes da evolução para a competição.

| Baseline original | Resultado registrado |
|---|---:|
| Verificação end-to-end | 55/55; assinatura 0xCAFEBABE |
| Mapeamento LUT6 | 1.649 |
| Flip-flops | 1.024 (992 RF + 32 PC) |
| Mapeamento genérico | 8.699 gates + 1.024 FF |
| Área Nangate45 | 14,895 kGE |
| Yosys check | 0 problemas |

A ALU original usava CLA4, barrel shifter e comparador estrutural. O RF tinha duas portas de leitura combinacional e uma escrita síncrona. A memória era externa ao core, com temporização ideal de monociclo. A síntese por módulo apontava RF (12,217 kGE) como maior bloco, seguido da ALU (1,343 kGE); não somar áreas isoladas para reconstruir o core.

O desenvolvimento posterior otimizou RF, shifter, ALU e CLA; integrou MUL/DIV experimental, CRC e handshakes; passou por multiciclo e pipeline; refinou forwarding e fetch; selecionou CLA16 e fez campanhas funcionais, formais e físicas. A [evolução](../evolucao_microarquitetural.md) registra medidas e decisões, e o [dossiê](dossie_2026-12-17.md) guarda o histórico detalhado.

O commit original é uma referência, não contém sozinho o RTL pipeline (havia alterações locais). O Git deste pacote preserva o commit de consolidação e os novos commits reais; o histórico completo do repositório original não foi importado, pois o clone remoto não estava acessível no ambiente de preparação. Não foram inventados commits intermediários. A documentação específica da primeira fase ainda precisa ser fornecida pela equipe; não confundir o projeto monociclo com uma submissão recuperada da Fase 1.
