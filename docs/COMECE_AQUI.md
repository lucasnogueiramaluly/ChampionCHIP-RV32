[Voltar ao README](../README.md)

# Comece aqui — guia da equipe

Não é necessário saber pipeline ou OpenLane para começar a ajudar. O objetivo imediato é transformar a implementação existente em uma entrega demonstrável e rastreável, sem alterar a arquitetura validada.

## Primeiros 30 minutos

1. Leia o README (5 min): proposta, estado e números principais.
2. Leia [pipeline](pipeline.md) (10–15 min): siga uma instrução, depois uma dependência e um desvio.
3. Leia [arquitetura](arquitetura.md) e [entrega](entrega.md) (10 min): identifique os módulos e as evidências que faltam.
4. Escolha uma frente e avise a equipe; não é preciso assumir todas as tarefas.

## Frentes paralelas

| Frente | Primeira ação | Evidência para considerar concluída |
|---|---|---|
| Arquitetura e relatório | Ler pipeline, ISA e estudos aritméticos | Texto revisado, figuras legíveis e referências ao RTL |
| Vídeo | Adaptar [roteiro](roteiro_video.md) | Vídeo de 5–7 min com demonstração real e limitações |
| Testbenches | Escolher módulo na tabela de arquitetura | TB, PASS/FAIL, estímulos e waveform no ChipInventor |
| Integração visual | Ler [manual](migracao_blocos_nativos.md), testar piloto | Blocos salvos, portas conferidas, HDL exportado e comparado |
| Firmware | Identificar versão oficial e mapa de memória | Log e waveform mostrando sucesso no PC correto, x4 e ausência de trap |
| Implementação física | Preservar builds concluídos e verificar arquivos | GDS, GL, config, relatórios da mesma run e imagem do layout |
| Revisão | Conferir guia, autoria, prazos e arquivos | Checklist de entrega preenchido e revisão cruzada |

A divisão é uma sugestão, não uma atribuição de autoria. Quem pegar uma frente deve registrar seu nome, mudanças, resultados e bloqueios. O material histórico já permite avançar com texto e roteiro enquanto a plataforma estiver indisponível.

## O que não fazer

Não substituir o RTL congelado por uma variante sem testes; não dizer que o layout é um SoC completo; não apresentar 188 MHz como frequência pós-layout; não usar Mermaid como se fosse captura nativa; não confundir o smoke com firmware oficial. Não publicar externamente sem revisão da equipe e das regras.

## Perguntas para verificar entendimento

- Por que um pipeline pode reduzir CPI mesmo quando seu caminho crítico inicial é maior?
- Por que o resultado de um load não pode ser encaminhado como se fosse o endereço calculado pela ALU?
- Por que quatro passos do multiplicador não significam quatro ciclos de aposentadoria?
- O que diferencia área lógica, área do core e área do die?
- Por que DRC/LVS limpos não significam timing fechado em todos os corners?

As respostas estão nos guias; use-as para preparar a apresentação e identificar dúvidas antes de gravar.
