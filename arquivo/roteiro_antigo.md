[Voltar ao README](../README.md) · [Checklist de entrega](../docs/entrega.md)

# Roteiro de vídeo — aproximadamente seis minutos

> Versão inicial. O roteiro em uso, completo e por pessoa, está em [relatorio/video/](../relatorio/video/).

Roteiro de trabalho, não narração de evidências ainda inexistentes. Substituir os marcadores por capturas reais da versão final. Cada pessoa deve revisar o trecho que apresentar.

| Tempo | Fala / ideia central | Mostrar |
|---|---|---|
| 0:00–0:40 | Partimos de um RV32I monociclo próprio e evoluímos para pipeline com Zmmul e Xicrc. Buscamos equilíbrio de desempenho, área e correção. | Nome da equipe, objetivo e diagrama geral |
| 0:40–1:45 | Pipeline sobrepõe busca, decode, execução, memória e writeback. Forwarding reduz esperas de dependências; fila e handshakes lidam com memória. | Diagrama nativo e exemplo ADD→SUB |
| 1:45–2:40 | Comparamos multiplicadores e somadores; selecionamos carry-save iterativo e CLA16. Quatro passos aritméticos não são quatro ciclos de retire. | Gráficos de experimentos, bloco MUL/ALU |
| 2:40–3:30 | A validação usa modelo independente, casos dirigidos, QEMU e provas selecionadas. | TBs, logs e waveforms reais |
| 3:30–4:30 | Demonstrar execução do firmware oficial e critério de sucesso. | Captura real do ChipInventor, PC e x4; não substituir por mock |
| 4:30–5:30 | Mostrar fluxo físico, área, densidade, GDS e relatórios. Explicar diferenças entre pré-layout e pós-layout. | Build escolhido, layout, DRC/LVS, timing |
| 5:30–6:00 | Resumir ganhos, limitações e próximos passos. | 835→379 ciclos; status real da entrega |

Evitar ler tabelas inteiras. Mostrar uma figura por ideia. Usar o mesmo build no GDS, configuração e netlist. Se alguma evidência não estiver disponível, não simular uma demonstração nem inventar resultado. Confirmar duração, URL acessível aos avaliadores e créditos antes da submissão.
