`timescale 1ns/1ps

module serdes_top_tb;

// Clock and Reset
reg clk;
reg rst_n;

// DUT Inputs
reg loopback;
reg tx_valid;
reg [7:0] parallel_data_in;
reg clr_error;

// DUT Outputs
wire tx_ready;
wire ser_tx;
wire ser_tx_valid;
wire [7:0] parallel_data_out;
wire data_valid;
wire rx_error;
wire error_sticky;
wire busy;

// External loopback routing (used when loopback=0)
wire ser_rx;
wire ser_rx_valid;

assign ser_rx = ser_tx;
assign ser_rx_valid = ser_tx_valid;

// Instantiate the Device Under Test (DUT)
serdes_top dut (
    .clk(clk),
    .rst_n(rst_n),
    .loopback(loopback),
    .tx_valid(tx_valid),
    .parallel_data_in(parallel_data_in),
    .tx_ready(tx_ready),
    .ser_tx(ser_tx),
    .ser_tx_valid(ser_tx_valid),
    .ser_rx(ser_rx),
    .ser_rx_valid(ser_rx_valid),
    .parallel_data_out(parallel_data_out),
    .data_valid(data_valid),
    .rx_error(rx_error),
    .error_sticky(error_sticky),
    .clr_error(clr_error),
    .busy(busy)
);

// Clock Generation (100 MHz -> 10ns period)
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// Task to send a single byte
task send_byte;
    input [7:0] data;
    begin
        // Wait until the transmitter is ready
        wait(tx_ready == 1'b1);
        @(posedge clk);
        
        // Assert valid and drive data
        tx_valid = 1'b1;
        parallel_data_in = data;
        
        // Hold for 1 clock cycle to let the FSM accept it
        @(posedge clk);
        tx_valid = 1'b0;
        
        $display("[%0t] TX: Sent Data = 8'h%h", $time, data);
    end
endtask

// Monitor Block to observe Received Data
always @(posedge clk) begin
    if (data_valid) begin
        $display("[%0t] RX: Received Data = 8'h%h", $time, parallel_data_out);
    end
    if (rx_error) begin
        $display("[%0t] RX: ERROR! 8b/10b Decode Error Detected.", $time);
    end
end

// Main Test Stimulus
initial begin
    // Initialize Inputs
    rst_n = 0;
    loopback = 0;
    tx_valid = 0;
    parallel_data_in = 8'd0;
    clr_error = 0;

    $display("Starting SERDES Simulation...");

    // Apply Reset
    #25;
    rst_n = 1;
    #25;

    // --------------------------------------------------------
    // TEST 1: Internal Loopback Mode
    // --------------------------------------------------------
    $display("\n--- Entering Internal Loopback Test ---");
    loopback = 1;
    
    send_byte(8'hA5); // Send an alternating bit pattern
    wait(tx_ready == 1'b1); // Wait for serialization to finish
    
    send_byte(8'h3C); // Send another pattern
    wait(tx_ready == 1'b1);

    send_byte(8'hFF); // Send all ones
    
    // Wait for pipeline to flush
    wait(dut.busy == 1'b0);
    #50;

    // --------------------------------------------------------
    // TEST 2: External RX/TX Mode
    // --------------------------------------------------------
    $display("\n--- Entering External RX/TX Test ---");
    loopback = 0; // The external assign statements will route TX to RX
    
    send_byte(8'h11);
    wait(tx_ready == 1'b1);
    
    send_byte(8'h5A);
    wait(tx_ready == 1'b1);
    
    // Wait for final pipeline to flush
    wait(dut.busy == 1'b0);
    #100;

    $display("\nSimulation Complete.");
    $finish;
end

// Dumpfile generation for waveform viewing (GTKWave / ModelSim)
initial begin
    $dumpfile("serdes_top.vcd");
    $dumpvars(0, serdes_top_tb);
end


endmodule
