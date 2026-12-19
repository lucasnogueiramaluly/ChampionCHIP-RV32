#!/usr/bin/env bash
# Roda os testbenches individuais e atualiza evidencias/modulos/<módulo>/{waveform.png,simulacao.log}.
# Uso: bash scripts/modulos.sh [módulo...]   BLOCOS=<pasta> troca o RTL testado.
set -euo pipefail
cd "$(dirname "$0")/.."
BLOCOS=${BLOCOS:-../chipinventor/migracao_blocos/blocos}
EVI=${EVI:-evidencias/modulos}; out=build/modulos; mkdir -p "$out"; falhas=0
[[ $# -gt 0 ]] || set -- $(ls tb/modulos | sed 's/^tb_//; s/\.sv$//')
for m in "$@"; do
  # -y resolve só os submódulos usados por este bloco
  if iverilog -g2012 -Y .sv -y "$BLOCOS" -s "tb_$m" -o "$out/$m.sim" "tb/modulos/tb_$m.sv" 2>"$out/$m.err" &&
     (cd "$out" && timeout 120 vvp "$m.sim" > "$m.log") && grep -q "^PASS $m:" "$out/$m.log"; then
    mkdir -p "$EVI/$m"; grep -v 'VCD info' "$out/$m.log" > "$EVI/$m/simulacao.log"
    [[ ${SEM_ONDA:-} ]] || python3 scripts/onda.py "tb/modulos/tb_$m.sv" "$out/tb_$m.vcd" "$EVI/$m/waveform.png"
    tail -1 "$EVI/$m/simulacao.log"
  else echo "FAIL $m"; { grep -v sorry "$out/$m.err" || true; } | head -5; tail -6 "$out/$m.log" 2>/dev/null || true; falhas=$((falhas+1)); fi
done
echo "Módulos com falha: $falhas"; [[ $falhas == 0 ]]
