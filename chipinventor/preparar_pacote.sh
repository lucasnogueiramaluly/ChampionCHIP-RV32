#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
(cd rtl; sha256sum -c SHA256SUMS)
out="build/chipinventor/$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p "$out"
cp -a chipinventor/template/. "$out/"
mkdir "$out/source_rtl"; cp -a rtl/*.v rtl/*.sv "$out/source_rtl/"
(cd "$out"; sha256sum source_rtl/*.v source_rtl/*.sv > source_rtl.sha256; bash elaborar.sh)
printf 'Pacote preparado em %s\n' "$out"
