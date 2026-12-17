#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sha256sum -c resultados/rtl.sha256
out="build/chipinventor/$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p "$out"
cp -a chipinventor/template/. "$out/"
cp -a experiments/pipeline_cla16/rtl "$out/source_rtl"
(cd "$out"; sha256sum source_rtl/*.v source_rtl/*.sv > source_rtl.sha256; bash preparar_chipinventor.sh)
printf 'Pacote preparado em %s\n' "$out"
