# Como contribuir

Leia [COMECE AQUI](docs/COMECE_AQUI.md) e escolha uma frente. Trabalhe em branch separada, por exemplo `docs/video`, `test/alu` ou `integration/chipinventor`. Faça commits pequenos e descritivos, abra PR e peça revisão. Não altere o RTL congelado para resolver um problema de editor sem antes reproduzir e discutir o problema.

Para qualquer experimento, registre: objetivo, commit/hash, parâmetros, ferramenta/versão, comando, estímulos, resultados (inclusive falhas), limitações e arquivos de evidência. Use caminhos relativos; mantenha logs enormes fora do Git com hash e referência. Nunca inclua tokens, credenciais ou dados pessoais desnecessários.

Antes de integrar: execute `sha256sum -c resultados/rtl.sha256`, confira links da documentação, revise resultados e marque o que não foi executado. Para mudança RTL, repita os testes pertinentes e compare com a referência; atualização de hash sozinha não demonstra equivalência. Para migração visual, use os gates descritos no [manual](docs/migracao_blocos_nativos.md).

Registre autoria e assistência de ferramentas de modo transparente. Compartilhamento externo, licença e submissão devem ser revisados pela equipe. Não atribua tarefas ou resultados a pessoas que não os realizaram.
