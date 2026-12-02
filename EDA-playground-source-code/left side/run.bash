set -e

# 1. 清除前次殘留的覆蓋率資料夾
rm -rf simv.vdb urgReport

# 2. 編譯並鎖定 64-bit 與覆蓋率輸出路徑
vcs -full64 -licqueue -timescale=1ns/1ns +vcs+flush+all +warn=all -sverilog -ntb_opts uvm-1.2 -cm line+cond+fsm+tgl+branch -cm_dir simv.vdb design.sv testbench.sv

# 3. 執行模擬並明確指定相同的資料庫路徑與測試名稱
./simv +vcs+lic+wait -cm line+cond+fsm+tgl+branch -cm_dir simv.vdb -cm_name apb_test

# 4. 確認測試紀錄已寫入後，轉出 HTML 與純文字報表
ls -la simv.vdb/snps/coverage/db/testdata/
urg -dir simv.vdb -format both

# 5. 直接在 Log 印出覆蓋率總表
cat urgReport/dashboard.txt
cat urgReport/modinfo.txt