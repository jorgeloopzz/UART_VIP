  class uart_driver extends uvm_driver #(uart_tx_item);
    `uvm_component_utils(uart_driver)

    virtual uart_if.driver vif;
    uart_tx_format_t fmt;
    local bit started;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);
      uart_tx_item request;
      forever begin
        seq_item_port.get_next_item(request);
        send(request);
        seq_item_port.item_done();
      end
    endtask

    local task send(uart_tx_item request);
      string issue;
      time startup_ticks;
      time duration_ticks;
      time previous_tick;
      time next_tick;
      bit cells[$];
      bit parity_bit;

      if (request == null) begin
        `uvm_fatal("UART_TX_REQUIRED", "item")
        return;
      end
      issue = uart_injection_issue(request.injection, fmt.parity);
      if (issue != "") begin
        `uvm_fatal(issue, "injection")
        return;
      end
      issue = uart_data_issue(request.data, fmt.data_bits);
      if (issue != "") begin
        `uvm_fatal(issue, "data")
        return;
      end
      startup_ticks = started ? 0 : uart_rounded_tick(2, fmt.baud_rate);
      duration_ticks = uart_emission_ticks(fmt, request.injection);
      if (startup_ticks + duration_ticks > UART_MAX_TICK - $time) begin
        `uvm_fatal("UART_TX_TIME_OVERFLOW", "frame")
        return;
      end

      cells.push_back(1'b0);
      parity_bit = (fmt.parity == UART_PARITY_ODD);
      for (int unsigned index = 0; index < fmt.data_bits; index++) begin
        cells.push_back(request.data[index]);
        parity_bit ^= request.data[index];
      end
      if (fmt.parity != UART_PARITY_NONE)
        cells.push_back(parity_bit ^ (request.injection == UART_PARITY_ERROR));
      for (int unsigned index = 1; index <= fmt.stop_bits; index++)
        cells.push_back(!(index == fmt.stop_bits && request.injection == UART_FRAMING_ERROR));
      if (request.injection == UART_FRAMING_ERROR)
        cells.push_back(1'b1);

      if (!started) begin
        vif.drive_value = 1'b1;
        vif.drive_enabled = 1'b1;
        started = 1;
        #(startup_ticks);
      end
      previous_tick = 0;
      foreach (cells[index]) begin
        vif.drive_value = cells[index];
        next_tick = uart_rounded_tick(2 * (index + 1), fmt.baud_rate);
        #(next_tick - previous_tick);
        previous_tick = next_tick;
      end
      vif.drive_value = 1'b1;
    endtask
  endclass
