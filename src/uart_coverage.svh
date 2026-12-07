  class uart_coverage extends uvm_subscriber #(uart_observation);
    `uvm_component_utils(uart_coverage)

    uart_parity_e parity;
    int unsigned stop_bits;

    covergroup receive_cg with function sample(int unsigned width,
                                               uart_parity_e configured_parity,
                                               int unsigned stops,
                                               uart_parity_result_e parity_status,
                                               bit [2:0] result_flags,
                                               int unsigned data_kind);
      option.per_instance = 1;
      width_cp: coverpoint width {
        bins widths[] = {7, 8, 9};
      }
      parity_cp: coverpoint configured_parity {
        bins none = {UART_PARITY_NONE};
        bins even_odd[] = {UART_PARITY_EVEN, UART_PARITY_ODD};
      }
      stop_cp: coverpoint stops {
        bins stop_lengths[] = {1, 2};
      }
      parity_status_cp: coverpoint parity_status {
        bins na = {UART_PARITY_NOT_APPLICABLE};
        bins checked[] = {UART_PARITY_OK, UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE};
      }
      result_cp: coverpoint result_flags {
        bins valid_frame = {0};
        bins unknown_only = {1};
        bins framing_only = {2};
        bins parity_only = {4};
        bins combined = {3, 5, 6, 7};
      }
      valid_data_cp: coverpoint data_kind iff (result_flags == 0) {
        bins zero_data = {0};
        bins all_ones = {1};
        bins other = {2};
      }
      format_cross: cross width_cp, parity_cp, stop_cp;
      parity_cross: cross parity_cp, parity_status_cp {
        ignore_bins absent_check =
          binsof(parity_cp) intersect {UART_PARITY_NONE} &&
          binsof(parity_status_cp) intersect {UART_PARITY_OK, UART_PARITY_MISMATCH,
                                            UART_PARITY_INDETERMINATE};
        ignore_bins unexpected_na =
          binsof(parity_cp) intersect {UART_PARITY_EVEN, UART_PARITY_ODD} &&
          binsof(parity_status_cp) intersect {UART_PARITY_NOT_APPLICABLE};
      }
    endgroup

    function new(string name, uvm_component parent);
      super.new(name, parent);
      receive_cg = new();
      receive_cg.set_inst_name(get_full_name());
    endfunction

    virtual function void write(uart_observation t);
      bit [2:0] result_flags;
      int unsigned data_kind;
      if (t == null || (t.data_bits inside {[7:9]}) !== 1'b1)
        return;
      result_flags = {(t.parity_result inside {UART_PARITY_MISMATCH, UART_PARITY_INDETERMINATE}),
                      t.framing_error, t.unknown_sample};
      if (t.data == 0)
        data_kind = 0;
      else if (int'(t.data) == (1 << t.data_bits) - 1)
        data_kind = 1;
      else
        data_kind = 2;
      receive_cg.sample(t.data_bits, parity, stop_bits, t.parity_result, result_flags, data_kind);
    endfunction
  endclass
