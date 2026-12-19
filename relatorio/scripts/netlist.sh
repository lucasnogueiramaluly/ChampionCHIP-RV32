#!/usr/bin/env bash
# Compara a netlist pós-layout com o RTL, ciclo a ciclo: firmware oficial e programas aleatórios.
# Uso: bash scripts/netlist.sh /caminho/results/final/verilog/gl/top.nl.v [quantidade]
# Antes, rode scripts/firmware.sh. Na primeira vez, baixa os modelos das células SKY130 usadas.
set -euo pipefail
nl=$(realpath "$1"); qtd=${2:-100}; cd "$(dirname "$0")/.."
out=build/netlist; mkdir -p "$out"; cp build/firmware/firmware.hex "$out/firmware.hex"
[[ -s $out/cells.v ]] || { grep -oE 'sky130_(fd_sc_hd|ef_sc_hd)__[a-z0-9_]+' "$nl" | sort | uniq -c > "$out/cells.txt"; python3 scripts/celulas.py "$out/cells.txt" "$out/cells.v"; }
iverilog -g2012 -DUNIT_DELAY='#1' -Y .sv -y ../chipinventor/migracao_blocos/blocos -s tb_netlist -o "$out/gl.sim" tb/tb_netlist.sv "$nl" "$out/cells.v" 2> >(grep -v sorry >&2)
cd "$out"; echo "Firmware oficial:" > netlist.log; timeout 120 vvp gl.sim | tail -1 | tee -a netlist.log
printf '\nProgramas aleatorios (semente = numero do programa):\n' >> netlist.log
for i in $(seq 1 "$qtd"); do python3 ../../scripts/programa_aleatorio.py "$i" > firmware.hex; echo "programa $i: $(timeout 60 vvp gl.sim +ate_trap | tail -1)" >> netlist.log; done
echo "aprovados: $(grep -c PASS netlist.log) de $((qtd+1))"; [[ $(grep -c PASS netlist.log) == $((qtd+1)) ]]
