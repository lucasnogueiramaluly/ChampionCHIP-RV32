#!/usr/bin/env bash
# Executa o firmware oficial no RTL do repositório e atualiza evidencias/firmware/.
# Uso: bash scripts/firmware.sh [/caminho/firmware.txt]   (sem argumento, baixa do repositório oficial)
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=https://github.com/championchip-experience-community/CCX_Brasil_Edition_Firmware_Stage_2
COMMIT=edc7d5990d2185942081ee8a6899aa603cc91569
RTL=${RTL:-../experiments/pipeline_cla16/rtl}
out=build/firmware; mkdir -p "$out"
if [[ $# -gt 0 ]]; then fw=$(realpath "$1"); COMMIT=""; else
  [[ -d $out/oficial ]] || git clone -q "$REPO" "$out/oficial"
  git -C "$out/oficial" checkout -q "$COMMIT"
  fw=$out/oficial/firmware.txt
fi
python3 scripts/firmware_dados.py hex "$fw" "$out/firmware.hex"
iverilog -g2012 -DADDER_BLOCK_WIDTH=16 -s tb_firmware -o "$out/fw.sim" "$RTL"/*.v "$RTL"/*.sv tb/tb_firmware.sv 2> >(grep -v 'sorry: constant selects' >&2)
(cd "$out" && timeout 120 vvp fw.sim > firmware.log)
python3 scripts/firmware_dados.py resultado "$fw" "$out" "$RTL" evidencias/firmware "$COMMIT"
