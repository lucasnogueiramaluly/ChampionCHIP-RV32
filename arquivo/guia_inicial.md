[README](../README.md) · [Plano de trabalho](../ROADMAP.md)

# Comece aqui — guia da equipe

O RTL de referência e as campanhas de desenvolvimento estão disponíveis. A prioridade é concluir a integração e as evidências da Fase 2, mantendo a arquitetura congelada. Não é preciso ler toda a documentação antes de contribuir.

## Arquivos para trabalhar agora

[RTL final](../rtl/) · [Testbenches e testes](../tb/) · [Experimentos](../docs/experimentos/) · [Firmware](../docs/firmware.md) · [Acervo a recuperar](acervo.md).

O firmware oficial já teve PASS histórico em simulação; falta recuperar a evidência e confirmar a montagem final na plataforma. Nem todos os TBs e variantes experimentais estão no Git.

## Escolha uma frente

| Frente | Comece por | Entregável |
|---|---|---|
| Integração | [Manual de blocos](../docs/montagem_blocos.md) | Diagrama nativo, HDL e comparação funcional |
| Testbenches | [Inventário](../docs/arquitetura.md) · [Verificação](../docs/verificacao.md) | TBs individuais, logs e waveforms |
| Firmware | [Verificação](../docs/verificacao.md) · [ISA](../docs/isa.md) | Demonstração oficial na plataforma |
| Síntese | [Resultados físicos](../docs/resultados_fisicos.md) | GDS, GL, config, relatórios e imagem |
| Relatório | [Entrega](../docs/entrega.md) · [Arquitetura](../docs/arquitetura.md) | PDF revisado |
| Vídeo | [Roteiro](roteiro_antigo.md) | Apresentação de 5–7 min |

O [ROADMAP](../ROADMAP.md) detalha procedimento, dependências e critérios de conclusão. A [página da equipe](../docs/equipe.md) serve para combinar responsáveis. Relatório e roteiro podem avançar enquanto a integração está em andamento.

## Referências conforme a necessidade

[Pipeline e forwarding](../docs/pipeline.md) · [Multiplicação](../docs/experimentos/multiplicador.md) · [Somadores](../docs/experimentos/somador.md) · [Evolução](../docs/evolucao.md) · [Método de síntese](../docs/metodo_sintese.md) · [Reprodução](../docs/reproducao.md).

## Cuidados

Preservar o RTL congelado; não confundir smoke com firmware oficial, diagrama conceitual com captura nativa, core com SoC completo ou 188 MHz pré-layout com frequência pós-layout. Registrar resultados e dúvidas com links para evidências. Ver [como contribuir](../CONTRIBUTING.md).
