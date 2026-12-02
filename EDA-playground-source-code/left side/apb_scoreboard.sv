///////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// File Name: apb_scoreboard.sv
// Description: Scoreboard file for matching expected and captured data from DUT
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
`uvm_analysis_imp_decl(_drv2scb)
`uvm_analysis_imp_decl(_mntr2scb)
class apb_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(apb_scoreboard)
    
    bit [`DATA_WIDTH-1:0]   ref_mem [0:`APB_SRAM_SIZE-1]; // 64-byte reference memory model
    apb_seq_item            rcvd_seq_item_q[$];           // received seq_item queue from monitor
    
    // analysis port declaration
    uvm_analysis_imp_drv2scb#(apb_seq_item, apb_scoreboard)     ap_drv2scb;     // driver to scoreboard
    uvm_analysis_imp_mntr2scb#(apb_seq_item, apb_scoreboard)    ap_mntr2scb;    // monitor to scoreboard

    // Functional Coverage group
    apb_seq_item cov_item;

    covergroup apb_cg;
        cp_op : coverpoint cov_item.op_type;
        cp_addr : coverpoint cov_item.ADDR {
            bins zero_addr = {8'h00};
            bins low_addr  = {[8'h01:8'h1F]};
            bins high_addr = {[8'h20:8'h3E]};
            bins max_addr  = {8'h3F};
        }
        cp_data : coverpoint cov_item.DATA {
            bins all_zero = {8'h00};
            bins all_ones = {8'hFF};
            bins others   = default;
        }
        cross_op_addr : cross cp_op, cp_addr;
    endgroup

    // constructor function
    function new(string name="apb_scoreboard", uvm_component parent);
        super.new(name, parent);
        // create analysis ports
        ap_drv2scb = new("ap_drv2scb", this);
        ap_mntr2scb = new("ap_mntr2scb", this);
        apb_cg = new(); // [Added for Coverage]
    endfunction: new
    
    // build_phase
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
    endfunction: build_phase
    
    // connect_phase
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
    endfunction: connect_phase
    
    // run_phase: pop monitor read packets and compare against reference memory
    virtual task run_phase(uvm_phase phase);
        apb_seq_item exp_pkt, rcvd_pkt;
        super.run_phase(phase);

        forever begin
            wait (rcvd_seq_item_q.size() > 0);
            rcvd_pkt = rcvd_seq_item_q.pop_front();

            if (rcvd_pkt.ADDR >= `APB_SRAM_SIZE) begin
                continue;
            end

            exp_pkt = apb_seq_item::type_id::create("exp_pkt");
            exp_pkt.ADDR = rcvd_pkt.ADDR;
            exp_pkt.DATA = ref_mem[rcvd_pkt.ADDR];

            compare_pkt(exp_pkt, rcvd_pkt);
        end
    endtask: run_phase
    
    // driver to scoreboard write function
    function void write_drv2scb(apb_seq_item item);
        // print seq_item details received from driver
        `uvm_info("SCB", $sformatf("Seq_item written from driver: \n"), UVM_LOW)
        item.print();
        
        // update reference memory only for valid in-range writes
        if (item.op_type == WRITE && item.ADDR < `APB_SRAM_SIZE) begin
            ref_mem[item.ADDR] = item.DATA;
        end

        // [Added for Coverage] sample write transaction
        cov_item = item;
        apb_cg.sample();
    endfunction: write_drv2scb
    
    // monitor to scoreboard write function
    function void write_mntr2scb(apb_seq_item item);
        // print seq_item details received from monitor
        `uvm_info("SCB", $sformatf("Seq_item written from monitor: \n"), UVM_LOW)
        item.print();
        
        // push captured seq_item into queue
        rcvd_seq_item_q.push_back(item);

        // [Added for Coverage] sample read transaction
        cov_item = item;
        apb_cg.sample();
    endfunction: write_mntr2scb
    
    // compare packets
    function void compare_pkt(input apb_seq_item exp_pkt, apb_seq_item rcvd_pkt);
        if (exp_pkt.ADDR == rcvd_pkt.ADDR) begin
            if (exp_pkt.DATA != rcvd_pkt.DATA) begin
                `uvm_error("DATA MISMATCH ERROR", $sformatf("SCB:: For ADDR: %0h Expecting DATA:%0h but Received DATA: %0h", exp_pkt.ADDR, exp_pkt.DATA, rcvd_pkt.DATA))
            end
            else begin
                `uvm_info("SCB_MATCH", $sformatf("ADDR=0x%0h DATA=0x%0h matched", exp_pkt.ADDR, rcvd_pkt.DATA), UVM_MEDIUM)
            end
        end
        else begin
            `uvm_error("ADDR MISMATCH ERROR", $sformatf("SCB:: Expected ADDR:%0h But received ADDR: %0h", exp_pkt.ADDR, rcvd_pkt.ADDR))
        end
    endfunction: compare_pkt
    
    // update reference memory directly (kept for compatibility with other tests)
    function void construct_nd_push_exp_pkt(input reg [`ADDR_WIDTH-1:0] ADDR, input reg [`DATA_WIDTH-1:0] DATA);
        if (ADDR < `APB_SRAM_SIZE) begin
            ref_mem[ADDR] = DATA;
        end
    endfunction: construct_nd_push_exp_pkt

    // [Added for Coverage] report functional coverage at the end of simulation
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("COV_REPORT", "==========================================", UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Functional Coverage = %0.2f%%", apb_cg.get_coverage()), UVM_LOW)
        `uvm_info("COV_REPORT", "==========================================", UVM_LOW)
    endfunction: report_phase
endclass: apb_scoreboard