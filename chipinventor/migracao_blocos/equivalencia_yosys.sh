#!/usr/bin/env bash
# Optional and potentially expensive. "Unproven" or a timeout does not certify equivalence.
set -euo pipefail
cd "$(dirname "$0")"
command -v yosys >/dev/null || { echo "Yosys necessário"; exit 2; }
out="build/equiv_$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p "$out"
candidate=( $(cat visual_sources.f) )
if [[ $# -gt 0 ]]; then candidate=("$@"); fi
# Yosys script paths must not contain whitespace or quotes.
for f in "${candidate[@]}"; do
  [[ -f "$f" && "$f" != *[[:space:]\"\']* ]] || { echo "Arquivo inválido para este script: $f"; exit 2; }
done
{
 printf 'read_verilog -sv -DADDER_BLOCK_WIDTH=16'
 printf ' %s' rtl_original/*.v rtl_original/*.sv montagem_hierarquica/top.sv
 printf '\nprep -top top -flatten\nrename top gold\ndesign -stash gold\n'
 printf 'read_verilog -sv'; printf ' %s' "${candidate[@]}"
 printf '\nprep -top top -flatten\nrename top gate\ndesign -stash gate\n'
 cat <<'YS'
design -copy-from gold -as gold gold
design -copy-from gate -as gate gate
equiv_make gold gate equiv
hierarchy -top equiv
equiv_simple -seq 3
equiv_induct -seq 5
equiv_status -assert
YS
} > "$out/equiv.ys"
timeout "${EQUIV_TIMEOUT:-1800}" yosys -Q -s "$out/equiv.ys" 2>&1 | tee "$out/equiv.log"
echo "Yosys concluiu sem erro; confira o relatório e as hipóteses de equivalência: $out"
