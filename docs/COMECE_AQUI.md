[README](../README.md) · [Plano de trabalho](../ROADMAP.md)

# Comece aqui — guia da equipe

O RTL de referência e as campanhas de desenvolvimento estão disponíveis. A prioridade é concluir a integração e as evidências da Fase 2, mantendo a arquitetura congelada. Não é preciso ler toda a documentação antes de contribuir.

## Arquivos para trabalhar agora

[RTL final](../experiments/pipeline_cla16/rtl/) · [Testbenches e testes](../tb/) · [Experimentos](../experiments/) · [Firmware](../firmware/) · [Acervo a recuperar](acervo.md).

O firmware oficial já teve PASS histórico em simulação; falta recuperar a evidência e confirmar a montagem final na plataforma. Nem todos os TBs e variantes experimentais estão no Git.

## Escolha uma frente

| Frente | Comece por | Entregável |
|---|---|---|
| Integração | [Manual de blocos](migracao_blocos_nativos.md) | Diagrama nativo, HDL e comparação funcional |
| Testbenches | [Inventário](arquitetura.md) · [Verificação](verificacao.md) | TBs individuais, logs e waveforms |
| Firmware | [Verificação](verificacao.md) · [ISA](isa.md) | Demonstração oficial na plataforma |
| Síntese | [Resultados físicos](implementacao_fisica.md) | GDS, GL, config, relatórios e imagem |
| Relatório | [Entrega](entrega.md) · [Arquitetura](arquitetura.md) | PDF revisado |
| Vídeo | [Roteiro](roteiro_video.md) | Apresentação de 5–7 min |

O [ROADMAP](../ROADMAP.md) detalha procedimento, dependências e critérios de conclusão. A [página da equipe](equipe.md) serve para combinar responsáveis. Relatório e roteiro podem avançar enquanto a integração está em andamento.

## Referências conforme a necessidade

[Pipeline e forwarding](pipeline.md) · [Multiplicação](experimentos/multiplicador.md) · [Somadores](experimentos/somador.md) · [Evolução](evolucao_microarquitetural.md) · [Método de síntese](sintese_metodo.md) · [Reprodução](reproducao.md).

## Cuidados

Preservar o RTL congelado; não confundir smoke com firmware oficial, diagrama conceitual com captura nativa, core com SoC completo ou 188 MHz pré-layout com frequência pós-layout. Registrar resultados e dúvidas com links para evidências. Ver [como contribuir](../CONTRIBUTING.md).
