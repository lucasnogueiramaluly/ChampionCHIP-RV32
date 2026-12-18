#!/usr/bin/env bash
# Run before touching the cloud. An error or timeout is NOT equivalence.
set -euo pipefail
cd "$(dirname "$0")"
sha256sum -c RTL_ORIGINAL.sha256
command -v iverilog >/dev/null || { echo "Instale iverilog (inclui vvp) no Ubuntu antes de executar."; exit 2; }
command -v vvp >/dev/null
out="build/validacao_$(date +%Y%m%d_%H%M%S)_$$"
mkdir -p "$out"
run_smoke() {
  local mode=$1; shift
  iverilog -g2012 -s tb_smoke -o "$out/$mode.sim" "$@" testbench/tb_smoke.v
  ( cd "$out"; timeout 60 vvp "./$mode.sim" | tee "$mode.log"; mv smoke.vcd "$mode.vcd" )
  grep -q '^PASS smoke:' "$out/$mode.log"
}
# Different compilation units; never compile the three versions together.
run_smoke original -DADDER_BLOCK_WIDTH=16 rtl_original/*.v rtl_original/*.sv montagem_hierarquica/top.sv
run_smoke modular -f core_sources.f
run_smoke visual -f visual_sources.f
iverilog -g2012 -s tb_piloto -o "$out/piloto.sim" blocos/alu_src_mux.sv testbench/tb_piloto.sv
(cd "$out"; timeout 30 vvp ./piloto.sim | tee piloto.log)
grep -q '^PASS piloto' "$out/piloto.log"
if [[ $# -gt 0 ]]; then
  # Optional: HDL exported from the native diagram, complete with dependencies,
  # using module top with the same 20 ports. Multiple files can be provided.
  run_smoke exportado "$@"
fi
echo "Smoke PASS para todas as versões testadas. Logs: $out"
echo "Ainda faltam a validação completa do firmware e a equivalência formal."
