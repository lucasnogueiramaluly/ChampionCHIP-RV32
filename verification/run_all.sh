#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd -- "$(dirname -- "$0")" && pwd)
RTL=experiments/pipeline_cla16/rtl
[[ -f "$RTL/rv32im_core.sv" ]] || { echo 'Execute na raiz do repositorio'; exit 2; }
JOBS=${JOBS:-12}; ARCH=${ARCH:-$HOME/Tools/riscv-tests}
OUT="$(pwd)/build/final_validation/$(date +%Y%m%d_%H%M%S)_$$"; mkdir -p "$OUT"
export PYTHONDONTWRITEBYTECODE=1
printf 'stage\texit_code\n' > "$OUT/status.tsv"
run(){ local name=$1; shift; "$@" 2>&1 | tee "$OUT/$name.log"; local rc=${PIPESTATUS[0]}; printf '%s\t%s\n' "$name" "$rc" >> "$OUT/status.tsv"; }
sha256sum "$RTL"/*.{v,sv} 2>/dev/null > "$OUT/rtl_before.sha256" || true
run model python3 "$HERE/rv32i_deep_verify.py" --selftest
run directed python3 "$HERE/rv32i_verify_directed.py" --out "$OUT/directed" --jobs "$JOBS"
for stage in qemu reset arch audit; do
  args=(--jobs "$JOBS" --seeds 50 --count 3000 --no-vcd)
  if [[ $stage == arch ]]; then args+=(--arch "$ARCH"); else args+=(--"$stage"); fi
  run "$stage" python3 -c 'import sys; from pathlib import Path; sys.path.insert(0,sys.argv[1]); import rv32i_verify_extended as e; e.OUT=Path(sys.argv[2]); sys.argv=[e.__file__,*sys.argv[3:]]; e.main()' "$HERE" "$OUT/extended" "${args[@]}"
done
sha256sum -c "$OUT/rtl_before.sha256" > "$OUT/rtl_integrity.log" 2>&1 || echo 'WARNING: RTL integrity check failed'
cat "$OUT/status.tsv"; echo "Results: $OUT"
awk 'NR>1 && $2!=0 {bad=1} END {exit bad}' "$OUT/status.tsv"
