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
            // 1. 寫滿全部 64 個位址 (0x00 ~ 0x3F) 搭配隨機資料
            for(int i=0; i < `APB_SRAM_SIZE; i++) begin
                wr_data_2_mem(i, i, 0, 1);
            end
            // 2. 讀回全部 64 個位址進行比對
            for(int i=0; i < `APB_SRAM_SIZE; i++) begin
                rd_data_4m_mem(i, 0);
            end
            // 3. 補測邊界位址與邊界資料 (0x00 與 0xFF)
            wr_data_2_mem(8'h00, 8'h00, 0, 0);
            rd_data_4m_mem(8'h00, 0);
            wr_data_2_mem(8'h3F, 8'hFF, 0, 0);
            rd_data_4m_mem(8'h3F, 0);
        phase.drop_objection(this);
    endtask: run_phase
    
endclass: apb_rand_reg_write_read_test
