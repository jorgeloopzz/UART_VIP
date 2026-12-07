// Standalone 8N1 DUT with a synchronous RX/TX datapath and one-byte echo.
module uart_echo_dut #(
  parameter int unsigned CLKS_PER_BIT = 16
) (
  input  logic clk,
  input  logic rst_n,
  input  logic rx,
  output wire  tx
);
  timeunit 1ps;
  timeprecision 1ps;

  typedef enum logic [1:0] {IDLE, START, DATA, STOP} rx_state_e;
  rx_state_e state;
  logic rx_meta, rx_sync;
  logic [7:0] rx_data;
  logic rx_valid;
  int unsigned rx_count, rx_index;
  logic [9:0] tx_shift;
  int unsigned tx_count, tx_left;

  assign tx = tx_shift[0];

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      rx_meta <= 1;
      rx_sync <= 1;
      state <= IDLE;
      rx_data <= 0;
      rx_valid <= 0;
      rx_count <= 0;
      rx_index <= 0;
    end else begin
      rx_meta <= rx;
      rx_sync <= rx_meta;
      rx_valid <= 0;
      if (state == IDLE) begin
        if (rx_sync == 1'b0) begin
          rx_count <= CLKS_PER_BIT / 2 - 1;
          state <= START;
        end
      end else if (rx_count != 0) begin
        rx_count <= rx_count - 1;
      end else begin
        rx_count <= CLKS_PER_BIT - 1;
        case (state)
          START: begin
            rx_index <= 0;
            state <= (rx_sync == 1'b0) ? DATA : IDLE;
          end
          DATA: begin
            rx_data[rx_index] <= rx_sync;
            if (rx_index == 7)
              state <= STOP;
            else
              rx_index <= rx_index + 1;
          end
          STOP: begin
            rx_valid <= (rx_sync == 1'b1);
            state <= IDLE;
          end
          default: state <= IDLE;
        endcase
      end
    end
  end

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      tx_shift <= '1;
      tx_count <= 0;
      tx_left <= 0;
    end else if (tx_left == 0) begin
      if (rx_valid) begin
        tx_shift <= {1'b1, rx_data, 1'b0};
        tx_count <= CLKS_PER_BIT - 1;
        tx_left <= 10;
      end
    end else if (tx_count != 0) begin
      tx_count <= tx_count - 1;
    end else begin
      tx_shift <= {1'b1, tx_shift[9:1]};
      tx_count <= CLKS_PER_BIT - 1;
      tx_left <= tx_left - 1;
    end
  end
endmodule
