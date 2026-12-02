///////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// File Name: apb_err_sequence.sv
// Description: APB Out-of-Bound Error Sequence (generates ADDR >= APB_SRAM_SIZE to trigger PSLVERR)
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
class apb_err_sequence extends apb_base_sequence;
    `uvm_object_utils(apb_err_sequence)

    op_type_e op_type;    // 指定要測 WRITE 還是 READ
  bit       rand_addr;  // 1: 隨機非法addr (0x40~0xFF), 0: directed 非法addr

    function new(string name="apb_err_sequence");
        super.new(name);
    endfunction: new

    virtual task body();
        item = apb_seq_item::type_id::create("item");
        start_item(item);

        // 關閉原本constraint的 ADDR < 64 的限制
        item.addr_constr.constraint_mode(0);

        if (rand_addr) begin
            if (!item.randomize() with {
                op_type == local::op_type;
                ADDR >= `APB_SRAM_SIZE;
            }) `uvm_fatal("ERR_SEQ", "Randomization failed for random OOB address!")
        end
        else begin
            if (!item.randomize() with {
                op_type == local::op_type;
                ADDR    == local::addr;
            }) `uvm_fatal("ERR_SEQ", "Randomization failed for directed OOB address!")
        end

        finish_item(item);
    endtask: body
endclass: apb_err_sequence