[Voltar ao índice](../README.md)

# Reta final — acompanhamento da equipe

Este repositório é uma base comum de estudo e trabalho. A divisão abaixo é uma proposta aberta; não atribui autoria nem responsabilidade a integrantes sem acordo.

| Frente | Entrega concreta | Situação |
|---|---|---|
| Arquitetura/RTL | Revisar diagramas e explicar os blocos principais | RTL congelado disponível; diagramas nativos pendentes |
| Aritmética | Revisar gráficos e equações de multiplicação e CLA | Campanhas consolidadas; dados brutos a complementar |
| Verificação | Testbenches individuais, firmware, waveforms e evidências | Campanhas extensas registradas; evidências oficiais a completar |
| Implementação física | Preservar GDS/GL/config e conferir signoff | Dois runs cloud completos; limites da plataforma e timing pendentes |
| Relatório/vídeo | PDF até 20 páginas e vídeo de 5–7 minutos | Estrutura proposta; documento final não produzido |

Prioridade imediata: proteger a entrega e consolidar as evidências. Não precisamos redesenhar o processador. O objetivo é que todos consigam entender e defender as decisões técnicas. Sugestão de revisão: cada integrante escolhe uma frente, verifica os dados com os arquivos e registra dúvidas ou contribuições em uma issue/PR. Para detalhes, consulte [entrega](entrega.md).

## Como explicar em poucos minutos
O processador executa instruções RISC-V de 32 bits em cinco estágios, com encaminhamento de resultados e tratamento de dependências. Duas investigações dão destaque ao projeto: a escolha de um multiplicador de quatro iterações com acumulação carry-save e a escolha do tamanho de bloco do somador CLA. A funcionalidade foi testada por comparação diferencial e testes externos. O fluxo ASIC em Sky130 chegou ao GDSII, sem violações DRC nos dois checkers da nuvem; o fechamento de timing e antena ainda não foi demonstrado. O desafio agora é transformar esse trabalho em documentação verificável e uma entrega completa.
