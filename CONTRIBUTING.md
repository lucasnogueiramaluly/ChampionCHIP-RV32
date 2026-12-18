# Como contribuir

Escolha uma frente no [ROADMAP](ROADMAP.md) e combine com a equipe. Para alterações em paralelo, use uma branch (`docs/video`, `test/alu`, `integration/chipinventor`) e peça revisão antes de integrar. Commits pequenos e descritivos são suficientes.

- Preserve o RTL congelado; não altere a arquitetura para contornar falhas do editor sem reproduzir e discutir o problema.
- Registre objetivo, versão/hash, parâmetros, ferramentas, comando, resultado e evidência (inclusive falhas).
- Antes de integrar, execute `sha256sum -c resultados/rtl.sha256` e `python3 scripts/verificar_documentacao.py`. Mudanças RTL exigem testes pertinentes; hash atualizado não prova equivalência.
- Não inclua credenciais ou logs enormes. Registre fontes, contribuições e assistência de ferramentas de forma transparente.

Consulte [reprodução](docs/reproducao.md) e [migração](docs/migracao_blocos_nativos.md). Compartilhamento externo e submissão devem ser revisados pela equipe.
