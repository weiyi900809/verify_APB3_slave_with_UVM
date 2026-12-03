class apb_rand_reg_write_read_test extends apb_base_test;
    `uvm_component_utils(apb_rand_reg_write_read_test)

    // constructor function
    function new(string name="apb_rand_reg_write_read_test", uvm_component parent=null);
        super.new(name, parent);
    endfunction: new
    
    // build_phase
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
    endfunction: build_phase
    
    // connect_phase
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
    endfunction: connect_phase
    
    // run_phase
    virtual task run_phase(uvm_phase phase);
        super.run_phase(phase);        
        phase.raise_objection(this);
            // 寫滿全部 64 個位址 (0x00 ~ 0x3F) 搭配隨機資料
            for(int i=0; i < `APB_SRAM_SIZE; i++) begin
              	wr_data_2_mem(i, i, 0, 1);
				//第一個參數是addr 第二參數是data 
				//第三參數是要不要random addr 第四參數是要不要random data
            end
            // 讀回全部 64 個位址進行比對
            for(int i=0; i < `APB_SRAM_SIZE; i++) begin
                rd_data_4m_mem(i, 0);
            end
            // 測邊界addr與corner 資料 (0x00 與 0xFF)
            wr_data_2_mem(8'h00, 8'h00, 0, 0);
            rd_data_4m_mem(8'h00, 0);
      		wr_data_2_mem(8'h00, 8'hFF, 0, 0);
            rd_data_4m_mem(8'h00, 0);
            wr_data_2_mem(8'h3F, 8'hFF, 0, 0);
            rd_data_4m_mem(8'h3F, 0);
      		wr_data_2_mem(8'h3F, 8'h00, 0, 0);
            rd_data_4m_mem(8'h3F, 0);

			// error signal 測試
            // a. directed test：0x40 , 0x80, 0xFF 
            send_err_txn(8'h40, WRITE, 0);
            send_err_txn(8'h40, READ,  0);
            send_err_txn(8'h80, WRITE, 0);
            send_err_txn(8'h80, READ,  0);
            send_err_txn(8'hFF, WRITE, 0);
            send_err_txn(8'hFF, READ,  0);

            // b. random test：(0x40 ~ 0xFF)
            repeat (10) begin
              send_err_txn(8'h00, WRITE, 1);//第三參數是 要不要隨機addr 1就是要 0是不要
              send_err_txn(8'h00, READ,  1);//前面的8'h00自動忽略 那個是directed addr
            end

            // c. 非法addr報錯後，確認合法addr讀寫仍可正常運作
            rd_data_4m_mem(8'h00, 0);
            wr_data_2_mem(8'h01, 8'h5A, 0, 0);
            rd_data_4m_mem(8'h01, 0);
        phase.drop_objection(this);
    endtask: run_phase
    
endclass: apb_rand_reg_write_read_test
