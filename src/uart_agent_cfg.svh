  class uart_agent_cfg extends uvm_object;
    `uvm_object_utils(uart_agent_cfg)

    uart_mode_e mode = UART_MODE_UNSET;
    virtual uart_if vif;
    logic [31:0] data_bits = 'x;
    logic [63:0] baud_rate = 'x;
    uart_parity_e parity = UART_PARITY_UNSET;
    logic [31:0] stop_bits = 'x;
    uart_sampling_strategy_e sampling_strategy = UNSET;
    uart_switch_e checking = UART_SWITCH_UNSET;
    uart_switch_e coverage = UART_SWITCH_UNSET;

    function new(string name = "uart_agent_cfg");
      super.new(name);
    endfunction

    // Return an empty ID on success and a field path on failure.
    function string validate(output string field);
      field = "mode";
      if (mode == UART_MODE_UNSET)
        return "UART_CFG_REQUIRED";
      if ((mode inside {UART_ACTIVE, UART_PASSIVE}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "vif";
      if (vif == null)
        return "UART_CFG_REQUIRED";

      field = "data_bits";
      if (data_bits === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(data_bits) || !(data_bits inside {[7:9]}))
        return "UART_CFG_INVALID";

      field = "baud_rate";
      if (baud_rate === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(baud_rate) || baud_rate == 0)
        return "UART_CFG_INVALID";

      field = "parity";
      if (parity == UART_PARITY_UNSET)
        return "UART_CFG_REQUIRED";
      if ((parity inside {UART_PARITY_NONE, UART_PARITY_EVEN, UART_PARITY_ODD}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "stop_bits";
      if (stop_bits === 'x)
        return "UART_CFG_REQUIRED";
      if ($isunknown(stop_bits) || !(stop_bits inside {1, 2}))
        return "UART_CFG_INVALID";

      field = "sampling_strategy";
      if (sampling_strategy == UNSET)
        return "UART_CFG_REQUIRED";
      if (sampling_strategy !== CENTER_SAMPLE)
        return "UART_CFG_UNSUPPORTED";

      field = "checking";
      if (checking == UART_SWITCH_UNSET)
        return "UART_CFG_REQUIRED";
      if ((checking inside {UART_DISABLED, UART_ENABLED}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "coverage";
      if (coverage == UART_SWITCH_UNSET)
        return "UART_CFG_REQUIRED";
      if ((coverage inside {UART_DISABLED, UART_ENABLED}) !== 1'b1)
        return "UART_CFG_UNSUPPORTED";

      field = "baud_rate";
      if (!frame_timing_is_representable())
        return "UART_CFG_UNSUPPORTED";

      field = "";
      return "";
    endfunction

    local function bit frame_timing_is_representable();
      int unsigned frame_bits;
      longint unsigned left_edge;
      longint unsigned center;
      longint unsigned right_edge;

      // Below one tick per bit there cannot be distinct edges and centers.
      // This also bounds the denominator and all intermediate arithmetic.
      if (baud_rate > UART_TICKS_PER_SECOND)
        return 0;

      frame_bits = 1 + data_bits + int'(parity != UART_PARITY_NONE) + stop_bits;
      left_edge = 0;
      for (int unsigned cell_index = 0; cell_index < frame_bits; cell_index++) begin
        center = uart_rounded_tick(2 * cell_index + 1, baud_rate);
        right_edge = uart_rounded_tick(2 * cell_index + 2, baud_rate);
        if (!(left_edge < center && center < right_edge))
          return 0;
        left_edge = right_edge;
      end
      return 1;
    endfunction

    virtual function void do_copy(uvm_object rhs);
      uart_agent_cfg source;

      if (!$cast(source, rhs)) begin
        `uvm_fatal("UART_CFG_COPY", "Expected a uart_agent_cfg source")
        return;
      end
      super.do_copy(rhs);
      mode = source.mode;
      vif = source.vif;
      data_bits = source.data_bits;
      baud_rate = source.baud_rate;
      parity = source.parity;
      stop_bits = source.stop_bits;
      sampling_strategy = source.sampling_strategy;
      checking = source.checking;
      coverage = source.coverage;
    endfunction
  endclass
