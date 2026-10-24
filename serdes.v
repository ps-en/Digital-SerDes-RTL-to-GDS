`timescale 1ns/1ps
module enc8b10b_core (
    input  wire [7:0] din,
    input  wire       rd_in,
    output wire [9:0] dout,
    output wire       rd_out
);
    wire [4:0] x = din[4:0];
    wire [2:0] y = din[7:5];
    reg  [5:0] c6;
    always @* begin
        case (x)
            5'd0 : c6 = rd_in ? 6'b011000 : 6'b100111;
            5'd1 : c6 = rd_in ? 6'b100010 : 6'b011101;
            5'd2 : c6 = rd_in ? 6'b010010 : 6'b101101;
            5'd3 : c6 = 6'b110001;
            5'd4 : c6 = rd_in ? 6'b001010 : 6'b110101;
            5'd5 : c6 = 6'b101001;
            5'd6 : c6 = 6'b011001;
            5'd7 : c6 = rd_in ? 6'b000111 : 6'b111000;
            5'd8 : c6 = rd_in ? 6'b000110 : 6'b111001;
            5'd9 : c6 = 6'b100101;
            5'd10: c6 = 6'b010101;
            5'd11: c6 = 6'b110100;
            5'd12: c6 = 6'b001101;
            5'd13: c6 = 6'b101100;
            5'd14: c6 = 6'b011100;
            5'd15: c6 = rd_in ? 6'b101000 : 6'b010111;
            5'd16: c6 = rd_in ? 6'b100100 : 6'b011011;
            5'd17: c6 = 6'b100011;
            5'd18: c6 = 6'b010011;
            5'd19: c6 = 6'b110010;
            5'd20: c6 = 6'b001011;
            5'd21: c6 = 6'b101010;
            5'd22: c6 = 6'b011010;
            5'd23: c6 = rd_in ? 6'b000101 : 6'b111010;
            5'd24: c6 = rd_in ? 6'b001100 : 6'b110011;
            5'd25: c6 = 6'b100110;
            5'd26: c6 = 6'b010110;
            5'd27: c6 = rd_in ? 6'b001001 : 6'b110110;
            5'd28: c6 = 6'b001110;
            5'd29: c6 = rd_in ? 6'b010001 : 6'b101110;
            5'd30: c6 = rd_in ? 6'b100001 : 6'b011110;
            default: c6 = rd_in ? 6'b010100 : 6'b101011;
        endcase
    end
    wire [2:0] ones6 = c6[0]+c6[1]+c6[2]+c6[3]+c6[4]+c6[5];
    wire rd6 = (ones6 > 3'd3) ? 1'b1 : (ones6 < 3'd3) ? 1'b0 : rd_in;
    wire alt7 = rd6 ? ((x == 5'd11) | (x == 5'd13) | (x == 5'd14))
                    : ((x == 5'd17) | (x == 5'd18) | (x == 5'd20));
    reg  [3:0] c4;
    always @* begin
        case (y)
            3'd0: c4 = rd6 ? 4'b0100 : 4'b1011;
            3'd1: c4 = 4'b1001;
            3'd2: c4 = 4'b0101;
            3'd3: c4 = rd6 ? 4'b0011 : 4'b1100;
            3'd4: c4 = rd6 ? 4'b0010 : 4'b1101;
            3'd5: c4 = 4'b1010;
            3'd6: c4 = 4'b0110;
            default: c4 = alt7 ? (rd6 ? 4'b1000 : 4'b0111)
                               : (rd6 ? 4'b0001 : 4'b1110);
        endcase
    end
    wire [2:0] ones4 = c4[0]+c4[1]+c4[2]+c4[3];
    assign dout   = {c6, c4};
    assign rd_out = (ones4 > 3'd2) ? 1'b1 : (ones4 < 3'd2) ? 1'b0 : rd6;
endmodule
module latch_reg (
    input  wire       clk, rst_n, data_en,
    input  wire [7:0] data_8b_in,
    output reg  [7:0] data_8b_out
);
    always @(posedge clk or negedge rst_n)
        if (!rst_n)       data_8b_out <= 8'd0;
        else if (data_en) data_8b_out <= data_8b_in;
endmodule
module encoder (
    input  wire       clk, rst_n, ser_en,
    input  wire [7:0] data_8b_in,
    output reg  [9:0] data_10b_out
);
    reg        rd;
    wire [9:0] code;
    wire       rd_n;
    enc8b10b_core u_core (.din(data_8b_in), .rd_in(rd),
                          .dout(code), .rd_out(rd_n));
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            data_10b_out <= 10'b1001110100;
            rd           <= 1'b0;
        end else if (ser_en) begin
            data_10b_out <= code;
            rd           <= rd_n;
        end
endmodule
module piso (
    input  wire       clk, rst_n, load_en, shift_en,
    input  wire [9:0] par_in,
    output wire       ser_out
);
    reg [9:0] sr;
    always @(posedge clk or negedge rst_n)
        if (!rst_n)        sr <= 10'd0;
        else if (load_en)  sr <= par_in;
        else if (shift_en) sr <= {sr[8:0], 1'b0};
    assign ser_out = sr[9];
endmodule
module sipo (
    input  wire       clk, rst_n, shift_en, ser_in,
    output reg  [9:0] par_out
);
    always @(posedge clk or negedge rst_n)
        if (!rst_n)        par_out <= 10'd0;
        else if (shift_en) par_out <= {par_out[8:0], ser_in};
endmodule
module decoder (
    input  wire       clk, rst_n, par_en,
    input  wire [9:0] data_10b_in,
    output reg  [7:0] data_8b_out,
    output reg        error_flag
);
    wire [5:0] c6 = data_10b_in[9:4];
    wire [3:0] c4 = data_10b_in[3:0];
    reg [4:0] x; reg err6;
    reg [2:0] y; reg err4;
    always @* begin
        x = 5'd0; err6 = 1'b0;
        case (c6)
            6'b000101: x = 5'd23;   6'b000110: x = 5'd8;
            6'b000111: x = 5'd7;    6'b001001: x = 5'd27;
            6'b001010: x = 5'd4;    6'b001011: x = 5'd20;
            6'b001100: x = 5'd24;   6'b001101: x = 5'd12;
            6'b001110: x = 5'd28;   6'b010001: x = 5'd29;
            6'b010010: x = 5'd2;    6'b010011: x = 5'd18;
            6'b010100: x = 5'd31;   6'b010101: x = 5'd10;
            6'b010110: x = 5'd26;   6'b010111: x = 5'd15;
            6'b011000: x = 5'd0;    6'b011001: x = 5'd6;
            6'b011010: x = 5'd22;   6'b011011: x = 5'd16;
            6'b011100: x = 5'd14;   6'b011101: x = 5'd1;
            6'b011110: x = 5'd30;   6'b100001: x = 5'd30;
            6'b100010: x = 5'd1;    6'b100011: x = 5'd17;
            6'b100100: x = 5'd16;   6'b100101: x = 5'd9;
            6'b100110: x = 5'd25;   6'b100111: x = 5'd0;
            6'b101000: x = 5'd15;   6'b101001: x = 5'd5;
            6'b101010: x = 5'd21;   6'b101011: x = 5'd31;
            6'b101100: x = 5'd13;   6'b101101: x = 5'd2;
            6'b101110: x = 5'd29;   6'b110001: x = 5'd3;
            6'b110010: x = 5'd19;   6'b110011: x = 5'd24;
            6'b110100: x = 5'd11;   6'b110101: x = 5'd4;
            6'b110110: x = 5'd27;   6'b111000: x = 5'd7;
            6'b111001: x = 5'd8;    6'b111010: x = 5'd23;
            default:   err6 = 1'b1;
        endcase
        y = 3'd0; err4 = 1'b0;
        case (c4)
            4'b1011, 4'b0100: y = 3'd0;
            4'b1001:          y = 3'd1;
            4'b0101:          y = 3'd2;
            4'b1100, 4'b0011: y = 3'd3;
            4'b1101, 4'b0010: y = 3'd4;
            4'b1010:          y = 3'd5;
            4'b0110:          y = 3'd6;
            4'b1110, 4'b0001,
            4'b0111, 4'b1000: y = 3'd7;
            default:          err4 = 1'b1;
        endcase
    end
    reg        rd;
    wire [9:0] exp_code;
    wire       exp_rd;
    enc8b10b_core u_chk (.din({y, x}), .rd_in(rd),
                         .dout(exp_code), .rd_out(exp_rd));
    wire bad = err6 | err4 | (exp_code != data_10b_in);
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            data_8b_out <= 8'd0;
            error_flag  <= 1'b0;
            rd          <= 1'b0;
        end else if (par_en) begin
            data_8b_out <= bad ? 8'd0 : {y, x};
            error_flag  <= bad;
            rd          <= bad ? 1'b0 : exp_rd;
        end
endmodule
module serdes_conv_top (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] parallel_data_in,
    input  wire       data_en,
    input  wire       ser_en,
    input  wire       load_en,
    input  wire       shift_en,
    input  wire       par_en,
    output wire [7:0] parallel_data_out,
    output wire       error_flag
);
    wire [7:0] data_8b;
    wire [9:0] data_10b, par_out;
    wire       ser;
    latch_reg data_in_latch (
        .clk(clk), .rst_n(rst_n), .data_en(data_en),
        .data_8b_in(parallel_data_in), .data_8b_out(data_8b)
    );
    encoder encode_data (
        .clk(clk), .rst_n(rst_n), .ser_en(ser_en),
        .data_8b_in(data_8b), .data_10b_out(data_10b)
    );
    piso par_to_ser (
        .clk(clk), .rst_n(rst_n),
        .load_en(load_en), .shift_en(shift_en),
        .par_in(data_10b), .ser_out(ser)
    );
    sipo ser_to_par (
        .clk(clk), .rst_n(rst_n), .shift_en(shift_en),
        .ser_in(ser), .par_out(par_out)
    );
    decoder decode_data (
        .clk(clk), .rst_n(rst_n), .par_en(par_en),
        .data_10b_in(par_out),
        .data_8b_out(parallel_data_out), .error_flag(error_flag)
    );
endmodule
module tx_ctrl (
    input  wire clk, rst_n,
    input  wire start,
    output wire data_en,
    output wire ser_en,
    output wire load_en,
    output wire shift_en,
    output wire tx_idle
);
    localparam S_IDLE = 2'd0, S_ENC = 2'd1, S_LOAD = 2'd2, S_SHIFT = 2'd3;
    reg [1:0] state;
    reg [3:0] cnt;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            state <= S_IDLE;
            cnt   <= 4'd0;
        end else begin
            case (state)
                S_IDLE : if (start) state <= S_ENC;
                S_ENC  : state <= S_LOAD;
                S_LOAD : begin state <= S_SHIFT; cnt <= 4'd0; end
                S_SHIFT: if (cnt == 4'd9) state <= S_IDLE;
                         else             cnt   <= cnt + 4'd1;
            endcase
        end
    assign data_en  = start & (state == S_IDLE);
    assign ser_en   = (state == S_ENC);
    assign load_en  = (state == S_LOAD);
    assign shift_en = (state == S_SHIFT);
    assign tx_idle  = (state == S_IDLE);
endmodule
module rx_ctrl (
    input  wire clk, rst_n,
    input  wire ser_valid,
    output reg  par_en,
    output wire rx_active
);
    reg [3:0] cnt;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            cnt    <= 4'd0;
            par_en <= 1'b0;
        end else begin
            par_en <= ser_valid & (cnt == 4'd9);
            if (ser_valid) cnt <= (cnt == 4'd9) ? 4'd0 : cnt + 4'd1;
        end
    assign rx_active = (cnt != 4'd0);
endmodule
module serdes_top (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       loopback,
    input  wire       tx_valid,
    input  wire [7:0] parallel_data_in,
    output wire       tx_ready,
    output wire       ser_tx,
    output wire       ser_tx_valid,
    input  wire       ser_rx,
    input  wire       ser_rx_valid,
    output wire [7:0] parallel_data_out,
    output wire       data_valid,
    output wire       rx_error,
    output wire       error_sticky,
    input  wire       clr_error,
    output wire       busy
);
    wire       data_en, ser_en, load_en, shift_en, tx_idle;
    wire       par_en, rx_active;
    wire [7:0] data_8b;
    wire [9:0] data_10b, par_out;
    wire       ser, dec_err;
    wire rx_bit   = loopback ? ser      : ser_rx;
    wire rx_valid = loopback ? shift_en : ser_rx_valid;
    assign tx_ready = tx_idle & ~(loopback & (rx_active | par_en));
    wire   accept   = tx_valid & tx_ready;
    tx_ctrl tx_fsm (
        .clk(clk), .rst_n(rst_n), .start(accept),
        .data_en(data_en), .ser_en(ser_en), .load_en(load_en),
        .shift_en(shift_en), .tx_idle(tx_idle)
    );
    latch_reg data_in_latch (
        .clk(clk), .rst_n(rst_n), .data_en(data_en),
        .data_8b_in(parallel_data_in), .data_8b_out(data_8b)
    );
    encoder encode_data (
        .clk(clk), .rst_n(rst_n), .ser_en(ser_en),
        .data_8b_in(data_8b), .data_10b_out(data_10b)
    );
    piso par_to_ser (
        .clk(clk), .rst_n(rst_n),
        .load_en(load_en), .shift_en(shift_en),
        .par_in(data_10b), .ser_out(ser)
    );
    assign ser_tx       = ser;
    assign ser_tx_valid = shift_en;
    rx_ctrl rx_fsm (
        .clk(clk), .rst_n(rst_n), .ser_valid(rx_valid),
        .par_en(par_en), .rx_active(rx_active)
    );
    sipo ser_to_par (
        .clk(clk), .rst_n(rst_n), .shift_en(rx_valid),
        .ser_in(rx_bit), .par_out(par_out)
    );
    decoder decode_data (
        .clk(clk), .rst_n(rst_n), .par_en(par_en),
        .data_10b_in(par_out),
        .data_8b_out(parallel_data_out), .error_flag(dec_err)
    );
    reg done_q, sticky_q;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin done_q <= 1'b0; sticky_q <= 1'b0; end
        else begin
            done_q <= par_en;
            if (done_q & dec_err) sticky_q <= 1'b1;
            else if (clr_error)   sticky_q <= 1'b0;
        end
    assign data_valid   = done_q & ~dec_err;
    assign rx_error     = done_q &  dec_err;
    assign error_sticky = sticky_q;
    assign busy         = ~tx_idle | rx_active | par_en;
endmodule
