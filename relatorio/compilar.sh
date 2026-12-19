#!/usr/bin/env bash
# bash compilar.sh          -> rascunho, com pendências em vermelho (relatorio_rascunho.pdf)
# bash compilar.sh --final  -> versão de entrega; falha se houver pendências ou estouro de limites
set -euo pipefail
cd "$(dirname "$0")"
modo=${1:-}
python3 scripts/gerar.py $modo
latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=build relatorio.tex > build/latexmk.log 2>&1 ||
  { grep -A6 '^!' build/relatorio.log || tail -20 build/latexmk.log; exit 1; }
saida=relatorio_rascunho.pdf; [[ $modo == --final ]] && saida=relatorio_final.pdf
paginas=$(pdfinfo build/relatorio.pdf | awk '/^Pages/{print $2}')
tamanho=$(stat -c %s build/relatorio.pdf)
echo "$paginas páginas (limite 20), $((tamanho/1024)) KB (limite 10 MB)"
if (( paginas > 20 || tamanho > 10*1000*1000 )); then
  echo "ATENÇÃO: limite da competição excedido"; [[ $modo != --final ]] || exit 1
fi
cp build/relatorio.pdf "$saida"; echo "Gerado: relatorio/$saida"
