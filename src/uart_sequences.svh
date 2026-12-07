  class uart_tx_sequence extends uvm_sequence #(uart_tx_item);
    `uvm_object_utils(uart_tx_sequence)

    uart_data_mode_e data_mode = UART_DATA_MODE_UNSET;
    uart_input_data_t fixed_data = 'x;
    uart_input_data_t data_list[$];
    logic [31:0] num_transactions = 'x;
    logic [63:0] inter_frame_delay = 'x;
    uart_injection_e injection = UART_INJECTION_UNSET;

    function new(string name = "uart_tx_sequence");
      super.new(name);
    endfunction

    local function string validate_plan(uart_tx_format_t fmt, output int unsigned count,
                                        output string field);
      string issue;

      field = "data_mode";
      if (data_mode === UART_DATA_MODE_UNSET)
        return "UART_TX_REQUIRED";
      if ((data_mode inside {UART_FIXED, UART_LIST, UART_RANDOM}) !== 1'b1)
        return "UART_TX_INVALID";

      field = "injection";
      issue = uart_injection_issue(injection, fmt.parity);
      if (issue != "")
        return issue;

      if (data_mode == UART_LIST) begin
        field = "num_transactions";
        if (num_transactions !== 'x)
          return "UART_TX_NOT_APPLICABLE";
        field = "data_list";
        if (data_list.size() == 0)
          return "UART_TX_REQUIRED";
        count = data_list.size();
      end else begin
        field = "num_transactions";
        if (num_transactions === 'x)
          return "UART_TX_REQUIRED";
        if ($isunknown(num_transactions) || num_transactions == 0)
          return "UART_TX_INVALID";
        field = "data_list";
        if (data_list.size() != 0)
          return "UART_TX_NOT_APPLICABLE";
        count = num_transactions;
      end

      field = "inter_frame_delay";
      if (count > 1) begin
        if (inter_frame_delay === 'x)
          return "UART_TX_REQUIRED";
        if ($isunknown(inter_frame_delay))
          return "UART_TX_INVALID";
      end else if (inter_frame_delay !== 'x) begin
        return "UART_TX_NOT_APPLICABLE";
      end

      field = "fixed_data";
      if (data_mode == UART_FIXED) begin
        if (fixed_data === 'x)
          return "UART_TX_REQUIRED";
        return uart_data_issue(fixed_data, fmt.data_bits);
      end
      if (fixed_data !== 'x)
        return "UART_TX_NOT_APPLICABLE";

      foreach (data_list[index]) begin
        issue = uart_data_issue(data_list[index], fmt.data_bits);
        if (issue != "") begin
          field = $sformatf("data_list[%0d]", index);
          return issue;
        end
      end
      return "";
    endfunction

    local function bit plan_fits(time idle_ticks, time frame_ticks, int unsigned count);
      time available;
      available = UART_MAX_TICK - $time;
      if (idle_ticks > available)
        return 0;
      available -= idle_ticks;
      if (count > available / frame_ticks)
        return 0;
      available -= count * frame_ticks;
      if (count == 1)
        return 1;
      return inter_frame_delay <= available / (count - 1);
    endfunction

    virtual task body();
      uart_sequencer uart_sqr;
      uart_tx_format_t fmt;
      int unsigned count;
      string field;
      string issue;
      uart_tx_item request;

      if (!$cast(uart_sqr, get_sequencer()) || uart_sqr == null) begin
        `uvm_fatal("UART_TX_SEQUENCER", "uart_tx_sequence requires a UART sequencer")
        return;
      end
      fmt = uart_sqr.tx_format();
      issue = validate_plan(fmt, count, field);
      if (issue != "") begin
        `uvm_fatal(issue, field)
        return;
      end

      lock(uart_sqr);
      if (!plan_fits(uart_sqr.initial_idle_ticks(), uart_emission_ticks(fmt, injection), count)) begin
        unlock(uart_sqr);
        `uvm_fatal("UART_TX_TIME_OVERFLOW", "schedule")
        return;
      end
      for (int unsigned index = 0; index < count; index++) begin
        if (index != 0 && inter_frame_delay != 0)
          #(inter_frame_delay);
        request = uart_tx_item::type_id::create("request");
        start_item(request);
        case (data_mode)
          UART_FIXED:  request.data = fixed_data;
          UART_LIST:   request.data = data_list[index];
          UART_RANDOM: request.data = uart_input_data_t'($urandom_range((1 << fmt.data_bits) - 1, 0));
        endcase
        request.injection = injection;
        finish_item(request);
      end
      unlock(uart_sqr);
    endtask
  endclass
