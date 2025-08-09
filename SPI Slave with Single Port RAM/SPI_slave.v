module SPI_slave( MOSI, SS_n, tx_valid, tx_data, clk, rst_n, rx_data, rx_valid, MISO); 

    // Parameters for FSM states
    parameter IDLE = 3'b000;
    parameter CHK_CMD = 3'b001;
    parameter WRITE = 3'b010;
    parameter READ_ADDR= 3'b011;
    parameter READ_DATA = 3'b100;

    // Port declarations
    input MOSI, SS_n, tx_valid, clk, rst_n;        // SPI signals and control
    input [7:0] tx_data;                           // Data to transmit
    output reg [9:0] rx_data;                      // Received data
    output reg rx_valid, MISO;                     // Valid signal and output bit

    // Internal signals
    reg [2:0] cs , ns;                             // Current and next state
    reg rd_addr_data;                              // Flag for read data phase
    reg [3:0] bit_count;                           // Bit counter for serial operations

    // State transition (sequential part)
    always @(posedge clk ) begin
        if (!rst_n) begin
            cs <= IDLE;                            // Reset to IDLE
        end else begin
            cs <= ns;                              // Update state
        end
    end

    // Next state logic (combinational)
    always @(*) begin
        case (cs)
            IDLE: begin
                if (!SS_n) ns = CHK_CMD;           // Start transaction when SS_n is low
                else ns = IDLE; 
            end         
            CHK_CMD: begin
                if (SS_n) ns = IDLE;               // Abort if SS_n goes high
                else if (!SS_n && !MOSI ) ns = WRITE;               // MOSI=0 → Write command
                else if (!SS_n && MOSI && !rd_addr_data) ns = READ_ADDR; // MOSI=1, not yet read addr
                else if (!SS_n && MOSI && rd_addr_data) ns = READ_DATA; // MOSI=1, already read addr
                else ns = CHK_CMD;
            end      
            WRITE: begin
                if (SS_n) ns = IDLE;               // Exit if SS_n goes high
                else ns = WRITE;
            end           
            READ_ADDR: begin
                if (SS_n) ns = IDLE;
                else ns = READ_ADDR;
            end      
            READ_DATA: begin
                if (SS_n) ns = IDLE;
                else ns = READ_DATA;
            end
            default: ns = IDLE;                    // Default fallback
        endcase
    end

    // Data handling logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset all internal registers
            rx_data <= 0;
            rx_valid <= 0;
            rd_addr_data <= 0;
            MISO <= 0;
            bit_count <= 0;
        end else begin
            case (cs)
                IDLE: begin
                    bit_count <= 4'b0;             // Clear bit count
                    rx_valid <= 1'b0;              // Clear valid flag
                    MISO <= 1'b0;                  // Clear output
                end
                CHK_CMD: begin
                    bit_count <= 0;                // Prepare for next command
                    rx_valid <= 0;
                end
                WRITE: begin
                    if (bit_count <= 9) begin
                        // Shift in data from MOSI
                        rx_data <= {rx_data[8:0], MOSI};
                        rx_valid <= 1'b0;
                        bit_count <= bit_count + 1;
                    end else if (bit_count >= 9) begin
                        rx_valid <= 1'b1;          // Indicate reception complete
                    end
                end
                READ_ADDR: begin
                    if (bit_count <= 9) begin
                        // Shift in read address
                        rx_data <= {rx_data[8:0], MOSI};
                        rx_valid <= 1'b0;
                        rd_addr_data <= 1;         // Mark that address was read
                        bit_count <= bit_count + 1;
                    end else if (bit_count >= 9) begin
                        rx_valid <= 1'b1;
                    end
                end
                READ_DATA: begin
                    if (tx_valid && bit_count >= 3) begin
                        // Send data bits from tx_data to MISO
                        MISO <= tx_data[bit_count - 3];
                        bit_count <= bit_count - 1; 
                    end else if (bit_count <= 9) begin
                        // Shift in dummy or sync bits
                        rx_data <= {rx_data[8:0], MOSI};
                        rx_valid <= 1'b0;
                        bit_count <= bit_count + 1;
                    end else if (bit_count >= 9) begin
                        rx_valid <= 1'b1;
                        rd_addr_data <= 1'b0;      // Clear address-read flag
                    end
                end
            endcase
        end
    end

endmodule
