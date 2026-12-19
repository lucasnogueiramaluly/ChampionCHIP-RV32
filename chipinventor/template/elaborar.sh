#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sha256sum -c source_rtl.sha256
command -v yosys >/dev/null
mkdir -p build design/rtl
{
 printf 'read_verilog -sv -DADDER_BLOCK_WIDTH=16'
 printf ' %s' source_rtl/*.v source_rtl/*.sv
 printf '\n'
 echo 'chparam -set ENABLE_DIV 0 -set CRC_SWAP_OPERANDS 1 -set FORWARD 1 rv32im_core'
 echo 'hierarchy -check -top rv32im_core'
 echo 'proc'
 echo 'rename rv32im_core top'
 echo 'hierarchy -check -top top'
 echo 'write_verilog -noattr build/top.v'
} > build/elaborate.ys
yosys -Q -s build/elaborate.ys > build/elaborate.log 2>&1 || { tail -40 build/elaborate.log; exit 1; }
if command -v iverilog >/dev/null && command -v vvp >/dev/null; then
  iverilog -g2012 -s tb_smoke -o build/smoke build/top.v design/testbench/tb_smoke.v
  (cd build && timeout 60 vvp ./smoke | tee smoke.log)
  grep -q '^PASS smoke:' build/smoke.log
else
  echo 'Icarus indisponivel: smoke nao executado'
fi
cp build/top.v design/rtl/top.v
cp build/top.v design/hdl.v
cp build/top.v design/simulate.v
tar -czf design_chipinventor.tar.gz design
echo "PACOTE NATIVO: $(pwd)/design_chipinventor.tar.gz"
echo "Arquivos individuais: $(pwd)/design"
