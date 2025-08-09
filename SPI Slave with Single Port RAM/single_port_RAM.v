module Single_port_Async_RAM(din, clk, rst_n, rx_valid, dout, tx_valid);

    // Parameters for memory depth and address size
    parameter MEM_DEPTH = 256;
    parameter ADDR_SIZE = 8;

    // Port declarations
    input [9:0] din;             // 10-bit input: [9:8]=command, [7:0]=data or address
    input clk, rst_n;            // Clock and active-low reset
    input rx_valid;              // Input valid signal
    output reg [7:0] dout;       // Output data from memory
    output reg tx_valid;         // Output valid signal

    // Internal memory declaration
    reg [7:0] mem [MEM_DEPTH-1:0];           // 256 x 8-bit single-port memory
    reg [ADDR_SIZE-1:0] write_addr_hold;     // Holds write address
    reg [ADDR_SIZE-1:0] read_addr_hold;      // Holds read address

    // Sequential logic block for memory operations
    always @(posedge clk or rst_n) begin
        if (~rst_n) begin
            // Reset all registers
            dout <= 0;
            tx_valid <= 0;
            write_addr_hold <= 0;
            read_addr_hold <= 0;
        end else begin
            tx_valid <= 0;                   // Default: no output unless read command occurs
            if (rx_valid) begin              // Process only when input is valid
                case (din[9:8])              // Command decoding from MSBs
                    2'b00: write_addr_hold <= din[7:0];           // Command: store write address
                    2'b01: mem[write_addr_hold] <= din[7:0];      // Command: write data to held address
                    2'b10: read_addr_hold <= din[7:0];            // Command: store read address
                    2'b11: begin                                  
                        dout <= mem[read_addr_hold];              // Command: read from held address
                        tx_valid <= 1;                            // Indicate valid output
                    end
                endcase
            end
        end
    end

endmodule
