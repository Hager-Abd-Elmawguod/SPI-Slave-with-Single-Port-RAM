module SPI_Wrapper_tb();

    // Testbench signal declarations
    reg MOSI;        // Master Out Slave In (input to SPI slave)
    reg SS_n;        // Active-low slave select
    reg clk;         // Clock signal
    reg rst_n;       // Active-low reset
    wire MISO;       // Master In Slave Out (output from SPI slave)

    // Instantiate the SPI_Wrapper device under test (DUT)
    SPI_Wrapper DUT (
        .MOSI(MOSI),
        .SS_n(SS_n),
        .clk(clk),
        .rst_n(rst_n),
        .MISO(MISO)
    );

    // Clock generation: toggles every 5 time units (period = 10)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Main stimulus process
    initial begin
        // Initial values
        MOSI = 0;
        SS_n = 1;     // De-assert slave select
        rst_n = 0;    // Apply reset

        @(negedge clk);
        rst_n = 1;    // Release reset

        @(negedge clk);
        SS_n = 0;     // Start first SPI transaction
        MOSI = 0;     // Send write address command (control bit 0)

        @(negedge clk);
        send_byte(10'h0FC);  // Send 10-bit address data

        // Padding cycles
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);

        SS_n = 1;     // End transaction

        // Start second SPI transaction
        @(negedge clk);
        SS_n = 0;
        MOSI = 0;     // Send write data command (control bit 0)

        @(negedge clk);
        send_byte(10'h1B1);  // Send 10-bit data to write

        // Wait and terminate transaction
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        SS_n = 1;

        // Wait before next command
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);

        // Start third SPI transaction
        SS_n = 0;
        MOSI = 1;     // Send read address command (control bit 1)

        @(negedge clk);
        send_byte(10'h2FC);  // Send 10-bit address to read from

        // Wait and end transaction
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        SS_n = 1;

        // Start final SPI transaction
        @(negedge clk);
        SS_n = 0;
        MOSI = 1;     // Send read data command (control bit 1)

        @(negedge clk);
        send_byte(10'h3BC);  // Dummy data phase for reading

        // Wait for MISO data to be output (read-back phase)
        repeat(14) begin
            @(negedge clk);
        end

        // End of simulation
        SS_n = 1;
        $stop;
    end

    // Task to send one bit on MOSI at each negative clock edge
    task send_bit(input reg data);
        begin
            MOSI = data;
            @(negedge clk); 
        end
    endtask

    // Task to send 10-bit command or data, MSB-first
    task send_byte(input [9:0] data);
        integer i;
        begin
            for (i = 9; i >= 0; i = i - 1) begin
                send_bit(data[i]);  // Send each bit
            end
        end
    endtask

endmodule
