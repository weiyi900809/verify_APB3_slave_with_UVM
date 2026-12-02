`include "tb_defines.sv"

module apb_slave (
    input  wire                   pclk,     // Clock signal
    input  wire                   presetn,  // Active-low reset
    input  wire                   psel,     // Select signal from master
    input  wire                   penable,  // Enable signal from master
    input  wire                   pwrite,   // Write signal: 1 for write, 0 for read
    input  wire [`ADDR_WIDTH-1:0] paddr,    // Address from master (8-bit: 0x00~0xFF)
    input  wire [`DATA_WIDTH-1:0] pwdata,   // Write data from master

    output reg  [`DATA_WIDTH-1:0] prdata,   // Read data to master
    output reg                    pready,   // Ready signal to master
    output reg                    pslverr   // Error signal to master
);
 
  localparam int MEM_IDX_W = $clog2(`APB_SRAM_SIZE);//// 64-byte SRAM index寬度 (6-bit)，切出低位 避免 8-bit paddr width 不匹配 

    // Internal memory: 64 bytes (valid address: 0x00 ~ 0x3F)
    reg [`DATA_WIDTH-1:0] memory [0:`APB_SRAM_SIZE-1];

    // APB Transfer logic (1-cycle wait state, triggers once per Access phase)
    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            prdata  <= {`DATA_WIDTH{1'b0}};
            pready  <= 1'b0;
            pslverr <= 1'b0;
        end
        else begin
            pready  <= 1'b0;
            pslverr <= 1'b0;

            if (psel && penable && !pready) begin
                pready <= 1'b1;

                if (paddr < `APB_SRAM_SIZE) begin
                    if (pwrite) begin
                        memory[paddr[MEM_IDX_W-1:0]] <= pwdata;
                    end
                    else begin
                        prdata <= memory[paddr[MEM_IDX_W-1:0]];
                    end
                end
                else begin
                    pslverr <= 1'b1; // Address out of range (0x40 ~ 0xFF)
                end
            end
        end
    end

endmodule