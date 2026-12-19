[README do projeto](../README.md) · [Manual da montagem](../docs/montagem_blocos.md) · [Uso da plataforma](../docs/chipinventor.md)

# Arquivos para o ChipInventor

| Pasta ou arquivo | Conteúdo |
|---|---|
| `blocos/` | Um arquivo por módulo, gerado a partir de `rtl/` |
| `montagem/` | Bloco central (`pipeline_control.sv`), tabelas de ligações e os dois tops de referência |
| `listas/` | Arquivos que entram em cada compilação |
| `tabelas/` | Módulos, portas e parâmetros alterados em relação ao RTL |
| `tb/` | Testes rápidos da montagem |
| `config.json` | Configuração de referência da síntese: 80 MHz, 30% |
| `template/`, `referencia/` | Estrutura do projeto na plataforma e `top.v` elaborado |

| Comando, na raiz | O que faz |
|---|---|
| `python3 chipinventor/gerar_blocos.py` | Refaz os blocos, a montagem, as listas e as tabelas |
| `bash chipinventor/verificar.sh` | Confere os hashes e roda os testes rápidos |
| `bash chipinventor/equivalencia.sh` | Tenta provar a equivalência; requer Yosys |
| `bash chipinventor/preparar_pacote.sh` | Monta o pacote para a plataforma; requer Yosys |

Não edite `blocos/` à mão: altere o gerador.
