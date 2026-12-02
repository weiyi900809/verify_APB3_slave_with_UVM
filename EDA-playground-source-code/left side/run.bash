set -e

ENABLE_COV=1   # 0: 乾淨波形模式 (EPWave) | 1: 覆蓋率報表模式 (URG)

rm -rf simv.vdb urgReport dump.vcd

if [ "$ENABLE_COV" -eq 1 ]; then
  vcs -full64 -licqueue -timescale=1ns/1ps +vcs+flush+all +warn=all -sverilog \
      -ntb_opts uvm-1.2 -cm line+cond+tgl+branch -cm_dir simv.vdb \
      design.sv testbench.sv
  ./simv +vcs+lic+wait -cm line+cond+tgl+branch -cm_dir simv.vdb -cm_name apb_test
  urg -dir simv.vdb -format both
  cat urgReport/dashboard.txt
  cat urgReport/modinfo.txt
else
  vcs -full64 -licqueue -timescale=1ns/1ps +vcs+flush+all +warn=all -sverilog \
      -ntb_opts uvm-1.2 -debug_access+all \
      design.sv testbench.sv
  ./simv +vcs+lic+wait
fi