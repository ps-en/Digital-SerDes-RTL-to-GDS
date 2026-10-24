module serdes_chip (
    pad_clk, pad_rst_n, pad_loopback, pad_tx_valid,
    pad_parallel_data_in, pad_ser_rx, pad_ser_rx_valid, pad_clr_error,
    pad_tx_ready, pad_ser_tx, pad_ser_tx_valid,
    pad_parallel_data_out, pad_data_valid, pad_rx_error,
    pad_error_sticky, pad_busy
);

    input pad_clk;
    input pad_rst_n;
    input pad_loopback;
    input pad_tx_valid;
    input [7:0] pad_parallel_data_in;
    input pad_ser_rx;
    input pad_ser_rx_valid;
    input pad_clr_error;

    output pad_tx_ready;
    output pad_ser_tx;
    output pad_ser_tx_valid;
    output [7:0] pad_parallel_data_out;
    output pad_data_valid;
    output pad_rx_error;
    output pad_error_sticky;
    output pad_busy;

    wire core_clk, core_rst_n, core_loopback, core_tx_valid;
    wire [7:0] core_parallel_data_in;
    wire core_ser_rx, core_ser_rx_valid, core_clr_error;
    
    wire core_tx_ready, core_ser_tx, core_ser_tx_valid;
    wire [7:0] core_parallel_data_out;
    wire core_data_valid, core_rx_error, core_error_sticky, core_busy;

    // --- Control Input Pads ---
    PDIDGZ u_pad_clk (.PAD(pad_clk), .C(core_clk));
    PDIDGZ u_pad_rst_n (.PAD(pad_rst_n), .C(core_rst_n));
    PDIDGZ u_pad_loopback (.PAD(pad_loopback), .C(core_loopback));
    PDIDGZ u_pad_tx_valid (.PAD(pad_tx_valid), .C(core_tx_valid));
    PDIDGZ u_pad_ser_rx (.PAD(pad_ser_rx), .C(core_ser_rx));
    PDIDGZ u_pad_ser_rx_valid (.PAD(pad_ser_rx_valid), .C(core_ser_rx_valid));
    PDIDGZ u_pad_clr_error (.PAD(pad_clr_error), .C(core_clr_error));

    // --- Data Input Pads (Fully Unrolled) ---
    PDIDGZ u_pad_din_0 (.PAD(pad_parallel_data_in[0]), .C(core_parallel_data_in[0]));
    PDIDGZ u_pad_din_1 (.PAD(pad_parallel_data_in[1]), .C(core_parallel_data_in[1]));
    PDIDGZ u_pad_din_2 (.PAD(pad_parallel_data_in[2]), .C(core_parallel_data_in[2]));
    PDIDGZ u_pad_din_3 (.PAD(pad_parallel_data_in[3]), .C(core_parallel_data_in[3]));
    PDIDGZ u_pad_din_4 (.PAD(pad_parallel_data_in[4]), .C(core_parallel_data_in[4]));
    PDIDGZ u_pad_din_5 (.PAD(pad_parallel_data_in[5]), .C(core_parallel_data_in[5]));
    PDIDGZ u_pad_din_6 (.PAD(pad_parallel_data_in[6]), .C(core_parallel_data_in[6]));
    PDIDGZ u_pad_din_7 (.PAD(pad_parallel_data_in[7]), .C(core_parallel_data_in[7]));

    // --- Control Output Pads ---
    PDO04CDG u_pad_tx_ready (.I(core_tx_ready), .PAD(pad_tx_ready));
    PDO04CDG u_pad_ser_tx (.I(core_ser_tx), .PAD(pad_ser_tx));
    PDO04CDG u_pad_ser_tx_valid (.I(core_ser_tx_valid), .PAD(pad_ser_tx_valid));
    PDO04CDG u_pad_data_valid (.I(core_data_valid), .PAD(pad_data_valid));
    PDO04CDG u_pad_rx_error (.I(core_rx_error), .PAD(pad_rx_error));
    PDO04CDG u_pad_error_sticky (.I(core_error_sticky), .PAD(pad_error_sticky));
    PDO04CDG u_pad_busy (.I(core_busy), .PAD(pad_busy));

    // --- Data Output Pads (Fully Unrolled) ---
    PDO04CDG u_pad_dout_0 (.I(core_parallel_data_out[0]), .PAD(pad_parallel_data_out[0]));
    PDO04CDG u_pad_dout_1 (.I(core_parallel_data_out[1]), .PAD(pad_parallel_data_out[1]));
    PDO04CDG u_pad_dout_2 (.I(core_parallel_data_out[2]), .PAD(pad_parallel_data_out[2]));
    PDO04CDG u_pad_dout_3 (.I(core_parallel_data_out[3]), .PAD(pad_parallel_data_out[3]));
    PDO04CDG u_pad_dout_4 (.I(core_parallel_data_out[4]), .PAD(pad_parallel_data_out[4]));
    PDO04CDG u_pad_dout_5 (.I(core_parallel_data_out[5]), .PAD(pad_parallel_data_out[5]));
    PDO04CDG u_pad_dout_6 (.I(core_parallel_data_out[6]), .PAD(pad_parallel_data_out[6]));
    PDO04CDG u_pad_dout_7 (.I(core_parallel_data_out[7]), .PAD(pad_parallel_data_out[7]));

    // --- SERDES Core ---
    serdes_top u_core (
        .clk(core_clk),
        .rst_n(core_rst_n),
        .loopback(core_loopback),
        .tx_valid(core_tx_valid),
        .parallel_data_in(core_parallel_data_in),
        .tx_ready(core_tx_ready),
        .ser_tx(core_ser_tx),
        .ser_tx_valid(core_ser_tx_valid),
        .ser_rx(core_ser_rx),
        .ser_rx_valid(core_ser_rx_valid),
        .parallel_data_out(core_parallel_data_out),
        .data_valid(core_data_valid),
        .rx_error(core_rx_error),
        .error_sticky(core_error_sticky),
        .clr_error(core_clr_error),
        .busy(core_busy)
    );

endmodule
